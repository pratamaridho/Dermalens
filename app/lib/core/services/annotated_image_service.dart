// lib/core/services/annotated_image_service.dart
//
// Menggambar kotak deteksi (bounding box) hasil YOLOv8 langsung ke citra
// tiap zona, lalu menyusun kelima citra beranotasi itu menjadi satu citra
// gabungan (grid 2 kolom) supaya bisa ditampilkan sebagai satu gambar pada
// ResultPage, menyamai perilaku alur lama (scan_face_page.dart) yang
// menampilkan citra dengan kotak deteksi ke pengguna.

import 'dart:io';

import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';
import 'package:mobileapp_skripsi/core/services/tflite_inference_service.dart';

class AnnotatedImageService {
  static final Map<int, img.ColorRgb8> _warnaKelas = {
    0: img.ColorRgb8(255, 214, 10), // komedo - kuning
    1: img.ColorRgb8(255, 159, 28), // papul - oranye
    2: img.ColorRgb8(230, 57, 70), // pustul - merah
    3: img.ColorRgb8(217, 4, 143), // nodul - magenta
  };

  /// Menggambar kotak deteksi pada tiap citra zona, menyimpannya ke
  /// direktori sementara, dan mengembalikan path-path citra tersebut
  /// digabung dengan pemisah '|' agar kompatibel dengan model SkinAnalysisResult.
  Future<String> buatCitraAnotasi({
    required Map<FaceZone, String> pathPerZona,
    required Map<FaceZone, List<Deteksi>> deteksiPerZona,
  }) async {
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    // Kumpulkan path dan deteksi (ubah enum key jadi string agar aman di-pass ke Isolate)
    final Map<String, List<Deteksi>> dataAnotasi = {};
    for (final zona in GagsConstants.urutanZona) {
      final path = pathPerZona[zona];
      if (path != null) {
        dataAnotasi[path] = deteksiPerZona[zona] ?? [];
      }
    }

    final outPathStr = await Isolate.run(() async {
      final List<String> savedPaths = [];
      
      for (final entry in dataAnotasi.entries) {
        final path = entry.key;
        final deteksiList = entry.value;
        final berkas = File(path);
        if (!berkas.existsSync()) continue;

        final bytes = await berkas.readAsBytes();
        final asli = img.decodeImage(bytes);
        if (asli == null) continue;

        // Resize citra agar bounding box (thickness 3) terlihat jelas 
        // dan menghindari OutOfMemory pada citra resolusi sangat tinggi (e.g. 12MP)
        img.Image citra = asli;
        if (citra.width > 1200 || citra.height > 1200) {
          if (citra.width > citra.height) {
            citra = img.copyResize(citra, width: 1200);
          } else {
            citra = img.copyResize(citra, height: 1200);
          }
        }

        for (final d in deteksiList) {
          _gambarKotak(citra, d);
        }

        final fileIndex = savedPaths.length;
        final outPath = '${dir.path}/anotasi_${timestamp}_$fileIndex.jpg';
        await File(outPath).writeAsBytes(img.encodeJpg(citra, quality: 85));
        savedPaths.add(outPath);
      }
      
      return savedPaths.join('|');
    });

    if (outPathStr.isEmpty) {
      throw Exception('Tidak ada citra zona yang bisa dianotasi.');
    }

    return outPathStr;
  }

  static void _gambarKotak(img.Image citra, Deteksi d) {
    final warna = _warnaKelas[d.kelasIndeks] ?? img.ColorRgb8(255, 255, 255);
    final x0 = (d.left * citra.width).clamp(0, citra.width - 1).toInt();
    final y0 = (d.top * citra.height).clamp(0, citra.height - 1).toInt();
    final x1 = (d.right * citra.width).clamp(0, citra.width - 1).toInt();
    final y1 = (d.bottom * citra.height).clamp(0, citra.height - 1).toInt();

    img.drawRect(citra, x1: x0, y1: y0, x2: x1, y2: y1, color: warna, thickness: 4);
    img.drawString(
      citra,
      d.kelasNama,
      font: img.arial24,
      x: x0,
      y: (y0 - 26).clamp(0, citra.height - 1),
      color: warna,
    );
  }
}
