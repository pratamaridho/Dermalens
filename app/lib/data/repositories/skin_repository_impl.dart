import '../../models/skin_analysis.dart';
import '../../domain/repositories/skin_repository.dart';
import '../../services/skin_api_service.dart';
import '../../services/local_storage_service.dart';

class SkinRepositoryImpl implements ISkinRepository {
  final SkinApiService apiService;
  final LocalStorageService storageService;

  SkinRepositoryImpl(this.apiService, this.storageService);

  // Fungsi yang sudah ada sebelumnya (Analisis)
  @override
  Future<SkinAnalysisResult> analyzeSkin(String imagePath) async {
    // ... kodingan analyze kamu ...
    return SkinAnalysisResult(
      id: "scan_now",
      createdAt: DateTime.now(),
      imageUrl: imagePath,
      overallScore: 85,
      status: "Sangat Baik",
      metrics: [],
    );
  }

  // REVISI: Fungsi History (Pastikan di dalam class dan pakai @override)
  @override
  Future<List<SkinAnalysisResult>> getAnalysisHistory() async {
    // Simulasi delay jaringan/database
    await Future.delayed(const Duration(seconds: 1)); 
    
    return [
      SkinAnalysisResult(
        id: "1",
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        imageUrl: "", 
        overallScore: 85,
        status: "Sangat Baik",
        metrics: [],
      ),
      SkinAnalysisResult(
        id: "2",
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
        imageUrl: "",
        overallScore: 78,
        status: "Cukup",
        metrics: [],
      ),
      SkinAnalysisResult(
        id: "3",
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
        imageUrl: "",
        overallScore: 70,
        status: "Butuh Perhatian",
        metrics: [],
      ),
    ];
  }

  @override
  Future<void> deleteHistory(String id) async {
    // Mock deletion
  }

  @override
  Future<void> clearHistory() async {
    // Mock deletion
  }
}