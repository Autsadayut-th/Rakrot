import 'package:rakrot/widgets/shared/receipt_viewer_dialog.dart';
import '../../widgets/shared/car_filter.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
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
  final _kmFormat = NumberFormat("#,##0.###", "th");

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    final fuelLogs = appState.getFilteredFuelLogs();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        flexibleSpace: AppTheme.header,
        title: const Text(
          'ประวัติการเติมน้ำมัน',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          const CarFilter(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => appState.loadAllData(),
              child: fuelLogs.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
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
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: FilledButton.icon(
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('บันทึกเติมน้ำมัน',
              style: TextStyle(color: Colors.white)),
          onPressed: () {
            showDialog(
              context: context,
              builder: (_) =>
                  AddFuelDialog(initialCarPlate: appState.selectedCarFilter),
            );
          },
        ),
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

  Widget _buildFuelCard(BuildContext context, Map<String, dynamic> log,
      int index, AppState appState) {
    final dateStr = log['date'] ?? DateTime.now().toIso8601String();
    DateTime dateObj;
    try {
      dateObj = DateTime.parse(dateStr);
    } catch (_) {
      dateObj = DateTime.now();
    }

    final double totalAmount =
        double.tryParse(log['totalAmount'].toString()) ?? 0.0;
    final double liters = double.tryParse(log['liters'].toString()) ?? 0.0;
    final String fuelType = log['fuelType'] ?? 'น้ำมัน';
    final String carPlate = log['carPlate'] ?? '';
    final double pricePerLiter = liters > 0 ? totalAmount / liters : 0;
    final num? mileage = num.tryParse(log['mileage']?.toString() ?? '');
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
            Text('ลบรายการ',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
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
            const SnackBar(
                content: Text('ลบรายการเรียบร้อย'),
                duration: Duration(seconds: 2)),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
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
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16),
                                  ),
                                  Text(
                                    log['fullTank'] == null
                                        ? 'ไม่ระบุการเติม'
                                        : log['fullTank'] == true
                                            ? 'เต็มถัง'
                                            : 'บางส่วน',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant),
                                  ),
                                  if (carPlate.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        carPlate,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('d MMM yyyy • HH:mm', 'th')
                                    .format(dateObj),
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12),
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
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Wrap(
                spacing: 16,
                runSpacing: 10,
                children: [
                  _buildInfoColumn(
                      'ปริมาณ', '${_numberFormat.format(liters)} ลิตร'),
                  _buildInfoColumn(
                      'ราคา/ลิตร', '฿${_numberFormat.format(pricePerLiter)}'),
                  if (mileage != null && mileage > 0)
                    _buildInfoColumn(
                      'เลขไมล์',
                      economy != null
                          ? '${_kmFormat.format(mileage)} กม. (+${_kmFormat.format(economy['distanceKm']!)} กม.)'
                          : '${_kmFormat.format(mileage)} กม.',
                    ),
                ],
              ),
              if (economy != null)
                Builder(builder: (context) {
                  final lPerKm = economy['litersPerKm']!.toStringAsFixed(3);
                  final kmL = economy['kmPerLiter']!.toStringAsFixed(1);
                  final cKm = economy['costPerKm']!.toStringAsFixed(2);
                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;

                  return Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: Colors.green.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.eco,
                          size: 14,
                          color: isDark
                              ? Colors.greenAccent[200]
                              : Colors.green[700],
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '$lPerKm ลิตร/กม. • $kmL กม./ลิตร • $cKm บาท/กม.',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.greenAccent[200]
                                  : Colors.green[800],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              if(log['receiptPath']?.toString().isNotEmpty==true)
                PhotoAttachment(label:'ใบเสร็จ',value:log['receiptPath']),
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
        Text(label,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 11)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    );
  }
}
