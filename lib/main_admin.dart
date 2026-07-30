import 'package:flutter/material.dart';

import 'main.dart';

void main() {
  configureSystemUi();
  runApp(const AdminBookingApp());
}

class AdminBookingApp extends StatelessWidget {
  const AdminBookingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const BookingApp(requireAuthentication: true, adminOnly: true);
  }
}
