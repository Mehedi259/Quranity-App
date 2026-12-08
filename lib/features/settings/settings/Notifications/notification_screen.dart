import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/widgets/reusable_gradient.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/services/notification_service.dart';
import 'notifications_controller.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NotificationsController>();

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: GradientBackground(
        useRadialGradient: true,
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 24.h),

                      // Section Header
                      _buildSectionHeader(),

                      SizedBox(height: 16.h),

                      // Prayer Times
                      Obx(() => _buildNotificationItem(
                        icon: Icons.access_time_rounded,
                        title: 'prayer_times_notif'.tr,
                        description: 'prayer_times_desc'.tr,
                        value: controller.prayerTimesEnabled.value,
                        onChanged: controller.togglePrayerTimes,
                      )),

                      SizedBox(height: 12.h),

                      // Daily Verse toggle — hidden until backend push is implemented
                      /*
                      Obx(() => _buildNotificationItem(
                        icon: Icons.menu_book_rounded,
                        title: 'daily_verse_notif'.tr,
                        description: 'daily_verse_desc'.tr,
                        value: controller.dailyVerseEnabled.value,
                        onChanged: controller.toggleDailyVerse,
                      )),

                      SizedBox(height: 12.h),
                      */

                      // New Video Releases toggle — hidden until FCM gating is implemented
                      /*
                      Obx(() => _buildNotificationItem(
                        icon: Icons.play_circle_outline_rounded,
                        title: 'new_videos'.tr,
                        description: 'new_videos_desc'.tr,
                        value: controller.newVideoReleasesEnabled.value,
                        onChanged: controller.toggleNewVideoReleases,
                      )),

                      SizedBox(height: 12.h),
                      */

                      // ── DEBUG: Prayer Notification Diagnostic Panel ──
                      // Hidden for production deploy. Uncomment to debug.
                      // SizedBox(height: 24.h),
                      // const _PrayerNotificationDebugPanel(),
                      // ── END DEBUG ──────────────────────────────────────

                      SizedBox(height: 32.h),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ============================================================================
  /// APP BAR
  /// ============================================================================
  Widget _buildAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              width: 40.w,
              height: 40.h,
              decoration: BoxDecoration(
                color: AppColors.cardDark,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_back_ios_new,
                  color: AppColors.iconWhite,
                  size: 18.sp,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                'notifications_title'.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontFamily: 'SF Pro',
                ),
              ),
            ),
          ),
          SizedBox(width: 40.w),
        ],
      ),
    );
  }

  /// ============================================================================
  /// SECTION HEADER
  /// ============================================================================
  Widget _buildSectionHeader() {
    return Text(
      'app_notifications'.tr,
      style: TextStyle(
        fontSize: 11.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary.withValues(alpha: 0.5),
        letterSpacing: 1.2,
        fontFamily: 'SF Pro',
      ),
    );
  }

  /// ============================================================================
  /// NOTIFICATION ITEM
  /// ============================================================================
  Widget _buildNotificationItem({
    required IconData icon,
    required String title,
    required String description,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: value
                  ? AppColors.primaryGold.withValues(alpha: 0.15)
                  : AppColors.textPrimary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              icon,
              size: 20.sp,
              color: value
                  ? AppColors.primaryGold
                  : AppColors.textPrimary.withValues(alpha: 0.4),
            ),
          ),

          SizedBox(width: 12.w),

          // Text Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFamily: 'SF Pro',
                  ),
                ),

                SizedBox(height: 3.h),

                // Description
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textPrimary.withValues(alpha: 0.5),
                    fontFamily: 'SF Pro',
                  ),
                ),
              ],
            ),
          ),

          SizedBox(width: 12.w),

          // Toggle Switch
          Transform.scale(
            scale: 0.9,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.primaryGold,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: AppColors.medGrey,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// DEBUG: Prayer Notification Diagnostic Panel (remove before release)
// ═══════════════════════════════════════════════════════════════════════════
class _PrayerNotificationDebugPanel extends StatefulWidget {
  const _PrayerNotificationDebugPanel();

  @override
  State<_PrayerNotificationDebugPanel> createState() =>
      _PrayerNotificationDebugPanelState();
}

class _PrayerNotificationDebugPanelState
    extends State<_PrayerNotificationDebugPanel> with WidgetsBindingObserver {
  Map<String, dynamic>? _diag;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Auto-refresh after user returns from Settings (e.g., enabling exact alarm)
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final svc = Get.find<NotificationService>();
      final d = await svc.debugDiagnostics();
      if (mounted) setState(() => _diag = d);
    } catch (e) {
      debugPrint('Diag error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg) {
    Get.rawSnackbar(
      messageText: Text(msg,
          style: TextStyle(color: Colors.white, fontSize: 13.sp)),
      backgroundColor: AppColors.cardDark,
      borderColor: AppColors.primaryGold.withValues(alpha: 0.3),
      borderWidth: 1,
      borderRadius: 12,
      margin: EdgeInsets.all(16.w),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 3),
    );
  }

  /// Shows the full schedule-attempt result in a dialog so the user can see
  /// exactly what happened (mode used, fire time, whether it landed in the
  /// pending list, any exception thrown).
  void _showScheduleResult(Map<String, dynamic> r, int seconds) {
    final ok = r['status'] == 'SCHEDULED';
    final canExact = r['canScheduleExact'] == true;
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              ok ? Icons.check_circle : Icons.error,
              color: ok ? const Color(0xFF4ADE80) : const Color(0xFFEF4444),
              size: 22.sp,
            ),
            SizedBox(width: 10.w),
            Text(
              ok ? 'Scheduled' : 'Failed',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16.sp),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('Status', r['status']?.toString() ?? '-'),
            _kv('Mode', r['scheduleMode']?.toString() ?? '-'),
            _kv('Exact Allowed', canExact ? 'YES' : 'NO'),
            _kv('Timezone', r['timezone']?.toString() ?? '-'),
            _kv('Will fire in', '${seconds}s'),
            _kv('In pending list', r['inPendingList'] == true ? 'YES' : 'NO'),
            if (r['warning'] != null) ...[
              SizedBox(height: 8.h),
              Text(r['warning'].toString(),
                  style: TextStyle(
                      color: const Color(0xFFFFA726), fontSize: 11.sp)),
            ],
            if (r['error'] != null) ...[
              SizedBox(height: 8.h),
              Text('Error: ${r['error']}',
                  style: TextStyle(
                      color: const Color(0xFFEF4444), fontSize: 11.sp)),
            ],
            if (ok) ...[
              SizedBox(height: 10.h),
              Text(
                seconds >= 60
                    ? '👉 CLOSE THE APP now and wait ${seconds}s'
                    : '👉 KEEP THE APP OPEN — wait ${seconds}s',
                style: TextStyle(
                    color: const Color(0xFF4ADE80),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('OK',
                style: TextStyle(color: AppColors.primaryGold, fontSize: 13.sp)),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: Row(
        children: [
          SizedBox(
            width: 110.w,
            child: Text(k,
                style: TextStyle(
                    color: Colors.white60,
                    fontSize: 11.sp,
                    fontFamily: 'SF Pro')),
          ),
          Expanded(
            child: Text(v,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'SF Mono')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.primaryGold.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bug_report_outlined,
                  color: AppColors.primaryGold, size: 18.sp),
              SizedBox(width: 8.w),
              Text(
                'PRAYER NOTIFICATION TEST',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGold,
                  letterSpacing: 1.0,
                  fontFamily: 'SF Pro',
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _loading ? null : _refresh,
                child: Icon(
                  Icons.refresh,
                  color: _loading
                      ? AppColors.textPrimary.withValues(alpha: 0.3)
                      : AppColors.textPrimary.withValues(alpha: 0.7),
                  size: 18.sp,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),

          // Status rows
          if (_diag != null) _buildStatus(),

          SizedBox(height: 14.h),

          // Fix actions — show only when relevant
          if (_diag != null && _diag!['exactAlarmPermission'] == 'DENIED') ...[
            _testButton(
              label: '⚠️ Grant Exact Alarm Permission',
              description: 'Required for scheduled alarms to fire',
              icon: Icons.warning_amber_rounded,
              isHighlight: true,
              onTap: () async {
                final granted = await Get.find<NotificationService>()
                    .debugRequestExactAlarmPermission();
                _toast(granted
                    ? 'Permission granted!'
                    : 'Enable: Settings → Special access → Alarms & Reminders → Quranity');
                await Future.delayed(const Duration(seconds: 1));
                _refresh();
              },
            ),
            SizedBox(height: 8.h),
          ],
          _testButton(
            label: 'Open App Settings (Battery)',
            description: 'Set Battery → Unrestricted for Samsung',
            icon: Icons.battery_alert_outlined,
            onTap: () async {
              await Get.find<NotificationService>().debugOpenAppSettings();
            },
          ),
          SizedBox(height: 12.h),
          Container(
            height: 1,
            color: AppColors.textPrimary.withValues(alpha: 0.1),
          ),
          SizedBox(height: 12.h),

          // Test buttons
          _testButton(
            label: 'Test 1: Show Now',
            description: 'Should pop up immediately',
            icon: Icons.notifications_active,
            onTap: () async {
              await Get.find<NotificationService>().debugShowNotificationNow();
              _toast('Notification should appear immediately');
              await Future.delayed(const Duration(seconds: 1));
              _refresh();
            },
          ),
          SizedBox(height: 8.h),
          _testButton(
            label: 'Test 2: In 10 seconds (keep app open)',
            description: 'Verifies foreground scheduling',
            icon: Icons.timer_outlined,
            onTap: () async {
              final r = await Get.find<NotificationService>()
                  .debugScheduleTestAlarm(secondsFromNow: 10);
              _showScheduleResult(r, 10);
              await Future.delayed(const Duration(milliseconds: 500));
              _refresh();
            },
          ),
          SizedBox(height: 8.h),
          _testButton(
            label: 'Test 3: In 1 min (close the app)',
            description: 'Verifies background/terminated alarms',
            icon: Icons.alarm_on,
            onTap: () async {
              final r = await Get.find<NotificationService>()
                  .debugScheduleTestAlarm(secondsFromNow: 60);
              _showScheduleResult(r, 60);
              await Future.delayed(const Duration(milliseconds: 500));
              _refresh();
            },
          ),
          SizedBox(height: 8.h),
          _testButton(
            label: 'Cancel test alarm',
            description: 'Remove pending test (id 9999)',
            icon: Icons.cancel_outlined,
            isDanger: true,
            onTap: () async {
              await Get.find<NotificationService>().debugCancelTestAlarm();
              _toast('Test alarm cancelled');
              _refresh();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatus() {
    final d = _diag!;
    final fcm = d['fcmPermission']?.toString() ?? '-';
    final exact = d['exactAlarmPermission']?.toString() ?? '-';
    final total = d['totalPending'] ?? '-';
    final prayer = d['prayerAlarmsPending'] ?? '-';
    final cache = d['prayerCacheExists'] == true ? 'YES' : 'NO';
    final toggle = d['prayerTimesToggle'] == true ? 'ON' : 'OFF';
    final testPending = d['testAlarmPending'] == true ? 'YES' : 'NO';

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _statusRow('FCM Permission', fcm, _statusColor(fcm == 'authorized')),
          _statusRow('Exact Alarm', exact, _statusColor(exact == 'GRANTED')),
          _statusRow('Prayer Toggle', toggle, _statusColor(toggle == 'ON')),
          _statusRow('Prayer Cache', cache, _statusColor(cache == 'YES')),
          _statusRow('Pending Prayer Alarms', '$prayer / 35',
              _statusColor(prayer is int && prayer >= 5)),
          _statusRow('Total Pending', '$total', null),
          _statusRow(
              'Test Alarm Pending', testPending, _statusColor(testPending == 'YES')),
        ],
      ),
    );
  }

  Color? _statusColor(bool ok) {
    return ok ? const Color(0xFF4ADE80) : const Color(0xFFEF4444);
  }

  Widget _statusRow(String label, String value, Color? valueColor) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.sp,
                color: AppColors.textPrimary.withValues(alpha: 0.7),
                fontFamily: 'SF Pro',
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: valueColor ??
                  AppColors.textPrimary.withValues(alpha: 0.9),
              fontFamily: 'SF Mono',
            ),
          ),
        ],
      ),
    );
  }

  Widget _testButton({
    required String label,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
    bool isDanger = false,
    bool isHighlight = false,
  }) {
    final color = isDanger
        ? const Color(0xFFEF4444)
        : isHighlight
            ? const Color(0xFFFFA726)
            : AppColors.primaryGold;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: color,
                      fontFamily: 'SF Pro',
                    ),
                  ),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.textPrimary.withValues(alpha: 0.5),
                      fontFamily: 'SF Pro',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
