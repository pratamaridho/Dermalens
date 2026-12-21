// lib/core/services/face_zone_service.dart
//
// Deteksi zona wajah otomatis dari SATU foto wajah utuh, menggantikan alur
// manual 5 langkah pada MultiZoneScanPage. Memakai Google ML Kit Face Mesh
// (google_mlkit_face_mesh_detection) yang berjalan on-device lewat Google
// Play Services -- BUKAN memanggil API/server manapun, sehingga tetap
// konsisten dengan arsitektur on-device yang didokumentasikan di skripsi.
//
// CATATAN STATUS: paket ini masih berstatus Beta dari Google dan hanya
// tersedia di Android (bukan batasan baru, aplikasi ini memang menargetkan
// Android saja). Fitur ini dibangun terpisah dari alur Multi-Zone Scan yang
// sudah berjalan, dan belum disambungkan ke rute aplikasi -- perlu diuji
// manual dulu di perangkat sungguhan sebelum dipakai menggantikan alur lama.
//
// Pendekatan pembagian zona: memakai kotak pembatas (bounding box) wajah
// dari hasil face mesh, lalu membagi area itu menjadi lima wilayah relatif
// (dahi, pipi kiri, pipi kanan, hidung, dagu) berdasarkan proporsi lebar dan
// tinggi. Pendekatan ini dipilih (bukan pakai indeks titik mesh tertentu)
// supaya lebih tahan terhadap variasi pose kepala dan tidak bergantung pada
// nomor indeks titik yang presisi.

import 'package:google_mlkit_face_mesh_detection/google_mlkit_face_mesh_detection.dart';

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';

/// Hasil deteksi wajah pada satu foto: kotak pembatas wajah beserta
/// pemeta zona yang bisa dipakai untuk tiap titik deteksi lesi.
class HasilDeteksiWajah {
  final double left;
  final double top;
  final double width;
  final double height;

  HasilDeteksiWajah({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  /// Menentukan zona GAGS dari satu titik (dalam koordinat piksel citra
  /// asli, bukan koordinat relatif). Mengembalikan null bila titik berada
  /// di luar area wajah (seperti baju atau latar belakang), sehingga
  /// deteksi di luar wajah tidak salah masuk ke zona GAGS.
  FaceZone? zonaUntukTitik(double x, double y) {
    // Beri toleransi margin kecil (5% dari ukuran wajah) agar lesi di tepi
    // rahang/pelipis tidak terlewat, tetapi deteksi di baju (di bawah wajah)
    // atau di luar latar belakang otomatis diabaikan.
    final marginW = width * 0.05;
    final marginH = height * 0.05;

    if (x < (left - marginW) ||
        x > (left + width + marginW) ||
        y < (top - marginH) ||
        y > (top + height + marginH)) {
      return null;
    }

    final relX = ((x - left) / width).clamp(0.0, 1.0);
    final relY = ((y - top) / height).clamp(0.0, 1.0);

    // Dahi: sepertiga bagian atas wajah.
    if (relY < 0.32) {
      return FaceZone.dahi;
    }

    // Dagu: seperlima bagian bawah wajah.
    if (relY > 0.80) {
      return FaceZone.dagu;
    }

    // Di antara dahi dan dagu: pisahkan hidung (jalur tengah) dari kedua
    // pipi (kiri dan kanan). Jalur tengah dilebarkan sedikit di area hidung
    // (0.36-0.64) karena hidung menonjol dan lesi di sekitarnya cenderung
    // masih dekat garis tengah wajah.
    if (relX >= 0.36 && relX <= 0.64) {
      return FaceZone.hidung;
    }

    // Ingat: relX dihitung dari kiri citra, yang pada foto selfie/kamera
    // depan berarti sisi KANAN wajah orang tersebut (citra tidak dibalik
    // secara default). Pemetaan berikut disesuaikan dengan asumsi tersebut;
    // sesuaikan kembali saat pengujian di perangkat jika arahnya terbalik.
    return relX < 0.36 ? FaceZone.pipiKanan : FaceZone.pipiKiri;
  }
}

class FaceZoneService {
  final FaceMeshDetector _detector = FaceMeshDetector(
    option: FaceMeshDetectorOptions.faceMesh,
  );

  /// Mendeteksi wajah dari satu foto utuh dan mengembalikan kotak pembatas
  /// wajah pertama yang ditemukan. Mengembalikan null bila tidak ada wajah
  /// terdeteksi, sehingga pemanggil bisa meminta pengguna mengambil ulang
  /// foto dengan pesan yang jelas.
  Future<HasilDeteksiWajah?> deteksiWajah(String pathCitra) async {
    final inputImage = InputImage.fromFilePath(pathCitra);
    final List<FaceMesh> daftarWajah = await _detector.processImage(
      inputImage,
    );

    if (daftarWajah.isEmpty) {
      return null;
    }

    // Ambil wajah dengan kotak pembatas terbesar (asumsi: wajah utama yang
    // difoto pengguna, bukan wajah lain yang mungkin ikut tertangkap di
    // latar belakang).
    daftarWajah.sort(
      (a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(
        a.boundingBox.width * a.boundingBox.height,
      ),
    );
    final wajahUtama = daftarWajah.first;
    final kotak = wajahUtama.boundingBox;

    return HasilDeteksiWajah(
      left: kotak.left,
      top: kotak.top,
      width: kotak.width,
      height: kotak.height,
    );
  }

  void dispose() {
    _detector.close();
  }
}
