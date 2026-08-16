import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_ui.dart';
import 'auth.dart';
import 'data/app_backend.dart';
import 'data/app_scope.dart';

String _profileDate(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _profileTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.onNavigate,
    required this.session,
    this.onLogout,
  });

  final ValueChanged<int> onNavigate;
  final AppSession session;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _ProfileBottomBar(onNavigate: onNavigate),
      body: _ScaledBody(
        childBuilder: (height) => Column(
          children: [
            _ProfileHeader(
              onSettings: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsScreen(
                      onNavigate: onNavigate,
                      onLogout: onLogout,
                      session: session,
                    ),
                    settings: const RouteSettings(name: 'profile-settings'),
                  ),
                );
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: SizedBox(
                  width: 390,
                  height: 1140,
                  child: _ProfileContent(session: session),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onNavigate,
    this.onLogout,
    this.session = const AppSession.member(),
  });

  final ValueChanged<int> onNavigate;
  final VoidCallback? onLogout;
  final AppSession session;

  void _navigateToTab(BuildContext context, int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    onNavigate(index);
  }

  void _openDetail(BuildContext context, _SettingsDestination destination) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SettingsDetailScreen(
          destination: destination,
          onNavigate: onNavigate,
          session: session,
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.logout_rounded,
          color: Color(0xFFBE1616),
          size: 30,
        ),
        title: const Text('Log out?'),
        content: const Text(
          'You can sign back in at any time. Your saved grounds and preferences will remain available.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFBE1616),
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      if (onLogout != null) {
        onLogout!();
      } else {
        onNavigate(0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _ProfileBottomBar(
        onNavigate: (index) => _navigateToTab(context, index),
      ),
      body: _ScaledBody(
        childBuilder: (height) => Column(
          children: [
            _SettingsHeader(onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: SizedBox(
                  width: 390,
                  height: 1196,
                  child: _SettingsContent(
                    onOpen: (destination) => _openDetail(context, destination),
                    onLogout: () => _confirmLogout(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScaledBody extends StatelessWidget {
  const _ScaledBody({required this.childBuilder});

  final Widget Function(double height) childBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const designWidth = 390.0;
        final scale = constraints.maxWidth / designWidth;
        final designHeight = constraints.maxHeight / scale;
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: designWidth,
                height: designHeight,
                child: childBuilder(designHeight),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: Color(0xFFF7F9FB),
        border: Border(bottom: BorderSide(color: Color(0xFFC9D3CE), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Open settings',
            onPressed: onSettings,
            padding: const EdgeInsets.only(left: 14),
            icon: const Icon(
              Icons.menu_rounded,
              color: Color(0xFF007B57),
              size: 24,
            ),
          ),
          const SizedBox(width: 2),
          const Expanded(
            child: Text(
              'Athletic Commons',
              style: TextStyle(
                color: Color(0xFF007B57),
                fontSize: 23,
                letterSpacing: -0.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: onSettings,
            icon: const Icon(
              Icons.settings_outlined,
              color: Color(0xFF43504B),
              size: 23,
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 2, right: 15),
            child: SizedBox(
              width: 32,
              height: 32,
              child: ClipOval(
                child: _ProfileReferenceCrop(
                  source: Rect.fromLTWH(411, 98, 33, 33),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: Color(0xFFF7F9FB),
        border: Border(bottom: BorderSide(color: Color(0xFFC9D3CE), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            padding: const EdgeInsets.only(left: 15),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Color(0xFF232725),
              size: 24,
            ),
          ),
          const SizedBox(width: 7),
          const Text(
            'Settings',
            style: TextStyle(
              color: Color(0xFF202422),
              fontSize: 25,
              letterSpacing: -0.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileContent extends StatefulWidget {
  const _ProfileContent({required this.session});

  final AppSession session;

  @override
  State<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends State<_ProfileContent> {
  int _selectedBookingTab = 0;
  List<BookingRecord>? _bookings;
  Object? _bookingError;
  var _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (AppScope.of(context).isProduction) _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final bookings = await AppScope.of(context).getMyBookings();
      if (mounted) setState(() => _bookings = bookings);
    } catch (error) {
      if (mounted) setState(() => _bookingError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final production = AppScope.of(context).isProduction;
    final bookingCount = production ? (_bookings?.length ?? 0) : 42;
    final totalHours = production
        ? (_bookings?.fold<int>(
                0,
                (total, booking) =>
                    total + booking.endsAt.difference(booking.startsAt).inHours,
              ) ??
              0)
        : 128;
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF6F8FA))),
        Positioned(
          top: 24,
          left: 137,
          child: Container(
            width: 116,
            height: 116,
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x25000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const ClipOval(
              child: _ProfileReferenceCrop(
                source: Rect.fromLTWH(204, 182, 123, 125),
              ),
            ),
          ),
        ),
        Positioned(
          top: 99,
          left: 218,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF007B57),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: const Icon(
              Icons.verified_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
        ),
        Positioned(
          top: 161,
          left: 0,
          right: 0,
          child: Text(
            widget.session.displayName,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF202422),
              fontSize: 24,
              letterSpacing: -0.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Positioned(
          top: 210,
          left: 16,
          child: _StatCard(
            icon: Icons.event_available_outlined,
            value: '$bookingCount',
            label: 'BOOKINGS',
          ),
        ),
        Positioned(
          top: 210,
          right: 16,
          child: _StatCard(
            icon: Icons.schedule_rounded,
            value: '$totalHours',
            label: 'TOTAL HOURS',
          ),
        ),
        Positioned(
          left: 16,
          top: 365,
          width: 357,
          child: _BookingTabs(
            selectedIndex: _selectedBookingTab,
            onSelected: (index) {
              setState(() => _selectedBookingTab = index);
            },
          ),
        ),
        Positioned(
          left: 17,
          top: 414,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.035, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: _selectedBookingTab == 0
                ? _ProfileBookingList(
                    key: ValueKey('upcoming'),
                    history: false,
                    backendRecords: production ? _bookings : null,
                    useBackend: production,
                    error: _bookingError,
                    onRetry: _loadBookings,
                  )
                : _ProfileBookingList(
                    key: ValueKey('history'),
                    history: true,
                    backendRecords: production ? _bookings : null,
                    useBackend: production,
                    error: _bookingError,
                    onRetry: _loadBookings,
                  ),
          ),
        ),
        const Positioned(
          left: 16,
          top: 746,
          child: Text(
            'My Membership',
            style: TextStyle(
              color: Color(0xFF202422),
              fontSize: 24,
              height: 1.1,
              letterSpacing: -0.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Positioned(
          left: 16,
          top: 776,
          child: Text(
            "Favorite grounds you've played at",
            style: TextStyle(color: Color(0xFF4E5853), fontSize: 14),
          ),
        ),
        const Positioned(
          left: 0,
          top: 814,
          right: 0,
          height: 294,
          child: _MembershipRow(),
        ),
      ],
    );
  }
}

class _ProfileBookingList extends StatelessWidget {
  const _ProfileBookingList({
    super.key,
    required this.history,
    required this.useBackend,
    required this.backendRecords,
    required this.error,
    required this.onRetry,
  });

  final bool history;
  final bool useBackend;
  final List<BookingRecord>? backendRecords;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (useBackend && error != null) {
      return SizedBox(
        width: 356,
        child: Column(
          children: [
            Text(error.toString(), textAlign: TextAlign.center),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (useBackend && backendRecords == null) {
      return const SizedBox(
        width: 356,
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final records = useBackend
        ? backendRecords!
              .where(
                (booking) => history
                    ? !{
                        BookingStatus.pending,
                        BookingStatus.confirmed,
                      }.contains(booking.status)
                    : {
                        BookingStatus.pending,
                        BookingStatus.confirmed,
                      }.contains(booking.status),
              )
              .map(_MemberBookingRecord.fromBackend)
              .toList()
        : history
        ? _MemberBookingRecord.historyRecords
        : _MemberBookingRecord.upcomingRecords;
    if (records.isEmpty) {
      return SizedBox(
        width: 356,
        height: 110,
        child: Center(
          child: Text(
            history ? 'No past bookings yet.' : 'No upcoming bookings.',
          ),
        ),
      );
    }
    return Column(
      children: List.generate(records.length * 2 - 1, (index) {
        if (index.isOdd) {
          return const SizedBox(height: 11);
        }
        final record = records[index ~/ 2];
        return _ProfileRecordCard(
          record: record,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _BookingRecordDetailScreen(record: record),
              settings: RouteSettings(name: 'booking-${record.reference}'),
            ),
          ),
        );
      }),
    );
  }
}

enum _MemberBookingState { confirmed, completed, cancelled }

extension on _MemberBookingState {
  String get label => switch (this) {
    _MemberBookingState.confirmed => 'CONFIRMED',
    _MemberBookingState.completed => 'COMPLETED',
    _MemberBookingState.cancelled => 'CANCELLED',
  };

  Color get color => switch (this) {
    _MemberBookingState.confirmed => const Color(0xFF007B57),
    _MemberBookingState.completed => const Color(0xFF5C6A63),
    _MemberBookingState.cancelled => const Color(0xFFB72A2A),
  };
}

class _MemberBookingRecord {
  const _MemberBookingRecord({
    required this.imageSource,
    required this.sport,
    required this.area,
    required this.venue,
    required this.date,
    required this.time,
    required this.location,
    required this.reference,
    required this.status,
    required this.amount,
    required this.transaction,
    required this.paymentMethod,
    required this.notes,
    this.featured = false,
    this.backendId,
  });

  final Rect imageSource;
  final String sport;
  final String area;
  final String venue;
  final String date;
  final String time;
  final String location;
  final String reference;
  final _MemberBookingState status;
  final double amount;
  final String transaction;
  final String paymentMethod;
  final String notes;
  final bool featured;
  final String? backendId;

  factory _MemberBookingRecord.fromBackend(BookingRecord booking) {
    return _MemberBookingRecord(
      imageSource: const Rect.fromLTWH(87, 674, 128, 143),
      sport: booking.sport.toUpperCase(),
      area: booking.resourceName.toUpperCase(),
      venue: booking.venueName,
      date: _profileDate(booking.startsAt),
      time:
          '${_profileTime(booking.startsAt)} – ${_profileTime(booking.endsAt)}',
      location: booking.location,
      reference: booking.reference,
      status: switch (booking.status) {
        BookingStatus.completed => _MemberBookingState.completed,
        BookingStatus.cancelled ||
        BookingStatus.rejected ||
        BookingStatus.noShow => _MemberBookingState.cancelled,
        _ => _MemberBookingState.confirmed,
      },
      amount: booking.amount,
      transaction: booking.paymentStatus == 'paid'
          ? 'Payment recorded'
          : 'Payment due at venue',
      paymentMethod: booking.paymentStatus,
      notes: booking.notes ?? 'No booking notes were added.',
      backendId: booking.id,
    );
  }

  static const upcomingRecords = [
    _MemberBookingRecord(
      imageSource: Rect.fromLTWH(87, 674, 128, 143),
      sport: 'FOOTBALL',
      area: 'PITCH 4',
      venue: 'Central Arena Park',
      date: 'Tomorrow',
      time: '18:00 – 19:00',
      location: 'Downtown Sports Hub',
      reference: 'AC-92834',
      status: _MemberBookingState.confirmed,
      amount: 50,
      transaction: 'TXN-BB-492871',
      paymentMethod: 'Bank of Bhutan •••• 4492',
      notes:
          'Please arrive 10 minutes early. Floodlights and one match ball are included.',
      featured: true,
    ),
    _MemberBookingRecord(
      imageSource: Rect.fromLTWH(87, 834, 128, 143),
      sport: 'TENNIS',
      area: 'COURT 2',
      venue: 'Grand Slam Club',
      date: 'Friday',
      time: '09:00 – 10:30',
      location: 'Northside Plaza',
      reference: 'AC-92851',
      status: _MemberBookingState.confirmed,
      amount: 45,
      transaction: 'TXN-BB-492936',
      paymentMethod: 'Visa •••• 2048',
      notes:
          'Indoor court. Racquet rental is available at reception for an additional charge.',
    ),
  ];

  static const historyRecords = [
    _MemberBookingRecord(
      imageSource: Rect.fromLTWH(87, 674, 128, 143),
      sport: 'FOOTBALL',
      area: 'PITCH 2',
      venue: 'Riverside Sports Hub',
      date: 'May 12, 2026',
      time: '18:00 – 19:00',
      location: 'Riverside District',
      reference: 'AC-88192',
      status: _MemberBookingState.completed,
      amount: 40,
      transaction: 'TXN-BB-477320',
      paymentMethod: 'Bank of Bhutan •••• 4492',
      notes:
          'Booking completed successfully. No additional facility charges were recorded.',
    ),
    _MemberBookingRecord(
      imageSource: Rect.fromLTWH(87, 834, 128, 143),
      sport: 'TENNIS',
      area: 'COURT 1',
      venue: 'Westfield Tennis Club',
      date: 'April 28, 2026',
      time: '09:00 – 10:30',
      location: 'Northside Plaza',
      reference: 'AC-87944',
      status: _MemberBookingState.completed,
      amount: 35,
      transaction: 'TXN-BB-471102',
      paymentMethod: 'Visa •••• 2048',
      notes:
          'Booking completed. Equipment was returned and the security hold was released.',
    ),
  ];
}

class _ProfileRecordCard extends StatelessWidget {
  const _ProfileRecordCard({required this.record, required this.onTap});

  final _MemberBookingRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '${record.venue}, ${record.status.label}, ${record.date} ${record.time}',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 356,
            height: 143,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0xFFE4E8E6)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 128,
                  height: 143,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _ProfileReferenceCrop(source: record.imageSource),
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.93),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            record.status.label,
                            style: TextStyle(
                              color: record.status.color,
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(15, 13, 9, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${record.sport} · ${record.area}',
                                maxLines: 1,
                                style: TextStyle(
                                  color: record.status.color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              record.featured
                                  ? Icons.bolt_rounded
                                  : Icons.chevron_right_rounded,
                              color: record.featured
                                  ? const Color(0xFF00865E)
                                  : const Color(0xFF9AA49F),
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Text(
                          record.venue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF222624),
                            fontSize: 17,
                            height: 1.1,
                            letterSpacing: -0.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        _BookingDetail(
                          icon: Icons.calendar_month_outlined,
                          text:
                              '${record.date}, ${record.time.split(' – ').first}',
                        ),
                        const SizedBox(height: 7),
                        _BookingDetail(
                          icon: Icons.location_on_outlined,
                          text: record.location,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Kept as a visual fallback for the original fixed reference layout.
// ignore: unused_element
class _LegacyProfileBookingList extends StatelessWidget {
  const _LegacyProfileBookingList({required this.history});

  final bool history;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: history
          ? const [
              _UpcomingBookingCard(
                imageSource: Rect.fromLTWH(87, 674, 128, 143),
                sport: 'FOOTBALL · COMPLETED',
                venue: 'Riverside Sports Hub',
                date: 'May 12, 18:00',
                location: 'Riverside District',
              ),
              SizedBox(height: 11),
              _UpcomingBookingCard(
                imageSource: Rect.fromLTWH(87, 834, 128, 143),
                sport: 'TENNIS · COMPLETED',
                venue: 'Westfield Tennis Club',
                date: 'April 28, 09:00',
                location: 'Northside Plaza',
              ),
            ]
          : const [
              _UpcomingBookingCard(
                imageSource: Rect.fromLTWH(87, 674, 128, 143),
                sport: 'FOOTBALL · PITCH 4',
                venue: 'Central Arena Park',
                date: 'Tomorrow, 18:00',
                location: 'Downtown Sports Hub',
                featured: true,
              ),
              SizedBox(height: 11),
              _UpcomingBookingCard(
                imageSource: Rect.fromLTWH(87, 834, 128, 143),
                sport: 'TENNIS · COURT 2',
                venue: 'Grand Slam Club',
                date: 'Friday, 09:00',
                location: 'Northside Plaza',
              ),
            ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 122,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE1E6E3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF007B57), size: 26),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF202422),
              fontSize: 24,
              height: 1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF3E4843),
              fontSize: 13,
              height: 1,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingTabs extends StatelessWidget {
  const _BookingTabs({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: 2,
            child: Row(
              children: List.generate(2, (index) {
                final selected = index == selectedIndex;
                return SizedBox(
                  width: 105,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onSelected(index),
                      borderRadius: BorderRadius.circular(10),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            color: selected
                                ? const Color(0xFF007B57)
                                : const Color(0xFF4C5651),
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            letterSpacing: 0.2,
                            fontWeight: FontWeight.w600,
                          ),
                          child: Text(index == 0 ? 'Upcoming' : 'History'),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Divider(height: 1, thickness: 1, color: Color(0xFFB8C9C1)),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            left: selectedIndex == 0 ? 0 : 105,
            bottom: 0,
            child: Container(
              width: 105,
              height: 2,
              color: const Color(0xFF007B57),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingBookingCard extends StatelessWidget {
  const _UpcomingBookingCard({
    required this.imageSource,
    required this.sport,
    required this.venue,
    required this.date,
    required this.location,
    this.featured = false,
  });

  final Rect imageSource;
  final String sport;
  final String venue;
  final String date;
  final String location;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 356,
      height: 143,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE4E8E6)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 128,
            height: 143,
            child: _ProfileReferenceCrop(source: imageSource),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 9, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          sport,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Color(0xFF007B57),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (featured)
                        const Icon(
                          Icons.bolt_rounded,
                          color: Color(0xFF00865E),
                          size: 18,
                        ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    venue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF222624),
                      fontSize: 17,
                      height: 1.1,
                      letterSpacing: -0.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  _BookingDetail(
                    icon: Icons.calendar_month_outlined,
                    text: date,
                  ),
                  const SizedBox(height: 7),
                  _BookingDetail(
                    icon: Icons.location_on_outlined,
                    text: location,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingDetail extends StatelessWidget {
  const _BookingDetail({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF4B5B53), size: 17),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            style: const TextStyle(
              color: Color(0xFF4D5752),
              fontSize: 14,
              height: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _BookingRecordDetailScreen extends StatelessWidget {
  const _BookingRecordDetailScreen({required this.record});

  final _MemberBookingRecord record;

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _cancelBooking(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.event_busy_outlined, color: Color(0xFFB72A2A)),
        title: const Text('Cancel this booking?'),
        content: const Text(
          'The venue’s cancellation policy will be applied. You will see the final refund before the cancellation is completed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB72A2A),
            ),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final id = record.backendId;
      if (id == null) {
        _showFeedback(context, 'Preview cancellation completed.');
        return;
      }
      try {
        await AppScope.of(
          context,
        ).cancelBooking(id, reason: 'Cancelled by customer');
        if (context.mounted) {
          _showFeedback(context, 'Booking cancelled successfully.');
          Navigator.of(context).pop();
        }
      } catch (error) {
        if (context.mounted) _showFeedback(context, error.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = record.status == _MemberBookingState.confirmed;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFB),
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Booking details',
          style: TextStyle(
            color: Color(0xFF1F2723),
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Share confirmation',
            onPressed: () =>
                _showFeedback(context, 'Confirmation share options opened.'),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 13, 17, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 190,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _ProfileReferenceCrop(source: record.imageSource),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xC8000000)],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 15,
                          right: 15,
                          bottom: 14,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _MemberStatusBadge(
                                label: record.status.label,
                                color: record.status.color,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                record.venue,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  letterSpacing: -0.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${record.sport} · ${record.area}',
                                style: const TextStyle(
                                  color: Color(0xFFE5F0EB),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: upcoming
                          ? const Color(0xFFE4F6EF)
                          : const Color(0xFFEEF1F0),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: upcoming
                            ? const Color(0xFFBFE2D5)
                            : const Color(0xFFD6DEDA),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: record.status.color,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            upcoming
                                ? Icons.verified_outlined
                                : Icons.task_alt_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                upcoming
                                    ? 'Your ground is confirmed'
                                    : 'Booking completed',
                                style: const TextStyle(
                                  color: Color(0xFF26342E),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                upcoming
                                    ? 'Show this confirmation when you arrive.'
                                    : 'This receipt is stored in your booking history.',
                                style: const TextStyle(
                                  color: Color(0xFF66736D),
                                  fontSize: 10,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _MemberDetailSectionTitle(
                    icon: Icons.receipt_long_outlined,
                    title: 'Confirmation record',
                  ),
                  const SizedBox(height: 9),
                  _MemberDetailCard(
                    children: [
                      _MemberDetailLine(
                        label: 'Confirmation number',
                        value: record.reference,
                        copyable: true,
                      ),
                      _MemberDetailLine(
                        label: 'Status',
                        value: record.status.label,
                        valueColor: record.status.color,
                      ),
                      _MemberDetailLine(label: 'Date', value: record.date),
                      _MemberDetailLine(label: 'Time', value: record.time),
                      _MemberDetailLine(
                        label: 'Location',
                        value: record.location,
                        last: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const _MemberDetailSectionTitle(
                    icon: Icons.person_outline_rounded,
                    title: 'User information',
                  ),
                  const SizedBox(height: 9),
                  const _MemberDetailCard(
                    children: [
                      _MemberDetailLine(
                        label: 'Booked for',
                        value: 'Alex Thompson',
                      ),
                      _MemberDetailLine(
                        label: 'Contact',
                        value: 'alex.thompson@example.com',
                      ),
                      _MemberDetailLine(
                        label: 'Member type',
                        value: 'Verified Individual Member',
                        last: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const _MemberDetailSectionTitle(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Payment details',
                  ),
                  const SizedBox(height: 9),
                  _MemberDetailCard(
                    children: [
                      _MemberDetailLine(
                        label: 'Transaction',
                        value: record.transaction,
                        copyable: true,
                      ),
                      _MemberDetailLine(
                        label: 'Payment method',
                        value: record.paymentMethod,
                      ),
                      _MemberDetailLine(label: 'Service fee', value: '\$5.00'),
                      _MemberDetailLine(
                        label: 'Total paid',
                        value: '\$${record.amount.toStringAsFixed(2)}',
                        valueColor: const Color(0xFF007B57),
                        strong: true,
                        last: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const _MemberDetailSectionTitle(
                    icon: Icons.notes_outlined,
                    title: 'Notes & support',
                  ),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBF1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEDE0BA)),
                    ),
                    child: Text(
                      record.notes,
                      style: const TextStyle(
                        color: Color(0xFF655B3D),
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 51,
                    child: FilledButton.icon(
                      onPressed: () => _showFeedback(
                        context,
                        upcoming
                            ? 'Booking added to your calendar.'
                            : 'Receipt prepared for download.',
                      ),
                      icon: Icon(
                        upcoming
                            ? Icons.calendar_month_outlined
                            : Icons.download_rounded,
                      ),
                      label: Text(
                        upcoming ? 'Add to Calendar' : 'Download Receipt',
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  OutlinedButton.icon(
                    onPressed: upcoming
                        ? () => _cancelBooking(context)
                        : () => _showFeedback(
                            context,
                            'Receipt share options opened.',
                          ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: upcoming
                          ? const Color(0xFFB72A2A)
                          : const Color(0xFF007B57),
                      side: BorderSide(
                        color: upcoming
                            ? const Color(0xFFE0A7A7)
                            : const Color(0xFF007B57),
                      ),
                      minimumSize: const Size.fromHeight(49),
                    ),
                    icon: Icon(
                      upcoming
                          ? Icons.event_busy_outlined
                          : Icons.share_outlined,
                    ),
                    label: Text(
                      upcoming ? 'Review Cancellation' : 'Share Receipt',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberStatusBadge extends StatelessWidget {
  const _MemberStatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8,
          letterSpacing: 0.4,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MemberDetailSectionTitle extends StatelessWidget {
  const _MemberDetailSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF007B57), size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF213029),
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MemberDetailCard extends StatelessWidget {
  const _MemberDetailCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE0E7E3)),
      ),
      child: Column(children: children),
    );
  }
}

class _MemberDetailLine extends StatelessWidget {
  const _MemberDetailLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.copyable = false,
    this.strong = false,
    this.last = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool copyable;
  final bool strong;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF738079),
                    fontSize: 10.5,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                flex: 2,
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: valueColor ?? const Color(0xFF29352F),
                    fontSize: strong ? 13.5 : 11.5,
                    fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              if (copyable) ...[
                const SizedBox(width: 7),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: value));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied to clipboard.')),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(
                      Icons.copy_rounded,
                      color: Color(0xFF007B57),
                      size: 16,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!last) const Divider(height: 1),
      ],
    );
  }
}

class _MembershipRow extends StatelessWidget {
  const _MembershipRow();

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 17, right: 17),
      children: [
        _MembershipCard(
          imageSource: Rect.fromLTWH(87, 1098, 278, 160),
          name: 'Express Fitness',
          detail: 'Basketball · 3.2 miles away',
          price: '\$4500',
          suffix: '/Month',
          rating: '4.9',
          onView: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Venue details opened.')),
          ),
        ),
        const SizedBox(width: 17),
        _MembershipCard(
          imageSource: Rect.fromLTWH(383, 1098, 77, 160),
          name: 'Shuttle Club',
          detail: 'Badminton · 4.1 miles away',
          price: '\$28',
          suffix: '/hr',
          rating: '4.8',
          onView: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Venue details opened.')),
          ),
        ),
      ],
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({
    required this.imageSource,
    required this.name,
    required this.detail,
    required this.price,
    required this.suffix,
    required this.rating,
    required this.onView,
  });

  final Rect imageSource;
  final String name;
  final String detail;
  final String price;
  final String suffix;
  final String rating;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 278,
      height: 294,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE2E7E4)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 278,
            height: 160,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _ProfileReferenceCrop(source: imageSource),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFA000),
                          size: 17,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          rating,
                          style: const TextStyle(
                            color: Color(0xFF2D302F),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 15, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: Color(0xFF202422),
                      fontSize: 17,
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    detail,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(0xFF3D4943),
                      fontSize: 13,
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                price,
                                style: const TextStyle(
                                  color: Color(0xFF007B57),
                                  fontSize: 21,
                                  height: 1,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                suffix,
                                style: const TextStyle(
                                  color: Color(0xFF44504A),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: onView,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF007B57),
                          minimumSize: const Size(69, 37),
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                        child: const Text(
                          'View',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _SettingsDestination {
  personalInformation,
  payments,
  security,
  pushNotifications,
  emailPreferences,
  howItWorks,
  contactSupport,
  safetyCenter,
  terms,
  privacy,
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({required this.onOpen, required this.onLogout});

  final ValueChanged<_SettingsDestination> onOpen;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF6F8FA))),
        const Positioned(left: 24, top: 34, child: _SectionLabel('ACCOUNT')),
        Positioned(
          left: 16,
          top: 64,
          child: _SettingsGroup(
            onSelected: onOpen,
            rows: const [
              _SettingsRowData(
                Icons.person_outline_rounded,
                'Personal Information',
                _SettingsDestination.personalInformation,
              ),
              _SettingsRowData(
                Icons.payments_outlined,
                'Payments & Payouts',
                _SettingsDestination.payments,
              ),
              _SettingsRowData(
                Icons.shield_outlined,
                'Security',
                _SettingsDestination.security,
              ),
            ],
          ),
        ),
        const Positioned(
          left: 24,
          top: 318,
          child: _SectionLabel('NOTIFICATIONS'),
        ),
        Positioned(
          left: 16,
          top: 347,
          child: _SettingsGroup(
            onSelected: onOpen,
            rows: const [
              _SettingsRowData(
                Icons.notifications_active_outlined,
                'Push Notifications',
                _SettingsDestination.pushNotifications,
              ),
              _SettingsRowData(
                Icons.mail_outline_rounded,
                'Email Preferences',
                _SettingsDestination.emailPreferences,
              ),
            ],
          ),
        ),
        const Positioned(left: 24, top: 527, child: _SectionLabel('SUPPORT')),
        Positioned(
          left: 16,
          top: 555,
          child: _SettingsGroup(
            onSelected: onOpen,
            rows: const [
              _SettingsRowData(
                Icons.help_outline_rounded,
                'How it Works',
                _SettingsDestination.howItWorks,
              ),
              _SettingsRowData(
                Icons.support_agent_rounded,
                'Contact Support',
                _SettingsDestination.contactSupport,
              ),
              _SettingsRowData(
                Icons.verified_user_outlined,
                'Safety Center',
                _SettingsDestination.safetyCenter,
              ),
            ],
          ),
        ),
        const Positioned(left: 24, top: 808, child: _SectionLabel('LEGAL')),
        Positioned(
          left: 16,
          top: 837,
          child: _SettingsGroup(
            onSelected: onOpen,
            rows: const [
              _SettingsRowData(
                Icons.gavel_rounded,
                'Terms of Service',
                _SettingsDestination.terms,
              ),
              _SettingsRowData(
                Icons.policy_outlined,
                'Privacy Policy',
                _SettingsDestination.privacy,
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          top: 1030,
          child: _LogoutButton(onPressed: onLogout),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: 1116,
          child: Text(
            'Version 2.4.1 (Pitch Green Edition)',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF8B9590),
              fontSize: 12,
              letterSpacing: 0.7,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsDetailScreen extends StatefulWidget {
  const _SettingsDetailScreen({
    required this.destination,
    required this.onNavigate,
    required this.session,
  });

  final _SettingsDestination destination;
  final ValueChanged<int> onNavigate;
  final AppSession session;

  @override
  State<_SettingsDetailScreen> createState() => _SettingsDetailScreenState();
}

class _SettingsDetailScreenState extends State<_SettingsDetailScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  bool _bookingUpdates = true;
  bool _reminders = true;
  bool _offers = false;
  bool _newsletter = true;
  bool _weeklySummary = true;
  bool _biometrics = true;
  bool _twoStep = false;
  bool _loginAlerts = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.session.displayName);
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String get _title => switch (widget.destination) {
    _SettingsDestination.personalInformation => 'Personal Information',
    _SettingsDestination.payments => 'Payments & Payouts',
    _SettingsDestination.security => 'Security',
    _SettingsDestination.pushNotifications => 'Push Notifications',
    _SettingsDestination.emailPreferences => 'Email Preferences',
    _SettingsDestination.howItWorks => 'How it Works',
    _SettingsDestination.contactSupport => 'Contact Support',
    _SettingsDestination.safetyCenter => 'Safety Center',
    _SettingsDestination.terms => 'Terms of Service',
    _SettingsDestination.privacy => 'Privacy Policy',
  };

  IconData get _icon => switch (widget.destination) {
    _SettingsDestination.personalInformation => Icons.person_outline_rounded,
    _SettingsDestination.payments => Icons.payments_outlined,
    _SettingsDestination.security => Icons.shield_outlined,
    _SettingsDestination.pushNotifications =>
      Icons.notifications_active_outlined,
    _SettingsDestination.emailPreferences => Icons.mail_outline_rounded,
    _SettingsDestination.howItWorks => Icons.help_outline_rounded,
    _SettingsDestination.contactSupport => Icons.support_agent_rounded,
    _SettingsDestination.safetyCenter => Icons.verified_user_outlined,
    _SettingsDestination.terms => Icons.gavel_rounded,
    _SettingsDestination.privacy => Icons.policy_outlined,
  };

  String get _subtitle => switch (widget.destination) {
    _SettingsDestination.personalInformation =>
      'Keep your profile and contact details up to date.',
    _SettingsDestination.payments =>
      'Manage saved payment methods and payout preferences.',
    _SettingsDestination.security =>
      'Protect your account with stronger sign-in options.',
    _SettingsDestination.pushNotifications =>
      'Choose which updates appear on your phone.',
    _SettingsDestination.emailPreferences =>
      'Control the emails you receive from Athletic Commons.',
    _SettingsDestination.howItWorks =>
      'A quick guide to finding and booking the right venue.',
    _SettingsDestination.contactSupport =>
      'Send our support team a message from inside the app.',
    _SettingsDestination.safetyCenter =>
      'Tools and guidance for a safe booking experience.',
    _SettingsDestination.terms =>
      'The rules that apply when using Athletic Commons.',
    _SettingsDestination.privacy =>
      'How your information is collected, used, and protected.',
  };

  void _navigateToTab(int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onNavigate(index);
  }

  void _showSaved(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      _showSaved('Enter your full name before saving.');
      return;
    }
    final backend = AppScope.maybeOf(context);
    if (backend?.isProduction == true) {
      try {
        await backend!.updateProfile(
          displayName: name,
          phone: _phoneController.text,
        );
      } catch (error) {
        if (mounted) _showSaved(error.toString());
        return;
      }
    }
    if (mounted) _showSaved('Personal information saved');
  }

  Future<void> _savePreferences(String message) async {
    final backend = AppScope.maybeOf(context);
    if (backend?.isProduction == true) {
      try {
        await backend!.updateProfile(
          displayName: widget.session.displayName,
          preferences: {
            'booking_updates': _bookingUpdates,
            'reminders': _reminders,
            'offers': _offers,
            'newsletter': _newsletter,
            'weekly_summary': _weeklySummary,
            'login_alerts': _loginAlerts,
          },
        );
      } catch (error) {
        if (mounted) _showSaved(error.toString());
        return;
      }
    }
    if (mounted) _showSaved(message);
  }

  // Retained only for the supplied prototype reference; no card data is shown
  // or collected until a PCI-compliant payment provider is integrated.
  // ignore: unused_element
  Future<void> _showAddPayment() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          6,
          20,
          20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add payment method',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 18),
            const _LabeledTextField(
              label: 'CARDHOLDER NAME',
              hint: 'Name on card',
            ),
            const SizedBox(height: 14),
            const _LabeledTextField(
              label: 'CARD NUMBER',
              hint: '0000 0000 0000 0000',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Expanded(
                  child: _LabeledTextField(label: 'EXPIRY', hint: 'MM/YY'),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _LabeledTextField(
                    label: 'CVV',
                    hint: '000',
                    keyboardType: TextInputType.number,
                    obscureText: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _showSaved('Payment method added');
                },
                child: const Text('Save payment method'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showChangePassword() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              obscureText: true,
              decoration: InputDecoration(labelText: 'Current password'),
            ),
            SizedBox(height: 12),
            TextField(
              obscureText: true,
              decoration: InputDecoration(labelText: 'New password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _showSaved('Password updated');
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildContent() {
    return switch (widget.destination) {
      _SettingsDestination.personalInformation => [
        _DetailSectionCard(
          title: 'Your details',
          child: Column(
            children: [
              _LabeledTextField(
                label: 'FULL NAME',
                hint: 'Your full name',
                controller: _nameController,
              ),
              const SizedBox(height: 14),
              _LabeledTextField(
                label: 'EMAIL ADDRESS',
                hint: widget.session.email,
                initialValue: widget.session.email,
                keyboardType: TextInputType.emailAddress,
                enabled: false,
              ),
              const SizedBox(height: 14),
              _LabeledTextField(
                label: 'PHONE NUMBER',
                hint: '+975 17 000 000',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 14),
              const _LabeledTextField(
                label: 'HOME AREA',
                hint: 'Thimphu',
                initialValue: 'Thimphu',
              ),
            ],
          ),
        ),
        _SaveButton(label: 'Save changes', onPressed: _saveProfile),
      ],
      _SettingsDestination.payments => const [
        _DetailSectionCard(
          title: 'Payment methods',
          child: _ActionSettingTile(
            icon: Icons.storefront_outlined,
            title: 'Pay at venue',
            subtitle: 'Online payments are not enabled for this release.',
          ),
        ),
      ],
      _SettingsDestination.security => [
        _DetailSectionCard(
          title: 'Sign-in security',
          child: Column(
            children: [
              _ToggleSettingTile(
                icon: Icons.fingerprint_rounded,
                title: 'Biometric sign-in',
                subtitle: 'Use fingerprint or face recognition',
                value: _biometrics,
                onChanged: (value) => setState(() => _biometrics = value),
              ),
              const Divider(),
              _ToggleSettingTile(
                icon: Icons.phonelink_lock_outlined,
                title: 'Two-step verification',
                subtitle: 'Require a second check at sign-in',
                value: _twoStep,
                onChanged: (value) => setState(() => _twoStep = value),
              ),
              const Divider(),
              _ToggleSettingTile(
                icon: Icons.security_outlined,
                title: 'Login alerts',
                subtitle: 'Get notified about new devices',
                value: _loginAlerts,
                onChanged: (value) => setState(() => _loginAlerts = value),
              ),
            ],
          ),
        ),
        _SaveButton(
          label: 'Change password',
          icon: Icons.lock_reset_rounded,
          onPressed: _showChangePassword,
        ),
      ],
      _SettingsDestination.pushNotifications => [
        _DetailSectionCard(
          title: 'On your phone',
          child: Column(
            children: [
              _ToggleSettingTile(
                icon: Icons.check_circle_outline_rounded,
                title: 'Booking updates',
                subtitle: 'Confirmations, changes, and cancellations',
                value: _bookingUpdates,
                onChanged: (value) => setState(() => _bookingUpdates = value),
              ),
              const Divider(),
              _ToggleSettingTile(
                icon: Icons.alarm_rounded,
                title: 'Booking reminders',
                subtitle: 'Alerts before your session starts',
                value: _reminders,
                onChanged: (value) => setState(() => _reminders = value),
              ),
              const Divider(),
              _ToggleSettingTile(
                icon: Icons.local_offer_outlined,
                title: 'Offers and deals',
                subtitle: 'Discounts near your favorite grounds',
                value: _offers,
                onChanged: (value) => setState(() => _offers = value),
              ),
            ],
          ),
        ),
        _SaveButton(
          label: 'Save notification settings',
          onPressed: () => _savePreferences('Notification settings saved'),
        ),
      ],
      _SettingsDestination.emailPreferences => [
        _DetailSectionCard(
          title: 'Email preferences',
          child: Column(
            children: [
              _ToggleSettingTile(
                icon: Icons.receipt_long_outlined,
                title: 'Booking receipts',
                subtitle: 'Payment receipts and confirmations',
                value: _bookingUpdates,
                onChanged: (value) => setState(() => _bookingUpdates = value),
              ),
              const Divider(),
              _ToggleSettingTile(
                icon: Icons.calendar_view_week_outlined,
                title: 'Weekly summary',
                subtitle: 'Your activity and upcoming sessions',
                value: _weeklySummary,
                onChanged: (value) => setState(() => _weeklySummary = value),
              ),
              const Divider(),
              _ToggleSettingTile(
                icon: Icons.newspaper_outlined,
                title: 'Community newsletter',
                subtitle: 'Venue news, tips, and member stories',
                value: _newsletter,
                onChanged: (value) => setState(() => _newsletter = value),
              ),
            ],
          ),
        ),
        _SaveButton(
          label: 'Save email preferences',
          onPressed: () => _savePreferences('Email preferences saved'),
        ),
      ],
      _SettingsDestination.howItWorks => [
        const _StepCard(
          number: 1,
          title: 'Discover a venue',
          description:
              'Search by sport, location, price, or use Locate Me to see grounds within 20 km.',
        ),
        const _StepCard(
          number: 2,
          title: 'Choose a time',
          description:
              'Open a ground, select an available date and time slot, then add your details.',
        ),
        const _StepCard(
          number: 3,
          title: 'Confirm securely',
          description:
              'Review the price, choose a payment method, and confirm your booking.',
        ),
        const _StepCard(
          number: 4,
          title: 'Play and manage',
          description:
              'Find upcoming sessions on your Profile and receive timely reminders.',
        ),
      ],
      _SettingsDestination.contactSupport => [
        _DetailSectionCard(
          title: 'Send a message',
          child: Column(
            children: [
              const _LabeledTextField(
                label: 'SUBJECT',
                hint: 'What can we help with?',
              ),
              const SizedBox(height: 14),
              const _LabeledTextField(
                label: 'MESSAGE',
                hint: 'Describe the issue',
                maxLines: 5,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 49,
                child: FilledButton.icon(
                  onPressed: () => _showSaved(
                    'Support request sent — we’ll reply in the app',
                  ),
                  icon: const Icon(Icons.send_rounded, size: 19),
                  label: const Text('Send support request'),
                ),
              ),
            ],
          ),
        ),
        const _DetailSectionCard(
          title: 'Response time',
          child: _ActionSettingTile(
            icon: Icons.schedule_rounded,
            title: 'Usually within 2 hours',
            subtitle: 'Monday–Sunday, 8:00 AM–10:00 PM',
            showChevron: false,
          ),
        ),
      ],
      _SettingsDestination.safetyCenter => [
        _DetailSectionCard(
          title: 'Safety tools',
          child: Column(
            children: [
              _ActionSettingTile(
                icon: Icons.verified_outlined,
                title: 'Verified venues',
                subtitle: 'Learn how grounds are reviewed',
                onTap: () => _showSaved('All listed venues are reviewed'),
              ),
              const Divider(),
              _ActionSettingTile(
                icon: Icons.report_outlined,
                title: 'Report a concern',
                subtitle: 'Tell us about a venue or booking issue',
                onTap: () => _showSaved('Concern form opened'),
              ),
              const Divider(),
              _ActionSettingTile(
                icon: Icons.share_location_outlined,
                title: 'Share booking details',
                subtitle: 'Keep someone informed about your session',
                onTap: () => _showSaved('Booking details ready to share'),
              ),
            ],
          ),
        ),
        const _DetailSectionCard(
          title: 'Before you play',
          child: Text(
            'Check the venue address, arrive early, follow posted facility rules, and report damaged equipment to venue staff.',
            style: TextStyle(
              color: Color(0xFF59645F),
              fontSize: 13,
              height: 1.55,
            ),
          ),
        ),
      ],
      _SettingsDestination.terms => const [
        _LegalSection(
          title: 'Using Athletic Commons',
          body:
              'By creating an account or making a booking, you agree to provide accurate information and use venues responsibly. Availability and pricing are confirmed at checkout.',
        ),
        _LegalSection(
          title: 'Bookings and cancellations',
          body:
              'Bookings are subject to each venue’s stated cancellation window. Refund eligibility is displayed before payment and in your confirmation.',
        ),
        _LegalSection(
          title: 'Responsible use',
          body:
              'Members must follow facility rules, respect other players, and avoid conduct that may damage property or create an unsafe environment.',
        ),
      ],
      _SettingsDestination.privacy => const [
        _LegalSection(
          title: 'Information we use',
          body:
              'We use account, booking, payment, and optional location information to operate the app, complete reservations, and show relevant nearby venues.',
        ),
        _LegalSection(
          title: 'Location control',
          body:
              'Location is requested only when you use Locate Me. You can deny access or change permission at any time in your phone settings.',
        ),
        _LegalSection(
          title: 'Your choices',
          body:
              'You can update profile details and communication preferences from Settings. Athletic Commons does not collect card details; current bookings are paid directly at the venue.',
        ),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildContent();
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _ProfileBottomBar(onNavigate: _navigateToTab),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 2,
        title: Text(
          _title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF202422),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
        children: [
          _DetailHero(icon: _icon, title: _title, subtitle: _subtitle),
          const SizedBox(height: 18),
          for (var index = 0; index < content.length; index++) ...[
            content[index],
            if (index < content.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _DetailHero extends StatelessWidget {
  const _DetailHero({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF007B57), Color(0xFF119B72)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24007B57),
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: Colors.white, size: 27),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFD8F0E8),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1E7E4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0B241D),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF28302C),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ToggleSettingTile extends StatelessWidget {
  const _ToggleSettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 41,
          height: 41,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F4EE),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF007B57), size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF28302C),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF78827D),
                  fontSize: 10,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _ActionSettingTile extends StatelessWidget {
  const _ActionSettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F4EE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFF007B57), size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF78827D),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (showChevron)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFA0AAA5),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledTextField extends StatelessWidget {
  const _LabeledTextField({
    required this.label,
    required this.hint,
    this.initialValue,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.enabled = true,
  });

  final String label;
  final String hint;
  final String? initialValue;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF68736D),
            fontSize: 10,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: controller == null ? initialValue : null,
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: obscureText ? 1 : maxLines,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.label,
    required this.onPressed,
    this.icon = Icons.check_rounded,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 51,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label),
      ),
    );
  }
}

// Visual reference for a future tokenized payment-provider integration.
// ignore: unused_element
class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FAF7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBCE3D5)),
      ),
      child: const Row(
        children: [
          Icon(Icons.credit_card_rounded, color: Color(0xFF007B57), size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Visa •••• 4821',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Text(
                  'Expires 08/29 · Default',
                  style: TextStyle(color: Color(0xFF68736D), fontSize: 10),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle_rounded, color: Color(0xFF007B57)),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.title,
    required this.description,
  });

  final int number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE1E7E4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFF007B57),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: Color(0xFF65706A),
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalSection extends StatelessWidget {
  const _LegalSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE1E7E4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              color: Color(0xFF59645F),
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF46524C),
        fontSize: 13,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _SettingsRowData {
  const _SettingsRowData(this.icon, this.label, this.destination);

  final IconData icon;
  final String label;
  final _SettingsDestination destination;
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.rows, required this.onSelected});

  final List<_SettingsRowData> rows;
  final ValueChanged<_SettingsDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 358,
      height: rows.length * 73,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFEDF0EE)),
      ),
      child: Column(
        children: List.generate(rows.length, (index) {
          final row = rows[index];
          return Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onSelected(row.destination),
                splashColor: const Color(0x16007B57),
                child: Stack(
                  children: [
                    Positioned(
                      left: 16,
                      top: 17,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Color(0xFFDDE5FF),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          row.icon,
                          size: 22,
                          color: const Color(0xFF61708F),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 72,
                      top: 23,
                      right: 34,
                      child: Text(
                        row.label,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Color(0xFF272B29),
                          fontSize: 17,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const Positioned(
                      right: 13,
                      top: 25,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFFB5C7BE),
                        size: 22,
                      ),
                    ),
                    if (index < rows.length - 1)
                      const Positioned(
                        left: 56,
                        right: 56,
                        bottom: 0,
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFE4E9E6),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        fixedSize: const Size(358, 67),
        foregroundColor: const Color(0xFFBE1616),
        side: const BorderSide(color: Color(0xFFFFC0C0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      icon: const Icon(Icons.logout_rounded, size: 21),
      label: const Text(
        'Log Out',
        style: TextStyle(
          fontSize: 22,
          letterSpacing: -0.3,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _ProfileBottomBar extends StatelessWidget {
  const _ProfileBottomBar({this.onNavigate});

  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    return AppBottomNavigation(
      selectedIndex: 3,
      onTap: (index) => onNavigate?.call(index),
    );
  }
}

class _ProfileReferenceCrop extends StatelessWidget {
  const _ProfileReferenceCrop({required this.source});

  static const imageWidth = 971.0;
  static const imageHeight = 2013.0;
  final Rect source;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaleX = constraints.maxWidth / source.width;
        final scaleY = constraints.maxHeight / source.height;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: imageWidth * scaleX,
            maxWidth: imageWidth * scaleX,
            minHeight: imageHeight * scaleY,
            maxHeight: imageHeight * scaleY,
            child: Transform.translate(
              offset: Offset(-source.left * scaleX, -source.top * scaleY),
              child: Image.asset(
                'assets/reference/profile_reference.png',
                width: imageWidth * scaleX,
                height: imageHeight * scaleY,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        );
      },
    );
  }
}
