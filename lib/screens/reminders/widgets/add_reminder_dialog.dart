import 'dart:math';
import 'package:flutter/material.dart';
import 'package:rakrot/services/mileage.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../services/notification_service.dart';
import '../../../providers/app_state.dart';

class AddReminderDialog extends StatefulWidget {
  final String? initialCarPlate;
  const AddReminderDialog({super.key, this.initialCarPlate});

  @override
  State<AddReminderDialog> createState() => _AddReminderDialogState();
}

class _AddReminderDialogState extends State<AddReminderDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _dueController = TextEditingController();

  String _selectedType = 'date';
  String? _selectedCarPlate;
  DateTime? _selectedDateTime;
  bool _isRequestingPermission = false;

  @override
  void initState() {
    super.initState();
    _selectedCarPlate = widget.initialCarPlate;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cars = appState.cars;

    if (_selectedCarPlate == null && cars.isNotEmpty) {
      _selectedCarPlate = cars.first['plate'];
    }

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: const Text('เพิ่มการแจ้งเตือน'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 🚘 Dropdown เลือกรถ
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

                final String safeValue = (uniquePlates.contains(_selectedCarPlate))
                    ? _selectedCarPlate!
                    : uniquePlates.first;

                return Column(
                  children: [
                    DropdownButtonFormField<String>(isExpanded: true,
                      initialValue: safeValue,
                      decoration: const InputDecoration(
                        labelText: 'เลือกรถ',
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

              // หัวข้อ
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'หัวข้อการเตือน',
                  hintText: 'เช่น ต่อภาษีรถยนต์, ต่อ พ.ร.บ.',
                  prefixIcon: Icon(Icons.edit_note),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => v == null || v.trim().isEmpty ? 'กรุณาใส่หัวข้อ' : null,
              ),
              const SizedBox(height: 8),

              // Quick preset chips
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  'ต่อภาษีรถยนต์',
                  'ต่อ พ.ร.บ.',
                  'ต่อประกันภัย',
                  'เช็คระยะประจำปี',
                ].map((preset) => ActionChip(
                  label: Text(preset, style: const TextStyle(fontSize: 11)),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() {
                      _titleController.text = preset;
                    });
                  },
                )).toList(),
              ),
              const SizedBox(height: 16),

              // ประเภท
              DropdownButtonFormField<String>(isExpanded: true,
                initialValue: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'ประเภทการเตือน',
                  prefixIcon: Icon(Icons.category),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: const [
                  DropdownMenuItem(value: 'date', child: Text('เตือนตามวันที่')),
                  DropdownMenuItem(value: 'mileage', child: Text('เตือนตามเลขไมล์')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                    _dueController.clear();
                    _selectedDateTime = null;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Input ตามประเภท
              if (_selectedType == 'date')
                _buildDatePicker()
              else
                _buildMileageInput(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: _isRequestingPermission ? null : _saveReminder,
          child: _isRequestingPermission
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('บันทึก'),
        ),
      ],
    );
  }

  Widget _buildDatePicker() {
    return TextFormField(
      controller: _dueController,
      decoration: const InputDecoration(
        labelText: 'วันที่และเวลาครบกำหนด',
        suffixIcon: Icon(Icons.calendar_month),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      readOnly: true,
      onTap: () async {
        final now = DateTime.now();
        final pickedDate = await showDatePicker(
          context: context,
          initialDate: _selectedDateTime ?? now,
          firstDate: now,
          lastDate: DateTime(now.year + 5),
        );

        if (pickedDate != null && mounted) {
          final pickedTime = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(_selectedDateTime ?? now),
          );

          if (pickedTime != null) {
            setState(() {
              _selectedDateTime = DateTime(
                pickedDate.year,
                pickedDate.month,
                pickedDate.day,
                pickedTime.hour,
                pickedTime.minute,
              );
              _dueController.text = DateFormat('d/M/yyyy HH:mm').format(_selectedDateTime!);
            });
          }
        }
      },
      validator: (v) => v == null || v.isEmpty ? 'กรุณาเลือกวันที่และเวลา' : null,
    );
  }

  Widget _buildMileageInput() {
    return TextFormField(
      controller: _dueController,
      decoration: const InputDecoration(
        labelText: 'เลขไมล์ที่ครบกำหนด (กม.)',
        suffixIcon: Icon(Icons.speed),
        hintText: 'เช่น 130000.5',
        helperText: 'แจ้งเตือนล่วงหน้า 7 วันเมื่อคาดการณ์ได้',
        helperMaxLines: 2,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) {
        if (v == null || v.isEmpty) return 'กรุณาใส่เลขไมล์';
        if (parseMileage(v) == null) return 'กรอกเลขไมล์มากกว่า 0 ทศนิยมไม่เกิน 3 ตำแหน่ง';
        return null;
      },
    );
  }

  Future<void> _saveReminder() async {
    if (!_formKey.currentState!.validate()) return;

    final int reminderId = Random().nextInt(2147483647);
    final service = NotificationService();
    bool notificationScheduled = false;
    String? warningMessage;

    setState(() => _isRequestingPermission = true);

    if (_selectedType == 'date' && _selectedDateTime != null) {
      bool hasPermission = await service.requestAllPermissions();
      final now = DateTime.now();
      final notifyTime = _selectedDateTime!.subtract(const Duration(hours: 1));

      if (hasPermission) {
        if (notifyTime.isAfter(now)) {
          await service.scheduleNotification(
            id: reminderId,
            title: '🚗 ใกล้ถึงกำหนด: ${_titleController.text}',
            body: 'ครบกำหนดใน 1 ชั่วโมง (${DateFormat('HH:mm').format(_selectedDateTime!)})',
            date: notifyTime,
          );
          notificationScheduled = true;
        } else if (_selectedDateTime!.isAfter(now)) {
          await service.scheduleNotification(
            id: reminderId,
            title: '🚗 ถึงกำหนด: ${_titleController.text}',
            body: 'ถึงเวลาแล้ว (${DateFormat('HH:mm').format(_selectedDateTime!)})',
            date: _selectedDateTime!,
          );
          notificationScheduled = true;
        } else {
          await service.showNotification(
            id: reminderId,
            title: '🚗 เตือนความจำ: ${_titleController.text}',
            body: 'ครบกำหนดแล้วเมื่อ: ${_dueController.text}',
          );
        }
      } else {
        warningMessage = 'บันทึกแล้ว แต่ระบบแจ้งเตือนถูกปิดกั้นสิทธิ์';
      }
    }

    if (_selectedType == 'mileage' && !await service.requestDocumentPermission()) {
      warningMessage = 'บันทึกแล้ว แต่ยังไม่ได้อนุญาตการแจ้งเตือน';
    }
    final reminder = {
      'id': reminderId,
      'carPlate': _selectedCarPlate,
      'carIdentifier': _selectedCarPlate,
      'title': _titleController.text,
      'type': _selectedType,
      'isCompleted': false,
      'createdAt': DateTime.now().toIso8601String(),
    };

    if (_selectedType == 'date') {
      reminder['dueDate'] = _selectedDateTime!.toIso8601String();
      reminder['hasNotification'] = notificationScheduled;
    } else {
      reminder['dueMileage'] = _dueController.text.trim();
    }

    if (!mounted) return;

    await context.read<AppState>().addReminder(reminder);

    setState(() => _isRequestingPermission = false);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(warningMessage ?? 'เพิ่มรายการแจ้งเตือนสำเร็จ!'),
          backgroundColor: warningMessage != null ? Colors.orange : Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dueController.dispose();
    super.dispose();
  }
}