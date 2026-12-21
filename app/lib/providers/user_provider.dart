import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/local_storage_service.dart';
import '../injection_container.dart' as di;

class UserProvider with ChangeNotifier {
  UserModel? _user;
  UserModel? get user => _user;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final LocalStorageService _localStorageService = di.sl<LocalStorageService>();

  UserProvider() {
    _initUser();
  }

  Future<void> _initUser() async {
    final savedProfile = await _localStorageService.getProfile();
    if (savedProfile != null) {
      _user = savedProfile;
    } else {
      // Profil default untuk pengguna baru (app tanpa akun/login)
      _user = UserModel(
        id: LocalStorageService.localUserId,
        name: 'Pengguna',
        email: '',
      );
    }
    notifyListeners();
  }

  // Simpan perubahan profil ke penyimpanan lokal
  Future<bool> updateProfile(UserModel updatedUser) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userToSave = updatedUser.copyWith(id: LocalStorageService.localUserId);
      await _localStorageService.saveProfile(userToSave);
      _user = userToSave;
      return true;
    } catch (e) {
      debugPrint('Gagal update profil: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setUser(UserModel user) {
    _user = user;
    notifyListeners();
  }
}
