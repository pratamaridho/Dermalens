// lib/widgets/face_diagram_widget.dart
//
// Diagram wajah modern yang menampilkan tingkat keparahan tiap zona hasil
// perhitungan GAGS. Menampilkan detail lesi dominan dan jumlah lesi per zona.

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';
import 'package:mobileapp_skripsi/core/services/gags_calculator.dart';
import 'package:mobileapp_skripsi/core/theme.dart';

class FaceDiagramWidget extends StatefulWidget {
  final GagsResult hasilGags;

  const FaceDiagramWidget({super.key, required this.hasilGags});

  @override
  State<FaceDiagramWidget> createState() => _FaceDiagramWidgetState();
}

class _FaceDiagramWidgetState extends State<FaceDiagramWidget> {
  FaceZone? _selectedZone;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── DIAGRAM WAJAH ──
        SizedBox(
          width: 240.w,
          height: 290.w,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Bentuk dasar wajah — outline modern
              CustomPaint(
                size: Size(200.w, 270.w),
                painter: _FaceOutlinePainter(),
              ),

              // Titik Dahi
              Positioned(
                top: 18.w,
                child: _buildZoneDot(FaceZone.dahi),
              ),

              // Titik Pipi Kiri (dari perspektif orang yg melihat = kanan layar)
              Positioned(
                right: 14.w,
                top: 108.w,
                child: _buildZoneDot(FaceZone.pipiKiri),
              ),

              // Titik Pipi Kanan (dari perspektif orang yg melihat = kiri layar)
              Positioned(
                left: 14.w,
                top: 108.w,
                child: _buildZoneDot(FaceZone.pipiKanan),
              ),

              // Titik Hidung
              Positioned(
                top: 118.w,
                child: _buildZoneDot(FaceZone.hidung),
              ),

              // Titik Dagu
              Positioned(
                bottom: 10.w,
                child: _buildZoneDot(FaceZone.dagu),
              ),
            ],
          ),
        ),

        // ── DETAIL ZONA YANG DIPILIH ──
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          transitionBuilder: (child, animation) => SizeTransition(
            sizeFactor: CurvedAnimation(
                parent: animation, curve: Curves.easeOutCubic),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: _selectedZone != null
              ? _buildZoneDetail(_selectedZone!)
              : _buildTapHint(),
        ),

        SizedBox(height: 14.h),

        // ── LEGENDA ──
        _buildLegenda(),
      ],
    );
  }

  // ── DOT ZONA ──
  Widget _buildZoneDot(FaceZone zona) {
    final hasilZona = widget.hasilGags.perZona[zona];
    final grade = hasilZona?.grade ?? 0;
    final isSelected = _selectedZone == zona;
    final color = _colorFromGrade(grade);

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedZone = _selectedZone == zona ? null : zona;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        padding: EdgeInsets.all(isSelected ? 3.w : 0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: color, width: 2.5)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: isSelected ? 42.w : 36.w,
              height: isSelected ? 42.w : 36.w,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: isSelected ? 0.55 : 0.30),
                    blurRadius: isSelected ? 14 : 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  grade.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: isSelected ? 15.sp : 13.sp,
                  ),
                ),
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              zona.label,
              style: TextStyle(
                fontSize: 8.5.sp,
                color: isSelected ? color : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HINT KETUK ──
  Widget _buildTapHint() {
    return Container(
      key: const ValueKey('hint'),
      margin: EdgeInsets.only(top: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.touch_app_rounded, size: 14.sp, color: AppColors.textMuted),
          SizedBox(width: 6.w),
          Text(
            'Ketuk zona untuk melihat detail',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ── DETAIL ZONA YANG DIPILIH ──
  Widget _buildZoneDetail(FaceZone zona) {
    final hasilZona = widget.hasilGags.perZona[zona];
    if (hasilZona == null) return const SizedBox.shrink();

    final grade = hasilZona.grade;
    final color = _colorFromGrade(grade);
    final kategori = _kategoriDariGrade(grade);

    return Container(
      key: ValueKey(zona),
      margin: EdgeInsets.only(top: 10.h),
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header zona
          Row(
            children: [
              Container(
                width: 28.w,
                height: 28.w,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    grade.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    zona.label,
                    style: AppTypography.heading3,
                  ),
                  Text(
                    'Grade $grade · $kategori',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _selectedZone = null),
                child: Icon(Icons.close_rounded,
                    size: 16.sp, color: AppColors.textMuted),
              ),
            ],
          ),

          if (hasilZona.jumlahLesi > 0) ...[
            SizedBox(height: 10.h),
            Divider(color: color.withValues(alpha: 0.15), height: 1),
            SizedBox(height: 10.h),

            // Info lesi
            Row(
              children: [
                _infoChip(
                  icon: Icons.bug_report_rounded,
                  label: '${hasilZona.jumlahLesi} lesi terdeteksi',
                  color: color,
                ),
                SizedBox(width: 8.w),
                if (hasilZona.kelasDominan != null)
                  _infoChip(
                    icon: Icons.warning_amber_rounded,
                    label: _kapitalisasi(hasilZona.kelasDominan!),
                    color: color,
                    isPrimary: true,
                  ),
              ],
            ),

            SizedBox(height: 8.h),

            // Skor zona
            Row(
              children: [
                Text(
                  'Skor zona: ',
                  style: AppTypography.bodySmall,
                ),
                Text(
                  '${hasilZona.skorZona}',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                Text(
                  ' (grade $grade × bobot ${hasilZona.localFactor})',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ] else ...[
            SizedBox(height: 8.h),
            Row(
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 14.sp, color: AppColors.success),
                SizedBox(width: 6.w),
                Text(
                  'Tidak ada lesi aktif terdeteksi di zona ini',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoChip({
    required IconData icon,
    required String label,
    required Color color,
    bool isPrimary = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: isPrimary ? color.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: color.withValues(alpha: isPrimary ? 0.25 : 0.20),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5.sp,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ── LEGENDA ──
  Widget _buildLegenda() {
    final items = [
      (0, 'Tidak Ada'),
      (1, 'Sangat Ringan'),
      (2, 'Ringan'),
      (3, 'Sedang'),
      (4, 'Berat'),
    ];

    return Wrap(
      spacing: 10.w,
      runSpacing: 6.h,
      alignment: WrapAlignment.center,
      children: items.map((item) {
        final (grade, label) = item;
        final color = _colorFromGrade(grade);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10.w,
              height: 10.w,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
            SizedBox(width: 4.w),
            Text(
              'G$grade: $label',
              style: TextStyle(
                fontSize: 9.5.sp,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  // ── HELPERS ──
  Color _colorFromGrade(int grade) {
    switch (grade) {
      case 0:
        return const Color(0xFFB0BEC5); // grey muted
      case 1:
        return AppColors.accentMint;    // mint — sangat ringan
      case 2:
        return AppColors.accentOrange;  // oranye — ringan
      case 3:
        return const Color(0xFFE07A00); // oranye tua — sedang
      case 4:
      default:
        return AppColors.error;         // merah — berat
    }
  }

  String _kategoriDariGrade(int grade) {
    switch (grade) {
      case 0: return 'Tidak Ada Lesi';
      case 1: return 'Sangat Ringan';
      case 2: return 'Ringan';
      case 3: return 'Sedang';
      case 4: return 'Berat';
      default: return '-';
    }
  }

  String _kapitalisasi(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');
  }
}

// ── FACE OUTLINE PAINTER ──
/// Menggambar siluet wajah modern dengan CustomPainter.
class _FaceOutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Gradient fill sangat halus
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.backgroundGreen.withValues(alpha: 0.50),
          AppColors.surfaceMuted.withValues(alpha: 0.30),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    // Path wajah oval — lebih realistis dari sekedar circle
    final facePath = Path();
    final cx = w / 2;
    final rx = w * 0.42; // radius x

    facePath.moveTo(cx, h * 0.05); // puncak kepala

    // Sisi kiri dahi → pipi kiri → dagu
    facePath.cubicTo(
      cx - rx * 1.05, h * 0.05,   // kiri atas
      cx - rx * 1.1, h * 0.3,     // pipi kiri melebar
      cx - rx * 0.7, h * 0.72,    // menuju dagu
    );
    // Dagu
    facePath.cubicTo(
      cx - rx * 0.35, h * 0.93,
      cx + rx * 0.35, h * 0.93,
      cx + rx * 0.7, h * 0.72,
    );
    // Sisi kanan pipi → dahi
    facePath.cubicTo(
      cx + rx * 1.1, h * 0.3,
      cx + rx * 1.05, h * 0.05,
      cx, h * 0.05,
    );
    facePath.close();

    canvas.drawPath(facePath, fillPaint);
    canvas.drawPath(facePath, strokePaint);

    // Garis hidung — halus
    final nosePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    final nosePath = Path();
    nosePath.moveTo(cx, h * 0.38);
    nosePath.quadraticBezierTo(cx - w * 0.04, h * 0.52, cx - w * 0.07, h * 0.55);
    nosePath.moveTo(cx, h * 0.38);
    nosePath.quadraticBezierTo(cx + w * 0.04, h * 0.52, cx + w * 0.07, h * 0.55);
    canvas.drawPath(nosePath, nosePaint);

    // Mata — dua elips kecil
    final eyePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - w * 0.16, h * 0.28), width: w * 0.13, height: h * 0.04),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + w * 0.16, h * 0.28), width: w * 0.13, height: h * 0.04),
      eyePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
