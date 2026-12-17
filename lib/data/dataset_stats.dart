import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';

/// Stats for a single column of a dataset.
class ColumnStat {
  final String name;
  final bool isNumeric;
  final bool isDate;
  final int valueCount;
  final int missingCount;
  final int uniqueCount;
  final double? sum;
  final double? average;
  final double? median;
  final double? mode;
  final double? min;
  final double? max;
  final double? stdDev;
  final double? variance;
  final double? q1;
  final double? q3;
  final double? iqr;
  final List<double> outliers;
  final Map<String, int> categoryCounts;

  ColumnStat({
    required this.name,
    required this.isNumeric,
    required this.isDate,
    required this.valueCount,
    this.missingCount = 0,
    this.uniqueCount = 0,
    this.sum,
    this.average,
    this.median,
    this.mode,
    this.min,
    this.max,
    this.stdDev,
    this.variance,
    this.q1,
    this.q3,
    this.iqr,
    this.outliers = const [],
    this.categoryCounts = const {},
  });
}

/// Aggregated statistics for a whole dataset.
class DatasetStats {
  final int totalRecords;
  final int totalColumns;
  final int missingValues;
  final int duplicateRows;
  final List<ColumnStat> columns;

  DatasetStats({
    required this.totalRecords,
    required this.totalColumns,
    this.missingValues = 0,
    this.duplicateRows = 0,
    required this.columns,
  });

  List<ColumnStat> get numericColumns =>
      columns.where((c) => c.isNumeric).toList();
  List<ColumnStat> get dateColumns =>
      columns.where((c) => c.isDate).toList();
  /// Categorical columns exclude date columns.
  List<ColumnStat> get categoricalColumns =>
      columns.where((c) => !c.isNumeric && !c.isDate).toList();
}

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
    int totalMissing = 0;

    for (final header in headers) {
      final values =
          rows.map((r) => (r[header] ?? '').toString()).toList(growable: false);
      final nonEmpty =
          values.where((v) => v.trim().isNotEmpty).toList(growable: false);
      final missing = values.length - nonEmpty.length;
      totalMissing += missing;
      final numeric = _isNumericColumn(values);
      final isDate = !numeric && _isDateColumn(values);

      double? sum, average, min, max, median, mode, stdDev, variance, q1, q3, iqr;
      List<double> outliers = const [];
      final categoryCounts = <String, int>{};
      int uniqueCount = 0;

      if (numeric) {
        final nums = nonEmpty.map(double.parse).toList()..sort();
        final n = nums.length;
        double sumVal = 0;
        for (final x in nums) { sumVal += x; }
        sum = sumVal;
        average = n == 0 ? 0 : sumVal / n;
        min = nums.first;
        max = nums.last;
        median = n == 0 ? 0 : (n % 2 == 1 ? nums[n ~/ 2] : (nums[n ~/ 2 - 1] + nums[n ~/ 2]) / 2);
        // mode
        final freq = <double, int>{};
        for (final x in nums) { freq[x] = (freq[x] ?? 0) + 1; }
        int maxFreq = 0;
        double modeVal = nums.first;
        for (final entry in freq.entries) {
          if (entry.value > maxFreq) { maxFreq = entry.value; modeVal = entry.key; }
        }
        mode = modeVal;
        // variance / stddev (population)
        if (n > 0) {
          double ss = 0;
          for (final x in nums) { final d = x - average!; ss += d * d; }
          variance = ss / n;
          stdDev = math.sqrt(variance);
        }
        // quartiles
        double quantile(List<double> sorted, double p) {
          if (sorted.isEmpty) return 0;
          final pos = (sorted.length - 1) * p;
          final lo = pos.floor();
          final hi = pos.ceil();
          if (lo == hi) return sorted[lo];
          return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
        }
        q1 = quantile(nums, 0.25);
        q3 = quantile(nums, 0.75);
        iqr = (q3 ?? 0) - (q1 ?? 0);
        final lower = (q1 ?? 0) - 1.5 * (iqr ?? 0);
        final upper = (q3 ?? 0) + 1.5 * (iqr ?? 0);
        outliers = nums.where((x) => x < lower || x > upper).toList();
        uniqueCount = freq.length;
      } else {
        for (final v in nonEmpty) {
          final key = v.trim();
          categoryCounts[key] = (categoryCounts[key] ?? 0) + 1;
        }
        uniqueCount = categoryCounts.length;
      }

      columns.add(ColumnStat(
        name: header,
        isNumeric: numeric,
        isDate: isDate,
        valueCount: nonEmpty.length,
        missingCount: missing,
        uniqueCount: uniqueCount,
        sum: sum,
        average: average,
        median: median,
        mode: mode,
        min: min,
        max: max,
        stdDev: stdDev,
        variance: variance,
        q1: q1,
        q3: q3,
        iqr: iqr,
        outliers: outliers,
        categoryCounts: categoryCounts,
      ));
    }

    // duplicate rows (based on all header values)
    final seen = <String>{};
    int duplicates = 0;
    for (final row in rows) {
      final key = headers.map((h) => (row[h] ?? '').toString().trim()).join('|');
      if (!seen.add(key)) duplicates++;
    }

    return DatasetStats(
      totalRecords: rows.length,
      totalColumns: headers.length,
      missingValues: totalMissing,
      duplicateRows: duplicates,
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

  /// Pearson correlation between two numeric columns. Returns null if not computable.
  static double? correlation({
    required List<Map<String, dynamic>> rows,
    required String xColumn,
    required String yColumn,
  }) {
    final xs = <double>[];
    final ys = <double>[];
    for (final row in rows) {
      final x = double.tryParse((row[xColumn] ?? '').toString());
      final y = double.tryParse((row[yColumn] ?? '').toString());
      if (x != null && y != null) { xs.add(x); ys.add(y); }
    }
    if (xs.length < 2) return null;
    final n = xs.length;
    final mx = xs.reduce((a,b)=>a+b) / n;
    final my = ys.reduce((a,b)=>a+b) / n;
    double num = 0, dx = 0, dy = 0;
    for (var i=0;i<n;i++){ final a=xs[i]-mx; final b=ys[i]-my; num+=a*b; dx+=a*a; dy+=b*b; }
    if (dx == 0 || dy == 0) return null;
    return num / (math.sqrt(dx) * math.sqrt(dy));
  }

  /// Compact text summary for AI prompts (no full raw rows).
  static String buildPromptSummary({
    required String datasetName,
    required List<String> headers,
    required List<Map<String, dynamic>> rows,
    required DatasetStats stats,
    int sampleRows = 5,
  }) {
    final b = StringBuffer();
    b.writeln('Dataset: $datasetName');
    b.writeln('Rows: ${stats.totalRecords}, Columns: ${stats.totalColumns}');
    b.writeln('Missing values (total cells): ${stats.missingValues}');
    b.writeln('Duplicate rows: ${stats.duplicateRows}');
    b.writeln('Headers: ${headers.join(', ')}');
    b.writeln('Column details:');
    for (final c in stats.columns) {
      if (c.isNumeric) {
        b.writeln('- ${c.name} (numeric): count=${c.valueCount}, missing=${c.missingCount}, unique=${c.uniqueCount}, min=${c.min?.toStringAsFixed(2)}, max=${c.max?.toStringAsFixed(2)}, avg=${c.average?.toStringAsFixed(2)}, median=${c.median?.toStringAsFixed(2)}, sum=${c.sum?.toStringAsFixed(2)}, std=${c.stdDev?.toStringAsFixed(2)}, outliers=${c.outliers.length}');
      } else if (c.isDate) {
        b.writeln('- ${c.name} (date): count=${c.valueCount}, missing=${c.missingCount}, unique=${c.uniqueCount}');
      } else {
        final top = c.categoryCounts.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
        final topStr = top.take(5).map((e)=> '${e.key}(${e.value})').join(', ');
        b.writeln('- ${c.name} (categorical): count=${c.valueCount}, missing=${c.missingCount}, unique=${c.uniqueCount}, top: $topStr');
      }
    }
    // correlations among numeric columns (top pairs)
    final nums = stats.numericColumns.map((c)=>c.name).toList();
    if (nums.length >= 2) {
      b.writeln('Correlations (Pearson):');
      var pairs = 0;
      for (var i=0;i<nums.length && pairs < 6;i++){
        for (var j=i+1;j<nums.length && pairs < 6;j++){
          final r = correlation(rows: rows, xColumn: nums[i], yColumn: nums[j]);
          if (r != null) { b.writeln('- ${nums[i]} vs ${nums[j]}: ${r.toStringAsFixed(3)}'); pairs++; }
        }
      }
    }
    b.writeln('Sample rows:');
    for (final row in rows.take(sampleRows)) {
      final parts = headers.take(8).map((h)=>'$h=${row[h]}').join(', ');
      b.writeln('- $parts');
    }
    return b.toString();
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
