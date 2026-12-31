import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:menu_scan_web/Admin_Pannel/ui/Dashboard.dart';
import 'package:menu_scan_web/Admin_Pannel/ui/login.dart';
import 'package:menu_scan_web/Admin_Pannel/widgets/common_header.dart';
import 'package:menu_scan_web/Custom/App_colors.dart';
import 'package:menu_scan_web/Custom/app_loader.dart';
import 'package:menu_scan_web/Custom/app_snackbar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UpdateProfilePage extends StatefulWidget {
  const UpdateProfilePage({Key? key}) : super(key: key);

  @override
  State<UpdateProfilePage> createState() => _UpdateProfilePageState();
}

class _UpdateProfilePageState extends State<UpdateProfilePage> {
  final TextEditingController _hotelNameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _recoveryPinController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? hotelID;
  String? docId;
  String _planType = 'free';
  String _subscriptionStatus = 'active';
  bool _obscurePassword = true;
  bool _isLoading = false; // loader flag

  @override
  void initState() {
    super.initState();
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

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      return;
    }

    hotelID = savedHotelID;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final snapshot = await _firestore
        .collection('AdminSignUp')
        .where('hotelID', isEqualTo: hotelID)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      docId = doc.id;

      _hotelNameController.text = doc['hotelName'];
      _mobileController.text = doc['phone'];
      _passwordController.text = doc['password'];
      final data = doc.data() as Map<String, dynamic>;
      _recoveryPinController.text = data['recoveryPin']?.toString() ?? '';
      _planType = data['planType']?.toString() ?? 'free';
      _subscriptionStatus = data['subscriptionStatus']?.toString() ?? 'active';

      setState(() {});
    } else {
      AppSnackBar.show(
        context,
        message: "Profile not found!",
        type: SnackType.error,
      );
    }
  }

  Future<void> _updateProfile() async {
    if (_hotelNameController.text.isEmpty ||
        _mobileController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      AppSnackBar.show(
        context,
        message: "Please fill all fields",
        type: SnackType.error,
      );
      return;
    }

    if (docId == null) return;

    setState(() => _isLoading = true); // show loader
    try {
      final newPhone = _mobileController.text.trim();
      final existingPhone = await _firestore
          .collection('AdminSignUp')
          .where('phone', isEqualTo: newPhone)
          .get();

      final duplicate = existingPhone.docs.any((d) => d.id != docId);
      if (duplicate) {
        AppSnackBar.show(
          context,
          message: "Mobile number already registered to another account!",
          type: SnackType.error,
        );
        return;
      }

      final recoveryPin = _recoveryPinController.text.trim();
      if (recoveryPin.isNotEmpty && recoveryPin.length != 4) {
        AppSnackBar.show(
          context,
          message: "Recovery PIN must be 4 digits",
          type: SnackType.error,
        );
        return;
      }

      await _firestore.collection('AdminSignUp').doc(docId).update({
        'hotelName': _hotelNameController.text.trim(),
        'phone': newPhone,
        'password': _passwordController.text.trim(),
        if (recoveryPin.isNotEmpty) 'recoveryPin': recoveryPin,
      });

      AppSnackBar.show(
        context,
        message: "Profile updated successfully!",
        type: SnackType.success,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const AdminDashboardPage()),
      );
    } catch (e) {
      AppSnackBar.show(
        context,
        message: "Error updating profile: $e",
        type: SnackType.error,
      );
    } finally {
      setState(() => _isLoading = false); // hide loader
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('hotelID');

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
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
              const CommonHeader(showSearchBar: false, currentPage: ""),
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
                            "Update Profile",
                            style: TextStyle(
                              color: AppColors.whiteColor,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBackground,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.OrangeColor.withOpacity(0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Hotel ID: ${hotelID ?? '-'}",
                                  style: const TextStyle(
                                    color: AppColors.whiteColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.OrangeColor.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    "${_planType.toUpperCase()} (${_subscriptionStatus.toUpperCase()})",
                                    style: const TextStyle(
                                      color: AppColors.OrangeColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          _inputField(_hotelNameController, "Hotel Name"),
                          const SizedBox(height: 16),
                          _inputField(
                            _mobileController,
                            "Mobile Number",
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 16),
                          _passwordField(_passwordController, "Password"),
                          const SizedBox(height: 16),
                          _inputField(
                            _recoveryPinController,
                            "4-Digit Recovery PIN",
                            keyboardType: TextInputType.number,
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
                              onPressed: _updateProfile,
                              child: const Text(
                                "Update Profile",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: AppColors.whiteColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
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
                              onPressed: _logout,
                              child: const Text(
                                "Logout",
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
              child: AppLoaderWidget(message: "Updating profile..."),
            ),
        ],
      ),
    );
  }

  Widget _inputField(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: AppColors.whiteColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.LightGreyColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.OrangeColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.LightGreyColor),
        ),
      ),
    );
  }

  Widget _passwordField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      obscureText: _obscurePassword,
      style: const TextStyle(color: AppColors.whiteColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.LightGreyColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.OrangeColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.LightGreyColor),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility : Icons.visibility_off,
            color: AppColors.LightGreyColor,
          ),
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),
      ),
    );
  }
}
