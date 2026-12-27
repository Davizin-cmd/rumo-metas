import 'package:material_ui/material_ui.dart';

import '../utils/date_utils_pt.dart';

class HeatmapGrid extends StatelessWidget {
  const HeatmapGrid({
    super.key,
    required this.endDate,
    required this.dayCount,
    required this.valueForDay,
    required this.color,
    this.onTapDay,
  });

  final DateTime endDate;
  final int dayCount;
  final double Function(DateTime day) valueForDay; // -1 none, 0..1 intensity
  final Color color;
  final void Function(DateTime day)? onTapDay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final end = dateOnly(endDate);
    final start = end.subtract(Duration(days: dayCount - 1));
    final leadingBlanks = start.weekday - 1; // Monday = 0
    final totalCells = leadingBlanks + dayCount;
    final columns = (totalCells / 7).ceil();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(columns, (col) {
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Column(
              children: List.generate(7, (row) {
                final cellIdx = col * 7 + row;
                final dayOffset = cellIdx - leadingBlanks;
                if (dayOffset < 0 || dayOffset >= dayCount) {
                  return const SizedBox(width: 14, height: 18);
                }
                final day = start.add(Duration(days: dayOffset));
                final val = valueForDay(day);
                Color cellColor;
                if (val < 0) {
                  cellColor = scheme.surfaceContainerHigh.withValues(alpha: 0.45);
                } else if (val <= 0.001) {
                  cellColor = scheme.surfaceContainerHigh;
                } else if (val < 0.4) {
                  cellColor = color.withValues(alpha: 0.28);
                } else if (val < 0.75) {
                  cellColor = color.withValues(alpha: 0.56);
                } else if (val < 0.999) {
                  cellColor = color.withValues(alpha: 0.78);
                } else {
                  cellColor = color;
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: InkWell(
                    onTap: onTapDay == null ? null : () => onTapDay!(day),
                    borderRadius: BorderRadius.circular(4),
                    child: Tooltip(
                      message: formatNumericDatePt(day),
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: cellColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}
