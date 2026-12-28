import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/shared/empty_state_widget.dart';
import '../../widgets/shared/confirm_delete_dialog.dart';
import '../../widgets/shared/fuel_consumption_card.dart';
import '../../providers/app_state.dart';
import 'widgets/add_fuel_dialog.dart';

class FuelLogScreen extends StatefulWidget {
  const FuelLogScreen({super.key});

  @override
  State<FuelLogScreen> createState() => _FuelLogScreenState();
}

class _FuelLogScreenState extends State<FuelLogScreen> {
  final _currencyFormat = NumberFormat("#,##0.00", "th");
  final _numberFormat = NumberFormat("#,##0.##", "th");
  final _intFormat = NumberFormat("#,##0", "th");

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cars = appState.cars;
    final fuelLogs = appState.getFilteredFuelLogs();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'ประวัติการเติมน้ำมัน',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 🚘 Header เลือกคัดกรองตามรถ
          if (cars.isNotEmpty) Builder(builder: (context) {
            final uniquePlates = <String>{};
            final dropdownItems = <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                value: null,
                child: Row(
                  children: [
                    Icon(Icons.directions_car, size: 18, color: AppColors.primary),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'แสดงข้อมูลรถทั้งหมด',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ];

            for (var car in cars) {
              final plate = (car['plate'] as String?)?.trim() ?? '';
              if (plate.isNotEmpty && uniquePlates.add(plate)) {
                final name = car['name'] ?? '';
                dropdownItems.add(
                  DropdownMenuItem<String?>(
                    value: plate,
                    child: Text('$name ($plate)'),
                  ),
                );
              }
            }

            final String? safeValue = (appState.selectedCarFilter != null && uniquePlates.contains(appState.selectedCarFilter))
                ? appState.selectedCarFilter
                : null;

            return Container(
              color: AppColors.primary,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: safeValue,
                    isExpanded: true,
                    hint: const Row(
                      children: [
                        Icon(Icons.directions_car, size: 18, color: AppColors.primary),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'แสดงข้อมูลรถทั้งหมด',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    items: dropdownItems,
                    onChanged: (val) {
                      appState.setSelectedCarFilter(val);
                    },
                  ),
                ),
              ),
            );
          }),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () => appState.loadAllData(),
              child: fuelLogs.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                      itemCount: fuelLogs.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: FuelConsumptionCard(),
                          );
                        }
                        final logIndex = index - 1;
                        final log = fuelLogs[logIndex];
                        return _buildFuelCard(context, log, logIndex, appState);
                      },
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('บันทึก', style: TextStyle(color: Colors.white)),
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => AddFuelDialog(initialCarPlate: appState.selectedCarFilter),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return const EmptyStateWidget(
      icon: Icons.local_gas_station_rounded,
      iconColor: Color(0xFF66BB6A),
      iconBackgroundColor: Color(0xFFE8F5E9),
      title: 'ยังไม่มีประวัติการเติมน้ำมัน',
      subtitle: 'กดปุ่ม + เพื่อเริ่มบันทึก',
    );
  }

  Widget _buildFuelCard(BuildContext context, Map<String, dynamic> log, int index, AppState appState) {
    final dateStr = log['date'] ?? DateTime.now().toIso8601String();
    DateTime dateObj;
    try {
      dateObj = DateTime.parse(dateStr);
    } catch (_) {
      dateObj = DateTime.now();
    }

    final double totalAmount = double.tryParse(log['totalAmount'].toString()) ?? 0.0;
    final double liters = double.tryParse(log['liters'].toString()) ?? 0.0;
    final String fuelType = log['fuelType'] ?? 'น้ำมัน';
    final String carPlate = log['carPlate'] ?? '';
    final double pricePerLiter = liters > 0 ? totalAmount / liters : 0;
    final int? mileage = int.tryParse(log['mileage']?.toString() ?? '');
    final economy = appState.getFuelEconomyForLog(log);

    return Dismissible(
      key: Key(log['id']?.toString() ?? index.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.red[400],
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('ลบรายการ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 8),
            Icon(Icons.delete_outline, color: Colors.white),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        return await ConfirmDeleteDialog.show(
          context,
          content: 'คุณต้องการลบประวัติการเติมน้ำมันนี้ใช่หรือไม่?',
        );
      },
      onDismissed: (_) async {
        await appState.deleteFuelLog(log);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ลบรายการเรียบร้อย'), duration: Duration(seconds: 2)),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          tooltip: 'แก้ไขรายการเติมน้ำมัน',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => showDialog(
                            context: context,
                            builder: (_) => AddFuelDialog(original: log),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    fuelType,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  if (carPlate.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        carPlate,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('d MMM yyyy • HH:mm', 'th').format(dateObj),
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '฿${_currencyFormat.format(totalAmount)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Wrap(
                spacing: 24,
                runSpacing: 10,
                children: [
                  _buildInfoColumn('การเติม', log['fullTank'] == null ? 'ไม่ระบุ' :
                      log['fullTank'] == true ? 'เต็มถัง' : 'บางส่วน'),
                  _buildInfoColumn('ปริมาณ', '${_numberFormat.format(liters)} ลิตร'),
                  _buildInfoColumn('ราคา/ลิตร', '฿${_numberFormat.format(pricePerLiter)}'),
                  if (mileage != null && mileage > 0)
                    _buildInfoColumn(
                      'เลขไมล์',
                      economy != null
                          ? '${_intFormat.format(mileage)} กม. (+${_intFormat.format(economy['distanceKm']!)} กม.)'
                          : '${_intFormat.format(mileage)} กม.',
                    ),
                ],
              ),
              if (economy != null)
                Builder(builder: (context) {
                  final lPerKm = economy['litersPerKm']!.toStringAsFixed(3);
                  final kmL = economy['kmPerLiter']!.toStringAsFixed(1);
                  final cKm = economy['costPerKm']!.toStringAsFixed(2);
                  final isDark = Theme.of(context).brightness == Brightness.dark;

                  return Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.eco,
                          size: 14,
                          color: isDark ? Colors.greenAccent[200] : Colors.green[700],
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '$lPerKm ลิตร/กม. • $kmL กม./ลิตร • $cKm บาท/กม.',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.greenAccent[200] : Colors.green[800],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    );
  }
}