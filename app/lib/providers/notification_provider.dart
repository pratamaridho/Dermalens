import 'package:flutter/material.dart';
import 'package:mobileapp_skripsi/models/notification_model.dart';
import 'package:mobileapp_skripsi/services/local_storage_service.dart';

class NotificationProvider extends ChangeNotifier {
  final LocalStorageService _localStorageService;

  NotificationProvider(this._localStorageService);

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> loadNotifications() async {
    _isLoading = true;
    notifyListeners();

    _notifications = await _localStorageService.getNotifications();
    
    _isLoading = false;
    notifyListeners();
  }

  Future<void> markAllAsRead() async {
    await _localStorageService.markAllNotificationsAsRead();
    for (var notif in _notifications) {
      notif.isRead = true;
    }
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _localStorageService.clearNotifications();
    _notifications.clear();
    notifyListeners();
  }
}
