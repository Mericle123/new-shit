import 'package:flutter/material.dart';

import 'app_ui.dart';
import 'auth.dart';

class PublicAccountScreen extends StatelessWidget {
  const PublicAccountScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  void _showLaunchNotice(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'We will add secure customer accounts in the next release.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appCanvas,
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: 3,
        onTap: onNavigate,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 34),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Profile',
                    style: TextStyle(
                      color: Color(0xFF17201C),
                      fontSize: 28,
                      height: 1.1,
                      letterSpacing: -0.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Browse Athletic Commons freely—no account required.',
                    style: TextStyle(
                      color: Color(0xFF6A746F),
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF007B57), Color(0xFF13A77B)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2600573E),
                          blurRadius: 24,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: const AthleticCommonsLogo(size: 64),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Customer accounts\nare coming soon',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.2,
                            letterSpacing: -0.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'For now, you can explore venues, compare facilities, and complete guest booking details without creating an account.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 12.5,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'COMING WITH ACCOUNTS',
                    style: TextStyle(
                      color: Color(0xFF69736F),
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 11),
                  const _PublicFeatureCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'Booking history and receipts',
                    body:
                        'Keep every confirmation and payment record together.',
                  ),
                  const SizedBox(height: 10),
                  const _PublicFeatureCard(
                    icon: Icons.favorite_border_rounded,
                    title: 'Saved grounds and gyms',
                    body: 'Return to your favourite facilities in one tap.',
                  ),
                  const SizedBox(height: 10),
                  const _PublicFeatureCard(
                    icon: Icons.flash_on_outlined,
                    title: 'Faster checkout',
                    body:
                        'Reuse your profile and preferences for future bookings.',
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: () => onNavigate(1),
                      icon: const Icon(Icons.explore_outlined),
                      label: const Text('Continue exploring'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _showLaunchNotice(context),
                      icon: const Icon(Icons.notifications_none_rounded),
                      label: const Text('Account launch updates'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: appGreen,
                        side: const BorderSide(color: Color(0xFFB9D8CD)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PublicFeatureCard extends StatelessWidget {
  const _PublicFeatureCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE0E7E3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: appGreen, size: 22),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF202724),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    color: Color(0xFF6A746F),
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
