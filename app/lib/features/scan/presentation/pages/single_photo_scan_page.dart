// lib/features/scan/presentation/pages/single_photo_scan_page.dart
//
// Alur pemindaian alternatif: SATU foto wajah utuh, bukan lima foto per
// zona seperti MultiZoneScanPage. Zona wajah ditentukan otomatis lewat
// FaceZoneService (Google ML Kit Face Mesh, on-device), lalu tiap lesi hasil
// deteksi YOLOv8 diproyeksikan ke zona yang sesuai berdasarkan posisinya --
// pola yang sama dengan "keypoints detection -> projection" pada pipeline
// computer vision pada umumnya, diterapkan ke wajah alih-alih lapangan.
//
// STATUS: EKSPERIMENTAL. Belum disambungkan ke main.dart atau Dashboard.
// Perlu diuji manual di perangkat Android sungguhan dulu -- terutama arah
// pemetaan pipi kiri/kanan pada FaceZoneService, yang sifatnya asumsi dan
// baru bisa dipastikan benar lewat pengujian nyata dengan kamera depan.
// Alur MultiZoneScanPage yang sudah teruji TETAP menjadi alur utama sampai
// halaman ini dinyatakan berfungsi baik.

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image/image.dart' as img;

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';
import 'package:mobileapp_skripsi/core/services/face_zone_service.dart';
import 'package:mobileapp_skripsi/core/services/gags_calculator.dart';
import 'package:mobileapp_skripsi/core/services/image_quality_service.dart';
import 'package:mobileapp_skripsi/core/services/recommendation_service.dart';
import 'package:mobileapp_skripsi/core/services/tflite_inference_service.dart';
import 'package:mobileapp_skripsi/core/theme.dart';
import 'package:mobileapp_skripsi/models/skin_analysis.dart';
import 'package:mobileapp_skripsi/pages/result_page.dart';
import 'package:mobileapp_skripsi/widgets/face_oval_overlay.dart';

class SinglePhotoScanPage extends StatefulWidget {
  const SinglePhotoScanPage({super.key});

  @override
  State<SinglePhotoScanPage> createState() => _SinglePhotoScanPageState();
}

class _SinglePhotoScanPageState extends State<SinglePhotoScanPage>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _kameraSiap = false;
  bool _sedangMemproses = false;
  String? _pesanStatus;

  final ImageQualityService _kualitasService = ImageQualityService();
  final TfliteInferenceService _inferensiService = TfliteInferenceService();
  final FaceZoneService _zonaService = FaceZoneService();
  final GagsCalculator _gagsCalculator = GagsCalculator();
  final RecommendationService _rekomendasiService = RecommendationService();

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addObserver(this);
    _inisialisasiKamera();
    _inferensiService.init();
  }

  Future<void> _inisialisasiKamera() async {
    try {
      final kameraTersedia = await availableCameras();
      if (kameraTersedia.isEmpty) return;

      final kameraDepan = kameraTersedia.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.front,
        orElse: () => kameraTersedia.first,
      );

      _controller = CameraController(
        kameraDepan,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _controller!.initialize();
      if (mounted) setState(() => _kameraSiap = true);
    } catch (e) {
      _tampilkanError('Kamera error: $e');
    }
  }

  Future<void> _ambilDanProses() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _sedangMemproses) {
      return;
    }

    setState(() {
      _sedangMemproses = true;
      _pesanStatus = 'Memeriksa kualitas citra...';
    });

    try {
      final XFile foto = await _controller!.takePicture();

      final kualitas = await _kualitasService.periksa(foto.path);
      if (!kualitas.layakDiproses) {
        _tampilkanError(kualitas.pesan);
        setState(() {
          _sedangMemproses = false;
          _pesanStatus = null;
        });
        return;
      }

      setState(() => _pesanStatus = 'Mendeteksi wajah...');
      final wajah = await _zonaService.deteksiWajah(foto.path);
      if (wajah == null) {
        _tampilkanError(
          'Wajah tidak terdeteksi. Pastikan wajah terlihat jelas dan '
          'coba lagi.',
        );
        setState(() {
          _sedangMemproses = false;
          _pesanStatus = null;
        });
        return;
      }

      setState(() => _pesanStatus = 'Mendeteksi lesi...');
      final deteksi = await _inferensiService.deteksi(foto.path);

      // Konversi koordinat relatif (0-1) hasil deteksi ke koordinat piksel
      // citra asli, agar bisa dibandingkan dengan kotak wajah yang juga
      // dalam piksel citra asli.
      final bytes = await foto.readAsBytes();
      final citraAsli = img.decodeImage(bytes);
      if (citraAsli == null) {
        _tampilkanError('Gagal membaca citra hasil pemotretan.');
        setState(() {
          _sedangMemproses = false;
          _pesanStatus = null;
        });
        return;
      }

      final Map<FaceZone, List<Deteksi>> deteksiPerZona = {
        for (final zona in GagsConstants.urutanZona) zona: <Deteksi>[],
      };
      for (final d in deteksi) {
        final px = d.cx * citraAsli.width;
        final py = d.cy * citraAsli.height;
        final zona = wajah.zonaUntukTitik(px, py);
        if (zona != null) {
          deteksiPerZona[zona]!.add(d);
        }
      }

      setState(() => _pesanStatus = 'Menghitung skor GAGS...');
      final hasilGags = _gagsCalculator.hitung(deteksiPerZona);
      final rekomendasi = _rekomendasiService.buatRekomendasi(hasilGags);

      final metrics = GagsConstants.urutanZona.map((zona) {
        final z = hasilGags.perZona[zona];
        return SkinMetric(
          label: zona.label,
          status: z != null && z.grade > 0
              ? '${z.kelasDominan ?? '-'} (grade ${z.grade})'
              : 'Tidak ada lesi aktif',
          value: (z?.grade ?? 0) / 4.0,
          colorHex: _warnaHexDariGrade(z?.grade ?? 0),
        );
      }).toList();

      final result = SkinAnalysisResult(
        id: 'scan_${DateTime.now().millisecondsSinceEpoch}',
        createdAt: DateTime.now(),
        imageUrl: foto.path,
        overallScore: hasilGags.skorTotal,
        status: hasilGags.kategori,
        metrics: metrics,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ResultPage(result: result)),
      );

      debugPrint(
        'Rekomendasi (${rekomendasi.kategori}): ${rekomendasi.ringkasan}',
      );
    } catch (e) {
      _tampilkanError('Gagal memproses citra: $e');
      setState(() {
        _sedangMemproses = false;
        _pesanStatus = null;
      });
    }
  }

  String _warnaHexDariGrade(int grade) {
    switch (grade) {
      case 0:
        return 'FF9E9E9E';
      case 1:
        return 'FF40916C';
      case 2:
        return 'FFFF9F1C';
      case 3:
        return 'FFE07A00';
      case 4:
      default:
        return 'FFE63946';
    }
  }

  void _tampilkanError(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan), backgroundColor: AppColors.error),
    );
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _inferensiService.dispose();
    _zonaService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_sedangMemproses,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            _buildPreviewKamera(),
            const FaceOvalOverlay(),
            SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: _sedangMemproses
                          ? null
                          : () => Navigator.pop(context),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: Text(
                      'Posisikan seluruh wajah di dalam bingkai,\n'
                      'lalu ambil satu foto',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 13.sp),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  if (!_sedangMemproses) _buildTombolAmbil(),
                  if (_sedangMemproses) _buildIndikatorProses(),
                  SizedBox(height: 40.h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewKamera() {
    if (!_kameraSiap || _controller == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller!.value.previewSize?.height ?? 1,
          height: _controller!.value.previewSize?.width ?? 1,
          child: CameraPreview(_controller!),
        ),
      ),
    );
  }

  Widget _buildTombolAmbil() {
    return GestureDetector(
      onTap: _ambilDanProses,
      child: Container(
        padding: EdgeInsets.all(5.w),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: Container(
          width: 70.w,
          height: 70.w,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.camera_alt_rounded,
            color: AppColors.primary,
            size: 32.sp,
          ),
        ),
      ),
    );
  }

  Widget _buildIndikatorProses() {
    return Column(
      children: [
        const CircularProgressIndicator(color: Colors.white),
        SizedBox(height: 12.h),
        Text(
          _pesanStatus ?? 'Memproses...',
          style: TextStyle(color: Colors.white, fontSize: 13.sp),
        ),
      ],
    );
  }
}
