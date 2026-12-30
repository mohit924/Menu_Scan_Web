import 'package:menu_scan_web/services/imagekit_service.dart';
import 'package:flutter/material.dart';
import 'package:menu_scan_web/Custom/App_colors.dart';

class MenuBottomSheet extends StatefulWidget {
  final Map<String, dynamic> item;
  final Function(int count) onAdd;
  final String? imageUrl;
  final int initialCount;

  const MenuBottomSheet({
    Key? key,
    required this.item,
    required this.onAdd,
    this.imageUrl,
    this.initialCount = 1,
  }) : super(key: key);

  @override
  State<MenuBottomSheet> createState() => _MenuBottomSheetState();
}

class _MenuBottomSheetState extends State<MenuBottomSheet> {
  late int count; // <-- changed

  @override
  void initState() {
    super.initState();
    count = widget.initialCount; // initialize from main screen
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    Future<String?> _getImageUrl(String path) async {
      return ImageKitService.resolveImageUrl(path, width: 800);
    }

    return Container(
      height: height * 0.6,
      decoration: const BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Scrollable content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image
                  // Replace the image part in your build method with this
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    child: widget.imageUrl != null
                        ? Image.network(
                            widget.imageUrl!,
                            fit: BoxFit.contain,
                            height: height * 0.3,
                            width: double.infinity,
                            errorBuilder: (context, error, stackTrace) {
                              // <-- shows fastfood icon if image fails
                              return Container(
                                height: height * 0.3,
                                width: double.infinity,
                                color: Colors.grey[300],
                                child: const Icon(
                                  Icons.fastfood,
                                  size: 50,
                                  color: Colors.grey,
                                ),
                              );
                            },
                          )
                        : Container(
                            height: height * 0.3,
                            color: Colors.grey[300],
                            child: const Icon(
                              Icons.fastfood,
                              size: 50,
                              color: Colors.grey,
                            ),
                          ),
                  ),

                  const SizedBox(height: 16),
                  // Name
                  Text(
                    widget.item["name"],
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.LightGreyColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.item["description"],
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.LightGreyColor,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Fixed bottom bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.secondaryBackground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                // Quantity Controller (- 1 +)
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.black,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.remove,
                          color: AppColors.whiteColor,
                        ),
                        onPressed: () {
                          if (count > 1) {
                            setState(() {
                              count--;
                            });
                          }
                        },
                      ),
                      Text(
                        '$count',
                        style: const TextStyle(
                          color: AppColors.whiteColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add,
                          color: AppColors.whiteColor,
                        ),
                        onPressed: () {
                          setState(() {
                            count++;
                          });
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Add Item Button
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      widget.onAdd(count);
                      Navigator.pop(context);
                    },
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.OrangeColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Add Item ${widget.item["price"]}',
                        style: const TextStyle(
                          color: AppColors.whiteColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
