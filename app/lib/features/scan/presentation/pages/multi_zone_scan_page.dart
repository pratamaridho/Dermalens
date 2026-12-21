// lib/features/scan/presentation/pages/multi_zone_scan_page.dart
//
// Alur pemindaian lima zona wajah (Multi-Zone Scan) sesuai Subbab 1.3 dan
// Subbab 3.x: kamera perangkat mengambil citra dahi, pipi kanan, pipi kiri,
// hidung, dan dagu secara berurutan dengan panduan siluet wajah, tiap citra
// divalidasi kualitas pencahayaannya, lalu dianalisis dengan model YOLOv8
// on-device. Hasil deteksi tiap zona diolah dengan kerangka GAGS untuk
// menghasilkan skor keparahan jerawat.
//
// Halaman ini adalah alur pemindaian aktif, dipasang lewat rute '/scan' pada
// main.dart dan dipanggil langsung dari Dashboard. Alur lama berbasis satu
// citra + API server (lib/pages/scan_face_page.dart) sudah tidak dipanggil
// dari mana pun dan dibiarkan sebagai referensi, bukan bagian dari alur
// aplikasi yang berjalan.

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mobileapp_skripsi/core/constants/gags_constants.dart';
import 'package:mobileapp_skripsi/core/services/annotated_image_service.dart';
import 'package:mobileapp_skripsi/core/services/gags_calculator.dart';
import 'package:mobileapp_skripsi/core/services/image_quality_service.dart';
import 'package:mobileapp_skripsi/core/services/recommendation_service.dart';
import 'package:mobileapp_skripsi/core/services/tflite_inference_service.dart';
import 'package:mobileapp_skripsi/core/theme.dart';
import 'package:mobileapp_skripsi/models/skin_analysis.dart';
import 'package:mobileapp_skripsi/pages/result_page.dart';
import 'package:mobileapp_skripsi/widgets/face_oval_overlay.dart';
import 'package:mobileapp_skripsi/widgets/zone_label_overlay.dart';

import 'package:mobileapp_skripsi/providers/user_provider.dart';
import 'package:mobileapp_skripsi/providers/monitoring_provider.dart';
import 'package:mobileapp_skripsi/providers/notification_provider.dart';
import 'package:provider/provider.dart';
import 'package:mobileapp_skripsi/injection_container.dart' as di;
import 'package:mobileapp_skripsi/services/local_storage_service.dart';
import 'package:mobileapp_skripsi/models/notification_model.dart';

class MultiZoneScanPage extends StatefulWidget {
  const MultiZoneScanPage({super.key});

  @override
  State<MultiZoneScanPage> createState() => _MultiZoneScanPageState();
}

class _MultiZoneScanPageState extends State<MultiZoneScanPage>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _kameraSiap = false;
  bool _sedangMemproses = false;
  String? _pesanStatus;

  final ImageQualityService _kualitasService = ImageQualityService();
  final TfliteInferenceService _inferensiService = TfliteInferenceService();
  final GagsCalculator _gagsCalculator = GagsCalculator();
  final RecommendationService _rekomendasiService = RecommendationService();
  final AnnotatedImageService _anotasiService = AnnotatedImageService();

  int _indeksZona = 0;
  final Map<FaceZone, String> _pathCitraPerZona = {};
  final Map<FaceZone, List<Deteksi>> _deteksiPerZona = {};

  FaceZone get _zonaSaatIni => GagsConstants.urutanZona[_indeksZona];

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

  Future<void> _ambilCitraZona() async {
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

      setState(() => _pesanStatus = 'Mendeteksi lesi pada ${_zonaSaatIni.label}...');

      final deteksi = await _inferensiService.deteksi(foto.path);

      _pathCitraPerZona[_zonaSaatIni] = foto.path;
      _deteksiPerZona[_zonaSaatIni] = deteksi;

      if (_indeksZona < GagsConstants.urutanZona.length - 1) {
        setState(() {
          _indeksZona += 1;
          _sedangMemproses = false;
          _pesanStatus = null;
        });
      } else {
        await _selesaikanPemindaian();
      }
    } catch (e) {
      _tampilkanError('Gagal memproses citra: $e');
      setState(() {
        _sedangMemproses = false;
        _pesanStatus = null;
      });
    }
  }

  Future<void> _selesaikanPemindaian() async {
    setState(() => _pesanStatus = 'Menghitung skor GAGS...');

    final hasilGags = _gagsCalculator.hitung(_deteksiPerZona);
    final rekomendasi = _rekomendasiService.buatRekomendasi(hasilGags);

    final metrics = GagsConstants.urutanZona.map((zona) {
      final z = hasilGags.perZona[zona];
      return SkinMetric(
        label: zona.label,
        status: _deskripsiLesiZona(zona, z?.grade ?? 0),
        value: (z?.grade ?? 0) / 4.0,
        colorHex: _warnaHexDariGrade(z?.grade ?? 0),
      );
    }).toList();

    setState(() => _pesanStatus = 'Menyusun citra hasil deteksi...');
    String pathCitraHasil;
    try {
      pathCitraHasil = await _anotasiService.buatCitraAnotasi(
        pathPerZona: _pathCitraPerZona,
        deteksiPerZona: _deteksiPerZona,
      );
    } catch (e) {
      debugPrint('Gagal membuat citra anotasi, pakai citra dahi asli: $e');
      pathCitraHasil = _pathCitraPerZona[FaceZone.dahi] ?? '';
    }

    final result = SkinAnalysisResult(
      id: 'scan_${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
      imageUrl: pathCitraHasil,
      overallScore: hasilGags.skorTotal,
      status: hasilGags.kategori,
      metrics: metrics,
    );

    try {
      final storage = di.sl<LocalStorageService>();
      await storage.saveHistory(result);

      final notification = NotificationModel(
        id: "notif_${DateTime.now().millisecondsSinceEpoch}",
        title: "Analisis Multi-Zona Berhasil",
        message: "Hasil analisis kulitmu sudah keluar. Skor GAGS: ${result.overallScore}. Kondisi: ${result.status}.",
        timestamp: DateTime.now(),
      );
      await storage.saveNotification(notification);

      if (mounted) {
        final userProv = context.read<UserProvider>();
        if (userProv.user != null) {
          final updatedUser = userProv.user!.copyWith(skinType: result.status);
          userProv.setUser(updatedUser);
        }

        context.read<MonitoringProvider>().refresh();
        context.read<NotificationProvider>().loadNotifications();
      }
    } catch (e) {
      debugPrint("Gagal menyimpan history atau notifikasi: $e");
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultPage(
          result: result,
          hasilGags: hasilGags,
          rekomendasi: rekomendasi,
          deteksiPerZona: _deteksiPerZona,
        ),
      ),
    );
  }

  /// Merinci jumlah tiap jenis lesi aktif pada satu zona, mis. "2 Komedo,
  /// 1 Pustul (Grade 2)", bukan cuma menampilkan kelas yang paling parah.
  String _deskripsiLesiZona(FaceZone zona, int grade) {
    final deteksi = _deteksiPerZona[zona] ?? const <Deteksi>[];
    final aktif = deteksi.where(
      (d) => GagsClasses.indeksKelasGags.contains(d.kelasIndeks),
    );

    if (aktif.isEmpty) return 'Tidak ada lesi aktif';

    final jumlahPerKelas = <int, int>{};
    for (final d in aktif) {
      jumlahPerKelas[d.kelasIndeks] = (jumlahPerKelas[d.kelasIndeks] ?? 0) + 1;
    }

    final bagian = GagsClasses.indeksKelasGags
        .where((cid) => jumlahPerKelas.containsKey(cid))
        .map((cid) {
      final nama = GagsClasses.namaKelas(cid);
      final namaKapital = nama[0].toUpperCase() + nama.substring(1);
      return '${jumlahPerKelas[cid]} $namaKapital';
    }).join(', ');

    return '$bagian (Grade $grade)';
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
                      icon: const Icon(Icons.close, color: Colors.white, size: 28),
                      onPressed: _sedangMemproses
                          ? null
                          : () => Navigator.pop(context),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.only(bottom: 24.h),
                    child: ZoneLabelOverlay(
                      zona: _zonaSaatIni,
                      langkahKe: _indeksZona + 1,
                      totalLangkah: GagsConstants.urutanZona.length,
                    ),
                  ),
                  SizedBox(height: 24.h),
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
      onTap: _ambilCitraZona,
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
