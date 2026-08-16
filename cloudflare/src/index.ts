interface Env {
  DB: D1Database;
  FIREBASE_PROJECT_ID: string;
  ALLOWED_ORIGINS: string;
}

type Json = Record<string, unknown>;
type Identity = { uid: string; email: string; name: string; anonymous: boolean };
type Profile = { id: string; role: string; display_name: string; email: string };

class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

let firebaseKeys: { expiresAt: number; keys: Json[] } | undefined;

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const origin = request.headers.get('origin');
    const cors = corsHeaders(origin, env.ALLOWED_ORIGINS);
    if (request.method === 'OPTIONS') return new Response(null, { headers: cors });

    try {
      if (origin && !cors['access-control-allow-origin']) {
        throw new ApiError(403, 'origin_denied', 'This app origin is not allowed.');
      }
      const url = new URL(request.url);
      const path = url.pathname.replace(/\/+$/, '') || '/';

      if (request.method === 'GET' && path === '/health') {
        return reply({ status: 'ok', database: 'cloudflare-d1' }, 200, cors);
      }
      if (request.method === 'GET' && path === '/venues') {
        return reply(await listVenues(env, url), 200, cors);
      }
      if (request.method === 'GET' && /^\/venues\/[^/]+$/.test(path)) {
        return reply(await getVenue(env, decodeURIComponent(path.slice(8))), 200, cors);
      }
      if (request.method === 'GET' && path === '/availability') {
        return reply(await availability(env, url), 200, cors);
      }

      const identity = await authenticate(request, env);
      const profile = await syncProfile(env, identity);

      if (request.method === 'GET' && path === '/me') {
        return reply(profileJson(profile), 200, cors);
      }
      if (request.method === 'PATCH' && path === '/profile') {
        return reply(await updateProfile(request, env, identity, profile), 200, cors);
      }
      if (request.method === 'POST' && path === '/bookings') {
        return reply(await createBooking(request, env, identity), 201, cors);
      }
      if (request.method === 'GET' && path === '/bookings/mine') {
        return reply(await bookingsForUser(env, identity.uid, url), 200, cors);
      }
      if (request.method === 'POST' && /^\/bookings\/[^/]+\/cancel$/.test(path)) {
        const id = decodeURIComponent(path.split('/')[2]);
        return reply(await cancelBooking(request, env, identity, profile, id), 200, cors);
      }
      if (request.method === 'POST' && /^\/bookings\/[^/]+\/reschedule$/.test(path)) {
        const id = decodeURIComponent(path.split('/')[2]);
        return reply(await rescheduleBooking(request, env, identity, profile, id), 200, cors);
      }
      if (request.method === 'GET' && path === '/notifications') {
        return reply(await notifications(env, identity.uid), 200, cors);
      }
      if (request.method === 'POST' && path === '/notifications/read-all') {
        await env.DB.prepare(
          'UPDATE notifications SET read_at = ? WHERE user_id = ? AND read_at IS NULL',
        ).bind(now(), identity.uid).run();
        return reply({ updated: true }, 200, cors);
      }
      if (request.method === 'GET' && path === '/admin/bookings') {
        requireAdmin(profile);
        return reply(await managedBookings(env, identity.uid, profile, url), 200, cors);
      }
      if (request.method === 'GET' && path === '/admin/venues') {
        requireAdmin(profile);
        return reply(await managedVenues(env, identity.uid, profile), 200, cors);
      }
      if (request.method === 'POST' && path === '/admin/venues') {
        requireAdmin(profile);
        return reply(await createVenue(request, env, identity, profile), 201, cors);
      }
      if (request.method === 'PUT' && /^\/admin\/venues\/[^/]+$/.test(path)) {
        requireAdmin(profile);
        const id = decodeURIComponent(path.split('/')[3]);
        return reply(await updateVenue(request, env, identity, profile, id), 200, cors);
      }
      throw new ApiError(404, 'not_found', 'The requested endpoint does not exist.');
    } catch (error) {
      const apiError = normalizeError(error);
      return reply(
        { code: apiError.code, message: apiError.message },
        apiError.status,
        cors,
      );
    }
  },
} satisfies ExportedHandler<Env>;

async function listVenues(env: Env, url: URL): Promise<Json[]> {
  const query = `%${(url.searchParams.get('query') ?? '').trim()}%`;
  const sport = (url.searchParams.get('sport') ?? '').trim();
  const result = await env.DB.prepare(`${venueCatalogSql()}
    WHERE v.status = 'active'
      AND (? = '%%' OR v.name LIKE ? COLLATE NOCASE OR v.location_name LIKE ? COLLATE NOCASE)
      AND (? = '' OR c.name = ? COLLATE NOCASE)
    ORDER BY v.rating DESC, v.name LIMIT 100`)
    .bind(query, query, query, sport, sport).all();
  return result.results as Json[];
}

async function getVenue(env: Env, slug: string): Promise<Json> {
  const row = await env.DB.prepare(`${venueCatalogSql()}
    WHERE v.slug = ? AND v.status = 'active' LIMIT 1`).bind(slug).first<Json>();
  if (!row) throw new ApiError(404, 'venue_not_found', 'This venue is not available.');
  return row;
}

function venueCatalogSql(): string {
  return `SELECT v.id, r.id AS resourceId, s.id AS serviceId, v.slug, v.name,
    c.name AS sport, v.description, v.location_name AS locationName,
    v.latitude, v.longitude, v.timezone, v.currency, s.price, v.rating, v.status
    FROM venues v JOIN service_categories c ON c.id = v.category_id
    JOIN services s ON s.venue_id = v.id AND s.is_active = 1
    JOIN service_resources sr ON sr.service_id = s.id
    JOIN venue_resources r ON r.id = sr.resource_id AND r.is_active = 1`;
}

async function availability(env: Env, url: URL): Promise<Json[]> {
  const resourceId = requiredQuery(url, 'resourceId');
  const serviceId = requiredQuery(url, 'serviceId');
  const date = requiredQuery(url, 'date');
  const duration = integer(url.searchParams.get('durationMinutes'), 30, 480);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    throw new ApiError(400, 'invalid_date', 'Enter a valid booking date.');
  }
  const context = await serviceContext(env, resourceId, serviceId);
  if (duration !== context.duration_minutes) {
    throw new ApiError(400, 'invalid_duration', 'The selected service duration is invalid.');
  }
  const weekday = new Date(`${date}T12:00:00Z`).getUTCDay();
  const rules = await env.DB.prepare(`SELECT start_time, end_time, slot_interval_minutes
    FROM availability_rules WHERE resource_id = ? AND day_of_week = ? AND is_active = 1
    ORDER BY start_time`).bind(resourceId, weekday).all<Json>();
  const dateValue = new Date(`${date}T00:00:00.000Z`);
  const lowerBound = new Date(dateValue.getTime() - 24 * 60 * 60 * 1000).toISOString();
  const upperBound = new Date(dateValue.getTime() + 48 * 60 * 60 * 1000).toISOString();
  const slots = await env.DB.prepare(`SELECT starts_at FROM booking_slots
    WHERE resource_id = ? AND starts_at >= ? AND starts_at < ?`)
    .bind(resourceId, lowerBound, upperBound).all<Json>();
  const reserved = new Set(slots.results.map((row) => String(row.starts_at)));
  const exceptions = await env.DB.prepare(`SELECT starts_at, ends_at, is_available
    FROM availability_exceptions WHERE resource_id = ?
      AND ends_at > ? AND starts_at < ?`)
    .bind(resourceId, lowerBound, upperBound).all<Json>();
  const output: Json[] = [];
  for (const rule of rules.results) {
    const opening = zonedTimeToUtc(date, String(rule.start_time), String(context.timezone));
    const closing = zonedTimeToUtc(date, String(rule.end_time), String(context.timezone));
    const interval = Number(rule.slot_interval_minutes);
    for (let start = opening; start.getTime() + duration * 60000 <= closing.getTime(); start = new Date(start.getTime() + interval * 60000)) {
      const end = new Date(start.getTime() + duration * 60000);
      if (start.getTime() <= Date.now()) continue;
      const units = slotUnits(start, end);
      if (units.some((unit) => reserved.has(unit))) continue;
      const blocked = exceptions.results.some((exception) =>
        Number(exception.is_available) === 0 &&
        new Date(String(exception.starts_at)) < end &&
        new Date(String(exception.ends_at)) > start);
      if (!blocked) output.push({ startsAt: start.toISOString(), endsAt: end.toISOString() });
    }
  }
  return output;
}

async function createBooking(request: Request, env: Env, identity: Identity): Promise<Json> {
  const body = await jsonBody(request);
  const venueId = text(body.venueId, 'venueId');
  const resourceId = text(body.resourceId, 'resourceId');
  const serviceId = text(body.serviceId, 'serviceId');
  const customerName = text(body.customerName, 'customerName', 2, 120);
  const customerEmail = validEmail(text(body.customerEmail, 'customerEmail'));
  const startsAt = validDate(body.startsAt, 'startsAt');
  const endsAt = validDate(body.endsAt, 'endsAt');
  if (startsAt <= new Date() || endsAt <= startsAt) {
    throw new ApiError(400, 'invalid_time', 'Choose a future booking time.');
  }
  const context = await serviceContext(env, resourceId, serviceId);
  if (context.venue_id !== venueId) throw new ApiError(400, 'invalid_service', 'The selected service does not belong to this venue.');
  const minutes = (endsAt.getTime() - startsAt.getTime()) / 60000;
  if (minutes !== context.duration_minutes || minutes % 30 !== 0 || minutes > 480) {
    throw new ApiError(400, 'invalid_duration', 'The selected booking duration is invalid.');
  }
  await assertWithinSchedule(env, context, startsAt, endsAt);

  const id = crypto.randomUUID();
  const reference = `AC-${Date.now().toString(36).toUpperCase()}-${id.slice(0, 4).toUpperCase()}`;
  const timestamp = now();
  const subtotal = Number(context.price);
  const statements: D1PreparedStatement[] = [
    env.DB.prepare(`INSERT INTO bookings(
      id,reference,customer_id,venue_id,resource_id,service_id,starts_at,ends_at,status,
      customer_name,customer_email,customer_phone,notes,subtotal,service_fee,total_amount,
      currency,payment_status,created_at,updated_at)
      VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`).bind(
      id, reference, identity.uid, venueId, resourceId, serviceId,
      startsAt.toISOString(), endsAt.toISOString(), 'confirmed', customerName,
      customerEmail, optionalText(body.customerPhone), optionalText(body.notes),
      subtotal, 0, subtotal, context.currency, 'pay_at_venue', timestamp, timestamp,
    ),
    ...slotUnits(startsAt, endsAt).map((slot) => env.DB.prepare(
      'INSERT INTO booking_slots(booking_id,resource_id,starts_at) VALUES(?,?,?)',
    ).bind(id, resourceId, slot)),
    env.DB.prepare(`INSERT INTO booking_status_history(id,booking_id,to_status,changed_by,created_at)
      VALUES(?,?,?,?,?)`).bind(crypto.randomUUID(), id, 'confirmed', identity.uid, timestamp),
    env.DB.prepare(`INSERT INTO notifications(id,user_id,booking_id,title,body,created_at)
      VALUES(?,?,?,?,?,?)`).bind(crypto.randomUUID(), identity.uid, id, 'Booking confirmed', `Your booking ${reference} is confirmed. Pay at the venue.`, timestamp),
    audit(env, identity.uid, 'booking.created', 'bookings', id, { reference }),
  ];
  try {
    await env.DB.batch(statements);
  } catch (error) {
    if (String(error).toLowerCase().includes('unique')) {
      throw new ApiError(409, 'booking_conflict', 'That time was just booked. Choose another available slot.');
    }
    throw error;
  }
  return bookingById(env, id);
}

async function bookingsForUser(env: Env, uid: string, url: URL): Promise<Json[]> {
  const status = statusFilter(url);
  const result = await env.DB.prepare(`${bookingDetailsSql()}
    WHERE b.customer_id = ? AND (? = '' OR b.status = ?)
    ORDER BY b.starts_at DESC LIMIT 100`).bind(uid, status, status).all();
  return result.results as Json[];
}

async function managedBookings(env: Env, uid: string, profile: Profile, url: URL): Promise<Json[]> {
  const status = statusFilter(url);
  const elevated = isPlatformAdmin(profile);
  const result = await env.DB.prepare(`${bookingDetailsSql()}
    WHERE (? = 1 OR v.owner_id = ? OR EXISTS(
      SELECT 1 FROM venue_staff vs WHERE vs.venue_id = v.id AND vs.user_id = ?))
      AND (? = '' OR b.status = ?)
    ORDER BY b.starts_at DESC LIMIT 100`).bind(elevated ? 1 : 0, uid, uid, status, status).all();
  return result.results as Json[];
}

function bookingDetailsSql(): string {
  return `SELECT b.id,b.reference,b.venue_id AS venueId,v.name AS venueName,
    r.name AS resourceName,s.name AS serviceName,c.name AS sport,
    v.location_name AS locationName,b.starts_at AS startsAt,b.ends_at AS endsAt,
    b.status,b.total_amount AS totalAmount,b.currency,b.customer_name AS customerName,
    b.customer_email AS customerEmail,b.payment_status AS paymentStatus,b.notes
    FROM bookings b JOIN venues v ON v.id=b.venue_id
    JOIN venue_resources r ON r.id=b.resource_id JOIN services s ON s.id=b.service_id
    JOIN service_categories c ON c.id=v.category_id`;
}

async function bookingById(env: Env, id: string): Promise<Json> {
  const row = await env.DB.prepare(`${bookingDetailsSql()} WHERE b.id = ?`).bind(id).first<Json>();
  if (!row) throw new ApiError(404, 'booking_not_found', 'Booking not found.');
  return row;
}

async function cancelBooking(request: Request, env: Env, identity: Identity, profile: Profile, id: string): Promise<Json> {
  const body = await jsonBody(request);
  const booking = await env.DB.prepare(`SELECT b.*,v.owner_id FROM bookings b
    JOIN venues v ON v.id=b.venue_id WHERE b.id=?`).bind(id).first<Json>();
  if (!booking) throw new ApiError(404, 'booking_not_found', 'Booking not found.');
  await requireBookingAccess(env, identity.uid, profile, booking);
  if (!['pending', 'confirmed'].includes(String(booking.status))) {
    throw new ApiError(409, 'invalid_status', 'Only active bookings can be cancelled.');
  }
  if (new Date(String(booking.starts_at)).getTime() - Date.now() < 2 * 60 * 60 * 1000) {
    throw new ApiError(409, 'cancellation_window', 'Bookings cannot be cancelled within two hours of the start time.');
  }
  const timestamp = now();
  await env.DB.batch([
    env.DB.prepare(`UPDATE bookings SET status='cancelled',cancellation_reason=?,updated_at=? WHERE id=?`).bind(optionalText(body.reason), timestamp, id),
    env.DB.prepare('DELETE FROM booking_slots WHERE booking_id=?').bind(id),
    env.DB.prepare(`INSERT INTO booking_status_history(id,booking_id,from_status,to_status,changed_by,reason,created_at)
      VALUES(?,?,?,?,?,?,?)`).bind(crypto.randomUUID(), id, booking.status, 'cancelled', identity.uid, optionalText(body.reason), timestamp),
    env.DB.prepare(`INSERT INTO notifications(id,user_id,booking_id,title,body,created_at)
      VALUES(?,?,?,?,?,?)`).bind(crypto.randomUUID(), booking.customer_id, id, 'Booking cancelled', `Booking ${booking.reference} was cancelled.`, timestamp),
    audit(env, identity.uid, 'booking.cancelled', 'bookings', id, {}),
  ]);
  return bookingById(env, id);
}

async function rescheduleBooking(request: Request, env: Env, identity: Identity, profile: Profile, id: string): Promise<Json> {
  const body = await jsonBody(request);
  const startsAt = validDate(body.startsAt, 'startsAt');
  const endsAt = validDate(body.endsAt, 'endsAt');
  const booking = await env.DB.prepare(`SELECT b.*,v.owner_id FROM bookings b
    JOIN venues v ON v.id=b.venue_id WHERE b.id=?`).bind(id).first<Json>();
  if (!booking) throw new ApiError(404, 'booking_not_found', 'Booking not found.');
  await requireBookingAccess(env, identity.uid, profile, booking);
  if (!['pending', 'confirmed'].includes(String(booking.status))) {
    throw new ApiError(409, 'invalid_status', 'Only active bookings can be rescheduled.');
  }
  if (new Date(String(booking.starts_at)).getTime() - Date.now() < 2 * 60 * 60 * 1000) {
    throw new ApiError(409, 'reschedule_window', 'Bookings cannot be rescheduled within two hours of the start time.');
  }
  const context = await serviceContext(env, String(booking.resource_id), String(booking.service_id));
  if ((endsAt.getTime() - startsAt.getTime()) / 60000 !== context.duration_minutes) {
    throw new ApiError(400, 'invalid_duration', 'The selected booking duration is invalid.');
  }
  await assertWithinSchedule(env, context, startsAt, endsAt);
  const timestamp = now();
  try {
    await env.DB.batch([
      env.DB.prepare('DELETE FROM booking_slots WHERE booking_id=?').bind(id),
      env.DB.prepare('UPDATE bookings SET starts_at=?,ends_at=?,updated_at=? WHERE id=?').bind(startsAt.toISOString(), endsAt.toISOString(), timestamp, id),
      ...slotUnits(startsAt, endsAt).map((slot) => env.DB.prepare(
        'INSERT INTO booking_slots(booking_id,resource_id,starts_at) VALUES(?,?,?)',
      ).bind(id, booking.resource_id, slot)),
      env.DB.prepare(`INSERT INTO booking_status_history(id,booking_id,from_status,to_status,changed_by,reason,created_at)
        VALUES(?,?,?,?,?,?,?)`).bind(crypto.randomUUID(), id, booking.status, booking.status, identity.uid, 'Rescheduled', timestamp),
      env.DB.prepare(`INSERT INTO notifications(id,user_id,booking_id,title,body,created_at)
        VALUES(?,?,?,?,?,?)`).bind(crypto.randomUUID(), booking.customer_id, id, 'Booking rescheduled', `Booking ${booking.reference} has a new time.`, timestamp),
      audit(env, identity.uid, 'booking.rescheduled', 'bookings', id, { startsAt: startsAt.toISOString() }),
    ]);
  } catch (error) {
    if (String(error).toLowerCase().includes('unique')) {
      throw new ApiError(409, 'booking_conflict', 'That time was just booked. Choose another available slot.');
    }
    throw error;
  }
  return bookingById(env, id);
}

async function notifications(env: Env, uid: string): Promise<Json[]> {
  const result = await env.DB.prepare(`SELECT id,title,body,created_at AS createdAt,
    read_at AS readAt,booking_id AS bookingId FROM notifications
    WHERE user_id=? ORDER BY created_at DESC LIMIT 100`).bind(uid).all();
  return result.results as Json[];
}

async function managedVenues(env: Env, uid: string, profile: Profile): Promise<Json[]> {
  const result = await env.DB.prepare(`${venueCatalogSql()}
    WHERE (? = 1 OR v.owner_id=? OR EXISTS(
      SELECT 1 FROM venue_staff vs WHERE vs.venue_id=v.id AND vs.user_id=?))
    ORDER BY v.name LIMIT 100`).bind(isPlatformAdmin(profile) ? 1 : 0, uid, uid).all();
  return result.results as Json[];
}

async function createVenue(request: Request, env: Env, identity: Identity, profile: Profile): Promise<Json> {
  if (profile.role === 'venue_admin') {
    const existing = await env.DB.prepare('SELECT 1 FROM venues WHERE owner_id=? LIMIT 1').bind(identity.uid).first();
    if (existing) throw new ApiError(403, 'venue_limit', 'Venue administrators need platform approval to add another venue.');
  }
  const body = await jsonBody(request);
  const values = await venueInput(env, body);
  const id = crypto.randomUUID();
  const resourceId = crypto.randomUUID();
  const serviceId = crypto.randomUUID();
  const timestamp = now();
  const slug = `${slugify(values.name)}-${id.slice(0, 6)}`;
  const statements: D1PreparedStatement[] = [
    env.DB.prepare(`INSERT INTO venues(id,owner_id,category_id,slug,name,description,location_name,status,created_at,updated_at)
      VALUES(?,?,?,?,?,?,?,?,?,?)`).bind(id, identity.uid, values.categoryId, slug, values.name, values.description, values.locationName, values.status, timestamp, timestamp),
    env.DB.prepare(`INSERT INTO venue_resources(id,venue_id,name,resource_type,created_at,updated_at)
      VALUES(?,?,?,?,?,?)`).bind(resourceId, id, 'Primary facility', 'court', timestamp, timestamp),
    env.DB.prepare(`INSERT INTO services(id,venue_id,category_id,name,duration_minutes,price,currency,created_at,updated_at)
      VALUES(?,?,?,?,?,?,?,?,?)`).bind(serviceId, id, values.categoryId, `${values.sport} booking`, 60, values.price, 'BTN', timestamp, timestamp),
    env.DB.prepare('INSERT INTO service_resources(service_id,resource_id) VALUES(?,?)').bind(serviceId, resourceId),
    ...Array.from({ length: 7 }, (_, day) => env.DB.prepare(`INSERT INTO availability_rules(
      id,resource_id,day_of_week,start_time,end_time,slot_interval_minutes) VALUES(?,?,?,?,?,?)`)
      .bind(crypto.randomUUID(), resourceId, day, '07:00', '22:00', 30)),
    audit(env, identity.uid, 'venue.created', 'venues', id, { name: values.name }),
  ];
  await env.DB.batch(statements);
  return { id };
}

async function updateVenue(request: Request, env: Env, identity: Identity, profile: Profile, id: string): Promise<Json> {
  if (!(await canManageVenue(env, identity.uid, profile, id))) {
    throw new ApiError(403, 'forbidden', 'You do not have permission to update this venue.');
  }
  const values = await venueInput(env, await jsonBody(request));
  const result = await env.DB.prepare(`UPDATE venues SET category_id=?,name=?,description=?,location_name=?,status=?,updated_at=? WHERE id=?`)
    .bind(values.categoryId, values.name, values.description, values.locationName, values.status, now(), id).run();
  if (!result.meta.changes) throw new ApiError(404, 'venue_not_found', 'Venue not found.');
  await env.DB.batch([
    env.DB.prepare('UPDATE services SET category_id=?,price=?,name=?,updated_at=? WHERE venue_id=?')
      .bind(values.categoryId, values.price, `${values.sport} booking`, now(), id),
    audit(env, identity.uid, 'venue.updated', 'venues', id, { name: values.name }),
  ]);
  return { id };
}

async function venueInput(env: Env, body: Json) {
  const name = text(body.name, 'name', 2, 140);
  const sport = text(body.sport, 'sport', 2, 60);
  const description = optionalText(body.description) ?? '';
  const locationName = text(body.locationName, 'locationName', 2, 180);
  const price = number(body.price, 0, 1000000);
  const status = text(body.status, 'status');
  if (!['draft', 'active', 'maintenance', 'offline'].includes(status)) {
    throw new ApiError(400, 'invalid_status', 'Invalid venue status.');
  }
  const category = await env.DB.prepare('SELECT id FROM service_categories WHERE name=? COLLATE NOCASE').bind(sport).first<Json>();
  if (!category) throw new ApiError(400, 'invalid_sport', 'Choose a supported sport category.');
  return { name, sport, description, locationName, price, status, categoryId: String(category.id) };
}

async function updateProfile(request: Request, env: Env, identity: Identity, profile: Profile): Promise<Json> {
  const body = await jsonBody(request);
  const displayName = body.displayName == null ? profile.display_name : text(body.displayName, 'displayName', 2, 120);
  const phone = body.phone == null ? null : optionalText(body.phone);
  const preferences = body.preferences == null ? undefined : JSON.stringify(body.preferences);
  await env.DB.prepare(`UPDATE profiles SET display_name=?,phone=COALESCE(?,phone),
    preferences=COALESCE(?,preferences),updated_at=? WHERE id=?`)
    .bind(displayName, phone, preferences, now(), identity.uid).run();
  const updated = await profileById(env, identity.uid);
  return profileJson(updated);
}

async function serviceContext(env: Env, resourceId: string, serviceId: string): Promise<Json> {
  const row = await env.DB.prepare(`SELECT s.id,s.venue_id,r.id AS resource_id,s.duration_minutes,s.price,s.currency,
    v.timezone,v.status,r.is_active FROM services s
    JOIN service_resources sr ON sr.service_id=s.id JOIN venue_resources r ON r.id=sr.resource_id
    JOIN venues v ON v.id=s.venue_id WHERE s.id=? AND r.id=? AND s.is_active=1 LIMIT 1`)
    .bind(serviceId, resourceId).first<Json>();
  if (!row || row.status !== 'active' || Number(row.is_active) !== 1) {
    throw new ApiError(404, 'service_unavailable', 'This service is not available.');
  }
  return row;
}

async function assertWithinSchedule(env: Env, context: Json, start: Date, end: Date): Promise<void> {
  if (start <= new Date() || end <= start) throw new ApiError(400, 'invalid_time', 'Choose a future booking time.');
  const timezone = String(context.timezone);
  const local = zonedParts(start, timezone);
  const endLocal = zonedParts(end, timezone);
  if (local.date !== endLocal.date) throw new ApiError(400, 'outside_hours', 'Bookings must finish on the same local date.');
  const rule = await env.DB.prepare(`SELECT start_time,end_time,slot_interval_minutes
    FROM availability_rules WHERE resource_id=?
    AND day_of_week=? AND is_active=1 AND start_time<=? AND end_time>=? LIMIT 1`)
    .bind(context.resource_id, local.weekday, local.time, endLocal.time).first<Json>();
  if (!rule) {
    throw new ApiError(409, 'outside_hours', 'That time is outside the venue opening hours.');
  }
  const startMinutes = clockMinutes(local.time);
  const openingMinutes = clockMinutes(String(rule.start_time));
  const interval = Number(rule.slot_interval_minutes);
  if (start.getUTCSeconds() !== 0 || start.getUTCMilliseconds() !== 0 ||
      (startMinutes - openingMinutes) % interval !== 0) {
    throw new ApiError(400, 'invalid_slot', 'Choose one of the available start times.');
  }
  const exception = await env.DB.prepare(`SELECT 1 FROM availability_exceptions ae
    WHERE ae.resource_id=? AND ae.is_available=0 AND ae.ends_at>? AND ae.starts_at<? LIMIT 1`)
    .bind(context.resource_id, start.toISOString(), end.toISOString()).first();
  if (exception) throw new ApiError(409, 'unavailable', 'The venue is unavailable during that time.');
}

async function requireBookingAccess(env: Env, uid: string, profile: Profile, booking: Json): Promise<void> {
  if (booking.customer_id === uid || isPlatformAdmin(profile)) return;
  if (await canManageVenue(env, uid, profile, String(booking.venue_id))) return;
  throw new ApiError(403, 'forbidden', 'You do not have permission to change this booking.');
}

async function canManageVenue(env: Env, uid: string, profile: Profile, venueId: string): Promise<boolean> {
  if (isPlatformAdmin(profile)) return true;
  const row = await env.DB.prepare(`SELECT 1 FROM venues v WHERE v.id=? AND
    (v.owner_id=? OR EXISTS(SELECT 1 FROM venue_staff vs WHERE vs.venue_id=v.id AND vs.user_id=?))`)
    .bind(venueId, uid, uid).first();
  return Boolean(row);
}

function requireAdmin(profile: Profile): void {
  if (!['venue_admin', 'platform_admin', 'super_admin'].includes(profile.role)) {
    throw new ApiError(403, 'admin_required', 'Administrator access is required.');
  }
}

function isPlatformAdmin(profile: Profile): boolean {
  return profile.role === 'platform_admin' || profile.role === 'super_admin';
}

async function syncProfile(env: Env, identity: Identity): Promise<Profile> {
  const timestamp = now();
  await env.DB.prepare(`INSERT INTO profiles(id,email,display_name,created_at,updated_at)
    VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET email=excluded.email,updated_at=excluded.updated_at`)
    .bind(identity.uid, identity.email || `${identity.uid}@anonymous.invalid`, identity.name || 'Member', timestamp, timestamp).run();
  return profileById(env, identity.uid);
}

async function profileById(env: Env, id: string): Promise<Profile> {
  const row = await env.DB.prepare('SELECT id,email,display_name,role FROM profiles WHERE id=?').bind(id).first<Profile>();
  if (!row) throw new ApiError(500, 'profile_missing', 'Your account profile could not be loaded.');
  return row;
}

function profileJson(profile: Profile): Json {
  return { id: profile.id, email: profile.email, displayName: profile.display_name, role: profile.role };
}

async function authenticate(request: Request, env: Env): Promise<Identity> {
  const header = request.headers.get('authorization') ?? '';
  if (!header.startsWith('Bearer ')) throw new ApiError(401, 'auth_required', 'Sign in to continue.');
  const token = header.slice(7);
  const parts = token.split('.');
  if (parts.length !== 3) throw new ApiError(401, 'invalid_token', 'Your session is invalid. Sign in again.');
  const headerJson = decodeJwtPart(parts[0]);
  const payload = decodeJwtPart(parts[1]);
  if (headerJson.alg !== 'RS256' || typeof headerJson.kid !== 'string') throw new ApiError(401, 'invalid_token', 'Your session is invalid.');
  const key = (await firebaseJwks()).find((item) => item.kid === headerJson.kid);
  if (!key) throw new ApiError(401, 'invalid_token', 'Your session signing key is invalid.');
  const cryptoKey = await crypto.subtle.importKey('jwk', key, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
  const signature = base64Url(parts[2]);
  const signedData = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
  const valid = await crypto.subtle.verify(
    'RSASSA-PKCS1-v1_5',
    cryptoKey,
    signature.buffer as ArrayBuffer,
    signedData.buffer as ArrayBuffer,
  );
  const nowSeconds = Math.floor(Date.now() / 1000);
  if (!valid || payload.aud !== env.FIREBASE_PROJECT_ID || payload.iss !== `https://securetoken.google.com/${env.FIREBASE_PROJECT_ID}` || Number(payload.exp) <= nowSeconds || Number(payload.iat) > nowSeconds || typeof payload.sub !== 'string') {
    throw new ApiError(401, 'invalid_token', 'Your session expired or is invalid. Sign in again.');
  }
  const firebase = (payload.firebase ?? {}) as Json;
  return {
    uid: payload.sub,
    email: typeof payload.email === 'string' ? payload.email : '',
    name: typeof payload.name === 'string' ? payload.name : (typeof payload.email === 'string' ? payload.email.split('@')[0] : 'Guest'),
    anonymous: firebase.sign_in_provider === 'anonymous',
  };
}

async function firebaseJwks(): Promise<Json[]> {
  if (firebaseKeys && firebaseKeys.expiresAt > Date.now()) return firebaseKeys.keys;
  const response = await fetch('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com');
  if (!response.ok) throw new ApiError(503, 'auth_unavailable', 'Authentication verification is temporarily unavailable.');
  const body = await response.json<{ keys: Json[] }>();
  const maxAge = Number(/max-age=(\d+)/.exec(response.headers.get('cache-control') ?? '')?.[1] ?? 3600);
  firebaseKeys = { keys: body.keys, expiresAt: Date.now() + maxAge * 1000 };
  return body.keys;
}

function decodeJwtPart(value: string): Json {
  try { return JSON.parse(new TextDecoder().decode(base64Url(value))) as Json; }
  catch { throw new ApiError(401, 'invalid_token', 'Your session is invalid.'); }
}

function base64Url(value: string): Uint8Array {
  const base64 = value.replace(/-/g, '+').replace(/_/g, '/').padEnd(Math.ceil(value.length / 4) * 4, '=');
  const binary = atob(base64);
  return Uint8Array.from(binary, (char) => char.charCodeAt(0));
}

function slotUnits(start: Date, end: Date): string[] {
  const units: string[] = [];
  for (let value = start.getTime(); value < end.getTime(); value += 30 * 60000) {
    units.push(new Date(value).toISOString());
  }
  return units;
}

function zonedTimeToUtc(date: string, time: string, timezone: string): Date {
  const desired = Date.parse(`${date}T${time}:00Z`);
  let guess = desired;
  for (let attempt = 0; attempt < 2; attempt++) {
    const parts = zonedParts(new Date(guess), timezone);
    const rendered = Date.parse(`${parts.date}T${parts.time}:00Z`);
    guess += desired - rendered;
  }
  return new Date(guess);
}

function zonedParts(value: Date, timezone: string): { date: string; time: string; weekday: number } {
  const formatter = new Intl.DateTimeFormat('en-CA', {
    timeZone: timezone, year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', hourCycle: 'h23', weekday: 'short',
  });
  const parts = Object.fromEntries(formatter.formatToParts(value).map((part) => [part.type, part.value]));
  const weekday = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].indexOf(parts.weekday);
  return { date: `${parts.year}-${parts.month}-${parts.day}`, time: `${parts.hour}:${parts.minute}`, weekday };
}

function clockMinutes(value: string): number {
  const [hour, minute] = value.split(':').map(Number);
  return hour * 60 + minute;
}

function audit(env: Env, actor: string, action: string, table: string, entity: string, details: Json): D1PreparedStatement {
  return env.DB.prepare(`INSERT INTO audit_log(id,actor_id,action,entity_table,entity_id,details,created_at)
    VALUES(?,?,?,?,?,?,?)`).bind(crypto.randomUUID(), actor, action, table, entity, JSON.stringify(details), now());
}

function statusFilter(url: URL): string {
  const status = url.searchParams.get('status') ?? '';
  if (status && !['pending', 'confirmed', 'completed', 'cancelled', 'rejected', 'no_show'].includes(status)) {
    throw new ApiError(400, 'invalid_status', 'Invalid booking status.');
  }
  return status;
}

async function jsonBody(request: Request): Promise<Json> {
  try {
    const value = await request.json<unknown>();
    if (!value || Array.isArray(value) || typeof value !== 'object') throw new Error();
    return value as Json;
  } catch {
    throw new ApiError(400, 'invalid_json', 'Send a valid JSON request body.');
  }
}

function text(value: unknown, field: string, minimum = 1, maximum = 500): string {
  if (typeof value !== 'string' || value.trim().length < minimum || value.trim().length > maximum) {
    throw new ApiError(400, 'invalid_input', `Enter a valid ${field}.`);
  }
  return value.trim();
}

function optionalText(value: unknown): string | null {
  if (value == null) return null;
  if (typeof value !== 'string') throw new ApiError(400, 'invalid_input', 'Invalid text value.');
  const output = value.trim();
  return output ? output.slice(0, 1000) : null;
}

function validEmail(value: string): string {
  const email = value.toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new ApiError(400, 'invalid_email', 'Enter a valid email address.');
  return email;
}

function validDate(value: unknown, field: string): Date {
  if (typeof value !== 'string') throw new ApiError(400, 'invalid_time', `Enter a valid ${field}.`);
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) throw new ApiError(400, 'invalid_time', `Enter a valid ${field}.`);
  return date;
}

function number(value: unknown, minimum: number, maximum: number): number {
  const output = Number(value);
  if (!Number.isFinite(output) || output < minimum || output > maximum) throw new ApiError(400, 'invalid_number', 'Enter a valid amount.');
  return output;
}

function integer(value: unknown, minimum: number, maximum: number): number {
  const output = Number(value);
  if (!Number.isInteger(output) || output < minimum || output > maximum) throw new ApiError(400, 'invalid_number', 'Enter a valid whole number.');
  return output;
}

function requiredQuery(url: URL, name: string): string {
  const value = url.searchParams.get(name)?.trim();
  if (!value) throw new ApiError(400, 'missing_parameter', `Missing ${name}.`);
  return value;
}

function slugify(value: string): string {
  return value.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 80) || 'venue';
}

function now(): string { return new Date().toISOString(); }

function normalizeError(error: unknown): ApiError {
  if (error instanceof ApiError) return error;
  console.error(error);
  return new ApiError(500, 'internal_error', 'The server could not complete the request.');
}

function corsHeaders(origin: string | null, configured: string): Record<string, string> {
  const allowed = configured.split(',').map((item) => item.trim()).filter(Boolean);
  const allowOrigin = !origin || allowed.length === 0 || allowed.includes(origin) ? (origin ?? '*') : '';
  return {
    ...(allowOrigin ? { 'access-control-allow-origin': allowOrigin } : {}),
    'access-control-allow-headers': 'authorization,content-type',
    'access-control-allow-methods': 'GET,POST,PUT,PATCH,OPTIONS',
    'access-control-max-age': '86400',
    vary: 'Origin',
  };
}

function reply(value: unknown, status: number, cors: Record<string, string>): Response {
  return Response.json(value, { status, headers: { ...cors, 'cache-control': 'no-store', 'x-content-type-options': 'nosniff' } });
}
