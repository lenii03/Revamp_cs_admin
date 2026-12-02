import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/local/session_service.dart';

/// Stores the theme like old CS Admin: "TRUE" means light, anything else dark.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._sessionService)
    : super(
        _sessionService.read(SessionKey.themeMode) == 'TRUE'
            ? ThemeMode.light
            : ThemeMode.dark,
      );

  final SessionService _sessionService;

  void toggleTheme() {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(next);
    _sessionService.write(
      SessionKey.themeMode,
      next == ThemeMode.light ? 'TRUE' : 'FALSE',
    );
  }
}
