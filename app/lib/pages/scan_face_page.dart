import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:mobileapp_skripsi/domain/repositories/skin_repository.dart';
import 'package:mobileapp_skripsi/providers/user_provider.dart';
import 'package:mobileapp_skripsi/providers/monitoring_provider.dart';
import 'package:mobileapp_skripsi/providers/notification_provider.dart';

import '../../core/theme.dart';
import 'result_page.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isAnalyzing = false;
  late AnimationController _pulseController;
  final ImagePicker _picker = ImagePicker();
  
  final _skinRepository = GetIt.instance<ISkinRepository>();

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addObserver(this);
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final availableCams = await availableCameras();
      if (availableCams.isEmpty) return;

      final frontCam = availableCams.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => availableCams.first,
      );

      if (_controller != null) {
        await _controller!.dispose();
      }

      _controller = CameraController(
        frontCam,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (mounted) setState(() => _isCameraInitialized = true);
    } catch (e) {
      _showError("Kamera error: $e");
    }
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized || _isAnalyzing) return;
    try {
      final XFile image = await _controller!.takePicture();
      _handleAnalysis(image.path);
    } catch (e) {
      _showError("Gagal mengambil foto: $e");
    }
  }

  Future<void> _pickImage() async {
    if (_isAnalyzing) return;
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        _handleAnalysis(image.path);
      }
    } catch (e) {
      _showError("Gagal mengambil foto dari galeri: $e");
    }
  }

  Future<void> _handleAnalysis(String path) async {
    setState(() => _isAnalyzing = true);
    try {
      final result = await _skinRepository.analyzeSkin(path);
      
      if (!mounted) return;

      // Update Tipe Kulit di Provider agar Dashboard & Drawer sinkron
      final userProv = context.read<UserProvider>();
      if (userProv.user != null) {
        final updatedUser = userProv.user!.copyWith(skinType: result.status);
        userProv.setUser(updatedUser);
      }

      // Refresh monitoring and notification providers
      context.read<MonitoringProvider>().refresh();
      context.read<NotificationProvider>().loadNotifications();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => ResultPage(result: result)),
      );
    } catch (e) {
      _showError("Analisis gagal: $e");
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isAnalyzing,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            _buildCameraPreview(),
            _buildDarkOverlay(),
            _buildAnimatedFrame(),
            _buildUIElements(),
            if (_isAnalyzing) _buildLoadingOverlay(),
          ],
        ),
      ),
    );
  }

  // --- UI HELPER METHODS (YANG TADI KURANG) ---

  Widget _buildCameraPreview() {
    if (!_isCameraInitialized || _controller == null) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller!.value.previewSize!.height,
          height: _controller!.value.previewSize!.width,
          child: CameraPreview(_controller!),
        ),
      ),
    );
  }

  Widget _buildDarkOverlay() {
    return ColorFiltered(
      colorFilter: ColorFilter.mode(
        Colors.black.withAlpha(180),
        BlendMode.srcOut,
      ),
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Colors.transparent,
              backgroundBlendMode: BlendMode.dstOut,
            ),
          ),
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 260.w,
              height: 340.h,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.all(Radius.elliptical(130.w, 170.h)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedFrame() {
    return Center(
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          return Container(
            width: 260.w,
            height: 340.h,
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.primary.withAlpha((120 + (_pulseController.value * 135)).toInt()),
                width: 3.w,
              ),
              borderRadius: BorderRadius.all(Radius.elliptical(130.w, 170.h)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUIElements() {
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => _isAnalyzing ? null : Navigator.pop(context),
            ),
          ),
          const Spacer(),
          if (!_isAnalyzing)
            Padding(
              padding: EdgeInsets.only(bottom: 50.h),
              child: Column(
                children: [
                  Text(
                    "Posisikan wajah di dalam oval",
                    style: TextStyle(color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 30.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Placeholder to balance the row visually
                      SizedBox(width: 50.w),
                      
                      // Shutter button
                      GestureDetector(
                        onTap: _takePicture,
                        child: Container(
                          padding: EdgeInsets.all(5.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          child: Container(
                            width: 70.w,
                            height: 70.w,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: Icon(Icons.insights_rounded, color: AppColors.primary, size: 35.sp),
                          ),
                        ),
                      ),
                      
                      // Gallery button
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: 50.w,
                          height: 50.w,
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(50),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.photo_library, color: Colors.white, size: 24.sp),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withAlpha(220),
      width: double.infinity,
      height: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 20.h),
          Text(
            "MENYIAPKAN ANALISIS AI...",
            style: TextStyle(color: Colors.white, letterSpacing: 1.2, fontWeight: FontWeight.bold, fontSize: 15.sp),
          ),
          SizedBox(height: 8.h),
          const Text("Jangan tutup aplikasi", style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}