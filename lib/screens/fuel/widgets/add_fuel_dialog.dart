import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/app_state.dart';
import '../../../../services/fallback_oil_prices.dart';

class AddFuelDialog extends StatefulWidget {
  final String? initialCarPlate;
  const AddFuelDialog({super.key, this.initialCarPlate});

  @override
  State<AddFuelDialog> createState() => _AddFuelDialogState();
}

class _AddFuelDialogState extends State<AddFuelDialog> {
  final _formKey = GlobalKey<FormState>();
  String? selectedFuel;
  String? _selectedCarPlate;
  double totalAmountInput = 0.0;
  double pricePerLiter = 0.0;
  double _calculatedLiters = 0.0;

  static const oilTypes = [
    'ดีเซล ซูเปอร์พาวเวอร์',
    'ดีเซล B7',
    'เบนซิน',
    'แก๊สโซฮอล์ 95 (ซูเปอร์พาวเวอร์)',
    'แก๊สโซฮอล์ 95',
    'แก๊สโซฮอล์ 91',
    'แก๊สโซฮอล์ E20',
    'แก๊สโซฮอล์ E85',
  ];

  final TextEditingController _totalAmountController = TextEditingController();
  final TextEditingController _mileageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    selectedFuel = oilTypes.first;
    pricePerLiter = FallbackOilPrices.getPrice(selectedFuel!);
    _totalAmountController.text = '0.0';
    _selectedCarPlate = widget.initialCarPlate;
    _updateCalculatedLiters();
  }

  @override
  void dispose() {
    _totalAmountController.dispose();
    _mileageController.dispose();
    super.dispose();
  }

  void _updateCalculatedLiters() {
    if (pricePerLiter > 0) {
      _calculatedLiters = totalAmountInput / pricePerLiter;
    } else {
      _calculatedLiters = 0.0;
    }
  }

  void _onFuelChanged(String? value) {
    if (value == null) return;
    setState(() {
      selectedFuel = value;
      pricePerLiter = FallbackOilPrices.getPrice(value);
      _updateCalculatedLiters();
    });
  }

  void _onTotalAmountChanged(String val) {
    setState(() {
      totalAmountInput = double.tryParse(val) ?? 0.0;
      _updateCalculatedLiters();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final cars = appState.cars;

    if (_selectedCarPlate == null && cars.isNotEmpty) {
      _selectedCarPlate = cars.first['plate'];
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        'บันทึกการเติมน้ำมัน',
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
                    DropdownButtonFormField<String>(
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

              // Dropdown ชนิดน้ำมัน
              DropdownButtonFormField<String>(
                initialValue: oilTypes.contains(selectedFuel) ? selectedFuel : oilTypes.first,
                items: oilTypes
                    .map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        ))
                    .toList(),
                onChanged: _onFuelChanged,
                decoration: const InputDecoration(
                  labelText: 'ชนิดน้ำมัน',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_gas_station),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
              const SizedBox(height: 16),

              // จำนวนเงิน
              TextFormField(
                controller: _totalAmountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'จำนวนเงิน (บาท)',
                  hintText: 'เช่น 500.0',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                  suffixText: 'บาท',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onChanged: _onTotalAmountChanged,
                validator: (val) {
                  if (val == null || val.isEmpty) {
                    return 'กรุณาป้อนจำนวนเงิน';
                  }
                  final amt = double.tryParse(val);
                  if (amt == null || amt <= 0) {
                    return 'จำนวนเงินต้องมากกว่า 0';
                  }
                  if (pricePerLiter <= 0) {
                    return 'ไม่สามารถคำนวณลิตรได้';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // เลขไมล์ปัจจุบัน (Optional)
              TextFormField(
                controller: _mileageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'เลขไมล์ปัจจุบัน (ถ้ามี)',
                  hintText: 'เช่น 120500',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.speed),
                  suffixText: 'กม.',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
              const SizedBox(height: 16),

              // แสดงราคาต่อลิตร
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                ),
                width: double.infinity,
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface),
                    children: <TextSpan>[
                      const TextSpan(text: 'ราคาต่อลิตร: '),
                      TextSpan(
                        text: pricePerLiter.toStringAsFixed(2),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const TextSpan(text: ' บาท'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // แสดงจำนวนลิตรที่คำนวณได้
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                ),
                width: double.infinity,
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface),
                    children: <TextSpan>[
                      const TextSpan(text: 'จะได้รับน้ำมันประมาณ: '),
                      TextSpan(
                        text: _calculatedLiters.toStringAsFixed(2),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                      const TextSpan(text: ' ลิตร'),
                    ],
                  ),
                ),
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
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              if (pricePerLiter <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ไม่สามารถบันทึกได้: ราคาต่อลิตรไม่ถูกต้อง')),
                );
                return;
              }

              final mileage = int.tryParse(_mileageController.text.trim());

              await appState.addFuelLog({
                'id': Random().nextInt(2147483647),
                'carPlate': _selectedCarPlate,
                'carIdentifier': _selectedCarPlate,
                'fuelType': selectedFuel,
                'liters': _calculatedLiters,
                'totalAmount': totalAmountInput,
                'pricePerLiter': pricePerLiter,
                'mileage': mileage,
                'date': DateTime.now().toIso8601String(),
              });

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('บันทึกประวัติการเติมน้ำมันเรียบร้อยแล้ว')),
                );
              }
            }
          },
          child: const Text('บันทึก'),
        ),
      ],
    );
  }
}
