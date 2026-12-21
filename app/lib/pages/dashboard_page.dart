import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:mobileapp_skripsi/providers/user_provider.dart';
import 'package:mobileapp_skripsi/widgets/gags_education_sheet.dart';

// --- IMPORTS PAGES ---
import 'package:mobileapp_skripsi/features/scan/presentation/pages/multi_zone_scan_page.dart';
import 'package:mobileapp_skripsi/pages/monitoring_page.dart';
import 'package:mobileapp_skripsi/pages/notification_page.dart';

// --- IMPORTS PROVIDERS ---
import 'package:mobileapp_skripsi/providers/monitoring_provider.dart';
import 'package:mobileapp_skripsi/providers/routine_provider.dart';
import 'package:mobileapp_skripsi/providers/navigation_provider.dart';

// --- IMPORTS CORE & WIDGETS ---
import 'package:mobileapp_skripsi/core/theme.dart';
import 'package:mobileapp_skripsi/core/constants.dart';
import 'package:mobileapp_skripsi/widgets/routine_card.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const DashboardDrawer(),
      body: IndexedStack(
        index: navProvider.selectedIndex == 1 ? 0 : navProvider.selectedIndex,
        children: const [
          HomeContent(),
          HomeContent(),
          MonitoringPage(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context, navProvider),
    );
  }

  Widget _buildBottomNav(BuildContext context, NavigationProvider nav) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                context: context,
                nav: nav,
                index: 0,
                icon: Icons.home_rounded,
                inactiveIcon: Icons.home_outlined,
                label: 'Beranda',
              ),
              // --- CENTER SCAN BUTTON ---
              GestureDetector(
                onTap: () {
                  nav.setTab(1);
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const MultiZoneScanPage()));
                },
                child: Container(
                  width: 62.w,
                  height: 62.w,
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.45),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.document_scanner_rounded,
                          color: Colors.white, size: 22.sp),
                      SizedBox(height: 1.h),
                      Text(
                        'Scan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildNavItem(
                context: context,
                nav: nav,
                index: 2,
                icon: Icons.insights_rounded,
                inactiveIcon: Icons.insights_outlined,
                label: 'Monitoring',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required NavigationProvider nav,
    required int index,
    required IconData icon,
    required IconData inactiveIcon,
    required String label,
  }) {
    final isSelected = nav.selectedIndex == index;
    return GestureDetector(
      onTap: () => nav.setTab(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? icon : inactiveIcon,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
              size: 24.sp,
            ),
            SizedBox(height: 3.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  HOME CONTENT
// ============================================================
class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MonitoringProvider>().fetchHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () async => context.read<MonitoringProvider>().refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header mengelola top padding sendiri (inkl. status bar)
            const HomeHeader(),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 16.h),
                  const SkinSummaryCard(),
                  SizedBox(height: 20.h),
                  const DailyRoutineSection(),
                  SizedBox(height: 20.h),
                  const ArticleHighlightSection(),
                  SizedBox(height: 32.h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  HEADER — Premium & Personal
// ============================================================
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override

  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final String initial =
        user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'D';
    final String displayName = user?.name ?? 'DermaLens User';

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppConstants.defaultPadding,
        MediaQuery.of(context).padding.top + 12.h,
        AppConstants.defaultPadding,
        16.h,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryDark,
            AppColors.primaryMid,
          ],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // --- AVATAR dengan tap ke drawer ---
          GestureDetector(
            onTap: () => Scaffold.of(context).openDrawer(),
            child: Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // --- NAMA SAJA (tanpa greeting siang/malam) ---
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, $displayName',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2.h),
                Text(
                  'Cek kondisi kulitmu hari ini',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: Colors.white.withValues(alpha: 0.70),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),

          // --- NOTIFIKASI SAJA (tanpa logo) ---
          _NotificationButton(),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const NotificationPage())),
      child: Container(
        width: 40.w,
        height: 40.w,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Icon(
          Icons.notifications_none_rounded,
          color: Colors.white,
          size: 20.sp,
        ),
      ),
    );
  }
}

// ============================================================
//  SKIN SUMMARY CARD — Hero Card dengan Gradient
// ============================================================
class SkinSummaryCard extends StatelessWidget {
  const SkinSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MonitoringProvider>(
      builder: (context, provider, _) {
        // Still loading / haven't fetched yet
        if (provider.state == MonitoringState.loading ||
            provider.state == MonitoringState.initial) {
          return _buildShimmerPlaceholder();
        }

        final latest = provider.latestResult;

        // No data yet (empty or error)
        if (latest == null) {
          return _buildEmptyScanCard(context);
        }

        return _buildScanResultCard(context, latest.overallScore, latest.status);
      },
    );
  }

  Widget _buildScanResultCard(BuildContext context, int score, String status) {
    final double scorePercent = score / 100.0;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: AppStyles.heroCard(radius: 20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // TOP ROW
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Skor Kulit',
                    style: AppTypography.bodySmall.copyWith(
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$score',
                        style: TextStyle(
                          fontSize: 42.sp,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.0,
                          letterSpacing: -1.5,
                        ),
                      ),
                      Text(
                        '/100',
                        style: TextStyle(
                          fontSize: 16.sp,
                          color: Colors.white.withValues(alpha: 0.60),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),

              // CIRCULAR PROGRESS
              SizedBox(
                width: 65.w,
                height: 65.w,
                child: CustomPaint(
                  painter: _CircleScorePainter(
                    progress: scorePercent,
                    trackColor: Colors.white.withValues(alpha: 0.15),
                    progressColor: const Color(0xFF74C69D),
                    strokeWidth: 6,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.face_retouching_natural,
                      color: Colors.white.withValues(alpha: 0.85),
                      size: 26.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 20.h),
          Divider(color: Colors.white.withValues(alpha: 0.15), height: 1),
          SizedBox(height: 16.h),

          // BOTTOM ROW — Scan CTA
          Row(
            children: [
              Expanded(
                child: Text(
                  'Scan terakhir — lakukan scan rutin untuk hasil terbaik',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.white.withValues(alpha: 0.70),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const MultiZoneScanPage())),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 9.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.document_scanner_rounded,
                          color: AppColors.primary, size: 14.sp),
                      SizedBox(width: 5.w),
                      Text(
                        'Scan',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyScanCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: AppStyles.heroCard(radius: 20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(Icons.face_retouching_natural,
                    color: Colors.white, size: 22.sp),
              ),
              SizedBox(width: 12.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Belum Ada Scan',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Mulai analisis kulit pertamamu',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 16.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
                elevation: 0,
              ),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MultiZoneScanPage())),
              icon: Icon(Icons.document_scanner_rounded, size: 18.sp),
              label: Text(
                'Scan Wajah Sekarang',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerPlaceholder() {
    return Container(
      width: double.infinity,
      height: 200.h,
      decoration: AppStyles.heroCard(radius: 24.r),
      child: const Center(
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      ),
    );
  }
}

/// Custom circular arc painter untuk skor kulit
class _CircleScorePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  const _CircleScorePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    // Progress
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircleScorePainter old) =>
      old.progress != progress;
}

// ============================================================
//  DAILY ROUTINE SECTION — Gamifikasi
// ============================================================
class DailyRoutineSection extends StatelessWidget {
  const DailyRoutineSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RoutineProvider>(
      builder: (context, provider, _) {
        final routines = provider.routines;
        final totalOriginal = provider.totalRoutines;
        final doneCount = totalOriginal - routines.length;
        final progressPercent =
            totalOriginal > 0 ? doneCount / totalOriginal : 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rutinitas Pagi', style: AppTypography.heading2),
                    SizedBox(height: 2.h),
                    Text(
                      '$doneCount dari $totalOriginal selesai',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.primaryMid,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    gradient: AppColors.mintGradient,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    '${(progressPercent * 100).round()}%',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 10.h),

            // Progress bar
            if (totalOriginal > 0) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progressPercent),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 6.h,
                    backgroundColor: AppColors.borderLight,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
            ],

            // List
            if (routines.isEmpty)
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  gradient: AppColors.mintGradient,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 28.sp),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rutinitas Selesai!',
                            style: AppTypography.heading3.copyWith(
                              color: AppColors.primaryDark,
                            ),
                          ),
                          Text(
                            'Kulit sehat dimulai dari konsistensi.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: routines.length,
                itemBuilder: (context, index) => RoutineCard(
                  routine: routines[index],
                  onComplete: () =>
                      provider.removeRoutineById(routines[index].id),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ============================================================
//  ARTICLE / EDUCATION SECTION
// ============================================================
class ArticleHighlightSection extends StatelessWidget {
  const ArticleHighlightSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pusat Edukasi', style: AppTypography.heading2),
        SizedBox(height: 14.h),

        // Main education card
        InkWell(
          onTap: () => showGagsEducationSheet(context),
          borderRadius: BorderRadius.circular(20.r),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: AppColors.borderLight, width: 1),
              boxShadow: AppStyles.subtleShadow,
            ),
            child: Row(
              children: [
                // Icon container dengan gradient
                Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: BoxDecoration(
                    gradient: AppColors.cardGradient,
                    borderRadius: BorderRadius.circular(15.r),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(Icons.menu_book_rounded,
                      color: Colors.white, size: 24.sp),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pahami Kondisi Kulitmu',
                        style: AppTypography.heading3,
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'Cara kerja AI, skor GAGS, dan jenis-jenis jerawat.',
                        style: AppTypography.bodySmall,
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8.w, vertical: 3.h),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundGreen,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              'Edukasi Kulit',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8.w, vertical: 3.h),
                            decoration: BoxDecoration(
                              color: AppColors.accentOrange.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              'GAGS Score',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  width: 32.w,
                  height: 32.w,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(Icons.arrow_forward_ios_rounded,
                      color: AppColors.textMuted, size: 14.sp),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  DRAWER — DermaLens Branded
// ============================================================
class DashboardDrawer extends StatelessWidget {
  const DashboardDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProv, _) {
        final user = userProv.user;

        return Drawer(
          backgroundColor: AppColors.surface,
          child: Column(
            children: [
              // --- HEADER DRAWER ---
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(24.w, 56.h, 24.w, 28.h),
                decoration: const BoxDecoration(
                  gradient: AppColors.heroGradient,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo DermaLens
                    const DermaLensLogo(
                      size: 34,
                      showText: true,
                      darkBackground: true,
                    ),
                    SizedBox(height: 24.h),

                    // Avatar lingkaran
                    Container(
                      width: 60.w,
                      height: 60.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.40),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          user?.name.isNotEmpty == true
                              ? user!.name[0].toUpperCase()
                              : 'D',
                          style: TextStyle(
                            fontSize: 24.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      user?.name ?? 'DermaLens User',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 10.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'Tipe Kulit: ${user?.skinType ?? 'Belum Scan'}',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.white.withValues(alpha: 0.90),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // --- MENU ITEMS ---
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  children: [
                    _buildDrawerItem(
                      icon: Icons.person_outline_rounded,
                      title: 'Profil Saya',
                      subtitle: 'Edit data & preferensi',
                      onTap: () => Navigator.pushNamed(context, '/edit-profile'),
                    ),
                    _buildDrawerItem(
                      icon: Icons.history_rounded,
                      title: 'Riwayat Scan',
                      subtitle: 'Lihat semua hasil analisis',
                      onTap: () => Navigator.pushNamed(context, '/history'),
                    ),
                    _buildDrawerItem(
                      icon: Icons.settings_suggest_outlined,
                      title: 'Pengaturan',
                      subtitle: 'Notifikasi & preferensi app',
                      onTap: () {},
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: 20.w, vertical: 8.h),
                      child: Divider(color: AppColors.borderLight),
                    ),
                    _buildDrawerItem(
                      icon: Icons.info_outline_rounded,
                      title: 'Tentang DermaLens',
                      subtitle: 'Versi 1.0.0 · AI Skin Analysis',
                      onTap: () {},
                    ),
                  ],
                ),
              ),

              // --- BOTTOM BRAND TAG ---
              Padding(
                padding: EdgeInsets.all(20.w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const DermaLensLogo(size: 18, showText: true),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 4.h),
      leading: Container(
        width: 40.w,
        height: 40.w,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(11.r),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20.sp),
      ),
      title: Text(
        title,
        style: AppTypography.heading3,
      ),
      subtitle: Text(
        subtitle,
        style: AppTypography.bodySmall,
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14.sp,
        color: AppColors.textMuted,
      ),
      onTap: onTap,
    );
  }
}