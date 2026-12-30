import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/online_user_suggestion.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_event.dart';
import '../bloc/online_id_state.dart';
import 'online_id_print_dialog.dart';

class OnlineIdTopBarWidget extends StatelessWidget {
  const OnlineIdTopBarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OnlineIdBloc>();
    final palette = AppPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Online  /  Create Online Id',
          style: TextStyle(color: palette.subText, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              'Online ID',
              style: TextStyle(
                color: palette.text,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 12),
            BlocBuilder<OnlineIdBloc, OnlineIdState>(
              buildWhen: (previous, current) =>
                  previous.totalItems != current.totalItems ||
                  previous.status != current.status,
              builder: (context, state) {
                if (state.status != OnlineIdStatus.success) {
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
          'Customer online accounts, verification and access.',
          style: TextStyle(color: palette.subText, fontSize: 14),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(
                          AppPalette.controlRadius,
                        ),
                        border: Border.all(color: palette.border),
                      ),
                      child: AppSuggestionField<OnlineUserSuggestion>(
                        autofocus: true,
                        optionsMaxWidth: constraints.maxWidth,
                        options: (query) => bloc.state.suggestions
                            .where((item) => item.matches(query))
                            .take(50),
                        optionLabel: (option) => option.label,
                        onSelected: (option) =>
                            bloc.add(SearchOnlineIds(option.label)),
                        onChanged: (value) {
                          if (value.trim().isEmpty &&
                              bloc.state.query.isNotEmpty) {
                            bloc.add(const SearchOnlineIds(''));
                          }
                        },
                        onSubmitted: (value) =>
                            bloc.add(SearchOnlineIds(value)),
                        decoration: InputDecoration(
                          hintText: 'Search Login ID / Email...',
                          hintStyle: TextStyle(
                            color: palette.subText,
                            fontSize: 13,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: palette.subText,
                            size: 19,
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 42,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 11,
                            horizontal: 4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            _LegendItem(
              icon: Icons.check_rounded,
              color: palette.accent,
              label: 'Verified',
            ),
            const SizedBox(width: 16),
            Tooltip(
              message: 'Print Data',
              child: SizedBox(
                width: 42,
                height: 42,
                child: OutlinedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    routeSettings: const RouteSettings(
                      name: LogId.mdiOnlinePrint,
                    ),
                    builder: (_) => OnlineIdPrintDialog(
                      repository: locator<OnlineIdRepository>(),
                      createdBy: context.read<OnlineIdBloc>().activeLoginId,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: palette.surface,
                    foregroundColor: palette.text,
                    side: BorderSide(color: palette.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppPalette.controlRadius,
                      ),
                    ),
                  ),
                  child: const Icon(Icons.print_outlined, size: 19),
                ),
              ),
            ),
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
