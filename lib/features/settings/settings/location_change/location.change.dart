import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/features/home/home_controller.dart';

class LocationChangeDialog extends StatefulWidget {
  const LocationChangeDialog({super.key});

  @override
  State<LocationChangeDialog> createState() => _LocationChangeDialogState();
}

class _LocationChangeDialogState extends State<LocationChangeDialog> {
  final homeController = Get.find<HomeController>();
  late MapController _mapController;
  LatLng? _selectedLocation;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _isGettingCurrentLocation = false;
  String _selectedAddressText = 'tap_to_select_location'.tr;
  bool _isGeocodingAddress = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    // Use currently active location (Manual or GPS)
    _selectedLocation = LatLng(
      homeController.latitude.value,
      homeController.longitude.value,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _updateAddressFromLatLng(LatLng pos) async {
    setState(() {
      _isGeocodingAddress = true;
    });
    try {
      final placemarks = await placemarkFromCoordinates(pos.latitude, pos.longitude)
          .timeout(const Duration(seconds: 4), onTimeout: () => []);
      
      if (placemarks.isNotEmpty) {
        final p = placemarks[0];
        List<String> validParts = [];
        void addPart(String? part) {
          if (part == null || part.trim().isEmpty) return;
          String cleaned = part.replaceAll(' District', '').replaceAll(' Division', '').replaceAll(' Zila', '').trim();
          if (cleaned.isNotEmpty && !validParts.contains(cleaned)) {
            validParts.add(cleaned);
          }
        }

        addPart(p.subLocality);
        addPart(p.locality);
        addPart(p.subAdministrativeArea);

        if (validParts.isEmpty) {
          addPart(p.administrativeArea);
          addPart(p.name);
        }

        if (validParts.length > 2) {
          validParts = validParts.sublist(0, 2);
        }

        String city = validParts.isNotEmpty ? validParts.join(', ') : 'Unknown';
        if (city.isEmpty) city = 'Unknown';
        
        String country = p.country ?? 'Unknown';
        
        if (mounted) {
          setState(() {
            _selectedAddressText = city == 'Unknown' ? country : '$city, $country';
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _selectedAddressText = 'Unknown Location';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _selectedAddressText = 'Error finding address';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGeocodingAddress = false;
        });
      }
    }
  }

  Future<void> _searchPlace(String query) async {
    if (query.isEmpty) return;
    setState(() => _isSearching = true);
    try {
      final url = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'json',
        'limit': '1',
      });
      final response = await http.get(
        url,
        headers: {'User-Agent': 'QuranityApp/1.0'},
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        if (data.isNotEmpty) {
          final lat = double.parse(data[0]['lat']);
          final lon = double.parse(data[0]['lon']);
          final newPos = LatLng(lat, lon);
          setState(() {
            _selectedLocation = newPos;
          });
          _mapController.move(newPos, 13.0);
          _updateAddressFromLatLng(newPos);
        } else {
          Get.rawSnackbar(
            messageText: Row(
              children: [
                Icon(Icons.search_off,
                    color: AppColors.primaryGold, size: 18.sp),
                SizedBox(width: 10.w),
                Text(
                  'No result found',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'SF Pro',
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.cardDark,
            borderColor: AppColors.primaryGold.withOpacity(0.3),
            borderWidth: 1,
            borderRadius: 12,
            margin: EdgeInsets.all(16.w),
            padding:
                EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 3),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ [LocationDialog] _searchPlace: $e');
      _showLocationSnackbar(
        title: 'error'.tr,
        message: 'search_error'.tr,
        color: Colors.red,
        icon: Icons.error_outline,
      );
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _saveLocation() async {
    final lat = _selectedLocation!.latitude;
    final lon = _selectedLocation!.longitude;

    // Show loading dialog
    Get.dialog(
      Center(
        child: Container(
          padding: EdgeInsets.all(24.w),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: AppColors.primaryGold.withOpacity(0.2),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                color: AppColors.primaryGold,
                strokeWidth: 3,
              ),
              SizedBox(height: 16.h),
              Text(
                'updating_location'.tr,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  fontFamily: 'SF Pro',
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      // Get city and country from coordinates
      final placemarks = await placemarkFromCoordinates(lat, lon)
          .timeout(const Duration(seconds: 6), onTimeout: () => []);
      String city = 'Unknown';
      String country = 'Unknown';
      
      if (placemarks.isNotEmpty) {
        final p = placemarks[0];
        List<String> validParts = [];
        void addPart(String? part) {
          if (part == null || part.trim().isEmpty) return;
          String cleaned = part.replaceAll(' District', '').replaceAll(' Division', '').replaceAll(' Zila', '').trim();
          if (cleaned.isNotEmpty && !validParts.contains(cleaned)) {
            validParts.add(cleaned);
          }
        }

        addPart(p.subLocality);
        addPart(p.locality);
        addPart(p.subAdministrativeArea);

        if (validParts.isEmpty) {
          addPart(p.administrativeArea);
          addPart(p.name);
        }

        if (validParts.length > 2) {
          validParts = validParts.sublist(0, 2);
        }

        city = validParts.isNotEmpty ? validParts.join(', ') : 'Unknown';
        
        // Sometimes city and country get duplicated or empty string
        if (city.isEmpty) city = 'Unknown';
        country = p.country ?? 'Unknown';
      }

      // Save manual location via HomeController
      await homeController.setManualLocation(lat, lon, city, country);

      Get.back(); // Close loader
      Get.back(); // Close map dialog

      // Success message
      Get.snackbar(
        'success'.tr,
        'location_updated_to'.trParams({'city': city, 'country': country}),
        backgroundColor: Colors.green.withOpacity(0.2),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: EdgeInsets.all(16.w),
        borderRadius: 12.r,
        duration: const Duration(seconds: 3),
        icon: const Icon(Icons.check_circle, color: Colors.green),
      );
    } catch (e) {
      Get.back(); // Close loader
      Get.snackbar(
        'error'.tr,
        'location_update_failed'.tr,
        backgroundColor: Colors.red.withOpacity(0.2),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: EdgeInsets.all(16.w),
        borderRadius: 12.r,
        icon: const Icon(Icons.error_outline, color: Colors.red),
      );
    }
  }

  Future<void> _useGPSLocation() async {
    // Show confirmation dialog
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: BorderSide(
            color: AppColors.primaryGold.withOpacity(0.2),
          ),
        ),
        title: Row(
          children: [
            const Icon(Icons.gps_fixed, color: AppColors.primaryGold),
            SizedBox(width: 12.w),
            Text(
              'use_gps_location'.tr,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                fontFamily: 'SF Pro',
              ),
            ),
          ],
        ),
        content: Text(
          'use_gps_confirmation'.tr,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 14.sp,
            fontFamily: 'SF Pro',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text(
              'cancel'.tr,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 14.sp,
                fontFamily: 'SF Pro',
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGold,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            onPressed: () => Get.back(result: true),
            child: Text(
              'confirm'.tr,
              style: TextStyle(
                color: Colors.black,
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'SF Pro',
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      Get.back(); // Close map dialog
      
      // Show loading
      Get.dialog(
        Center(
          child: Container(
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: AppColors.cardDark,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.primaryGold.withOpacity(0.2),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                  color: AppColors.primaryGold,
                  strokeWidth: 3,
                ),
                SizedBox(height: 16.h),
                Text(
                  'switching_to_gps'.tr,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.sp,
                    fontFamily: 'SF Pro',
                  ),
                ),
              ],
            ),
          ),
        ),
        barrierDismissible: false,
      );

      try {
        await homeController.clearManualLocation();
        Get.back(); // Close loader

        Get.snackbar(
          'success'.tr,
          'switched_to_gps'.tr,
          backgroundColor: Colors.green.withOpacity(0.2),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: EdgeInsets.all(16.w),
          borderRadius: 12.r,
          icon: const Icon(Icons.gps_fixed, color: Colors.green),
        );
      } catch (e) {
        Get.back(); // Close loader
        Get.snackbar(
          'error'.tr,
          'gps_switch_failed'.tr,
          backgroundColor: Colors.red.withOpacity(0.2),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: EdgeInsets.all(16.w),
          borderRadius: 12.r,
          icon: const Icon(Icons.error_outline, color: Colors.red),
        );
      }
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_isGettingCurrentLocation) return;
    setState(() => _isGettingCurrentLocation = true);

    try {
      // 1. GPS chip / location services on?
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;

      if (!serviceEnabled) {
        _showSettingsDialog(
          title: 'location_service_disabled'.tr,
          message: 'enable_location_service'.tr,
          icon: Icons.location_off,
          iconColor: Colors.orange,
          onConfirm: Geolocator.openLocationSettings,
        );
        return;
      }

      // 2. Permission
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;

      if (permission == LocationPermission.deniedForever) {
        _showSettingsDialog(
          title: 'location_permission_denied'.tr,
          message: 'location_permission_forever_denied'.tr,
          icon: Icons.location_disabled,
          iconColor: Colors.red,
          onConfirm: Geolocator.openAppSettings,
        );
        return;
      }

      if (permission == LocationPermission.denied) {
        _showLocationSnackbar(
          title: 'error'.tr,
          message: 'location_permission_denied'.tr,
          color: Colors.red,
          icon: Icons.location_off,
        );
        return;
      }

      // 3. Fetch position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 15),
      );
      if (!mounted) return;

      final newLocation = LatLng(position.latitude, position.longitude);
      setState(() => _selectedLocation = newLocation);
      _updateAddressFromLatLng(newLocation);

      try {
        _mapController.move(newLocation, 15.0);
      } catch (e) {
        debugPrint('⚠️ [LocationDialog] MapController.move: $e');
      }

      _showLocationSnackbar(
        title: 'success'.tr,
        message: 'current_location_detected'.tr,
        color: Colors.green,
        icon: Icons.my_location,
        duration: 2,
      );
    } on TimeoutException {
      if (!mounted) return;
      _showLocationSnackbar(
        title: 'error'.tr,
        message: 'location_timeout'.tr,
        color: Colors.orange,
        icon: Icons.timer_off_outlined,
      );
    } catch (e) {
      debugPrint('❌ [LocationDialog] _useCurrentLocation: $e');
      if (!mounted) return;
      _showLocationSnackbar(
        title: 'error'.tr,
        message: 'current_location_failed'.tr,
        color: Colors.red,
        icon: Icons.error_outline,
      );
    } finally {
      if (mounted) setState(() => _isGettingCurrentLocation = false);
    }
  }

  void _showSettingsDialog({
    required String title,
    required String message,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onConfirm,
  }) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: BorderSide(color: AppColors.primaryGold.withOpacity(0.2)),
        ),
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            SizedBox(width: 10.w),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'SF Pro',
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 13.sp,
            fontFamily: 'SF Pro',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'cancel'.tr,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 14.sp,
                fontFamily: 'SF Pro',
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGold,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r)),
            ),
            onPressed: () {
              Get.back();
              onConfirm();
            },
            child: Text(
              'open_settings'.tr,
              style: TextStyle(
                color: Colors.black,
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'SF Pro',
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLocationSnackbar({
    required String title,
    required String message,
    required Color color,
    required IconData icon,
    int duration = 3,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: color.withOpacity(0.2),
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      margin: EdgeInsets.all(16.w),
      borderRadius: 12.r,
      duration: Duration(seconds: duration),
      icon: Icon(icon, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardDark,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: AppColors.primaryGold.withOpacity(0.15),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGold.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // ─── Header ────────────────────────────────────────────────────
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.primaryGold.withOpacity(0.1),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: const Icon(
                      Icons.location_on,
                      color: AppColors.primaryGold,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'change_location'.tr,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16.sp,
                            fontFamily: 'SF Pro',
                          ),
                        ),
                        Obx(() {
                          if (homeController.isManualLocation.value) {
                            return Text(
                              'manual_location_active'.tr,
                              style: TextStyle(
                                color: AppColors.primaryGold,
                                fontSize: 11.sp,
                                fontFamily: 'SF Pro',
                              ),
                            );
                          }
                          return Text(
                            'gps_location_active'.tr,
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 11.sp,
                              fontFamily: 'SF Pro',
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close, color: Colors.white54),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // ─── Search Bar ────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.all(12.w),
              child: Column(
                children: [
                  // Search TextField
                  TextField(
                    controller: _searchController,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontFamily: 'SF Pro',
                    ),
                    decoration: InputDecoration(
                      hintText: 'search_city_hint'.tr,
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.3),
                        fontFamily: 'SF Pro',
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.primaryGold,
                      ),
                      suffixIcon: _isSearching
                          ? Padding(
                              padding: EdgeInsets.all(12.w),
                              child: SizedBox(
                                width: 20.w,
                                height: 20.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primaryGold,
                                ),
                              ),
                            )
                          : IconButton(
                              icon: const Icon(
                                Icons.send,
                                color: AppColors.primaryGold,
                              ),
                              onPressed: () => _searchPlace(_searchController.text),
                            ),
                      filled: true,
                      fillColor: AppColors.medGrey.withOpacity(0.3),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 14.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide(
                          color: AppColors.primaryGold.withOpacity(0.1),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: const BorderSide(
                          color: AppColors.primaryGold,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onSubmitted: _searchPlace,
                  ),

                  SizedBox(height: 10.h),

                  // Use Current Location Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        side: BorderSide(
                          color: Colors.blue.withOpacity(0.5),
                          width: 1.5,
                        ),
                        backgroundColor: Colors.blue.withOpacity(0.05),
                      ),
                      onPressed: _isGettingCurrentLocation ? null : _useCurrentLocation,
                      icon: _isGettingCurrentLocation
                          ? SizedBox(
                              width: 18.w,
                              height: 18.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.blue,
                              ),
                            )
                          : const Icon(
                              Icons.my_location,
                              color: Colors.blue,
                              size: 20,
                            ),
                      label: Text(
                        _isGettingCurrentLocation
                            ? 'detecting_location'.tr
                            : 'use_current_location'.tr,
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.sp,
                          fontFamily: 'SF Pro',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ─── Map ───────────────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15.r),
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _selectedLocation!,
                          initialZoom: 13.0,
                          onTap: (tapPosition, point) {
                            setState(() {
                              _selectedLocation = point;
                            });
                            _updateAddressFromLatLng(point);
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.quranityllc.quranity',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _selectedLocation!,
                                width: 80,
                                height: 80,
                                child: const Icon(
                                  Icons.location_on,
                                  color: AppColors.primaryGold,
                                  size: 40,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Tap instruction overlay
                      Positioned(
                        top: 12.h,
                        left: 12.w,
                        right: 12.w,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardDark.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(
                              color: AppColors.primaryGold.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.touch_app,
                                color: AppColors.primaryGold,
                                size: 16,
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  _isGeocodingAddress 
                                    ? 'finding_address...'.tr 
                                    : _selectedAddressText,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12.sp,
                                    fontFamily: 'SF Pro',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(height: 12.h),

            // ─── Action Buttons ────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 16.h),
              child: Column(
                children: [
                  // Save Manual Location Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGold,
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _saveLocation,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Colors.black,
                            size: 20,
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            'save_manual_location'.tr,
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                              fontSize: 15.sp,
                              fontFamily: 'SF Pro',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 10.h),

                  // Use GPS Button
                  Obx(() {
                    if (homeController.isManualLocation.value) {
                      return SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            side: BorderSide(
                              color: Colors.green.withOpacity(0.5),
                              width: 1.5,
                            ),
                          ),
                          onPressed: _useGPSLocation,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.gps_fixed,
                                color: Colors.green,
                                size: 20,
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                'use_gps_location'.tr,
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15.sp,
                                  fontFamily: 'SF Pro',
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
  