// lib/core/services/image_quality_service.dart
//
// Validasi kualitas citra berupa pemeriksaan tingkat pencahayaan, sesuai
// fitur yang disebutkan pada Subbab 1.3 (Ruang Lingkup): "validasi kualitas
// citra berupa pemeriksaan tingkat pencahayaan" sebelum citra zona wajah
// diteruskan ke model deteksi.

import 'dart:io';
import 'dart:isolate';
import 'package:image/image.dart' as img;

enum KualitasCitra { baik, terlaluGelap, terlaluTerang, tidakTerbaca }

class HasilPemeriksaanKualitas {
  final KualitasCitra kualitas;
  final double kecerahanRerata; // 0 - 255

  const HasilPemeriksaanKualitas({
    required this.kualitas,
    required this.kecerahanRerata,
  });

  bool get layakDiproses => kualitas == KualitasCitra.baik;

  String get pesan {
    switch (kualitas) {
      case KualitasCitra.baik:
        return 'Pencahayaan citra sudah cukup.';
      case KualitasCitra.terlaluGelap:
        return 'Pencahayaan terlalu gelap. Cari tempat yang lebih terang lalu ambil ulang.';
      case KualitasCitra.terlaluTerang:
        return 'Pencahayaan terlalu terang/silau. Hindari cahaya langsung lalu ambil ulang.';
      case KualitasCitra.tidakTerbaca:
        return 'Citra tidak dapat dibaca. Coba ambil ulang.';
    }
  }
}

class ImageQualityService {
  /// Ambang batas kecerahan rerata (skala 0-255) yang dipakai untuk menandai
  /// citra terlalu gelap atau terlalu terang. Nilai ini bersifat heuristik,
  /// bukan hasil kalibrasi klinis, dan hanya dipakai sebagai penyaring awal
  /// sebelum citra masuk ke model deteksi.
  static const double batasGelap = 60.0;
  static const double batasTerang = 210.0;

  /// Jumlah piksel sampel maksimum yang dianalisis, agar pemeriksaan tetap
  /// cepat pada citra beresolusi tinggi.
  static const int maksimalSampel = 300 * 300;

  Future<HasilPemeriksaanKualitas> periksa(String pathCitra) async {
    // Jalankan proses berat di background isolate agar tidak memblokir UI
    return await Isolate.run(() => _prosesAnalisisGambar(pathCitra));
  }

  static HasilPemeriksaanKualitas _prosesAnalisisGambar(String pathCitra) {
    try {
      final berkas = File(pathCitra);
      final rawImage = img.decodeImage(berkas.readAsBytesSync());
      if (rawImage == null) {
        return const HasilPemeriksaanKualitas(
          kualitas: KualitasCitra.tidakTerbaca,
          kecerahanRerata: 0,
        );
      }

      // Perkecil dulu citra sebelum dianalisis supaya pemeriksaan tetap
      // cepat, tanpa memengaruhi citra asli yang akan dipakai untuk deteksi.
      final img.Image sampel = (rawImage.width * rawImage.height) >
              maksimalSampel
          ? img.copyResize(rawImage, width: 300)
          : rawImage;

      double totalLuminansi = 0;
      int jumlahPiksel = 0;
      for (int y = 0; y < sampel.height; y++) {
        for (int x = 0; x < sampel.width; x++) {
          final pixel = sampel.getPixel(x, y);
          // Rumus luminansi persepsi standar (ITU-R BT.601).
          final luminansi =
              0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
          totalLuminansi += luminansi;
          jumlahPiksel++;
        }
      }

      final rerata = jumlahPiksel > 0 ? totalLuminansi / jumlahPiksel : 0.0;

      KualitasCitra kualitas;
      if (rerata < batasGelap) {
        kualitas = KualitasCitra.terlaluGelap;
      } else if (rerata > batasTerang) {
        kualitas = KualitasCitra.terlaluTerang;
      } else {
        kualitas = KualitasCitra.baik;
      }

      return HasilPemeriksaanKualitas(
        kualitas: kualitas,
        kecerahanRerata: rerata,
      );
    } catch (_) {
      return const HasilPemeriksaanKualitas(
        kualitas: KualitasCitra.tidakTerbaca,
        kecerahanRerata: 0,
      );
    }
  }
}
