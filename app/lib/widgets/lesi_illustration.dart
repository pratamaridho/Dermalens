// lib/widgets/lesi_illustration.dart
//
// Ilustrasi sederhana (vektor, digambar lewat CustomPainter) untuk keempat
// jenis lesi jerawat aktif yang dikenali model. SENGAJA bukan foto pasien
// asli: foto pada dataset AcneSCU hanya dilisensikan untuk keperluan riset
// dan dokumentasi skripsi, bukan untuk dibundel ke dalam aplikasi publik.
// Ilustrasi ini murni untuk membantu pengguna awam mengenali perbedaan
// visual tiap jenis lesi, bukan referensi diagnosis medis.

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mobileapp_skripsi/core/theme.dart';

enum JenisLesi { komedo, papul, pustul, nodul }

extension _DeskripsiLesi on JenisLesi {
  String get label {
    switch (this) {
      case JenisLesi.komedo:
        return 'Komedo';
      case JenisLesi.papul:
        return 'Papul';
      case JenisLesi.pustul:
        return 'Pustul';
      case JenisLesi.nodul:
        return 'Nodul';
    }
  }

  int get grade {
    switch (this) {
      case JenisLesi.komedo:
        return 1;
      case JenisLesi.papul:
        return 2;
      case JenisLesi.pustul:
        return 3;
      case JenisLesi.nodul:
        return 4;
    }
  }

  String get ciri {
    switch (this) {
      case JenisLesi.komedo:
        return 'Titik kecil, hampir rata dengan kulit, warna gelap atau seperti warna kulit.';
      case JenisLesi.papul:
        return 'Benjolan kecil kemerahan, sedikit terangkat, belum ada nanah.';
      case JenisLesi.pustul:
        return 'Benjolan kemerahan dengan pusat putih/kekuningan berisi nanah.';
      case JenisLesi.nodul:
        return 'Benjolan besar, terasa keras dan nyeri, letaknya lebih dalam di kulit.';
    }
  }
}

/// Baris berisi empat kartu ilustrasi jenis lesi, dipakai di dalam sheet
/// edukasi.
class LesiIllustrationGrid extends StatelessWidget {
  const LesiIllustrationGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: JenisLesi.values
          .map((jenis) => _KartuLesi(jenis: jenis))
          .toList(),
    );
  }
}

class _KartuLesi extends StatelessWidget {
  final JenisLesi jenis;

  const _KartuLesi({required this.jenis});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52.w,
            height: 52.w,
            child: CustomPaint(painter: _LesiPainter(jenis)),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      jenis.label,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 1.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        'Grade ${jenis.grade}',
                        style: TextStyle(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 3.h),
                Text(
                  jenis.ciri,
                  style: TextStyle(fontSize: 11.sp, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Menggambar penampang kulit sederhana (garis dasar) dengan satu bentuk
/// lesi di atasnya, berbeda ukuran/warna per jenis. Bukan ilustrasi medis
/// presisi, hanya bantuan visual untuk memahami perbedaan kasar antar jenis.
class _LesiPainter extends CustomPainter {
  final JenisLesi jenis;

  _LesiPainter(this.jenis);

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = Offset(size.width / 2, size.height * 0.62);

    final kulit = Paint()..color = const Color(0xFFF4D8C4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.35),
        Radius.circular(4),
      ),
      kulit,
    );

    switch (jenis) {
      case JenisLesi.komedo:
        canvas.drawCircle(pusat, size.width * 0.09, Paint()..color = const Color(0xFF6B4A3A));
        break;
      case JenisLesi.papul:
        canvas.drawCircle(
          pusat,
          size.width * 0.16,
          Paint()..color = AppColors.accentOrange.withValues(alpha: 0.85),
        );
        break;
      case JenisLesi.pustul:
        canvas.drawCircle(pusat, size.width * 0.19, Paint()..color = AppColors.error.withValues(alpha: 0.8));
        canvas.drawCircle(pusat, size.width * 0.08, Paint()..color = Colors.white);
        break;
      case JenisLesi.nodul:
        canvas.drawCircle(
          Offset(pusat.dx, pusat.dy - 2),
          size.width * 0.24,
          Paint()..color = const Color(0xFFB03A2E).withValues(alpha: 0.85),
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _LesiPainter oldDelegate) =>
      oldDelegate.jenis != jenis;
}
