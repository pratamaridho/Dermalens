import 'package:flutter/material.dart';
import '../models/routine.dart';

class RoutineProvider extends ChangeNotifier {
  // 1. Data User (Simulasi API)
  String _userName = "Sarah";
  String get userName => _userName;

  // 2. Data List Rutinitas (Simulasi API/Database)
  final List<Routine> _routines = [
    Routine(id: 1, icon: Icons.water_drop_outlined, title: "Gunakan Toner", subtitle: "Hidrasi kulit sebelum serum"),
    Routine(id: 2, icon: Icons.wb_sunny_outlined, title: "Pakai Sunscreen", subtitle: "SPF 50 wajib buat keluar rumah!"),
    Routine(id: 3, icon: Icons.face_outlined, title: "Cuci Muka", subtitle: "Pastikan wajah bersih dari debu"),
  ];

  // Jumlah total rutinitas awal (untuk progress bar gamifikasi)
  final int _totalRoutines = 3;
  int get totalRoutines => _totalRoutines;

  List<Routine> get routines => _routines;

  // 3. Logika Menghapus berdasarkan ID (Sangat aman dari bug index)
  void removeRoutineById(int id) {
    _routines.removeWhere((routine) => routine.id == id);
    notifyListeners(); // Otomatis mengupdate semua UI yang pakai data ini
  }

  // 4. Simulasi Update Nama User dari API (Nanti bisa dipanggil pas Login)
  void updateUserName(String newName) {
    _userName = newName;
    notifyListeners();
  }
}