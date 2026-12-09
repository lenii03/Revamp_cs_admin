import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/cs_log_query.dart';
import '../../domain/entities/cs_log_type.dart';
import '../../domain/entities/cs_login_suggestion.dart';
import '../bloc/cs_logs_bloc.dart';
import '../bloc/cs_logs_event.dart';
import '../bloc/cs_logs_state.dart';

class CsLogsTopBar extends StatefulWidget {
  const CsLogsTopBar({super.key});

  @override
  State<CsLogsTopBar> createState() => _CsLogsTopBarState();
}

class _CsLogsTopBarState extends State<CsLogsTopBar> {
  final TextEditingController _targetIdController = TextEditingController();
  String _csLoginId = '';
  int _logType = CsLogType.showAll;

  @override
  void dispose() {
    _targetIdController.dispose();
    super.dispose();
  }

  void _search() {
    context.read<CsLogsBloc>().add(
      SearchCsLogs(
        CsLogFilter(
          csLoginId: _csLoginId.trim(),
          targetId: _targetIdController.text.trim(),
          logType: _logType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    BoxDecoration fieldBox() => BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(AppPalette.controlRadius),
      border: Border.all(color: palette.border),
    );

    InputDecoration fieldDecoration(String hint, IconData icon) =>
        InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: palette.subText, fontSize: 13),
          prefixIcon: Icon(icon, color: palette.subText, size: 18),
          prefixIconConstraints: const BoxConstraints(minWidth: 42),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 11,
            horizontal: 4,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CS  /  Show CS Logs',
          style: TextStyle(color: palette.subText, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              'CS Logs',
              style: TextStyle(
                color: palette.text,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 12),
            BlocBuilder<CsLogsBloc, CsLogsState>(
              buildWhen: (previous, current) =>
                  previous.totalItems != current.totalItems ||
                  previous.status != current.status,
              builder: (context, state) {
                if (state.status != CsLogsStatus.success) {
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
          'Everything CS accounts did in CS Admin.',
          style: TextStyle(color: palette.subText, fontSize: 14),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: LayoutBuilder(
                builder: (context, constraints) => Container(
                  height: 42,
                  decoration: fieldBox(),
                  child: AppSuggestionField<CsLoginSuggestion>(
                    fontSize: 13,
                    optionsMaxWidth: constraints.maxWidth,
                    options: (query) => context
                        .read<CsLogsBloc>()
                        .state
                        .suggestions
                        .where((item) => item.matches(query))
                        .take(50),
                    optionLabel: (option) => option.label,
                    selectedText: (option) => option.loginId,
                    onSelected: (option) => _csLoginId = option.loginId,
                    onChanged: (value) => _csLoginId = value,
                    onSubmitted: (value) {
                      _csLoginId = value;
                      _search();
                    },
                    decoration: fieldDecoration(
                      'CS Login ID',
                      Icons.person_outline_rounded,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Container(
                height: 42,
                decoration: fieldBox(),
                child: TextField(
                  controller: _targetIdController,
                  style: TextStyle(color: palette.text, fontSize: 13),
                  onSubmitted: (_) => _search(),
                  decoration: fieldDecoration(
                    'Target ID',
                    Icons.track_changes_rounded,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Container(
                height: 42,
                padding: const EdgeInsets.only(left: 14, right: 8),
                decoration: fieldBox(),
                child: Row(
                  children: [
                    Text(
                      'Log type',
                      style: TextStyle(color: palette.subText, fontSize: 13),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _logType,
                          isExpanded: true,
                          menuMaxHeight: 400,
                          dropdownColor: palette.surface,
                          borderRadius: BorderRadius.circular(10),
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: palette.subText,
                          ),
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          items: [
                            const DropdownMenuItem<int>(
                              value: CsLogType.showAll,
                              child: Text('Show All'),
                            ),
                            for (
                              var type = 0;
                              type < CsLogType.names.length;
                              type++
                            )
                              DropdownMenuItem<int>(
                                value: type,
                                child: Text(
                                  CsLogType.names[type],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) => setState(
                            () => _logType = value ?? CsLogType.showAll,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 42,
              child: ElevatedButton.icon(
                onPressed: _search,
                icon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF04232B),
                  size: 18,
                ),
                label: const Text(
                  "Search",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Color(0xFF04232B),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.accent,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppPalette.controlRadius,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
