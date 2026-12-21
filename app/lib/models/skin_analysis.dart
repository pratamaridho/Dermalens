import 'package:flutter/material.dart';

class SkinAnalysisResult {
  final String id;
  final DateTime createdAt;
  final String imageUrl;
  final int overallScore;
  final String status;
  final List<SkinMetric> metrics;

  SkinAnalysisResult({
    required this.id,
    required this.createdAt,
    required this.imageUrl,
    required this.overallScore,
    required this.status,
    required this.metrics,
  });

  factory SkinAnalysisResult.fromJson(Map<String, dynamic> json) {
    return SkinAnalysisResult(
      id: json['id']?.toString() ?? '',
      // Gunakan tryParse untuk mengantisipasi format tanggal yang salah dari API
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      imageUrl: json['image_url'] ?? '',
      overallScore: (json['overall_score'] ?? 0).toInt(),
      status: json['status'] ?? 'Unknown',
      metrics: (json['metrics'] as List?)
              ?.map((m) => SkinMetric.fromJson(m))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'created_at': createdAt.toIso8601String(),
      'image_url': imageUrl,
      'overall_score': overallScore,
      'status': status,
      'metrics': metrics.map((m) => m.toJson()).toList(),
    };
  }
}

class SkinMetric {
  final String label;
  final String status;
  final double value;
  final String colorHex;

  SkinMetric({
    required this.label,
    required this.status,
    required double value,
    required this.colorHex,
  }) : value = value.clamp(0.0, 1.0);

  // Helper method untuk mengubah String Hex menjadi Objek Color Flutter secara langsung
  Color get displayColor {
    try {
      // Menangani format hex seperti "FF2196F3" atau "#2196F3"
      String hex = colorHex.replaceAll('#', '');
      if (hex.length == 6) hex = 'FF$hex'; // Tambahkan alpha jika hanya 6 digit
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return Colors.grey; // Warna default jika parsing gagal
    }
  }

  factory SkinMetric.fromJson(Map<String, dynamic> json) {
    return SkinMetric(
      label: json['label'] ?? "Unknown",
      status: json['status'] ?? "-",
      // Mengantisipasi jika API mengirim int padahal kita butuh double
      value: (json['value'] ?? 0.0).toDouble(),
      colorHex: json['color_hex'] ?? "FF000000",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'status': status,
      'value': value,
      'color_hex': colorHex,
    };
  }
}