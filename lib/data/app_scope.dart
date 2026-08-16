import 'package:flutter/widgets.dart';

import 'app_backend.dart';

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.backend, required super.child});

  final AppBackend backend;

  static AppBackend of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget.');
    return scope!.backend;
  }

  static AppBackend? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()?.backend;

  @override
  bool updateShouldNotify(AppScope oldWidget) => backend != oldWidget.backend;
}
