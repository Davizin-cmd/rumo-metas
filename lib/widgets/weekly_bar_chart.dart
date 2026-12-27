import 'package:material_ui/material_ui.dart';

import '../utils/date_utils_pt.dart';

class DayBarData {
  const DayBarData({
    required this.day,
    required this.rate, // -1 if no scheduled goals, else 0..1
    required this.isToday,
  });

  final DateTime day;
  final double rate;
  final bool isToday;
}

class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.days,
    required this.accentColor,
    this.height = 148,
  });

  final List<DayBarData> days;
  final Color accentColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final emptyTrack = scheme.surfaceContainerHigh;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((item) {
          final hasGoals = item.rate >= 0;
          final pct = hasGoals ? item.rate.clamp(0.0, 1.0) : 0.0;
          final barColor = !hasGoals
              ? emptyTrack
              : (pct >= 0.999
                  ? accentColor
                  : accentColor.withValues(alpha: 0.35 + pct * 0.55));
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    hasGoals ? '${(pct * 100).round()}%' : '—',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight:
                          item.isToday ? FontWeight.w700 : FontWeight.w500,
                      color: item.isToday
                          ? accentColor
                          : scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final trackH = constraints.maxHeight;
                        final fillH = hasGoals
                            ? (pct == 0 ? 4.0 : (trackH * pct).clamp(6.0, trackH))
                            : 4.0;
                        return Align(
                          alignment: Alignment.bottomCenter,
                          child: Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                width: double.infinity,
                                height: trackH,
                                decoration: BoxDecoration(
                                  color: emptyTrack.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 420),
                                curve: Curves.easeOutCubic,
                                width: double.infinity,
                                height: fillH,
                                decoration: BoxDecoration(
                                  color: pct == 0 && hasGoals
                                      ? scheme.outlineVariant
                                      : barColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: item.isToday
                          ? accentColor.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      days.length <= 7
                          ? weekdayShortPt(item.day.weekday)
                          : '${item.day.day}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            item.isToday ? FontWeight.w700 : FontWeight.w500,
                        color: item.isToday
                            ? accentColor
                            : scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
