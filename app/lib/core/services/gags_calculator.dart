// lib/core/services/gags_calculator.dart
//
// Mengubah hasil deteksi YOLOv8 per zona wajah menjadi skor keparahan GAGS,
// mengikuti kerangka yang diperkenalkan Doshi, Zaheer, dan Stiller (1997)
// dan sudah diadaptasi untuk penilaian face-only pada Subbab 1.3.

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';
import 'package:mobileapp_skripsi/core/services/tflite_inference_service.dart';

/// Hasil perhitungan GAGS untuk satu zona wajah.
class ZoneGagsResult {
  final FaceZone zona;
  final int grade; // 0 (tidak ada lesi aktif) - 4 (nodul)
  final int localFactor;
  final int skorZona; // grade x localFactor
  final String? kelasDominan; // nama kelas lesi paling parah pada zona ini
  final int jumlahLesi; // jumlah seluruh deteksi lesi aktif pada zona ini

  const ZoneGagsResult({
    required this.zona,
    required this.grade,
    required this.localFactor,
    required this.skorZona,
    required this.kelasDominan,
    required this.jumlahLesi,
  });
}

/// Hasil akhir perhitungan GAGS untuk seluruh lima zona wajah.
class GagsResult {
  final Map<FaceZone, ZoneGagsResult> perZona;
  final int skorTotal;
  final String kategori;

  const GagsResult({
    required this.perZona,
    required this.skorTotal,
    required this.kategori,
  });

  double get persentaseDariMaksimal =>
      skorTotal / GagsConstants.skorMaksimalFaceOnly;
}

class GagsCalculator {
  /// Menghitung skor GAGS dari deteksi tiap zona wajah.
  ///
  /// [deteksiPerZona] memetakan tiap [FaceZone] ke daftar deteksi objek dari
  /// [TfliteInferenceService] untuk citra zona tersebut. Zona yang belum
  /// memiliki deteksi (misal karena belum dipindai) diperlakukan sebagai
  /// grade 0 (tidak ada lesi aktif).
  GagsResult hitung(Map<FaceZone, List<Deteksi>> deteksiPerZona) {
    final Map<FaceZone, ZoneGagsResult> perZona = {};
    int skorTotal = 0;

    for (final zona in GagsConstants.urutanZona) {
      final deteksi = deteksiPerZona[zona] ?? const [];
      final hasilZona = _hitungZona(zona, deteksi);
      perZona[zona] = hasilZona;
      skorTotal += hasilZona.skorZona;
    }

    return GagsResult(
      perZona: perZona,
      skorTotal: skorTotal,
      kategori: GagsConstants.kategoriDariSkor(skorTotal),
    );
  }

  ZoneGagsResult _hitungZona(FaceZone zona, List<Deteksi> deteksi) {
    // Hanya lesi aktif (kelas GAGS) yang dihitung; kelas pembanding seperti
    // bekas jerawat, melasma, atau nevus diabaikan pada penilaian skor.
    final lesiAktif = deteksi
        .where((d) => GagsClasses.indeksKelasGags.contains(d.kelasIndeks))
        .toList();

    final localFactor = GagsConstants.localFactor[zona] ?? 0;

    if (lesiAktif.isEmpty) {
      return ZoneGagsResult(
        zona: zona,
        grade: 0,
        localFactor: localFactor,
        skorZona: 0,
        kelasDominan: null,
        jumlahLesi: 0,
      );
    }

    // Grade zona ditentukan dari jenis lesi PALING PARAH yang terdeteksi,
    // sesuai kerangka GAGS (severity grade tertinggi per area).
    Deteksi terparah = lesiAktif.first;
    int gradeTerparah = GagsClasses.gradeKelasGags[terparah.kelasIndeks] ?? 0;
    for (final d in lesiAktif) {
      final grade = GagsClasses.gradeKelasGags[d.kelasIndeks] ?? 0;
      if (grade > gradeTerparah) {
        gradeTerparah = grade;
        terparah = d;
      }
    }

    return ZoneGagsResult(
      zona: zona,
      grade: gradeTerparah,
      localFactor: localFactor,
      skorZona: gradeTerparah * localFactor,
      kelasDominan: GagsClasses.namaKelas(terparah.kelasIndeks),
      jumlahLesi: lesiAktif.length,
    );
  }
}
