import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/theme.dart';
import '../core/constants/gags_constants.dart';
import '../core/services/gags_calculator.dart';
import '../core/services/pdf_report_service.dart';
import '../core/services/recommendation_service.dart';
import '../core/services/tflite_inference_service.dart';
import '../models/skin_analysis.dart';
import '../widgets/gags_education_sheet.dart';
import '../widgets/face_diagram_widget.dart';

class ResultPage extends StatefulWidget {
  final SkinAnalysisResult result;

  /// Data GAGS mentah dan rekomendasi dari alur pemindaian, dipakai untuk
  /// menyusun laporan PDF dan tampilan hasil yang lebih detail (grafik,
  /// peta keparahan, rekomendasi personal). Bernilai null kalau halaman ini
  /// dibuka dari riwayat lama yang cuma menyimpan ringkasan
  /// (SkinAnalysisResult) tanpa data mentahnya -- bagian-bagian itu
  /// disembunyikan pada kasus itu.
  final GagsResult? hasilGags;
  final Rekomendasi? rekomendasi;

  /// Deteksi mentah per zona wajah, dipakai untuk grafik jumlah lesi per
  /// jenis dan skor keyakinan rata-rata model. Opsional dengan alasan sama
  /// seperti [hasilGags].
  final Map<FaceZone, List<Deteksi>>? deteksiPerZona;

  const ResultPage({
    super.key,
    required this.result,
    this.hasilGags,
    this.rekomendasi,
    this.deteksiPerZona,
  });

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  final PdfReportService _pdfService = PdfReportService();
  bool _sedangEkspor = false;
  int _currentImageIndex = 0;

  SkinAnalysisResult get result => widget.result;

  List<Deteksi> get _semuaDeteksiAktif {
    final peta = widget.deteksiPerZona;
    if (peta == null) return const [];
    return peta.values
        .expand((list) => list)
        .where((d) => GagsClasses.indeksKelasGags.contains(d.kelasIndeks))
        .toList();
  }

  Map<int, int> get _jumlahPerKelas {
    final hasil = <int, int>{for (final i in GagsClasses.indeksKelasGags) i: 0};
    for (final d in _semuaDeteksiAktif) {
      hasil[d.kelasIndeks] = (hasil[d.kelasIndeks] ?? 0) + 1;
    }
    return hasil;
  }

  double? get _rataRataKeyakinan {
    final deteksi = _semuaDeteksiAktif;
    if (deteksi.isEmpty) return null;
    final total = deteksi.fold<double>(0, (acc, d) => acc + d.keyakinan);
    return (total / deteksi.length) * 100;
  }

  Future<void> _eksporPdf() async {
    final hasilGags = widget.hasilGags;
    final rekomendasi = widget.rekomendasi;
    if (hasilGags == null || rekomendasi == null || _sedangEkspor) return;

    setState(() => _sedangEkspor = true);
    try {
      final doc = await _pdfService.buatLaporan(
        hasilGags: hasilGags,
        rekomendasi: rekomendasi,
        tanggalPindai: result.createdAt,
      );
      await _pdfService.bagikanLaporan(doc);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangEkspor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<String> imagePaths =
        result.imageUrl.split('|').where((s) => s.isNotEmpty).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // --- COLLAPSIBLE APP BAR with image ---
          SliverAppBar(
            expandedHeight: 300.h,
            pinned: true,
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primary,
            elevation: 0,
            leading: Container(
              margin: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
              ),
            ),
            actions: [
              Container(
                margin: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.info_outline, color: Colors.white, size: 18),
                  onPressed: () => showGagsEducationSheet(context),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: _buildImageHeader(imagePaths),
              title: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.40),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  'Hasil DermaLens AI',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              centerTitle: true,
            ),
          ),

          // --- CONTENT ---
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SCORE CARD
                  _buildScoreCard(context),
                  SizedBox(height: 16.h),

                  // AI CONFIDENCE
                  if (_rataRataKeyakinan != null) ...[
                    _buildKeyakinanCard(),
                    SizedBox(height: 16.h),
                  ],

                  // LESI CHART
                  if (_semuaDeteksiAktif.isNotEmpty) ...[
                    _buildLesiChartCard(),
                    SizedBox(height: 16.h),
                  ],

                  // PETA KEPARAHAN
                  if (widget.hasilGags != null) ...[
                    _buildPetaKeparahanCard(),
                    SizedBox(height: 24.h),
                  ],

                  // DETAIL ANALISIS — Dropdown / Accordion
                  _buildDetailAnalisisDropdown(),
                  SizedBox(height: 16.h),

                  // SEBARAN LESI PER ZONA (hanya jika data deteksi tersedia)
                  if (widget.deteksiPerZona != null &&
                      widget.deteksiPerZona!.isNotEmpty) ...[
                    _buildSebaranLesiPerZona(),
                    SizedBox(height: 24.h),
                  ] else
                    SizedBox(height: 8.h),

                  // REKOMENDASI
                  if (widget.rekomendasi != null) ...[
                    _buildRekomendasiPersonal(widget.rekomendasi!),
                    SizedBox(height: 24.h),
                  ],

                  // EXPORT PDF
                  if (widget.hasilGags != null && widget.rekomendasi != null) ...[
                    _buildEksporPdfButton(),
                    SizedBox(height: 12.h),
                  ],

                  // DONE BUTTON
                  _buildDoneButton(context),
                  SizedBox(height: 32.h),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  IMAGE HEADER
  // ============================================================
  Widget _buildImageHeader(List<String> paths) {
    if (paths.isEmpty) {
      return Container(
        color: AppColors.backgroundDark,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.broken_image_outlined,
                  size: 50.sp, color: AppColors.textMuted),
              SizedBox(height: 8.h),
              Text('Gambar tidak ditemukan', style: AppTypography.bodySmall),
            ],
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: paths.length,
          onPageChanged: (index) => setState(() => _currentImageIndex = index),
          itemBuilder: (context, index) {
            final file = File(paths[index]);
            final exists = file.existsSync();
            return GestureDetector(
              onTap: () {
                if (exists) _showFullScreenImage(context, file);
              },
              child: exists
                  ? Image.file(file, fit: BoxFit.cover)
                  : Container(
                      color: AppColors.backgroundDark,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined,
                            size: 50.sp, color: AppColors.textMuted),
                      ),
                    ),
            );
          },
        ),

        // Gradient overlay bottom
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 80.h,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.5),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Dots indicator
        if (paths.length > 1)
          Positioned(
            bottom: 16.h,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(paths.length, (index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: EdgeInsets.symmetric(horizontal: 3.w),
                  width: _currentImageIndex == index ? 16.w : 6.w,
                  height: 6.w,
                  decoration: BoxDecoration(
                    color: _currentImageIndex == index
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                );
              }),
            ),
          ),

        // Counter badge
        if (paths.length > 1)
          Positioned(
            top: 60.h,
            right: 16.w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                '${_currentImageIndex + 1} / ${paths.length}',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.sp),
              ),
            ),
          ),
      ],
    );
  }

  void _showFullScreenImage(BuildContext context, File file) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              panEnabled: true,
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.file(file,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity),
            ),
            Positioned(
              top: 48.h,
              right: 16.w,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 24),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  //  SCORE CARD — Hero dengan gradient
  // ============================================================
  Widget _buildScoreCard(BuildContext context) {
    final score = result.overallScore;
    final maxScore = 32;
    final progress = score / maxScore;

    return Container(
      padding: EdgeInsets.all(22.w),
      decoration: AppStyles.heroCard(radius: 24.r),
      child: Row(
        children: [
          // Left: Score info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keparahan Jerawat',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.white.withValues(alpha: 0.70),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  result.status,
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Text(
                      'Skor GAGS: ',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.white.withValues(alpha: 0.70),
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '$score',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          TextSpan(
                            text: '/$maxScore',
                            style: TextStyle(
                              fontSize: 13.sp,
                              color: Colors.white.withValues(alpha: 0.60),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Right: Circular arc score
          SizedBox(
            width: 90.w,
            height: 90.w,
            child: CustomPaint(
              painter: _ArcScorePainter(
                progress: progress,
                trackColor: Colors.white.withValues(alpha: 0.18),
                progressColor: const Color(0xFF74C69D),
                strokeWidth: 8,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$score',
                      style: TextStyle(
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      'pts',
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: Colors.white.withValues(alpha: 0.65),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  AI CONFIDENCE CARD
  // ============================================================
  Widget _buildKeyakinanCard() {
    final keyakinan = _rataRataKeyakinan ?? 0;
    final pct = keyakinan.round();

    Color indicatorColor;
    String levelText;
    if (pct >= 80) {
      indicatorColor = AppColors.success;
      levelText = 'Sangat Tinggi';
    } else if (pct >= 60) {
      indicatorColor = AppColors.accentOrange;
      levelText = 'Cukup Baik';
    } else {
      indicatorColor = AppColors.error;
      levelText = 'Rendah';
    }

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: AppStyles.elevatedCard(radius: 18.r),
      child: Row(
        children: [
          // Circular gauge
          SizedBox(
            width: 64.w,
            height: 64.w,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(64.w, 64.w),
                  painter: _ArcScorePainter(
                    progress: keyakinan / 100,
                    trackColor: AppColors.borderLight,
                    progressColor: indicatorColor,
                    strokeWidth: 6,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Tingkat Kepercayaan AI',
                      style: AppTypography.heading3,
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8.w, vertical: 3.h),
                      decoration: BoxDecoration(
                        color: indicatorColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        levelText,
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: indicatorColor,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  'Rata-rata keyakinan model atas seluruh lesi yang terdeteksi.',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  LESI CHART
  // ============================================================
  Widget _buildLesiChartCard() {
    final jumlah = _jumlahPerKelas;
    final labels = ['Komedo', 'Papul', 'Pustul', 'Nodul'];
    final colors = [
      AppColors.accentMint,
      AppColors.accentOrange,
      const Color(0xFFE07A00),
      AppColors.error,
    ];
    final maxY = (jumlah.values.isEmpty ? 0 : jumlah.values.reduce((a, b) => a > b ? a : b))
        .toDouble()
        .clamp(1, double.infinity);
    final totalLesi = jumlah.values.fold<int>(0, (a, b) => a + b);

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: AppStyles.elevatedCard(radius: 18.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Lesi Terdeteksi', style: AppTypography.heading3),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  gradient: AppColors.cardGradient,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  '$totalLesi lesi',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          SizedBox(
            height: 145.h,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.3,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (v) => FlLine(
                    color: AppColors.borderLight,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                        return Padding(
                          padding: EdgeInsets.only(top: 8.h),
                          child: Text(labels[i],
                              style: AppTypography.caption
                                  .copyWith(fontWeight: FontWeight.w600)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(4, (i) {
                  final v = (jumlah[i] ?? 0).toDouble();
                  return BarChartGroupData(x: i, barRods: [
                    BarChartRodData(
                      toY: v,
                      color: colors[i],
                      width: 28.w,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(8.r),
                        topRight: Radius.circular(8.r),
                      ),
                    ),
                  ]);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  PETA KEPARAHAN
  // ============================================================
  Widget _buildPetaKeparahanCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: AppStyles.elevatedCard(radius: 18.r),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 4.w,
                height: 18.h,
                decoration: BoxDecoration(
                  gradient: AppColors.cardGradient,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              SizedBox(width: 10.w),
              Text('Peta Keparahan Jerawat', style: AppTypography.heading3),
            ],
          ),
          SizedBox(height: 16.h),
          FaceDiagramWidget(hasilGags: widget.hasilGags!),
        ],
      ),
    );
  }

  // ============================================================
  //  REKOMENDASI PERSONAL
  // ============================================================
  Widget _buildRekomendasiPersonal(Rekomendasi rekomendasi) {
    final kategori = <_KategoriRekomendasi>[
      _KategoriRekomendasi('Rutinitas Pagi', Icons.wb_sunny_rounded,
          AppColors.accentOrange, rekomendasi.rutinitasPagi),
      _KategoriRekomendasi('Rutinitas Malam', Icons.nightlight_round,
          AppColors.primary, rekomendasi.rutinitasMalam),
      _KategoriRekomendasi('Dihindari', Icons.block_rounded,
          AppColors.error, rekomendasi.dihindari),
      _KategoriRekomendasi('Saran Umum', Icons.tips_and_updates_rounded,
          AppColors.secondary, rekomendasi.saranUmum),
    ].where((k) => k.item.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4.w,
              height: 20.h,
              decoration: BoxDecoration(
                gradient: AppColors.cardGradient,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(width: 10.w),
            Text('Rekomendasi Personal', style: AppTypography.heading2),
          ],
        ),
        SizedBox(height: 10.h),
        Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            gradient: AppColors.mintGradient,
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded,
                  color: AppColors.primaryDark, size: 18.sp),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  rekomendasi.ringkasan,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),

        if (kategori.isEmpty)
          ...rekomendasi.langkahPerawatan.map((langkah) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_rounded,
                        size: 16.sp, color: AppColors.primary),
                    SizedBox(width: 8.w),
                    Expanded(child: Text(langkah, style: AppTypography.bodyMedium)),
                  ],
                ),
              ))
        else
          ...kategori.map(_buildKategoriCard),

        if (rekomendasi.sarankanKonsultasiDokter) ...[
          SizedBox(height: 4.h),
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.18),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.medical_services_rounded,
                      size: 18.sp, color: AppColors.error),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Konsultasi Dokter Kulit',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Kondisi ini sebaiknya dikonsultasikan ke dokter kulit untuk penanganan lebih lanjut.',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.error.withValues(alpha: 0.80),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildKategoriCard(_KategoriRekomendasi k) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: AppStyles.elevatedCard(radius: 16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header kategori
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: k.warna.withValues(alpha: 0.08),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(7.w),
                  decoration: BoxDecoration(
                    color: k.warna.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(9.r),
                  ),
                  child: Icon(k.ikon, size: 16.sp, color: k.warna),
                ),
                SizedBox(width: 10.w),
                Text(k.judul, style: AppTypography.heading3),
              ],
            ),
          ),

          // Items
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: k.item.map((teks) => Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: EdgeInsets.only(top: 6.h),
                      width: 6.w,
                      height: 6.w,
                      decoration: BoxDecoration(
                        color: k.warna,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(teks, style: AppTypography.bodyMedium),
                    ),
                  ],
                ),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  DETAIL ANALISIS — DROPDOWN / ACCORDION
  // ============================================================
  Widget _buildDetailAnalisisDropdown() {
    return Container(
      decoration: AppStyles.elevatedCard(radius: 18.r),
      clipBehavior: Clip.hardEdge,
      child: Theme(
        // Hapus divider bawaan ExpansionTile
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
          childrenPadding: EdgeInsets.zero,
          expandedAlignment: Alignment.topLeft,
          // ── HEADER ──
          leading: Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              gradient: AppColors.cardGradient,
              borderRadius: BorderRadius.circular(11.r),
            ),
            child: Icon(Icons.analytics_rounded,
                color: Colors.white, size: 18.sp),
          ),
          title: Text('Detail Analisis AI', style: AppTypography.heading3),
          subtitle: Text(
            result.metrics.isEmpty
                ? 'Tidak ada data'
                : '${result.metrics.length} parameter dianalisis',
            style: AppTypography.caption,
          ),
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.textMuted,
          // ── CONTENT ──
          children: [
            Divider(height: 1, color: AppStyles.borderMuted),
            if (result.metrics.isEmpty)
              Padding(
                padding: EdgeInsets.all(20.w),
                child: Center(
                  child: Text('Data analisis tidak tersedia',
                      style: AppTypography.bodyMedium),
                ),
              )
            else
              Column(
                children: [
                  for (int i = 0; i < result.metrics.length; i++) ...[
                    _buildDetailRow(result.metrics[i]),
                    if (i != result.metrics.length - 1)
                      Divider(
                        height: 1,
                        color: AppStyles.borderMuted,
                        indent: 16.w,
                        endIndent: 16.w,
                      ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ── DETAIL ROW (dipakai oleh dropdown) ──
  Widget _buildDetailRow(SkinMetric metric) {
    final Color metricColor = metric.displayColor;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: Row(
        children: [
          Container(
            width: 4.w,
            height: 16.h,
            decoration: BoxDecoration(
              color: metricColor,
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              metric.label,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: metricColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              metric.status,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: metricColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  SEBARAN LESI PER ZONA — papul/pustul ada di mana
  // ============================================================
  Widget _buildSebaranLesiPerZona() {
    final peta = widget.deteksiPerZona!;

    // Zona yang punya lesi aktif saja
    final zonaAktif = GagsConstants.urutanZona.where((zona) {
      final list = peta[zona] ?? [];
      return list.any(
          (d) => GagsClasses.indeksKelasGags.contains(d.kelasIndeks));
    }).toList();

    if (zonaAktif.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Judul section
        Row(
          children: [
            Container(
              width: 4.w,
              height: 20.h,
              decoration: BoxDecoration(
                gradient: AppColors.cardGradient,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(width: 10.w),
            Text('Sebaran Lesi per Zona', style: AppTypography.heading2),
          ],
        ),
        SizedBox(height: 6.h),
        Text(
          'Jenis lesi yang terdeteksi di tiap area wajah',
          style: AppTypography.bodySmall,
        ),
        SizedBox(height: 12.h),

        // Card per zona
        ...zonaAktif.map((zona) => _buildZonaLesiCard(zona, peta[zona] ?? [])),
      ],
    );
  }

  Widget _buildZonaLesiCard(FaceZone zona, List<Deteksi> deteksi) {
    // Filter hanya lesi aktif GAGS
    final lesiAktif = deteksi
        .where((d) => GagsClasses.indeksKelasGags.contains(d.kelasIndeks))
        .toList();

    if (lesiAktif.isEmpty) return const SizedBox.shrink();

    // Hitung jumlah per kelas
    final Map<int, int> jumlahPerKelas = {};
    for (final d in lesiAktif) {
      jumlahPerKelas[d.kelasIndeks] = (jumlahPerKelas[d.kelasIndeks] ?? 0) + 1;
    }

    // Tentukan warna header berdasarkan grade tertinggi
    int gradeTertinggi = 0;
    for (final idx in jumlahPerKelas.keys) {
      final g = GagsClasses.gradeKelasGags[idx] ?? 0;
      if (g > gradeTertinggi) gradeTertinggi = g;
    }
    final headerColor = _gradeColor(gradeTertinggi);

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: AppStyles.elevatedCard(radius: 16.r),
      clipBehavior: Clip.hardEdge,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          childrenPadding: EdgeInsets.zero,
          // ── HEADER ZONA ──
          leading: Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: headerColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                  color: headerColor.withValues(alpha: 0.30), width: 1),
            ),
            child: Center(
              child: Text(
                _zonaEmoji(zona),
                style: TextStyle(fontSize: 16.sp),
              ),
            ),
          ),
          title: Text(zona.label, style: AppTypography.heading3),
          subtitle: Text(
            '${lesiAktif.length} lesi · Grade $gradeTertinggi',
            style: TextStyle(
              fontSize: 11.sp,
              color: headerColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.textMuted,
          // ── CHIPS LESI ──
          children: [
            Divider(height: 1, color: AppStyles.borderMuted),
            Padding(
              padding: EdgeInsets.all(14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Chips per jenis lesi
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: jumlahPerKelas.entries.map((entry) {
                      final idx = entry.key;
                      final jumlah = entry.value;
                      final grade = GagsClasses.gradeKelasGags[idx] ?? 0;
                      final color = _gradeColor(grade);
                      final nama = _kapitalisasiLesi(GagsClasses.namaKelas(idx));

                      return Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                              color: color.withValues(alpha: 0.30), width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8.w,
                              height: 8.w,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              nama,
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: color,
                              ),
                            ),
                            SizedBox(width: 4.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 6.w, vertical: 1.h),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                '$jumlah',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                  // Info grade tertinggi
                  SizedBox(height: 10.h),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded,
                            size: 13.sp, color: AppColors.textSecondary),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'Lesi dominan: ${_kapitalisasiLesi(GagsClasses.namaKelas(_dominantClass(jumlahPerKelas)))} '
                            '(Grade ${GagsClasses.gradeKelasGags[_dominantClass(jumlahPerKelas)] ?? 0})',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HELPERS ──
  Color _gradeColor(int grade) {
    switch (grade) {
      case 0: return const Color(0xFFB0BEC5);
      case 1: return AppColors.accentMint;
      case 2: return AppColors.accentOrange;
      case 3: return const Color(0xFFE07A00);
      case 4:
      default: return AppColors.error;
    }
  }

  String _zonaEmoji(FaceZone zona) {
    switch (zona) {
      case FaceZone.dahi:     return '👆';
      case FaceZone.pipiKanan: return '👈';
      case FaceZone.pipiKiri:  return '👉';
      case FaceZone.hidung:    return '👃';
      case FaceZone.dagu:      return '👇';
    }
  }

  String _kapitalisasiLesi(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');
  }

  /// Kelas dengan grade tertinggi (bukan jumlah terbanyak) sebagai dominan
  int _dominantClass(Map<int, int> jumlahPerKelas) {
    int bestIdx = jumlahPerKelas.keys.first;
    int bestGrade = 0;
    for (final idx in jumlahPerKelas.keys) {
      final g = GagsClasses.gradeKelasGags[idx] ?? 0;
      if (g > bestGrade) {
        bestGrade = g;
        bestIdx = idx;
      }
    }
    return bestIdx;
  }


  // ============================================================
  //  BUTTONS
  // ============================================================
  Widget _buildEksporPdfButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(color: AppColors.primary, width: 1.5),
          padding: EdgeInsets.symmetric(vertical: 14.h),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r)),
        ),
        onPressed: _sedangEkspor ? null : _eksporPdf,
        icon: _sedangEkspor
            ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary),
              )
            : Icon(Icons.picture_as_pdf_rounded, size: 18.sp),
        label: Text(
          _sedangEkspor ? 'Menyusun PDF...' : 'Ekspor Laporan PDF',
          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildDoneButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 15.h),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r)),
            elevation: 0,
            shadowColor: Colors.transparent,
          ),
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          icon: const Icon(Icons.home_rounded, size: 20),
          label: Text(
            'Selesai & Kembali ke Beranda',
            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  ARC SCORE PAINTER
// ============================================================
class _ArcScorePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  const _ArcScorePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    const startAngle = -math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    // Track arc
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        trackPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle * progress.clamp(0.0, 1.0),
        false,
        progressPaint);
  }

  @override
  bool shouldRepaint(covariant _ArcScorePainter old) =>
      old.progress != progress;
}

/// Satu kartu kategori pada bagian Rekomendasi Personal.
class _KategoriRekomendasi {
  final String judul;
  final IconData ikon;
  final Color warna;
  final List<String> item;

  const _KategoriRekomendasi(this.judul, this.ikon, this.warna, this.item);
}