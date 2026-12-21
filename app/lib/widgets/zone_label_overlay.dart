// lib/widgets/zone_label_overlay.dart
//
// Label mengambang yang menunjukkan zona wajah mana yang sedang dipindai
// beserta instruksi singkatnya, dan progres langkah ke berapa dari lima
// zona pada Multi-Zone Scan.

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';
import 'package:mobileapp_skripsi/core/theme.dart';

class ZoneLabelOverlay extends StatelessWidget {
  final FaceZone zona;
  final int langkahKe; // 1-based
  final int totalLangkah;

  const ZoneLabelOverlay({
    super.key,
    required this.zona,
    required this.langkahKe,
    required this.totalLangkah,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Langkah $langkahKe dari $totalLangkah — ${zona.label}',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            zona.instruksi,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12.sp),
          ),
          SizedBox(height: 8.h),
          _buildIndikatorLangkah(),
        ],
      ),
    );
  }

  Widget _buildIndikatorLangkah() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(totalLangkah, (index) {
        final selesai = index < langkahKe;
        return Container(
          margin: EdgeInsets.symmetric(horizontal: 3.w),
          width: 8.w,
          height: 8.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selesai ? AppColors.secondary : Colors.white30,
          ),
        );
      }),
    );
  }
}
