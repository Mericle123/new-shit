import 'package:flutter/foundation.dart';

enum BookingStatus {
  pending,
  confirmed,
  completed,
  cancelled,
  rejected,
  noShow,
}

extension BookingStatusValue on BookingStatus {
  String get databaseValue => switch (this) {
    BookingStatus.noShow => 'no_show',
    _ => name,
  };

  static BookingStatus parse(String value) => BookingStatus.values.firstWhere(
    (status) => status.databaseValue == value,
    orElse: () => BookingStatus.pending,
  );
}

@immutable
class VenueRecord {
  const VenueRecord({
    required this.id,
    required this.resourceId,
    required this.serviceId,
    required this.slug,
    required this.name,
    required this.sport,
    required this.location,
    required this.timezone,
    required this.currency,
    required this.price,
    required this.rating,
    required this.status,
    this.description = '',
    this.latitude,
    this.longitude,
    this.distanceKm,
  });

  final String id;
  final String resourceId;
  final String serviceId;
  final String slug;
  final String name;
  final String sport;
  final String location;
  final String timezone;
  final String currency;
  final double price;
  final double rating;
  final String status;
  final String description;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
}

@immutable
class AvailabilitySlot {
  const AvailabilitySlot({required this.startsAt, required this.endsAt});

  final DateTime startsAt;
  final DateTime endsAt;
}

@immutable
class BookingRequest {
  const BookingRequest({
    required this.venueId,
    required this.resourceId,
    required this.serviceId,
    required this.startsAt,
    required this.endsAt,
    required this.customerName,
    required this.customerEmail,
    this.customerPhone,
    this.notes,
  });

  final String venueId;
  final String resourceId;
  final String serviceId;
  final DateTime startsAt;
  final DateTime endsAt;
  final String customerName;
  final String customerEmail;
  final String? customerPhone;
  final String? notes;
}

@immutable
class BookingRecord {
  const BookingRecord({
    required this.id,
    required this.reference,
    required this.venueId,
    required this.venueName,
    required this.resourceName,
    required this.serviceName,
    required this.sport,
    required this.location,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.amount,
    required this.currency,
    required this.customerName,
    required this.customerEmail,
    required this.paymentStatus,
    this.notes,
  });

  final String id;
  final String reference;
  final String venueId;
  final String venueName;
  final String resourceName;
  final String serviceName;
  final String sport;
  final String location;
  final DateTime startsAt;
  final DateTime endsAt;
  final BookingStatus status;
  final double amount;
  final String currency;
  final String customerName;
  final String customerEmail;
  final String paymentStatus;
  final String? notes;
}

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.readAt,
    this.bookingId,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;
  final String? bookingId;
}

abstract interface class AppBackend {
  bool get isProduction;

  Future<List<VenueRecord>> findVenues({
    String? query,
    String? sport,
    double? latitude,
    double? longitude,
    double? radiusKm,
  });
  Future<VenueRecord> venueBySlug(String slug);
  Future<List<AvailabilitySlot>> getAvailability({
    required String resourceId,
    required String serviceId,
    required DateTime date,
    required int durationMinutes,
  });
  Future<BookingRecord> createBooking(BookingRequest request);
  Future<List<BookingRecord>> getMyBookings({BookingStatus? status});
  Future<List<BookingRecord>> getManagedBookings({BookingStatus? status});
  Future<void> cancelBooking(String bookingId, {String? reason});
  Future<BookingRecord> rescheduleBooking({
    required String bookingId,
    required DateTime startsAt,
    required DateTime endsAt,
  });
  Future<List<AppNotification>> getNotifications();
  Future<void> markAllNotificationsRead();
  Future<void> updateProfile({
    required String displayName,
    String? phone,
    Map<String, Object?>? preferences,
  });
  Future<List<VenueRecord>> getManagedVenues();
  Future<void> saveVenue(VenueRecord venue);
}

class BackendException implements Exception {
  const BackendException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}
