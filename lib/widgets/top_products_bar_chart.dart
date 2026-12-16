import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/chart_card.dart';

/// Ranked horizontal bars for the top products.
///
/// Built with plain widgets (not fl_chart) so long product names stay fully
/// readable. The bars grow in once when the card first appears.
class TopProductsBarChart extends StatelessWidget {
  const TopProductsBarChart({super.key});

  @override
  Widget build(BuildContext context) {
    final data = DummyData.topProducts;
    var maxSales = data.first.sales;
    for (final p in data) {
      if (p.sales > maxSales) maxSales = p.sales;
    }
    final total = data.fold<double>(0, (sum, p) => sum + p.sales);

    return ChartCard(
      title: 'Top 5 products',
      subtitle: 'Ranked by total sales',
      trailing: StatPill(text: formatCompactMoney(total), color: kPrimaryColor),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          return Column(
            children: [
              for (var i = 0; i < data.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                _ProductRow(
                  rank: i + 1,
                  name: data[i].product,
                  sales: data[i].sales,
                  fraction: data[i].sales / maxSales * t,
                  isLeader: i == 0,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  final int rank;
  final String name;
  final double sales;
  final double fraction;
  final bool isLeader;

  const _ProductRow({
    required this.rank,
    required this.name,
    required this.sales,
    required this.fraction,
    required this.isLeader,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isLeader ? kPrimaryColor : kPrimaryLight,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$rank',
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isLeader ? Colors.white : kPrimaryColor,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kBodyStyle.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              formatMoney(sales),
              style: kBodyStyle.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F0F8),
            borderRadius: BorderRadius.circular(4),
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: isLeader
                    ? kPrimaryGradient
                    : LinearGradient(
                        colors: [
                          kPrimaryColor.withValues(alpha: 0.35),
                          kPrimaryColor.withValues(alpha: 0.55),
                        ],
                      ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
