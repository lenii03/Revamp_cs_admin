import 'dart:async';

import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'update_details_dialog.dart';
import 'update_ui.dart';

/// Turns [UpdateNotice]s into snack bars (and opens the details dialog for
/// [UpdateNotice.showDetails]).
class UpdateNoticeListener extends StatefulWidget {
  final Widget child;

  const UpdateNoticeListener({super.key, required this.child});

  @override
  State<UpdateNoticeListener> createState() => _UpdateNoticeListenerState();
}

class _UpdateNoticeListenerState extends State<UpdateNoticeListener> {
  StreamSubscription<UpdateNotice>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = context.read<UpdateCubit>().notices.listen(_onNotice);
  }

  void _onNotice(UpdateNotice notice) {
    if (!mounted) return;
    if (context.read<UpdateCubit>().state.blocksApp) return;
    if (notice == UpdateNotice.showDetails) {
      showUpdateDetailsDialog(context);
      return;
    }
    final colors = UpdateColors.of(context);
    final ok = notice == UpdateNotice.upToDate;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(UpdateTexts.notice(notice)),
        backgroundColor: ok ? colors.success : colors.failure,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
