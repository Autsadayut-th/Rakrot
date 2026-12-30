import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../../providers/app_state.dart';
import '../../garage/widgets/car_detail_screen.dart';

class CarCarouselWidget extends StatefulWidget {
  const CarCarouselWidget({super.key});

  @override
  State<CarCarouselWidget> createState() => _CarCarouselWidgetState();
}

class _CarCarouselWidgetState extends State<CarCarouselWidget> {
  late final PageController _pageController;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final selected =
        state.cars.indexWhere((c) => c['plate'] == state.selectedCarFilter);
    _currentPage = selected < 0 ? 0 : selected;
    _pageController =
        PageController(initialPage: _currentPage, viewportFraction: 0.94);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cars = appState.cars;

    if (cars.isEmpty) return const SizedBox();

    final currencyFormat = NumberFormat('#,##0.00', 'th');

    return Column(
      children: [
        SizedBox(
          height: 196 +
              (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(0, 40) *
                  6,
          child: PageView.builder(
            controller: _pageController,
            itemCount: cars.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              final plate = cars[index]['plate'];
              appState.setSelectedCarFilter(plate);
            },
            itemBuilder: (context, index) {
              final car = cars[index];
              final String name = car['name'] ?? 'รถยนต์';
              final String plate = car['plate'] ?? '-';
              final String year = car['year']?.toString() ?? '-';
              final String? imagePath = car['imagePath'];

              final totalCost = appState.getTotalCost(carIdentifier: plate);
              final km = appState.getLatestCarMileage(plate);
              final isSelected = _currentPage == index;

              bool hasImage = false;
              if (imagePath != null && imagePath.isNotEmpty) {
                if (File(imagePath).existsSync()) {
                  hasImage = true;
                }
              }

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: isSelected
                        ? [AppTheme.navy, AppTheme.ocean]
                        : [const Color(0xFF334155), const Color(0xFF1E293B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.3)
                          : Colors.black.withValues(alpha: 0.1),
                      blurRadius: isSelected ? 12 : 6,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CarDetailScreen(car: car, carIndex: index),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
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
                                              color: Colors.white,
                                              size: 34)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                                child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold)),
                                Text('$plate  •  ปี $year',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 13)),
                              ],
                            )),
                            const Icon(Icons.chevron_right_rounded,
                                color: Colors.white70),
                          ]),
                          const Divider(color: Colors.white24, height: 1),
                          Row(children: [
                            _reading(
                                'เลขไมล์ล่าสุด',
                                km == null
                                    ? 'ยังไม่ระบุ'
                                    : '${NumberFormat('#,##0.###', 'th').format(km)} กม.',
                                Colors.white),
                            const SizedBox(width: 12),
                            _reading(
                                'ค่าใช้จ่ายสะสม',
                                '฿${currencyFormat.format(totalCost)}',
                                const Color(0xFF87F3DB)),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Indicator Dots
        if (cars.length > 1)
          Wrap(
            alignment: WrapAlignment.center,
            children: List.generate(
              cars.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                width: _currentPage == i ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _currentPage == i
                      ? Theme.of(context).colorScheme.onSurface
                      : Colors.grey[400],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _reading(String label, String value, Color color) {
    return Expanded(
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    fontFeatures: const [FontFeature.tabularFigures()]))),
      ],
    ));
  }
}
