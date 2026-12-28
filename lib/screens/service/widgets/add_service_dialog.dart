import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/app_state.dart';
import 'package:image_picker/image_picker.dart';

class AddServiceDialog extends StatefulWidget {
  final Map<String, dynamic>? original;
  final String? initialCarPlate;
  const AddServiceDialog({super.key, this.original, this.initialCarPlate});

  @override
  State<AddServiceDialog> createState() => _AddServiceDialogState();
}

class _AddServiceDialogState extends State<AddServiceDialog> {
  bool _saving = false;
  final _formKey = GlobalKey<FormState>();
  final _typeController = TextEditingController();
  final _mileageController = TextEditingController();
  final _costController = TextEditingController();
  final _dateController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime? _selectedDate;
  String? _selectedCarPlate;
  String? _receiptPath;
  bool _autoScheduleNextService = true; // ตั้งเตือนรอบถัดไปอัตโนมัติ

  @override
  void initState() {
    super.initState();
    final row = widget.original;
    if (row != null) {
      _selectedCarPlate = row['carPlate'] ?? row['carIdentifier'];
      _mileageController.text = row['mileage']?.toString() ?? '';
      _selectedDate = DateTime.parse(row['date']);
      _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
      _typeController.text = row['serviceType'] ?? '';
      _costController.text = row['cost'].toString();
      _noteController.text = row['note'] ?? '';
      _receiptPath = row['receiptPath'];
      _autoScheduleNextService = false;
      return;
    }
    _selectedDate = DateTime.now();
    _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
    _selectedCarPlate = widget.initialCarPlate;
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'เลือกวันที่ซ่อมบำรุง',
      cancelText: 'ยกเลิก',
      confirmText: 'ตกลง',
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();
    final cars = appState.cars;

    // ตั้งค่าเริ่มต้นของรถถ้านังไม่ได้เลือก
    if (widget.original == null && _selectedCarPlate == null && cars.isNotEmpty) {
      _selectedCarPlate = cars.first['plate'];
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        widget.original == null ? 'บันทึกการซ่อมบำรุง' : 'แก้ไขรายการซ่อมบำรุง',
        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 🚘 เลือกเลือกรถ
              if (cars.isNotEmpty) Builder(builder: (context) {
                final uniquePlates = <String>{};
                final dropdownItems = <DropdownMenuItem<String>>[];

                for (var car in cars) {
                  final plate = (car['plate'] as String?)?.trim() ?? '';
                  if (plate.isNotEmpty && uniquePlates.add(plate)) {
                    final name = car['name'] ?? 'รถ';
                    dropdownItems.add(
                      DropdownMenuItem<String>(
                        value: plate,
                        child: Text('$name ($plate)'),
                      ),
                    );
                  }
                }

                if (dropdownItems.isEmpty) return const SizedBox();

                if (widget.original != null && !uniquePlates.contains(_selectedCarPlate)) {
                  return Text('รถเดิม: ${_selectedCarPlate ?? "ไม่ระบุ"}');
                }
                final String safeValue = (uniquePlates.contains(_selectedCarPlate))
                    ? _selectedCarPlate!
                    : uniquePlates.first;

                return Column(
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: safeValue,
                      decoration: const InputDecoration(
                        labelText: 'เลือกรถ',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.directions_car),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: dropdownItems,
                      onChanged: (val) {
                        setState(() {
                          _selectedCarPlate = val;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              }),

              // ประเภทการซ่อม
              TextFormField(
                controller: _typeController,
                decoration: const InputDecoration(
                  labelText: 'ประเภทการซ่อม / อะไหล่',
                  hintText: 'เช่น เปลี่ยนน้ำมันเครื่อง, ผ้าเบรก',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.build),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'กรุณาใส่ประเภทการซ่อม' : null,
              ),
              const SizedBox(height: 16),

              // เลขไมล์
              TextFormField(
                controller: _mileageController,
                decoration: const InputDecoration(
                  labelText: 'เลขไมล์ปัจจุบัน',
                  hintText: 'เช่น 120000',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.speed),
                  suffixText: 'กม.',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'กรุณาใส่เลขไมล์';
                  }
                  final mileage = int.tryParse(v);
                  if (mileage == null || mileage <= 0) {
                    return 'กรุณาใส่เลขไมล์ที่ถูกต้องและมากกว่า 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ค่าใช้จ่าย
              TextFormField(
                controller: _costController,
                decoration: const InputDecoration(
                  labelText: 'ค่าใช้จ่าย',
                  hintText: 'เช่น 1500.50',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                  suffixText: 'บาท',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'กรุณาใส่ค่าใช้จ่าย';
                  }
                  final cost = double.tryParse(v);
                  if (cost == null || cost < 0) {
                    return 'กรุณาใส่ค่าใช้จ่ายที่ถูกต้อง';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // วันที่
              TextFormField(
                controller: _dateController,
                decoration: InputDecoration(
                  labelText: 'วันที่ซ่อมบำรุง',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.calendar_today),
                  suffixIcon: Icon(Icons.arrow_drop_down, color: theme.colorScheme.onSurface),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                readOnly: true,
                onTap: () => _selectDate(context),
              ),
              const SizedBox(height: 16),

              // หมายเหตุ (Optional)
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'หมายเหตุ / อู่ที่ซ่อม (ถ้ามี)',
                  hintText: 'เช่น อู่ช่างเอก',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),

              // 🧾 แนบรูปใบเสร็จ / บิล
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: Icon(_receiptPath != null ? Icons.check_circle : Icons.receipt_long,
                    color: _receiptPath != null ? Colors.green : AppColors.primary),
                label: Text(_receiptPath != null ? 'แนบรูปใบเสร็จแล้ว' : 'แนบรูปถ่ายใบเสร็จ/บิล (ถ้ามี)'),
                onPressed: () async {
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.gallery);
                  if (picked != null) {
                    setState(() => _receiptPath = picked.path);
                  }
                },
              ),const SizedBox(height: 12),

              // 🤖 สวิตช์ตั้งเตือนรอบถัดไปให้อัตโนมัติ
              if (widget.original == null) SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('ตั้งเตือนรอบถัดไปให้อัตโนมัติ',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('+10,000 กม. จากเลขไมล์นี้', style: TextStyle(fontSize: 11)),
                value: _autoScheduleNextService,
                onChanged: (val) => setState(() => _autoScheduleNextService = val),
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.all(16.0),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: _saving ? null : () async {
            if (_formKey.currentState!.validate()) {
              final mileage = int.parse(_mileageController.text.trim());
              final serviceType = _typeController.text.trim();

              final service = <String, dynamic>{
                if (widget.original == null) 'id': Random().nextInt(2147483647),
                'carPlate': _selectedCarPlate,
                'carIdentifier': _selectedCarPlate,
                'serviceType': serviceType,
                'mileage': mileage,
                'cost': double.parse(_costController.text.trim()),
                'date': DateFormat('yyyy-MM-dd').format(_selectedDate!),
                'note': _noteController.text.trim(),
                'receiptPath': _receiptPath,
              };

              final appState = context.read<AppState>();
              final original = widget.original;
              setState(() => _saving = true);
              try {
                if (original == null) {
                  await appState.addService(service);
                } else {
                  await appState.editRecord(original, service, fuel: false);
                }
              } catch (_) {
                if (!context.mounted) return;
                setState(() => _saving = false);
                await showDialog<void>(
                  context: context,
                  builder: (_) => const AlertDialog(title: Text('บันทึกไม่สำเร็จ'), content: Text('กรุณาปิดแล้วเปิดรายการใหม่อีกครั้ง')),
                );
                return;
              }

              // 🤖 ถ้าเปิดสวิตช์ ให้สร้าง Reminder รอบถัดไปให้อัตโนมัติ (+10,000 กม.)
              if (_autoScheduleNextService) {
                final nextMileage = mileage + 10000;
                await appState.addReminder({
                  'id': Random().nextInt(2147483647),
                  'carPlate': _selectedCarPlate,
                  'carIdentifier': _selectedCarPlate,
                  'title': 'เช็คระยะถัดไป ($serviceType)',
                  'type': 'mileage',
                  'dueMileage': nextMileage.toString(),
                  'isCompleted': false,
                  'createdAt': DateTime.now().toIso8601String(),
                });
              }

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(_autoScheduleNextService
                        ? 'บันทึกซ่อมสำเร็จ และตั้งเตือนที่ ${mileage + 10000} กม. แล้ว'
                        : 'บันทึกซ่อมบำรุงสำเร็จ!'),
                  ),
                );
              }
            }
          },
          child: Text(widget.original == null ? 'บันทึก' : 'บันทึกการแก้ไข'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _typeController.dispose();
    _mileageController.dispose();
    _costController.dispose();
    _dateController.dispose();
    _noteController.dispose();
    super.dispose();
  }
}
