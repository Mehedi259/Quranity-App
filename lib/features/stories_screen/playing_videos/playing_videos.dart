import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'info_dialog_for_stories.dart';
import 'playing_videos_controller.dart';

class PlayingVideos extends GetView<PlayingVideosController> {
  const PlayingVideos({super.key});

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        final isLandscape = orientation == Orientation.landscape;
        final size = MediaQuery.of(context).size;

        // Portrait: 16:9 player box. Landscape: full screen height for player.
        final double playerHeight =
            isLandscape ? size.height : size.width * 9 / 16;

        return Scaffold(
          backgroundColor: Colors.black,
          extendBodyBehindAppBar: true,
          body: isLandscape
              // ── LANDSCAPE: player fills entire screen, no details ──
              ? Obx(() => SizedBox.expand(
                    child: !controller.hasVideoStarted.value
                        ? _buildThumbnailWithPlayButton(playerHeight, context)
                        : _buildVideoPlayerWidget(playerHeight, context),
                  ))
              // ── PORTRAIT: player (16:9) + scrollable details ──
              : Column(
                  children: [
                    Obx(() {
                      return Container(
                        height: playerHeight,
                        width: double.infinity,
                        color: Colors.black,
                        child: !controller.hasVideoStarted.value
                            ? _buildThumbnailWithPlayButton(
                                playerHeight, context)
                            : _buildVideoPlayerWidget(playerHeight, context),
                      );
                    }),
                    Expanded(
                      child: Container(
                        color: const Color(0xFF0C0C0C),
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 16),
                              _buildVideoInfo(context),
                              const SizedBox(height: 16),
                              _buildDescription(),
                              const SizedBox(height: 20),
                              _buildContinueWatching(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  // ── Thumbnail mode ────────────────────────────────────────────────────────
  Widget _buildThumbnailWithPlayButton(double height, BuildContext context) {
    return GestureDetector(
      onTap: controller.startVideo,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Obx(() {
            final url = controller.currentVideo.value.thumbnailUrl;
            if (url.isEmpty)
              return Container(height: height, color: Colors.black);
            return CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              width: double.infinity,
              height: height,
              errorWidget: (_, __, ___) =>
                  Container(height: height, color: const Color(0xFF111111)),
            );
          }),
          Container(height: height, color: Colors.black38),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            child: _buildBackButton(),
          ),
          // Error state
          Obx(() {
            if (controller.hasError.value) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.white54, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    controller.errorMsg.value.tr,
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            }
            if (controller.isVideoLoading.value) {
              return const CircularProgressIndicator(
                  color: AppColors.primaryGold);
            }
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.primaryGold,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.black, size: 40),
            );
          }),
        ],
      ),
    );
  }

  // ── Video player ──────────────────────────────────────────────────────────
  Widget _buildVideoPlayerWidget(double height, BuildContext context) {
    return Obx(() => SizedBox(
          width: double.infinity,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              // Video frame — FIX: ClipRect + FittedBox prevents portrait/rotated overflow
              if (controller.isInitialized.value && controller.videoController != null)
                ClipRect(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: controller.videoController!.value.size.width,
                      height: controller.videoController!.value.size.height,
                      child: VideoPlayer(controller.videoController!),
                    ),
                  ),
                ),

              // Buffering / loading spinner
              if (controller.isBuffering.value ||
                  !controller.isInitialized.value)
                const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primaryGold),
                ),

              // Error overlay
              if (controller.hasError.value)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.white54, size: 40),
                      const SizedBox(height: 8),
                      Text(
                        controller.errorMsg.value.tr,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

              // Always keep a tap surface so controls can be restored on iOS.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: controller.toggleControls,
                  child: const SizedBox.expand(),
                ),
              ),

              // Controls overlay
              if (controller.showControls.value)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: controller.toggleControls,
                    child: Container(
                      color: Colors.black45,
                      child: Stack(
                        children: [
                          Positioned(
                            top: MediaQuery.of(context).padding.top + 5,
                            left: 16,
                            child: _buildBackButton(),
                          ),
                          Center(
                            child: GestureDetector(
                              onTap: controller.playPause,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: const BoxDecoration(
                                    color: Colors.black26,
                                    shape: BoxShape.circle),
                                child: Icon(
                                  controller.isPlaying.value
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 55,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: _buildBottomControls(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ), // Stack
        ));
  }

  Widget _buildBackButton() {
    return GestureDetector(
      onTap: () => Get.back(),
      child: Container(
        width: 36,
        height: 36,
        decoration:
            const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
        child:
            const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
      ),
    );
  }

  // ── Bottom controls with FIXED seek ──────────────────────────────────────
  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Obx(() {
        final dur =
            controller.duration.value > 0 ? controller.duration.value : 1.0;
        final pos = controller.isSeeking.value
            ? controller.seekDragValue.value.clamp(0.0, dur)
            : controller.currentPosition.value.clamp(0.0, dur);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SliderTheme(
              data: SliderThemeData(
                padding: const EdgeInsets.only(bottom: 5),
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: AppColors.primaryGold,
                inactiveTrackColor: Colors.transparent, // Transparent so background buffered track is visible
                thumbColor: Colors.white,
                overlayColor: AppColors.primaryGold.withValues(alpha: 0.25),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Buffered track (YouTube style buffering visualization)
                  Padding(
                    padding: const EdgeInsets.only(left: 2, right: 2, bottom: 5),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: SizedBox(
                        height: 3,
                        child: LinearProgressIndicator(
                          value: dur > 0
                              ? (controller.bufferedPosition.value / dur).clamp(0.0, 1.0)
                              : 0.0,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white30),
                        ),
                      ),
                    ),
                  ),
                  // Played progress slider
                  Slider(
                    value: pos,
                    min: 0.0,
                    max: dur,
                    onChangeStart: controller.onSeekStart,
                    onChanged: controller.onSeekChanged,
                    onChangeEnd: controller.onSeekEnd,
                  ),
                ],
              ),
            ),
            Row(
              children: [
                _controlIcon(
                  controller.isPlaying.value ? Icons.pause : Icons.play_arrow,
                  controller.playPause,
                ),
                const SizedBox(width: 15),
                _controlIcon(Icons.replay_10, controller.skipBackward),
                const SizedBox(width: 15),
                _controlIcon(Icons.forward_10, controller.skipForward),
                const SizedBox(width: 15),
                _controlIcon(
                  controller.isMuted.value ? Icons.volume_off : Icons.volume_up,
                  controller.toggleMute,
                ),
                const Spacer(),
                _buildTimeText(),
                const SizedBox(width: 15),
                _controlIcon(Icons.fullscreen, controller.toggleFullScreen),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _buildTimeText() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '${controller.formatDuration(controller.currentPosition.value)} / ${controller.formatDuration(controller.duration.value)}',
        style: const TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _controlIcon(IconData icon, VoidCallback action) {
    return GestureDetector(
      onTap: action,
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }

  // ── Video info — FIX: title overflow ─────────────────────────────────────
  Widget _buildVideoInfo(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Obx(() {
        final video = controller.currentVideo.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FIX: Row with Expanded so title never overflows
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    video.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: video.channelLogo.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: video.channelLogo,
                          width: 32,
                          height: 32,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Image.asset(
                            'assets/background/logo-quranity.png',
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.account_circle,
                              color: AppColors.primaryGold,
                              size: 32,
                            ),
                          ),
                        )
                      : Image.asset(
                          'assets/background/logo-quranity.png',
                          width: 32,
                          height: 32,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.account_circle,
                            color: AppColors.primaryGold,
                            size: 32,
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        video.channelName,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(width: 3),
                      GestureDetector(
                        onTap: () => muslimAiDialogForStories(context),
                        child: const Padding(
                          padding: EdgeInsets.all(3),
                          child: Icon(Icons.info_outline,
                              color: Colors.grey, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.white12, thickness: 1),
          ],
        );
      }),
    );
  }

  // ── Description ───────────────────────────────────────────────────────────
  Widget _buildDescription() {
    return Obx(() {
      final desc = controller.currentVideo.value.description;
      if (desc.isEmpty) return const SizedBox.shrink();

      final isExpanded = controller.isDescriptionExpanded.value;
      final canToggle = desc.trim().length > 140;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(12),
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${'description'.tr} :',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  desc,
                  maxLines: isExpanded ? null : 3,
                  overflow:
                      isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                if (canToggle) ...[
                  const SizedBox(height: 4),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: controller.toggleDescriptionExpanded,
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 2, vertical: 4),
                        child: Text(
                          isExpanded ? 'see_less'.tr : 'see_more'.tr,
                          style: const TextStyle(
                            color: AppColors.primaryGold,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    });
  }

  // ── Continue Watching — from API ──────────────────────────────────────────
  Widget _buildContinueWatching() {
    return Obx(() {
      if (controller.continueWatching.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'more_parts_label'.tr,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.continueWatching.length,
            itemBuilder: (context, index) {
              final video = controller.continueWatching[index];
              final isCurrent = video.id == controller.currentVideo.value.id;
              return GestureDetector(
                onTap: () => controller.changeVideo(video),
                child: Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? AppColors.primaryGold.withValues(alpha: 0.1)
                        : const Color(0xFF1C1C1E),
                    borderRadius: BorderRadius.circular(12),
                    border: isCurrent
                        ? Border.all(
                            color: AppColors.primaryGold.withValues(alpha: 0.4))
                        : null,
                  ),
                  child: Row(
                    children: [
                      // Thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: video.thumbnailUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: video.thumbnailUrl,
                                width: 110,
                                height: 65,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Container(
                                  width: 110,
                                  height: 65,
                                  color: const Color(0xFF2A2A2A),
                                  child: const Icon(Icons.movie_outlined,
                                      color: Colors.white24, size: 28),
                                ),
                              )
                            : Container(
                                width: 110,
                                height: 65,
                                color: const Color(0xFF2A2A2A),
                                child: const Icon(Icons.movie_outlined,
                                    color: Colors.white24, size: 28),
                              ),
                      ),
                      const SizedBox(width: 12),
                      // FIX: title overflow
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              video.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isCurrent
                                    ? AppColors.primaryGold
                                    : Colors.white,
                                fontSize: 13,
                                fontWeight: isCurrent
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(height: 4),
                              Text(
                                'now_playing_label'.tr,
                                style: const TextStyle(
                                    color: AppColors.primaryGold,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );
    });
  }
}
