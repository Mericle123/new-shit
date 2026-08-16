import 'package:flutter/material.dart';

import 'app_ui.dart';
import 'data/app_backend.dart';
import 'data/app_scope.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _monthYear(DateTime date) => '${_months[date.month - 1]} ${date.year}';

String _longDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${_months[date.month - 1]} ${date.day}, ${date.year}';

String _clock(DateTime date) {
  final hour = date.hour == 0
      ? 12
      : (date.hour > 12 ? date.hour - 12 : date.hour);
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
}

String _compactTimeRange(DateTime start, DateTime end) =>
    '${_clock(start)} -\n${_clock(end)}';

String _timeSummary(DateTime start, DateTime end) {
  final minutes = end.difference(start).inMinutes;
  return '${_clock(start)} - ${_clock(end)} ($minutes mins)';
}

String _money(double amount, String currency) =>
    '$currency ${amount.toStringAsFixed(2)}';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.onNavigate,
    this.venueSlug = 'grand-slam-indoor-court',
  });

  final ValueChanged<int> onNavigate;
  final String venueSlug;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  int _selectedDuration = 60;
  late DateTime _selectedDate;
  VenueRecord? _venue;
  List<AvailabilitySlot> _slots = const [];
  AvailabilitySlot? _selectedSlot;
  Object? _loadError;
  var _loading = true;
  var _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final production = AppScope.of(context).isProduction;
    final now = DateTime.now();
    _selectedDate = production
        ? DateTime(now.year, now.month, now.day + 1)
        : DateTime(2024, 5, 17);
    if (!production) {
      _nameController.text = 'Alex Thompson';
      _emailController.text = 'user@athleticcommons.app';
      _phoneController.text = '+975 17123456';
    }
    _loadVenueAndAvailability();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadVenueAndAvailability() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final backend = AppScope.of(context);
      final venue = _venue ?? await backend.venueBySlug(widget.venueSlug);
      final slots = await backend.getAvailability(
        resourceId: venue.resourceId,
        serviceId: venue.serviceId,
        date: _selectedDate,
        durationMinutes: _selectedDuration,
      );
      if (!mounted) return;
      setState(() {
        _venue = venue;
        _slots = slots;
        _selectedSlot = slots.firstOrNull;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  Future<void> _openDatePicker() async {
    final now = DateTime.now();
    final preview = !AppScope.of(context).isProduction;
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: preview
          ? DateTime(2024)
          : DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'Select booking date',
    );
    if (selected == null || !mounted) return;
    setState(() => _selectedDate = selected);
    await _loadVenueAndAvailability();
  }

  void _openPayment() {
    final venue = _venue;
    final slot = _selectedSlot;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (venue == null || slot == null) {
      _showError('Choose an available time before continuing.');
      return;
    }
    if (name.length < 2 || !email.contains('@')) {
      _showError('Enter your full name and a valid email address.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConfirmPayScreen(
          onNavigate: widget.onNavigate,
          venue: venue,
          request: BookingRequest(
            venueId: venue.id,
            resourceId: venue.resourceId,
            serviceId: venue.serviceId,
            startsAt: slot.startsAt,
            endsAt: slot.endsAt,
            customerName: name,
            customerEmail: email,
            customerPhone: _phoneController.text.trim(),
          ),
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _venue == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_loadError != null && _venue == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 44),
                const SizedBox(height: 12),
                Text(_loadError.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loadVenueAndAvailability,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final venue = _venue!;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _BookingBottomBar(onNavigate: widget.onNavigate),
      body: _ScaledBookingBody(
        builder: (height) => Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 92),
                child: SizedBox(
                  width: 390,
                  height: 1295,
                  child: _CourtBookingContent(
                    venue: venue,
                    selectedDate: _selectedDate,
                    slots: _slots,
                    loadingSlots: _loading,
                    selectedDuration: _selectedDuration,
                    selectedSlot: _selectedSlot,
                    nameController: _nameController,
                    emailController: _emailController,
                    phoneController: _phoneController,
                    onDurationChanged: (value) {
                      setState(() => _selectedDuration = value);
                      _loadVenueAndAvailability();
                    },
                    onTimeChanged: (value) {
                      setState(() => _selectedSlot = value);
                    },
                    onDateTap: _openDatePicker,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _ReserveBar(
                onReserve: _loading ? null : _openPayment,
                venue: venue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ConfirmPayScreen extends StatefulWidget {
  const ConfirmPayScreen({
    super.key,
    required this.onNavigate,
    required this.venue,
    required this.request,
  });

  final ValueChanged<int> onNavigate;
  final VenueRecord venue;
  final BookingRequest request;

  @override
  State<ConfirmPayScreen> createState() => _ConfirmPayScreenState();
}

class _ConfirmPayScreenState extends State<ConfirmPayScreen> {
  var _submitting = false;

  Future<void> _confirm(BuildContext context) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final booking = await AppScope.of(context).createBooking(widget.request);
      if (!context.mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => BookingConfirmedScreen(
            onNavigate: widget.onNavigate,
            booking: booking,
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _BookingBottomBar(
        onNavigate: (index) {
          Navigator.of(context).pop();
          widget.onNavigate(index);
        },
      ),
      body: _ScaledBookingBody(
        builder: (height) => Column(
          children: [
            _BookingHeader(
              title: 'Confirm & Pay',
              onBack: () => Navigator.of(context).pop(),
              showAvatar: true,
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BookingSummaryCard(request: widget.request),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Payment Method',
                            style: TextStyle(
                              color: Color(0xFF303633),
                              fontSize: 21,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: null,
                          child: const Text(
                            'Add New',
                            style: TextStyle(
                              color: Color(0xFF007B57),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const SizedBox(height: 92, child: _PaymentMethods()),
                    const SizedBox(height: 24),
                    _PriceSummary(venue: widget.venue),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _submitting ? null : () => _confirm(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0BC887),
                        foregroundColor: const Color(0xFF004D39),
                        fixedSize: const Size(358, 60),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.shield_outlined, size: 20),
                      label: Text(
                        _submitting ? 'Confirming…' : 'Confirm Booking',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    const Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            color: Color(0xFF9AA49F),
                            size: 13,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'PAYMENT DUE AT VENUE',
                            style: TextStyle(
                              color: Color(0xFF98A19D),
                              fontSize: 10,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BookingConfirmedScreen extends StatelessWidget {
  const BookingConfirmedScreen({
    super.key,
    required this.onNavigate,
    required this.booking,
  });

  final ValueChanged<int> onNavigate;
  final BookingRecord booking;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      bottomNavigationBar: _BookingBottomBar(
        onNavigate: (index) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          onNavigate(index);
        },
      ),
      body: _ScaledBookingBody(
        builder: (height) => Column(
          children: [
            const _BrandHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 26, 16, 28),
                child: Column(
                  children: [
                    Container(
                      width: 154,
                      height: 154,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD9FBF0),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x5B26DFA5),
                            blurRadius: 36,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 86,
                          height: 86,
                          decoration: const BoxDecoration(
                            color: Color(0xFF02BF83),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF004F3B),
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Booking\nConfirmed!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF202422),
                        fontSize: 41,
                        height: 0.92,
                        letterSpacing: -1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Your time is reserved. Payment is due at the\nvenue unless they contact you otherwise.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF59645F),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9EDEB),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Booking Ref: ${booking.reference}',
                        style: const TextStyle(
                          color: Color(0xFF47524D),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _ConfirmedVenueCard(booking: booking),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                        onNavigate(3);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF007B57),
                        fixedSize: const Size(358, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(
                        Icons.event_available_outlined,
                        size: 20,
                      ),
                      label: const Text(
                        'View My Bookings',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 13),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                        onNavigate(0);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF007B57),
                        fixedSize: const Size(358, 52),
                        side: const BorderSide(
                          color: Color(0xFF007B57),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.home_outlined, size: 20),
                      label: const Text(
                        'Return to Home',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScaledBookingBody extends StatelessWidget {
  const _ScaledBookingBody({required this.builder});

  final Widget Function(double height) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const designWidth = 390.0;
        final scale = constraints.maxWidth / designWidth;
        final designHeight = constraints.maxHeight / scale;
        return SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: designWidth,
              height: designHeight,
              child: builder(designHeight),
            ),
          ),
        );
      },
    );
  }
}

class _CourtBookingContent extends StatelessWidget {
  const _CourtBookingContent({
    required this.venue,
    required this.selectedDate,
    required this.slots,
    required this.loadingSlots,
    required this.selectedDuration,
    required this.selectedSlot,
    required this.nameController,
    required this.emailController,
    required this.phoneController,
    required this.onDurationChanged,
    required this.onTimeChanged,
    required this.onDateTap,
  });

  final VenueRecord venue;
  final DateTime selectedDate;
  final List<AvailabilitySlot> slots;
  final bool loadingSlots;
  final int selectedDuration;
  final AvailabilitySlot? selectedSlot;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final ValueChanged<int> onDurationChanged;
  final ValueChanged<AvailabilitySlot> onTimeChanged;
  final VoidCallback onDateTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF6F8FA))),
        const Positioned(
          left: 0,
          top: 0,
          right: 0,
          height: 330,
          child: _CourtHero(),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 292,
          child: Container(
            height: 1003,
            padding: const EdgeInsets.fromLTRB(24, 21, 24, 24),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAF9),
              borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Color(0xFF00A875),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'ATHLETIC COMMONS',
                        style: TextStyle(
                          color: Color(0xFF007B57),
                          fontSize: 11,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      height: 31,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: const Color(0xFFE2E7E4)),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFA000),
                            size: 16,
                          ),
                          SizedBox(width: 3),
                          Text(
                            '4.9',
                            style: TextStyle(
                              color: Color(0xFF333835),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  venue.name.replaceFirst(' Court', '\nCourt'),
                  style: TextStyle(
                    color: Color(0xFF202422),
                    fontSize: 26,
                    height: 1.05,
                    letterSpacing: -0.7,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFF20A482),
                      size: 17,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        venue.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF58635E),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 43),
                Row(
                  children: [
                    const Text(
                      'Select Slot',
                      style: TextStyle(
                        color: Color(0xFF252A28),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECEFED),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Text(
                            _monthYear(selectedDate),
                            style: TextStyle(
                              color: Color(0xFF68726D),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 17,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                InkWell(
                  onTap: onDateTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 72,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5EAE7)),
                    ),
                    child: Row(
                      children: [
                        const _MintIcon(icon: Icons.calendar_month_outlined),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SELECTED DATE',
                                style: TextStyle(
                                  color: Color(0xFF9AA39F),
                                  fontSize: 9,
                                  letterSpacing: 0.8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _longDate(selectedDate),
                                style: TextStyle(
                                  color: Color(0xFF303532),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.calendar_today_outlined,
                          color: Color(0xFF4D5A54),
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _DurationSelector(
                  selected: selectedDuration,
                  onChanged: onDurationChanged,
                ),
                const SizedBox(height: 16),
                if (loadingSlots)
                  const Center(child: CircularProgressIndicator())
                else if (slots.isEmpty)
                  const _NoAvailability()
                else
                  _TimeGrid(
                    slots: slots,
                    selected: selectedSlot,
                    onChanged: onTimeChanged,
                  ),
                const SizedBox(height: 48),
                const Text(
                  'Customer Information',
                  style: TextStyle(
                    color: Color(0xFF303532),
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                _BookingField(
                  label: 'FULL NAME',
                  hint: 'Enter your full name',
                  controller: nameController,
                ),
                const SizedBox(height: 15),
                _BookingField(
                  label: 'EMAIL ADDRESS',
                  hint: 'Enter your email',
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 15),
                _BookingField(
                  label: 'PHONE NUMBER',
                  hint: 'Enter your phone number',
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CourtHero extends StatelessWidget {
  const _CourtHero();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: _BookingReferenceCrop(source: Rect.fromLTWH(74, 84, 390, 330)),
        ),
        Positioned(
          left: 16,
          top: 16,
          child: _CircleOverlayButton(
            icon: Icons.arrow_back_rounded,
            onTap: () {},
          ),
        ),
        Positioned(
          right: 58,
          top: 16,
          child: _CircleOverlayButton(icon: Icons.share_outlined, onTap: () {}),
        ),
        Positioned(
          right: 16,
          top: 16,
          child: _CircleOverlayButton(
            icon: Icons.favorite_border_rounded,
            onTap: () {},
          ),
        ),
      ],
    );
  }
}

class _CircleOverlayButton extends StatelessWidget {
  const _CircleOverlayButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xAA1B2622),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: Colors.white, size: 21),
        ),
      ),
    );
  }
}

class _MintIcon extends StatelessWidget {
  const _MintIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFFDDF7EF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: const Color(0xFF00A875), size: 22),
    );
  }
}

class _DurationSelector extends StatelessWidget {
  const _DurationSelector({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 55,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F1),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'SESSION\nDURATION',
              style: TextStyle(
                color: Color(0xFF98A09C),
                fontSize: 8,
                height: 1.25,
                letterSpacing: 0.7,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Spacer(),
          for (final duration in const [60, 90, 120])
            InkWell(
              onTap: () => onChanged(duration),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 50,
                height: 31,
                margin: const EdgeInsets.only(left: 3),
                decoration: BoxDecoration(
                  color: selected == duration
                      ? const Color(0xFF008B63)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${duration}m',
                  style: TextStyle(
                    color: selected == duration
                        ? Colors.white
                        : const Color(0xFF69736E),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeGrid extends StatelessWidget {
  const _TimeGrid({
    required this.slots,
    required this.selected,
    required this.onChanged,
  });

  final List<AvailabilitySlot> slots;
  final AvailabilitySlot? selected;
  final ValueChanged<AvailabilitySlot> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: slots.map((slot) {
        final active = slot.startsAt == selected?.startsAt;
        return InkWell(
          onTap: () => onChanged(slot),
          borderRadius: BorderRadius.circular(9),
          child: Container(
            width: 104,
            height: 55,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? const Color(0xFFDDF7EF) : Colors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: active
                    ? const Color(0xFF00A875)
                    : const Color(0xFFE5E9E7),
              ),
            ),
            child: Text(
              _compactTimeRange(slot.startsAt, slot.endsAt),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: active
                    ? const Color(0xFF00845F)
                    : const Color(0xFF49534E),
                fontSize: 9,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _NoAvailability extends StatelessWidget {
  const _NoAvailability();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4E5),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Text(
      'No times are available for this date and duration. Choose another date.',
      textAlign: TextAlign.center,
    ),
  );
}

class _BookingField extends StatelessWidget {
  const _BookingField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9AA29E),
            fontSize: 9,
            letterSpacing: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 52,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                color: Color(0xFFB6BDB9),
                fontSize: 12,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReserveBar extends StatelessWidget {
  const _ReserveBar({required this.onReserve, required this.venue});

  final VoidCallback? onReserve;
  final VenueRecord venue;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x19000000),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HOURLY RATE',
                  style: TextStyle(
                    color: Color(0xFF8C9691),
                    fontSize: 8,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: _money(venue.price, venue.currency),
                          style: const TextStyle(
                            color: Color(0xFF1F2422),
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const TextSpan(
                          text: '/hr',
                          style: TextStyle(
                            color: Color(0xFF59645F),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onReserve,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF007B57),
              fixedSize: const Size(175, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            label: const Text(
              'Reserve',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            icon: const Icon(Icons.bolt_rounded, size: 18),
            iconAlignment: IconAlignment.end,
          ),
        ],
      ),
    );
  }
}

// Kept as a visual reference for the supplied design; production uses the
// platform date picker above so dates, locale, and accessibility stay correct.
// ignore: unused_element
class _BookingDateSheet extends StatelessWidget {
  const _BookingDateSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 565,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAF9),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFBFC7C3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 17, 12, 5),
            child: Row(
              children: [
                const Text(
                  'Select Date',
                  style: TextStyle(
                    color: Color(0xFF252A28),
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: _Calendar(),
          ),
          const Spacer(),
          Container(
            height: 78,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E7E4))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF4C5651),
                      fixedSize: const Size.fromHeight(49),
                      side: const BorderSide(color: Color(0xFFB8C1BD)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF007B57),
                      fixedSize: const Size.fromHeight(49),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Select'),
                        SizedBox(width: 7),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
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

class _Calendar extends StatelessWidget {
  const _Calendar();

  static const days = [
    '28',
    '29',
    '30',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10',
    '11',
    '12',
    '13',
    '14',
    '15',
    '16',
    '17',
    '18',
    '19',
    '20',
    '21',
    '22',
    '23',
    '24',
    '25',
    '26',
    '27',
    '28',
    '29',
    '30',
    '31',
    '1',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Icon(Icons.chevron_left_rounded),
            Spacer(),
            Text(
              'May 2024',
              style: TextStyle(
                color: Color(0xFF333835),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            Spacer(),
            Icon(Icons.chevron_right_rounded),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (final day in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
              SizedBox(
                width: 36,
                child: Text(
                  day,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF78827D),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: days.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 43,
          ),
          itemBuilder: (context, index) {
            final selected = days[index] == '17' && index == 19;
            final outside = index < 3 || index == days.length - 1;
            return Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF008B63) : null,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  days[index],
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : outside
                        ? const Color(0xFFD0D6D3)
                        : const Color(0xFF3C4440),
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _BookingHeader extends StatelessWidget {
  const _BookingHeader({
    required this.title,
    required this.onBack,
    this.showAvatar = false,
  });

  final String title;
  final VoidCallback onBack;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAF9),
        border: Border(bottom: BorderSide(color: Color(0xFFE1E6E3))),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 23),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF007B57),
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (showAvatar)
            const Padding(
              padding: EdgeInsets.only(right: 15),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: Color(0xFFD7E1DC),
                child: Icon(
                  Icons.person_rounded,
                  color: Color(0xFF54615B),
                  size: 22,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BookingSummaryCard extends StatelessWidget {
  const _BookingSummaryCard({required this.request});

  final BookingRequest request;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 168,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE6EAE8)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const _MintIcon(icon: Icons.calendar_month_outlined),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Date',
                      style: TextStyle(color: Color(0xFF73807A), fontSize: 11),
                    ),
                    Text(
                      _longDate(request.startsAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF2D3330),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const _MintIcon(icon: Icons.schedule_rounded),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Time',
                      style: TextStyle(color: Color(0xFF73807A), fontSize: 11),
                    ),
                    Text(
                      _timeSummary(request.startsAt, request.endsAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF2D3330),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentMethods extends StatelessWidget {
  const _PaymentMethods();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE4FAF2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF00A875), width: 1.5),
      ),
      child: const Row(
        children: [
          _MintIcon(icon: Icons.storefront_outlined),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pay at venue',
                  style: TextStyle(
                    color: Color(0xFF2B312E),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'No online charge is made today',
                  style: TextStyle(color: Color(0xFF68746E), fontSize: 10),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle_rounded, color: Color(0xFF008B63), size: 21),
        ],
      ),
    );
  }
}

class _PriceSummary extends StatelessWidget {
  const _PriceSummary({required this.venue});

  final VenueRecord venue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Price Summary',
            style: TextStyle(
              color: Color(0xFF2D3330),
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          _PriceRow(
            label: 'Venue rate',
            value: _money(venue.price, venue.currency),
          ),
          const SizedBox(height: 13),
          const _PriceRow(label: 'Due now', value: '0.00'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: Color(0xFFD9DEDB)),
          ),
          _PriceRow(
            label: 'Due at venue',
            value: _money(venue.price, venue.currency),
            total: true,
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.total = false,
  });

  final String label;
  final String value;
  final bool total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: total ? const Color(0xFF303633) : const Color(0xFF65706B),
              fontSize: total ? 19 : 13,
              fontWeight: total ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: TextStyle(
                color: total
                    ? const Color(0xFF00A875)
                    : const Color(0xFF48534D),
                fontSize: total ? 19 : 13,
                fontWeight: total ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAF9),
        border: Border(bottom: BorderSide(color: Color(0xFFE1E6E3))),
      ),
      child: const Row(
        children: [
          Icon(Icons.sports_soccer_rounded, color: Color(0xFF007B57), size: 23),
          SizedBox(width: 7),
          Text(
            'PitchPerfect',
            style: TextStyle(
              color: Color(0xFF007B57),
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmedVenueCard extends StatelessWidget {
  const _ConfirmedVenueCard({required this.booking});

  final BookingRecord booking;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 358,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDDE4E0)),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 358,
            height: 142,
            child: _BookingReferenceCrop(
              source: Rect.fromLTWH(1410, 744, 358, 142),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        booking.venueName,
                        style: TextStyle(
                          color: Color(0xFF2A302D),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF008B63),
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                _VenueDetail(
                  icon: Icons.calendar_today_outlined,
                  text: _longDate(booking.startsAt),
                ),
                const SizedBox(height: 8),
                _VenueDetail(
                  icon: Icons.schedule_rounded,
                  text: _timeSummary(booking.startsAt, booking.endsAt),
                ),
                const SizedBox(height: 8),
                _VenueDetail(
                  icon: Icons.location_on_outlined,
                  text: booking.location,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VenueDetail extends StatelessWidget {
  const _VenueDetail({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF62706A), size: 17),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF56615C), fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _BookingBottomBar extends StatelessWidget {
  const _BookingBottomBar({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return AppBottomNavigation(selectedIndex: 1, onTap: onNavigate);
  }
}

class _BookingReferenceCrop extends StatelessWidget {
  const _BookingReferenceCrop({required this.source});

  static const imageWidth = 4077.0;
  static const imageHeight = 2651.0;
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
                'assets/reference/booking_reference.png',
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
