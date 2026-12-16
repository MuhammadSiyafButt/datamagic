import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/chart_card.dart';

/// Scatter chart of price vs quantity.
///
/// Prices range from about $10 to $1,000, which would squash most dots against
/// the left edge on a normal axis. The price axis therefore uses a log scale
/// (each step is 10x the last), which spreads the dots out evenly.
class PriceQuantityScatterChart extends StatelessWidget {
  const PriceQuantityScatterChart({super.key});

  static double _log10(double v) => math.log(v) / math.ln10;

  static String _price(double logValue) {
    final p = math.pow(10, logValue).toDouble();
    final rounded = double.parse(p.toStringAsFixed(1));
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
    return '\$$text';
  }

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (final pq in DummyData.scatterData)
        ScatterSpot(
          _log10(pq.price),
          pq.quantity,
          dotPainter: FlDotCirclePainter(
            radius: 7,
            color: kPrimaryColor.withValues(alpha: 0.28),
            strokeWidth: 2,
            strokeColor: kPrimaryColor,
          ),
        ),
    ];

    return ChartCard(
      title: 'Price vs quantity',
      subtitle: 'Units sold at each price point. Tap a dot for details.',
      footer: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: kTextSecondaryColor,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Higher prices sell fewer units. The price axis is logarithmic, '
              'so each step is 10x the last.',
              style: kLabelStyle,
            ),
          ),
        ],
      ),
      child: SizedBox(
        height: 240,
        child: ScatterChart(
          ScatterChartData(
            scatterSpots: spots,
            minX: 0.7,
            maxX: 3.3,
            minY: 0,
            maxY: 60,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: 20,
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
                  reservedSize: 32,
                  interval: 20,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    axisSide: meta.axisSide,
                    space: 6,
                    child: Text('${value.toInt()}', style: kAxisStyle),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: 1,
                  minIncluded: false,
                  maxIncluded: false,
                  getTitlesWidget: (value, meta) {
                    const labels = {1: '\$10', 2: '\$100', 3: '\$1K'};
                    final label = labels[value.round()];
                    if (label == null || (value - value.round()).abs() > 0.01) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 8,
                      child: Text(label, style: kAxisStyle),
                    );
                  },
                ),
              ),
            ),
            scatterTouchData: ScatterTouchData(
              touchTooltipData: ScatterTouchTooltipData(
                getTooltipColor: (spot) => kInkColor,
                tooltipRoundedRadius: 10,
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (spot) => ScatterTooltipItem(
                  '${_price(spot.x)}  ·  ${spot.y.toInt()} units',
                  textStyle: const TextStyle(
                    fontFamily: kFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
