import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/chart_card.dart';

/// Bar chart of monthly sales. The best month is highlighted in amber.
/// Tap a bar to see the exact value.
class MonthlySalesBarChart extends StatelessWidget {
  const MonthlySalesBarChart({super.key});

  @override
  Widget build(BuildContext context) {
    final data = DummyData.monthlySales;
    final maxSales = data.map((m) => m.sales).reduce(math.max);
    final peak = data.indexWhere((m) => m.sales == maxSales);
    final maxY = (maxSales / 1000).ceil() * 1000.0;

    return ChartCard(
      title: 'Monthly sales',
      subtitle: 'Revenue per month. Tap a bar for the exact amount.',
      trailing: StatPill(
        text: 'Best: ${data[peak].month}',
        color: kAmberColor,
        icon: Icons.emoji_events_outlined,
      ),
      child: SizedBox(
        height: 240,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            minY: 0,
            maxY: maxY,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: 1000,
              getDrawingHorizontalLine: (value) => const FlLine(
                color: kBorderColor,
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (group) => kInkColor,
                tooltipRoundedRadius: 10,
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                tooltipMargin: 8,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  return BarTooltipItem(
                    '${data[group.x].month}\n',
                    TextStyle(
                      fontFamily: kFontFamily,
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    children: [
                      TextSpan(
                        text: formatMoney(rod.toY),
                        style: const TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  interval: 1000,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    axisSide: meta.axisSide,
                    space: 6,
                    child: Text(formatCompactMoney(value), style: kAxisStyle),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= data.length) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 8,
                      child: Text(
                        data[i].month,
                        style: kAxisStyle.copyWith(
                          fontSize: 10,
                          color: i == peak ? kAmberColor : kTextSecondaryColor,
                          fontWeight: i == peak
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < data.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: data[i].sales,
                      width: 13,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: i == peak
                            ? const [Color(0xFFFFC25C), kAmberColor]
                            : const [Color(0xFF8B73FF), kPrimaryColor],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
