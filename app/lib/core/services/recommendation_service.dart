// lib/core/services/recommendation_service.dart
//
// Menghasilkan rekomendasi perawatan non-farmakologis berdasarkan skor GAGS.
// Sesuai batasan pada Subbab 1.3: rekomendasi bersifat edukatif, mengacu
// pada panduan tata laksana acne vulgaris (Zaenglein dkk., 2016), tanpa
// menetapkan dosis maupun menggantikan resep dokter. Sistem ini TIDAK
// melakukan diagnosis medis.

import 'package:mobileapp_skripsi/core/services/gags_calculator.dart';

class Rekomendasi {
  final String kategori;
  final String ringkasan;
  final List<String> langkahPerawatan;
  final bool sarankanKonsultasiDokter;

  /// Rincian rekomendasi per kategori, dipakai untuk tampilan "Rekomendasi
  /// Personal" pada halaman hasil. Tetap opsional supaya kompatibel dengan
  /// tempat lain yang cuma butuh [ringkasan]/[langkahPerawatan] (mis. PDF).
  final List<String> rutinitasPagi;
  final List<String> rutinitasMalam;
  final List<String> dihindari;
  final List<String> saranUmum;

  const Rekomendasi({
    required this.kategori,
    required this.ringkasan,
    required this.langkahPerawatan,
    required this.sarankanKonsultasiDokter,
    this.rutinitasPagi = const [],
    this.rutinitasMalam = const [],
    this.dihindari = const [],
    this.saranUmum = const [],
  });
}

class RecommendationService {
  static const List<String> _perawatanDasar = [
    'Bersihkan wajah dua kali sehari dengan pembersih yang lembut, hindari menggosok terlalu keras.',
    'Gunakan pelembap dan tabir surya non-comedogenic setiap hari.',
    'Hindari memencet atau memecahkan lesi jerawat secara manual.',
    'Ganti sarung bantal dan bersihkan alat makeup/skincare secara rutin.',
  ];

  Rekomendasi buatRekomendasi(GagsResult hasilGags) {
    switch (hasilGags.kategori) {
      case 'Tidak Ada Jerawat':
        return Rekomendasi(
          kategori: hasilGags.kategori,
          ringkasan:
              'Tidak ditemukan lesi jerawat aktif pada pemindaian ini. Pertahankan rutinitas perawatan dasar agar kondisi tetap terjaga.',
          langkahPerawatan: [
            ..._perawatanDasar,
          ],
          sarankanKonsultasiDokter: false,
          rutinitasPagi: [
            'Cuci muka dengan pembersih lembut.',
            'Gunakan pelembap ringan non-comedogenic.',
            'Pakai tabir surya SPF 30+ sebelum beraktivitas.',
          ],
          rutinitasMalam: [
            'Bersihkan wajah dari sisa makeup/sunscreen.',
            'Akhiri dengan pelembap.',
          ],
          dihindari: [
            'Produk skincare yang belum pernah dicoba sekaligus dalam jumlah banyak.',
            'Menyentuh wajah dengan tangan yang belum dicuci.',
          ],
          saranUmum: [
            'Tidak ada anjuran bahan aktif khusus selama kondisi ini bertahan.',
            'Ganti sarung bantal dan bersihkan alat makeup/skincare secara rutin.',
          ],
        );
      case 'Ringan':
        return Rekomendasi(
          kategori: hasilGags.kategori,
          ringkasan:
              'Kondisi kulit tergolong ringan. Perawatan rumahan dan konsistensi rutinitas skincare umumnya cukup membantu.',
          langkahPerawatan: [
            ..._perawatanDasar,
            'Pertimbangkan produk berbahan aktif ringan seperti salicylic acid atau niacinamide sesuai toleransi kulit.',
          ],
          sarankanKonsultasiDokter: false,
          rutinitasPagi: [
            'Cuci muka dengan pembersih lembut.',
            'Gunakan pelembap ringan non-comedogenic.',
            'Pakai tabir surya SPF 30+ sebelum beraktivitas.',
          ],
          rutinitasMalam: [
            'Bersihkan wajah dari sisa makeup/sunscreen.',
            'Aplikasikan produk berbahan aktif ringan (salicylic acid/niacinamide) bila cocok.',
            'Akhiri dengan pelembap.',
          ],
          dihindari: [
            'Memencet atau memecahkan lesi jerawat.',
            'Menggosok wajah terlalu keras saat mencuci.',
            'Produk skincare yang belum pernah dicoba sekaligus dalam jumlah banyak.',
          ],
          saranUmum: [
            'Ganti sarung bantal secara rutin.',
            'Bersihkan alat makeup/skincare secara berkala.',
          ],
        );
      case 'Sedang':
        return Rekomendasi(
          kategori: hasilGags.kategori,
          ringkasan:
              'Kondisi kulit tergolong sedang. Rutinitas perawatan perlu lebih konsisten, dan hasil sebaiknya dipantau berkala.',
          langkahPerawatan: [
            ..._perawatanDasar,
            'Pantau perkembangan kondisi kulit secara berkala lewat fitur monitoring aplikasi.',
            'Jika tidak ada perbaikan dalam beberapa minggu, pertimbangkan konsultasi ke tenaga kesehatan kulit.',
          ],
          sarankanKonsultasiDokter: false,
          rutinitasPagi: [
            'Cuci muka dengan pembersih lembut, hindari menggosok.',
            'Gunakan pelembap non-comedogenic.',
            'Pakai tabir surya SPF 30+ setiap hari.',
          ],
          rutinitasMalam: [
            'Bersihkan wajah dari sisa makeup/sunscreen secara menyeluruh.',
            'Gunakan produk dengan bahan aktif sesuai anjuran (mis. salicylic acid/benzoyl peroxide dosis rendah) bila sudah familiar.',
            'Pelembap untuk menjaga skin barrier.',
          ],
          dihindari: [
            'Memencet atau memecahkan lesi jerawat.',
            'Berganti-ganti produk terlalu sering.',
            'Paparan sinar matahari langsung tanpa perlindungan.',
          ],
          saranUmum: [
            'Pantau perkembangan kondisi kulit secara berkala lewat fitur monitoring aplikasi.',
            'Jika tidak ada perbaikan dalam beberapa minggu, pertimbangkan konsultasi ke tenaga kesehatan kulit.',
          ],
        );
      case 'Parah':
        return Rekomendasi(
          kategori: hasilGags.kategori,
          ringkasan:
              'Kondisi kulit tergolong parah. Perawatan rumahan saja kemungkinan besar tidak cukup.',
          langkahPerawatan: [
            ..._perawatanDasar,
            'Disarankan berkonsultasi dengan dokter kulit untuk penanganan yang lebih tepat.',
          ],
          sarankanKonsultasiDokter: true,
          rutinitasPagi: [
            'Cuci muka dengan pembersih lembut, hindari eksfoliasi kasar.',
            'Pelembap non-comedogenic untuk menjaga skin barrier.',
            'Tabir surya SPF 30+ wajib, apalagi bila memakai obat topikal dari dokter.',
          ],
          rutinitasMalam: [
            'Bersihkan wajah menyeluruh dari sisa makeup/sunscreen.',
            'Gunakan obat/produk topikal sesuai anjuran dokter (bila sudah berkonsultasi).',
            'Pelembap untuk mengurangi iritasi.',
          ],
          dihindari: [
            'Memencet atau memecahkan lesi jerawat — risiko bekas permanen lebih tinggi pada kondisi berat.',
            'Menunda konsultasi ke dokter kulit.',
            'Menggabungkan banyak bahan aktif sekaligus tanpa panduan.',
          ],
          saranUmum: [
            'Disarankan berkonsultasi dengan dokter kulit untuk penanganan yang lebih tepat.',
            'Pantau perkembangan lewat fitur monitoring aplikasi.',
          ],
        );
      case 'Sangat Parah':
      default:
        return Rekomendasi(
          kategori: hasilGags.kategori,
          ringkasan:
              'Kondisi kulit tergolong sangat parah, terutama karena ditemukan lesi nodul/kista. Kondisi seperti ini berisiko meninggalkan bekas permanen bila tidak ditangani tenaga medis.',
          langkahPerawatan: [
            'Segera konsultasikan kondisi ini ke dokter spesialis kulit.',
            'Hindari memencet lesi nodul/kista karena berisiko memperparah peradangan dan bekas luka.',
            ..._perawatanDasar,
          ],
          sarankanKonsultasiDokter: true,
          rutinitasPagi: [
            'Cuci muka lembut tanpa menggosok area nodul/kista.',
            'Pelembap non-comedogenic.',
            'Tabir surya SPF 30+.',
          ],
          rutinitasMalam: [
            'Bersihkan wajah menyeluruh, hindari tekanan pada area nodul.',
            'Ikuti terapi/obat sesuai resep dokter bila sudah berkonsultasi.',
            'Pelembap untuk mengurangi iritasi kulit.',
          ],
          dihindari: [
            'Memencet lesi nodul/kista — risiko sangat tinggi meninggalkan bekas permanen.',
            'Menunda konsultasi ke dokter spesialis kulit.',
            'Perawatan rumahan agresif (scrub kasar, produk peeling) tanpa panduan dokter.',
          ],
          saranUmum: [
            'Segera konsultasikan kondisi ini ke dokter spesialis kulit.',
            'Pantau kondisi secara berkala lewat fitur monitoring aplikasi.',
          ],
        );
    }
  }
}
