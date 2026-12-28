import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/shared/empty_state_widget.dart';
import '../../widgets/shared/confirm_delete_dialog.dart';
import '../../widgets/shared/receipt_viewer_dialog.dart';
import '../../providers/app_state.dart';
import 'widgets/add_service_dialog.dart';

class ServiceLogScreen extends StatefulWidget {
  const ServiceLogScreen({super.key});

  @override
  State<ServiceLogScreen> createState() => _ServiceLogScreenState();
}

class _ServiceLogScreenState extends State<ServiceLogScreen> {
  final _currencyFormat = NumberFormat("#,##0.00", "th");
  final _dateFormat = DateFormat('d MMM yyyy', 'th');
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cars = appState.cars;
    var services = appState.getFilteredServices();

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      services = services.where((s) {
        final title = (s['serviceType'] ?? '').toString().toLowerCase();
        final note = (s['note'] ?? '').toString().toLowerCase();
        final plate = (s['carPlate'] ?? '').toString().toLowerCase();
        return title.contains(q) || note.contains(q) || plate.contains(q);
      }).toList();
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'ประวัติการซ่อมบำรุง',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 🔍 Search Bar
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'ค้นหาประวัติซ่อม (อะไหล่, หมายเหตุ, ทะเบียน)...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                fillColor: Theme.of(context).cardColor,
                filled: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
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
                    Text('แสดงข้อมูลรถทั้งหมด'),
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
                        Text('แสดงข้อมูลรถทั้งหมด'),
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
              child: services.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                      itemCount: services.length,
                      itemBuilder: (context, index) {
                        final service = services[index];
                        return _buildServiceCard(context, service, index, appState);
                      },
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.build, color: Colors.white),
        label: const Text('บันทึกซ่อม', style: TextStyle(color: Colors.white)),
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => AddServiceDialog(initialCarPlate: appState.selectedCarFilter),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return const EmptyStateWidget(
      icon: Icons.build_circle_outlined,
      iconColor: Color(0xFF64B5F6),
      iconBackgroundColor: Color(0xFFE3F2FD),
      title: 'ยังไม่มีประวัติการซ่อม',
      subtitle: 'บันทึกการเปลี่ยนอะไหล่หรือเช็คระยะที่นี่',
    );
  }

  Widget _buildServiceCard(BuildContext context, Map<String, dynamic> service, int index, AppState appState) {
    final dateStr = service['date'] ?? DateTime.now().toIso8601String();
    DateTime dateObj;
    try {
      dateObj = DateTime.parse(dateStr);
    } catch (_) {
      dateObj = DateTime.now();
    }

    final double cost = double.tryParse(service['cost'].toString()) ?? 0.0;
    final String mileage = service['mileage']?.toString() ?? '-';
    final String title = service['serviceType'] ?? 'ซ่อมบำรุงทั่วไป';
    final String note = service['note'] ?? '';
    final String carPlate = service['carPlate'] ?? '';

    return Dismissible(
      key: Key(service['id']?.toString() ?? index.toString()),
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
          content: 'ต้องการลบประวัติการซ่อมนี้ใช่หรือไม่?',
        );
      },
      onDismissed: (_) async {
        await appState.deleteService(index, id: service['id']);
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
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.handyman_outlined, color: Colors.blue[800], size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(_dateFormat.format(dateObj), style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                            if (carPlate.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(carPlate, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '฿${_currencyFormat.format(cost)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primary),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoColumn(Icons.speed, 'เลขไมล์', '$mileage กม.'),
                  if (note.isNotEmpty) ...[
                    const SizedBox(width: 24),
                    Expanded(
                      child: _buildInfoColumn(Icons.note_alt_outlined, 'หมายเหตุ', note),
                    ),
                  ],
                ],
              ),
              if (service['receiptPath'] != null && service['receiptPath'].toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    ReceiptViewerDialog.show(
                      context,
                      imagePath: service['receiptPath'],
                      title: 'ใบเสร็จ: ${service['serviceType']}',
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long, size: 14, color: Colors.blue),
                        SizedBox(width: 6),
                        Text(
                          'ดูรูปใบเสร็จ/บิลแนบ 🔍',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoColumn(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: Colors.grey[500]),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}