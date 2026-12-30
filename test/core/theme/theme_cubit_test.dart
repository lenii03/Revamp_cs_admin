import 'package:el_csadmin/core/theme/theme_cubit.dart';
import 'package:el_csadmin/data/local/app_preferences_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts dark when nothing is saved, like old CS Admin', () {
    expect(ThemeCubit(AppPreferencesStore()).state, ThemeMode.dark);
  });

  test('starts light when TRUE is saved', () async {
    final prefs = AppPreferencesStore();
    await prefs.setLightTheme(true);
    expect(ThemeCubit(prefs).state, ThemeMode.light);
  });

  test('toggle saves the chosen theme', () {
    final prefs = AppPreferencesStore();
    final cubit = ThemeCubit(prefs);

    cubit.toggleTheme();
    expect(cubit.state, ThemeMode.light);
    expect(prefs.isLightTheme, isTrue);

    cubit.toggleTheme();
    expect(cubit.state, ThemeMode.dark);
    expect(prefs.isLightTheme, isFalse);
  });
}
