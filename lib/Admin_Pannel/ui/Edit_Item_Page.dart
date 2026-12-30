import 'dart:typed_data';
import 'package:menu_scan_web/services/imagekit_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:menu_scan_web/Admin_Pannel/widgets/common_header.dart';
import 'package:menu_scan_web/Custom/App_colors.dart';
import 'package:menu_scan_web/Custom/app_loader.dart';
import 'package:menu_scan_web/Custom/app_snackbar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EditItemPage extends StatefulWidget {
  final String itemDocId;
  final String itemName;
  final String price;
  final String description;
  final int categoryID;
  final String categoryName;
  final String type; // "Veg" or "Non-Veg"
  final String image;

  const EditItemPage({
    Key? key,
    required this.itemDocId,
    required this.itemName,
    required this.price,
    required this.description,
    required this.categoryID,
    required this.categoryName,
    required this.type,
    required this.image,
  }) : super(key: key);

  @override
  State<EditItemPage> createState() => _EditItemPageState();
}

class _EditItemPageState extends State<EditItemPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _descriptionController;
  late Future<String?> _imageFuture;

  int? selectedCategoryID;
  String? selectedCategoryName;
  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();

  bool _isVeg = false;
  bool _isNonVeg = false;

  bool _isLoading = false; // loader flag
  List<Map<String, dynamic>> categories = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.itemName);
    _priceController = TextEditingController(text: widget.price);
    _descriptionController = TextEditingController(text: widget.description);

    selectedCategoryID = widget.categoryID;
    selectedCategoryName = widget.categoryName;

    _isVeg = widget.type == "Veg";
    _isNonVeg = widget.type == "Non-Veg";

    _imageFuture = _loadImageUrl(widget.image);
    fetchCategories();
  }

  Future<String?> _loadImageUrl(String? fileName) async {
    return ImageKitService.resolveImageUrl(fileName);
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1000,
      imageQuality: 85,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _imageBytes = bytes;
      });
    }
  }

  Future<void> fetchCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final hotelID = prefs.getString('hotelID');
    if (hotelID == null || hotelID.isEmpty) return;

    final snapshot = await _firestore
        .collection('AddCategory')
        .where('hotelID', isEqualTo: hotelID)
        .get();

    final fetched = snapshot.docs.map((doc) {
      return {
        'categoryID': doc['categoryID'],
        'categoryName': doc['categoryName'],
      };
    }).toList();

    fetched.sort(
      (a, b) => (a['categoryID'] as int).compareTo(b['categoryID'] as int),
    );

    if (!mounted) return;
    setState(() {
      categories = fetched;
      if (!categories.any((c) => c['categoryID'] == selectedCategoryID)) {
        selectedCategoryID = null;
        selectedCategoryName = null;
      }
    });
  }

  Future<void> updateItem() async {
    if (_nameController.text.isEmpty ||
        _priceController.text.isEmpty ||
        selectedCategoryID == null) {
      AppSnackBar.show(
        context,
        message: "Fill all required fields",
        type: SnackType.error,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final hotelID = prefs.getString('hotelID');
      final itemName = _nameController.text.trim();

      if (hotelID != null && hotelID.isNotEmpty) {
        final existingItems = await _firestore
            .collection('AddItem')
            .where('hotelID', isEqualTo: hotelID)
            .get();
        final isDuplicate = existingItems.docs.any(
          (d) =>
              d.id != widget.itemDocId &&
              d['itemName'].toString().trim().toLowerCase() ==
                  itemName.toLowerCase(),
        );
        if (isDuplicate) {
          AppSnackBar.show(
            context,
            message: "Item '$itemName' already exists!",
            type: SnackType.error,
          );
          return;
        }
      }

      String? imagePath = widget.image;
      String? imageFileId;

      // Upload new image if picked
      if (_imageBytes != null) {
        final uploadResult = await ImageKitService.uploadImage(
          _imageBytes!,
          fileName: '${widget.itemDocId}.jpg',
        );
        imagePath = uploadResult['url'];
        imageFileId = uploadResult['fileId'];
      }

      final updateData = <String, dynamic>{
        'itemName': _nameController.text.trim(),
        'price': _priceController.text.trim(),
        'description': _descriptionController.text.trim(),
        'categoryID': selectedCategoryID,
        'categoryName': selectedCategoryName,
        'type': _isVeg ? "Veg" : (_isNonVeg ? "Non-Veg" : "Unknown"),
        'available': true,
        'imageUrl': imagePath,
      };
      if (imageFileId != null && imageFileId.isNotEmpty) {
        updateData['imageFileId'] = imageFileId;
      }

      await _firestore
          .collection('AddItem')
          .doc(widget.itemDocId)
          .update(updateData);

      AppSnackBar.show(
        context,
        message: "Item updated successfully",
        type: SnackType.success,
      );

      Navigator.pop(context);
    } catch (e) {
      AppSnackBar.show(context, message: "Error: $e", type: SnackType.error);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 25),
              const CommonHeader(showSearchBar: false, currentPage: "Items"),
              const SizedBox(height: 25),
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
                            "Edit Item",
                            style: TextStyle(
                              color: AppColors.whiteColor,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          // CATEGORY DROPDOWN
                          DropdownButtonFormField<int>(
                            isExpanded: true,
                            menuMaxHeight: 300,
                            borderRadius: BorderRadius.circular(12),
                            dropdownColor: AppColors.primaryBackground,
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.OrangeColor,
                              size: 26,
                            ),
                            value: categories.any(
                                    (c) => c['categoryID'] == selectedCategoryID)
                                ? selectedCategoryID
                                : null,
                            hint: Text(
                              categories.isEmpty
                                  ? "Loading categories..."
                                  : "Choose a category",
                              style: const TextStyle(
                                color: AppColors.LightGreyColor,
                              ),
                            ),
                            decoration: _inputDecoration("Select Category"),
                            items: categories.map((cat) {
                              return DropdownMenuItem<int>(
                                value: cat['categoryID'],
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
                                        cat['categoryName'],
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.whiteColor,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: categories.isEmpty
                                ? null
                                : (val) {
                                    final selected = categories.firstWhere(
                                      (c) => c['categoryID'] == val,
                                    );
                                    setState(() {
                                      selectedCategoryID = val;
                                      selectedCategoryName =
                                          selected['categoryName'];
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                          _inputField(_nameController, "Item Name"),
                          const SizedBox(height: 16),
                          _inputField(
                            _priceController,
                            "Price",
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ], // ✅ only digits
                          ),

                          const SizedBox(height: 16),
                          _inputField(
                            _descriptionController,
                            "Description",
                            maxLines: 3,
                          ),
                          const SizedBox(height: 16),
                          // IMAGE PICKER + DISPLAY
                          GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              height: 160,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.LightGreyColor,
                                ),
                                color: Colors.black12,
                              ),
                              child: _imageBytes != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.memory(
                                        _imageBytes!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: 160,
                                      ),
                                    )
                                  : FutureBuilder<String?>(
                                      future: _imageFuture,
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.waiting) {
                                          return Container(
                                            color: Colors.grey.shade800,
                                          );
                                        } else if (snapshot.hasError ||
                                            snapshot.data == null) {
                                          return Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: const [
                                              Icon(
                                                Icons.add_a_photo,
                                                size: 40,
                                                color: AppColors.LightGreyColor,
                                              ),
                                              SizedBox(height: 8),
                                              Text(
                                                "Upload Item Image",
                                                style: TextStyle(
                                                  color:
                                                      AppColors.LightGreyColor,
                                                ),
                                              ),
                                            ],
                                          );
                                        } else {
                                          return ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: Image.network(
                                              snapshot.data!,
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              height: 160,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Veg / Non-Veg
                          Row(
                            children: [
                              Row(
                                children: [
                                  Checkbox(
                                    value: _isVeg,
                                    onChanged: (v) {
                                      setState(() {
                                        _isVeg = v!;
                                        _isNonVeg = false;
                                      });
                                    },
                                    activeColor: AppColors.OrangeColor,
                                    checkColor: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    "Veg",
                                    style: TextStyle(
                                      color: AppColors.whiteColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 16),
                              Row(
                                children: [
                                  Checkbox(
                                    value: _isNonVeg,
                                    onChanged: (v) {
                                      setState(() {
                                        _isNonVeg = v!;
                                        _isVeg = false;
                                      });
                                    },
                                    activeColor: AppColors.OrangeColor,
                                    checkColor: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    "Non-Veg",
                                    style: TextStyle(
                                      color: AppColors.whiteColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Update Button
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
                              onPressed: updateItem,
                              child: const Text(
                                "Update Item",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.whiteColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Cancel Button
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
          if (_isLoading)
            const Positioned.fill(
              child: Center(
                child: AppLoaderWidget(message: "Updating Item..."),
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      alignLabelWithHint: true,
      labelStyle: const TextStyle(color: AppColors.LightGreyColor),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.OrangeColor),
      ),
    );
  }

  Widget _inputField(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters, // ✅ new param
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters, // ✅ apply formatters
      style: const TextStyle(color: AppColors.whiteColor),
      decoration: _inputDecoration(label),
    );
  }
}
