import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:mobileapp_skripsi/core/theme.dart';
import 'package:mobileapp_skripsi/providers/notification_provider.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text("Notifikasi", style: TextStyle(color: Colors.black, fontSize: 18.sp)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: () {
              context.read<NotificationProvider>().clearAll();
            },
          )
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.notifications.isEmpty) {
            return Center(
              child: Text(
                "Tidak ada notifikasi",
                style: TextStyle(color: Colors.grey, fontSize: 16.sp),
              ),
            );
          }

          // Mark all as read when page is opened
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (provider.unreadCount > 0) {
              provider.markAllAsRead();
            }
          });

          return ListView.builder(
            padding: EdgeInsets.all(16.w),
            itemCount: provider.notifications.length,
            itemBuilder: (context, index) { 
              final notif = provider.notifications[index];
              return Card(
                margin: EdgeInsets.only(bottom: 12.h),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                color: notif.isRead ? Colors.white : AppColors.primary.withValues(alpha: 0.05),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Icon(Icons.notifications, color: AppColors.primary),
                  ),
                  title: Text(notif.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                  subtitle: Text(notif.message, style: TextStyle(fontSize: 12.sp)),
                  trailing: Text(DateFormat('HH:mm').format(notif.timestamp), style: TextStyle(fontSize: 10.sp, color: Colors.grey)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}