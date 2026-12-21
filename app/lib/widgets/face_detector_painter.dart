import 'package:flutter/material.dart';

class FaceDetectorPainter extends CustomPainter {
  final Rect? faceRect; // Koordinat wajah yang dideteksi
  final Size imageSize; // Ukuran gambar asli dari kamera

  FaceDetectorPainter({
    required this.faceRect,
    required this.imageSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (faceRect == null) return;

    // Kalkulasi perbandingan ukuran kamera dengan ukuran layar HP
    final double scaleX = size.width / imageSize.width;
    final double scaleY = size.height / imageSize.height;

    // Setting gaya garis kotak deteksi
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.greenAccent; // Warna kotak deteksi

    // Gambar kotak di sekeliling wajah
    canvas.drawRect(
      Rect.fromLTRB(
        faceRect!.left * scaleX,
        faceRect!.top * scaleY,
        faceRect!.right * scaleX,
        faceRect!.bottom * scaleY,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(FaceDetectorPainter oldDelegate) {
    return oldDelegate.faceRect != faceRect;
  }
}