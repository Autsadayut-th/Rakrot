import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:rakrot/core/theme/app_theme.dart';
import 'package:rakrot/providers/app_state.dart';
import 'package:rakrot/screens/dashboard/dashboard_screen.dart';
import 'package:rakrot/screens/statistics/statistics_screen.dart';
import 'package:rakrot/screens/garage/garage_screen.dart';
import 'package:rakrot/screens/garage/widgets/car_detail_screen.dart';
import 'package:rakrot/screens/garage/widgets/add_car_dialog.dart';
import 'package:rakrot/screens/fuel/fuel_log_screen.dart';
import 'package:rakrot/screens/fuel/widgets/add_fuel_dialog.dart';
import 'package:rakrot/screens/service/service_log_screen.dart';
import 'package:rakrot/screens/service/widgets/add_service_dialog.dart';
import 'package:rakrot/screens/reminders/reminders_screen.dart';
import 'package:rakrot/screens/reminders/widgets/add_reminder_dialog.dart';
import 'package:rakrot/screens/reminders/documents_screen.dart';
import 'package:rakrot/screens/settings/settings_screen.dart';
import 'package:rakrot/services/vehicle_documents.dart';

class _Preview extends AppState {
  static const car = {
    'name': 'Toyota Corolla Cross',
    'plate': 'กข 1234',
    'year': '2025'
  };
  @override
  List<Map<String, dynamic>> get cars => [car];
  @override
  List<Map<String, dynamic>> get services => [
        {
          'id': 1,
          'carPlate': car['plate'],
          'serviceType': 'เปลี่ยนน้ำมันเครื่อง',
          'cost': 1450.0,
          'mileage': 10200,
          'date': '2026-12-05',
          'note': 'ตรวจเช็กตามระยะ'
        }
      ];
  @override
  List<Map<String, dynamic>> get fuelLogs => [
        {
          'id': 2,
          'carPlate': car['plate'],
          'fuelType': 'แก๊สโซฮอล์ 95',
          'liters': 20.0,
          'pricePerLiter': 36.0,
          'totalAmount': 720.0,
          'mileage': 10400,
          'date': '2026-12-10'
        }
      ];
  @override
  List<Map<String, dynamic>> get documents => [
        DocumentPlan.entry(
            [], car['plate']!, VehicleDocument.tax, DateTime(2030, 2))
      ];
  @override
  List<Map<String, dynamic>> get reminders => [
        ...documents,
        {
          'id': 3,
          'carPlate': car['plate'],
          'type': 'date',
          'dueDate': '2029-12-31',
          'title': 'เช็กระยะและเปลี่ยนน้ำมันเครื่อง'
        }
      ];
}

void main() {
  setUpAll(() => initializeDateFormatting('th'));
  final pages = <Widget>[
    const DashboardScreen(),
    const StatisticsScreen(),
    const GarageScreen(),
    const CarDetailScreen(car: _Preview.car, carIndex: 0),
    const ServiceLogScreen(),
    const FuelLogScreen(),
    const RemindersScreen(),
    const DocumentsScreen(),
    const SettingsScreen(),
    const AddCarDialog(),
    const AddServiceDialog(),
    AddFuelDialog(priceFetcher: () async => {}),
    const AddReminderDialog()
  ];
  for (final dark in [false, true]) {
    for (final page in pages) {
      testWidgets(
          '${page.runtimeType} on compact ${dark ? "dark" : "light"} screen',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(ChangeNotifierProvider<AppState>(
            create: (_) => _Preview(),
            child: MaterialApp(
                theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                home: page)));
        await tester.pumpAndSettle();
        expect(find.byType(page.runtimeType), findsOneWidget);
      });
    }
  }
}
