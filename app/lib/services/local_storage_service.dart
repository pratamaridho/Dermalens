import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobileapp_skripsi/models/skin_analysis.dart';
import 'package:mobileapp_skripsi/models/notification_model.dart';
import 'package:mobileapp_skripsi/models/user.dart';

class LocalStorageService {
  static const String _historyKey = 'skin_analysis_history';
  static const String _notificationsKey = 'notifications';
  static const String _profileKey = 'user_profile';

  // ID lokal tetap, karena app sudah tidak pakai akun/login lagi
  static const String localUserId = 'local_user';

  // --- PROFILE ---
  Future<void> saveProfile(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, json.encode(user.toJson()));
  }

  Future<UserModel?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final profileJsonStr = prefs.getString(_profileKey);
    if (profileJsonStr == null) return null;
    return UserModel.fromJson(json.decode(profileJsonStr));
  }

  // --- HISTORY ---
  Future<void> saveHistory(SkinAnalysisResult result) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Get existing history
    final historyJsonStr = prefs.getStringList(_historyKey) ?? [];
    
    // Insert the new result at the beginning
    historyJsonStr.insert(0, json.encode(result.toJson()));
    
    // Save back to prefs
    await prefs.setStringList(_historyKey, historyJsonStr);
  }

  Future<List<SkinAnalysisResult>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJsonStr = prefs.getStringList(_historyKey) ?? [];
    
    return historyJsonStr.map((item) => SkinAnalysisResult.fromJson(json.decode(item))).toList();
  }

  Future<void> deleteHistory(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJsonStr = prefs.getStringList(_historyKey) ?? [];
    
    final updatedHistory = historyJsonStr.where((item) {
      final result = SkinAnalysisResult.fromJson(json.decode(item));
      return result.id != id;
    }).toList();
    
    await prefs.setStringList(_historyKey, updatedHistory);
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  // --- NOTIFICATIONS ---
  Future<void> saveNotification(NotificationModel notification) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Get existing notifications
    final notificationsJsonStr = prefs.getStringList(_notificationsKey) ?? [];
    
    // Insert new notification at the beginning
    notificationsJsonStr.insert(0, json.encode(notification.toJson()));
    
    await prefs.setStringList(_notificationsKey, notificationsJsonStr);
  }

  Future<List<NotificationModel>> getNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final notificationsJsonStr = prefs.getStringList(_notificationsKey) ?? [];
    
    return notificationsJsonStr.map((item) => NotificationModel.fromJson(json.decode(item))).toList();
  }

  Future<void> markAllNotificationsAsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final notificationsJsonStr = prefs.getStringList(_notificationsKey) ?? [];
    
    final updatedNotifications = notificationsJsonStr.map((item) {
      final notif = NotificationModel.fromJson(json.decode(item));
      notif.isRead = true;
      return json.encode(notif.toJson());
    }).toList();
    
    await prefs.setStringList(_notificationsKey, updatedNotifications);
  }
  
  Future<void> clearNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_notificationsKey);
  }
}
