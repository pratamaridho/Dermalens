// lib/injection_container.dart

import 'package:get_it/get_it.dart';

// --- SKIN ---
// Interface dan implementasi ada di file yang sama
import 'package:mobileapp_skripsi/domain/repositories/skin_repository.dart';

// --- SERVICES ---
import 'package:mobileapp_skripsi/services/skin_api_service.dart';
import 'package:mobileapp_skripsi/services/local_storage_service.dart';

// --- PROVIDERS ---
import 'package:mobileapp_skripsi/providers/user_provider.dart';
import 'package:mobileapp_skripsi/providers/notification_provider.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // 1. Service
  sl.registerLazySingleton(() => SkinApiService());
  sl.registerLazySingleton(() => LocalStorageService());

  // 2. Repository
  sl.registerLazySingleton<ISkinRepository>(
    () => SkinRepositoryImpl(sl(), sl()),
  );

  // 3. Provider
  sl.registerFactory(() => UserProvider());
  sl.registerFactory(() => NotificationProvider(sl()));
}