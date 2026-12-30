import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:menu_scan_web/Admin_Pannel/widgets/common_header.dart';
import 'package:menu_scan_web/Custom/App_colors.dart';
import 'package:menu_scan_web/Custom/app_snackbar.dart';

class EditCategoryPage extends StatefulWidget {
  final String categoryId;
  final String hotelID;
  final String initialName;

  const EditCategoryPage({
    Key? key,
    required this.categoryId,
    required this.hotelID,
    required this.initialName,
  }) : super(key: key);

  @override
  State<EditCategoryPage> createState() => _EditCategoryPageState();
}

class _EditCategoryPageState extends State<EditCategoryPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  void updateCategory() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty) {
      AppSnackBar.show(
        context,
        message: "Category name cannot be empty",
        type: SnackType.error,
      );

      return;
    }

    try {
      final existingCats = await _firestore
          .collection('AddCategory')
          .where('hotelID', isEqualTo: widget.hotelID)
          .get();
      final isDuplicate = existingCats.docs.any(
        (d) =>
            d.id != widget.categoryId &&
            d['categoryName'].toString().trim().toLowerCase() ==
                newName.toLowerCase(),
      );
      if (isDuplicate) {
        AppSnackBar.show(
          context,
          message: "Category '$newName' already exists!",
          type: SnackType.error,
        );
        return;
      }

      final catRef = _firestore.collection('AddCategory').doc(widget.categoryId);
      final catSnap = await catRef.get();
      final categoryNumericId = catSnap.data()?['categoryID'];

      await catRef.update({'categoryName': newName});

      // Keep categoryName in sync on all items belonging to this hotel & category
      if (categoryNumericId != null) {
        final itemsSnap = await _firestore
            .collection('AddItem')
            .where('hotelID', isEqualTo: widget.hotelID)
            .where('categoryID', isEqualTo: categoryNumericId)
            .get();

        final batch = _firestore.batch();
        for (final doc in itemsSnap.docs) {
          batch.update(doc.reference, {'categoryName': newName});
        }
        await batch.commit();
      }

      AppSnackBar.show(
        context,
        message: "Category updated successfully!",
        type: SnackType.success,
      );

      Navigator.pop(context);
    } catch (e) {
      AppSnackBar.show(
        context,
        message: "Error updating category: $e",
        type: SnackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Column(
        children: [
          const SizedBox(height: 25),
          const CommonHeader(showSearchBar: false, currentPage: "Category"),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Container(
                  width: screenWidth > 600 ? 500 : screenWidth * 0.9,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryBackground,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Edit Category",
                        style: TextStyle(
                          color: AppColors.whiteColor,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(color: AppColors.whiteColor),
                        decoration: InputDecoration(
                          labelText: "Category Name",
                          labelStyle: const TextStyle(
                            color: AppColors.LightGreyColor,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.OrangeColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.OrangeColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: updateCategory,
                          child: const Text(
                            "Save Changes",
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.whiteColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: AppColors.OrangeColor,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            "Cancel",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.OrangeColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
