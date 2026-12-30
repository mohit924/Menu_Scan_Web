import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:menu_scan_web/Admin_Pannel/widgets/common_header.dart';
import 'package:menu_scan_web/Custom/App_colors.dart';
import 'package:menu_scan_web/services/imagekit_service.dart';
import 'package:menu_scan_web/Custom/app_loader.dart';
import 'package:menu_scan_web/Custom/app_snackbar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddItemPage extends StatefulWidget {
  const AddItemPage({Key? key}) : super(key: key);

  @override
  State<AddItemPage> createState() => _AddItemPageState();
}

class _AddItemPageState extends State<AddItemPage> {
  final _firestore = FirebaseFirestore.instance;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();

  bool _isVeg = true;
  bool _isNonVeg = false;

  String? hotelID;

  int? selectedCategoryID;
  String? selectedCategoryName;

  List<Map<String, dynamic>> categories = [];

  @override
  void initState() {
    super.initState();
    fetchCategories();
    _loadHotelID();
  }

  Future<void> _loadHotelID() async {
    final prefs = await SharedPreferences.getInstance();
    final savedHotelID = prefs.getString('hotelID');

    if (savedHotelID == null || savedHotelID.isEmpty) {
      AppSnackBar.show(
        context,
        message: "Session expired. Please login again",
        type: SnackType.error,
      );

      Navigator.pop(context);
      return;
    }

    setState(() {
      hotelID = savedHotelID;
    });

    fetchCategories();
  }

  Future<void> fetchCategories() async {
    if (hotelID == null) return;

    try {
      final snapshot = await _firestore
          .collection('AddCategory')
          .where('hotelID', isEqualTo: hotelID)
          .get();

      setState(() {
        categories = snapshot.docs.map((doc) {
          return {
            'categoryID': doc['categoryID'],
            'categoryName': doc['categoryName'],
          };
        }).toList();
      });
    } catch (e) {
      AppSnackBar.show(
        context,
        message: "Error fetching categories: $e",
        type: SnackType.error,
      );
    }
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

  bool _isLoading = false; // Add this at the top with other state variables

  Future<void> addItem() async {
    if (hotelID == null) {
      AppSnackBar.show(
        context,
        message: "Hotel not found. Please login again",
        type: SnackType.error,
      );
      return;
    }

    if (_nameController.text.isEmpty ||
        _priceController.text.isEmpty ||
        selectedCategoryID == null ||
        _imageBytes == null) {
      AppSnackBar.show(
        context,
        message: "Fill all required fields and select an image",
        type: SnackType.error,
      );
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(
      const Duration(milliseconds: 100),
    ); // allow UI to update

    try {
      final itemName = _nameController.text.trim();
      final existingItems = await _firestore
          .collection('AddItem')
          .where('hotelID', isEqualTo: hotelID)
          .get();
      final isDuplicate = existingItems.docs.any(
        (d) =>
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

      // Generate new item ID
      int newItemID = 1;
      await _firestore.runTransaction((transaction) async {
        final counterRef = _firestore
            .collection('ItemCounters')
            .doc("GLOBAL_ITEM_COUNTER");
        final snapshot = await transaction.get(counterRef);
        if (snapshot.exists) {
          newItemID = (snapshot['lastItemID'] ?? 0) + 1;
          transaction.update(counterRef, {'lastItemID': newItemID});
        } else {
          transaction.set(counterRef, {'lastItemID': 1});
          newItemID = 1;
        }
      });

      // Upload image to ImageKit
      final uploadResult = await ImageKitService.uploadImage(
        _imageBytes!,
        fileName: '$newItemID.jpg',
      );

      // Save item details
      await _firestore.collection('AddItem').add({
        'itemID': newItemID,
        'itemName': _nameController.text.trim(),
        'price': _priceController.text.trim(),
        'description': _descriptionController.text.trim(),
        'type': _isVeg ? "Veg" : (_isNonVeg ? "Non-Veg" : "Veg"),
        'categoryID': selectedCategoryID,
        'categoryName': selectedCategoryName,
        'hotelID': hotelID,
        'available': true,
        'createdAt': Timestamp.now(),
        'imageUrl': uploadResult['url'],
        'imageFileId': uploadResult['fileId'],
      });

      AppSnackBar.show(
        context,
        message: "Item added successfully",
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
                        children: [
                          const Text(
                            "Add Item",
                            style: TextStyle(
                              color: AppColors.whiteColor,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Category Dropdown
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
                                  ? "No categories — add one first"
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
                              child: _imageBytes == null
                                  ? Column(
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
                                            color: AppColors.LightGreyColor,
                                          ),
                                        ),
                                      ],
                                    )
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.memory(
                                        _imageBytes!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      ),
                                    ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          Row(
                            children: [
                              Row(
                                children: [
                                  Checkbox(
                                    value: _isVeg,
                                    onChanged: (v) => setState(() {
                                      _isVeg = v!;
                                      _isNonVeg = false;
                                    }),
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
                                    onChanged: (v) => setState(() {
                                      _isNonVeg = v!;
                                      _isVeg = false;
                                    }),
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

                          const SizedBox(height: 20),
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
                              onPressed: _isLoading ? null : addItem,
                              child: const Text(
                                "Add Item",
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
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: const Text(
                                "View Items",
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

          // Full-screen loader
          if (_isLoading)
            Container(
              child: const Center(
                child: AppLoaderWidget(message: "Adding Item..."),
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) => InputDecoration(
    labelText: label,
    alignLabelWithHint: true,
    labelStyle: const TextStyle(color: AppColors.LightGreyColor),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.OrangeColor),
    ),
  );

  Widget _inputField(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) => TextField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    style: const TextStyle(color: AppColors.whiteColor),
    decoration: _inputDecoration(label),
  );
}
