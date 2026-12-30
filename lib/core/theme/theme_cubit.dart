import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/local/app_preferences_store.dart';

/// Stores the theme like old CS Admin: "TRUE" means light, anything else dark.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._preferencesStore)
    : super(_preferencesStore.isLightTheme ? ThemeMode.light : ThemeMode.dark);

  final AppPreferencesStore _preferencesStore;

  void toggleTheme() {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(next);
    _preferencesStore.setLightTheme(next == ThemeMode.light);
  }
}
