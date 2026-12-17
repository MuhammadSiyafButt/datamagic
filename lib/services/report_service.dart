import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:datamagic_lite/data/dataset_stats.dart';

/// Generates a PDF report for a dataset including statistics and data preview.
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

    // ---------- Page 1: Cover + Summary ----------
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1B1745),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DataMagic Lite',
                    style: pw.TextStyle(
                      fontSize: 26,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Dataset Report',
                    style: pw.TextStyle(
                      fontSize: 18,
                      color: PdfColor.fromInt(0xFF5EEAD4),
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    datasetName,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.Text(
                    'Type: $datasetType  |  Records: $rowCount',
                    style: pw.TextStyle(
                      color: PdfColor.fromInt(0xB3FFFFFF),
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 24),

            // Summary stats cards
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _StatCard(
                  title: 'Total Records',
                  value: stats.totalRecords.toString(),
                  color: PdfColor.fromInt(0xFF6A4CFF),
                ),
                _StatCard(
                  title: 'Total Columns',
                  value: stats.totalColumns.toString(),
                  color: PdfColor.fromInt(0xFF14B8A0),
                ),
                _StatCard(
                  title: 'Numeric Columns',
                  value: stats.numericColumns.length.toString(),
                  color: PdfColor.fromInt(0xFFF5A524),
                ),
                _StatCard(
                  title: 'Categorical Columns',
                  value: stats.categoricalColumns.length.toString(),
                  color: PdfColor.fromInt(0xFFFF6B7A),
                ),
              ],
            ),

            pw.SizedBox(height: 24),

            // Column list
            pw.Text(
              'Columns:',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final h in headers)
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFEEEAFF),
                      borderRadius: const pw.BorderRadius.all(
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

            pw.SizedBox(height: 24),

            // Numeric stats table
            if (stats.numericColumns.isNotEmpty) ...[
              pw.Text(
                'Numeric Column Statistics:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColor.fromInt(0xFFE6E7F2),
                  width: 0.5,
                ),
                children: [
                  pw.TableRow(
                    children: [
                      _TableCell('Column', bold: true),
                      _TableCell('Sum', bold: true),
                      _TableCell('Average', bold: true),
                      _TableCell('Min', bold: true),
                      _TableCell('Max', bold: true),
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
            ],

            pw.SizedBox(height: 24),

            // Categorical stats
            if (stats.categoricalColumns.isNotEmpty) ...[
              pw.Text(
                'Top Categories:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              for (final c in stats.categoricalColumns.take(3))
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${c.name}:',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    ..._categoryListWidgets(c),
                    pw.SizedBox(height: 8),
                  ],
                ),
            ],

            pw.SizedBox(height: 30),
            pw.Divider(),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                'Generated by DataMagic Lite',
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

    // ---------- Page 2: Data Preview ----------
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Data Preview (First 20 Rows)',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'Showing first 20 rows of $rowCount total records.',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey),
            ),
            pw.SizedBox(height: 12),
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
                '... and ${rows.length - 20} more rows.',
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey),
              ),
            pw.SizedBox(height: 30),
            pw.Center(
              child: pw.Text(
                'End of Report',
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

    return pdf;
  }

  /// Build category list widgets (top 5).
  static List<pw.Widget> _categoryListWidgets(ColumnStat col) {
    final entries = col.categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(5).map((e) {
      return pw.Text(
        '  • ${e.key}: ${e.value}',
      );
    }).toList();
  }
}

/// Stat card widget for PDF.
class _StatCard extends pw.StatelessWidget {
  final String title;
  final String value;
  final PdfColor color;

  _StatCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  pw.Widget build(pw.Context context) {
    return pw.Container(
      width: 90,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFEEEAFF),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: color, width: 0.5),
      ),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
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
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Table cell helper.
class _TableCell extends pw.StatelessWidget {
  final String text;
  final bool bold;
  final bool fill;

  _TableCell(this.text, {this.bold = false, this.fill = false});

  @override
  pw.Widget build(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(4),
      color: fill ? PdfColor.fromInt(0xFFEEEAFF) : null,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
