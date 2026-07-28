import 'package:flutter/material.dart';

import 'app_ui.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  int _selectedDuration = 60;
  String _selectedTime = '11:00 - 12:00\nPM';

  void _openDatePicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _BookingDateSheet(),
    );
  }

  void _openPayment() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConfirmPayScreen(onNavigate: widget.onNavigate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    selectedDuration: _selectedDuration,
                    selectedTime: _selectedTime,
                    onDurationChanged: (value) {
                      setState(() => _selectedDuration = value);
                    },
                    onTimeChanged: (value) {
                      setState(() => _selectedTime = value);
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
              child: _ReserveBar(onReserve: _openPayment),
            ),
          ],
        ),
      ),
    );
  }
}

class ConfirmPayScreen extends StatelessWidget {
  const ConfirmPayScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  void _confirm(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => BookingConfirmedScreen(onNavigate: onNavigate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _BookingBottomBar(
        onNavigate: (index) {
          Navigator.of(context).pop();
          onNavigate(index);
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
                    const _BookingSummaryCard(),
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
                          onPressed: () {},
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
                    const _PriceSummary(),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _confirm(context),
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
                      label: const Text(
                        'Confirm and Pay',
                        style: TextStyle(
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
                            'SECURE SSL PAYMENT',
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
  const BookingConfirmedScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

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
                      'Your court is secured. Get ready to hit the\npitch and show them what you’ve got!',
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
                      child: const Text(
                        'Booking Ref: #AC-98234',
                        style: TextStyle(
                          color: Color(0xFF47524D),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    const _ConfirmedVenueCard(),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: () {},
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
    required this.selectedDuration,
    required this.selectedTime,
    required this.onDurationChanged,
    required this.onTimeChanged,
    required this.onDateTap,
  });

  final int selectedDuration;
  final String selectedTime;
  final ValueChanged<int> onDurationChanged;
  final ValueChanged<String> onTimeChanged;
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
                const Text(
                  'Grand Slam Indoor\nCourt',
                  style: TextStyle(
                    color: Color(0xFF202422),
                    fontSize: 26,
                    height: 1.05,
                    letterSpacing: -0.7,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 13),
                const Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFF20A482),
                      size: 17,
                    ),
                    SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Central District, Metropolis',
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
                      child: const Row(
                        children: [
                          Text(
                            'May 2024',
                            style: TextStyle(
                              color: Color(0xFF68726D),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 5),
                          Icon(Icons.keyboard_arrow_down_rounded, size: 17),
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
                    child: const Row(
                      children: [
                        _MintIcon(icon: Icons.calendar_month_outlined),
                        SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SELECTED DATE',
                                style: TextStyle(
                                  color: Color(0xFF9AA39F),
                                  fontSize: 9,
                                  letterSpacing: 0.8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Friday, May 17, 2024',
                                style: TextStyle(
                                  color: Color(0xFF303532),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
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
                _TimeGrid(selected: selectedTime, onChanged: onTimeChanged),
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
                const _BookingField(
                  label: 'FULL NAME',
                  hint: 'Enter your full name',
                ),
                const SizedBox(height: 15),
                const _BookingField(
                  label: 'EMAIL ADDRESS',
                  hint: 'Enter your email',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 15),
                const _BookingField(
                  label: 'PHONE NUMBER',
                  hint: 'Enter your phone number',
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
  const _TimeGrid({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  static const slots = [
    '09:00 - 10:00\nAM',
    '10:00 - 11:00\nAM',
    '11:00 - 12:00\nPM',
    '12:00 - 01:00\nPM',
    '01:00 - 02:00\nPM',
    '02:00 - 03:00\nPM',
    '03:00 - 04:00\nPM',
    '04:00 - 05:00\nPM',
    '05:00 - 06:00\nPM',
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: slots.map((slot) {
        final active = slot == selected;
        final disabled = slot == slots.last;
        return InkWell(
          onTap: disabled ? null : () => onChanged(slot),
          borderRadius: BorderRadius.circular(9),
          child: Container(
            width: 104,
            height: 55,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: disabled
                  ? const Color(0xFFE8EBE9)
                  : active
                  ? const Color(0xFFDDF7EF)
                  : Colors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: active
                    ? const Color(0xFF00A875)
                    : const Color(0xFFE5E9E7),
              ),
            ),
            child: Text(
              slot,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: disabled
                    ? const Color(0xFFADB4B0)
                    : active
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

class _BookingField extends StatelessWidget {
  const _BookingField({
    required this.label,
    required this.hint,
    this.keyboardType,
  });

  final String label;
  final String hint;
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
  const _ReserveBar({required this.onReserve});

  final VoidCallback onReserve;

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
          const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HOURLY RATE',
                style: TextStyle(
                  color: Color(0xFF8C9691),
                  fontSize: 8,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '\$45',
                      style: TextStyle(
                        color: Color(0xFF1F2422),
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: '/hr',
                      style: TextStyle(color: Color(0xFF59645F), fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: onReserve,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF007B57),
              fixedSize: const Size(198, 52),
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
  const _BookingSummaryCard();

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
      child: const Column(
        children: [
          Row(
            children: [
              _MintIcon(icon: Icons.calendar_month_outlined),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date',
                      style: TextStyle(color: Color(0xFF73807A), fontSize: 11),
                    ),
                    Text(
                      'Friday, May 17, 2024',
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
          SizedBox(height: 16),
          Row(
            children: [
              _MintIcon(icon: Icons.schedule_rounded),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time',
                      style: TextStyle(color: Color(0xFF73807A), fontSize: 11),
                    ),
                    Text(
                      '11:00 AM - 12:00 PM (1 hour)',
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
    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          width: 250,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE4FAF2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF00A875), width: 1.5),
          ),
          child: const Row(
            children: [
              _MintIcon(icon: Icons.account_balance_outlined),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bank of Bhutan (BOB)',
                      style: TextStyle(
                        color: Color(0xFF2B312E),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Personal Account',
                      style: TextStyle(color: Color(0xFF68746E), fontSize: 10),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF008B63),
                size: 21,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 170,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE0E5E2)),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.black,
                child: Icon(Icons.apple_rounded, color: Colors.white),
              ),
              SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Apple Pay',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PriceSummary extends StatelessWidget {
  const _PriceSummary();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Price Summary',
            style: TextStyle(
              color: Color(0xFF2D3330),
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 20),
          _PriceRow(label: 'Base rate', value: '\$45.00'),
          SizedBox(height: 13),
          _PriceRow(label: 'Service fee', value: '\$5.00'),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: Color(0xFFD9DEDB)),
          ),
          _PriceRow(label: 'Total', value: '\$50.00', total: true),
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
        Text(
          label,
          style: TextStyle(
            color: total ? const Color(0xFF303633) : const Color(0xFF65706B),
            fontSize: total ? 19 : 13,
            fontWeight: total ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: total ? const Color(0xFF00A875) : const Color(0xFF48534D),
            fontSize: total ? 19 : 13,
            fontWeight: total ? FontWeight.w700 : FontWeight.w500,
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
  const _ConfirmedVenueCard();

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
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Premier Turf Arena',
                        style: TextStyle(
                          color: Color(0xFF2A302D),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF008B63),
                      size: 20,
                    ),
                  ],
                ),
                SizedBox(height: 13),
                _VenueDetail(
                  icon: Icons.calendar_today_outlined,
                  text: 'Friday 17 May, 2024',
                ),
                SizedBox(height: 8),
                _VenueDetail(
                  icon: Icons.schedule_rounded,
                  text: '18:00 - 19:30 (90 mins)',
                ),
                SizedBox(height: 8),
                _VenueDetail(
                  icon: Icons.location_on_outlined,
                  text: 'South Campus, Building B',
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
