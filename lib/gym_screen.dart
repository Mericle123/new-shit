import 'package:flutter/material.dart';

import 'app_ui.dart';

const _gymGreen = Color(0xFF007B57);
const _gymMint = Color(0xFF12BF89);
const _gymBackground = Color(0xFFF6F8FA);
const _gymText = Color(0xFF202522);

class GymResultsScreen extends StatelessWidget {
  const GymResultsScreen({
    super.key,
    required this.onNavigate,
    required this.header,
  });

  final ValueChanged<int> onNavigate;
  final Widget header;

  void _openGym(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GymScreen(onNavigate: onNavigate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _gymBackground,
      bottomNavigationBar: _GymBottomBar(
        onNavigate: (index) {
          if (index != 1) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            onNavigate(index);
          }
        },
      ),
      body: _GymScaledBody(
        child: Column(
          children: [
            header,
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 25, 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            '3 gyms found',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _gymText,
                              fontSize: 24,
                              letterSpacing: -0.6,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(width: 14),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.map_outlined,
                                color: _gymGreen,
                                size: 19,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Show Map',
                                style: TextStyle(
                                  color: _gymGreen,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _GymVenueCard(
                      source: const Rect.fromLTWH(1881, 162, 390, 187),
                      name: 'Athletic Commons Elite Gym',
                      rating: '4.9',
                      location: '0.7 miles away • Central District',
                      tags: const ['PREMIUM', 'TRAINERS', 'SAUNA'],
                      price: '\$49',
                      badge: 'TOP RATED',
                      onTap: () => _openGym(context),
                    ),
                    const SizedBox(height: 18),
                    _GymVenueCard(
                      source: const Rect.fromLTWH(2315, 149, 390, 175),
                      name: 'Ironworks Fitness Lab',
                      rating: '4.8',
                      location: '1.4 miles away • Downtown',
                      tags: const ['24/7', 'STRENGTH', 'COACHING'],
                      price: '\$39',
                      badge: 'POPULAR',
                      onTap: () => _openGym(context),
                    ),
                    const SizedBox(height: 18),
                    _GymVenueCard(
                      source: const Rect.fromLTWH(1897, 1362, 255, 325),
                      name: 'Riverside Wellness Club',
                      rating: '4.7',
                      location: '2.2 miles away • Riverside',
                      tags: const ['YOGA', 'RECOVERY', 'POOL'],
                      price: '\$35',
                      onTap: () => _openGym(context),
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

class _GymVenueCard extends StatelessWidget {
  const _GymVenueCard({
    required this.source,
    required this.name,
    required this.rating,
    required this.location,
    required this.tags,
    required this.price,
    required this.onTap,
    this.badge,
  });

  final Rect source;
  final String name;
  final String rating;
  final String location;
  final List<String> tags;
  final String price;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 322,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE4E9E6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x10000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: 190,
                child: Stack(
                  children: [
                    Positioned.fill(child: _GymReferenceCrop(source: source)),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: Color(0x990F211A),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite_border_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                    if (badge != null)
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Container(
                          height: 25,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: _gymGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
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
                  padding: const EdgeInsets.fromLTRB(15, 13, 15, 11),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _gymText,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.star_rounded,
                            color: _gymGreen,
                            size: 17,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            rating,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            color: Color(0xFF56615C),
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF56615C),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 4,
                              children: tags
                                  .map(
                                    (tag) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECEFED),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        tag,
                                        style: const TextStyle(
                                          color: Color(0xFF53605A),
                                          fontSize: 8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            price,
                            style: const TextStyle(
                              color: _gymGreen,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Text(
                            '/mo',
                            style: TextStyle(
                              color: Color(0xFF56615C),
                              fontSize: 11,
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
        ),
      ),
    );
  }
}

class GymScreen extends StatefulWidget {
  const GymScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<GymScreen> createState() => _GymScreenState();
}

class _GymScreenState extends State<GymScreen> {
  int _selectedPlan = 1;

  void _navigateToTab(int index) {
    if (index == 1) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onNavigate(index);
  }

  void _openMembership() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MembershipPeriodScreen(
          onComplete: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.onNavigate(1);
          },
        ),
      ),
    );
  }

  void _openTrainer() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TrainerProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _gymBackground,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _GymActionBar(
            eyebrow: 'MONTHLY RATE',
            price:
                '\$${_selectedPlan == 0
                    ? '29'
                    : _selectedPlan == 1
                    ? '49'
                    : '89'}',
            suffix: _selectedPlan == 2 ? '/day' : '/mo',
            label: _selectedPlan == 2
                ? 'Reserve Day Pass'
                : 'Reserve Membership',
            onPressed: _openMembership,
          ),
          _GymBottomBar(onNavigate: _navigateToTab),
        ],
      ),
      body: _GymScaledBody(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: SizedBox(
            width: 390,
            height: 1580,
            child: _GymOverview(
              selectedPlan: _selectedPlan,
              onPlanSelected: (index) => setState(() => _selectedPlan = index),
              onBack: () => Navigator.of(context).pop(),
              onTrainerTap: _openTrainer,
            ),
          ),
        ),
      ),
    );
  }
}

class _GymOverview extends StatelessWidget {
  const _GymOverview({
    required this.selectedPlan,
    required this.onPlanSelected,
    required this.onBack,
    required this.onTrainerTap,
  });

  final int selectedPlan;
  final ValueChanged<int> onPlanSelected;
  final VoidCallback onBack;
  final VoidCallback onTrainerTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: _gymBackground)),
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 268,
          child: _GymReferenceCrop(source: Rect.fromLTWH(1881, 84, 390, 266)),
        ),
        Positioned(
          left: 10,
          top: 10,
          child: _TransparentHitButton(onTap: onBack),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: 238,
          height: 142,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _gymBackground,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
          ),
        ),
        Positioned(
          left: 16,
          top: 260,
          child: Row(
            children: [
              Container(
                width: 23,
                height: 23,
                decoration: const BoxDecoration(
                  color: _gymGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.star_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'ATHLETIC COMMONS',
                style: TextStyle(
                  color: _gymGreen,
                  fontSize: 11,
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const Positioned(
          left: 16,
          top: 297,
          child: Text(
            'Athletic Commons\nElite Gym',
            style: TextStyle(
              color: _gymText,
              fontSize: 24,
              height: 1.15,
              letterSpacing: -0.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Positioned(right: 17, top: 305, child: _RatingPill(rating: '4.9')),
        const Positioned(
          left: 16,
          top: 361,
          child: Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Color(0xFF53605A),
              ),
              SizedBox(width: 4),
              Text(
                'Central District, Metropolis',
                style: TextStyle(color: Color(0xFF53605A), fontSize: 13),
              ),
            ],
          ),
        ),
        const Positioned(
          left: 16,
          top: 414,
          child: _SectionEyebrow('FEATURED PERKS'),
        ),
        Positioned(
          left: 16,
          right: 16,
          top: 442,
          child: Row(
            children: [
              const Expanded(
                child: _PerkCard(
                  icon: Icons.fitness_center_rounded,
                  title: 'Personal Training',
                  action: 'Book a Session →',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PerkCard(
                  icon: Icons.hot_tub_outlined,
                  title: 'Sauna & Recovery',
                  action: 'Explore Spa →',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Spa and recovery options are available.',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const Positioned(
          left: 16,
          top: 575,
          child: Text(
            'Select Membership\nPlan',
            style: TextStyle(
              color: _gymText,
              fontSize: 23,
              height: 1.18,
              letterSpacing: -0.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Positioned(
          right: 16,
          top: 585,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8ECEA),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              children: [
                Text(
                  'MONTHLY\nBILLING',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF59635E),
                    fontSize: 8,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 5),
                Icon(Icons.keyboard_arrow_down_rounded, size: 17),
              ],
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          top: 650,
          child: Column(
            children: [
              _MembershipPlanCard(
                eyebrow: 'ENTRY LEVEL',
                title: 'Student',
                price: '\$29',
                suffix: '/mo',
                selected: selectedPlan == 0,
                onTap: () => onPlanSelected(0),
              ),
              const SizedBox(height: 14),
              _MembershipPlanCard(
                eyebrow: 'RECOMMENDED',
                title: 'Standard',
                price: '\$49',
                suffix: '/mo',
                selected: selectedPlan == 1,
                onTap: () => onPlanSelected(1),
              ),
              const SizedBox(height: 14),
              _MembershipPlanCard(
                eyebrow: 'WALK IN',
                title: 'Regular',
                price: '\$89',
                suffix: '/day',
                selected: selectedPlan == 2,
                onTap: () => onPlanSelected(2),
              ),
            ],
          ),
        ),
        const Positioned(
          left: 16,
          top: 1110,
          child: Text(
            'Featured Trainers',
            style: TextStyle(
              color: _gymText,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Positioned(
          right: 12,
          top: 1100,
          child: TextButton(
            onPressed: onTrainerTap,
            child: const Text(
              'View All →',
              style: TextStyle(
                color: _gymGreen,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 0,
          top: 1155,
          height: 370,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            children: [
              _TrainerCard(
                name: 'Marcus Chen',
                role: 'Elite Strength Coach',
                reviews: '124 reviews',
                rating: '4.9',
                source: const Rect.fromLTWH(1897, 1362, 255, 325),
                onTap: onTrainerTap,
              ),
              const SizedBox(width: 14),
              _TrainerCard(
                name: 'Elena Rodriguez',
                role: 'Yoga & Mobility Coach',
                reviews: '92 reviews',
                rating: '4.8',
                source: const Rect.fromLTWH(2170, 1362, 88, 325),
                onTap: onTrainerTap,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TrainerProfileScreen extends StatelessWidget {
  const TrainerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _gymBackground,
      bottomNavigationBar: _GymActionBar(
        eyebrow: 'NEXT SLOT · TUE 9AM',
        price: '\$85',
        suffix: '/hr',
        label: 'Book Session',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const TrainerSelectionScreen(sessionOnly: true),
            ),
          );
        },
      ),
      body: _GymScaledBody(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: SizedBox(
            width: 390,
            height: 1050,
            child: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: _gymBackground)),
                Container(
                  height: 66,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.sports_soccer_rounded,
                        color: _gymGreen,
                        size: 21,
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'Athletic Commons',
                        style: TextStyle(
                          color: _gymGreen,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.share_outlined, size: 21),
                      const SizedBox(width: 18),
                      const Icon(Icons.favorite_border_rounded, size: 22),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 66,
                  height: 257,
                  child: _GymReferenceCrop(
                    source: Rect.fromLTWH(2315, 149, 390, 257),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 273,
                  child: Container(
                    height: 27,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _gymGreen,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'TOP RATED PRO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 16,
                  top: 305,
                  child: Text(
                    'Marcus Chen',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 344,
                  child: Container(
                    height: 184,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE3E8E5)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: Color(0xFFFFAA24),
                              size: 21,
                            ),
                            SizedBox(width: 4),
                            Text(
                              '4.9',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 7),
                            Text(
                              '(124 reviews)',
                              style: TextStyle(
                                color: Color(0xFF66716B),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 25),
                        Divider(),
                        SizedBox(height: 9),
                        _ProfileFact(
                          icon: Icons.history_rounded,
                          title: '10+ Years',
                          suffix: 'Experience',
                        ),
                        SizedBox(height: 17),
                        _ProfileFact(
                          icon: Icons.verified_user_outlined,
                          title: 'Certified',
                          suffix: 'NSCA-CSCS',
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 550,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE3E8E5)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Trainer Information',
                          style: TextStyle(
                            color: _gymGreen,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 13),
                        Text(
                          'I believe strength is the foundation of all human '
                          'movement. With over a decade of experience training '
                          'professional athletes and high-performance executives, '
                          'my approach blends scientifically-backed weightlifting '
                          'protocols with functional mobility.\n\n'
                          'My mission is to transform not just your physique, but '
                          'your mindset toward physical capability. Whether you’re '
                          'looking to break a plateau or coming back from an injury, '
                          'we will build a resilient, athletic body that’s ready for '
                          'any challenge.',
                          style: TextStyle(
                            color: Color(0xFF56615C),
                            fontSize: 14,
                            height: 1.62,
                          ),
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

class MembershipPeriodScreen extends StatefulWidget {
  const MembershipPeriodScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<MembershipPeriodScreen> createState() => _MembershipPeriodScreenState();
}

class _MembershipPeriodScreenState extends State<MembershipPeriodScreen> {
  int _duration = 1;

  String get _days => const ['30', '92', '183', '365'][_duration];
  String get _total =>
      const ['\$89.00', '\$240.00', '\$450.00', '\$799.00'][_duration];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _gymBackground,
      body: SafeArea(
        child: Column(
          children: [
            _FlowHeader(
              title: 'Athletic Commons',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Membership Period',
                      style: TextStyle(
                        color: _gymText,
                        fontSize: 25,
                        letterSpacing: -0.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Select when you would like your membership\nto begin and its duration.',
                      style: TextStyle(
                        color: Color(0xFF68726D),
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _SectionEyebrow('CHOOSE DURATION'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _DurationChoice(
                          value: '1',
                          unit: 'MONTH',
                          selected: _duration == 0,
                          onTap: () => setState(() => _duration = 0),
                        ),
                        const SizedBox(width: 8),
                        _DurationChoice(
                          value: '3',
                          unit: 'MONTHS',
                          selected: _duration == 1,
                          onTap: () => setState(() => _duration = 1),
                        ),
                        const SizedBox(width: 8),
                        _DurationChoice(
                          value: '6',
                          unit: 'MONTHS',
                          selected: _duration == 2,
                          onTap: () => setState(() => _duration = 2),
                        ),
                        const SizedBox(width: 8),
                        _DurationChoice(
                          value: '1',
                          unit: 'YEAR',
                          selected: _duration == 3,
                          onTap: () => setState(() => _duration = 3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _DateInfoCard(
                      label: 'JOIN DATE',
                      value: 'Monday, June 10, 2024',
                      icon: Icons.calendar_today_outlined,
                    ),
                    const SizedBox(height: 16),
                    const _DateInfoCard(
                      label: 'EXPIRY DATE',
                      value: 'Tuesday, Sept 10,\n2024',
                      icon: Icons.event_busy_outlined,
                      muted: true,
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF1FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFDDE6F5)),
                      ),
                      child: Column(
                        children: [
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'SUMMARY',
                              style: TextStyle(
                                color: Color(0xFF6D7686),
                                fontSize: 11,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          _SummaryRow(
                            label: 'Plan Duration',
                            value: '$_days Days',
                          ),
                          const SizedBox(height: 19),
                          const _SummaryRow(
                            label: 'Membership Type',
                            value: 'Premium Access',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 19),
                            child: Divider(height: 1),
                          ),
                          _SummaryRow(
                            label: 'Total Price',
                            value: _total,
                            prominent: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => GuestInformationScreen(
                                onComplete: widget.onComplete,
                              ),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _gymMint,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        child: const Text(
                          'Continue to Payment  →',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Back to membership selection',
                          style: TextStyle(
                            color: Color(0xFF56615C),
                            fontSize: 12,
                          ),
                        ),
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

class GuestInformationScreen extends StatelessWidget {
  const GuestInformationScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _gymBackground,
      body: SafeArea(
        child: Column(
          children: [
            _FlowHeader(
              title: 'PitchPerfect',
              trailingClose: true,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Guest information',
                      style: TextStyle(
                        color: _gymText,
                        fontSize: 27,
                        letterSpacing: -0.7,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const _LabeledField(
                      label: 'Full Name',
                      hint: 'John Doe',
                      keyboardType: TextInputType.name,
                    ),
                    const SizedBox(height: 22),
                    const _LabeledField(
                      label: 'Email Address',
                      hint: 'john@example.com',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 22),
                    const _LabeledField(
                      label: 'Phone Number',
                      hint: '+1 (555) 000-0000',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 13),
                    const Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          color: Color(0xFF66716B),
                          size: 13,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Your data is encrypted and never shared with third parties.',
                            style: TextStyle(
                              color: Color(0xFF66716B),
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    const Divider(),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TrainerSelectionScreen(
                                onComplete: onComplete,
                              ),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _gymGreen,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const Text(
                          'Continue  →',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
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

class TrainerSelectionScreen extends StatefulWidget {
  const TrainerSelectionScreen({
    super.key,
    this.onComplete,
    this.sessionOnly = false,
  });

  final VoidCallback? onComplete;
  final bool sessionOnly;

  @override
  State<TrainerSelectionScreen> createState() => _TrainerSelectionScreenState();
}

class _TrainerSelectionScreenState extends State<TrainerSelectionScreen> {
  int? _selectedTrainer;

  void _complete() {
    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: _gymMint, size: 52),
        title: const Text('Session request sent'),
        content: const Text(
          'Your trainer will confirm the selected time shortly.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _gymBackground,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 14),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE0E5E2))),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    foregroundColor: const Color(0xFF56615C),
                    side: BorderSide.none,
                    backgroundColor: const Color(0xFFF0F2F2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _selectedTrainer == null ? null : _complete,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    backgroundColor: _gymGreen,
                    disabledBackgroundColor: const Color(0xFFB8C0BC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: Text(widget.sessionOnly ? 'Book' : 'Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _FlowHeader(
              title: 'PitchPerfect',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 26, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.sessionOnly
                          ? 'Choose Your Trainer'
                          : 'Select a Professional Trainer',
                      style: const TextStyle(
                        color: _gymText,
                        fontSize: 22,
                        letterSpacing: -0.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 25),
                    InkWell(
                      onTap: () => setState(() => _selectedTrainer = -1),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          color: _selectedTrainer == -1
                              ? const Color(0xFFE6F4EF)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _selectedTrainer == -1
                                ? _gymGreen
                                : const Color(0xFFB9CEC4),
                            width: _selectedTrainer == -1 ? 1.7 : 1,
                          ),
                        ),
                        child: const Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Color(0xFFE8ECEA),
                              foregroundColor: Color(0xFF66716B),
                              child: Icon(Icons.person_off_outlined),
                            ),
                            SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Skip Trainer',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Just book the pitch,\nI’ll train solo.',
                                  style: TextStyle(
                                    color: Color(0xFF5F6964),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      height: 455,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _SelectableTrainerCard(
                            name: 'Marcus Vance',
                            role: 'ELITE STRIKER COACH',
                            rating: '4.9',
                            price: '\$45',
                            source: const Rect.fromLTWH(3660, 384, 276, 277),
                            selected: _selectedTrainer == 0,
                            onTap: () => setState(() => _selectedTrainer = 0),
                          ),
                          const SizedBox(width: 14),
                          _SelectableTrainerCard(
                            name: 'Elena Rodriguez',
                            role: 'AGILITY COACH',
                            rating: '4.8',
                            price: '\$50',
                            source: const Rect.fromLTWH(3938, 384, 68, 277),
                            selected: _selectedTrainer == 1,
                            onTap: () => setState(() => _selectedTrainer = 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE3E8E5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.manage_accounts_outlined,
                            color: Color(0xFF66716B),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedTrainer == null
                                  ? 'Please select a trainer\nNo trainer selected'
                                  : _selectedTrainer == -1
                                  ? 'Solo booking\nNo trainer needed'
                                  : 'Trainer selected\n${_selectedTrainer == 0 ? 'Marcus Vance' : 'Elena Rodriguez'}',
                              style: const TextStyle(
                                color: Color(0xFF57615C),
                                fontSize: 12,
                                height: 1.4,
                              ),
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

class _MembershipPlanCard extends StatelessWidget {
  const _MembershipPlanCard({
    required this.eyebrow,
    required this.title,
    required this.price,
    required this.suffix,
    required this.selected,
    required this.onTap,
  });

  final String eyebrow;
  final String title;
  final String price;
  final String suffix;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          height: 132,
          padding: const EdgeInsets.fromLTRB(19, 18, 17, 17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? _gymGreen : const Color(0xFFD2DBD6),
              width: selected ? 1.7 : 1,
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x19007B57),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow,
                    style: TextStyle(
                      color: selected ? _gymGreen : const Color(0xFF53605A),
                      fontSize: 10,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: _gymText,
                      fontSize: 21,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        price,
                        style: const TextStyle(
                          color: _gymGreen,
                          fontSize: 24,
                          height: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        suffix,
                        style: const TextStyle(
                          color: Color(0xFF56615C),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (selected)
                const Positioned(
                  right: 0,
                  top: 0,
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: _gymGreen,
                    size: 21,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainerCard extends StatelessWidget {
  const _TrainerCard({
    required this.name,
    required this.role,
    required this.reviews,
    required this.rating,
    required this.source,
    required this.onTap,
  });

  final String name;
  final String role;
  final String reviews;
  final String rating;
  final Rect source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 252,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE1E6E3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 225,
                child: Stack(
                  children: [
                    Positioned.fill(child: _GymReferenceCrop(source: source)),
                    Positioned(
                      left: 9,
                      top: 9,
                      child: _RatingPill(rating: rating),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: _gymText,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      role,
                      style: const TextStyle(
                        color: Color(0xFF56615C),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '($reviews)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF6D7672),
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'View Profile →',
                            style: TextStyle(
                              color: _gymGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectableTrainerCard extends StatelessWidget {
  const _SelectableTrainerCard({
    required this.name,
    required this.role,
    required this.rating,
    required this.price,
    required this.source,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String role;
  final String rating;
  final String price;
  final Rect source;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 276,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? _gymGreen : const Color(0xFFE1E6E3),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 277,
                child: Stack(
                  children: [
                    Positioned.fill(child: _GymReferenceCrop(source: source)),
                    if (selected)
                      const Positioned(
                        right: 12,
                        top: 12,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: _gymGreen,
                          child: Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: _gymText,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.star_rounded,
                          color: _gymGreen,
                          size: 16,
                        ),
                        Text(
                          rating,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      role,
                      style: const TextStyle(
                        color: _gymGreen,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ex-Pro with 12 years experience specializing in strength and athletic performance.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF66716B),
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          price,
                          style: const TextStyle(
                            color: _gymText,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Text(
                          '/hr',
                          style: TextStyle(
                            color: Color(0xFF66716B),
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8ECFF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Available',
                            style: TextStyle(
                              color: Color(0xFF667099),
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GymActionBar extends StatelessWidget {
  const _GymActionBar({
    required this.eyebrow,
    required this.price,
    required this.suffix,
    required this.label,
    required this.onPressed,
  });

  final String eyebrow;
  final String price;
  final String suffix;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: Container(
        height: 82,
        padding: const EdgeInsets.fromLTRB(17, 12, 17, 11),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE0E5E2))),
          boxShadow: [
            BoxShadow(
              color: Color(0x16000000),
              blurRadius: 14,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 98,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow,
                    maxLines: 2,
                    style: const TextStyle(
                      color: Color(0xFF59645E),
                      fontSize: 9,
                      height: 1.05,
                      letterSpacing: 0.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          price,
                          style: const TextStyle(
                            color: _gymText,
                            fontSize: 24,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          suffix,
                          style: const TextStyle(
                            color: Color(0xFF5F6964),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  backgroundColor: _gymGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  elevation: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.bolt_rounded, size: 18),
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

class _GymBottomBar extends StatelessWidget {
  const _GymBottomBar({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return AppBottomNavigation(selectedIndex: 1, onTap: onNavigate);
  }
}

class _FlowHeader extends StatelessWidget {
  const _FlowHeader({
    required this.title,
    required this.onBack,
    this.trailingClose = false,
  });

  final String title;
  final VoidCallback onBack;
  final bool trailingClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFDCE3DF))),
      ),
      child: Row(
        children: [
          if (!trailingClose)
            IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
            )
          else
            const SizedBox(width: 8),
          const Icon(Icons.sports_soccer_rounded, color: _gymGreen, size: 21),
          const SizedBox(width: 7),
          Text(
            title,
            style: const TextStyle(
              color: _gymGreen,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          if (trailingClose)
            IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    );
  }
}

class _PerkCard extends StatelessWidget {
  const _PerkCard({
    required this.icon,
    required this.title,
    required this.action,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 110,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE3E8E5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFE5F4EF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: _gymGreen, size: 18),
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _gymText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              action,
              style: const TextStyle(
                color: _gymGreen,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileFact extends StatelessWidget {
  const _ProfileFact({
    required this.icon,
    required this.title,
    required this.suffix,
  });

  final IconData icon;
  final String title;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: _gymGreen, size: 18),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 7),
        Text(
          suffix,
          style: const TextStyle(color: Color(0xFF64706A), fontSize: 11),
        ),
      ],
    );
  }
}

class _DurationChoice extends StatelessWidget {
  const _DurationChoice({
    required this.value,
    required this.unit,
    required this.selected,
    required this.onTap,
  });

  final String value;
  final String unit;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 82,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE8F5F0) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? _gymGreen : const Color(0xFFCBD6D0),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: selected ? _gymGreen : _gymText,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  color: selected ? _gymGreen : const Color(0xFF66716B),
                  fontSize: 8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateInfoCard extends StatelessWidget {
  const _DateInfoCard({
    required this.label,
    required this.value,
    required this.icon,
    this.muted = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: muted ? 110 : 88,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: muted ? const Color(0xFFF1F3F3) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: muted ? const Color(0xFFCBD4D0) : const Color(0xFFD8E0DC),
          style: muted ? BorderStyle.none : BorderStyle.solid,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: muted
                ? const Color(0xFFE4E8E6)
                : const Color(0xFFE5F7F0),
            child: Icon(
              icon,
              color: muted ? const Color(0xFF79827E) : _gymGreen,
              size: 21,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Color(0xFF707A75), fontSize: 9),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: _gymText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (muted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFE2E7E4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'CALCULATED',
                style: TextStyle(
                  color: _gymGreen,
                  fontSize: 7,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            const Icon(Icons.keyboard_arrow_down_rounded),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.prominent = false,
  });

  final String label;
  final String value;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: prominent ? _gymText : const Color(0xFF5E6963),
              fontSize: prominent ? 17 : 13,
              fontWeight: prominent ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: prominent ? _gymGreen : _gymText,
              fontSize: prominent ? 18 : 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.hint,
    required this.keyboardType,
  });

  final String label;
  final String hint;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _gymText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          keyboardType: keyboardType,
          cursorColor: _gymGreen,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF89938E), fontSize: 13),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: Color(0xFFC9D5CF)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: _gymGreen, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionEyebrow extends StatelessWidget {
  const _SectionEyebrow(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xFF4D5953),
        fontSize: 11,
        letterSpacing: 1,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _RatingPill extends StatelessWidget {
  const _RatingPill({required this.rating});

  final String rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD7DFDB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFFFA726), size: 17),
          const SizedBox(width: 3),
          Text(
            rating,
            style: const TextStyle(
              color: _gymText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransparentHitButton extends StatelessWidget {
  const _TransparentHitButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: const SizedBox(width: 48, height: 48),
    );
  }
}

class _GymScaledBody extends StatelessWidget {
  const _GymScaledBody({required this.child});

  final Widget child;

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
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _GymReferenceCrop extends StatelessWidget {
  const _GymReferenceCrop({required this.source});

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
