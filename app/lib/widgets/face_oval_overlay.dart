// lib/widgets/face_oval_overlay.dart
//
// Panduan siluet wajah pada layar kamera Multi-Zone Scan, agar jarak dan
// proporsi pengambilan gambar tetap konsisten antar zona (Subbab 1.3).

import 'package:flutter/material.dart';

import 'package:mobileapp_skripsi/core/theme.dart';

class FaceOvalOverlay extends StatelessWidget {
  /// Ditandai true saat wajah pengguna sudah berada pada posisi yang tepat
  /// (mis. dari hasil deteksi wajah), untuk mengubah warna siluet.
  final bool posisiTepat;

  const FaceOvalOverlay({super.key, this.posisiTepat = false});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _FaceOvalPainter(
          warna: posisiTepat ? AppColors.secondary : Colors.white,
        ),
      ),
    );
  }
}

class _FaceOvalPainter extends CustomPainter {
  final Color warna;

  _FaceOvalPainter({required this.warna});

  @override
  void paint(Canvas canvas, Size size) {
    final ovalRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2.4),
      width: size.width * 0.72,
      height: size.width * 0.72 * 1.35,
    );

    // Lapisan gelap transparan di luar siluet, agar area wajah lebih jelas.
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;

    final paintLatar = Paint()..color = Colors.black.withValues(alpha: 0.45);
    canvas.drawPath(path, paintLatar);

    final paintGaris = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = warna;
    canvas.drawOval(ovalRect, paintGaris);
  }

  @override
  bool shouldRepaint(covariant _FaceOvalPainter oldDelegate) {
    return oldDelegate.warna != warna;
  }
}
