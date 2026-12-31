import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rakrot/data/models/car_model.dart';
import 'package:rakrot/data/data_service.dart';
import 'package:rakrot/providers/app_state.dart';
import 'package:rakrot/services/vehicle_documents.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('four local mornings cross year, leap day and skip past triggers', () {
    final row =
        DocumentPlan.entry([], 'A', VehicleDocument.tax, DateTime(2027, 1, 10));
    final alerts = DocumentPlan.alerts(row, DateTime(2026, 11)).toList();
    expect(alerts.map((a) => a.when), [
      DateTime(2026, 12, 11, 9),
      DateTime(2026, 12, 26, 9),
      DateTime(2027, 1, 3, 9),
      DateTime(2027, 1, 9, 9)
    ]);
    expect(DocumentPlan.alerts(row, DateTime(2027, 1, 3, 9)).single.days, 1);
    expect(DocumentPlan.alerts(row, DateTime(2027, 1, 10)), isEmpty);
    expect(
        DocumentPlan.daysLeft(DateTime(2028, 3), DateTime(2028, 2, 28, 23)), 2);
  });
  test(
      'per-car document renewals, deletion, backup, plate change and ordinary reminders',
      () async {
    final dir = await Directory.systemTemp.createTemp('rakrot-docs');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    SharedPreferences.setMockInitialValues({});
    Hive.init(dir.path);
    Hive.registerAdapter(CarModelAdapter());
    final state = AppState();
    await state.loadAllData();
    await state.addReminder(
        {'id': 1, 'title': 'service', 'type': 'date', 'dueDate': '2030-01-10'});
    for (final plate in ['A', 'B']) {
      await state.addCar({'plate': plate});
      for (final type in VehicleDocument.values) {
        await state.setDocument(plate, type, DateTime(2030, 1, 1));
      }
    }
    final ids = state.documents
        .expand((r) => DocumentPlan.alerts(r, DateTime(2029)))
        .map((a) => a.id)
        .toSet();
    expect(ids.length, 24);
    expect(ids.contains(1), isFalse);
    final id = state.documents.first['id'];
    await state.setDocument('A', VehicleDocument.tax, DateTime(2031, 2, 1));
    expect(state.documents.first['id'], id);
    expect(state.documents.first['dueDate'], '2031-02-01');
    final backup = state.exportBackupJson();
    final db = DataService();
    await db.stageRestore();
    await db.clearAllData();
    await db.recoverRestore();
    await db.recoverRestore();
    await state.loadAllData();
    expect(state.documents.length, 6);
    expect(await state.importBackupJson('{"app":"Rakrot"}'), isFalse);
    expect(state.documents.length, 6);
    await state.setDocument('A', VehicleDocument.tax, null);
    expect(state.documents.length, 5);
    expect(await state.importBackupJson(backup), isTrue);
    expect(state.documents.length, 6);
    await state.updateCar(0, {'plate': 'C'});
    expect(state.getFilteredReminders(carIdentifier: 'C').length, 3);
    await state.deleteCar(0, plate: 'C');
    expect(state.documents.length, 3);
    expect(state.reminders.first['id'], 1);
  });
}
