import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/cs_log_query.dart';
import '../../domain/entities/cs_log_type.dart';
import '../../domain/entities/cs_login_suggestion.dart';
import '../bloc/cs_logs_bloc.dart';
import '../bloc/cs_logs_event.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final hintColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.unselectedLabel;

    BoxDecoration fieldBox() => BoxDecoration(
      color: containerColor,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: separatorColor),
    );

    InputDecoration fieldDecoration(String hint, {Widget? suffixIcon}) =>
        InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: hintColor),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 16,
          ),
        );

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: LayoutBuilder(
            builder: (context, constraints) => Container(
              height: 45,
              decoration: fieldBox(),
              child: AppSuggestionField<CsLoginSuggestion>(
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
                  suffixIcon: Icon(Icons.search, color: hintColor, size: 20),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Container(
            height: 45,
            decoration: fieldBox(),
            child: TextField(
              controller: _targetIdController,
              style: TextStyle(color: textColor, fontSize: 14),
              onSubmitted: (_) => _search(),
              decoration: fieldDecoration('Target ID'),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Container(
            height: 45,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: fieldBox(),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _logType,
                isExpanded: true,
                menuMaxHeight: 400,
                dropdownColor: containerColor,
                icon: Icon(Icons.arrow_drop_down, color: textColor),
                style: TextStyle(color: textColor, fontSize: 14),
                items: [
                  const DropdownMenuItem<int>(
                    value: CsLogType.showAll,
                    child: Text('Show All'),
                  ),
                  for (var type = 0; type < CsLogType.names.length; type++)
                    DropdownMenuItem<int>(
                      value: type,
                      child: Text(
                        CsLogType.names[type],
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _logType = value ?? CsLogType.showAll),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        ElevatedButton(
          onPressed: _search,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            "Search",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
