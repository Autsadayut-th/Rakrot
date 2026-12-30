import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_state.dart';
import '../../services/expense_stats.dart';
import '../../widgets/shared/car_filter.dart';
import '../../widgets/shared/confirm_delete_dialog.dart';

final _number = NumberFormat('#,##0.00', 'th');
String _money(num satang) => '฿${_number.format(satang / 100)}';
String _month(DateTime date) => DateFormat('MMMM yyyy', 'th').format(date);

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});
  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  DateTime period = DateTime.now();
  bool year = false;
  DateTime shift(int n) =>
      DateTime(period.year, period.month + n * (year ? 12 : 1));

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final logs = state.getFilteredFuelLogs();
    final services = state.getFilteredServices();
    final now = DateTime.now();
    ExpenseStats stats(DateTime date, {bool annual = false}) =>
        ExpenseStats.calculate(logs, services, date,
            yearly: annual, today: now);
    final current = stats(period, annual: year);
    final previous = stats(shift(-1), annual: year);
    final last = year ? 'ปีก่อน' : 'เดือนก่อน';
    final change = current.changeFrom(previous);
    final diff = current.total - previous.total;
    final comparison = current.days == 0
        ? 'ยังไม่ถึงช่วงนี้'
        : change == null
            ? 'ไม่มีฐานเปรียบเทียบ'
            : diff == 0
                ? 'เท่าเดิม'
                : '${diff > 0 ? "เพิ่มขึ้น" : "ลดลง"} ${change.abs().toStringAsFixed(1)}%';
    final colors = Theme.of(context).colorScheme;
    final dates = List.generate(year ? 12 : 6,
        (i) => year ? DateTime(period.year, i + 1) : shift(i - 5));
    final series = dates.map((d) => stats(d)).toList();
    final peak = series.fold<int>(0, (v, s) => s.total > v ? s.total : v);
    return Scaffold(
        appBar:
            AppBar(flexibleSpace: AppTheme.header, title: const Text('สถิติ')),
        body: SafeArea(
            child: ListView(children: [
          const CarFilter(),
          Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: false, label: Text('รายเดือน')),
                          ButtonSegment(value: true, label: Text('รายปี'))
                        ],
                        selected: {year},
                        onSelectionChanged: (value) =>
                            setState(() => year = value.first)),
                    Row(children: [
                      IconButton(
                          tooltip: 'ก่อนหน้า',
                          onPressed: period.year <= 1900
                              ? null
                              : () => setState(() => period = shift(-1)),
                          icon: const Icon(Icons.chevron_left)),
                      Expanded(
                          child: TextButton(
                              onPressed: () =>
                                  setState(() => period = DateTime.now()),
                              child: Text(
                                  year ? 'ปี ${period.year}' : _month(period),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17)))),
                      IconButton(
                          tooltip: 'ถัดไป',
                          onPressed: period.year >= now.year + 5
                              ? null
                              : () => setState(() => period = shift(1)),
                          icon: const Icon(Icons.chevron_right)),
                    ]),
                    Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                            gradient: AppTheme.gradient,
                            borderRadius: BorderRadius.circular(20)),
                        child: DefaultTextStyle(
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      'ค่าใช้จ่ายรวม • ${current.count} รายการ'),
                                  FittedBox(
                                      child: Text(_money(current.total),
                                          style: const TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.bold))),
                                  Text(
                                      '$last ${_money(previous.total)} • $comparison',
                                      style: const TextStyle(
                                          color: Color(0xFFBCF6ED),
                                          fontSize: 13)),
                                  const Divider(
                                      color: Colors.white24, height: 24),
                                  Row(children: [
                                    _metric('ค่าน้ำมัน', _money(current.fuel)),
                                    _metric(
                                        'ค่าซ่อมบำรุง', _money(current.service))
                                  ])
                                ]))),
                    const SizedBox(height: 12),
                    Card(
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    _metric(
                                        'ระยะที่วัดได้',
                                        current.distance > 0
                                            ? '${NumberFormat('#,##0.###', 'th').format(current.distance)} กม.'
                                            : '–'),
                                    _metric(
                                        'ต้นทุน/กม.',
                                        current.costPerKm == null
                                            ? '–'
                                            : '฿${_number.format(current.costPerKm)}'),
                                    _metric(
                                        'เฉลี่ย/วัน',
                                        current.days == 0
                                            ? '–'
                                            : _money(
                                                current.total / current.days))
                                  ]),
                                  const SizedBox(height: 8),
                                  Text(
                                      current.count == 0
                                          ? 'ยังไม่มีรายการในช่วงนี้'
                                          : current.incomplete
                                              ? 'เลขไมล์บางคันไม่พอหรือไม่ต่อเนื่อง จึงยังไม่คำนวณต้นทุนรวมต่อกม.'
                                              : 'ประมาณจากค่าน้ำมันและค่าซ่อมหารด้วยระยะที่บันทึก รวมช่วงต่อจากเลขไมล์ก่อนหน้า แยกตามรถ',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: colors.onSurfaceVariant)),
                                ]))),
                    if (!year) ...[
                      const SizedBox(height: 12),
                      _BudgetCard(date: period, stats: current)
                    ],
                    const SizedBox(height: 12),
                    Card(
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      year
                                          ? 'ค่าใช้จ่ายแยกรายเดือน'
                                          : 'ค่าใช้จ่ายย้อนหลัง 6 เดือน',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: 6),
                                  Wrap(spacing: 14, children: [
                                    _legend('น้ำมัน', colors.secondary),
                                    _legend('ซ่อมบำรุง', colors.primary)
                                  ]),
                                  const SizedBox(height: 8),
                                  for (final (i, date) in dates.indexed)
                                    InkWell(
                                        onTap: () => setState(() {
                                              period = date;
                                              year = false;
                                            }),
                                        child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                            child: Row(children: [
                                              SizedBox(
                                                  width: 58,
                                                  child: Text(
                                                      DateFormat(
                                                              year
                                                                  ? 'MMM'
                                                                  : 'MMM yy',
                                                              'th')
                                                          .format(date),
                                                      style: const TextStyle(
                                                          fontSize: 12))),
                                              Expanded(
                                                  child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                      child: SizedBox(
                                                          height: 10,
                                                          child: Row(children: [
                                                            if (series[i].fuel >
                                                                0)
                                                              Expanded(
                                                                  flex:
                                                                      series[i]
                                                                          .fuel,
                                                                  child: ColoredBox(
                                                                      color: colors
                                                                          .secondary,
                                                                      child: const SizedBox
                                                                          .expand())),
                                                            if (series[i]
                                                                    .service >
                                                                0)
                                                              Expanded(
                                                                  flex: series[
                                                                          i]
                                                                      .service,
                                                                  child: ColoredBox(
                                                                      color: colors
                                                                          .primary,
                                                                      child: const SizedBox
                                                                          .expand())),
                                                            if (peak == 0 ||
                                                                series[i]
                                                                        .total <
                                                                    peak)
                                                              Expanded(
                                                                  flex: peak ==
                                                                          0
                                                                      ? 1
                                                                      : peak -
                                                                          series[i]
                                                                              .total,
                                                                  child: ColoredBox(
                                                                      color: colors
                                                                          .surfaceContainerHighest,
                                                                      child: const SizedBox
                                                                          .expand())),
                                                          ])))),
                                              const SizedBox(width: 8),
                                              SizedBox(
                                                  width: 86,
                                                  child: FittedBox(
                                                      alignment:
                                                          Alignment.centerRight,
                                                      fit: BoxFit.scaleDown,
                                                      child: Text(
                                                          series[i].count == 0
                                                              ? '–'
                                                              : _money(series[i]
                                                                  .total)))),
                                            ]))),
                                  Text(
                                      'แตะเดือนเพื่อดูรายละเอียด • – ไม่มีรายการ',
                                      style:
                                          Theme.of(context).textTheme.bodySmall)
                                ]))),
                  ]))
        ])));
  }

  Widget _legend(String label, Color color) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12))
      ]);

  Widget _metric(String label, String value) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold))),
      ]));
}

class _BudgetCard extends StatelessWidget {
  final DateTime date;
  final ExpenseStats stats;
  const _BudgetCard({required this.date, required this.stats});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final budget = state.budgetFor(date);
    return Card(
        child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text('งบรายเดือน',
                        style: Theme.of(context).textTheme.titleMedium)),
                TextButton(
                    onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) =>
                            _BudgetDialog(date: date, budget: budget)),
                    child: Text(budget == null ? 'ตั้งงบประมาณ' : 'แก้ไขงบ')),
              ]),
              Text(
                  'งบของ${state.selectedCarFilter ?? "รถทุกคันรวมกัน"} • ${_month(date)}',
                  style: Theme.of(context).textTheme.bodySmall),
              if (budget != null) ...[
                _bar(context, 'รวม', stats.total, budget.total),
                if (budget.split) ...[
                  _bar(context, 'น้ำมัน', stats.fuel, budget.fuel),
                  _bar(context, 'ซ่อมบำรุง', stats.service, budget.service),
                ]
              ]
            ])));
  }

  Widget _bar(BuildContext context, String name, int used, int limit) {
    final scheme = Theme.of(context).colorScheme;
    final ratio = limit > 0
        ? used / limit
        : used > 0
            ? 1.0
            : 0.0;
    final color = used > limit ? scheme.error : scheme.secondary;
    return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$name  ${_money(used)} / ${_money(limit)}',
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              borderRadius: BorderRadius.circular(5),
              color: color,
              backgroundColor: scheme.surfaceContainerHighest),
          const SizedBox(height: 4),
          Text(
              '${limit == 0 ? "" : "${(ratio * 100).toStringAsFixed(1)}% • "}${used > limit ? "เกินงบ" : "คงเหลือ"} ${_money((limit - used).abs())}',
              style: TextStyle(fontSize: 13, color: color))
        ]));
  }
}

class _BudgetDialog extends StatefulWidget {
  final DateTime date;
  final ExpenseBudget? budget;
  const _BudgetDialog({required this.date, required this.budget});
  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late bool split = widget.budget?.split ?? false;
  TextEditingController controller(int? value) => TextEditingController(
      text: value == null ? '' : (value / 100).toStringAsFixed(2));
  late final total = controller(widget.budget?.total);
  late final fuel = controller(widget.budget?.fuel);
  late final service = controller(widget.budget?.service);
  bool busy = false;
  String? error;
  @override
  void dispose() {
    total.dispose();
    fuel.dispose();
    service.dispose();
    super.dispose();
  }

  int? parse(TextEditingController field) {
    final text = field.text.trim();
    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)) return null;
    return (double.parse(text) * 100).round();
  }

  Future<void> save({bool remove = false}) async {
    if (busy) return;
    final state = context.read<AppState>();
    ExpenseBudget? next;
    if (remove) {
      if (!await ConfirmDeleteDialog.show(context,
              title: 'ลบงบประมาณ',
              content: 'ลบงบเดือนนี้โดยเก็บประวัติค่าใช้จ่ายไว้?') ||
          !mounted) {
        return;
      }
    } else {
      final a = parse(split ? fuel : total);
      final b = split ? parse(service) : 0;
      if (a == null || b == null || a + b <= 0) {
        setState(
            () => error = 'กรอกยอดรวมมากกว่า 0 บาท ทศนิยมไม่เกิน 2 ตำแหน่ง');
        return;
      }
      next = split ? ExpenseBudget.split(a, b) : ExpenseBudget.combined(a);
    }
    setState(() => busy = true);
    try {
      await state.setBudget(widget.date, next);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'บันทึกไม่สำเร็จ กรุณาลองอีกครั้ง';
        });
      }
    }
  }

  Widget field(String label, TextEditingController c) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, suffixText: 'บาท')));

  @override
  Widget build(BuildContext context) => AlertDialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          title: Text('งบ${_month(widget.date)}'),
          content: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Text(context.read<AppState>().selectedCarFilter ??
                    'รถทุกคันรวมกัน'),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('แยกตามประเภท'),
                    value: split,
                    onChanged: (v) => setState(() {
                          split = v;
                          error = null;
                        })),
                if (split) ...[
                  field('ค่าน้ำมัน', fuel),
                  field('ค่าซ่อมบำรุง', service)
                ] else
                  field('งบรวม', total),
                if (error != null)
                  Text(error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                if (widget.budget != null)
                  TextButton(
                      onPressed: busy ? null : () => save(remove: true),
                      child: Text('ลบงบประมาณ',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error))),
              ])),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('ยกเลิก')),
            FilledButton(
                onPressed: busy ? null : () => save(),
                child: const Text('บันทึก'))
          ]);
}
