import '../statistics/statistics_screen.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../widgets/update_dialog.dart';

import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

// Import Screens
import '../../providers/app_state.dart';
import '../garage/garage_screen.dart';
import '../service/service_log_screen.dart';
import '../fuel/fuel_log_screen.dart';
import '../reminders/reminders_screen.dart';
import '../reminders/documents_screen.dart';
import '../garage/widgets/add_car_dialog.dart';
import '../fuel/widgets/add_fuel_dialog.dart';
import 'package:flutter/services.dart';
import '../service/widgets/add_service_dialog.dart';
import '../reminders/widgets/add_reminder_dialog.dart';
import '../settings/settings_screen.dart';
import '../../widgets/shared/fuel_consumption_card.dart';
import 'widgets/analytics_widget.dart';
import 'widgets/car_carousel_widget.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  AppLifecycleListener? _updates;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      void check() {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          checkUpdates(context);
        }
      }

      _updates = AppLifecycleListener(onResume: check);
      WidgetsBinding.instance.addPostFrameCallback((_) => check());
    }
  }

  @override
  void dispose() {
    _updates?.dispose();
    super.dispose();
  }

  int _currentIndex = 0;

  // รายการหน้าจอหลัก
  final List<Widget> _screens = [
    const SizedBox(), // Placeholder สำหรับ DashboardHome (จะถูกใส่ใน build)
    const GarageScreen(),
    const ServiceLogScreen(),
    const FuelLogScreen(),
    const RemindersScreen(),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // สร้างหน้า DashboardHome โดยส่ง Callback สำหรับเปลี่ยนหน้าไปด้วย
    final dashboardHome = DashboardHomeScreen(
      onTabChange: _onTabTapped,
    );

    return Scaffold(
      // ถ้า index = 0 ให้โชว์ DashboardHome, ถ้าไม่ใช่ ให้โชว์หน้าตาม List
      body: _currentIndex == 0 ? dashboardHome : _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Theme.of(context).cardColor,
          selectedItemColor: Theme.of(context).colorScheme.primary,
          unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
          selectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_rounded), label: 'หน้าหลัก'),
            BottomNavigationBarItem(
                icon: Icon(Icons.garage_rounded), label: 'โรงรถ'),
            BottomNavigationBarItem(
                icon: Icon(Icons.handyman_rounded), label: 'ซ่อมบำรุง'),
            BottomNavigationBarItem(
                icon: Icon(Icons.local_gas_station_rounded), label: 'น้ำมัน'),
            BottomNavigationBarItem(
                icon: Icon(Icons.notifications_active_rounded),
                label: 'แจ้งเตือน'),
          ],
        ),
      ),
    );
  }
}

// --- Dashboard Home Component ---

class DashboardHomeScreen extends StatelessWidget {
  final Function(int) onTabChange;

  const DashboardHomeScreen({super.key, required this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cars = appState.cars;
    final accent = Theme.of(context).colorScheme.primary;
    final plate =
        appState.selectedCarFilter ?? cars.firstOrNull?['plate'] as String?;
    final services = appState.services;
    final fuelLogs = appState.fuelLogs;
    final reminders = appState.reminders;

    // ดึงข้อมูลล่าสุด
    final latestService = services.isNotEmpty ? services.first : null;
    final latestFuelLog = fuelLogs.isNotEmpty ? fuelLogs.first : null;
    final active = reminders.where((r) => !(r['isCompleted'] ?? false) && (r['document']==null || r['dueDate']!=null));
    final dated = active.where((r) => r['type'] == 'date').toList()
      ..sort((a, b) => (a['dueDate'] ?? '').compareTo(b['dueDate'] ?? ''));
    final upcomingReminders =
        [...dated, ...active.where((r) => r['type'] != 'date')].take(2);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        flexibleSpace: AppTheme.header,
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.directions_car_filled,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            const Flexible(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Rakrot',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 21))),
            ),
          ],
        ),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'รายการแจ้งเตือน',
            onPressed: () => onTabChange(4),
            icon: Badge.count(
                count: active.length,
                isLabelVisible: active.isNotEmpty,
                child: const Icon(Icons.notifications_none_rounded,
                    color: Colors.white)),
          ),
          IconButton(
            icon: Icon(
              appState.isDarkMode ? Icons.wb_sunny : Icons.nightlight_round,
              color: Colors.white,
            ),
            tooltip: 'สลับโหมดมืด/สว่าง',
            onPressed: () {
              HapticFeedback.lightImpact();
              appState.toggleDarkMode();
            },
          ),
          IconButton(
            tooltip: 'ตั้งค่า',
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => appState.loadAllData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cars.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
                  child: Row(children: [
                    Expanded(
                        child: Text('รถของฉัน • ${cars.length} คัน',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold))),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: accent),
                      onPressed: () => showDialog(
                          context: context,
                          builder: (_) => const AddCarDialog()),
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('เพิ่มรถ'),
                    ),
                  ]),
                ),
                const CarCarouselWidget(),
              ],
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (cars.isNotEmpty) ...[
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildQuickAction(
                                context,
                                'เติมน้ำมัน',
                                Icons.local_gas_station_rounded,
                                Colors.teal,
                                () => showDialog(
                                    context: context,
                                    builder: (_) =>
                                        AddFuelDialog(initialCarPlate: plate))),
                            _buildQuickAction(
                                context,
                                'บันทึกซ่อม',
                                Icons.build_rounded,
                                Colors.blue,
                                () => showDialog(
                                    context: context,
                                    builder: (_) => AddServiceDialog(
                                        initialCarPlate: plate))),
                            _buildQuickAction(
                                context,
                                'ตั้งเตือน',
                                Icons.add_alert_rounded,
                                Colors.orange,
                                () => showDialog(
                                    context: context,
                                    builder: (_) => AddReminderDialog(
                                        initialCarPlate: plate))),
                            _buildQuickAction(
                                context,
                                'เอกสารรถ',
                                Icons.folder_copy_rounded,
                                Colors.deepPurple,
                                () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => DocumentsScreen(
                                            initialCarPlate: plate)))),
                          ]),
                      const SizedBox(height: 16),
                    ],
                    Card(
                        child: ListTile(
                      leading: Icon(Icons.bar_chart_rounded,
                          color: Theme.of(context).colorScheme.secondary),
                      title: const Text('สถิติ'),
                      subtitle: const Text('รายเดือน • รายปี • งบประมาณ'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        final original = appState.selectedCarFilter;
                        await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const StatisticsScreen()));
                        if (context.mounted &&
                            original != appState.selectedCarFilter) {
                          appState.setSelectedCarFilter(original);
                        }
                      },
                    )),
                    const SizedBox(height: 12),
                    // 📊 Analytics Chart Widget
                    const AnalyticsWidget(),
                    if (fuelLogs.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const FuelConsumptionCard(),
                    ],
                    const SizedBox(height: 16),
                    // 3. Upcoming Reminders
                    if (upcomingReminders.isNotEmpty) ...[
                      _buildSectionHeader(context, 'การแจ้งเตือนที่ใกล้ถึง',
                          () => onTabChange(4)),
                      const SizedBox(height: 8),
                      ...upcomingReminders.map((r) => _buildActivityCard(
                            context,
                            icon: Icons.notifications_active,
                            color: Colors.orange,
                            title: r['title'] ?? 'แจ้งเตือน',
                            subtitle: r['document'] != null
                                ? "${r['carPlate']} • หมดอายุ ${DateFormat('d MMM yyyy', 'th').format(DateTime.parse(r['dueDate']))}"
                                : r['type'] == 'date'
                                    ? 'วันที่: ${r['dueDate']}'
                                    : appState.forecast(r)?.summary ?? 'เลขไมล์: ${r['dueMileage']} กม.',
                            dateStr: r['dueDate'],
                          )),
                      const SizedBox(height: 20),
                    ],

                    // 4. Recent Activities (Service & Fuel)
                    if (latestService != null || latestFuelLog != null) ...[
                      Text('กิจกรรมล่าสุด',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.color)),
                      const SizedBox(height: 12),
                      if (latestService != null)
                        _buildActivityCard(
                          context,
                          icon: Icons.handyman,
                          color: Colors.blue,
                          title: latestService['serviceType'] ?? 'การซ่อม',
                          subtitle:
                              '฿${latestService['cost']} • ${latestService['mileage']} กม.',
                          dateStr: latestService['date'],
                          onTap: () => onTabChange(2), // ไปหน้าซ่อม
                        ),
                      if (latestFuelLog != null)
                        _buildActivityCard(
                          context,
                          icon: Icons.local_gas_station,
                          color: Colors.green,
                          title: latestFuelLog['fuelType'] ?? 'เติมน้ำมัน',
                          subtitle:
                              '฿${latestFuelLog['totalAmount']} • ${latestFuelLog['liters']} ลิตร',
                          dateStr: latestFuelLog['date'],
                          onTap: () => onTabChange(3), // ไปหน้าน้ำมัน
                        ),
                    ],

                    // 5. Empty State (ถ้าไม่มีข้อมูลเลย)
                    if (cars.isEmpty &&
                        services.isEmpty &&
                        fuelLogs.isEmpty &&
                        reminders.isEmpty)
                      _buildEmptyDashboard(context),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Helper Widgets ---

  Widget _buildQuickAction(BuildContext context, String label, IconData icon,
      MaterialColor color, VoidCallback onTap) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color:
                  dark ? color.shade300.withValues(alpha: 0.16) : color.shade50,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(icon, color: dark ? color.shade200 : color.shade800),
          ),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _buildSectionHeader(
      BuildContext context, String title, VoidCallback onViewAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        TextButton(
          style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary),
          onPressed: onViewAll,
          child: const Text('ดูทั้งหมด'),
        ),
      ],
    );
  }

  Widget _buildActivityCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    String? dateStr,
    VoidCallback? onTap,
  }) {
    String formattedDate = '';
    if (dateStr != null) {
      try {
        final date = DateTime.parse(dateStr);
        formattedDate = DateFormat('d MMM', 'th').format(date);
      } catch (_) {}
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 13)),
                  ],
                ),
              ),
              if (formattedDate.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(formattedDate,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyDashboard(BuildContext context) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Icon(Icons.dashboard_customize_outlined,
              size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('ยินดีต้อนรับสู่ Rakrot',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 8),
          Text('เริ่มบันทึกข้อมูลรถของคุณได้เลย',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => showDialog(
                context: context, builder: (_) => const AddCarDialog()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.ocean,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
            icon: const Icon(Icons.add),
            label: const Text('เพิ่มรถคันแรก'),
          ),
        ],
      ),
    );
  }
}
