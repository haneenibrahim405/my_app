import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:device_preview/device_preview.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'splash_screen.dart';
import 'home_screen.dart';
import 'upload_screen.dart';
import 'record_screen.dart';
import 'library_screen.dart';
import 'controllers/upload_controller.dart';
import 'controllers/camera_controller.dart';
import 'library_controller.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: kIsWeb,
      builder: (context) => const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // 1. LibraryController first — both others depend on it
        ChangeNotifierProvider(
          create: (_) => LibraryController()..initialize(),
        ),
        // 2. UploadController — needs LibraryController
        ChangeNotifierProxyProvider<LibraryController, UploadController>(
          create: (ctx) => UploadController(
            libraryController: ctx.read<LibraryController>(),
          ),
          update: (ctx, library, previous) =>
              previous ?? UploadController(libraryController: library),
        ),
        // 3. CameraController2 — needs LibraryController
        ChangeNotifierProxyProvider<LibraryController, CameraController2>(
          create: (ctx) => CameraController2(
            libraryController: ctx.read<LibraryController>(),
          ),
          update: (ctx, library, previous) =>
              previous ?? CameraController2(libraryController: library),
        ),
      ],
      child: MaterialApp(
        builder: DevicePreview.appBuilder,
        locale: DevicePreview.locale(context),
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        routes: {
          '/':        (context) => const SplashScreen(),
          '/home':    (context) => const HomeScreen(),
          '/upload':  (context) => const UploadScreen(),
          '/record':  (context) => const RecordScreen(),
          '/library': (context) => const LibraryScreen(),
        },
      ),
    );
  }
}