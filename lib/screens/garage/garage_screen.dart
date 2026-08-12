import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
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
        title: const Text(
          'โรงจอดรถ',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => appState.loadAllData(),
        child: cars.isEmpty
            ? _buildEmptyState()
            : ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
          itemCount: cars.length,
          itemBuilder: (context, index) {
            final car = cars[index];
            return _buildCarCard(context, car, index, appState);
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('เพิ่มรถ', style: TextStyle(color: Colors.white)),
        onPressed: () {
          showDialog(context: context, builder: (_) => const AddCarDialog());
        },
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
  Widget _buildCarCard(BuildContext context, Map<String, dynamic> car, int index, AppState appState) {
    final String name = car['name'] ?? 'รถของฉัน';
    final String make = car['make'] ?? '';
    final String model = car['model'] ?? '';
    final String year = car['year']?.toString() ?? '';
    final String plate = car['plate'] ?? '-';
    final String? imagePath = car['imagePath'];

    bool hasImage = false;
    if (imagePath != null && imagePath.isNotEmpty) {
      if (File(imagePath).existsSync()) {
        hasImage = true;
      }
    }

    // สร้าง subtitle (ยี่ห้อ รุ่น ปี)
    String subtitle = '$make $model'.trim();
    if (year.isNotEmpty) subtitle += ' • $year';
    if (subtitle.isEmpty) subtitle = 'ไม่ระบุรายละเอียด';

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
            Text('ลบรถ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 8),
            Icon(Icons.delete_outline, color: Colors.white),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        return await ConfirmDeleteDialog.show(
          context,
          content: 'คุณต้องการลบรถคันนี้และข้อมูลที่เกี่ยวข้องทั้งหมดใช่หรือไม่?',
        );
      },
      onDismissed: (_) async {
        await appState.deleteCar(index, plate: car['plate']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ลบรถเรียบร้อยแล้ว')),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        elevation: 3,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CarDetailScreen(car: car, carIndex: index),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon / Photo Car with Hero animation
                Hero(
                  tag: 'car_image_$index',
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                    ),
                    child: hasImage
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.file(File(imagePath!), fit: BoxFit.cover),
                          )
                        : const Icon(Icons.directions_car_filled, color: AppColors.primary, size: 36),
                  ),
                ),
                const SizedBox(width: 16),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.titleMedium?.color,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      // License Plate Badge & Expense Summary
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[400]!),
                              borderRadius: BorderRadius.circular(4),
                              color: Colors.white,
                            ),
                            child: Text(
                              plate,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Builder(builder: (context) {
                            final totalCost = appState.getTotalCost(carIdentifier: plate);
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '฿${totalCost.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.amber,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                ),

                // Edit & Delete Action Buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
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
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      tooltip: 'ลบรถคันนี้',
                      onPressed: () async {
                        final confirm = await ConfirmDeleteDialog.show(
                          context,
                          content: 'คุณต้องการลบรถคันนี้และข้อมูลที่เกี่ยวข้องทั้งหมดใช่หรือไม่?',
                        );
                        if (confirm == true) {
                          await appState.deleteCar(index, plate: car['plate']);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('ลบรถเรียบร้อยแล้ว')),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}