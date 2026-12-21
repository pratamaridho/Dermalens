// lib/core/services/pdf_report_service.dart
//
// Membuat laporan PDF dari hasil pemindaian Multi-Zone Scan, memakai paket
// `pdf` dan `printing` yang sudah terdaftar di pubspec.yaml.

import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';
import 'package:mobileapp_skripsi/core/services/gags_calculator.dart';
import 'package:mobileapp_skripsi/core/services/recommendation_service.dart';

class PdfReportService {
  /// Menyusun dokumen PDF berisi ringkasan skor GAGS, rincian per zona, dan
  /// rekomendasi perawatan. Mengembalikan objek [pw.Document] agar pemanggil
  /// bebas memilih untuk menyimpan ke berkas atau langsung membuka dialog
  /// cetak/berbagi.
  Future<pw.Document> buatLaporan({
    required GagsResult hasilGags,
    required Rekomendasi rekomendasi,
    required DateTime tanggalPindai,
    String? namaPengguna,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(namaPengguna, tanggalPindai),
          pw.SizedBox(height: 20),
          _buildRingkasanSkor(hasilGags),
          pw.SizedBox(height: 20),
          _buildTabelZona(hasilGags),
          pw.SizedBox(height: 20),
          _buildRekomendasi(rekomendasi),
          pw.SizedBox(height: 24),
          _buildDisclaimer(),
        ],
      ),
    );

    return doc;
  }

  /// Menyimpan dokumen PDF ke direktori [direktoriTujuan] dan mengembalikan
  /// path berkas yang dihasilkan.
  Future<String> simpanKeBerkas(
    pw.Document doc,
    String direktoriTujuan,
  ) async {
    final namaBerkas =
        'laporan_dermalens_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final path = '$direktoriTujuan/$namaBerkas';
    final berkas = File(path);
    await berkas.writeAsBytes(await doc.save());
    return path;
  }

  /// Membuka dialog cetak/berbagi sistem untuk dokumen PDF yang dihasilkan.
  Future<void> bagikanLaporan(pw.Document doc) async {
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'laporan_dermalens.pdf',
    );
  }

  pw.Widget _buildHeader(String? namaPengguna, DateTime tanggal) {
    final tanggalStr =
        '${tanggal.day.toString().padLeft(2, '0')}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.year}';
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Laporan Hasil Pindai DermaLens',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Text('Tanggal pindai: $tanggalStr'),
        if (namaPengguna != null && namaPengguna.isNotEmpty)
          pw.Text('Pengguna: $namaPengguna'),
      ],
    );
  }

  pw.Widget _buildRingkasanSkor(GagsResult hasilGags) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Skor GAGS (face-only)'),
              pw.Text(
                '${hasilGags.skorTotal} / ${GagsConstants.skorMaksimalFaceOnly}',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text('Kategori Keparahan'),
              pw.Text(
                hasilGags.kategori,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTabelZona(GagsResult hasilGags) {
    final baris = <List<String>>[
      ['Zona', 'Grade', 'Lesi Dominan', 'Jumlah Lesi', 'Skor Zona'],
    ];

    for (final zona in GagsConstants.urutanZona) {
      final z = hasilGags.perZona[zona];
      if (z == null) continue;
      baris.add([
        zona.label,
        z.grade.toString(),
        z.kelasDominan ?? '-',
        z.jumlahLesi.toString(),
        z.skorZona.toString(),
      ]);
    }

    return pw.TableHelper.fromTextArray(
      data: baris,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      cellAlignment: pw.Alignment.centerLeft,
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
    );
  }

  pw.Widget _buildRekomendasi(Rekomendasi rekomendasi) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Rekomendasi Perawatan',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Text(rekomendasi.ringkasan),
        pw.SizedBox(height: 6),
        ...rekomendasi.langkahPerawatan.map(
          (langkah) => pw.Bullet(text: langkah),
        ),
      ],
    );
  }

  pw.Widget _buildDisclaimer() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Text(
        'Laporan ini dihasilkan otomatis oleh aplikasi dan bersifat edukatif. '
        'Ini bukan diagnosis medis dan tidak menggantikan pemeriksaan oleh '
        'dokter atau dokter spesialis kulit.',
        style: pw.TextStyle(
          fontSize: 9,
          fontStyle: pw.FontStyle.italic,
          color: PdfColors.grey700,
        ),
      ),
    );
  }
}
