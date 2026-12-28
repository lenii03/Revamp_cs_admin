import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/features/authentication/presentation/pages/login_page.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/theme/src/app_colors.dart';
import '../../../../core/window_manager/windows_manage_helper.dart';
import '../../../../shared/widgets/app_drag_to_move_area.dart';
import '../../../../shared/widgets/app_window_controls.dart';
import '../../../../shared/widgets/app_window_resize_frame.dart';

/// First screen: checks appcast.xml (APPCAST_URL), then opens Login.
///
/// Like the OLT app: waits at most 5 seconds and always opens Login unless a
/// required update was found, which keeps the app here under the "Update
/// required" screen (UpdateForceGate). The server for Login is set on the
/// Login page (Server IP), not here.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigatingToLogin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WindowsManageHelper.setLoginWindow();
      _checkForUpdates();
    });
  }

  Future<void> _checkForUpdates() async {
    if (!mounted) return;
    final allowed = await context.read<UpdateCubit>().allowsStart();
    // A required update: the "Update required" screen covers the app.
    if (allowed) _navigateToLogin();
  }

  void _navigateToLogin() {
    if (_navigatingToLogin || !mounted) return;
    _navigatingToLogin = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, animation, secondaryAnimation) => const LoginPage(),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<UpdateCubit, UpdateState>(
      listenWhen: (p, c) => p.blocksApp && !c.blocksApp,
      listener: (_, _) => _navigateToLogin(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ClipRRect(
        borderRadius: BorderRadius.circular(
          AppWindowResizeFrame.cornerRadiusOf(context, 20),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            const Positioned.fill(child: _SplashBackground()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compactHeight = constraints.maxHeight < 560;
                  final outerPadding = compactHeight ? 12.0 : 24.0;
                  return SingleChildScrollView(
                    padding: EdgeInsets.all(outerPadding),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - (outerPadding * 2),
                      ),
                      child: Center(child: _SplashCard(compact: compactHeight)),
                    ),
                  );
                },
              ),
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 28,
              child: AppDragToMoveArea(child: SizedBox.expand()),
            ),
            const Positioned(
              top: 0,
              right: 0,
              child: AppWindowControls(showMaximize: false),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _SplashCard extends StatelessWidget {
  const _SplashCard({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 500 : 520,
      padding: EdgeInsets.fromLTRB(
        compact ? 28 : 40,
        compact ? 18 : 32,
        compact ? 28 : 40,
        compact ? 24 : 36,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF101D2B).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 38,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: compact ? 30 : 34,
                height: compact ? 30 : 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryDark.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.admin_panel_settings_outlined,
                  color: AppColors.primaryDark,
                  size: compact ? 19 : 21,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                AppConfig.appName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 17 : 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SizedBox(
            height: compact ? 120 : 210,
            child: Lottie.asset(
              'assets/animations/paperplane_loading.json',
              fit: BoxFit.contain,
            ),
          ),
          Text(
            'Preparing ${AppConfig.appName}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 20 : 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: compact ? 6 : 10),
          Text(
            'Checking for the latest updates to keep the application '
            'secure and optimized.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF9EB0C2),
              height: compact ? 1.35 : 1.5,
              fontSize: compact ? 13 : 14,
            ),
          ),
          SizedBox(height: compact ? 16 : 28),
          LinearProgressIndicator(
            minHeight: 5,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
            color: AppColors.primaryDark,
            backgroundColor: const Color(0xFF203244),
          ),
        ],
      ),
    );
  }
}

class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.55, -0.65),
          radius: 1.35,
          colors: [Color(0xFF123247), Color(0xFF07111A)],
        ),
      ),
      child: CustomPaint(painter: _GridPainter()),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.025)
      ..strokeWidth = 1;
    const gap = 48.0;
    for (double x = 0; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
