import 'package:flutter/material.dart';
import 'package:menu_scan_web/Custom/App_colors.dart';

/// A cleanly aligned category selector that opens directly below the field
/// at the exact same width, avoiding Flutter Web's DropdownButton misalignment.
class CategoryDropdownField extends StatelessWidget {
  final List<Map<String, dynamic>> categories;
  final int? selectedCategoryID;
  final String? selectedCategoryName;
  final String emptyHint;
  final ValueChanged<Map<String, dynamic>> onSelected;

  const CategoryDropdownField({
    super.key,
    required this.categories,
    required this.selectedCategoryID,
    required this.selectedCategoryName,
    this.emptyHint = "No categories — add one first",
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final hasSelection =
        selectedCategoryID != null &&
        categories.any((c) => c['categoryID'] == selectedCategoryID);

    return LayoutBuilder(
      builder: (context, constraints) {
        return PopupMenuButton<Map<String, dynamic>>(
          enabled: categories.isNotEmpty,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          color: AppColors.primaryBackground,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: AppColors.OrangeColor.withOpacity(0.4)),
          ),
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
            maxWidth: constraints.maxWidth,
            maxHeight: 280,
          ),
          onSelected: onSelected,
          itemBuilder: (context) {
            return categories.map((cat) {
              final isSelected = cat['categoryID'] == selectedCategoryID;
              return PopupMenuItem<Map<String, dynamic>>(
                value: cat,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.OrangeColor.withOpacity(0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.restaurant_menu_rounded,
                        size: 18,
                        color: AppColors.OrangeColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          cat['categoryName']?.toString() ?? '',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.OrangeColor
                                : AppColors.whiteColor,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.OrangeColor,
                        ),
                    ],
                  ),
                ),
              );
            }).toList();
          },
          child: InputDecorator(
            isEmpty: !hasSelection,
            decoration: InputDecoration(
              labelText: "Select Category",
              labelStyle: const TextStyle(color: AppColors.LightGreyColor),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade600),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.OrangeColor),
              ),
              suffixIcon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.OrangeColor,
                size: 26,
              ),
            ),
            child: Text(
              hasSelection
                  ? (selectedCategoryName ?? '')
                  : (categories.isEmpty ? emptyHint : "Choose a category"),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: hasSelection
                    ? AppColors.whiteColor
                    : AppColors.LightGreyColor,
                fontSize: 16,
              ),
            ),
          ),
        );
      },
    );
  }
}
