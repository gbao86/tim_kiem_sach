import 'package:flutter/material.dart';
import '../utils/theme_provider.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: padding,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: onSearch,
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textPrimary(isDark),
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: AppColors.textMuted(isDark),
                fontSize: 14,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColors.textMuted(isDark),
                size: 22,
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value.text.isNotEmpty)
                    IconButton(
                      icon: Icon(
                        Icons.clear_rounded,
                        size: 20,
                        color: AppColors.textMuted(isDark),
                      ),
                      tooltip: 'Xóa',
                      onPressed: () => controller.clear(),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: AppColors.primary(isDark),
                      ),
                      tooltip: 'Tìm kiếm',
                      onPressed: () => onSearch(controller.text),
                    ),
                  ),
                ],
              ),
              filled: true,
              fillColor: AppColors.surface(isDark),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.border(isDark)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.border(isDark)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.primary(isDark), width: 1.5),
              ),
            ),
          );
        },
      ),
    );
  }
}
