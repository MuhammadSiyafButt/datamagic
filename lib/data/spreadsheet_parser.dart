
import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';

class ParsedSpreadsheet {
  final List<String> headers;
  final List<List<dynamic>> rows;
  const ParsedSpreadsheet(this.headers, this.rows);
}

class SpreadsheetParser {
  static ParsedSpreadsheet parse(String filename, List<int> bytes) {
    final ext = filename.split('.').last.toLowerCase();
    if (ext == 'csv') return _parseCsv(bytes);
    if (ext == 'xlsx' || ext == 'xls') return _parseExcel(bytes);
    throw FormatException('Only CSV, XLSX and XLS files are supported.');
  }

  static ParsedSpreadsheet _parseCsv(List<int> bytes) {
    final content = utf8.decode(bytes, allowMalformed: true);
    final table = const CsvToListConverter(
      shouldParseNumbers: false,
      allowInvalid: true,
    ).convert(content);
    if (table.isEmpty) throw const FormatException('The file is empty.');
    final headers = _uniqueHeaders(table.first);
    final rows = table.skip(1).where((r) => r.any((v) => v.toString().trim().isNotEmpty))
        .map((r) => List<dynamic>.from(r)).toList();
    if (headers.isEmpty) throw const FormatException('No column headers found.');
    return ParsedSpreadsheet(headers, rows);
  }

  static ParsedSpreadsheet _parseExcel(List<int> bytes) {
    final book = Excel.decodeBytes(bytes);
    if (book.tables.isEmpty) throw const FormatException('No worksheet found.');
    final sheet = book.tables.values.first;
    if (sheet.rows.isEmpty) throw const FormatException('The worksheet is empty.');
    final rawHeaders = sheet.rows.first.map((cell) => cell?.value?.toString() ?? '').toList();
    final headers = _uniqueHeaders(rawHeaders);
    final rows = <List<dynamic>>[];
    for (final row in sheet.rows.skip(1)) {
      final values = row.map((cell) => cell?.value?.toString() ?? '').toList();
      if (values.any((v) => v.trim().isNotEmpty)) rows.add(values);
    }
    if (headers.isEmpty) throw const FormatException('No column headers found.');
    return ParsedSpreadsheet(headers, rows);
  }

  static List<String> _uniqueHeaders(List<dynamic> values) {
    final result = <String>[];
    final used = <String>{};
    for (var i = 0; i < values.length; i++) {
      var name = values[i].toString().trim();
      if (name.isEmpty) name = 'Column ${i + 1}';
      var unique = name;
      var suffix = 2;
      while (used.contains(unique)) {
        unique = '$name ($suffix)';
        suffix++;
      }
      used.add(unique);
      result.add(unique);
    }
    return result;
  }
}
