import 'package:material_ui/material_ui.dart';

import 'bootstrap.dart';

/// Gives the app services to every screen below it.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'No AppScope above this context.');
    return s!.services;
  }

  /// Null without a scope (the shell alone in a test).
  static AppServices? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()?.services;

  @override
  bool updateShouldNotify(AppScope old) => services != old.services;
}
