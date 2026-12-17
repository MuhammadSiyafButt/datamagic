import 'package:fl_chart/fl_chart.dart';

/// Stats for a single column of a dataset.
class ColumnStat {
  final String name;
  final bool isNumeric;
  final bool isDate;
  final int valueCount;
  final double? sum;
  final double? average;
  final double? min;
  final double? max;
  final Map<String, int> categoryCounts;

  ColumnStat({
    required this.name,
    required this.isNumeric,
    required this.isDate,
    required this.valueCount,
    this.sum,
    this.average,
    this.min,
    this.max,
    this.categoryCounts = const {},
  });
}

/// Aggregated statistics for a whole dataset.
class DatasetStats {
  final int totalRecords;
  final int totalColumns;
  final List<ColumnStat> columns;

  DatasetStats({
    required this.totalRecords,
    required this.totalColumns,
    required this.columns,
  });

  List<ColumnStat> get numericColumns =>
      columns.where((c) => c.isNumeric).toList();
  List<ColumnStat> get dateColumns =>
      columns.where((c) => c.isDate).toList();
  /// Categorical columns exclude date columns — dates should not be treated
  /// as categories for pie/bar charts.
  List<ColumnStat> get categoricalColumns =>
      columns.where((c) => !c.isNumeric && !c.isDate).toList();
}

/// One labelled value used by charts.
class ChartPoint {
  final String label;
  final double value;
  ChartPoint(this.label, this.value);
}

enum Aggregation { sum, average, count }

/// Computes statistics and chart-ready data from parsed spreadsheet rows.
///
/// All cell values arrive from Firestore as strings, so numeric columns are
/// detected by attempting to parse every non-empty cell as a double.
class DatasetStatsService {
  DatasetStatsService._();

  /// Whether every non-empty cell in [values] parses as a number.
  static bool _isNumericColumn(List<String> values) {
    final nonEmpty =
        values.where((v) => v.trim().isNotEmpty).toList(growable: false);
    if (nonEmpty.isEmpty) {
      return false;
    }
    return nonEmpty.every((v) {
      try {
        double.parse(v);
        return true;
      } on FormatException {
        return false;
      }
    });
  }

  /// Whether every non-empty cell looks like a date (YYYY-MM-DD, DD/MM/YYYY,
  /// MM/DD/YYYY, or "Mon YYYY" style).
  static bool _isDateColumn(List<String> values) {
    final nonEmpty =
        values.where((v) => v.trim().isNotEmpty).toList(growable: false);
    if (nonEmpty.isEmpty) {
      return false;
    }
    final dateRegex = RegExp(
      r'^\d{4}-\d{2}-\d{2}$|'        // 2026-01-15
      r'^\d{2}/\d{2}/\d{4}$|'        // 15/01/2026
      r'^\d{2}-\d{2}-\d{4}$|'        // 15-01-2026
      r'^\d{1,2}/\d{1,2}/\d{4}$|'    // 1/15/2026
      r'^[A-Za-z]{3} \d{4}$',        // Jan 2026
    );
    return nonEmpty.every((v) {
      try {
        // Try parsing as DateTime
        return DateTime.tryParse(v.trim()) != null ||
            dateRegex.hasMatch(v.trim());
      } catch (_) {
        return false;
      }
    });
  }

  /// Compute aggregate statistics for every column.
  static DatasetStats compute(
    List<String> headers,
    List<Map<String, dynamic>> rows,
  ) {
    final columns = <ColumnStat>[];
    for (final header in headers) {
      final values =
          rows.map((r) => (r[header] ?? '').toString()).toList(growable: false);
      final nonEmpty =
          values.where((v) => v.trim().isNotEmpty).toList(growable: false);
      final numeric = _isNumericColumn(values);
      final isDate = !numeric && _isDateColumn(values);

      double? sum, average, min, max;
      final categoryCounts = <String, int>{};

      if (numeric) {
        final nums = nonEmpty.map(double.parse).toList(growable: false);
        double sumVal = 0;
        for (final n in nums) {
          sumVal += n;
        }
        sum = sumVal;
        average = sumVal / nums.length;
        min = nums.reduce((a, b) => a < b ? a : b);
        max = nums.reduce((a, b) => a > b ? a : b);
      } else if (!isDate) {
        // Only count categories for non-date, non-numeric columns
        for (final v in nonEmpty) {
          categoryCounts[v] = (categoryCounts[v] ?? 0) + 1;
        }
      }

      columns.add(ColumnStat(
        name: header,
        isNumeric: numeric,
        isDate: isDate,
        valueCount: nonEmpty.length,
        sum: sum,
        average: average,
        min: min,
        max: max,
        categoryCounts: categoryCounts,
      ));
    }

    return DatasetStats(
      totalRecords: rows.length,
      totalColumns: headers.length,
      columns: columns,
    );
  }

  /// Group rows by [xColumn] and aggregate [yColumn] per group.
  ///
  /// If [yColumn] is null, each group's value is the row count.
  /// If [yColumn] is set, each group's value is the sum of that numeric
  /// column (rows that don't parse as a number are skipped).
  /// Results are sorted descending by value.
  static List<ChartPoint> groupByColumn({
    required List<Map<String, dynamic>> rows,
    required List<String> headers,
    required String xColumn,
    String? yColumn,
    Aggregation aggregation = Aggregation.sum,
  }) {
    assert(headers.contains(xColumn), 'xColumn "$xColumn" not in headers');
    if (yColumn != null) {
      assert(headers.contains(yColumn), 'yColumn "$yColumn" not in headers');
    }

    final groups = <String, double>{};
    for (final row in rows) {
      final label = (row[xColumn] ?? '').toString();
      if (label.trim().isEmpty) {
        continue;
      }
      if (yColumn != null) {
        final y = double.tryParse((row[yColumn] ?? '').toString());
        if (y == null) {
          continue;
        }
        groups[label] = (groups[label] ?? 0) + y;
      } else {
        groups[label] = (groups[label] ?? 0) + 1;
      }
    }

    final entries = groups.entries.toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.map((e) => ChartPoint(e.key, e.value)).toList(growable: false);
  }

  /// Numeric (x, y) points for a line chart.
  ///
  /// If both [xColumn] and [yColumn] are numeric, plots the raw pairs.
  /// Otherwise plots [yColumn] over the row index with the [xColumn] value
  /// as the point label.
  static List<FlSpot> linePoints({
    required List<Map<String, dynamic>> rows,
    required List<String> headers,
    required String xColumn,
    required String yColumn,
  }) {
    assert(headers.contains(xColumn), 'xColumn "$xColumn" not in headers');
    assert(headers.contains(yColumn), 'yColumn "$yColumn" not in headers');

    final points = <FlSpot>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final x = double.tryParse((row[xColumn] ?? '').toString());
      final y = double.tryParse((row[yColumn] ?? '').toString());
      if (x != null && y != null) {
        points.add(FlSpot(x, y));
      } else if (y != null) {
        points.add(FlSpot(i.toDouble(), y));
      }
    }
    return points;
  }
}
