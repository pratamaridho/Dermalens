import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// ============================================================
//  DermaLens — Design System v2.0
//  Modern Clean Green | Premium Skincare App Aesthetic
// ============================================================

class AppColors {
  // --- Primary Green Palette ---
  static const Color primaryDark   = Color(0xFF1B4332); // Deep forest
  static const Color primary       = Color(0xFF2D6A4F); // Emerald core
  static const Color primaryMid    = Color(0xFF40916C); // Mid green
  static const Color secondary     = Color(0xFF52B788); // Sage
  static const Color accentMint    = Color(0xFF74C69D); // Mint accent
  static const Color accentLight   = Color(0xFFB7E4C7); // Light mint
  static const Color backgroundGreen = Color(0xFFD8F3DC); // Softest green bg

  // --- Backgrounds ---
  static const Color background        = Color(0xFFF4F7F5); // Warm off-white
  static const Color backgroundDark    = Color(0xFFECF4EF); // Slightly green tinted
  static const Color surface           = Color(0xFFFFFFFF);
  static const Color surfaceMuted      = Color(0xFFF0F5F2); // Muted green-white
  static const Color surfaceElevated   = Color(0xFFFAFDFB); // Elevated surface

  // --- Accents ---
  static const Color accentOrange   = Color(0xFFFF9F1C);
  static const Color accentAmber    = Color(0xFFFFB347);
  static const Color softPink       = Color(0xFFFFE5EC);
  static const Color error          = Color(0xFFE63946);
  static const Color warning        = Color(0xFFF4A261);
  static const Color success        = Color(0xFF52B788);

  // --- Text ---
  static const Color textPrimary   = Color(0xFF1A2E22); // Deep green-black
  static const Color textSecondary = Color(0xFF5A7A66); // Muted green-grey
  static const Color textMuted     = Color(0xFF9AB4A2); // Very muted

  // --- Borders ---
  static const Color borderLight   = Color(0xFFE8F0EB);
  static const Color borderMuted   = Color(0xFFF0F3F1);

  // ============================================================
  //  GRADIENTS
  // ============================================================

  /// Hero gradient — dipakai di SkinSummaryCard dan header besar
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF1B4332), Color(0xFF2D6A4F), Color(0xFF40916C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.55, 1.0],
  );

  /// Card gradient — untuk kartu secondary
  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF2D6A4F), Color(0xFF52B788)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Mint gradient — lembut untuk background section
  static const LinearGradient mintGradient = LinearGradient(
    colors: [Color(0xFFD8F3DC), Color(0xFFB7E4C7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Primary gradient (alias untuk kompatibilitas)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF2D6A4F), Color(0xFF52B788)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// ============================================================
//  TYPOGRAPHY
// ============================================================
class AppTypography {
  static TextStyle get displayLarge => TextStyle(
    fontSize: 40.sp,
    fontWeight: FontWeight.w900,
    color: AppColors.textPrimary,
    letterSpacing: -1.0,
    height: 1.1,
  );

  static TextStyle get display => TextStyle(
    fontSize: 32.sp,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static TextStyle get heading1 => TextStyle(
    fontSize: 22.sp,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.3,
    height: 1.3,
  );

  static TextStyle get heading2 => TextStyle(
    fontSize: 18.sp,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.2,
  );

  static TextStyle get heading3 => TextStyle(
    fontSize: 15.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: -0.1,
  );

  static TextStyle get bodyLarge => TextStyle(
    fontSize: 15.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.5,
  );

  static TextStyle get bodyMedium => TextStyle(
    fontSize: 13.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static TextStyle get bodySmall => TextStyle(
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  static TextStyle get caption => TextStyle(
    fontSize: 10.sp,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
    letterSpacing: 0.3,
  );

  static TextStyle get label => TextStyle(
    fontSize: 11.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.textMuted,
    letterSpacing: 0.8,
  );
}

// ============================================================
//  STYLES (Box Decorations, Shadows)
// ============================================================
class AppStyles {

  // --- SHADOWS ---

  /// Shadow premium untuk hero card (SkinSummaryCard, ScoreCard)
  static List<BoxShadow> get heroShadow => [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.30),
      blurRadius: 32,
      spreadRadius: 0,
      offset: const Offset(0, 16),
    ),
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.10),
      blurRadius: 8,
      spreadRadius: 0,
      offset: const Offset(0, 4),
    ),
  ];

  /// Shadow ringan untuk kartu standar
  static List<BoxShadow> get subtleShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 16,
      spreadRadius: 0,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.03),
      blurRadius: 4,
      spreadRadius: 0,
      offset: const Offset(0, 1),
    ),
  ];

  /// Shadow legacy (alias)
  static List<BoxShadow> get primaryShadow => heroShadow;

  // --- BOX DECORATIONS ---

  /// Hero card — gradient hijau premium (Skor Kulit, Score Card hasil)
  static BoxDecoration heroCard({double radius = 24}) {
    return BoxDecoration(
      gradient: AppColors.heroGradient,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: heroShadow,
    );
  }

  /// Primary card — putih dengan shadow hijau (untuk elemen krusial)
  static BoxDecoration primaryCard({double radius = 24}) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: heroShadow,
    );
  }

  /// Surface card — putih bersih, shadow sangat ringan
  static BoxDecoration surfaceCard({double radius = 16, Color? color}) {
    return BoxDecoration(
      color: color ?? AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: subtleShadow,
    );
  }

  /// Elevated card — untuk card yang perlu sedikit terangkat
  static BoxDecoration elevatedCard({double radius = 20}) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.borderLight, width: 1),
      boxShadow: subtleShadow,
    );
  }

  /// Muted surface — background chip / icon container
  static BoxDecoration mutedSurface({double radius = 12}) {
    return BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(radius),
    );
  }

  /// Mint surface — background section dengan nuansa hijau lembut
  static BoxDecoration mintSurface({double radius = 20}) {
    return BoxDecoration(
      gradient: AppColors.mintGradient,
      borderRadius: BorderRadius.circular(radius),
    );
  }

  // --- STATIC PROPERTIES (kompatibilitas lama) ---
  static TextStyle heading = AppTypography.heading2.copyWith(color: AppColors.primary);
  static TextStyle sectionTitle = AppTypography.heading3;
  static TextStyle caption = AppTypography.caption;
  static const Color borderMuted  = Color(0xFFF0F3F1);
  static const Color textMuted    = AppColors.textMuted;
}

// ============================================================
//  LOGO WIDGET — DermaLens Brand Mark
// ============================================================

/// Widget logo DermaLens — huruf 'D' stylized dengan aksen daun hijau.
/// Dipakai di header, drawer, dan splash screen.
class DermaLensLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool darkBackground; // true = text putih (untuk drawer/hero)

  const DermaLensLogo({
    super.key,
    this.size = 36,
    this.showText = true,
    this.darkBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = darkBackground ? Colors.white : AppColors.primary;
    final subTextColor = darkBackground
        ? Colors.white.withValues(alpha: 0.75)
        : AppColors.textSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // --- ICON MARK ---
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _DermaLensIconPainter(),
          ),
        ),
        if (showText) ...[
          SizedBox(width: 8.w),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Derma',
                      style: TextStyle(
                        fontSize: (size * 0.50).sp,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                        letterSpacing: -0.5,
                        height: 1.0,
                      ),
                    ),
                    TextSpan(
                      text: 'Lens',
                      style: TextStyle(
                        fontSize: (size * 0.50).sp,
                        fontWeight: FontWeight.w300,
                        color: darkBackground
                            ? Colors.white.withValues(alpha: 0.90)
                            : AppColors.primaryMid,
                        letterSpacing: -0.3,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              if (size > 30)
                Text(
                  'AI Skin Analysis',
                  style: TextStyle(
                    fontSize: (size * 0.24).sp,
                    fontWeight: FontWeight.w500,
                    color: subTextColor,
                    letterSpacing: 0.5,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// CustomPainter untuk icon mark DermaLens:
/// Huruf 'D' stylized dengan aksen daun kecil di sudut kanan atas.
class _DermaLensIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // --- BACKGROUND CIRCLE ---
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1B4332), Color(0xFF40916C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        Radius.circular(w * 0.28),
      ),
      bgPaint,
    );

    // --- HURUF 'D' ---
    final dPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dPath = Path();
    final left = w * 0.28;
    final top = h * 0.22;
    final bottom = h * 0.78;
    final controlX = w * 0.85;

    dPath.moveTo(left, top);
    dPath.lineTo(left, bottom);
    dPath.moveTo(left, top);
    dPath.cubicTo(controlX, top, controlX, bottom, left, bottom);

    canvas.drawPath(dPath, dPaint);

    // --- DAUN KECIL (aksen di pojok kanan atas) ---
    final leafPaint = Paint()
      ..color = const Color(0xFF74C69D)
      ..style = PaintingStyle.fill;

    final leafPath = Path();
    final lx = w * 0.72;
    final ly = h * 0.14;

    leafPath.moveTo(lx, ly + h * 0.12);
    leafPath.cubicTo(
      lx + w * 0.12, ly,
      lx + w * 0.18, ly + h * 0.14,
      lx + w * 0.06, ly + h * 0.18,
    );
    leafPath.close();

    canvas.drawPath(leafPath, leafPaint);

    // Tangkai daun
    final stemPaint = Paint()
      ..color = const Color(0xFF74C69D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(lx + w * 0.06, ly + h * 0.14),
      Offset(lx - w * 0.02, ly + h * 0.24),
      stemPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}