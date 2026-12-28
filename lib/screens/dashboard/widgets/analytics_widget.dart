import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../services/fuel_calculator.dart';
import '../../../../providers/app_state.dart';

class AnalyticsWidget extends StatefulWidget {
  const AnalyticsWidget({super.key});

  @override
  State<AnalyticsWidget> createState() => _AnalyticsWidgetState();
}

class _AnalyticsWidgetState extends State<AnalyticsWidget> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final currencyFormat = NumberFormat('#,##0.00', 'th');

    final serviceCost = appState.getTotalServiceCost();
    final fuelCost = appState.getTotalFuelCost();
    final totalCost = appState.getTotalCost();

    if (totalCost <= 0) {
      return const SizedBox();
    }

    final double servicePercent = (serviceCost / totalCost) * 100;
    final double fuelPercent = (fuelCost / totalCost) * 100;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                _selectedTab == 2
                    ? 'อัตราสิ้นเปลืองรายเดือน'
                    : 'วิเคราะห์ค่าใช้จ่าย',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              child: Row(children: [
                for (final tab in ['สัดส่วน', 'แนวโน้ม', 'กม./ลิตร'].indexed)
                  Expanded(
                      child: InkWell(
                    onTap: () => setState(() => _selectedTab = tab.$1),
                    child: Semantics(
                        selected: _selectedTab == tab.$1,
                        button: true,
                        child: Container(
                          alignment: Alignment.center,
                          constraints: const BoxConstraints(minHeight: 44),
                          decoration: BoxDecoration(
                              color: _selectedTab == tab.$1
                                  ? AppColors.primary
                                  : null,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text(tab.$2,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedTab == tab.$1
                                      ? Colors.white
                                      : null)),
                        )),
                  )),
              ]),
            ),
            const SizedBox(height: 16),
            if (_selectedTab == 0) ...[
              // Pie Chart View
              Row(
                children: [
                  SizedBox(
                    height: 120,
                    width: 120,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                        sections: [
                          if (serviceCost > 0)
                            PieChartSectionData(
                              color: Colors.blue,
                              value: serviceCost,
                              title: '${servicePercent.toStringAsFixed(0)}%',
                              radius: 35,
                              titleStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          if (fuelCost > 0)
                            PieChartSectionData(
                              color: Colors.green,
                              value: fuelCost,
                              title: '${fuelPercent.toStringAsFixed(0)}%',
                              radius: 35,
                              titleStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      children: [
                        _buildLegendRow(
                          color: Colors.blue,
                          title: 'ค่าซ่อมบำรุง',
                          valueStr: '฿${currencyFormat.format(serviceCost)}',
                        ),
                        const SizedBox(height: 12),
                        _buildLegendRow(
                          color: Colors.green,
                          title: 'ค่าน้ำมัน',
                          valueStr: '฿${currencyFormat.format(fuelCost)}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ] else if (_selectedTab == 2) ...[
              _FuelTrend(logs: appState.getFilteredFuelLogs()),
            ] else ...[
              // Monthly Trend View (คำนวณจากข้อมูลจริง 6 เดือนล่าสุด)
              Builder(builder: (context) {
                final monthlyData = appState.getMonthlyExpenses(months: 6);
                final monthFormat = DateFormat('MMM', 'th');
                final spots = <FlSpot>[];
                double maxTotal = 0.0;

                for (int i = 0; i < monthlyData.length; i++) {
                  final total = (monthlyData[i]['total'] as double?) ?? 0.0;
                  if (total > maxTotal) maxTotal = total;
                  spots.add(FlSpot(i.toDouble(), total));
                }

                return SizedBox(
                  height: 140,
                  child: LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: maxTotal > 0 ? maxTotal * 1.2 : 100,
                      gridData: const FlGridData(show: false),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final idx = spot.x.toInt();
                              final monthLabel =
                                  (idx >= 0 && idx < monthlyData.length)
                                      ? monthFormat.format(
                                          monthlyData[idx]['month'] as DateTime)
                                      : '';
                              return LineTooltipItem(
                                '$monthLabel\n฿${currencyFormat.format(spot.y)}',
                                const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (value != idx.toDouble() ||
                                  idx < 0 ||
                                  idx >= monthlyData.length) {
                                return const SizedBox.shrink();
                              }
                              final label = monthFormat.format(
                                  monthlyData[idx]['month'] as DateTime);
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: AppColors.primary,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.primary.withValues(alpha: 0.15),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLegendRow(
      {required Color color, required String title, required String valueStr}) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.color
                          ?.withValues(alpha: 0.7))),
              Text(valueStr,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FuelTrend extends StatelessWidget {
  final List<Map<String, dynamic>> logs;
  const _FuelTrend({required this.logs});

  @override
  Widget build(BuildContext context) {
    final months = FuelCalculator.monthly(logs);
    final points = <FlSpot>[];
    double peak = 0;
    for (final (i, month) in months.indexed) {
      final rate = month.kmPerLiter;
      if (rate != null && rate > peak) peak = rate;
      points.add(rate == null ? FlSpot.nullSpot : FlSpot(i.toDouble(), rate));
    }
    if (peak == 0) {
      return const Text(
          'ยังไม่มีรอบใน 6 เดือนนี้ เปิด “เติมเต็มถัง” และกรอกเลขไมล์ 2 ครั้งสำหรับรถคันเดียวกัน');
    }
    final color = Theme.of(context).brightness == Brightness.dark
        ? Colors.tealAccent
        : Colors.teal.shade800;
    final fmt = DateFormat('MMM', 'th');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('6 เดือนล่าสุด • กม./ลิตร ยิ่งสูงยิ่งประหยัด',
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 13)),
      const SizedBox(height: 12),
      LayoutBuilder(
          builder: (context, constraints) => Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: constraints.maxWidth / 12),
              child: SizedBox(
                  height: 110,
                  child: LineChart(
                      LineChartData(
                        minX: 0,
                        maxX: 5,
                        minY: 0,
                        maxY: peak * 1.15,
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(
                            drawVerticalLine: false,
                            horizontalInterval: peak / 3),
                        lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                                fitInsideHorizontally: true,
                                getTooltipItems: (spots) => spots
                                    .map((s) => LineTooltipItem(
                                        '${DateFormat('MMM yy', 'th').format(months[s.x.toInt()].month)}  ${s.y.toStringAsFixed(2)} กม./ลิตร',
                                        const TextStyle(
                                            color: Colors.white, fontSize: 12)))
                                    .toList())),
                        lineBarsData: [
                          LineChartBarData(
                              spots: points,
                              color: color,
                              barWidth: 3,
                              dotData: FlDotData(
                                  getDotPainter: (_, percent, bar, index) =>
                                      FlDotCirclePainter(
                                          radius: 4,
                                          color: color,
                                          strokeWidth: 1.5,
                                          strokeColor: Theme.of(context)
                                              .colorScheme
                                              .surface)))
                        ],
                      ),
                      duration: Duration.zero)))),
      Row(children: [
        for (final m in months)
          Expanded(
              child: Column(children: [
            FittedBox(
                child: Text(m.kmPerLiter?.toStringAsFixed(1) ?? '–',
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.bold))),
            Text(fmt.format(m.month), style: const TextStyle(fontSize: 11)),
          ]))
      ]),
      const SizedBox(height: 10),
      Text(
          'นับตามเดือนที่ปิดรอบ • – ยังไม่มีข้อมูล${months.any((m) => m.estimated) ? "\nรวมค่าประมาณจากบิลเก่า" : ""}',
          style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
