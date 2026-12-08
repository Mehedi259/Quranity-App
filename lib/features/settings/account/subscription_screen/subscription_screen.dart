
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:quranity/widgets/reusable_gradient.dart';
import 'subscription_controller.dart';

// ─────────────────────────────────────────────
// Design Constants
// ─────────────────────────────────────────────
const _kGold = Color(0xFFCCA766);
const _kGoldBorder = Color(0xFFCCA766);
const _kCardBg = Color(0xFF111111);
const _kTagBg = Color(0xFF2C1E00);
const _kGreen = Color(0xFF4CAF50);
const _kYearlyBg = Color(0xFF0A150A);
const _kGray = Color(0xFFA0A0A0);
const _kRadius = 16.0;

// ─────────────────────────────────────────────
// Subscription Screen
// ─────────────────────────────────────────────
class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SubscriptionController>();

    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        useRadialGradient: true,
        child: SafeArea(
          child: Column(
            children: [
              _AppBar(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
                  child: Obx(() {
                    final activePlan = controller.currentPlan.value;
                    return Column(
                      children: [
                        _AlwaysFreeSection(),
                        SizedBox(height: 12.h),
                        _BasicCard(
                          isCurrent: activePlan == PlanType.basic,
                          controller: controller,
                        ),
                        SizedBox(height: 12.h),
                        _MonthlyCard(
                          isCurrent: activePlan == PlanType.monthly,
                          controller: controller,
                        ),
                        SizedBox(height: 12.h),
                        _WeeklyCard(
                          isCurrent: activePlan == PlanType.weekly,
                          controller: controller,
                        ),
                        SizedBox(height: 12.h),
                        _YearlyCard(
                          isCurrent: activePlan == PlanType.yearly,
                          controller: controller,
                        ),
                        SizedBox(height: 20.h),
                        _BottomSection(controller: controller),
                        SizedBox(height: 28.h),
                      ],
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// App Bar
// ─────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: Get.back,
              child: Container(
                width: 36.w,
                height: 36.h,
                decoration: const BoxDecoration(
                  color: Color(0xFF1E1E1E),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chevron_left_rounded,
                  color: Colors.white,
                  size: 22.sp,
                ),
              ),
            ),
          ),
          Text(
            'Subscription',
            style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              fontFamily: 'SF Pro',
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Always Free Essentials Section
// ─────────────────────────────────────────────
class _AlwaysFreeSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0D),
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kGoldBorder, width: 1.2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_kRadius),
        child: Stack(
          children: [
            // Subtle gold dot pattern overlay
            Positioned.fill(
              child: CustomPaint(painter: _GoldDotPatternPainter()),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              child: Column(
                children: [
                  Text(
                    'ALWAYS FREE ESSENTIALS',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w800,
                      color: _kGold,
                      letterSpacing: 1.5,
                      fontFamily: 'SF Pro',
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'These essentials will always be free.',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withValues(alpha: 0.85),
                      fontFamily: 'SF Pro',
                    ),
                  ),
                  SizedBox(height: 16.h),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _EssentialItem(
                            icon: Icons.menu_book_outlined,
                            label: "Qur'an",
                          ),
                        ),
                        _VerticalDivider(),
                        Expanded(
                          child: _EssentialItem(
                            icon: Icons.description_outlined,
                            label: 'Hadith Books',
                          ),
                        ),
                        _VerticalDivider(),
                        Expanded(
                          child: _EssentialItem(
                            icon: Icons.mosque_outlined,
                            label: 'Prayer Times',
                          ),
                        ),
                      ],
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

class _EssentialItem extends StatelessWidget {
  const _EssentialItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 46.w,
          height: 46.h,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _kGold, width: 1.5),
          ),
          child: Icon(icon, color: _kGold, size: 22.sp),
        ),
        SizedBox(height: 8.h),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'SF Pro',
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          'Always Free',
          style: TextStyle(
            fontSize: 10.sp,
            color: _kGold,
            fontFamily: 'SF Pro',
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      color: _kGold.withValues(alpha: 0.35),
    );
  }
}

// ─────────────────────────────────────────────
// Basic / Free Card
// ─────────────────────────────────────────────
class _BasicCard extends StatelessWidget {
  const _BasicCard({required this.isCurrent, required this.controller});
  final bool isCurrent;
  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return _CardContainer(
      borderColor: _kGoldBorder.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _PlanTag(label: 'BASIC'),
                      if (isCurrent) ...[
                        SizedBox(width: 8.w),
                        _BadgeOutline(
                          label: '★  CURRENT PLAN',
                          filled: true,
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Free',
                    style: TextStyle(
                      fontSize: 36.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontFamily: 'SF Pro',
                      height: 1,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'No subscription required.',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: _kGray,
                      fontFamily: 'SF Pro',
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                width: 44.w,
                height: 44.h,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 22.sp,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureItem("Complete Qur'an"),
                    _FeatureItem('Complete Hadith Books'),
                    _FeatureItem('Prayer Times'),
                    _FeatureItem("Qur'an Recitations"),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureItem('3 AI questions/day'),
                    _FeatureItem('3 Shorts per day'),
                    _FeatureItem('3 Trailers per day'),
                    _FeatureItem('Always ad-free'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Monthly Card
// ─────────────────────────────────────────────
class _MonthlyCard extends StatelessWidget {
  const _MonthlyCard({required this.isCurrent, required this.controller});
  final bool isCurrent;
  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return _CardContainer(
      borderColor: _kGoldBorder,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PlanTag(label: 'MONTHLY'),
              const Spacer(),
              _BadgeOutline(
                label: '★  MOST POPULAR',
                filled: true,
              ),
            ],
          ),
          SizedBox(height: 10.h),
          _PriceRow(amount: '\$5.99', period: '/month'),
          SizedBox(height: 4.h),
          Text(
            'All features included. Cancel anytime.',
            style: TextStyle(
              fontSize: 12.sp,
              color: _kGray,
              fontFamily: 'SF Pro',
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureItem('Unlimited AI (Ask Qalam)'),
                    _FeatureItem('Unlimited Stories & Shorts'),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureItem('All features included'),
                    _FeatureItem('Priority Access to New Features'),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          if (isCurrent)
            _CancelButton(onTap: controller.cancelSubscription)
          else
            _GoldButton(
              label: 'Get Unlimited Monthly',
              onTap: () => controller.subscribeTo(PlanType.monthly),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Weekly Card
// ─────────────────────────────────────────────
class _WeeklyCard extends StatelessWidget {
  const _WeeklyCard({required this.isCurrent, required this.controller});
  final bool isCurrent;
  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return _CardContainer(
      borderColor: _kGoldBorder.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PlanTag(label: 'WEEKLY'),
              const Spacer(),
              _BadgeOutline(label: 'FLEXIBLE PLAN', filled: false),
            ],
          ),
          SizedBox(height: 10.h),
          _PriceRow(amount: '\$2.99', period: '/week'),
          SizedBox(height: 4.h),
          Text(
            'All features included. Cancel anytime.',
            style: TextStyle(
              fontSize: 12.sp,
              color: _kGray,
              fontFamily: 'SF Pro',
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureItem('Unlimited AI (Ask Qalam)'),
                    _FeatureItem('Unlimited Stories & Shorts'),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureItem('All features included'),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          if (isCurrent)
            _CancelButton(onTap: controller.cancelSubscription)
          else
            _OutlineButton(
              label: 'Get Unlimited Weekly',
              onTap: () => controller.subscribeTo(PlanType.weekly),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Yearly / Hajj Special Card
// ─────────────────────────────────────────────
class _YearlyCard extends StatelessWidget {
  const _YearlyCard({required this.isCurrent, required this.controller});
  final bool isCurrent;
  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kYearlyBg,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kGoldBorder, width: 1.5),
      ),
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: HAJJ SPECIAL tag + BEST VALUE badge
          Row(
            children: [
              _HajjSpecialTag(),
              const Spacer(),
              _BadgeOutline(label: 'BEST VALUE', filled: false),
            ],
          ),
          SizedBox(height: 14.h),

          // Content Row: left price info + right features
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: pricing
              Expanded(
                flex: 45,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SAVE 45%',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                        color: _kGreen,
                        letterSpacing: 0.5,
                        fontFamily: 'SF Pro',
                      ),
                    ),
                    SizedBox(height: 4.h),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '\$39.99',
                            style: TextStyle(
                              fontSize: 28.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontFamily: 'SF Pro',
                              height: 1,
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Padding(
                            padding: EdgeInsets.only(bottom: 3.h),
                            child: Text(
                              '/year',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: _kGray,
                                fontFamily: 'SF Pro',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'Only \$3.33/month',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: _kGreen,
                        fontFamily: 'SF Pro',
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Billed annually.\nBest value long-term.',
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: _kGray,
                        height: 1.4,
                        fontFamily: 'SF Pro',
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),

              // Right: 2-column features
              Expanded(
                flex: 55,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _FeatureItem('Unlimited AI (Ask Qalam)'),
                          _FeatureItem('Unlimited Stories & Shorts'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _FeatureItem('All features included'),
                          _FeatureItem('Priority Access to New Features'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 10.h),

          // Most users choose yearly
          Row(
            children: [
              // align with right features column
              SizedBox(
                  width:
                      (MediaQuery.of(context).size.width * 0.45) - 16.w - 6.w),
              Icon(Icons.people_alt_outlined, color: _kGold, size: 14.sp),
              SizedBox(width: 5.w),
              Text(
                'Most users choose yearly',
                style: TextStyle(
                  fontSize: 11.sp,
                  color: _kGold,
                  fontFamily: 'SF Pro',
                ),
              ),
            ],
          ),

          SizedBox(height: 14.h),

          if (isCurrent)
            _CancelButton(onTap: controller.cancelSubscription)
          else
            _GoldButton(
              label: 'Get Yearly Access — Save 45%',
              onTap: () => controller.subscribeTo(PlanType.yearly),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Bottom Section
// ─────────────────────────────────────────────
class _BottomSection extends StatelessWidget {
  const _BottomSection({required this.controller});
  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _TrustItem(icon: Icons.shield_outlined, label: 'Secure payment'),
            _TrustItem(icon: Icons.cancel_outlined, label: 'Cancel anytime'),
            _TrustItem(
                icon: Icons.store_mall_directory_outlined,
                label: 'App Store billing'),
          ],
        ),
        SizedBox(height: 14.h),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: TextStyle(
              fontSize: 10.sp,
              color: _kGray,
              fontFamily: 'SF Pro',
              height: 1.5,
            ),
            children: [
              const TextSpan(text: 'All purchases are subject to our '),
              TextSpan(
                text: 'Terms of Use',
                style: const TextStyle(color: _kGold),
                recognizer: TapGestureRecognizer()
                  ..onTap = () async {
                    final uri = Uri.parse('https://quranity.app/en/terms');
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
              ),
              const TextSpan(text: ' and '),
              TextSpan(
                text: 'Privacy Policy',
                style: const TextStyle(color: _kGold),
                recognizer: TapGestureRecognizer()
                  ..onTap = () async {
                    final uri = Uri.parse('https://quranity.app/en/privacy');
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        SizedBox(height: 8.h),
        GestureDetector(
          onTap: controller.restorePurchases,
          child: Text(
            'Restore Purchases',
            style: TextStyle(
              fontSize: 11.sp,
              color: _kGold,
              decoration: TextDecoration.underline,
              decorationColor: _kGold,
              fontFamily: 'SF Pro',
            ),
          ),
        ),
      ],
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: _kGray, size: 20.sp),
        SizedBox(height: 4.h),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.sp,
            color: _kGray,
            fontFamily: 'SF Pro',
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Shared Micro Widgets
// ─────────────────────────────────────────────

class _CardContainer extends StatelessWidget {
  const _CardContainer({
    required this.child,
    this.borderColor = _kGoldBorder,
    this.borderWidth = 1.0,
    this.backgroundColor = _kCardBg,
  });

  final Widget child;
  final Color borderColor;
  final double borderWidth;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      padding: EdgeInsets.all(16.w),
      child: child,
    );
  }
}

class _PlanTag extends StatelessWidget {
  const _PlanTag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: _kTagBg,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: _kGold.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          color: _kGold,
          letterSpacing: 1.0,
          fontFamily: 'SF Pro',
        ),
      ),
    );
  }
}

class _HajjSpecialTag extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: _kTagBg,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: _kGold.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mosque_outlined, color: _kGold, size: 13.sp),
          SizedBox(width: 5.w),
          Text(
            'HAJJ SPECIAL',
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: _kGold,
              letterSpacing: 1.0,
              fontFamily: 'SF Pro',
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeOutline extends StatelessWidget {
  const _BadgeOutline({required this.label, required this.filled});
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: filled ? _kTagBg : Colors.transparent,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: _kGold, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.sp,
          fontWeight: FontWeight.w700,
          color: _kGold,
          letterSpacing: 0.8,
          fontFamily: 'SF Pro',
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.amount, required this.period});
  final String amount;
  final String period;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          amount,
          style: TextStyle(
            fontSize: 38.sp,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontFamily: 'SF Pro',
            height: 1,
          ),
        ),
        SizedBox(width: 4.w),
        Padding(
          padding: EdgeInsets.only(bottom: 5.h),
          child: Text(
            period,
            style: TextStyle(
              fontSize: 14.sp,
              color: _kGray,
              fontFamily: 'SF Pro',
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 1.h),
            child: Icon(Icons.check, color: _kGold, size: 13.sp),
          ),
          SizedBox(width: 5.w),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.sp,
                color: Colors.white.withValues(alpha: 0.88),
                fontFamily: 'SF Pro',
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 50.h,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFD4A843), Color(0xFFC08020)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(10.r),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            color: Colors.black,
            fontFamily: 'SF Pro',
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 50.h,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: _kGold, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            color: _kGold,
            fontFamily: 'SF Pro',
          ),
        ),
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 50.h,
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: Colors.redAccent.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          'Cancel Subscription',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: Colors.redAccent,
            fontFamily: 'SF Pro',
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Gold Dot Pattern Painter (for essentials bg)
// ─────────────────────────────────────────────
class _GoldDotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC8922A).withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;

    const spacing = 18.0;
    const radius = 1.8;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
