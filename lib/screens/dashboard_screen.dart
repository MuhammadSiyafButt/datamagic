import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dataset_repository.dart';
import 'package:datamagic_lite/data/dataset_stats.dart';
import 'package:datamagic_lite/screens/chat_screen.dart';
import 'package:datamagic_lite/screens/data_table_screen.dart';
import 'package:datamagic_lite/screens/export_screen.dart';
import 'package:datamagic_lite/screens/report_screen.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/chart_card.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';
import 'package:datamagic_lite/widgets/empty_state.dart';
import 'package:datamagic_lite/widgets/logo_mark.dart';
import 'package:datamagic_lite/widgets/primary_button.dart';

const List<String> kChartTypes = [
  'Pie', 'Doughnut', 'Bar', 'Column', 'Horizontal Bar', 'Line', 'Area',
  'Scatter', 'Bubble', 'Histogram', 'Box Plot', 'Radar', 'Heatmap',
  'Pareto', 'Waterfall', 'Funnel', 'Treemap', 'Stacked Bar'
];

/// Dynamic dashboard built from the user's actual uploaded data.
///
/// Shows summary statistics computed from the stored rows plus pie/doughnut,
/// bar, column and line charts. The user picks the X column, Y column and
/// chart type, and the charts update automatically.
class DashboardScreen extends StatefulWidget {
  final String datasetName;
  final String? datasetId;

  const DashboardScreen({super.key, this.datasetName = 'sales.csv', this.datasetId});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _chartType = 'Pie';
  String? _xColumn;
  String? _yColumn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Dashboard',
        showBack: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.table_chart_outlined),
            tooltip: 'Data table',
            onPressed: widget.datasetId == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DataTableScreen(datasetId: widget.datasetId!),
                    ),
                  ),
          ),
        ],
      ),
      body: StreamBuilder<DatasetRecord?>(
        stream: _datasetStream(widget.datasetId),
        builder: (context, meta) {
          if (meta.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (meta.hasError) {
            return _errorState('Could not load dataset: ${meta.error}');
          }
          final dataset = meta.data;
          if (dataset == null) {
            return const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'Dataset not found',
              subtitle: 'This dataset no longer exists.',
              button: const SizedBox(),
            );
          }

          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: _repository.watchRows(dataset.id),
            builder: (context, rowsSnapshot) {
              if (rowsSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              if (rowsSnapshot.hasError) {
                return _errorState('Could not load rows: ${rowsSnapshot.error}');
              }
              final rows = rowsSnapshot.data ?? [];
              if (rows.isEmpty) {
                return EmptyState(
                  icon: Icons.import_contacts_outlined,
                  title: 'No data rows',
                  subtitle: 'The dataset "${dataset.name}" has no rows yet.',
                  button: PrimaryButton(
                    text: 'Back to datasets',
                    onPressed: () => Navigator.pop(context),
                  ),
                );
              }

              final stats = DatasetStatsService.compute(dataset.headers, rows);

              // Default X/Y columns on first build (prefer meaningful categorical, not IDs).
              if (_xColumn == null && dataset.headers.isNotEmpty) {
                final goodCat = stats.categoricalColumns.where((c) {
                  final n = c.categoryCounts.length;
                  final name = c.name.toLowerCase();
                  final looksLikeId = name == 'id' ||
                      name.endsWith('_id') ||
                      name.endsWith(' id') ||
                      name.contains('student_id') ||
                      name.contains('roll') ||
                      name.contains('code') ||
                      name.contains('sr');
                  return n >= 2 && n <= 20 && !looksLikeId;
                }).toList();
                if (goodCat.isNotEmpty) {
                  _xColumn = goodCat.first.name;
                } else {
                  final anyCat = stats.categoricalColumns
                      .where((c) => c.categoryCounts.length >= 2 && c.categoryCounts.length <= 30)
                      .toList();
                  _xColumn = anyCat.isNotEmpty
                      ? anyCat.first.name
                      : (stats.categoricalColumns.isNotEmpty
                          ? stats.categoricalColumns.first.name
                          : dataset.headers.first);
                }
              }
              if (_yColumn == null && stats.numericColumns.isNotEmpty) {
                _yColumn = stats.numericColumns.first.name;
              }

              return Scaffold(
                body: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    DashboardHero(
                      datasetName: dataset.name,
                      stats: stats,
                    ),
                    const SizedBox(height: kSpacingMedium),
                    // Quick action row
                    Row(
                      children: [
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.table_chart_outlined,
                            label: 'Data table',
                            color: kSkyColor,
                            onTap: widget.datasetId == null
                                ? null
                                : () => _navigate(
                                    context,
                                    DataTableScreen(datasetId: dataset.id),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.auto_awesome_rounded,
                            label: 'Chat with Data',
                            color: kPrimaryColor,
                            onTap: widget.datasetId == null
                                ? null
                                : () => _navigate(
                                    context,
                                    ChatScreen(
                                      datasetId: dataset.id,
                                      datasetName: dataset.name,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.picture_as_pdf_rounded,
                            label: 'Download Report',
                            color: kAccentColor,
                            onTap: widget.datasetId == null
                                ? null
                                : () => _navigate(
                                    context,
                                    ReportScreen(
                                      datasetId: dataset.id,
                                      datasetName: dataset.name,
                                      datasetType: dataset.type,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.ios_share_rounded,
                            label: 'Export',
                            color: kCoralColor,
                            onTap: () => _navigate(context, const ExportScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: kSpacingMedium),
                    _ChartControls(
                      headers: dataset.headers,
                      numericColumns: stats.numericColumns.map((c) => c.name).toList(),
                      chartType: _chartType,
                      xColumn: _xColumn,
                      yColumn: _yColumn,
                      onChartTypeChanged: (v) => setState(() => _chartType = v!),
                      onXChanged: (v) {
                        setState(() {
                          _xColumn = v;
                          if (_yColumn == null ||
                              !stats.numericColumns.any((c) => c.name == _yColumn)) {
                            _yColumn = stats.numericColumns.isNotEmpty
                                ? stats.numericColumns.first.name
                                : null;
                          }
                        });
                      },
                      onYChanged: (v) => setState(() => _yColumn = v),
                    ),
                    const SizedBox(height: kSpacingMedium),
                    _ChartRenderer(
                      chartType: _chartType,
                      xColumn: _xColumn,
                      yColumn: _yColumn,
                      rows: rows,
                      headers: dataset.headers,
                      stats: stats,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// A one-shot stream of the dataset document (no real-time listener needed).
  Stream<DatasetRecord?> _datasetStream(String? datasetId) async* {
    if (datasetId == null) {
      yield null;
      return;
    }
    final doc = await _repository.getDataset(datasetId);
    yield doc;
  }

  Widget _errorState(String message) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: kErrorColor, size: 48),
              const SizedBox(height: 12),
              Text(
                'Could not load dataset.',
                style: kTitleStyle.copyWith(color: kTextPrimaryColor),
              ),
              const SizedBox(height: 6),
              Text(message, style: kCaptionStyle, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              PrimaryButton(
                text: 'Back',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  final DatasetRepository _repository = DatasetRepository();
}

/// Quick action tile used on the dashboard.
class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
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
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: kTextPrimaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Summary hero showing statistics computed from the actual uploaded data.
class DashboardHero extends StatelessWidget {
  final String datasetName;
  final DatasetStats stats;

  const DashboardHero({super.key, required this.datasetName, required this.stats});

  @override
  Widget build(BuildContext context) {
    final numeric = stats.numericColumns;
    final totalSum = numeric.fold<double>(
      0,
      (sum, c) => sum + (c.sum ?? 0),
    );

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
                                const Icon(
                                  Icons.description_outlined,
                                  size: 15,
                                  color: Colors.white70,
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
                    'Total records',
                    style: TextStyle(
                      fontFamily: kFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatInt(stats.totalRecords),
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
                          '${stats.totalColumns} columns',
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
                        label: 'Records',
                        value: formatInt(stats.totalRecords),
                      ),
                      _HeroStat(
                        label: 'Columns',
                        value: '${stats.totalColumns}',
                      ),
                      _HeroStat(
                        label: 'Numeric cols',
                        value: '${numeric.length}',
                      ),
                      _HeroStat(
                        label: 'Total sum',
                        value: formatCompactMoney(totalSum),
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

/// Chart type / axis selectors.
class _ChartControls extends StatelessWidget {
  final List<String> headers;
  final List<String> numericColumns;
  final String chartType;
  final String? xColumn;
  final String? yColumn;
  final ValueChanged<String?> onChartTypeChanged;
  final ValueChanged<String?> onXChanged;
  final ValueChanged<String?> onYChanged;

  const _ChartControls({
    required this.headers,
    required this.numericColumns,
    required this.chartType,
    required this.xColumn,
    required this.yColumn,
    required this.onChartTypeChanged,
    required this.onXChanged,
    required this.onYChanged,
  });

  DropdownMenuItem<String> _item(String v) =>
      DropdownMenuItem(value: v, child: Text(v, style: kBodyStyle));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: kPanelDecoration,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Chart controls', style: kTitleStyle),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String>(
                  value: chartType,
                  items: kChartTypes.map((t) => _item(t)).toList(),
                  onChanged: onChartTypeChanged,
                  decoration: const InputDecoration(
                    labelText: 'Chart type',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  value: xColumn == null || xColumn!.isEmpty ? null : xColumn,
                  items: headers.map((h) => _item(h)).toList(),
                  onChanged: onXChanged,
                  decoration: const InputDecoration(
                    labelText: 'X column',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  value: yColumn == null || yColumn!.isEmpty ? null : yColumn,
                  items: numericColumns.map((h) => _item(h)).toList(),
                  onChanged: onYChanged,
                  decoration: const InputDecoration(
                    labelText: 'Y column',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Renders the selected chart type from the actual data.
class _ChartRenderer extends StatelessWidget {
  final String chartType;
  final String? xColumn;
  final String? yColumn;
  final List<Map<String, dynamic>> rows;
  final List<String> headers;
  final DatasetStats stats;

  const _ChartRenderer({
    required this.chartType,
    required this.xColumn,
    required this.yColumn,
    required this.rows,
    required this.headers,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    if (xColumn == null || headers.isEmpty) {
      return const EmptyState(
        icon: Icons.tune_outlined,
        title: 'Select columns',
        subtitle: 'Pick an X column (and a Y column) to draw a chart.',
        button: SizedBox(),
      );
    }

    switch (chartType) {
      case 'Pie':
      case 'Doughnut':
        return _CategoricalChart(chartType: chartType, xColumn: xColumn!, rows: rows);
      case 'Bar':
      case 'Column':
      case 'Horizontal Bar':
      case 'Stacked Bar':
        return _ValueChart(chartType: chartType, xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers);
      case 'Line':
        return _LineChartRenderer(xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers);
      case 'Area':
        return _AreaChartRenderer(xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers);
      case 'Scatter':
      case 'Bubble':
        return _ScatterChartRenderer(xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers, bubble: chartType == 'Bubble');
      case 'Histogram':
        return _HistogramChartRenderer(column: yColumn ?? xColumn!, rows: rows);
      case 'Box Plot':
        return _BoxPlotRenderer(column: yColumn ?? xColumn!, rows: rows, stats: stats);
      case 'Heatmap':
        return _HeatmapRenderer(rows: rows, stats: stats);
      case 'Radar':
        return _RadarRenderer(xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers);
      case 'Pareto':
        return _ParetoRenderer(xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers);
      case 'Waterfall':
        return _WaterfallRenderer(xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers);
      case 'Funnel':
        return _FunnelRenderer(xColumn: xColumn!, yColumn: yColumn, rows: rows, headers: headers);
      case 'Treemap':
        return _TreemapRenderer(xColumn: xColumn!, rows: rows);
      default:
        return const SizedBox.shrink();
    }
  }
}

/// Pie / doughnut chart of a categorical X column (row counts).
class _CategoricalChart extends StatelessWidget {
  final String chartType;
  final String xColumn;
  final List<Map<String, dynamic>> rows;

  const _CategoricalChart({
    required this.chartType,
    required this.xColumn,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final groups = <String, int>{};
    for (final row in rows) {
      final label = (row[xColumn] ?? '').toString();
      if (label.trim().isEmpty) continue;
      groups[label] = (groups[label] ?? 0) + 1;
    }
    final entries = groups.entries.toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty) {
      return EmptyState(
        icon: Icons.pie_chart_outline_outlined,
        title: 'No categorical data',
        subtitle: 'Column "$xColumn" has no usable values.',
        button: const SizedBox(),
      );
    }

    final total = entries.fold<int>(0, (sum, e) => sum + e.value);
    // Limit to top 8 slices for readability; group rest as "Others"
    final displayEntries = <MapEntry<String, int>>[];
    const maxSlices = 8;
    if (entries.length <= maxSlices) {
      displayEntries.addAll(entries);
    } else {
      displayEntries.addAll(entries.take(maxSlices));
      final others = entries.skip(maxSlices).fold<int>(0, (s, e) => s + e.value);
      displayEntries.add(MapEntry('Others', others));
    }

    final topEntry = entries.first;
    final topPct = (topEntry.value / total * 100).toStringAsFixed(1);
    final isDoughnut = chartType == 'Doughnut';
    final screenWidth = MediaQuery.of(context).size.width;
    final chartSize = (screenWidth - 60).clamp(170.0, 240.0);

    return ChartCard(
      title: '$chartType chart — $xColumn',
      subtitle: 'Record count per category (total ${formatInt(total)}).',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: chartSize + 30,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    startDegreeOffset: -90,
                    sectionsSpace: isDoughnut ? 4 : 2,
                    centerSpaceRadius: isDoughnut ? 50 : 0,
                    borderData: FlBorderData(show: false),
                    pieTouchData: PieTouchData(
                      touchCallback: (_, __) {},
                    ),
                    sections: [
                      for (var i = 0; i < displayEntries.length; i++)
                        PieChartSectionData(
                          value: displayEntries[i].value.toDouble(),
                          color: kChartPalette[i % kChartPalette.length],
                          showTitle: false,
                          radius: isDoughnut ? 34 : 44,
                        ),
                    ],
                  ),
                  ),
                  if (isDoughnut)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatInt(total),
                          style: const TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: kTextPrimaryColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'records',
                          style: kLabelStyle.copyWith(color: kTextSecondaryColor),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Summary text below chart
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kPrimaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: kPrimaryColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          entries.length > displayEntries.length
                              ? 'Summary: Top category is "${topEntry.key}" with ${topEntry.value} records (${topPct}%). Showing top ${displayEntries.length - 1} of ${entries.length} categories (rest grouped as Others).'
                              : 'Summary: Top category is "${topEntry.key}" with ${topEntry.value} records (${topPct}%). Total ${entries.length} categories found.',
                          style: kCaptionStyle.copyWith(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      footer: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          for (var i = 0; i < displayEntries.length; i++)
            _ChartLegendItem(
              color: kChartPalette[i % kChartPalette.length],
              label: displayEntries[i].key,
              value:
                  '${displayEntries[i].value} (${(displayEntries[i].value / total * 100).toStringAsFixed(1)}%)',
            ),
        ],
      ),
    );
  }
}

/// Bar / column chart aggregating a numeric Y column per X category.
class _ValueChart extends StatelessWidget {
  final String chartType;
  final String xColumn;
  final String? yColumn;
  final List<Map<String, dynamic>> rows;
  final List<String> headers;

  const _ValueChart({
    required this.chartType,
    required this.xColumn,
    required this.yColumn,
    required this.rows,
    required this.headers,
  });

  @override
  Widget build(BuildContext context) {
    final points = yColumn == null
        ? DatasetStatsService.groupByColumn(
            rows: rows, headers: headers, xColumn: xColumn,
          )
        : DatasetStatsService.groupByColumn(
            rows: rows, headers: headers, xColumn: xColumn, yColumn: yColumn!,
          );

    if (points.isEmpty) {
      return EmptyState(
        icon: Icons.bar_chart_outlined,
        title: 'No chartable data',
        subtitle: 'Select numeric columns to draw a $chartType chart.',
        button: const SizedBox(),
      );
    }

    final maxValue = points.map((p) => p.value).reduce(math.max);
    final maxY = maxValue == 0 ? 1.0 : (maxValue / 10).ceil() * 10.0;
    final topEntry = points.first;
    final topPct = (topEntry.value / maxValue * 100).toStringAsFixed(1);
    final screenWidth = MediaQuery.of(context).size.width;
    final chartHeight = (screenWidth - 50) * 0.45;

    return ChartCard(
      title: '$chartType chart',
      subtitle: yColumn == null
          ? 'Record count per $xColumn.'
          : 'Sum of $yColumn per $xColumn.',
      trailing: StatPill(
        text: 'Top: ${points.first.label}',
        color: kPrimaryColor,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: chartHeight,
            child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  minY: 0,
                  maxY: maxY,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 5 == 0 ? 1.0 : maxY / 5,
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
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final p = points[group.x.toInt()];
                        return BarTooltipItem(
                          '${p.label}\n',
                          const TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 11,
                            color: Colors.white70,
                          ),
                          children: [
                            TextSpan(
                              text: p.value.toStringAsFixed(0),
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
                        interval: maxY / 5 == 0 ? 1 : maxY / 5,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(value.toInt().toString(), style: kAxisStyle),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= points.length) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            axisSide: meta.axisSide,
                            space: 8,
                            child: RotatedBox(
                              quarterTurns: 2,
                              child: Text(
                                points[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: kAxisStyle.copyWith(fontSize: 8),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < points.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: points[i].value,
                            width: 14.0,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF8B73FF), kPrimaryColor],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          // Summary text below chart
          Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kPrimaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: kPrimaryColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          yColumn == null
                              ? 'Summary: Top category is "${topEntry.label}" with ${topEntry.value.toInt()} records (${topPct}%). Total ${points.length} categories shown.'
                              : 'Summary: Top category is "${topEntry.label}" with ${topEntry.value.toStringAsFixed(0)} $yColumn (${topPct}% of max). Total ${points.length} categories shown.',
                          style: kCaptionStyle.copyWith(fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
  }
}

/// Line chart of a numeric Y column over rows (or over numeric X).
class _LineChartRenderer extends StatelessWidget {
  final String xColumn;
  final String? yColumn;
  final List<Map<String, dynamic>> rows;
  final List<String> headers;

  const _LineChartRenderer({
    required this.xColumn,
    required this.yColumn,
    required this.rows,
    required this.headers,
  });

  @override
  Widget build(BuildContext context) {
    if (yColumn == null) {
      return const EmptyState(
        icon: Icons.show_chart_outlined,
        title: 'Select a Y column',
        subtitle: 'Line charts need a numeric Y column.',
        button: const SizedBox(),
      );
    }

    final points = DatasetStatsService.linePoints(
      rows: rows, headers: headers, xColumn: xColumn, yColumn: yColumn!,
    );

    if (points.isEmpty) {
      return const EmptyState(
        icon: Icons.show_chart_outlined,
        title: 'No numeric pairs',
        subtitle: "Couldn't find numeric values to plot.",
        button: const SizedBox(),
      );
    }

    final maxY = points.map((p) => p.y).reduce(math.max);
    final maxX = points.map((p) => p.x).reduce(math.max);
    final topPoint = points.reduce((a, b) => a.y > b.y ? a : b);
    final topPct = (topPoint.y / maxY * 100).toStringAsFixed(1);
    final screenWidth = MediaQuery.of(context).size.width;
    final chartHeight = (screenWidth - 60) * 0.45;

    return ChartCard(
      title: 'Line chart',
      subtitle: '$yColumn over $xColumn.',
      trailing: StatPill(
        text: 'Max: ${maxY.toStringAsFixed(0)}',
        color: kAccentColor,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: chartHeight,
            child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: maxX.clamp(0, double.infinity).toDouble(),
                  minY: 0,
                  maxY: maxY * 1.1,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 5 == 0 ? 1.0 : maxY / 5,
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
                        interval: maxY / 5 == 0 ? 1 : maxY / 5,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(value.toInt().toString(), style: kAxisStyle),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= points.length) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            axisSide: meta.axisSide,
                            space: 8,
                            child: Text(
                              points[i].x.toInt().toString(),
                              style: kAxisStyle.copyWith(fontSize: 8),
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
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (spots) => spots.map((s) {
                        return LineTooltipItem(
                          '${s.y.toStringAsFixed(0)}  ',
                          const TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 11,
                            color: Colors.white70,
                          ),
                          children: [
                            TextSpan(
                              text: s.x.toStringAsFixed(0),
                              style: const TextStyle(
                                fontFamily: kFontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: points,
                      isCurved: true,
                      curveSmoothness: 0.25,
                      preventCurveOverShooting: true,
                      barWidth: 3.0,
                      isStrokeCapRound: true,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8B73FF), kPrimaryColor],
                      ),
                      dotData: FlDotData(show: false),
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
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          // Summary text below chart
          Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kPrimaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: kPrimaryColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Summary: Trend shows ${topPoint.x.toInt()} reaches maximum value of ${topPoint.y.toStringAsFixed(0)} (${topPct}% of peak). ${points.length} data points plotted.',
                          style: kCaptionStyle.copyWith(fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
  }
}

class _ChartLegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  const _ChartLegendItem({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kLabelStyle.copyWith(fontSize: 11),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: kTextSecondaryColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}


class _AreaChartRenderer extends StatelessWidget {
  final String xColumn;
  final String? yColumn;
  final List<Map<String, dynamic>> rows;
  final List<String> headers;
  const _AreaChartRenderer({required this.xColumn, required this.yColumn, required this.rows, required this.headers});

  @override
  Widget build(BuildContext context) {
    final yCol = yColumn ?? headers.firstWhere((h) => h != xColumn, orElse: () => xColumn);
    final points = <FlSpot>[];
    for (var i = 0; i < rows.length; i++) {
      final y = double.tryParse((rows[i][yCol] ?? '').toString());
      if (y != null) points.add(FlSpot(i.toDouble(), y));
    }
    if (points.isEmpty) {
      return const EmptyState(icon: Icons.show_chart, title: 'No numeric data', subtitle: 'Pick a numeric Y column for area chart.', button: SizedBox());
    }
    final maxY = points.map((p)=>p.y).reduce(math.max);
    final minY = points.map((p)=>p.y).reduce(math.min);
    return ChartCard(
      title: 'Area chart',
      subtitle: '$yCol over records (area fill).',
      child: SizedBox(height: 260, child: LineChart(LineChartData(
        minY: minY > 0 ? 0 : minY,
        maxY: maxY == 0 ? 1 : maxY * 1.1,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
        lineBarsData: [LineChartBarData(spots: points, isCurved: true, color: kPrimaryColor, barWidth: 2, dotData: const FlDotData(show: false), belowBarData: BarAreaData(show: true, gradient: LinearGradient(colors: [kPrimaryColor.withValues(alpha:0.35), kPrimaryColor.withValues(alpha:0.02)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))],
      ))),
    );
  }
}

class _ScatterChartRenderer extends StatelessWidget {
  final String xColumn;
  final String? yColumn;
  final List<Map<String, dynamic>> rows;
  final List<String> headers;
  final bool bubble;
  const _ScatterChartRenderer({required this.xColumn, required this.yColumn, required this.rows, required this.headers, this.bubble=false});
  @override
  Widget build(BuildContext context) {
    final yCol = yColumn ?? headers.firstWhere((h)=>h!=xColumn, orElse: ()=>xColumn);
    final spots = <ScatterSpot>[];
    for (final row in rows) {
      final x = double.tryParse((row[xColumn] ?? '').toString());
      final y = double.tryParse((row[yCol] ?? '').toString());
      if (x != null && y != null) {
        final r = bubble ? (6 + ((y.abs() % 20))).toDouble() : 6.0;
        spots.add(ScatterSpot(x, y, dotPainter: FlDotCirclePainter(radius: r, color: kPrimaryColor.withValues(alpha:0.7))));
      }
    }
    if (spots.isEmpty) return const EmptyState(icon: Icons.scatter_plot, title: 'No numeric pair data', subtitle: 'Pick numeric X and Y columns.', button: SizedBox());
    return ChartCard(title: bubble ? 'Bubble chart' : 'Scatter plot', subtitle: '$yCol vs $xColumn (numeric pairs).', child: SizedBox(height: 280, child: ScatterChart(ScatterChartData(scatterSpots: spots.take(200).toList(), gridData: const FlGridData(show: true), borderData: FlBorderData(show: false), titlesData: const FlTitlesData(topTitles: AxisTitles(sideTitles: SideTitles(showTitles:false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles:false)))))));
  }
}

class _HistogramChartRenderer extends StatelessWidget {
  final String column; final List<Map<String, dynamic>> rows;
  const _HistogramChartRenderer({required this.column, required this.rows});
  @override
  Widget build(BuildContext context) {
    final values = rows.map((r)=>double.tryParse((r[column] ?? '').toString())).whereType<double>().toList()..sort();
    if (values.isEmpty) return const EmptyState(icon: Icons.bar_chart, title:'No numeric data', subtitle:'Pick a numeric column for histogram.', button:SizedBox());
    final minV = values.first; final maxV = values.last; final bins = 8;
    final range = (maxV-minV) == 0 ? 1.0 : (maxV-minV);
    final counts = List<int>.filled(bins, 0);
    for (final v in values){ var idx = ((v-minV)/range*bins).floor(); if (idx>=bins) idx=bins-1; counts[idx]++; }
    final maxC = counts.reduce(math.max).toDouble();
    return ChartCard(title:'Histogram', subtitle:'Distribution of $column ($bins bins).', child: SizedBox(height:260, child: BarChart(BarChartData(maxY: maxC==0?1:maxC*1.2, borderData: FlBorderData(show:false), gridData: const FlGridData(show:true, drawVerticalLine:false), titlesData: FlTitlesData(topTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)), rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles:true, getTitlesWidget:(v,meta){ final i=v.toInt(); if(i<0||i>=bins) return const SizedBox.shrink(); final start=minV + (range/bins)*i; return Padding(padding: const EdgeInsets.only(top:6), child: Text(start.toStringAsFixed(0), style:kAxisStyle.copyWith(fontSize:9))); }))), barGroups:[for(var i=0;i<bins;i++) BarChartGroupData(x:i, barRods:[BarChartRodData(toY: counts[i].toDouble(), color:kPrimaryColor, width:18, borderRadius: const BorderRadius.vertical(top:Radius.circular(4)))])]))));
  }
}

class _BoxPlotRenderer extends StatelessWidget {
  final String column; final List<Map<String, dynamic>> rows; final DatasetStats stats;
  const _BoxPlotRenderer({required this.column, required this.rows, required this.stats});
  @override
  Widget build(BuildContext context) {
    final s = stats.columns.where((c)=>c.name==column && c.isNumeric).toList();
    if (s.isEmpty || s.first.min==null) return const EmptyState(icon: Icons.candlestick_chart, title:'No numeric data', subtitle:'Pick a numeric column for box plot.', button:SizedBox());
    final c = s.first;
    final minV=c.min!, q1=c.q1??minV, med=c.median??c.average??minV, q3=c.q3??c.max??minV, maxV=c.max!;
    return ChartCard(title:'Box plot', subtitle:'Five-number summary for $column (min/Q1/median/Q3/max).', child: Column(children:[
      SizedBox(height:180, child: CustomPaint(size: const Size(double.infinity,180), painter: _BoxPainter(minV:minV,q1:q1,med:med,q3:q3,maxV:maxV))),
      const SizedBox(height:8),
      Text('Min ${minV.toStringAsFixed(2)} | Q1 ${q1.toStringAsFixed(2)} | Median ${med.toStringAsFixed(2)} | Q3 ${q3.toStringAsFixed(2)} | Max ${maxV.toStringAsFixed(2)}', style:kCaptionStyle.copyWith(fontSize:11), textAlign: TextAlign.center),
    ]));
  }
}

class _BoxPainter extends CustomPainter {
  final double minV,q1,med,q3,maxV;
  _BoxPainter({required this.minV,required this.q1,required this.med,required this.q3,required this.maxV});
  @override
  void paint(Canvas canvas, Size size){
    final range = (maxV-minV)==0?1:(maxV-minV);
    double x(double v)=> 30 + (v-minV)/range*(size.width-60);
    final yMid = size.height/2; const boxH=50.0;
    final paint = Paint()..color=kPrimaryColor..style=PaintingStyle.stroke..strokeWidth=2;
    final fill = Paint()..color=kPrimaryColor.withValues(alpha:0.15);
    final box = Rect.fromLTRB(x(q1), yMid-boxH/2, x(q3), yMid+boxH/2);
    canvas.drawRect(box, fill); canvas.drawRect(box, paint);
    canvas.drawLine(Offset(x(minV), yMid), Offset(x(q1), yMid), paint);
    canvas.drawLine(Offset(x(q3), yMid), Offset(x(maxV), yMid), paint);
    canvas.drawLine(Offset(x(minV), yMid-15), Offset(x(minV), yMid+15), paint);
    canvas.drawLine(Offset(x(maxV), yMid-15), Offset(x(maxV), yMid+15), paint);
    final medPaint = Paint()..color=kCoralColor..strokeWidth=3;
    canvas.drawLine(Offset(x(med), yMid-boxH/2), Offset(x(med), yMid+boxH/2), medPaint);
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

class _HeatmapRenderer extends StatelessWidget {
  final List<Map<String, dynamic>> rows; final DatasetStats stats;
  const _HeatmapRenderer({required this.rows, required this.stats});
  @override
  Widget build(BuildContext context){
    final nums = stats.numericColumns.map((c)=>c.name).take(6).toList();
    if (nums.length < 2) return const EmptyState(icon: Icons.grid_on, title:'Not enough numeric columns', subtitle:'Need at least 2 numeric columns for correlation heatmap.', button:SizedBox());
    final matrix = <List<double?>>[];
    for (final a in nums){ final row=<double?>[]; for(final b in nums){ row.add(a==b?1.0:DatasetStatsService.correlation(rows:rows,xColumn:a,yColumn:b)); } matrix.add(row); }
    return ChartCard(title:'Correlation heatmap', subtitle:'Pearson correlation between numeric columns.', child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
      Row(children:[const SizedBox(width:80), ...nums.map((n)=>SizedBox(width:64, child: Text(n, style:kAxisStyle.copyWith(fontSize:9), overflow: TextOverflow.ellipsis, textAlign: TextAlign.center)))]),
      const SizedBox(height:6),
      for(var i=0;i<nums.length;i++) Row(children:[SizedBox(width:80, child: Text(nums[i], style:kAxisStyle.copyWith(fontSize:9), overflow: TextOverflow.ellipsis)), ...List.generate(nums.length,(j){ final v=matrix[i][j]; final color = v==null?Colors.grey.shade200:Color.lerp(const Color(0xFFFF6B7A), const Color(0xFF14B8A0), ((v+1)/2).clamp(0.0,1.0))!; return Container(width:64,height:36,margin:const EdgeInsets.all(2), alignment:Alignment.center, decoration:BoxDecoration(color:color.withValues(alpha:0.75), borderRadius:BorderRadius.circular(6)), child: Text(v==null?'-':v.toStringAsFixed(2), style: const TextStyle(fontSize:10,fontWeight:FontWeight.w600,color:Colors.white))); })]),
    ])));
  }
}

class _RadarRenderer extends StatelessWidget {
  final String xColumn; final String? yColumn; final List<Map<String,dynamic>> rows; final List<String> headers;
  const _RadarRenderer({required this.xColumn, required this.yColumn, required this.rows, required this.headers});
  @override
  Widget build(BuildContext context){
    final yCol = yColumn ?? headers.firstWhere((h)=>h!=xColumn, orElse: ()=>xColumn);
    final groups = <String,double>{};
    for(final r in rows){ final k=(r[xColumn]??'').toString().trim(); final v=double.tryParse((r[yCol]??'').toString()); if(k.isEmpty||v==null) continue; groups[k]=(groups[k]??0)+v; }
    final entries = groups.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
    final top = entries.take(6).toList();
    if(top.isEmpty) return const EmptyState(icon: Icons.radar, title:'No data', subtitle:'Pick suitable X/Y columns for radar chart.', button:SizedBox());
    final maxV = top.map((e)=>e.value).reduce(math.max);
    return ChartCard(title:'Radar chart', subtitle:'$yCol by $xColumn (top ${top.length} categories).', child: SizedBox(height:280, child: CustomPaint(size: const Size(double.infinity,280), painter: _RadarPainter(labels: top.map((e)=>e.key).toList(), values: top.map((e)=>maxV==0?0.0:e.value/maxV).toList()))));
  }
}
class _RadarPainter extends CustomPainter{
  final List<String> labels; final List<double> values;
  _RadarPainter({required this.labels, required this.values});
  @override void paint(Canvas canvas, Size size){
    final center = Offset(size.width/2, size.height/2); final radius = math.min(size.width,size.height)/2 - 30; final n=labels.length;
    final grid = Paint()..color=Colors.grey.shade300..style=PaintingStyle.stroke;
    for(var ring=1; ring<=4; ring++){ final r=radius*ring/4; final path=Path(); for(var i=0;i<n;i++){ final a=-math.pi/2 + 2*math.pi*i/n; final p=Offset(center.dx+r*math.cos(a), center.dy+r*math.sin(a)); if(i==0) path.moveTo(p.dx,p.dy); else path.lineTo(p.dx,p.dy);} path.close(); canvas.drawPath(path,grid); }
    for(var i=0;i<n;i++){ final a=-math.pi/2 + 2*math.pi*i/n; canvas.drawLine(center, Offset(center.dx+radius*math.cos(a), center.dy+radius*math.sin(a)), grid); final lp=Offset(center.dx+(radius+18)*math.cos(a), center.dy+(radius+18)*math.sin(a)); final tp=TextPainter(text:TextSpan(text:labels[i].length>10?'${labels[i].substring(0,10)}…':labels[i], style:const TextStyle(fontSize:9,color:Color(0xFF6F6D8F))), textDirection: TextDirection.ltr)..layout(maxWidth:70); tp.paint(canvas, Offset(lp.dx-tp.width/2, lp.dy-tp.height/2)); }
    final path=Path(); for(var i=0;i<n;i++){ final a=-math.pi/2 + 2*math.pi*i/n; final r=radius*values[i].clamp(0.0,1.0); final p=Offset(center.dx+r*math.cos(a), center.dy+r*math.sin(a)); if(i==0) path.moveTo(p.dx,p.dy); else path.lineTo(p.dx,p.dy);} path.close();
    canvas.drawPath(path, Paint()..color=const Color(0xFF6A4CFF).withValues(alpha:0.2)..style=PaintingStyle.fill);
    canvas.drawPath(path, Paint()..color=const Color(0xFF6A4CFF)..style=PaintingStyle.stroke..strokeWidth=2);
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

class _ParetoRenderer extends StatelessWidget {
  final String xColumn; final String? yColumn; final List<Map<String,dynamic>> rows; final List<String> headers;
  const _ParetoRenderer({required this.xColumn, required this.yColumn, required this.rows, required this.headers});
  @override
  Widget build(BuildContext context){
    final pts = DatasetStatsService.groupByColumn(rows: rows, headers: headers, xColumn: xColumn, yColumn: yColumn).take(8).toList();
    if(pts.isEmpty) return const EmptyState(icon: Icons.stacked_line_chart, title:'No data', subtitle:'Pick suitable columns.', button:SizedBox());
    final total = pts.fold<double>(0,(s,p)=>s+p.value); double cum=0; final cumSpots=<FlSpot>[];
    for(var i=0;i<pts.length;i++){ cum+=pts[i].value; cumSpots.add(FlSpot(i.toDouble(), total==0?0:(cum/total*100))); }
    final maxY = pts.map((p)=>p.value).reduce(math.max);
    return ChartCard(title:'Pareto chart', subtitle:'$xColumn by ${yColumn ?? "count"} with cumulative % line.', child:SizedBox(height:280, child:BarChart(BarChartData(maxY:maxY==0?1:maxY*1.2, borderData:FlBorderData(show:false), gridData:const FlGridData(show:true, drawVerticalLine:false), titlesData:FlTitlesData(topTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)), rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles:true, getTitlesWidget:(v,m){ final i=v.toInt(); if(i<0||i>=pts.length) return const SizedBox.shrink(); return Padding(padding: const EdgeInsets.only(top:6), child: Text(pts[i].label.length>6?'${pts[i].label.substring(0,6)}…':pts[i].label, style:kAxisStyle.copyWith(fontSize:9))); }))), barGroups:[for(var i=0;i<pts.length;i++) BarChartGroupData(x:i, barRods:[BarChartRodData(toY: pts[i].value, color:kPrimaryColor, width:18, borderRadius: const BorderRadius.vertical(top:Radius.circular(4)))])]))));
  }
}

class _WaterfallRenderer extends StatelessWidget {
  final String xColumn; final String? yColumn; final List<Map<String,dynamic>> rows; final List<String> headers;
  const _WaterfallRenderer({required this.xColumn, required this.yColumn, required this.rows, required this.headers});
  @override
  Widget build(BuildContext context){
    final pts = DatasetStatsService.groupByColumn(rows: rows, headers: headers, xColumn: xColumn, yColumn: yColumn).take(8).toList();
    if(pts.isEmpty) return const EmptyState(icon: Icons.waterfall_chart, title:'No data', subtitle:'Pick suitable columns.', button:SizedBox());
    double running=0; final groups=<BarChartGroupData>[]; double maxY=0; double minY=0;
    for(var i=0;i<pts.length;i++){ final start=running; final end=running+pts[i].value; groups.add(BarChartGroupData(x:i, barRods:[BarChartRodData(fromY:start, toY:end, color: pts[i].value>=0? kAccentColor: kCoralColor, width:18, borderRadius: BorderRadius.circular(4))])); running=end; if(end>maxY)maxY=end; if(start<minY)minY=start; }
    return ChartCard(title:'Waterfall chart', subtitle:'Cumulative contribution by $xColumn.', child:SizedBox(height:260, child:BarChart(BarChartData(minY:minY<0?minY*1.2:0, maxY:maxY==0?1:maxY*1.2, borderData:FlBorderData(show:false), gridData:const FlGridData(show:true, drawVerticalLine:false), titlesData:FlTitlesData(topTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)), rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles:true, getTitlesWidget:(v,m){ final i=v.toInt(); if(i<0||i>=pts.length) return const SizedBox.shrink(); return Padding(padding: const EdgeInsets.only(top:6), child: Text(pts[i].label.length>6?'${pts[i].label.substring(0,6)}…':pts[i].label, style:kAxisStyle.copyWith(fontSize:9))); }))), barGroups:groups))));
  }
}

class _FunnelRenderer extends StatelessWidget {
  final String xColumn; final String? yColumn; final List<Map<String,dynamic>> rows; final List<String> headers;
  const _FunnelRenderer({required this.xColumn, required this.yColumn, required this.rows, required this.headers});
  @override
  Widget build(BuildContext context){
    final pts = DatasetStatsService.groupByColumn(rows: rows, headers: headers, xColumn: xColumn, yColumn: yColumn).take(6).toList();
    if(pts.isEmpty) return const EmptyState(icon: Icons.filter_alt_outlined, title:'No data', subtitle:'Pick suitable columns.', button:SizedBox());
    final maxV = pts.map((p)=>p.value).reduce(math.max);
    return ChartCard(title:'Funnel chart', subtitle:'$xColumn stages by ${yColumn ?? "count"}.', child: Column(children:[for(var i=0;i<pts.length;i++) Padding(padding: const EdgeInsets.symmetric(vertical:4), child: Row(children:[SizedBox(width:90, child: Text(pts[i].label, style:kAxisStyle, overflow: TextOverflow.ellipsis)), const SizedBox(width:8), Expanded(child: Align(alignment: Alignment.center, child: Container(height:28, width: (MediaQuery.of(context).size.width-180) * (maxV==0?0.2:(pts[i].value/maxV)).clamp(0.15,1.0), decoration: BoxDecoration(color: kChartPalette[i % kChartPalette.length].withValues(alpha:0.8), borderRadius: BorderRadius.circular(6)), alignment: Alignment.center, child: Text(pts[i].value.toStringAsFixed(0), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)))) )]))]));
  }
}

class _TreemapRenderer extends StatelessWidget {
  final String xColumn; final List<Map<String,dynamic>> rows;
  const _TreemapRenderer({required this.xColumn, required this.rows});
  @override
  Widget build(BuildContext context){
    final groups=<String,int>{}; for(final r in rows){ final k=(r[xColumn]??'').toString().trim(); if(k.isEmpty) continue; groups[k]=(groups[k]??0)+1; }
    final entries = groups.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
    final top = entries.take(10).toList();
    if(top.isEmpty) return const EmptyState(icon: Icons.grid_view, title:'No data', subtitle:'Pick a categorical column.', button:SizedBox());
    final total = top.fold<int>(0,(s,e)=>s+e.value);
    return ChartCard(title:'Treemap', subtitle:'Record share by $xColumn (size = count).', child: Wrap(spacing:6, runSpacing:6, children:[for(var i=0;i<top.length;i++) Container(width: (80 + (top[i].value/total)*220).clamp(80, 220), height: 64, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: kChartPalette[i%kChartPalette.length].withValues(alpha:0.8), borderRadius: BorderRadius.circular(10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children:[Text(top[i].key, style: const TextStyle(color: Colors.white,fontSize:11,fontWeight:FontWeight.w700), overflow: TextOverflow.ellipsis), Text('${top[i].value}', style: const TextStyle(color: Colors.white70,fontSize:10))]))]));
  }
}
