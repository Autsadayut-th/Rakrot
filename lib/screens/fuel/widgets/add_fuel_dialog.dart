import 'package:rakrot/widgets/shared/receipt_viewer_dialog.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:rakrot/services/mileage.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../providers/app_state.dart';
import '../../../../services/fallback_oil_prices.dart';
import '../../../../services/oil_price_service.dart';

class AddFuelDialog extends StatefulWidget {
  final Map<String, dynamic>? original;
  final String? initialCarPlate;
  final Future<Map<String, double>> Function()? priceFetcher;

  const AddFuelDialog({
    super.key,
    this.original, this.initialCarPlate,
    this.priceFetcher,
  });

  @override
  State<AddFuelDialog> createState() => _AddFuelDialogState();
}

class _AddFuelDialogState extends State<AddFuelDialog> {
  bool? _fullTank = false;
  bool _saving = false;
  Object? _receiptPath;
  final _formKey = GlobalKey<FormState>();
  final _kmFormat = NumberFormat('#,##0.###', 'th');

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
    final row = widget.original;
    if (row != null) {
      _receiptPath = row['receiptPath'];
      _fullTank = row['fullTank'];
      _selectedCarPlate = row['carPlate'] ?? row['carIdentifier'];
      _mileageController.text = row['mileage']?.toString() ?? '';
      selectedFuel = row['fuelType'] ?? oilTypes.first;
      totalAmountInput = double.tryParse('${row['totalAmount']}') ?? 0;
      _calculatedLiters = double.tryParse('${row['liters']}') ?? 0;
      pricePerLiter = double.tryParse('${row['pricePerLiter']}') ??
          (_calculatedLiters > 0 ? totalAmountInput / _calculatedLiters : 0);
      _totalAmountController.text = totalAmountInput.toString();
      _litersController.text = _calculatedLiters.toString();
      _priceController.text = pricePerLiter.toStringAsFixed(2);
      return;
    }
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
      if (widget.original != null) return;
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

    if (widget.original == null && validPlates.isNotEmpty) {
      if (_selectedCarPlate == null || !seenPlates.contains(_selectedCarPlate)) {
        _selectedCarPlate = validPlates.first;
      }
    } else if (widget.original == null) {
      _selectedCarPlate = null;
    }

    final latestKnownMileage = appState.getLatestCarMileage(_selectedCarPlate);
    final latestFuelMileage = appState.getLatestFuelMileage(_selectedCarPlate);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Text(
        widget.original == null ? 'บันทึกการเติมน้ำมัน' : 'แก้ไขรายการเติมน้ำมัน',
        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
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
                      isExpanded: true,
                initialValue: selectedFuel,
                items: {...oilTypes, if (selectedFuel != null) selectedFuel!}
                    .map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        ))
                    .toList(),
                onChanged: _onFuelChanged,
                decoration: const InputDecoration(
                  labelText: 'ชนิดน้ำมัน',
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

              SwitchListTile(
                key: const Key('full_tank'),
                contentPadding: EdgeInsets.zero,
                title: const Text('เติมเต็มถัง'),
                subtitle: Text(_fullTank == null ? 'บิลเก่าไม่ระบุ • เปิดหากเติมเต็มถัง' :
                  _fullTank! ? 'ใช้เลขไมล์ครั้งนี้วัดระยะระหว่างถัง' : 'รวมลิตรเมื่อเติมเต็มถังครั้งถัดไป',
                  style: const TextStyle(fontSize:12)),
                value: _fullTank == true,
                onChanged: (value) => setState(() => _fullTank = value),
              ),
              const SizedBox(height: 8),
              // เลขไมล์ปัจจุบัน
              TextFormField(
                key: const Key('fuel_mileage_input'),
                controller: _mileageController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'เลขไมล์ปัจจุบัน (เพื่อคำนวณ ลิตร/กม.)',
                  hintText: widget.original == null && latestKnownMileage != null
                      ? 'มากกว่า ${_kmFormat.format(latestKnownMileage)}'
                      : 'เช่น 120500.5',
                  helperText: latestKnownMileage != null
                      ? 'เลขไมล์ล่าสุดของรถคันนี้: ${_kmFormat.format(latestKnownMileage)} กม.'
                      : 'กรอกเลขไมล์ทุกครั้งที่เติมเพื่อวัด ลิตร/กม. อัตโนมัติ',
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.speed),
                  suffixText: 'กม.',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                validator: (val) {
                  final trimmed = val?.trim() ?? '';
                  if (trimmed.isEmpty) return _fullTank == true ? 'กรอกเลขไมล์เมื่อเติมเต็มถัง' : null;
                  final m = parseMileage(trimmed);
                  if (m == null || m <= 0) {
                    return 'กรอกเลขไมล์มากกว่า 0 ทศนิยมไม่เกิน 3 ตำแหน่ง';
                  }
                  final original = widget.original;
                  if (original != null) {
                    final date = DateTime.parse(original['date']);
                    for (final other in appState.fuelLogs) {
                      if ((other['carPlate'] ?? other['carIdentifier']) != _selectedCarPlate) continue;
                      final time = DateTime.tryParse('${other['date']}');
                      final km = num.tryParse('${other['mileage']}');
                      if (time == null || km == null || km <= 0) continue;
                      if (time.isBefore(date) && m < km) return 'ต้องไม่น้อยกว่า $km กม.';
                      if (time.isAfter(date) && m > km) return 'ต้องไม่เกิน $km กม.';
                    }
                    return null;
                  }
                  if (latestFuelMileage != null && m < latestFuelMileage) {
                    return 'เลขไมล์น้อยกว่าครั้งล่าสุด (${_kmFormat.format(latestFuelMileage)} กม.)';
                  }
                  return null;
                },
              ),
              const SizedBox(height:12),
              PhotoAttachment(
                label: 'ใบเสร็จ',
                value: _receiptPath,
                enabled: !_saving,
                onBusy: (busy) => setState(() => _saving = busy),
                onChanged: (bytes) async => setState(() => _receiptPath = bytes),
              ),
              const SizedBox(height:12),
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
              if (_calculatedLiters <= 0 || pricePerLiter <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ไม่สามารถบันทึกได้: ปริมาณหรือราคาต่อลิตรไม่ถูกต้อง')),
                );
                return;
              }

              final mileage = parseMileage(_mileageController.text);

              final log = <String, dynamic>{
                if (widget.original == null) 'id': Random().nextInt(2147483647),
                'carPlate': _selectedCarPlate,
                'carIdentifier': _selectedCarPlate,
                'receiptPath': _receiptPath,
                'fuelType': selectedFuel,
                if (_fullTank != null) 'fullTank': _fullTank,
                'liters': _calculatedLiters,
                'totalAmount': totalAmountInput,
                'pricePerLiter': pricePerLiter,
                'mileage': mileage,
                if (widget.original == null) 'date': DateTime.now().toIso8601String(),
              };
              final original = widget.original;
              setState(() => _saving = true);
              try {
                if (original == null) {
                  await appState.addFuelLog(log);
                } else {
                  await appState.editRecord(original, log, fuel: true);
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

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('บันทึกประวัติการเติมน้ำมันเรียบร้อยแล้ว')),
                );
              }
            }
          },
          child: Text(widget.original == null ? 'บันทึก' : 'บันทึกการแก้ไข'),
        ),
      ],
    );
  }
}
