import 'package:flutter/material.dart';

import '../../core/theme/src/app_colors.dart';
import '../../core/theme/theme.dart';

/// Text field with a suggestion dropdown, like the old CS Admin SearchWidget.
class AppSuggestionField<T extends Object> extends StatelessWidget {
  const AppSuggestionField({
    super.key,
    required this.options,
    required this.optionLabel,
    required this.decoration,
    required this.onSelected,
    this.selectedText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.optionsMaxWidth = 320,
    this.controller,
    this.focusNode,
    this.validator,
    this.fontSize = 14,
  });

  final Iterable<T> Function(String query) options;
  final String Function(T option) optionLabel;

  /// Text put in the field after picking an option (defaults to [optionLabel]).
  final String Function(T option)? selectedText;
  final InputDecoration decoration;
  final ValueChanged<T> onSelected;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final double optionsMaxWidth;

  /// Pass both to keep the text outside the widget (e.g. to prefill it).
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final containerColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Autocomplete<T>(
      displayStringForOption: selectedText ?? optionLabel,
      optionsBuilder: (value) => options(value.text),
      onSelected: onSelected,
      textEditingController: controller,
      focusNode: focusNode,
      fieldViewBuilder: (context, controller, focusNode, _) {
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          style: TextStyle(color: textColor, fontSize: fontSize),
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          validator: validator,
          decoration: decoration,
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: containerColor,
            elevation: 6,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: optionsMaxWidth,
                maxHeight: 260,
              ),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 6),
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  final highlighted =
                      AutocompleteHighlightedOption.of(context) == index;
                  return InkWell(
                    onTap: () => onSelected(option),
                    child: Container(
                      color: highlighted
                          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)
                          : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(
                        optionLabel(option),
                        style: TextStyle(color: textColor, fontSize: 13),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
