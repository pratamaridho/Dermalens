// lib/core/services/tflite_inference_service.dart
//
// Menjalankan inferensi model YOLOv8 (hasil ekspor TensorFlow Lite) secara
// on-device, sesuai Subbab 1.3: seluruh proses inferensi berjalan di
// perangkat tanpa bergantung pada backend server maupun koneksi internet.
//
// Catatan implementasi: keluaran YOLOv8 TFLite berbentuk tensor tunggal
// [1, 4 + jumlahKelas, jumlahAnchor] (format "output0" khas Ultralytics),
// bukan format deteksi bawaan TensorFlow Object Detection API. Empat baris
// pertama adalah (cx, cy, w, h) dalam skala 0-1 terhadap ukuran masukan, dan
// baris-baris berikutnya adalah skor tiap kelas per anchor.

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';

/// Satu hasil deteksi objek: kelas, tingkat keyakinan, dan kotak pembungkus
/// dalam koordinat relatif (0-1) terhadap citra masukan.
class Deteksi {
  final int kelasIndeks;
  final String kelasNama;
  final double keyakinan;
  final double cx;
  final double cy;
  final double w;
  final double h;

  const Deteksi({
    required this.kelasIndeks,
    required this.kelasNama,
    required this.keyakinan,
    required this.cx,
    required this.cy,
    required this.w,
    required this.h,
  });

  double get left => cx - w / 2;
  double get top => cy - h / 2;
  double get right => cx + w / 2;
  double get bottom => cy + h / 2;
}

class TfliteInferenceService {
  static const String _modelAsset = 'assets/models/dermalens_model.tflite';
  static const String _labelsAsset = 'assets/models/labels.txt';

  /// Ukuran masukan model, mengikuti UBIN_TARGET = 960 pada notebook
  /// pelatihan (imgsz=960 di seluruh eksperimen).
  static const int ukuranMasukan = 960;

  static const double ambangKeyakinan = 0.25;
  static const double ambangIou = 0.45;

  Interpreter? _interpreter;
  List<String> _labels = GagsClasses.semuaKelas;

  bool get sudahSiap => _interpreter != null;

  Future<void> init() async {
    if (_interpreter != null) return;
    try {
      _interpreter = await Interpreter.fromAsset(_modelAsset);
      final labelsData = await rootBundle.loadString(_labelsAsset);
      final daftarLabel = labelsData
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (daftarLabel.isNotEmpty) {
        _labels = daftarLabel;
      }
    } catch (e) {
      throw Exception('Gagal memuat model TFLite: $e');
    }
  }

  /// Menjalankan deteksi lesi pada satu citra zona wajah.
  Future<List<Deteksi>> deteksi(String pathCitra) async {
    if (_interpreter == null) {
      await init();
    }
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw Exception('TFLite Interpreter belum siap.');
    }

    final berkas = File(pathCitra);
    final rawImage = img.decodeImage(await berkas.readAsBytes());
    if (rawImage == null) {
      throw Exception('Gagal membaca citra: $pathCitra');
    }

    final resized = img.copyResize(
      rawImage,
      width: ukuranMasukan,
      height: ukuranMasukan,
    );

    // Normalisasi piksel ke rentang 0.0 - 1.0, bentuk tensor [1, H, W, 3].
    final input = List.generate(
      1,
      (_) => List.generate(
        ukuranMasukan,
        (y) => List.generate(ukuranMasukan, (x) {
          final pixel = resized.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        }),
      ),
    );

    final jumlahKelas = _labels.length;
    final outputShape = interpreter.getOutputTensor(0).shape;
    // outputShape khas: [1, 4 + jumlahKelas, jumlahAnchor]
    final jumlahAnchor = outputShape.length >= 3 ? outputShape[2] : 0;

    final output = List.generate(
      1,
      (_) => List.generate(
        4 + jumlahKelas,
        (_) => List.filled(jumlahAnchor, 0.0),
      ),
    );

    interpreter.run(input, output);

    final kandidat = <Deteksi>[];
    for (int a = 0; a < jumlahAnchor; a++) {
      double skorTerbaik = 0;
      int kelasTerbaik = -1;
      for (int k = 0; k < jumlahKelas; k++) {
        final skor = output[0][4 + k][a];
        if (skor > skorTerbaik) {
          skorTerbaik = skor;
          kelasTerbaik = k;
        }
      }
      if (kelasTerbaik == -1 || skorTerbaik < ambangKeyakinan) continue;

      kandidat.add(
        Deteksi(
          kelasIndeks: kelasTerbaik,
          kelasNama: kelasTerbaik < _labels.length
              ? _labels[kelasTerbaik]
              : 'tidak dikenal',
          keyakinan: skorTerbaik,
          cx: output[0][0][a],
          cy: output[0][1][a],
          w: output[0][2][a],
          h: output[0][3][a],
        ),
      );
    }

    return _nonMaxSuppression(kandidat);
  }

  /// Non-Maximum Suppression sederhana per kelas, agar satu lesi tidak
  /// terhitung berkali-kali dari anchor yang saling tumpang tindih.
  List<Deteksi> _nonMaxSuppression(List<Deteksi> kandidat) {
    final hasil = <Deteksi>[];
    final terurut = List<Deteksi>.from(kandidat)
      ..sort((a, b) => b.keyakinan.compareTo(a.keyakinan));

    final terpakai = List<bool>.filled(terurut.length, false);
    for (int i = 0; i < terurut.length; i++) {
      if (terpakai[i]) continue;
      final a = terurut[i];
      hasil.add(a);
      for (int j = i + 1; j < terurut.length; j++) {
        if (terpakai[j]) continue;
        final b = terurut[j];
        if (a.kelasIndeks != b.kelasIndeks) continue;
        if (_iou(a, b) > ambangIou) {
          terpakai[j] = true;
        }
      }
    }
    return hasil;
  }

  double _iou(Deteksi a, Deteksi b) {
    final left = math.max(a.left, b.left);
    final top = math.max(a.top, b.top);
    final right = math.min(a.right, b.right);
    final bottom = math.min(a.bottom, b.bottom);

    final lebarIrisan = math.max(0.0, right - left);
    final tinggiIrisan = math.max(0.0, bottom - top);
    final luasIrisan = lebarIrisan * tinggiIrisan;

    final luasA = a.w * a.h;
    final luasB = b.w * b.h;
    final luasGabungan = luasA + luasB - luasIrisan;

    if (luasGabungan <= 0) return 0;
    return luasIrisan / luasGabungan;
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
