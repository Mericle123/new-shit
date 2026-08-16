import 'dart:math' as math;

import 'app_backend.dart';
import 'cloudflare_api_client.dart';

class CloudflareAppBackend implements AppBackend {
  const CloudflareAppBackend(this._api);

  final CloudflareApiClient _api;

  @override
  bool get isProduction => true;

  @override
  Future<List<VenueRecord>> findVenues({
    String? query,
    String? sport,
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) async {
    final data = await _api.request(
      'GET',
      '/venues',
      query: {'query': query?.trim(), 'sport': sport},
    );
    final venues = (data! as List)
        .map((row) => _venue(_json(row)))
        .map((venue) {
          if (latitude == null || longitude == null) return venue;
          if (venue.latitude == null || venue.longitude == null) return venue;
          return _copyVenue(
            venue,
            distanceKm: _distanceKm(
              latitude,
              longitude,
              venue.latitude!,
              venue.longitude!,
            ),
          );
        })
        .where((venue) {
          if (latitude == null || longitude == null || radiusKm == null) {
            return true;
          }
          return venue.distanceKm != null && venue.distanceKm! <= radiusKm;
        })
        .toList();
    if (latitude != null && longitude != null) {
      venues.sort(
        (a, b) => (a.distanceKm ?? double.infinity).compareTo(
          b.distanceKm ?? double.infinity,
        ),
      );
    }
    return venues;
  }

  @override
  Future<VenueRecord> venueBySlug(String slug) async =>
      _venue(_json(await _api.request('GET', '/venues/$slug')));

  @override
  Future<List<AvailabilitySlot>> getAvailability({
    required String resourceId,
    required String serviceId,
    required DateTime date,
    required int durationMinutes,
  }) async {
    final data = await _api.request(
      'GET',
      '/availability',
      query: {
        'resourceId': resourceId,
        'serviceId': serviceId,
        'date': _dateOnly(date),
        'durationMinutes': durationMinutes.toString(),
      },
    );
    return (data! as List)
        .map((row) {
          final json = _json(row);
          return AvailabilitySlot(
            startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
            endsAt: DateTime.parse(json['endsAt'] as String).toLocal(),
          );
        })
        .toList(growable: false);
  }

  @override
  Future<BookingRecord> createBooking(BookingRequest request) async => _booking(
    _json(
      await _api.request(
        'POST',
        '/bookings',
        authenticated: true,
        allowAnonymous: true,
        body: {
          'venueId': request.venueId,
          'resourceId': request.resourceId,
          'serviceId': request.serviceId,
          'startsAt': request.startsAt.toUtc().toIso8601String(),
          'endsAt': request.endsAt.toUtc().toIso8601String(),
          'customerName': request.customerName.trim(),
          'customerEmail': request.customerEmail.trim().toLowerCase(),
          'customerPhone': request.customerPhone?.trim(),
          'notes': request.notes?.trim(),
        },
      ),
    ),
  );

  @override
  Future<List<BookingRecord>> getMyBookings({BookingStatus? status}) =>
      _bookings('/bookings/mine', status);

  @override
  Future<List<BookingRecord>> getManagedBookings({BookingStatus? status}) =>
      _bookings('/admin/bookings', status);

  Future<List<BookingRecord>> _bookings(
    String path,
    BookingStatus? status,
  ) async {
    final data = await _api.request(
      'GET',
      path,
      authenticated: true,
      query: {'status': status?.databaseValue},
    );
    return (data! as List)
        .map((row) => _booking(_json(row)))
        .toList(growable: false);
  }

  @override
  Future<void> cancelBooking(String bookingId, {String? reason}) async {
    await _api.request(
      'POST',
      '/bookings/$bookingId/cancel',
      authenticated: true,
      body: {'reason': reason?.trim()},
    );
  }

  @override
  Future<BookingRecord> rescheduleBooking({
    required String bookingId,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async => _booking(
    _json(
      await _api.request(
        'POST',
        '/bookings/$bookingId/reschedule',
        authenticated: true,
        body: {
          'startsAt': startsAt.toUtc().toIso8601String(),
          'endsAt': endsAt.toUtc().toIso8601String(),
        },
      ),
    ),
  );

  @override
  Future<List<AppNotification>> getNotifications() async {
    final data = await _api.request(
      'GET',
      '/notifications',
      authenticated: true,
    );
    return (data! as List)
        .map((row) {
          final json = _json(row);
          return AppNotification(
            id: json['id'] as String,
            title: json['title'] as String,
            body: json['body'] as String,
            createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
            readAt: json['readAt'] == null
                ? null
                : DateTime.parse(json['readAt'] as String).toLocal(),
            bookingId: json['bookingId'] as String?,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<void> markAllNotificationsRead() => _api
      .request('POST', '/notifications/read-all', authenticated: true)
      .then((_) {});

  @override
  Future<void> updateProfile({
    required String displayName,
    String? phone,
    Map<String, Object?>? preferences,
  }) => _api
      .request(
        'PATCH',
        '/profile',
        authenticated: true,
        body: {
          'displayName': displayName.trim(),
          'phone': phone?.trim(),
          'preferences': ?preferences,
        },
      )
      .then((_) {});

  @override
  Future<List<VenueRecord>> getManagedVenues() async {
    final data = await _api.request(
      'GET',
      '/admin/venues',
      authenticated: true,
    );
    return (data! as List)
        .map((row) => _venue(_json(row)))
        .toList(growable: false);
  }

  @override
  Future<void> saveVenue(VenueRecord venue) => _api
      .request(
        venue.id.isEmpty ? 'POST' : 'PUT',
        venue.id.isEmpty ? '/admin/venues' : '/admin/venues/${venue.id}',
        authenticated: true,
        body: {
          'name': venue.name.trim(),
          'sport': venue.sport,
          'description': venue.description.trim(),
          'locationName': venue.location.trim(),
          'price': venue.price,
          'status': venue.status,
        },
      )
      .then((_) {});

  VenueRecord _venue(Map<String, dynamic> row) => VenueRecord(
    id: row['id'] as String,
    resourceId: row['resourceId'] as String,
    serviceId: row['serviceId'] as String,
    slug: row['slug'] as String,
    name: row['name'] as String,
    sport: row['sport'] as String,
    location: row['locationName'] as String,
    timezone: row['timezone'] as String,
    currency: row['currency'] as String,
    price: (row['price'] as num).toDouble(),
    rating: (row['rating'] as num?)?.toDouble() ?? 0,
    status: row['status'] as String,
    description: row['description'] as String? ?? '',
    latitude: (row['latitude'] as num?)?.toDouble(),
    longitude: (row['longitude'] as num?)?.toDouble(),
  );

  VenueRecord _copyVenue(VenueRecord venue, {required double distanceKm}) =>
      VenueRecord(
        id: venue.id,
        resourceId: venue.resourceId,
        serviceId: venue.serviceId,
        slug: venue.slug,
        name: venue.name,
        sport: venue.sport,
        location: venue.location,
        timezone: venue.timezone,
        currency: venue.currency,
        price: venue.price,
        rating: venue.rating,
        status: venue.status,
        description: venue.description,
        latitude: venue.latitude,
        longitude: venue.longitude,
        distanceKm: distanceKm,
      );

  BookingRecord _booking(Map<String, dynamic> row) => BookingRecord(
    id: row['id'] as String,
    reference: row['reference'] as String,
    venueId: row['venueId'] as String,
    venueName: row['venueName'] as String,
    resourceName: row['resourceName'] as String,
    serviceName: row['serviceName'] as String,
    sport: row['sport'] as String,
    location: row['locationName'] as String,
    startsAt: DateTime.parse(row['startsAt'] as String).toLocal(),
    endsAt: DateTime.parse(row['endsAt'] as String).toLocal(),
    status: BookingStatusValue.parse(row['status'] as String),
    amount: (row['totalAmount'] as num).toDouble(),
    currency: row['currency'] as String,
    customerName: row['customerName'] as String,
    customerEmail: row['customerEmail'] as String,
    paymentStatus: row['paymentStatus'] as String,
    notes: row['notes'] as String?,
  );

  double _distanceKm(
    double fromLatitude,
    double fromLongitude,
    double toLatitude,
    double toLongitude,
  ) {
    const earthRadiusKm = 6371.0;
    final latitudeDelta = _radians(toLatitude - fromLatitude);
    final longitudeDelta = _radians(toLongitude - fromLongitude);
    final a =
        math.sin(latitudeDelta / 2) * math.sin(latitudeDelta / 2) +
        math.cos(_radians(fromLatitude)) *
            math.cos(_radians(toLatitude)) *
            math.sin(longitudeDelta / 2) *
            math.sin(longitudeDelta / 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _radians(double degrees) => degrees * math.pi / 180;

  Map<String, dynamic> _json(Object? value) =>
      Map<String, dynamic>.from(value! as Map);

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
