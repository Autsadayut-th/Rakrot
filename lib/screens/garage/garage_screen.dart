import '../../core/theme/app_theme.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../widgets/shared/empty_state_widget.dart';
import '../../widgets/shared/confirm_delete_dialog.dart';
import '../../providers/app_state.dart';
import 'widgets/add_car_dialog.dart';
import 'widgets/car_detail_screen.dart';

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cars = appState.cars;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        flexibleSpace: AppTheme.header,
        title: const Text(
          'โรงจอดรถ',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => appState.loadAllData(),
        child: cars.isEmpty
            ? _buildEmptyState()
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                itemCount: cars.length,
                itemBuilder: (context, index) {
                  final car = cars[index];
                  return _buildCarCard(context, car, index, appState);
                },
              ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: FilledButton.icon(
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('เพิ่มรถ', style: TextStyle(color: Colors.white)),
          onPressed: () {
            showDialog(context: context, builder: (_) => const AddCarDialog());
          },
        ),
      ),
    );
  }

  // Widget หน้าจอว่าง
  Widget _buildEmptyState() {
    return const EmptyStateWidget(
      icon: Icons.garage_rounded,
      iconColor: Color(0xFF7986CB),
      iconBackgroundColor: Color(0xFFE8EAF6),
      title: 'โรงรถว่างเปล่า',
      subtitle: 'กดปุ่ม + เพื่อเพิ่มรถของคุณ',
    );
  }

  // Widget การ์ดรถ
  Widget _buildCarCard(BuildContext context, Map<String, dynamic> car,
      int index, AppState appState) {
    final String name = car['name'] ?? 'รถของฉัน';
    final String year = car['year']?.toString().trim() ?? '';
    final String plate = car['plate'] ?? '-';
    final String? imagePath = car['imagePath'];

    bool hasImage = false;
    if (imagePath != null && imagePath.isNotEmpty) {
      if (File(imagePath).existsSync()) {
        hasImage = true;
      }
    }

    // สร้าง subtitle จากปีรถที่มีจริงใน CarModel
    final String subtitle = year.isNotEmpty ? 'ปีรถ $year' : 'ไม่ระบุปีรถ';

    return Dismissible(
      key: Key(car['id']?.toString() ?? index.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.red[400],
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('ลบรถ',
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
          content:
              'คุณต้องการลบรถคันนี้และข้อมูลที่เกี่ยวข้องทั้งหมดใช่หรือไม่?',
        );
      },
      onDismissed: (_) async {
        await appState.deleteCar(index, plate: car['plate']);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ลบรถเรียบร้อยแล้ว')),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            gradient: AppTheme.gradient,
            borderRadius: BorderRadius.circular(20)),
        child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          CarDetailScreen(car: car, carIndex: index))),
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 12, 6),
                  child: Column(children: [
                    Row(children: [
                      Hero(
                          tag: 'car_image_$index',
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox.square(
                                  dimension: 56,
                                  child: hasImage
                                      ? Image.file(File(imagePath!),
                                          fit: BoxFit.cover)
                                      : const ColoredBox(
                                          color: Colors.white12,
                                          child: Icon(
                                              Icons.directions_car_rounded,
                                              size: 34,
                                              color: Colors.white))))),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(name,
                                style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                            Text('$plate  •  $subtitle',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13)),
                          ])),
                      const Icon(Icons.chevron_right_rounded,
                          color: Colors.white70),
                    ]),
                    const Divider(height: 24, color: Colors.white24),
                    Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            const Text('ค่าใช้จ่ายสะสม',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            FittedBox(
                                child: Text(
                                    '฿${NumberFormat('#,##0.00', 'th').format(appState.getTotalCost(carIdentifier: plate))}',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF87F3DB)))),
                          ])),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined,
                            color: Colors.white),
                        tooltip: 'แก้ไขข้อมูลรถ',
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (_) => AddCarDialog(
                              carIndex: index,
                              existingCar: car,
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Color(0xFFFFB4AB)),
                        tooltip: 'ลบรถคันนี้',
                        onPressed: () async {
                          final confirm = await ConfirmDeleteDialog.show(
                            context,
                            content:
                                'คุณต้องการลบรถคันนี้และข้อมูลที่เกี่ยวข้องทั้งหมดใช่หรือไม่?',
                          );
                          if (confirm == true) {
                            await appState.deleteCar(index,
                                plate: car['plate']);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('ลบรถเรียบร้อยแล้ว')),
                              );
                            }
                          }
                        },
                      ),
                    ]),
                  ])),
            )),
      ),
    );
  }
}
