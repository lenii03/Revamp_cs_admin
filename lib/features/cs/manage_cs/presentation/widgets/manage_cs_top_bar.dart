import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/authorization/app_permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/cs_user_suggestion.dart';
import '../bloc/manage_cs_bloc.dart';
import '../bloc/manage_cs_event.dart';
import '../bloc/manage_cs_state.dart';
import 'manage_cs_user_form_dialog.dart';

class ManageCsTopBar extends StatelessWidget {
  const ManageCsTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ManageCsBloc>();
    final palette = AppPalette.of(context);

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppPalette.controlRadius),
          borderSide: BorderSide(color: color, width: width),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CS  /  Manage CS Users',
          style: TextStyle(color: palette.subText, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              'CS Users',
              style: TextStyle(
                color: palette.text,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 12),
            BlocBuilder<ManageCsBloc, ManageCsState>(
              buildWhen: (previous, current) =>
                  previous.totalItems != current.totalItems ||
                  previous.status != current.status,
              builder: (context, state) {
                if (state.status != ManageCsStatus.success) {
                  return const SizedBox.shrink();
                }
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: palette.control,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${state.totalItems}',
                    style: TextStyle(
                      color: palette.subText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Customer service accounts and what each one can access.',
          style: TextStyle(color: palette.subText, fontSize: 14),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 360,
                  height: 42,
                  child: AppSuggestionField<CsUserSuggestion>(
                    autofocus: true,
                    options: (query) => bloc.state.suggestions
                        .where((item) => item.matches(query))
                        .take(50),
                    optionLabel: (option) => option.label,
                    onSelected: (option) =>
                        bloc.add(SearchCsUser(option.label)),
                    onChanged: (value) {
                      if (value.trim().isEmpty && bloc.state.query.isNotEmpty) {
                        bloc.add(const SearchCsUser(''));
                      }
                    },
                    onSubmitted: (value) => bloc.add(SearchCsUser(value)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: palette.surface,
                      hintText: 'Search',
                      hintStyle: TextStyle(
                        color: palette.subText,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: palette.subText,
                        size: 19,
                      ),
                      border: border(palette.border),
                      enabledBorder: border(palette.border),
                      focusedBorder: border(palette.accent, 1.5),
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            _LegendItem(
              icon: Icons.check_rounded,
              color: palette.accent,
              label: 'Has access',
            ),
            const SizedBox(width: 14),
            _LegendItem(
              icon: Icons.close_rounded,
              color: palette.error,
              label: 'No access',
            ),
            if (AppPermissionGate.canManageCs) ...[
              const SizedBox(width: 16),
              SizedBox(
                height: 42,
                child: ElevatedButton.icon(
                  onPressed: WLog.logged(
                    LogId.btnCsAdd,
                    () => showManageCsUserFormDialog(context),
                  ),
                  icon: const Icon(
                    Icons.add_rounded,
                    color: Color(0xFF04232B),
                    size: 19,
                  ),
                  label: const Text(
                    "Add New User",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Color(0xFF04232B),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.accent,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppPalette.controlRadius,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(color: AppPalette.of(context).subText, fontSize: 12),
        ),
      ],
    );
  }
}
