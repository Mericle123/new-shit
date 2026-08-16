import 'package:flutter/material.dart';

import 'main.dart';

Future<void> main() => runConfiguredApplication(adminOnly: true);

class AdminBookingApp extends StatelessWidget {
  const AdminBookingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const BookingApp(requireAuthentication: true, adminOnly: true);
  }
}
