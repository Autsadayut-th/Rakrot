import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../providers/app_state.dart';
import '../../../../services/fallback_oil_prices.dart';
import '../../../../services/oil_price_service.dart';

class AddFuelDialog extends StatefulWidget {
  final String? initialCarPlate;
  final Future<Map<String, double>> Function()? priceFetcher;

  const AddFuelDialog({
    super.key,
    this.initialCarPlate,
    this.priceFetcher,
  });

  @override
  State<AddFuelDialog> createState() => _AddFuelDialogState();
}

class _AddFuelDialogState extends State<AddFuelDialog> {
  final _formKey = GlobalKey<FormState>();
  final _intFormat = NumberFormat('#,##0', 'th');

  String? selectedFuel;
  String? _selectedCarPlate;
  double totalAmountInput = 0.0;
  double pricePerLiter = 0.0;
  double _calculatedLiters = 0.0;
  bool _userEditedPrice = false;
  Map<String, double> _livePrices = {};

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
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _litersController = TextEditingController();
  final TextEditingController _mileageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    selectedFuel = oilTypes.first;
    pricePerLiter = _defaultPriceFor(selectedFuel!);
    _priceController.text = pricePerLiter.toStringAsFixed(2);
    _selectedCarPlate = widget.initialCarPlate;
    _loadLivePrices();
  }

  @override
  void dispose() {
    _totalAmountController.dispose();
    _priceController.dispose();
    _litersController.dispose();
    _mileageController.dispose();
    super.dispose();
  }

  double _defaultPriceFor(String fuel) {
    final live = _livePrices[fuel];
    if (live != null && live > 0) return live;
    return FallbackOilPrices.getPrice(fuel);
  }

  Future<void> _loadLivePrices() async {
    final fetcher = widget.priceFetcher ?? () => OilPriceService().getLatestPrices();
    final fetched = await fetcher();
    if (!mounted || fetched.isEmpty) return;

    setState(() {
      _livePrices = fetched;
      if (!_userEditedPrice && selectedFuel != null && fetched.containsKey(selectedFuel)) {
        pricePerLiter = fetched[selectedFuel]!;
        _priceController.text = pricePerLiter.toStringAsFixed(2);
        _recalculateLitersFromAmountAndPrice();
      }
    });
  }

  void _recalculateLitersFromAmountAndPrice() {
    if (pricePerLiter > 0 && totalAmountInput > 0) {
      _calculatedLiters = totalAmountInput / pricePerLiter;
      _litersController.text = _calculatedLiters.toStringAsFixed(2);
    } else if (totalAmountInput <= 0) {
      _calculatedLiters = 0.0;
      _litersController.text = '';
    }
  }

  void _onFuelChanged(String? value) {
    if (value == null) return;
    setState(() {
      _userEditedPrice = false;
      selectedFuel = value;
      pricePerLiter = _defaultPriceFor(value);
      _priceController.text = pricePerLiter.toStringAsFixed(2);
      _recalculateLitersFromAmountAndPrice();
    });
  }

  void _onTotalAmountChanged(String val) {
    setState(() {
      totalAmountInput = double.tryParse(val.trim()) ?? 0.0;
      _recalculateLitersFromAmountAndPrice();
    });
  }

  void _onPriceChanged(String val) {
    setState(() {
      _userEditedPrice = true;
      pricePerLiter = double.tryParse(val.trim()) ?? 0.0;
      _recalculateLitersFromAmountAndPrice();
    });
  }

  void _onLitersChanged(String val) {
    setState(() {
      _userEditedPrice = true;
      final liters = double.tryParse(val.trim()) ?? 0.0;
      _calculatedLiters = liters;
      if (liters > 0 && totalAmountInput > 0) {
        pricePerLiter = totalAmountInput / liters;
        _priceController.text = pricePerLiter.toStringAsFixed(2);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final cars = appState.cars;

    final validPlates = <String>[];
    final seenPlates = <String>{};
    for (final car in cars) {
      final plate = (car['plate'] as String?)?.trim() ?? '';
      if (plate.isNotEmpty && seenPlates.add(plate)) {
        validPlates.add(plate);
      }
    }

    if (validPlates.isNotEmpty) {
      if (_selectedCarPlate == null || !seenPlates.contains(_selectedCarPlate)) {
        _selectedCarPlate = validPlates.first;
      }
    } else {
      _selectedCarPlate = null;
    }

    final latestKnownMileage = appState.getLatestCarMileage(_selectedCarPlate);
    final latestFuelMileage = appState.getLatestFuelMileage(_selectedCarPlate);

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
                key: const Key('fuel_amount_input'),
                controller: _totalAmountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'จำนวนเงิน (บาท)',
                  hintText: 'เช่น 1000',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                  suffixText: 'บาท',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onChanged: _onTotalAmountChanged,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'กรุณาป้อนจำนวนเงิน';
                  }
                  final amt = double.tryParse(val.trim());
                  if (amt == null || amt <= 0) {
                    return 'จำนวนเงินต้องมากกว่า 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ราคาต่อลิตร และ ปริมาณน้ำมัน (แก้ไขได้ทั้งคู่ตามหน้าตู้ปั๊ม)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('fuel_price_input'),
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'ราคา/ลิตร',
                        suffixText: '฿',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onChanged: _onPriceChanged,
                      validator: (val) {
                        final p = double.tryParse(val?.trim() ?? '');
                        if (p == null || p <= 0) return 'ระบุราคา';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      key: const Key('fuel_liters_input'),
                      controller: _litersController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'ปริมาณน้ำมัน',
                        hintText: 'ตามหน้าตู้',
                        suffixText: 'ลิตร',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onChanged: _onLitersChanged,
                      validator: (val) {
                        final l = double.tryParse(val?.trim() ?? '');
                        if (l == null || l <= 0) return 'ระบุลิตร';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // เลขไมล์ปัจจุบัน
              TextFormField(
                key: const Key('fuel_mileage_input'),
                controller: _mileageController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'เลขไมล์ปัจจุบัน (เพื่อคำนวณ ลิตร/กม.)',
                  hintText: latestKnownMileage != null
                      ? 'มากกว่า ${_intFormat.format(latestKnownMileage)}'
                      : 'เช่น 120500',
                  helperText: latestKnownMileage != null
                      ? 'เลขไมล์ล่าสุดของรถคันนี้: ${_intFormat.format(latestKnownMileage)} กม.'
                      : 'กรอกเลขไมล์ทุกครั้งที่เติมเพื่อวัด ลิตร/กม. อัตโนมัติ',
                  helperMaxLines: 2,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.speed),
                  suffixText: 'กม.',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                validator: (val) {
                  final trimmed = val?.trim() ?? '';
                  if (trimmed.isEmpty) return null;
                  final m = int.tryParse(trimmed);
                  if (m == null || m <= 0) {
                    return 'กรุณากรอกเลขไมล์ที่ถูกต้อง';
                  }
                  if (latestFuelMileage != null && m < latestFuelMileage) {
                    return 'เลขไมล์น้อยกว่าครั้งล่าสุด (${_intFormat.format(latestFuelMileage)} กม.)';
                  }
                  return null;
                },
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
              if (_calculatedLiters <= 0 || pricePerLiter <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ไม่สามารถบันทึกได้: ปริมาณหรือราคาต่อลิตรไม่ถูกต้อง')),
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
