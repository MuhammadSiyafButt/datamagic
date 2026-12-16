import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/chart_card.dart';

/// Line chart of monthly sales with a 3-month moving average, so the
/// overall direction is easy to see even when single months jump around.
class SalesTrendLineChart extends StatelessWidget {
  const SalesTrendLineChart({super.key});

  @override
  Widget build(BuildContext context) {
    final data = DummyData.monthlySales;

    final salesSpots = [
      for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i].sales),
    ];

    // Average of the current and previous two months.
    final avgSpots = [
      for (var i = 2; i < data.length; i++)
        FlSpot(
          i.toDouble(),
          (data[i].sales + data[i - 1].sales + data[i - 2].sales) / 3,
        ),
    ];

    var peak = 0;
    for (var i = 1; i < data.length; i++) {
      if (data[i].sales > data[peak].sales) peak = i;
    }
    final growth =
        (data.last.sales - data.first.sales) / data.first.sales * 100;

    return ChartCard(
      title: 'Sales trend',
      subtitle: 'Monthly sales with a 3-month average',
      trailing: StatPill(
        text: '+${growth.round()}% since Jan',
        color: kAccentColor,
        icon: Icons.trending_up_rounded,
      ),
      footer: const Row(
        children: [
          _LegendDot(color: kPrimaryColor, label: 'Monthly sales'),
          SizedBox(width: 18),
          _LegendDot(color: kAccentColor, label: '3-month average'),
        ],
      ),
      child: SizedBox(
        height: 240,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: (data.length - 1).toDouble(),
            minY: 0,
            maxY: 3000,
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
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    // Show every second month so labels never crowd.
                    if (i < 0 || i >= data.length || i.isOdd) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 8,
                      child: Text(
                        data[i].month,
                        style: kAxisStyle.copyWith(fontSize: 10),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (spot) => kInkColor,
                tooltipRoundedRadius: 10,
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (spots) {
                  return spots.map((s) {
                    final isAvg = s.barIndex == 1;
                    final label = isAvg ? 'Average' : data[s.x.toInt()].month;
                    return LineTooltipItem(
                      '$label  ',
                      TextStyle(
                        fontFamily: kFontFamily,
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                      children: [
                        TextSpan(
                          text: formatMoney(s.y),
                          style: TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isAvg
                                ? const Color(0xFF5EEAD4)
                                : Colors.white,
                          ),
                        ),
                      ],
                    );
                  }).toList();
                },
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: salesSpots,
                isCurved: true,
                curveSmoothness: 0.25,
                preventCurveOverShooting: true,
                barWidth: 3.5,
                isStrokeCapRound: true,
                gradient: const LinearGradient(
                  colors: [Color(0xFF8B73FF), kPrimaryColor],
                ),
                dotData: FlDotData(
                  show: true,
                  checkToShowDot: (spot, barData) => spot.x == peak,
                  getDotPainter: (spot, percent, bar, index) =>
                      FlDotCirclePainter(
                        radius: 5.5,
                        color: Colors.white,
                        strokeWidth: 3,
                        strokeColor: kPrimaryColor,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      kPrimaryColor.withValues(alpha: 0.22),
                      kPrimaryColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              LineChartBarData(
                spots: avgSpots,
                isCurved: true,
                curveSmoothness: 0.25,
                preventCurveOverShooting: true,
                barWidth: 2.5,
                isStrokeCapRound: true,
                color: kAccentColor,
                dashArray: [6, 5],
                dotData: const FlDotData(show: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: kLabelStyle),
      ],
    );
  }
}
