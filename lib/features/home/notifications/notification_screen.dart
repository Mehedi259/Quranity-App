import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/services/api_service.dart';
import 'package:quranity/core/services/notification_service.dart';
import 'package:quranity/widgets/reusable_gradient.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with SingleTickerProviderStateMixin {
  final _svc = Get.find<NotificationService>();
  final _api = Get.find<ApiService>();
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    
    // Sync notifications with retry logic
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncNotificationsWithRetry();
    });
  }
  
  /// Syncs notifications with retry logic to handle race conditions
  Future<void> _syncNotificationsWithRetry() async {
    const maxRetries = 3;
    const retryDelay = Duration(milliseconds: 500);
    
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        // Wait before each attempt (increases with each retry)
        await Future.delayed(retryDelay * attempt);
        
        debugPrint('[NOTIF_SCREEN] Sync attempt $attempt/$maxRetries');
        
        // Sync with backend first to get latest notifications
        await _svc.syncVideoNotificationsFromBackend(_api, showUnseenPush: false);
        
        // Then mark all as read (both local and remote)
        await _svc.markAllVideoNotificationsReadRemote();
        
        debugPrint('[NOTIF_SCREEN] ✅ Sync successful on attempt $attempt');
        return; // Success - exit retry loop
        
      } catch (e) {
        debugPrint('[NOTIF_SCREEN] ⚠️ Sync attempt $attempt failed: $e');
        
        if (attempt == maxRetries) {
          debugPrint('[NOTIF_SCREEN] ❌ All sync attempts failed - user can manually refresh');
        }
        // Continue to next retry
      }
    }
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _prayers =>
      _svc.notificationHistory.where((e) => e['type'] == 'prayer').toList();

  List<Map<String, dynamic>> get _videos =>
      _svc.notificationHistory.where((e) => e['type'] == 'video').toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF11100E),
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              Obx(() => _tabBar(_prayers.length, _videos.length)),
              Expanded(
                child: Obx(() => TabBarView(
                  controller: _tab,
                  children: [
                    _prayers.isEmpty
                        ? _empty(Text('🕌', style: TextStyle(fontSize: 34.sp)), 'No Prayer Alerts',
                        'Prayer notifications appear here\nat each prayer time')
                        : _list(_prayers, isPrayer: true),
                    _videos.isEmpty
                        ? _empty(Icon(Icons.movie_rounded, color: Colors.white70, size: 38.sp), 'No New Videos',
                        'New video release notifications\nwill appear here')
                        : _list(_videos, isPrayer: false),
                  ],
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Custom Top Bar ───────────────────────────────────────────────────────
  Widget _buildTopBar() => Container(
    height: 56.h,
    padding: EdgeInsets.symmetric(horizontal: 16.w),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: Get.back,
          child: Container(
            width: 38.w, height: 38.w,
            decoration: BoxDecoration(
              color: AppColors.medGrey.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          ),
        ),
        Text('notifications_title'.tr,
            style: TextStyle(color: Colors.white, fontSize: 18.sp,
                fontWeight: FontWeight.w700)),
        Obx(() {
          if (_svc.notificationHistory.isEmpty) return SizedBox(width: 38.w);
          return GestureDetector(
            onTap: _confirmClear,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: AppColors.primaryGold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.clear_all_rounded, color: AppColors.primaryGold, size: 14.sp),
                  SizedBox(width: 4.w),
                  Text('clear_all'.tr,
                      style: TextStyle(color: AppColors.primaryGold, fontSize: 12.sp,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          );
        }),
      ],
    ),
  );

  // ─── Tab Bar ───────────────────────────────────────────────────────────────
  Widget _tabBar(int pc, int vc) => Container(
    margin: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 10.h),
    decoration: BoxDecoration(
      color: AppColors.medGrey.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(14.r),
    ),
    child: TabBar(
      controller: _tab,
      indicator: BoxDecoration(
        color: AppColors.primaryGold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.5)),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
      labelColor: AppColors.primaryGold,
      unselectedLabelColor: Colors.white38,
      labelStyle: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
      unselectedLabelStyle: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500),
      tabs: [
        Tab(child: _tabLabel(const Text('🕌'), 'Prayer', pc, AppColors.primaryGold)),
        Tab(child: _tabLabel(Icon(Icons.movie_rounded, size: 16.sp), 'Videos', vc, AppColors.primaryGold)),
      ],
    ),
  );

  Widget _tabLabel(Widget iconWidget, String label, int count, Color color) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      iconWidget,
      SizedBox(width: 5.w),
      Text(label),
      if (count > 0) ...[
        SizedBox(width: 5.w),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Text('$count',
              style: TextStyle(fontSize: 10.sp, color: color,
                  fontWeight: FontWeight.w700)),
        ),
      ],
    ],
  );

  // ─── List ──────────────────────────────────────────────────────────────────
  Widget _list(List<Map<String, dynamic>> items, {required bool isPrayer}) =>
      RefreshIndicator(
        onRefresh: () async {
          await _svc.syncVideoNotificationsFromBackend(_api, showUnseenPush: false);
          _svc.notificationHistory.refresh();
        },
        color: AppColors.primaryGold,
        child: ListView.builder(
          padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 30.h),
          itemCount: items.length,
          itemBuilder: (_, i) =>
          isPrayer ? _prayerCard(items[i]) : _videoCard(items[i]),
        ),
      );

  // ─── Prayer Card ───────────────────────────────────────────────────────────
  Widget _prayerCard(Map<String, dynamic> item) {
    final title   = item['title'] as String? ?? 'Prayer Notification';
    final body    = item['body'] as String? ?? '';
    final icon    = item['icon'] as String? ?? '🕌';
    final isRead  = item['read'] == true;

    return _card(
      accent: AppColors.primaryGold,
      bg: AppColors.cardDark,
      leading: _circle(
        child: Text(icon, style: TextStyle(fontSize: 22.sp)),
        isRead: isRead,
        accent: AppColors.primaryGold,
        colors: isRead
            ? [AppColors.medGrey.withValues(alpha: 0.4), AppColors.medGrey.withValues(alpha: 0.2)]
            : [AppColors.primaryGold.withValues(alpha: 0.2), AppColors.primaryGold.withValues(alpha: 0.05)],
      ),
      content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: isRead ? Colors.white60 : Colors.white,
                fontSize: 14.sp,
                fontWeight: FontWeight.w700)),
        SizedBox(height: 4.h),
        Text(body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: Colors.white.withValues(alpha: isRead ? 0.35 : 0.6),
                fontSize: 12.sp)),
      ]),
      isRead: isRead,
      dotColor: AppColors.primaryGold,
    );
  }

  // ─── Video Card ────────────────────────────────────────────────────────────
  Widget _videoCard(Map<String, dynamic> item) {
    final title  = item['title']     as String? ?? 'New Video';
    final body   = item['body']      as String? ?? '';
    final event  = item['event']     as String? ?? '';
    final isRead = item['read'] == true;

    // Build context specific label based on event
    final isPart = event == 'series_part_added';
    final labelColor = isPart ? Colors.blueAccent : AppColors.primaryGold;
    final labelBg = labelColor.withValues(alpha: 0.2);
    final labelIcon = isPart ? Icons.library_add_rounded : Icons.video_library_rounded;

    return _card(
      accent: labelColor,
      bg: AppColors.cardDark,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          width: 52.w, height: 52.w,
          color: labelBg,
          child: Center(child: Icon(labelIcon, color: Colors.white70, size: 24.sp)),
        ),
      ),
      content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(title,
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: isRead ? Colors.white54 : Colors.white,
                  fontSize: 13.sp, fontWeight: FontWeight.w700, height: 1.3))),
        ]),
        SizedBox(height: 5.h),
        Text(body, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: Colors.white.withValues(alpha: isRead ? 0.3 : 0.55),
                fontSize: 12.sp)),
      ]),
      isRead: isRead,
      dotColor: labelColor,
    );
  }

  // ─── Shared card shell ─────────────────────────────────────────────────────
  Widget _card({
    required Color accent,
    required Color bg,
    required Widget leading,
    required Widget content,
    required bool isRead,
    required Color dotColor,
  }) =>
      Container(
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: BoxDecoration(
          color: isRead ? AppColors.medGrey.withValues(alpha: 0.18) : bg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
              color: isRead
                  ? Colors.white.withValues(alpha: 0.06)
                  : accent.withValues(alpha: 0.22)),
          boxShadow: isRead
              ? []
              : [BoxShadow(color: accent.withValues(alpha: 0.05), blurRadius: 10)],
        ),
        child: Padding(
          padding: EdgeInsets.all(13.w),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            leading,
            SizedBox(width: 12.w),
            Expanded(child: content),
            if (!isRead)
              Container(
                width: 7.w, height: 7.w,
                margin: EdgeInsets.only(top: 4.h, left: 4.w),
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
          ]),
        ),
      );

  Widget _circle({
    required Widget child,
    required bool isRead,
    required Color accent,
    required List<Color> colors,
  }) =>
      Container(
        width: 48.w, height: 48.w,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors,
              begin: Alignment.topLeft, end: Alignment.bottomRight),
          shape: BoxShape.circle,
          border: Border.all(
              color: isRead
                  ? Colors.white.withValues(alpha: 0.08)
                  : accent.withValues(alpha: 0.6),
              width: 1.5),
        ),
        child: Center(child: child),
      );

  // ─── Empty State ───────────────────────────────────────────────────────────
  Widget _empty(Widget iconWidget, String title, String sub) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 84.w, height: 84.w,
        decoration: BoxDecoration(
            color: AppColors.primaryGold.withValues(alpha: 0.1),
            shape: BoxShape.circle),
        child: Center(child: iconWidget),
      ),
      SizedBox(height: 16.h),
      Text(title,
          style: TextStyle(color: Colors.white, fontSize: 16.sp,
              fontWeight: FontWeight.w700)),
      SizedBox(height: 8.h),
      Text(sub,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white38, fontSize: 13.sp, height: 1.5)),
    ]),
  );

  // ─── Clear dialog ──────────────────────────────────────────────────────────
  void _confirmClear() => Get.dialog(AlertDialog(
    backgroundColor: AppColors.cardDark,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: BorderSide(color: AppColors.primaryGold.withValues(alpha: 0.2))),
    title: Row(
      children: [
        Icon(Icons.cleaning_services_rounded, color: AppColors.primaryGold, size: 20.sp),
        SizedBox(width: 8.w),
        Text('clear_all_title'.tr,
            style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.w700)),
      ],
    ),
    content: Text('clear_all_desc'.tr,
        style: TextStyle(color: Colors.white54, fontSize: 13.sp, height: 1.4)),
    actions: [
      TextButton(
          onPressed: Get.back,
          child: Text('cancel'.tr,
              style: TextStyle(color: Colors.white54, fontSize: 13.sp, fontWeight: FontWeight.w600))),
      TextButton(
          onPressed: () { _svc.clearHistory(); Get.back(); },
          child: Text('clear_all'.tr,
              style: TextStyle(color: AppColors.primaryGold, fontSize: 13.sp,
                  fontWeight: FontWeight.w700))),
    ],
  ));

}