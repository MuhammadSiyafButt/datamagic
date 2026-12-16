import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/auth_service.dart';
import 'package:datamagic_lite/data/preferences_service.dart';

/// Provides [AuthService] and [PreferencesService] to the widget tree.
///
/// Use [AppProvider.of(context)] to obtain the services from any screen.
class AppProvider extends InheritedWidget {
  final AuthService auth;
  final PreferencesService prefs;

  const AppProvider({
    super.key,
    required this.auth,
    required this.prefs,
    required Widget child,
  }) : super(child: child);

  static AppProvider of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<AppProvider>();
    assert(provider != null, 'AppProvider not found in the widget tree');
    return provider!;
  }

  @override
  bool updateShouldNotify(covariant AppProvider old) =>
      auth != old.auth || prefs != old.prefs;
}
