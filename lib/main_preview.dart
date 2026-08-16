import 'package:flutter/material.dart';

import 'main.dart';

/// Development-only entry point for previewing the complete customer UI
/// without connecting to Cloudflare or Firebase.
void main() {
  configureSystemUi();
  runApp(const BookingApp());
}
