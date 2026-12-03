import 'package:flutter/material.dart';

class CustomSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final void Function(String) onSearch;
  final String hintText;
  final EdgeInsetsGeometry padding;

  const CustomSearchBar({
    Key? key,
    required this.controller,
    required this.onSearch,
    required this.hintText,
    this.padding = EdgeInsets.zero,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fillColor = theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;

    return Padding(
      padding: padding,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: onSearch,
            decoration: InputDecoration(
              hintText: hintText,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      tooltip: 'Xóa',
                      onPressed: () => controller.clear(),
                    ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    tooltip: 'Tìm kiếm',
                    onPressed: () => onSearch(controller.text),
                  ),
                ],
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              filled: true,
              fillColor: fillColor,
            ),
          );
        },
      ),
    );
  }
}