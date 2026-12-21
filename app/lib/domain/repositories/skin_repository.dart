import 'dart:convert';
import 'dart:io';
import 'package:mobileapp_skripsi/models/skin_analysis.dart';
import 'package:mobileapp_skripsi/models/notification_model.dart';
import 'package:mobileapp_skripsi/services/skin_api_service.dart';
import 'package:mobileapp_skripsi/services/local_storage_service.dart';

abstract class ISkinRepository {
  Future<SkinAnalysisResult> analyzeSkin(String imagePath);
  Future<List<SkinAnalysisResult>> getAnalysisHistory();
  Future<void> deleteHistory(String id);
  Future<void> clearHistory();
}

class SkinRepositoryImpl implements ISkinRepository {
  final SkinApiService _apiService;
  final LocalStorageService _localStorageService;

  SkinRepositoryImpl(this._apiService, this._localStorageService);

  @override
  Future<SkinAnalysisResult> analyzeSkin(String imagePath) async {
    // Panggil FastAPI
    final json = await SkinApiService.analisisKulit(imagePath);

    if (json.containsKey('error')) {
      throw Exception(json['error']);
    }

    // Ambil data grading GAGS
    final int totalLesions = (json['total_lesions'] ?? 0).toInt();
    final double gagsScoreDouble = (json['gags_score'] ?? 0).toDouble();
    final String gagsGrade = json['gags_grade'] ?? 'Unknown';

    final int overallScore = gagsScoreDouble.toInt();
    final String status = gagsGrade;

    // Ambil data zones
    final Map<String, dynamic> zones = json['zones'] ?? {};
    
    final List<SkinMetric> metrics = [];
    zones.forEach((zoneName, zoneData) {
      final int lesionCount = (zoneData['lesion_count'] ?? 0).toInt();
      final double percentage = (zoneData['percentage_covered'] ?? 0).toDouble();
      
      metrics.add(SkinMetric(
        label: _formatLabel(zoneName),
        status: '$lesionCount lesi',
        value: percentage / 100.0,
        colorHex: _kondisiKeWarna(zoneName),
      ));
    });

    // Simpan gambar teranotasi jika ada
    String finalImagePath = imagePath;
    final String? base64Image = json['annotated_image_base64'] ?? json['annotated_image'];
    if (base64Image != null && base64Image.isNotEmpty) {
      try {
        final bytes = base64Decode(base64Image);
        final directory = File(imagePath).parent;
        final newPath = '${directory.path}/annotated_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final newFile = File(newPath);
        await newFile.writeAsBytes(bytes);
        finalImagePath = newPath;
      } catch (e) {
        print('Gagal mendecode gambar: $e');
      }
    }

    final result = SkinAnalysisResult(
      id: "scan_${DateTime.now().millisecondsSinceEpoch}",
      createdAt: DateTime.now(),
      imageUrl: finalImagePath,
      overallScore: overallScore,
      status: status,
      metrics: metrics,
    );

    // Save to local storage
    await _localStorageService.saveHistory(result);

    // Create a new notification
    final notification = NotificationModel(
      id: "notif_${DateTime.now().millisecondsSinceEpoch}",
      title: "Analisis Berhasil",
      message: "Hasil analisis kulitmu sudah keluar. Skor: $overallScore. Kondisi utama: $status.",
      timestamp: DateTime.now(),
    );
    await _localStorageService.saveNotification(notification);

    return result;
  }

  @override
  Future<List<SkinAnalysisResult>> getAnalysisHistory() async {
    return await _localStorageService.getHistory();
  }

  @override
  Future<void> deleteHistory(String id) async {
    await _localStorageService.deleteHistory(id);
  }

  @override
  Future<void> clearHistory() async {
    await _localStorageService.clearHistory();
  }

  // ── Helper methods ──

  String _kondisiKeStatus(String kondisi) {
    switch (kondisi.toLowerCase()) {
      case 'normal': return 'Kulit Sehat';
      case 'acne': return 'Berjerawat';
      case 'redness': return 'Kemerahan';
      case 'dark_spots': return 'Flek Hitam';
      default: return kondisi;
    }
  }

  String _formatLabel(String zone) {
    switch (zone.toLowerCase()) {
      case 'dahi': return 'Area Dahi';
      case 'pipi_kiri': return 'Pipi Kiri';
      case 'pipi_kanan': return 'Pipi Kanan';
      case 'hidung': return 'Area Hidung';
      case 'dagu': return 'Area Dagu';
      case 'lainnya': return 'Area Lainnya';
      default: return zone;
    }
  }

  String _kondisiKeWarna(String zone) {
    switch (zone.toLowerCase()) {
      case 'dahi': return 'FF4CAF50';    // hijau
      case 'pipi_kiri': return 'FF2196F3'; // biru
      case 'pipi_kanan': return 'FF2196F3';// biru
      case 'hidung': return 'FFFF9800';  // oranye
      case 'dagu': return 'FF9C27B0';    // ungu
      case 'lainnya': return 'FF9E9E9E'; // abu
      default: return 'FF9E9E9E';
    }
  }
}