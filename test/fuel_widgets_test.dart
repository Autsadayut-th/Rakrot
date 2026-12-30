import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:rakrot/providers/app_state.dart';
import 'package:rakrot/screens/dashboard/dashboard_screen.dart';
import 'package:rakrot/screens/fuel/fuel_log_screen.dart';
import 'package:rakrot/screens/fuel/widgets/add_fuel_dialog.dart';
import 'package:rakrot/services/oil_price_service.dart';
import 'package:rakrot/widgets/shared/fuel_consumption_card.dart';

class FakeAppState extends AppState {
  final List<Map<String, dynamic>> fakeCars;
  final List<Map<String, dynamic>> fakeServices;
  final List<Map<String, dynamic>> fakeFuelLogs;

  FakeAppState({
    List<Map<String, dynamic>>? cars,
    List<Map<String, dynamic>>? services,
    List<Map<String, dynamic>>? fuelLogs,
  })  : fakeCars = cars ?? [],
        fakeServices = services ?? [],
        fakeFuelLogs = fuelLogs ?? [];

  @override
  List<Map<String, dynamic>> get cars => List.unmodifiable(fakeCars);

  @override
  List<Map<String, dynamic>> get services => List.unmodifiable(fakeServices);

  @override
  List<Map<String, dynamic>> get fuelLogs => List.unmodifiable(fakeFuelLogs);

  @override
  Future<void> addFuelLog(Map<String, dynamic> fuelLog) async {
    fakeFuelLogs.insert(0, fuelLog);
    notifyListeners();
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  testWidgets('compact dashboard restores selected car and opens its documents', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = FakeAppState(cars: [
      {'plate': 'AA', 'name': 'Car A', 'year': '2021'},
      {'plate': 'BB', 'name': 'Car B', 'year': '2023'},
    ], fuelLogs: [
      {'carPlate': 'BB', 'mileage': 123456, 'liters': 12.0, 'totalAmount': 400.0, 'date': '2026-12-01'},
    ])..setSelectedCarFilter('BB');
    await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(
      value: state, child: MaterialApp(theme: ThemeData.dark(), home: const DashboardScreen())));
    await tester.pumpAndSettle();
    expect(find.text('123,456 กม.').hitTestable(), findsOneWidget);
    await tester.tap(find.text('เอกสารรถ'));
    await tester.pumpAndSettle();
    expect(find.text('Car B • BB'), findsOneWidget);
    expect(find.text('Car A • AA'), findsNothing);
  });

  group('OilPriceService.extractPricesFromJson', () {
    test('maps Thai oil API keys safely and ignores missing or malformed entries', () {
      final sampleJson = {
        'response': {
          'stations': {
            'ptt': {
              'gasoline_95': {'price': '44.55'},
              'gasohol_95': {'price': '35.15'},
              'gasohol_91': {'price': '34.88'},
              'gasohol_e20': {'price': '33.04'},
              'gasohol_e85': {'price': ''},
              'diesel_b7': {'price': '32.94'},
              'premium_diesel': null,
            },
          },
        },
      };

      final prices = OilPriceService.extractPricesFromJson(sampleJson);

      expect(prices['เบนซิน'], 44.55);
      expect(prices['แก๊สโซฮอล์ 95'], 35.15);
      expect(prices['แก๊สโซฮอล์ 91'], 34.88);
      expect(prices['แก๊สโซฮอล์ E20'], 33.04);
      expect(prices['ดีเซล B7'], 32.94);
      expect(prices.containsKey('แก๊สโซฮอล์ E85'), isFalse);
      expect(prices.containsKey('ดีเซล ซูเปอร์พาวเวอร์'), isFalse);
    });
  });

  group('AddFuelDialog', () {
    testWidgets('updates liters from amount/price and allows overriding exact pump liters', (
      WidgetTester tester,
    ) async {
      final appState = FakeAppState(
        cars: [
          {'id': '1', 'name': 'Civic', 'plate': 'กข 1234', 'year': '2024'},
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: MaterialApp(
            home: Scaffold(
              body: AddFuelDialog(
                initialCarPlate: 'กข 1234',
                priceFetcher: () async => {
                  'ดีเซล ซูเปอร์พาวเวอร์': 32.00,
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('fuel_amount_input')), '1000');
      await tester.pump();

      final litersField = tester.widget<TextFormField>(
        find.byKey(const Key('fuel_liters_input')),
      );
      expect(litersField.controller!.text, '31.25');

      // ผู้ใช้แก้จำนวนลิตรตามหน้าตู้ปั๊มจริงเป็น 32.00 ลิตร และกรอกเลขไมล์ 10400.125
      await tester.enterText(find.byKey(const Key('fuel_liters_input')), '32.00');
      await tester.ensureVisible(find.byKey(const Key('full_tank')));
      await tester.tap(find.byKey(const Key('full_tank')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();
      expect(find.text('กรอกเลขไมล์เมื่อเติมเต็มถัง'), findsOneWidget);
      expect(appState.fakeFuelLogs, isEmpty);
      await tester.enterText(find.byKey(const Key('fuel_mileage_input')), '10400.125');
      await tester.pump();

      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(appState.fakeFuelLogs, hasLength(1));
      expect(appState.fakeFuelLogs.first['liters'], closeTo(32.0, 0.001));
      expect(appState.fakeFuelLogs.first['totalAmount'], closeTo(1000.0, 0.001));
      expect(appState.fakeFuelLogs.first['mileage'], 10400.125);
      expect(appState.fakeFuelLogs.first['fullTank'], isTrue);
    });

    testWidgets('shows latest car mileage helper and blocks backwards odometer entry', (
      WidgetTester tester,
    ) async {
      final appState = FakeAppState(
        cars: [
          {'id': '1', 'name': 'Civic', 'plate': 'กข 1234', 'year': '2024'},
        ],
        fuelLogs: [
          {
            'id': 1,
            'carPlate': 'กข 1234',
            'mileage': 50000.4,
            'liters': 30.0,
            'totalAmount': 960.0,
          },
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: MaterialApp(
            home: Scaffold(
              body: AddFuelDialog(
                initialCarPlate: 'กข 1234',
                priceFetcher: () async => {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('เลขไมล์ล่าสุดของรถคันนี้: 50,000.4 กม.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('fuel_amount_input')), '900');
      await tester.enterText(find.byKey(const Key('fuel_mileage_input')), '50000.3');
      await tester.pump();

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(find.text('เลขไมล์น้อยกว่าครั้งล่าสุด (50,000.4 กม.)'), findsOneWidget);
      expect(appState.fakeFuelLogs, hasLength(1)); // ยังไม่เพิ่มรายการผิดเข้าไป
    });
  });

  group('FuelConsumptionCard & Screens', () {
    testWidgets('shows helpful guidance when only 1 fuel log exists', (
      WidgetTester tester,
    ) async {
      final appState = FakeAppState(
        fuelLogs: [
          {
            'id': 1,
            'carPlate': 'กข 1234',
            'mileage': 10000,
            'liters': 30.0,
            'totalAmount': 960.0,
            'date': '2026-12-10T10:00:00',
          },
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: Scaffold(body: FuelConsumptionCard()),
          ),
        ),
      );

      expect(
        find.text('เติมเต็มถังพร้อมเลขไมล์ 2 ครั้งเพื่อวัดอัตราสิ้นเปลือง รวมบิลที่เติมระหว่างรอบ'),
        findsOneWidget,
      );
    });

    testWidgets('displays L/km summary on DashboardScreen and per-log details on FuelLogScreen', (
      WidgetTester tester,
    ) async {
      final appState = FakeAppState(
        cars: [
          {'id': '1', 'name': 'Honda Civic', 'plate': 'กข 1234', 'year': '2024'},
        ],
        fuelLogs: [
          {
            'id': 2,
            'carPlate': 'กข 1234',
            'fuelType': 'แก๊สโซฮอล์ 95',
            'mileage': 10400,
            'liters': 32.0,
            'totalAmount': 1100.0,
            'date': '2026-12-20T10:00:00',
          },
          {
            'id': 1,
            'carPlate': 'กข 1234',
            'fuelType': 'แก๊สโซฮอล์ 95',
            'mileage': 10000,
            'liters': 30.0,
            'totalAmount': 960.0,
            'date': '2026-12-10T10:00:00',
          },
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0.080 ลิตร/กม.'), findsOneWidget);
      expect(find.text('(8.0 ลิตร / 100 กม.)'), findsOneWidget);
      expect(find.text('12.5 กม./ลิตร'), findsOneWidget);
      expect(find.text('ต้นทุน 2.75 บาท/กม.'), findsOneWidget);
      expect(find.text('ระยะทางที่วัดได้: 400 กม. • น้ำมันที่ใช้ไป: 32.0 ลิตร'), findsOneWidget);

      // สลับไปแท็บ น้ำมัน (FuelLogScreen)
      await tester.tap(find.text('น้ำมัน'));
      await tester.pumpAndSettle();

      expect(find.byType(FuelLogScreen), findsOneWidget);
      expect(find.text('0.080 ลิตร/กม.'), findsOneWidget);
      expect(find.textContaining('+400 กม.'), findsOneWidget);
      expect(find.textContaining('0.080 ลิตร/กม. • 12.5 กม./ลิตร'), findsOneWidget);
    });

    testWidgets('late priceFetcher completion does not overwrite user-edited pump liters', (
      WidgetTester tester,
    ) async {
      final priceCompleter = Completer<Map<String, double>>();
      final appState = FakeAppState(
        cars: [
          {'id': '1', 'name': 'Civic', 'plate': 'กข 1234', 'year': '2024'},
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: MaterialApp(
            home: Scaffold(
              body: AddFuelDialog(
                initialCarPlate: 'กข 1234',
                priceFetcher: () => priceCompleter.future,
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byKey(const Key('fuel_amount_input')), '1000');
      await tester.enterText(find.byKey(const Key('fuel_liters_input')), '32.00');
      await tester.pump();

      // API ตอบกลับช้ากว่าที่ผู้ใช้พิมพ์ลิตรจริงตามหน้าตู้ปั๊ม
      priceCompleter.complete({'ดีเซล ซูเปอร์พาวเวอร์': 40.00});
      await tester.pumpAndSettle();

      final litersField = tester.widget<TextFormField>(
        find.byKey(const Key('fuel_liters_input')),
      );
      expect(litersField.controller!.text, '32.00');
    });

    testWidgets('normalizes stale initialCarPlate to valid dropdown car before saving', (
      WidgetTester tester,
    ) async {
      final appState = FakeAppState(
        cars: [
          {'id': '1', 'name': 'Civic', 'plate': 'กข 1234', 'year': '2024'},
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: MaterialApp(
            home: Scaffold(
              body: AddFuelDialog(
                initialCarPlate: 'ทะเบียนเก่า 999',
                priceFetcher: () async => {'ดีเซล ซูเปอร์พาวเวอร์': 32.00},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('fuel_amount_input')), '640');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(appState.fakeFuelLogs, hasLength(1));
      expect(appState.fakeFuelLogs.first['carPlate'], 'กข 1234');
    });

    testWidgets('FuelLogScreen renders long fuel type and 6-digit odometer on 320px screen without overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final appState = FakeAppState(
        cars: [
          {'id': '1', 'name': 'Civic', 'plate': '1กข 9999', 'year': '2024'},
        ],
        fuelLogs: [
          {
            'id': 2,
            'carPlate': '1กข 9999',
            'fuelType': 'แก๊สโซฮอล์ 95 (ซูเปอร์พาวเวอร์)',
            'mileage': 150400,
            'liters': 46.2,
            'totalAmount': 1850.0,
            'date': '2026-12-20T10:00:00',
          },
          {
            'id': 1,
            'carPlate': '1กข 9999',
            'fuelType': 'แก๊สโซฮอล์ 95 (ซูเปอร์พาวเวอร์)',
            'mileage': 149150,
            'liters': 45.0,
            'totalAmount': 1800.0,
            'date': '2026-12-10T10:00:00',
          },
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(home: FuelLogScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('+1,250 กม.'), findsOneWidget);
    });
  });
}
