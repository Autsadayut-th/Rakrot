import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/models/car_model.dart';
import 'providers/app_state.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'widgets/shared/custom_loading_overlay.dart';
import 'screens/splash/splash_screen.dart';
import 'data/data_service.dart';
import 'services/notification_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // เริ่มต้น Hive
  await Hive.initFlutter();
  Hive.registerAdapter(CarModelAdapter());
  await initializeDateFormatting('th');

  // เริ่มต้น DataService
  await DataService().init();

  // เริ่มต้น NotificationService (แค่ init ไม่ขอสิทธิ์)
  await NotificationService().init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: const RakrotApp(),
    ),
  );
}

class RakrotApp extends StatelessWidget {
  const RakrotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        return MaterialApp(
          title: 'Rakrot',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          debugShowCheckedModeBanner: false,
          home: const AppLaunchWrapper(),
        );
      },
    );
  }
}

class AppLaunchWrapper extends StatefulWidget {
  const AppLaunchWrapper({super.key});

  @override
  State<AppLaunchWrapper> createState() => _AppLaunchWrapperState();
}

class _AppLaunchWrapperState extends State<AppLaunchWrapper> {
  late Future<void> _launchFuture;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _launchFuture = _waitForSplashAndData(appState);
  }

  Future<void> _waitForSplashAndData(AppState appState) async {
    final splashDelay = Future.delayed(const Duration(seconds: 2));
    final dataLoad = appState.loadAllData().then((_) async {
      await appState.syncDocuments();
    });
    await Future.wait([splashDelay, dataLoad]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _launchFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return Consumer<AppState>(
            builder: (context, appState, _) {
              return CustomLoadingOverlay(
                isLoading: appState.isLoading,
                child: const DashboardScreen(),
              );
            },
          );
        }
        return const SplashScreen();
      },
    );
  }
}