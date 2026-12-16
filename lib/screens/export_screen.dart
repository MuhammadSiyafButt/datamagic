import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';
import 'package:datamagic_lite/widgets/primary_button.dart';

/// Export / Share screen showing a report preview and export options.
///
/// Demo-only: actions show a SnackBar. Real export will use pdf and
/// share_plus packages later.
class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'Export and share'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: kPrimaryLight,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const _ReportPreview(),
            ),
            const SizedBox(height: 28),
            const Text('Save as', style: kTitleStyle),
            const SizedBox(height: 12),
            _ExportOption(
              icon: Icons.image_outlined,
              color: kSkyColor,
              title: 'PNG image',
              subtitle: 'Good for sharing in chats',
              onTap: () => _showSnackBar(context, 'Saved as PNG (demo)'),
            ),
            const SizedBox(height: 10),
            _ExportOption(
              icon: Icons.picture_as_pdf_outlined,
              color: kCoralColor,
              title: 'PDF report',
              subtitle: 'All charts in one document',
              onTap: () => _showSnackBar(context, 'Saved as PDF (demo)'),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              text: 'Share dashboard',
              icon: Icons.ios_share_rounded,
              onPressed: () => _showSnackBar(context, 'Shared (demo)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportPreview extends StatelessWidget {
  const _ReportPreview();

  @override
  Widget build(BuildContext context) {
    final sales = DummyData.monthlySales;
    final total = sales.fold<double>(0, (sum, m) => sum + m.sales);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: kInkColor.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sales report', style: kTitleStyle.copyWith(fontSize: 16)),
          const SizedBox(height: 2),
          const Text('sales.csv', style: kLabelStyle),
          const SizedBox(height: 16),
          Row(
            children: [
              _MiniStat(label: 'Total sales', value: formatCompactMoney(total)),
              _MiniStat(label: 'Rows', value: formatInt(DummyData.totalRows)),
              _MiniStat(
                label: 'Avg. sale',
                value: formatMoney(DummyData.averageSale, decimals: 0),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 90,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 3000,
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < sales.length; i++)
                        FlSpot(i.toDouble(), sales[i].sales),
                    ],
                    isCurved: true,
                    preventCurveOverShooting: true,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    color: kPrimaryColor,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          kPrimaryColor.withValues(alpha: 0.2),
                          kPrimaryColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: kBodyStyle.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          Text(label, style: kLabelStyle.copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}

class _ExportOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ExportOption({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: kBorderColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 23, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: kBodyStyle.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(subtitle, style: kCaptionStyle),
                  ],
                ),
              ),
              const Icon(
                Icons.download_rounded,
                size: 22,
                color: kTextSecondaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
