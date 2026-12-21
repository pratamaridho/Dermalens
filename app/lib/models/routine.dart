import 'package:flutter/material.dart';

class Routine {
  final int id;
  final IconData icon;
  final String title;
  final String subtitle;
  bool isCompleted; // Tidak final, karena akan diubah saat diceklis

  Routine({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.isCompleted = false,
  });
}