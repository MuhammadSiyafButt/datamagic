import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:datamagic_lite/data/dataset_stats.dart';

/// Generates a professional PDF report with text summary, headings, key
/// findings, charts, and data preview — so a boss can read and understand
/// the data without opening the app.
class ReportService {
  ReportService._();

  static Future<pw.Document> generateReport({
    required String datasetName,
    required String datasetType,
    required int rowCount,
    required List<String> headers,
    required List<Map<String, dynamic>> rows,
    required DatasetStats stats,
  }) async {
    final pdf = pw.Document();

    // Pre-compute business insights
    final salesCol = stats.numericColumns.firstWhere(
      (c) => c.name.toLowerCase().contains('sale'),
      orElse: () => stats.numericColumns.isNotEmpty ? stats.numericColumns.first : stats.columns.first,
    );
    final quantityCol = stats.numericColumns.length > 1
        ? stats.numericColumns.firstWhere(
            (c) => c.name.toLowerCase().contains('quant'),
            orElse: () => stats.numericColumns[1],
          )
        : null;
    final categoryCol = stats.categoricalColumns.isNotEmpty ? stats.categoricalColumns.first : null;
    final regionCol = stats.categoricalColumns.length > 1 ? stats.categoricalColumns[1] : null;

    // Category-wise sales
    final Map<String, double> categorySales = {};
    for (final row in rows) {
      final cat = row[categoryCol?.name ?? '']?.toString() ?? '';
      if (cat.trim().isEmpty || categoryCol == null) continue;
      final val = double.tryParse(row[salesCol.name]?.toString() ?? '') ?? 0;
      categorySales[cat] = (categorySales[cat] ?? 0) + val;
    }
    final categorySalesSorted = categorySales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Region-wise sales
    final Map<String, double> regionSales = {};
    for (final row in rows) {
      final reg = row[regionCol?.name ?? '']?.toString() ?? '';
      if (reg.trim().isEmpty || regionCol == null) continue;
      final val = double.tryParse(row[salesCol.name]?.toString() ?? '') ?? 0;
      regionSales[reg] = (regionSales[reg] ?? 0) + val;
    }
    final regionSalesSorted = regionSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Outlier detection: any single record > 20% of total sales
    final totalSales = salesCol.sum ?? 0;
    final outlierRows = <Map<String, dynamic>>[];
    for (final row in rows) {
      final val = double.tryParse(row[salesCol.name]?.toString() ?? '') ?? 0;
      if (totalSales > 0 && val / totalSales > 0.20) {
        outlierRows.add(row);
      }
    }

    // =====================================================================
    // PAGE 1: Executive Summary + Key Findings
    // =====================================================================
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: pw.EdgeInsets.all(24),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1B1745),
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(16)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DataMagic Lite',
                    style: pw.TextStyle(
                      fontSize: 28,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Executive Data Report',
                    style: pw.TextStyle(
                      fontSize: 20,
                      color: PdfColor.fromInt(0xFF5EEAD4),
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(
                    datasetName,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.Text(
                    'File Type: ${datasetType.toUpperCase()}   |   Total Records: $rowCount   |   Columns: ${headers.length}',
                    style: pw.TextStyle(
                      color: PdfColor.fromInt(0xB3FFFFFF),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 28),

            pw.Text(
              '1. Report Overview',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              'This report provides a complete analysis of your uploaded dataset '
              '("${datasetName}"). It includes summary statistics, key findings, '
              'column-by-column breakdown, and visual charts. All numbers are '
              'calculated from your actual uploaded data — no dummy data is used.',
              style: pw.TextStyle(fontSize: 11.5, color: PdfColors.black),
              textAlign: pw.TextAlign.justify,
            ),

            pw.SizedBox(height: 24),

            pw.Text(
              '2. Key Statistics at a Glance',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _StatCard(
                  title: 'Total Records',
                  value: rowCount.toString(),
                  subtitle: 'Complete data rows',
                  color: PdfColor.fromInt(0xFF6A4CFF),
                ),
                _StatCard(
                  title: 'Total Columns',
                  value: headers.length.toString(),
                  subtitle: 'Data fields captured',
                  color: PdfColor.fromInt(0xFF14B8A0),
                ),
                _StatCard(
                  title: 'Numeric Columns',
                  value: stats.numericColumns.length.toString(),
                  subtitle: 'Can be calculated',
                  color: PdfColor.fromInt(0xFFF5A524),
                ),
                _StatCard(
                  title: 'Text/Categorical Columns',
                  value: stats.categoricalColumns.length.toString(),
                  subtitle: 'Groupable data (excl. dates)',
                  color: PdfColor.fromInt(0xFFFF6B7A),
                ),
              ],
            ),

            pw.SizedBox(height: 24),

            pw.Text(
              '3. Key Findings (Auto-Generated Insights)',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 12),
            ..._buildKeyFindings(
              stats, headers, rows,
              salesCol: salesCol,
              quantityCol: quantityCol,
              categoryCol: categoryCol,
              regionCol: regionCol,
              categorySalesSorted: categorySalesSorted,
              regionSalesSorted: regionSalesSorted,
              outlierRows: outlierRows,
              totalSales: totalSales,
            ),

            pw.SizedBox(height: 24),

            pw.Text(
              '4. Dataset Columns',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final h in headers)
                  pw.Container(
                    padding: pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFEEEAFF),
                      borderRadius: pw.BorderRadius.all(
                        pw.Radius.circular(20),
                      ),
                      border: pw.Border.all(
                        color: PdfColor.fromInt(0xFF6A4CFF),
                        width: 0.5,
                      ),
                    ),
                    child: pw.Text(h),
                  ),
              ],
            ),

            pw.SizedBox(height: 30),
            pw.Divider(),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                'Page 1 of 3 — Executive Summary',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColor.fromInt(0xFF6F6D8F),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // =====================================================================
    // PAGE 2: Detailed Statistics + Category/Region Breakdown
    // =====================================================================
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              '5. Detailed Column Statistics',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'Below are the calculated statistics for every numeric column in '
              'your dataset. These values help identify trends, outliers, and '
              'overall performance.',
              style: pw.TextStyle(fontSize: 11, color: PdfColors.grey),
            ),
            pw.SizedBox(height: 16),

            if (stats.numericColumns.isNotEmpty) ...[
              pw.Text(
                'Numeric Column Analysis:',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColor.fromInt(0xFFE6E7F2),
                  width: 0.5,
                ),
                children: [
                  pw.TableRow(
                    children: [
                      _TableCell('Column Name', bold: true, fill: true),
                      _TableCell('Sum', bold: true, fill: true),
                      _TableCell('Average', bold: true, fill: true),
                      _TableCell('Minimum', bold: true, fill: true),
                      _TableCell('Maximum', bold: true, fill: true),
                    ],
                  ),
                  for (final c in stats.numericColumns)
                    pw.TableRow(
                      children: [
                        _TableCell(c.name),
                        _TableCell(c.sum?.toStringAsFixed(2) ?? '-'),
                        _TableCell(c.average?.toStringAsFixed(2) ?? '-'),
                        _TableCell(c.min?.toStringAsFixed(2) ?? '-'),
                        _TableCell(c.max?.toStringAsFixed(2) ?? '-'),
                      ],
                    ),
                ],
              ),
              pw.SizedBox(height: 24),
            ],

            // Category-wise Sales Breakdown
            if (categorySalesSorted.isNotEmpty) ...[
              pw.Text(
                '6. Category-wise Sales Breakdown',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF1B1745),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColor.fromInt(0xFFE6E7F2),
                  width: 0.5,
                ),
                children: [
                  pw.TableRow(
                    children: [
                      _TableCell('Category', bold: true, fill: true),
                      _TableCell('Total Sales', bold: true, fill: true),
                      _TableCell('Share %', bold: true, fill: true),
                    ],
                  ),
                  for (final e in categorySalesSorted)
                    pw.TableRow(
                      children: [
                        _TableCell(e.key),
                        _TableCell(e.value.toStringAsFixed(2)),
                        _TableCell(
                          (totalSales > 0 ? e.value / totalSales * 100 : 0)
                              .toStringAsFixed(1),
                        ),
                      ],
                    ),
                ],
              ),
              pw.SizedBox(height: 20),
            ],

            // Region-wise Sales Breakdown
            if (regionSalesSorted.isNotEmpty) ...[
              pw.Text(
                '7. Region-wise Sales Breakdown',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF1B1745),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColor.fromInt(0xFFE6E7F2),
                  width: 0.5,
                ),
                children: [
                  pw.TableRow(
                    children: [
                      _TableCell('Region', bold: true, fill: true),
                      _TableCell('Total Sales', bold: true, fill: true),
                      _TableCell('Share %', bold: true, fill: true),
                    ],
                  ),
                  for (final e in regionSalesSorted)
                    pw.TableRow(
                      children: [
                        _TableCell(e.key),
                        _TableCell(e.value.toStringAsFixed(2)),
                        _TableCell(
                          (totalSales > 0 ? e.value / totalSales * 100 : 0)
                              .toStringAsFixed(1),
                        ),
                      ],
                    ),
                ],
              ),
              pw.SizedBox(height: 24),
            ],

            pw.Divider(),
            pw.Center(
              child: pw.Text(
                'Page 2 of 3 — Detailed Statistics & Breakdowns',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColor.fromInt(0xFF6F6D8F),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // =====================================================================
    // PAGE 3: Charts + Data Preview
    // =====================================================================
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              '7. Data Visualizations (Charts)',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'Charts below show the distribution and relationships in your '
              'data. Each chart includes a caption explaining what it means.',
              style: pw.TextStyle(fontSize: 11, color: PdfColors.grey),
            ),
            pw.SizedBox(height: 16),

            // Pie chart — use first categorical column (NOT date)
            if (stats.categoricalColumns.isNotEmpty) ...[
              pw.Container(
                height: 200,
                width: double.infinity,
                child: _drawPieChartLegend(stats.categoricalColumns.first),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Figure 1: Record distribution by ${stats.categoricalColumns.first.name}. '
                'Shows how your ${stats.totalRecords} records are spread across '
                '${stats.categoricalColumns.first.name} categories.',
                style: pw.TextStyle(fontSize: 9.5, color: PdfColors.grey),
              ),
              pw.SizedBox(height: 20),
            ],

            // Bar chart — Category-wise Sales (NOT Date)
            if (categorySalesSorted.isNotEmpty) ...[
              pw.Container(
                height: 200,
                width: double.infinity,
                child: _drawCategorySalesBarChart(categorySalesSorted.take(8).toList()),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Figure 2: Total Sales by Category. Shows which product category '
                'contributes the most revenue.',
                style: pw.TextStyle(fontSize: 9.5, color: PdfColors.grey),
              ),
              pw.SizedBox(height: 20),
            ],

            // Region-wise bar chart
            if (regionSalesSorted.isNotEmpty) ...[
              pw.Container(
                height: 180,
                width: double.infinity,
                child: _drawRegionSalesBarChart(regionSalesSorted.take(8).toList()),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Figure 3: Total Sales by Region. Shows which region performs best.',
                style: pw.TextStyle(fontSize: 9.5, color: PdfColors.grey),
              ),
              pw.SizedBox(height: 24),
            ],

            // Data preview
            pw.Text(
              '8. Data Preview (First 20 Rows)',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              'Raw data sample from your uploaded file:',
              style: pw.TextStyle(fontSize: 11, color: PdfColors.grey),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColor.fromInt(0xFFE6E7F2),
                width: 0.5,
              ),
              columnWidths: {
                for (var i = 0; i < headers.length; i++)
                  i: pw.FractionColumnWidth(1 / headers.length),
              },
              children: [
                pw.TableRow(
                  children: [
                    for (final h in headers)
                      _TableCell(h, bold: true, fill: true),
                  ],
                ),
                for (var i = 0; i < rows.length && i < 20; i++)
                  pw.TableRow(
                    children: [
                      for (final h in headers)
                        _TableCell(
                          rows[i][h]?.toString() ?? '',
                        ),
                    ],
                  ),
              ],
            ),
            if (rows.length > 20)
              pw.Text(
                '... and ${rows.length - 20} more rows not shown in preview.',
                style: pw.TextStyle(fontSize: 11, color: PdfColors.grey),
              ),

            pw.SizedBox(height: 24),
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'End of Report',
                    style: pw.TextStyle(
                      fontSize: 10,
                      color: PdfColor.fromInt(0xFF6F6D8F),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Generated by DataMagic Lite — Powered by Firebase',
                    style: pw.TextStyle(
                      fontSize: 9,
                      color: PdfColor.fromInt(0xFF6F6D8F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return pdf;
  }

  static List<pw.Widget> _buildKeyFindings(
    DatasetStats stats,
    List<String> headers,
    List<Map<String, dynamic>> rows, {
    required ColumnStat salesCol,
    ColumnStat? quantityCol,
    ColumnStat? categoryCol,
    ColumnStat? regionCol,
    required List<MapEntry<String, double>> categorySalesSorted,
    required List<MapEntry<String, double>> regionSalesSorted,
    required List<Map<String, dynamic>> outlierRows,
    required double totalSales,
  }) {
    final findings = <pw.Widget>[];
    final numeric = stats.numericColumns;

    // 1. Sales insights
    findings.add(pw.Text(
      '• Total Sales: ${totalSales.toStringAsFixed(0)} across ${stats.totalRecords} records. '
      'Average sale per record: ${salesCol.average?.toStringAsFixed(0) ?? "N/A"}.',
      style: pw.TextStyle(fontSize: 11),
    ));
    findings.add(pw.SizedBox(height: 6));

    // 2. Highest sales category
    if (categorySalesSorted.isNotEmpty) {
      final topCat = categorySalesSorted.first;
      findings.add(pw.Text(
        '• Top Category: "${topCat.key}" leads with ${topCat.value.toStringAsFixed(0)} '
          'sales (${(topCat.value / totalSales * 100).toStringAsFixed(1)}% of total).',
        style: pw.TextStyle(fontSize: 11),
      ));
      findings.add(pw.SizedBox(height: 6));
    }

    // 3. Top region
    if (regionSalesSorted.isNotEmpty) {
      final topReg = regionSalesSorted.first;
      findings.add(pw.Text(
        '• Top Region: "${topReg.key}" leads with ${topReg.value.toStringAsFixed(0)} '
          'sales (${(topReg.value / totalSales * 100).toStringAsFixed(1)}% of total).',
        style: pw.TextStyle(fontSize: 11),
      ));
      findings.add(pw.SizedBox(height: 6));
    }

    // 4. Quantity insights
    if (quantityCol != null) {
      findings.add(pw.Text(
        '• Total Quantity: ${quantityCol.sum?.toStringAsFixed(0) ?? "N/A"} units sold. '
        'Average quantity per order: ${quantityCol.average?.toStringAsFixed(2) ?? "N/A"}.',
        style: pw.TextStyle(fontSize: 11),
      ));
      findings.add(pw.SizedBox(height: 6));
    }

    // 5. Outliers
    if (outlierRows.isNotEmpty) {
      for (final outlier in outlierRows.take(3)) {
        final val = double.tryParse(outlier[salesCol.name]?.toString() ?? '') ?? 0;
        findings.add(pw.Text(
          '• Outlier Alert: A single record with Sales of ${val.toStringAsFixed(0)} '
          'represents ${(val / totalSales * 100).toStringAsFixed(1)}% of total sales.',
          style: pw.TextStyle(fontSize: 11),
        ));
        findings.add(pw.SizedBox(height: 6));
      }
    }

    // 6. Data completeness
    findings.add(pw.Text(
      '• Data completeness: ${stats.totalRecords} records successfully loaded and analyzed.',
      style: pw.TextStyle(fontSize: 11),
    ));

    if (findings.isEmpty) {
      findings.add(pw.Text(
        '• No specific insights could be generated from this dataset.',
        style: pw.TextStyle(fontSize: 11),
      ));
    }

    return findings;
  }

  static List<pw.Widget> _categoryListWidgets(ColumnStat col) {
    final entries = col.categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(5).map((e) {
      return pw.Text(
        '  • ${e.key}: ${e.value} record(s)',
        style: pw.TextStyle(fontSize: 10),
      );
    }).toList();
  }
}

class _StatCard extends pw.StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final PdfColor color;

  _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  @override
  pw.Widget build(pw.Context context) {
    return pw.Container(
      width: 95,
      padding: pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFEEEAFF),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: color, width: 0.5),
      ),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.black,
            ),
          ),
          pw.Text(
            subtitle,
            style: pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class _TableCell extends pw.StatelessWidget {
  final String text;
  final bool bold;
  final bool fill;

  _TableCell(this.text, {this.bold = false, this.fill = false});

  @override
  pw.Widget build(pw.Context context) {
    return pw.Container(
      padding: pw.EdgeInsets.all(4),
      color: fill ? PdfColor.fromInt(0xFFEEEAFF) : null,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}

// =====================================================================
// CHART DRAWING HELPERS
// =====================================================================

pw.Widget _drawPieChartLegend(ColumnStat col) {
  final entries = col.categoryCounts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final total = entries.fold<int>(0, (s, e) => s + e.value);

  final colors = [
    PdfColor.fromInt(0xFF6A4CFF),
    PdfColor.fromInt(0xFF14B8A0),
    PdfColor.fromInt(0xFFF5A524),
    PdfColor.fromInt(0xFFFF6B7A),
    PdfColor.fromInt(0xFF3AA6FF),
    PdfColor.fromInt(0xFF8B73FF),
  ];

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(
        width: 140,
        height: 140,
        decoration: pw.BoxDecoration(
          color: PdfColor.fromInt(0xFFF4F5FA),
          borderRadius: pw.BorderRadius.all(pw.Radius.circular(70)),
          border: pw.Border.all(color: PdfColor.fromInt(0xFFE6E7F2), width: 1),
        ),
        child: pw.Center(
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                total.toString(),
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF1B1745),
                ),
              ),
              pw.Text(
                'Records',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey),
              ),
            ],
          ),
        ),
      ),
      pw.SizedBox(width: 20),
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              '${col.name} Breakdown:',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B1745),
              ),
            ),
            pw.SizedBox(height: 8),
            ...entries.take(6).map((e) {
              final pct = total > 0 ? (e.value / total * 100).toStringAsFixed(1) : '0';
              return pw.Container(
                margin: pw.EdgeInsets.only(bottom: 6),
                child: pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Container(
                      width: 12,
                      height: 12,
                      color: colors[entries.indexOf(e) % colors.length],
                    ),
                    pw.SizedBox(width: 6),
                    pw.Text(
                      '${e.key} (${e.value}, ${pct}%)',
                      style: pw.TextStyle(fontSize: 9.5),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    ],
  );
}

pw.Widget _drawCategorySalesBarChart(
  List<MapEntry<String, double>> sorted,
) {
  if (sorted.isEmpty) {
    return pw.Text('No category sales data available.');
  }

  final maxVal = sorted.map((e) => e.value).reduce(math.max);
  final barHeight = 22.0;

  return pw.Column(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      ...sorted.map((e) {
        final pct = maxVal == 0 ? 0.0 : e.value / maxVal;
        return pw.Container(
          margin: pw.EdgeInsets.only(bottom: 10),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Container(
                width: 100,
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  e.key,
                  style: pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Container(
                width: 200 * pct,
                height: barHeight,
                color: PdfColor.fromInt(0xFF6A4CFF),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                e.value.toStringAsFixed(0),
                style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        );
      }).toList(),
    ],
  );
}

pw.Widget _drawRegionSalesBarChart(
  List<MapEntry<String, double>> sorted,
) {
  if (sorted.isEmpty) {
    return pw.Text('No region sales data available.');
  }

  final maxVal = sorted.map((e) => e.value).reduce(math.max);
  final barHeight = 22.0;

  return pw.Column(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      ...sorted.map((e) {
        final pct = maxVal == 0 ? 0.0 : e.value / maxVal;
        return pw.Container(
          margin: pw.EdgeInsets.only(bottom: 10),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Container(
                width: 100,
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  e.key,
                  style: pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Container(
                width: 200 * pct,
                height: barHeight,
                color: PdfColor.fromInt(0xFF14B8A0),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                e.value.toStringAsFixed(0),
                style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        );
      }).toList(),
    ],
  );
}
