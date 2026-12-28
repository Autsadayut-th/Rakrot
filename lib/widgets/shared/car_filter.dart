import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';

class CarFilter extends StatelessWidget {
  const CarFilter({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cars = <String, String>{};
    for (final car in state.cars) {
      final plate = car['plate']?.toString().trim() ?? '';
      if (plate.isNotEmpty) cars[plate] = "${car['name']} ($plate)";
    }
    if (cars.isEmpty) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
          child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(children: [
          Icon(Icons.directions_car_rounded, color: colors.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
              child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
            value: cars.containsKey(state.selectedCarFilter)
                ? state.selectedCarFilter
                : null,
            isExpanded: true,
            dropdownColor: colors.surface,
            borderRadius: BorderRadius.circular(16),
            icon:
                Icon(Icons.expand_more_rounded, color: colors.onSurfaceVariant),
            style: TextStyle(
                color: colors.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w600),
            hint: Text('แสดงข้อมูลรถทั้งหมด',
                style: TextStyle(color: colors.onSurface)),
            items: [
              const DropdownMenuItem<String?>(
                  value: null, child: Text('แสดงข้อมูลรถทั้งหมด')),
              for (final car in cars.entries)
                DropdownMenuItem<String?>(
                    value: car.key,
                    child: Text(car.value, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: state.setSelectedCarFilter,
          )))
        ]),
      )),
    );
  }
}
