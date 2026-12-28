import 'package:el_csadmin/features/user_communication/notification/presentation/widgets/create_scheduler_dialog.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/theme/theme.dart';

class SchedulerNotificationTabWidget extends StatelessWidget {
  const SchedulerNotificationTabWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerBg = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    final labelColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.unselectedLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ElevatedButton.icon(
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => const CreateSchedulerDialog(),
            );
          },
          icon: Icon(
            Icons.add,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          label: Text(
            'Add Scheduler',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: containerBg, 
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: separatorColor),
            ),
            child: Center(
              child: Text(
                "The Scheduler table (TrinaGrid) will appear here",
                style: TextStyle(color: labelColor), 
              ),
            ),
          ),
        ),
      ],
    );
  }
}
