import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'package:intl/date_symbol_data_local.dart';

// --- IMPORT PAGES ---
import 'package:mobileapp_skripsi/pages/dashboard_page.dart';
import 'package:mobileapp_skripsi/pages/profiles/edit_profile_page.dart';
import 'package:mobileapp_skripsi/pages/profiles/scan_history_page.dart';
import 'package:mobileapp_skripsi/features/scan/presentation/pages/multi_zone_scan_page.dart';

// --- IMPORT PROVIDERS ---
import 'package:mobileapp_skripsi/providers/user_provider.dart';
import 'package:mobileapp_skripsi/providers/routine_provider.dart';
import 'package:mobileapp_skripsi/providers/monitoring_provider.dart';
import 'package:mobileapp_skripsi/providers/navigation_provider.dart';
import 'package:mobileapp_skripsi/providers/notification_provider.dart';

// --- IMPORT DOMAIN ---
import 'package:mobileapp_skripsi/domain/repositories/skin_repository.dart';

// --- IMPORT DATA & SERVICES (fallback kalau GetIt gagal init) ---
import 'package:mobileapp_skripsi/services/skin_api_service.dart';
import 'package:mobileapp_skripsi/services/local_storage_service.dart';

// --- IMPORT CORE & DI ---
import 'package:mobileapp_skripsi/core/theme.dart';
import 'package:mobileapp_skripsi/injection_container.dart' as di;

/// Coba ambil instance dari GetIt. Kalau gagal (mis. GetIt belum/gagal
/// ter-inisialisasi karena error di main()), pakai instance cadangan
/// supaya aplikasi tetap bisa jalan alih-alih crash di layar merah.
T _amankan<T>(T Function() ambil, T Function() cadangan) {
  try {
    return ambil();
  } catch (e) {
    debugPrint("Fallback dipakai untuk $T: $e");
    return cadangan();
  }
}

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await initializeDateFormatting('id', null);
  } catch (e) {
    debugPrint("Locale initialization failed: $e");
  }

  // 1. Load .env (Terpisah agar jika gagal tidak memblokir yang lain)
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Gagal load .env: $e");
  }

  // 2. DI init
  try {
    await di.init();
  } catch (e) {
    debugPrint("DI init gagal: $e");
  }

  // 3. Kamera
  try {
    cameras = await availableCameras();
  } catch (e) {
    debugPrint("Inisialisasi kamera gagal: $e");
  }

  runApp(
    MultiProvider(
      providers: [
        // Ambil dari GetIt agar tidak buat instance baru. Kalau GetIt gagal
        // ter-inisialisasi (mis. di.init() sempat error), fallback ke
        // instance baru langsung supaya aplikasi tetap bisa jalan alih-alih
        // crash total di layar merah.
        ChangeNotifierProvider(create: (_) => _amankan(() => di.sl<UserProvider>(), UserProvider.new)),
        ChangeNotifierProvider(create: (_) => RoutineProvider()),
        ChangeNotifierProvider(
          create: (_) => MonitoringProvider(
            _amankan(() => di.sl<ISkinRepository>(), () => SkinRepositoryImpl(SkinApiService(), LocalStorageService())),
          ),
        ),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(
          create: (_) => _amankan(
            () => di.sl<NotificationProvider>(),
            () => NotificationProvider(LocalStorageService()),
          )..loadNotifications(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(393, 852),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'DermaLens',
          initialRoute: '/dashboard',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
            useMaterial3: true,
            fontFamily: 'Poppins',
          ),
          builder: (context, widget) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(0.9),
              ),
              child: widget!,
            );
          },
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case '/dashboard':
                return MaterialPageRoute(builder: (_) => const DashboardPage());
              case '/edit-profile':
                return MaterialPageRoute(builder: (_) => const EditProfilePage());
              case '/history':
                return MaterialPageRoute(builder: (_) => const ScanHistoryPage());
              case '/scan':
                return MaterialPageRoute(
                  builder: (_) => const MultiZoneScanPage(),
                );
              default:
                return MaterialPageRoute(builder: (_) => const DashboardPage());
            }
          },
        );
      },
    );
  }
}