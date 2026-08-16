import 'dart:io';

import 'package:booking_phase/data/app_backend.dart';
import 'package:booking_phase/data/preview_backend.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('booking repository persists and cancels a reservation', () async {
    final backend = PreviewBackend();
    final venue = await backend.venueBySlug('grand-slam-indoor-court');
    final date = DateTime(2026, 8, 14);
    final slots = await backend.getAvailability(
      resourceId: venue.resourceId,
      serviceId: venue.serviceId,
      date: date,
      durationMinutes: 60,
    );

    final booking = await backend.createBooking(
      BookingRequest(
        venueId: venue.id,
        resourceId: venue.resourceId,
        serviceId: venue.serviceId,
        startsAt: slots.first.startsAt,
        endsAt: slots.first.endsAt,
        customerName: 'Test Member',
        customerEmail: 'member@example.com',
      ),
    );

    expect((await backend.getMyBookings()).single.id, booking.id);
    await backend.cancelBooking(booking.id, reason: 'Test cancellation');
    expect(
      (await backend.getMyBookings()).single.status,
      BookingStatus.cancelled,
    );
  });

  test(
    'booking repository rejects an overlapping active reservation',
    () async {
      final backend = PreviewBackend();
      final venue = await backend.venueBySlug('grand-slam-indoor-court');
      final request = BookingRequest(
        venueId: venue.id,
        resourceId: venue.resourceId,
        serviceId: venue.serviceId,
        startsAt: DateTime(2026, 8, 14, 10),
        endsAt: DateTime(2026, 8, 14, 11),
        customerName: 'Test Member',
        customerEmail: 'member@example.com',
      );
      await backend.createBooking(request);

      await expectLater(
        backend.createBooking(request),
        throwsA(
          isA<BackendException>().having(
            (error) => error.code,
            'code',
            '23P01',
          ),
        ),
      );
    },
  );

  test('D1 migration and Worker contain atomic booking controls', () {
    final migration = File(
      'cloudflare/migrations/0001_initial.sql',
    ).readAsStringSync();
    final worker = File('cloudflare/src/index.ts').readAsStringSync();

    expect(migration, contains('CREATE TABLE booking_slots'));
    expect(migration, contains('PRIMARY KEY (resource_id, starts_at)'));
    expect(migration, contains('CHECK (ends_at > starts_at)'));
    expect(worker, contains('await env.DB.batch(statements)'));
    expect(worker, contains('booking_conflict'));
    expect(worker, contains('requireBookingAccess'));
    expect(worker, contains('firebaseJwks'));
  });
}
