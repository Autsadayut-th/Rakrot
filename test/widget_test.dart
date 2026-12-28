import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rakrot/data/models/car_model.dart';
import 'package:rakrot/providers/app_state.dart';
import 'package:rakrot/screens/dashboard/dashboard_screen.dart';
import 'package:rakrot/screens/splash/splash_screen.dart';
import 'package:rakrot/services/csv_service.dart';
import 'package:rakrot/widgets/shared/speedometer_gauge_widget.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SplashScreen displays app branding', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));

    expect(find.text('RakRot'), findsOneWidget);
    expect(find.byIcon(Icons.directions_car), findsOneWidget);
  });

  testWidgets('DashboardScreen renders empty state and toggles dark mode', (
    WidgetTester tester,
  ) async {
    final appState = AppState();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );

    expect(find.text('Rakrot Dashboard'), findsOneWidget);
    expect(find.text('ยินดีต้อนรับสู่ Rakrot'), findsOneWidget);
    expect(appState.isDarkMode, isFalse);

    await tester.tap(find.byTooltip('สลับโหมดมืด/สว่าง'));
    await tester.pump();

    expect(appState.isDarkMode, isTrue);
  });

  testWidgets('SpeedometerGaugeWidget displays progress accurately', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SpeedometerGaugeWidget(
            currentVal: 2500,
            maxVal: 10000,
            title: 'สถานะเช็คระยะรอบถัดไป',
            unit: 'กิโลเมตรสะสม',
          ),
        ),
      ),
    );

    expect(find.text('25%'), findsOneWidget);
    expect(find.text('2500 / 10000'), findsOneWidget);
    expect(find.text('กิโลเมตรสะสม'), findsOneWidget);
  });

  test('CarModel toMap and fromMap round-trip', () {
    final original = CarModel(
      id: 'car-1',
      name: 'Honda Civic',
      plate: 'กข 1234',
      year: '2022',
      imagePath: '/tmp/civic.jpg',
    );

    final restored = CarModel.fromMap(original.toMap());
    expect(restored.id, original.id);
    expect(restored.name, original.name);
    expect(restored.plate, original.plate);
    expect(restored.year, original.year);
    expect(restored.imagePath, original.imagePath);
  });

  test('CsvService generates UTF-8 BOM and escapes commas and quotes', () {
    final csv = CsvService.generateServicesCsv([
      {
        'date': '2026-10-01',
        'carPlate': 'กข 1234',
        'serviceType': 'เปลี่ยนน้ำมันเครื่อง, กรอง',
        'cost': 1500,
        'mileage': 50000,
        'note': 'อู่ "ช่างเอก"',
      },
    ]);

    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('"เปลี่ยนน้ำมันเครื่อง, กรอง"'));
    expect(csv, contains('"อู่ ""ช่างเอก"""'));
  });
}
