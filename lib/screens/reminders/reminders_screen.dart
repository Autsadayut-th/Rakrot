import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/shared/empty_state_widget.dart';
import '../../widgets/shared/confirm_delete_dialog.dart';
import '../../providers/app_state.dart';
import '../../services/notification_service.dart';
import 'widgets/add_reminder_dialog.dart';
import 'documents_screen.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final _dateFormat = DateFormat('d MMM yyyy • HH:mm', 'th');
  final _numberFormat = NumberFormat("#,##0", "th");

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cars = appState.cars;
    final filtered = appState.getFilteredReminders();
    final reminders = filtered.where((r)=>r['document']==null).toList();
    final count = filtered.length-reminders.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'รายการแจ้งเตือน',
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

          Card(
            margin: const EdgeInsets.fromLTRB(16,12,16,0),
            child: ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text('เอกสารรถ • $count รายการ'),
              subtitle: const Text('ภาษีรถ  •  พ.ร.บ.  •  ประกันรถยนต์'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,MaterialPageRoute(
                builder: (_) => const DocumentsScreen())),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => appState.loadAllData(),
              child: reminders.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                      itemCount: reminders.length,
                      itemBuilder: (context, index) {
                        final reminder = reminders[index];
                        return _buildReminderCard(context, reminder, index, appState);
                      },
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_alert, color: Colors.white),
        label: const Text('เพิ่มเตือน', style: TextStyle(color: Colors.white)),
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => AddReminderDialog(initialCarPlate: appState.selectedCarFilter),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return const EmptyStateWidget(
      icon: Icons.notifications_none_rounded,
      iconColor: Color(0xFFFFCC80),
      iconBackgroundColor: Color(0xFFFFF3E0),
      title: 'ยังไม่มีการเตือนทั่วไป',
      subtitle: 'เพิ่มการแจ้งเตือนเพื่อไม่พลาดการซ่อมบำรุง',
    );
  }

  Widget _buildReminderCard(BuildContext context, Map<String, dynamic> item, int index, AppState appState) {
    final bool isDateType = item['type'] == 'date';
    final String title = item['title'] ?? 'แจ้งเตือน';
    final String carPlate = item['carPlate'] ?? '';

    final IconData icon = isDateType ? Icons.event_available : Icons.speed;
    final Color iconBgColor = isDateType ? Colors.blue[50]! : Colors.orange[50]!;
    final Color iconColor = isDateType ? Colors.blue[700]! : Colors.orange[800]!;

    String subtitleText = '';
    String statusText = '';
    Color statusColor = Colors.grey;

    if (isDateType) {
      final dateStr = item['dueDate'];
      if (dateStr != null) {
        try {
          final date = DateTime.parse(dateStr);
          subtitleText = _dateFormat.format(date);

          final now = DateTime.now();
          if (date.isBefore(now)) {
            statusText = 'เลยกำหนด';
            statusColor = Colors.red;
          } else {
            final diff = date.difference(now);
            if (diff.inDays > 0) {
              statusText = 'อีก ${diff.inDays} วัน';
            } else {
              statusText = 'เร็วๆ นี้';
            }
            statusColor = Colors.green;
          }
        } catch (_) {
          subtitleText = 'วันที่ไม่ระบุ';
        }
      }
    } else {
      final mileage = item['dueMileage'] ?? '0';
      subtitleText = 'ครบกำหนดที่ ${_numberFormat.format(int.tryParse(mileage.toString()) ?? 0)} กม.';
      statusText = 'ตามระยะทาง';
      statusColor = Colors.orange;
    }

    return Dismissible(
      key: Key(item['id']?.toString() ?? index.toString()),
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
            Text('ลบ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 8),
            Icon(Icons.delete_outline, color: Colors.white),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        return await ConfirmDeleteDialog.show(
          context,
          content: 'ต้องการลบการแจ้งเตือนนี้ใช่หรือไม่?',
        );
      },
      onDismissed: (_) async {
        if (item['id'] is int) {
          await NotificationService().cancel(item['id']);
        }
        await appState.deleteReminder(index, id: item['id']);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ลบการแจ้งเตือนแล้ว'), duration: Duration(seconds: 2)),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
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
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(
                          subtitleText,
                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}