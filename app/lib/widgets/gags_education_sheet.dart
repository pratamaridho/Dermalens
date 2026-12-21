// lib/widgets/gags_education_sheet.dart
//
// Bottom sheet edukasi yang dibuka dari ikon info pada Score Card halaman
// hasil. Isinya empat topik yang wajib dipahami pengguna: (1) skor GAGS,
// (2) cara kerja deteksi objek jerawat, (3) alasan pemindaian per zona
// wajah, dan (4) batasan medis aplikasi. Kontennya bersifat edukatif untuk
// pengguna awam, bukan salinan istilah teknis dari skripsi.

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mobileapp_skripsi/core/theme.dart';
import 'package:mobileapp_skripsi/widgets/lesi_illustration.dart';

/// Menampilkan bottom sheet edukasi. Panggil lewat:
/// `showGagsEducationSheet(context)`.
Future<void> showGagsEducationSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const GagsEducationSheet(),
  );
}

class GagsEducationSheet extends StatelessWidget {
  const GagsEducationSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(16.w),
                child: Text(
                  'Tentang Hasil Analisismu',
                  style: AppTypography.heading2.copyWith(color: AppColors.primary),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  children: [
                    _SeksiEdukasi(
                      ikon: Icons.grade_outlined,
                      judul: 'Apa itu skor GAGS?',
                      isiTerbuka: true,
                      paragraf: const [
                        'GAGS (Global Acne Grading System) adalah cara '
                            'menilai tingkat keparahan jerawat yang sudah '
                            'dipakai secara klinis sejak diperkenalkan oleh '
                            'Doshi, Zaheer, dan Stiller pada 1997.',
                        'Skor dihitung dari jenis lesi jerawat paling berat '
                            'di tiap area wajah (dahi, pipi kanan, pipi '
                            'kiri, hidung, dagu), dikalikan bobot area '
                            'tersebut, lalu dijumlahkan.',
                        'Skala di aplikasi ini 0-32, bukan 0-44 seperti '
                            'GAGS standar, karena penilaian hanya mencakup '
                            'wajah (tanpa dada dan punggung atas). Semakin '
                            'tinggi skornya, semakin berat kategori '
                            'keparahannya: Ringan, Sedang, Berat, atau '
                            'Sangat Berat.',
                      ],
                    ),
                    _SeksiEdukasi(
                      ikon: Icons.center_focus_strong_outlined,
                      judul: 'Bagaimana AI mendeteksi jerawat?',
                      paragraf: const [
                        'Aplikasi memakai model AI (YOLOv8) yang dilatih '
                            'mengenali empat jenis lesi jerawat aktif: '
                            'komedo, papul, pustul, dan nodul, langsung '
                            'dari foto wajahmu.',
                        'Proses ini disebut deteksi objek: AI tidak cuma '
                            'bilang "ada jerawat", tapi menandai lokasi dan '
                            'jenis tiap lesi satu per satu pada foto, mirip '
                            'cara kerja AI yang mendeteksi objek pada foto '
                            'umumnya.',
                        'Seluruh proses ini berjalan langsung di HP kamu '
                            '(on-device). Foto tidak dikirim atau diunggah '
                            'ke server mana pun.',
                      ],
                      kontenTambahan: const LesiIllustrationGrid(),
                    ),
                    _SeksiEdukasi(
                      ikon: Icons.face_retouching_natural_outlined,
                      judul: 'Kenapa wajah difoto per zona?',
                      paragraf: const [
                        'Wajah dipindai lima kali bergantian (dahi, pipi '
                            'kanan, pipi kiri, hidung, dagu) karena kerangka '
                            'GAGS menghitung skor berdasarkan bobot tiap '
                            'area wajah secara terpisah, bukan wajah secara '
                            'keseluruhan.',
                        'Memindai per zona juga membantu AI mendeteksi '
                            'lesi-lesi kecil dengan lebih akurat, '
                            'dibandingkan hanya dari satu foto wajah utuh.',
                      ],
                    ),
                    _SeksiEdukasi(
                      ikon: Icons.health_and_safety_outlined,
                      judul: 'Batasan medis — baca ini',
                      tekan: true,
                      paragraf: const [
                        'Aplikasi ini BUKAN alat diagnosis medis dan tidak '
                            'menggantikan pemeriksaan oleh dokter atau '
                            'dokter spesialis kulit.',
                        'Skor dan rekomendasi yang ditampilkan bersifat '
                            'edukatif, untuk membantumu memahami kondisi '
                            'kulit secara mandiri, bukan resep pengobatan.',
                        'Model AI ini punya keterbatasan akurasi, '
                            'terutama untuk lesi yang jarang ditemui '
                            'seperti nodul. Hasil deteksi bisa saja keliru.',
                        'Kalau hasil menunjukkan kategori Berat/Sangat '
                            'Berat, atau kamu ragu dengan kondisi kulitmu, '
                            'tetap konsultasikan ke dokter kulit.',
                      ],
                    ),
                    SizedBox(height: 24.h),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SeksiEdukasi extends StatefulWidget {
  final IconData ikon;
  final String judul;
  final List<String> paragraf;
  final bool isiTerbuka;
  final bool tekan; // true untuk seksi batasan medis, dikasih aksen warna
  final Widget? kontenTambahan; // widget opsional setelah teks paragraf

  const _SeksiEdukasi({
    required this.ikon,
    required this.judul,
    required this.paragraf,
    this.isiTerbuka = false,
    this.tekan = false,
    this.kontenTambahan,
  });

  @override
  State<_SeksiEdukasi> createState() => _SeksiEdukasiState();
}

class _SeksiEdukasiState extends State<_SeksiEdukasi> {
  late bool _terbuka = widget.isiTerbuka;

  @override
  Widget build(BuildContext context) {
    final warnaAksen = widget.tekan ? AppColors.error : AppColors.primary;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: widget.tekan
            ? AppColors.error.withValues(alpha: 0.05)
            : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14.r),
        border: widget.tekan
            ? Border.all(color: AppColors.error.withValues(alpha: 0.3))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14.r),
            onTap: () => setState(() => _terbuka = !_terbuka),
            child: Padding(
              padding: EdgeInsets.all(14.w),
              child: Row(
                children: [
                  Icon(widget.ikon, color: warnaAksen, size: 22.sp),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      widget.judul,
                      style: AppTypography.heading3.copyWith(color: warnaAksen),
                    ),
                  ),
                  Icon(
                    _terbuka
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: warnaAksen,
                  ),
                ],
              ),
            ),
          ),
          if (_terbuka)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: widget.paragraf
                    .map(
                      (p) => Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: Text(
                          p,
                          style: AppTypography.bodySmall.copyWith(height: 1.5, color: AppColors.textPrimary),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          if (_terbuka && widget.kontenTambahan != null)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 14.h),
              child: widget.kontenTambahan,
            ),
        ],
      ),
    );
  }
}
