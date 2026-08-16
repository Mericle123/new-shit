import 'app_backend.dart';

/// Deterministic local data used only by widget tests and explicit preview
/// builds. Production entry points never select this backend implicitly.
class PreviewBackend implements AppBackend {
  PreviewBackend();

  final List<BookingRecord> _bookings = [];

  static const _venue = VenueRecord(
    id: '10000000-0000-0000-0000-000000000001',
    resourceId: '20000000-0000-0000-0000-000000000001',
    serviceId: '30000000-0000-0000-0000-000000000001',
    slug: 'grand-slam-indoor-court',
    name: 'Grand Slam Indoor Court',
    sport: 'Tennis',
    location: 'Athletic Commons Sports Center',
    timezone: 'Asia/Thimphu',
    currency: 'BTN',
    price: 40,
    rating: 4.9,
    status: 'active',
  );

  @override
  bool get isProduction => false;

  @override
  Future<List<VenueRecord>> findVenues({
    String? query,
    String? sport,
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) async => [_venue];

  @override
  Future<VenueRecord> venueBySlug(String slug) async => _venue;

  @override
  Future<List<AvailabilitySlot>> getAvailability({
    required String resourceId,
    required String serviceId,
    required DateTime date,
    required int durationMinutes,
  }) async {
    final day = DateTime(date.year, date.month, date.day);
    return [10, 11, 12, 14, 15, 16]
        .map(
          (hour) => AvailabilitySlot(
            startsAt: day.add(Duration(hours: hour)),
            endsAt: day.add(Duration(hours: hour, minutes: durationMinutes)),
          ),
        )
        .toList();
  }

  @override
  Future<BookingRecord> createBooking(BookingRequest request) async {
    final overlaps = _bookings.any(
      (booking) =>
          booking.resourceName == 'Court 1' &&
          {
            BookingStatus.pending,
            BookingStatus.confirmed,
          }.contains(booking.status) &&
          request.startsAt.isBefore(booking.endsAt) &&
          request.endsAt.isAfter(booking.startsAt),
    );
    if (overlaps) {
      throw const BackendException(
        'That time was just booked. Choose another available slot.',
        code: '23P01',
      );
    }
    final booking = BookingRecord(
      id: 'preview-${_bookings.length + 1}',
      reference: 'AC-${98234 + _bookings.length}',
      venueId: request.venueId,
      venueName: _venue.name,
      resourceName: 'Court 1',
      serviceName: 'Court booking',
      sport: _venue.sport,
      location: _venue.location,
      startsAt: request.startsAt,
      endsAt: request.endsAt,
      status: BookingStatus.confirmed,
      amount: _venue.price,
      currency: _venue.currency,
      customerName: request.customerName,
      customerEmail: request.customerEmail,
      paymentStatus: 'unpaid',
      notes: request.notes,
    );
    _bookings.add(booking);
    return booking;
  }

  @override
  Future<List<BookingRecord>> getMyBookings({BookingStatus? status}) async =>
      _bookings
          .where((item) => status == null || item.status == status)
          .toList();

  @override
  Future<List<BookingRecord>> getManagedBookings({BookingStatus? status}) =>
      getMyBookings(status: status);

  @override
  Future<void> cancelBooking(String bookingId, {String? reason}) async {
    final index = _bookings.indexWhere((item) => item.id == bookingId);
    if (index < 0) throw const BackendException('Booking not found.');
    final old = _bookings[index];
    _bookings[index] = _copyBooking(old, status: BookingStatus.cancelled);
  }

  @override
  Future<BookingRecord> rescheduleBooking({
    required String bookingId,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    final index = _bookings.indexWhere((item) => item.id == bookingId);
    if (index < 0) throw const BackendException('Booking not found.');
    final updated = _copyBooking(
      _bookings[index],
      startsAt: startsAt,
      endsAt: endsAt,
    );
    _bookings[index] = updated;
    return updated;
  }

  BookingRecord _copyBooking(
    BookingRecord old, {
    BookingStatus? status,
    DateTime? startsAt,
    DateTime? endsAt,
  }) => BookingRecord(
    id: old.id,
    reference: old.reference,
    venueId: old.venueId,
    venueName: old.venueName,
    resourceName: old.resourceName,
    serviceName: old.serviceName,
    sport: old.sport,
    location: old.location,
    startsAt: startsAt ?? old.startsAt,
    endsAt: endsAt ?? old.endsAt,
    status: status ?? old.status,
    amount: old.amount,
    currency: old.currency,
    customerName: old.customerName,
    customerEmail: old.customerEmail,
    paymentStatus: old.paymentStatus,
    notes: old.notes,
  );

  @override
  Future<List<AppNotification>> getNotifications() async => const [];

  @override
  Future<void> markAllNotificationsRead() async {}

  @override
  Future<void> updateProfile({
    required String displayName,
    String? phone,
    Map<String, Object?>? preferences,
  }) async {}

  @override
  Future<List<VenueRecord>> getManagedVenues() async => [_venue];

  @override
  Future<void> saveVenue(VenueRecord venue) async {}
}
