import 'dart:io';

import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/core/logging/cs_log_navigator_observer.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/core/theme/theme_cubit.dart';
import 'package:el_csadmin/core/window_manager/windows_manage_helper.dart';
import 'package:el_csadmin/features/splash/presentation/pages/splash_screen.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:el_csadmin/features/updater/presentation/widgets/update_force_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';
import 'core/navigation/app_navigator.dart';
import 'data/local/app_preferences_store.dart';
import 'features/authentication/presentation/bloc/authentication_bloc.dart';
import 'injector.dart';
import 'shared/widgets/app_window_resize_frame.dart';
import 'shared/widgets/server_config_dialog.dart';

void main() async {
  WLog.config(
    logPath: '${Directory.current.path}\\csLog.csv',
    showDebugPrint: true,
    debugPrintExcludeFilter: [LogId.dio],
  );
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  await windowManager.ensureInitialized();
  WindowOptions windowOptions = const WindowOptions(
    size: Size(800, 460),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.setAsFrameless();
    await windowManager.show();
    await windowManager.focus();
  });
  final presentError = FlutterError.onError;
  FlutterError.onError = (details) {
    WLog.error(name: LogId.exception, description: '${details.exception}');
    WLog.error(
      name: '${LogId.exception} :: Stack',
      description: '${details.stack}',
    );
    presentError?.call(details);
  };
  runApp(const MainApp());
}

final _csLogObserver = CsLogNavigatorObserver();

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => locator<AuthenticationBloc>()),
        BlocProvider(
          create: (context) => ThemeCubit(locator<AppPreferencesStore>()),
        ),
        BlocProvider<UpdateCubit>.value(value: locator<UpdateCubit>()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            navigatorKey: AppNavigator.navigatorKey,
            navigatorObservers: [_csLogObserver],
            title: AppConfig.appName,
            debugShowCheckedModeBanner: false,
            builder: (context, child) => AppWindowResizeFrame(
              showWindowFrame: false,
              resizable: false,
              child: UpdateForceGate(
                onQuit: WindowsManageHelper.closeApp,
                onChangeServer: ServerConfigDialog.show,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            theme: lightTheme(),
            darkTheme: darkTheme(),
            themeMode: themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
