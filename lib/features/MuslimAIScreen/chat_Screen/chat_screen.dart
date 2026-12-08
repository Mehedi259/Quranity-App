import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/config/app_config.dart';
import '../../../widgets/reusable_gradient.dart';
import 'chat_controller.dart';
import 'info_dialog_for_chat.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ChatController>();

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(context, controller), // ← context pass করুন
              Expanded(
                child: _buildChatList(controller),
              ),
              _buildMessageInput(controller),
            ],
          ),
        ),
      ),
    );
  }

// ============================================================================
// APP BAR
// ============================================================================

  Widget _buildAppBar(BuildContext context, ChatController controller) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left side:  Back button + Info icon
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Back button
              InkWell(
                onTap: () => Get.back(),
                borderRadius: BorderRadius.circular(8.r),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 3.w),
              // Info icon
              GestureDetector(
                onTap: () {
                  muslimAiDialogForChats(context);
                },
                child: Icon(
                  Icons.info_outline,
                  color: Colors.grey,
                  size: 20.sp,
                ),
              ),
            ],
          ),

          // Center: Title
          Expanded(
            child: Center(
              child: Text(
                'kalam_ai'.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'SF Pro',
                ),
              ),
            ),
          ),

          Obx(() => Container(
                alignment: Alignment.center,
                child: Text(
                  AppConfig.kSubscriptionEnabled ? controller.planText : 'free'.tr,
                  style: TextStyle(
                    color: const Color(0xFFFFB800),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  // ============================================================================
  // CHAT LIST
  // ============================================================================

  Widget _buildChatList(ChatController controller) {
    return Obx(() {
      return ListView.builder(
        controller: controller.scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        itemCount:
            controller.messages.length + (controller.isSending.value ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == controller.messages.length &&
              controller.isSending.value) {
            return _buildTypingIndicator();
          }
          final message = controller.messages[index];
          return _buildMessageBubble(message, controller);
        },
      );
    });
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAIAvatar(),
          SizedBox(width: 8.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
                bottomLeft: Radius.circular(4.r),
                bottomRight: Radius.circular(16.r),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dot(delay: 0),
                SizedBox(width: 4.w),
                _dot(delay: 200),
                SizedBox(width: 4.w),
                _dot(delay: 400),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot({required int delay}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1.0),
      duration: Duration(milliseconds: 600 + delay),
      builder: (_, val, __) => Opacity(
        opacity: val,
        child: Container(
          width: 7.w,
          height: 7.w,
          decoration: const BoxDecoration(
            color: Color(0xFF9E9E9E),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // MESSAGE BUBBLE
  // ============================================================================

  Widget _buildMessageBubble(ChatMessage message, ChatController controller) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) _buildAIAvatar(),
          if (!message.isUser) SizedBox(width: 8.w),
          if (message.isUser)
            Flexible(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(child: _buildUserMessage(message)),
                  SizedBox(width: 8.w),
                  _buildUserAvatar(),
                ],
              ),
            )
          else
            Expanded(
              child: _buildAIMessage(message, controller),
            ),
        ],
      ),
    );
  }

  // ============================================================================
  // USER MESSAGE
  // ============================================================================

  Widget _buildUserMessage(ChatMessage message) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.primaryGold,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16.r),
          topRight: Radius.circular(16.r),
          bottomLeft: Radius.circular(16.r),
          bottomRight: Radius.circular(4.r),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              message.text,
              style: TextStyle(
                color: AppColors.black,
                fontSize: 13.sp,
                fontWeight: FontWeight.w400,
                fontFamily: 'SF Pro',
                height: 1.3,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Icon(
            !message.isSent
                ? Icons.access_time
                : message.isDelivered
                    ? Icons.done_all
                    : Icons.done,
            size: 14.sp,
            color: AppColors.black,
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // AI MESSAGE
  // ============================================================================

  Widget _buildAIMessage(ChatMessage message, ChatController controller) {
    final isError = message.isError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Qalam AI label
        Padding(
          padding: EdgeInsets.only(left: 2.w, bottom: 4.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isError)
                Padding(
                  padding: EdgeInsets.only(right: 4.w),
                  child: Icon(Icons.warning_amber_rounded,
                      color: Colors.orange, size: 13.sp),
                ),
              Text(
                'kalam_ai'.tr,
                style: TextStyle(
                  color: isError ? Colors.orange : const Color(0xFFCCA766),
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'SF Pro',
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: isError ? const Color(0xFF2A1A1A) : const Color(0xFF2A2A2A),
            border: isError
                ? Border.all(
                    color: Colors.orange.withValues(alpha: 0.4), width: 1)
                : null,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16.r),
              topRight: Radius.circular(16.r),
              bottomLeft: Radius.circular(4.r),
              bottomRight: Radius.circular(16.r),
            ),
          ),
          child: Text(
            message.text,
            style: TextStyle(
              color: isError ? Colors.orange.shade200 : Colors.white,
              fontSize: 13.sp,
              fontWeight: FontWeight.w400,
              fontFamily: 'SF Pro',
              height: 1.3,
            ),
          ),
        ),
        if (!isError) ...[
          SizedBox(height: 8.h),
          _buildMessageActions(message, controller),
        ],
      ],
    );
  }

  // ============================================================================
  // MESSAGE ACTIONS (ONLY COPY BUTTON)
  // ============================================================================

  Widget _buildMessageActions(ChatMessage message, ChatController controller) {
    return InkWell(
      onTap: () => controller.copyMessage(message.text),
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        padding: EdgeInsets.all(6.r),
        child: Icon(
          Icons.content_copy,
          color: const Color(0xFF6B6B6B),
          size: 18.sp,
        ),
      ),
    );
  }

  // ============================================================================
  // AI AVATAR (LOCAL ASSET - Quranity Logo)
  // ============================================================================

  Widget _buildAIAvatar() {
    return Container(
      width: 32.w,
      height: 32.w,
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/background/logo-quranity.png',
          fit: BoxFit.fill,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: const Color(0xFF2A2A2A),
              child: Icon(
                Icons.mosque,
                color: AppColors.primaryGold,
                size: 20.sp,
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================================
  // USER AVATAR
  // ============================================================================

  Widget _buildUserAvatar() {
    final controller = Get.find<ChatController>();
    return Obx(() {
      final avatarUrl = controller.userAvatarUrl.value;
      if (avatarUrl.isNotEmpty) {
        return Container(
          width: 32.w,
          height: 32.w,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: CachedNetworkImage(
              imageUrl: avatarUrl,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) {
                return Container(
                  color: const Color(0xFF2A2A2A),
                  child: Icon(
                    Icons.person,
                    color: const Color(0xFF9E9E9E),
                    size: 18.sp,
                  ),
                );
              },
            ),
          ),
        );
      }
      return Container(
        width: 32.w,
        height: 32.w,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.person,
          color: const Color(0xFF9E9E9E),
          size: 18.sp,
        ),
      );
    });
  }

  // ============================================================================
  // MESSAGE INPUT
  // ============================================================================

  Widget _buildMessageInput(ChatController controller) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: const Color(0xFF3A3A3A),
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: TextField(
                controller: controller.messageController,
                focusNode: controller.messageFocusNode,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  fontFamily: 'SF Pro',
                ),
                decoration: InputDecoration(
                  hintText: 'type_your_question'.tr,
                  hintStyle: TextStyle(
                    color: const Color(0xFF6B6B6B),
                    fontSize: 14.sp,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                ),
                maxLines: 3,
                minLines: 1,
                textInputAction: TextInputAction.newline,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Obx(() {
            return InkWell(
              onTap: controller.isSending.value ? null : controller.sendMessage,
              borderRadius: BorderRadius.circular(24.r),
              child: Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: controller.isSending.value
                        ? [
                            const Color(0xFF6B6B6B),
                            const Color(0xFF6B6B6B),
                          ]
                        : [
                            AppColors.primaryGoldDark,
                            AppColors.primaryGoldLight,
                          ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.send,
                  color: AppColors.black,
                  size: 20.sp,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
