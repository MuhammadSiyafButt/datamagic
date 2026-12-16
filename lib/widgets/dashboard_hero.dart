import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/logo_mark.dart';

/// Top block of the dashboard: dataset name, total sales and key numbers.
class DashboardHero extends StatelessWidget {
  final String datasetName;
  const DashboardHero({super.key, required this.datasetName});

  @override
  Widget build(BuildContext context) {
    final sales = DummyData.monthlySales;
    final total = sales.fold<double>(0, (sum, m) => sum + m.sales);
    final growth =
        (sales.last.sales - sales.first.sales) / sales.first.sales * 100;

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: const BoxDecoration(gradient: kInkGradient),
        child: Stack(
          children: [
            Positioned(
              right: 22,
              top: 22,
              width: 96,
              height: 70,
              child: BarsPattern(color: Colors.white.withValues(alpha: 0.09)),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.description_outlined,
                                  size: 15,
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    datasetName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: kFontFamily,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 110),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Total sales',
                    style: TextStyle(
                      fontFamily: kFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatMoney(total),
                    style: kDisplayStyle.copyWith(
                      fontSize: 38,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: kAccentColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.trending_up_rounded,
                          size: 16,
                          color: Color(0xFF5EEAD4),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '+${growth.round()}% from Jan to Dec',
                          style: const TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5EEAD4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeroStat(
                        label: 'Rows',
                        value: formatInt(DummyData.totalRows),
                      ),
                      _HeroStat(
                        label: 'Columns',
                        value: '${DummyData.totalColumns}',
                      ),
                      _HeroStat(
                        label: 'Avg. sale',
                        value: formatMoney(DummyData.averageSale, decimals: 2),
                      ),
                      _HeroStat(
                        label: 'Max sale',
                        value: formatMoney(DummyData.maxSale),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: kFontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: kFontFamily,
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
