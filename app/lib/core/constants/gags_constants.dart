// lib/core/constants/gags_constants.dart
//
// Konstanta untuk perhitungan Global Acne Grading System (GAGS), diadaptasi
// untuk penilaian face-only sesuai Subbab 1.3 (Ruang Lingkup) dan Bab 3
// skripsi. Nilai-nilai di sini harus konsisten dengan kelas dan bobot yang
// dipakai saat pelatihan model YOLOv8 (lihat konfig.json pada notebook
// eksperimen).

/// Empat kelas objek hasil deteksi model (model final: E11 Langkah 2a,
/// VISIBILITAS_MIN=0,45 -- lihat Bab 4 skripsi), urutan indeks harus sama
/// persis dengan assets/models/labels.txt.
///
/// Model final ini dilatih langsung pada empat kelas lesi jerawat aktif saja
/// (tanpa lima kelas pembanding seperti bekas jerawat/melasma/nevus yang
/// dipakai pada model arsitektur E2). Konsekuensinya, model final tidak lagi
/// punya kelas eksplisit untuk menahan kesalahan deteksi terhadap bekas
/// jerawat, melasma, atau tahi lalat -- trade-off yang diambil demi capaian
/// mAP@0,5 dan AP@0,5 nodul yang jauh lebih tinggi (lihat Subbab 4.2.7).
class GagsClasses {
  static const List<String> semuaKelas = ['komedo', 'papul', 'pustul', 'nodul'];

  /// Indeks kelas yang masuk perhitungan keparahan GAGS. Pada model final ini
  /// seluruh kelas yang dideteksi adalah kelas GAGS, jadi daftar ini identik
  /// dengan seluruh indeks kelas -- dipertahankan sebagai konstanta terpisah
  /// (bukan dihapus) supaya kode di gags_calculator.dart, result_page.dart,
  /// dan multi_zone_scan_page.dart yang memfilter lewat konstanta ini tidak
  /// perlu diubah bila kelas pembanding ditambahkan lagi di masa depan.
  static const List<int> indeksKelasGags = [0, 1, 2, 3];

  /// Skor keparahan (severity grade) tiap kelas GAGS, mengikuti skema GAGS
  /// standar: komedo = 1, papul = 2, pustul = 3, nodul = 4.
  static const Map<int, int> gradeKelasGags = {
    0: 1, // komedo
    1: 2, // papul
    2: 3, // pustul
    3: 4, // nodul
  };

  static String namaKelas(int indeks) {
    if (indeks < 0 || indeks >= semuaKelas.length) return 'tidak dikenal';
    return semuaKelas[indeks];
  }
}

/// Lima zona wajah yang dipindai berurutan pada Multi-Zone Scan.
enum FaceZone { dahi, pipiKanan, pipiKiri, hidung, dagu }

extension FaceZoneLabel on FaceZone {
  String get label {
    switch (this) {
      case FaceZone.dahi:
        return 'Dahi';
      case FaceZone.pipiKanan:
        return 'Pipi Kanan';
      case FaceZone.pipiKiri:
        return 'Pipi Kiri';
      case FaceZone.hidung:
        return 'Hidung';
      case FaceZone.dagu:
        return 'Dagu';
    }
  }

  String get instruksi {
    switch (this) {
      case FaceZone.dahi:
        return 'Posisikan dahi di dalam bingkai';
      case FaceZone.pipiKanan:
        return 'Hadapkan pipi kanan ke kamera';
      case FaceZone.pipiKiri:
        return 'Hadapkan pipi kiri ke kamera';
      case FaceZone.hidung:
        return 'Posisikan hidung di dalam bingkai';
      case FaceZone.dagu:
        return 'Posisikan dagu di dalam bingkai';
    }
  }
}

class GagsConstants {
  GagsConstants._();

  /// Urutan pemindaian lima zona wajah pada Multi-Zone Scan.
  static const List<FaceZone> urutanZona = [
    FaceZone.dahi,
    FaceZone.pipiKanan,
    FaceZone.pipiKiri,
    FaceZone.hidung,
    FaceZone.dagu,
  ];

  /// Bobot area (local factor) GAGS standar untuk tiap zona wajah.
  /// Total local factor wajah = 2 + 2 + 2 + 1 + 1 = 8, dari total 11 pada
  /// skema GAGS standar (wajah + dada + punggung atas).
  static const Map<FaceZone, int> localFactor = {
    FaceZone.dahi: 2,
    FaceZone.pipiKanan: 2,
    FaceZone.pipiKiri: 2,
    FaceZone.hidung: 1,
    FaceZone.dagu: 1,
  };

  static const int totalLocalFactorWajah = 8;
  static const int totalLocalFactorStandar = 11;

  /// Skor maksimal face-only: 8 (local factor) x 4 (grade nodul) = 32,
  /// dari total 44 pada skema GAGS standar.
  static const int skorMaksimalFaceOnly = 32;
  static const int skorMaksimalStandar = 44;

  static const double rasioFaceOnly =
      totalLocalFactorWajah / totalLocalFactorStandar; // ~0.727

  /// Ambang batas kategori keparahan GAGS standar (skala 0-44), diskalakan
  /// secara proporsional terhadap rasio face-only agar interpretasi klinis
  /// tetap konsisten meski hanya area wajah yang dinilai.
  static final int batasRingan = (18 * rasioFaceOnly).round(); // ~13
  static final int batasSedang = (30 * rasioFaceOnly).round(); // ~22
  static final int batasBerat = (38 * rasioFaceOnly).round(); // ~28

  /// Lima kategori keparahan mengikuti Tabel 2.3/2.4 skripsi: skor 0 punya
  /// kategori tersendiri ("Tidak Ada Jerawat"), bukan digabung ke "Ringan".
  static String kategoriDariSkor(int skor) {
    if (skor == 0) return 'Tidak Ada Jerawat';
    if (skor <= batasRingan) return 'Ringan';
    if (skor <= batasSedang) return 'Sedang';
    if (skor <= batasBerat) return 'Parah';
    return 'Sangat Parah';
  }
}
