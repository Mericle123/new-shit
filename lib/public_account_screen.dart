import 'package:flutter/material.dart';

import 'app_ui.dart';
import 'auth.dart';

class PublicAccountScreen extends StatelessWidget {
  const PublicAccountScreen({
    super.key,
    required this.onNavigate,
    required this.onSignIn,
    required this.onSignUp,
  });

  final ValueChanged<int> onNavigate;
  final VoidCallback onSignIn;
  final VoidCallback onSignUp;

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
                          'Your bookings,\nwherever you play',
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
                          'Create a secure account to keep confirmations, receipts, and preferences together. Browsing stays open to everyone.',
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
                    'WITH YOUR ACCOUNT',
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
                      onPressed: onSignUp,
                      icon: const Icon(Icons.person_add_alt_1_outlined),
                      label: const Text('Create an account'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: onSignIn,
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Sign in'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: appGreen,
                        side: const BorderSide(color: Color(0xFFB9D8CD)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => onNavigate(1),
                    child: const Text('Continue exploring'),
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
