import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rakrot/data/models/car_model.dart';
import 'package:rakrot/data/data_service.dart';
import 'package:rakrot/providers/app_state.dart';
import 'package:rakrot/services/vehicle_documents.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
      'photos persist by record, respect document dates and delete only unused images',
      () async {
    final dir = await Directory.systemTemp.createTemp('rakrot_photos');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    SharedPreferences.setMockInitialValues({});
    Hive.init(dir.path);
    Hive.registerAdapter(CarModelAdapter());
    final state = AppState();
    await state.loadAllData();
    await state.addCar({'plate': 'A'});
    final bytes = Uint8List.fromList([1, 2, 3]);
    final db = DataService();
    await state.addFuelLog({'id': 1, 'carPlate': 'A', 'receiptPath': bytes});
    await state.addService({'id': 2, 'carPlate': 'A', 'receiptPath': bytes});
    final fuel = state.fuelLogs.single['receiptPath'];
    final service = state.services.single['receiptPath'];
    expect(fuel, isNot(service));
    expect(await db.photo(fuel), bytes);
    await state.editRecord(
        state.fuelLogs.single,
        {
          'receiptPath': Uint8List.fromList([4])
        },
        fuel: true);
    expect(await db.photo(fuel), isNull);
    final changed = state.fuelLogs.single['receiptPath'];
    expect(await db.photo(changed), [4]);
    await state.deleteFuelLog(state.fuelLogs.single);
    expect(await db.photo(changed), isNull);
    expect(await db.photo(service), bytes);
    const type = VehicleDocument.tax;
    await state.setDocumentPhoto('A', type, bytes);
    final key = state.documents.single['receiptPath'];
    expect(
        DocumentPlan.alerts(state.documents.single, DateTime.now()), isEmpty);
    final date = DateTime.now().add(const Duration(days: 60));
    await state.setDocument('A', type, date);
    expect(state.documents.single['receiptPath'], key);
    expect(
        DocumentPlan.alerts(state.documents.single, DateTime.now()).length, 4);
    final restored = AppState();
    await restored.loadAllData();
    expect(await db.photo(restored.documents.single['receiptPath']), bytes);
    await restored.setDocumentPhoto('A', type, null);
    expect(await db.photo(key), isNull);
    expect(restored.documents.single['dueDate'], isNotNull);
    await restored.setDocumentPhoto('A', VehicleDocument.insurance, bytes);
    final insuranceKey = restored.documents.last['receiptPath'];
    await restored.setDocumentPhoto('A', VehicleDocument.insurance, null);
    expect(await db.photo(insuranceKey), isNull);
    expect(restored.documents.length, 1);
    await restored.deleteCar(0, plate: 'A');
    expect(await db.photo(service), isNull);
  });
}
