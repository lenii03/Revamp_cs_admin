import 'package:el_csadmin/core/theme/theme_cubit.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemorySession implements SessionService {
  final Map<String, String> values = {};

  @override
  String read(String key) => values[key] ?? '';

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('starts dark when nothing is saved, like old CS Admin', () {
    expect(ThemeCubit(_MemorySession()).state, ThemeMode.dark);
  });

  test('starts light when TRUE is saved', () {
    final session = _MemorySession()..values[SessionKey.themeMode] = 'TRUE';
    expect(ThemeCubit(session).state, ThemeMode.light);
  });

  test('toggle saves the chosen theme', () {
    final session = _MemorySession();
    final cubit = ThemeCubit(session);

    cubit.toggleTheme();
    expect(cubit.state, ThemeMode.light);
    expect(session.values[SessionKey.themeMode], 'TRUE');

    cubit.toggleTheme();
    expect(cubit.state, ThemeMode.dark);
    expect(session.values[SessionKey.themeMode], 'FALSE');
  });
}
