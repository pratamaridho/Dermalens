import 'package:flutter/material.dart';
import '../models/skin_analysis.dart';
import '../domain/repositories/skin_repository.dart';

// 1. Enum untuk menangani State UI (Loading, Error, Empty)
enum MonitoringState { initial, loading, loaded, error, empty }

class MonitoringProvider extends ChangeNotifier {
  final ISkinRepository _repository;

  MonitoringProvider(this._repository);

  // --- STATE VARIABLES ---
  List<SkinAnalysisResult> _history = [];
  MonitoringState _state = MonitoringState.initial;
  String _errorMessage = '';

  // --- GETTERS ---
  List<SkinAnalysisResult> get history => _history;
  MonitoringState get state => _state;
  String get errorMessage => _errorMessage;

  // Shortcut untuk mengambil hasil scan terbaru (untuk Beranda)
  SkinAnalysisResult? get latestResult => _history.isNotEmpty ? _history.first : null;

  // --- LOGIC: AMBIL DATA DARI REPOSITORY ---
  Future<void> fetchHistory() async {
    _state = MonitoringState.loading;
    notifyListeners();

    try {
      // Di sini Repository bisa mengambil dari API atau Local Cache
      final results = await _repository.getAnalysisHistory();
      
      if (results.isEmpty) {
        _state = MonitoringState.empty;
      } else {
        _history = results;
        // Urutkan berdasarkan tanggal terbaru
        _history.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _state = MonitoringState.loaded;
      }
    } catch (e) {
      _state = MonitoringState.error;
      _errorMessage = "Gagal mengambil data: ${e.toString()}";
    }

    notifyListeners();
  }

  // --- LOGIC: INTEGRASI AI PIPELINE ---
  // Fungsi ini dipanggil setelah ScanPage berhasil mendapatkan hasil dari AI
  void addScanResult(SkinAnalysisResult result) {
    _history.insert(0, result); // Masukkan ke urutan paling atas
    _state = MonitoringState.loaded;
    
    // TODO: Di sini nanti panggil LocalStorageService().save(result)
    // Agar data tetap ada saat aplikasi dibuka offline
    
    notifyListeners(); // Memicu UI (Dashboard & Monitoring) untuk update otomatis
  }

  // --- LOGIC: DELETE DATA ---
  Future<void> deleteHistory(String id) async {
    await _repository.deleteHistory(id);
    _history.removeWhere((item) => item.id == id);
    if (_history.isEmpty) {
      _state = MonitoringState.empty;
    }
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _repository.clearHistory();
    _history.clear();
    _state = MonitoringState.empty;
    notifyListeners();
  }

  // --- LOGIC: REFRESH DATA ---
  Future<void> refresh() async {
    await fetchHistory();
  }
}