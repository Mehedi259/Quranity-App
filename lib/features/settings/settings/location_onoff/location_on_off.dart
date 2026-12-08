import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/services/storage_service.dart';
import 'package:quranity/features/home/home_controller.dart';
import 'package:quranity/features/settings/settings/location_change/location.change.dart';

class LocationOnOffController extends GetxController {
  final isLocationEnabled = true.obs;
  final StorageService _storageService = Get.find<StorageService>();

  @override
  void onInit() {
    super.onInit();
    isLocationEnabled.value = _storageService.isLocationEnabled;
  }

  void toggleLocation(bool value) async {
    isLocationEnabled.value = value;
    await _storageService.setLocationEnabled(value);
    
    // Notify home controller to re-fetch location and update times based on new setting
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().refreshLocationBasedData();
    }
  }
}

class LocationOnOffWidget extends StatelessWidget {
  const LocationOnOffWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // Register controller if not already done
    final controller = Get.put(LocationOnOffController());

    return Column(
      children: [
        // Location On/Off Toggle
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      color: AppColors.primaryGold,
                      size: 22.sp,
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Text(
                        'location_services'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                          fontFamily: 'SF Pro',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              Obx(
                () => Switch(
                  value: controller.isLocationEnabled.value,
                  onChanged: controller.toggleLocation,
                  activeColor: AppColors.textBlack,
                  activeTrackColor: AppColors.primaryGold,
                  inactiveThumbColor: AppColors.iconWhite.withValues(alpha: 0.5),
                  inactiveTrackColor: AppColors.iconWhite.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
        ),

        // Change Location Button
        Obx(() {
          // Only show button when location is enabled
          if (!controller.isLocationEnabled.value) {
            return const SizedBox.shrink();
          }

          return Padding(
            padding: EdgeInsets.only(top: 12.h),
            child: InkWell(
              onTap: () {
                Get.dialog(
                  const LocationChangeDialog(),
                  barrierDismissible: true,
                );
              },
              borderRadius: BorderRadius.circular(12.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.primaryGold.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGold.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Icon(
                              Icons.edit_location_alt,
                              color: AppColors.primaryGold,
                              size: 18.sp,
                            ),
                          ),
                          SizedBox(width: 16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'change_location'.tr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                    fontFamily: 'SF Pro',
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                // Show current location status
                                Obx(() {
                                  final homeController = Get.find<HomeController>();
                                  final isManual = homeController.isManualLocation.value;
                                  final city = homeController.currentCity.value;
                                  final country = homeController.currentCountry.value;
                                  
                                  return Text(
                                    isManual 
                                      ? '$city, $country • ${'manual_location_active'.tr}'
                                      : '$city, $country • ${'gps_location_active'.tr}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w400,
                                      color: isManual 
                                        ? AppColors.primaryGold
                                        : Colors.green,
                                      fontFamily: 'SF Pro',
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: AppColors.primaryGold.withOpacity(0.5),
                      size: 16.sp,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
