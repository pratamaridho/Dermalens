import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:mobileapp_skripsi/providers/monitoring_provider.dart';
import '../core/theme.dart';
import '../models/skin_analysis.dart';
import 'result_page.dart';

class MonitoringPage extends StatefulWidget {
  const MonitoringPage({super.key});

  @override
  State<MonitoringPage> createState() => _MonitoringPageState();
}

class _MonitoringPageState extends State<MonitoringPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MonitoringProvider>().fetchHistory();
    });
  }

  String _formatTanggal(DateTime dateTime) {
    try {
      return DateFormat('EEEE, d MMM yyyy', 'id').format(dateTime);
    } catch (_) {
      return DateFormat('EEEE, d MMM yyyy').format(dateTime);
    }
  }

  String _formatTanggalSingkat(DateTime dateTime) {
    try {
      return DateFormat('d/M', 'id').format(dateTime);
    } catch (_) {
      return DateFormat('d/M').format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<MonitoringProvider>(
        builder: (context, provider, child) {
          // Loading atau belum fetch
          if (provider.state == MonitoringState.loading ||
              provider.state == MonitoringState.initial) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          // Error
          if (provider.state == MonitoringState.error) {
            return _buildErrorState(provider.errorMessage);
          }

          final history = provider.history;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // --- PREMIUM APP BAR ---
              SliverAppBar(
                pinned: true,
                expandedHeight: 120.h,
                backgroundColor: AppColors.surface,
                elevation: 0,
                centerTitle: false,
                automaticallyImplyLeading: false,
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.pin,
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: AppColors.heroGradient,
                    ),
                    padding: EdgeInsets.fromLTRB(20.w, 56.h, 20.w, 16.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            const DermaLensLogo(
                                size: 22, showText: false, darkBackground: true),
                            SizedBox(width: 8.w),
                            Text(
                              'Monitoring Progres',
                              style: TextStyle(
                                fontSize: 20.sp,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Pantau perkembangan kulitmu dari waktu ke waktu',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // --- CONTENT ---
              if (history.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.all(20.w),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // 1. GRAFIK TREN
                      _buildChartSection(history),
                      SizedBox(height: 24.h),

                      // 2. STATISTIK
                      _buildStatsSection(history),
                      SizedBox(height: 24.h),

                      // 3. RIWAYAT
                      Row(
                        children: [
                          Container(
                            width: 4.w,
                            height: 20.h,
                            decoration: BoxDecoration(
                              gradient: AppColors.cardGradient,
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Text('Riwayat Analisis', style: AppTypography.heading2),
                          const Spacer(),
                          Text(
                            '${history.length} scan',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),

                      // History list
                      Container(
                        decoration: AppStyles.elevatedCard(radius: 18.r),
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: history.length,
                          itemBuilder: (context, index) {
                            return Column(
                              children: [
                                _buildHistoryCard(context, history[index]),
                                if (index != history.length - 1)
                                  Divider(
                                    height: 1,
                                    color: AppStyles.borderMuted,
                                    indent: 16.w,
                                    endIndent: 16.w,
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      SizedBox(height: 20.h),
                    ]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  //  CHART SECTION
  // ============================================================
  Widget _buildChartSection(List<SkinAnalysisResult> history) {
    final sortedHistory = history.reversed.toList();

    // Compute Y range
    final scores = sortedHistory.map((e) => e.overallScore.toDouble()).toList();
    final maxScore = scores.reduce((a, b) => a > b ? a : b);
    final minScore = scores.reduce((a, b) => a < b ? a : b);
    double yMax = (maxScore + 5).clamp(0, 100).toDouble();
    double yMin = (minScore - 5).clamp(0, 100).toDouble();

    // Pastikan yMax selalu lebih besar dari yMin agar LineChart tidak error
    if (yMax <= yMin) {
      yMax = (yMin + 10).clamp(0, 100).toDouble();
      if (yMax <= yMin) {
        yMin = (yMax - 10).clamp(0, 100).toDouble();
      }
    }

    return Container(
      decoration: AppStyles.elevatedCard(radius: 20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tren Skor Kulit', style: AppTypography.heading3),
                    SizedBox(height: 2.h),
                    Text(
                      '${sortedHistory.length} data poin',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    gradient: AppColors.mintGradient,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.trending_up_rounded,
                          color: AppColors.primaryDark, size: 14.sp),
                      SizedBox(width: 4.w),
                      Text(
                        'Progres',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Chart
          Padding(
            padding: EdgeInsets.fromLTRB(8.w, 12.h, 16.w, 12.h),
            child: SizedBox(
              height: 180.h,
              child: LineChart(
                LineChartData(
                  minY: yMin,
                  maxY: yMax,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (v) => FlLine(
                      color: AppColors.borderLight,
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32.w,
                        interval: 20,
                        getTitlesWidget: (v, _) => Text(
                          '${v.toInt()}',
                          style: AppTypography.caption,
                        ),
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= sortedHistory.length) {
                            return const SizedBox.shrink();
                          }
                          if (sortedHistory.length > 4 && i % 2 != 0) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: EdgeInsets.only(top: 6.h),
                            child: Text(
                              _formatTanggalSingkat(sortedHistory[i].createdAt),
                              style: AppTypography.caption,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: sortedHistory.asMap().entries.map((e) {
                        return FlSpot(
                            e.key.toDouble(), e.value.overallScore.toDouble());
                      }).toList(),
                      isCurved: true,
                      curveSmoothness: 0.35,
                      color: AppColors.primary,
                      barWidth: 3,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, bar, index) =>
                            FlDotCirclePainter(
                          radius: 4,
                          color: AppColors.primary,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.18),
                            AppColors.primary.withValues(alpha: 0.01),
                          ],
                        ),
                      ),
                    ),
                  ],
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AppColors.primaryDark,
                      getTooltipItems: (spots) => spots
                          .map((s) => LineTooltipItem(
                                'Skor: ${s.y.toInt()}',
                                const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  STATS SECTION
  // ============================================================
  Widget _buildStatsSection(List<SkinAnalysisResult> history) {
    final avg = history.map((e) => e.overallScore).reduce((a, b) => a + b) /
        history.length;
    // Pada skala GAGS, skor terendah = kondisi paling sehat (terbaik)
    final best = history.map((e) => e.overallScore).reduce((a, b) => a < b ? a : b);
    // Skor tertinggi = kondisi paling berat (terburuk)
    final worst = history.map((e) => e.overallScore).reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4.w,
              height: 20.h,
              decoration: BoxDecoration(
                gradient: AppColors.cardGradient,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(width: 10.w),
            Text('Statistik Kulitmu', style: AppTypography.heading2),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                label: 'Rata-rata',
                value: avg.toStringAsFixed(1),
                icon: Icons.analytics_rounded,
                gradient: AppColors.cardGradient,
                iconBg: AppColors.primary.withValues(alpha: 0.12),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _buildStatCard(
                label: 'Total Scan',
                value: '${history.length}x',
                icon: Icons.camera_alt_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F4C81), Color(0xFF1A6EC4)],
                ),
                iconBg: const Color(0xFF1A6EC4).withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                label: 'Terbaik',
                value: '$best',
                icon: Icons.star_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFFB45309), Color(0xFFD97706)],
                ),
                iconBg: const Color(0xFFD97706).withValues(alpha: 0.12),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _buildStatCard(
                label: 'Terburuk',
                value: '$worst',
                icon: Icons.warning_amber_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFFC0392B), Color(0xFFE74C3C)],
                ),
                iconBg: const Color(0xFFE74C3C).withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required LinearGradient gradient,
    required Color iconBg,
  }) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: AppStyles.elevatedCard(radius: 16.r),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: ShaderMask(
              shaderCallback: (rect) => gradient
                  .createShader(Rect.fromLTWH(0, 0, rect.width, rect.height)),
              child: Icon(icon, color: Colors.white, size: 22.sp),
            ),
          ),
          SizedBox(width: 12.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTypography.heading2,
              ),
              Text(label, style: AppTypography.bodySmall),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  HISTORY CARD
  // ============================================================
  Widget _buildHistoryCard(BuildContext context, SkinAnalysisResult item) {
    // Warna border kiri berdasarkan skor
    Color statusColor;
    if (item.overallScore <= 8) {
      statusColor = AppColors.success;
    } else if (item.overallScore <= 18) {
      statusColor = AppColors.accentOrange;
    } else if (item.overallScore <= 26) {
      statusColor = const Color(0xFFE07A00);
    } else {
      statusColor = AppColors.error;
    }

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(18.r),
            bottomRight: Radius.circular(18.r),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_rounded, color: Colors.white, size: 24.sp),
            SizedBox(height: 4.h),
            Text(
              'Hapus',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.r)),
            title: Text('Hapus Riwayat?', style: AppTypography.heading3),
            content:
                const Text('Data ini akan dihapus secara permanen.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Batal',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r)),
                  elevation: 0,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        context.read<MonitoringProvider>().deleteHistory(item.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Riwayat berhasil dihapus.'),
            backgroundColor: AppColors.primaryDark,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          ),
        );
      },
      child: InkWell(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ResultPage(result: item))),
        borderRadius: BorderRadius.circular(18.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          child: Row(
            children: [
              // Left colored border indicator
              Container(
                width: 4.w,
                height: 44.h,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              SizedBox(width: 12.w),

              // Score badge
              Container(
                width: 50.w,
                height: 50.w,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${item.overallScore}',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w900,
                      color: statusColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 14.w),

              // Text info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTanggal(item.createdAt),
                      style: AppTypography.heading3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 3.h),
                    Row(
                      children: [
                        Container(
                          width: 6.w,
                          height: 6.w,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        SizedBox(width: 5.w),
                        Text(item.status, style: AppTypography.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),

              // Arrow
              Container(
                width: 30.w,
                height: 30.w,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(9.r),
                ),
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13.sp,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  EMPTY STATE
  // ============================================================
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(40.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100.w,
              height: 100.w,
              decoration: BoxDecoration(
                gradient: AppColors.mintGradient,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.show_chart_rounded,
                size: 48.sp,
                color: AppColors.primaryDark,
              ),
            ),
            SizedBox(height: 24.h),
            Text('Belum Ada Riwayat Scan', style: AppTypography.heading2),
            SizedBox(height: 8.h),
            Text(
              'Mulai scan wajah pertamamu untuk\nmelihat perkembangan kulitmu di sini.',
              style: AppTypography.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String? message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded,
                size: 48.sp, color: AppColors.error),
            SizedBox(height: 16.h),
            Text('Terjadi Kesalahan', style: AppTypography.heading3),
            SizedBox(height: 8.h),
            Text(message ?? 'Silakan coba lagi.',
                style: AppTypography.bodyMedium, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}