import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/chart_card.dart';

/// Donut chart of sales by category. Tap a slice to see its share in the
/// center; the list below always shows every category.
class CategoryPieChart extends StatefulWidget {
  const CategoryPieChart({super.key});

  @override
  State<CategoryPieChart> createState() => _CategoryPieChartState();
}

class _CategoryPieChartState extends State<CategoryPieChart> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final cats = DummyData.categories;

    // Index of the biggest category.
    var leader = 0;
    for (var i = 1; i < cats.length; i++) {
      if (cats[i].value > cats[leader].value) leader = i;
    }
    final shown = _touched >= 0 ? _touched : leader;
    final shownColor = kChartPalette[shown % kChartPalette.length];

    return ChartCard(
      title: 'Sales by category',
      subtitle: 'Share of total sales. Tap a slice to focus it.',
      child: Column(
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    startDegreeOffset: -90,
                    sectionsSpace: 3,
                    centerSpaceRadius: 64,
                    borderData: FlBorderData(show: false),
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              response == null ||
                              response.touchedSection == null) {
                            _touched = -1;
                          } else {
                            _touched =
                                response.touchedSection!.touchedSectionIndex;
                          }
                        });
                      },
                    ),
                    sections: [
                      for (var i = 0; i < cats.length; i++)
                        PieChartSectionData(
                          value: cats[i].value,
                          color: kChartPalette[i % kChartPalette.length],
                          radius: i == _touched ? 34 : 28,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 112,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _touched >= 0 ? 'Selected' : 'Top category',
                        style: kLabelStyle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        cats[shown].category,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: kTitleStyle.copyWith(fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${cats[shown].value.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: shownColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < cats.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            InkWell(
              onTap: () => setState(() => _touched = _touched == i ? -1 : i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: kChartPalette[i % kChartPalette.length],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        cats[i].category,
                        style: kBodyStyle.copyWith(
                          fontWeight: i == _touched
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '${cats[i].value.toStringAsFixed(0)}%',
                      style: kBodyStyle.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
