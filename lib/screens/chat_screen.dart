import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:datamagic_lite/data/dataset_repository.dart';
import 'package:datamagic_lite/data/dataset_stats.dart';
import 'package:datamagic_lite/data/gemini_service.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';

/// File-based Chatbot (RAG-style).
///
/// Jab user kisi dataset ka dashboard kholta hai, toh chat screen usi
/// dataset ke data par sawal jawab karti hai. Dummy/canned answers ki
/// jagah ab real data se calculate kiye gaye jawab milte hain.
class ChatScreen extends StatefulWidget {
  final String? datasetId;
  final String datasetName;

  const ChatScreen({super.key, this.datasetId, this.datasetName = 'Dataset'});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;

  // Dataset data loaded from Firestore
  List<Map<String, dynamic>> _rows = [];
  List<String> _headers = [];
  DatasetStats? _stats;
  bool _isLoading = true;
  String? _loadError;

  final DatasetRepository _repo = DatasetRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GeminiService _gemini = GeminiService();
  final List<Map<String, String>> _history = [];

  CollectionReference<Map<String, dynamic>> get _datasetsCollection =>
      _firestore.collection('datasets');

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadDataset();
    _addBotMessage(
      'Assalam-o-Alaikum! Main aapke dataset ka AI assistant hoon. '
      'Aap is file ke baare mein koi bhi sawal pooch sakte hain — summary, trends, comparison, highest/lowest, missing values, ya kisi specific record ke baare mein.',
    );
  }

  Future<void> _loadDataset() async {
    if (widget.datasetId == null || _uid == null) {
      setState(() {
        _isLoading = false;
        _loadError = 'Dataset not available. Please log in and try again.';
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Load dataset metadata with timeout
      final dataset = await _repo.getDataset(widget.datasetId!).timeout(
        const Duration(seconds: 15),
      );
      if (dataset == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _loadError = 'Dataset not found.';
        });
        return;
      }

      _headers = dataset.headers;

      // Load rows using direct get() instead of stream for reliability
      final rowsRef =
          _datasetsCollection.doc(widget.datasetId!).collection('rows');
      QuerySnapshot<Map<String, dynamic>> snapshot;
      try {
        snapshot = await rowsRef.orderBy('position').get().timeout(
              const Duration(seconds: 15),
            );
      } catch (_) {
        // Fallback if orderBy/index fails
        snapshot = await rowsRef.get().timeout(
              const Duration(seconds: 15),
            );
      }
      _rows = snapshot.docs.map((doc) {
        final data = doc.data();
        return <String, dynamic>{
          ...Map<String, dynamic>.from(data['values'] ?? {}),
          '_position': (data['position'] as num?)?.toInt() ?? 0,
        };
      }).toList()
        ..sort((a, b) =>
            ((a['_position'] as int?) ?? 0).compareTo((b['_position'] as int?) ?? 0));

      // Compute stats
      _stats = DatasetStatsService.compute(_headers, _rows);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Data load timed out. Please check your internet connection and try again.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load data: $e';
      });
    }
  }

  bool _isUrduText(String text) {
    return text.codeUnits.any((codeUnit) => codeUnit >= 0x0600 && codeUnit <= 0x06FF);
  }

  void _addBotMessage(String text) {
    setState(() {
      _messages.add(
        _ChatMessage(
          text: text,
          isUser: false,
          isUrdu: _isUrduText(text),
          time: DateTime.now(),
        ),
      );
    });
    _scrollToBottom();
  }

  void _addUserMessage(String text) {
    setState(() {
      _messages.add(
        _ChatMessage(
          text: text,
          isUser: true,
          isUrdu: _isUrduText(text),
          time: DateTime.now(),
        ),
      );
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  /// Simple RAG-style answer engine based on uploaded data.
  String _generateAnswer(String question) {
    final q = question.trim().toLowerCase();
    final urdu = _isUrduText(question);

    if (_stats == null || _rows.isEmpty) {
      return urdu
          ? 'Abhi data available nahi hai. Thora ruko aur dobara koshish karein.'
          : 'No data available yet. Please wait and try again.';
    }

    String t(String en, String ur) => urdu ? ur : en;

    String? findColumn() {
      final sorted = [..._headers]..sort((a, b) => b.length.compareTo(a.length));
      for (final h in sorted) {
        final hl = h.toLowerCase().trim();
        if (hl.isEmpty) continue;
        if (q.contains(hl)) return h;
        final hn = hl.replaceAll('_', ' ').replaceAll('-', ' ');
        if (hn != hl && q.contains(hn)) return h;
      }
      return null;
    }

    ColumnStat? statFor(String name) {
      for (final c in _stats!.columns) {
        if (c.name.toLowerCase() == name.toLowerCase()) return c;
      }
      return null;
    }

    double? toNum(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      final s = v.toString().trim().replaceAll(',', '');
      if (s.isEmpty) return null;
      return double.tryParse(s);
    }

    String fmtNum(double n) {
      if (n == n.roundToDouble()) return n.toInt().toString();
      return n.toStringAsFixed(2);
    }

    String rowSummary(Map<String, dynamic> row, {List<String>? cols, int maxCols = 6}) {
      final use = cols ?? _headers.take(maxCols).toList();
      final parts = <String>[];
      for (final h in use) {
        if (!row.containsKey(h)) continue;
        final v = row[h];
        if (v == null) continue;
        final s = v.toString().trim();
        if (s.isEmpty) continue;
        parts.add('$h: $s');
      }
      return parts.join(', ');
    }

    List<Map<String, dynamic>> rowsMatching(String column, String value) {
      final v = value.toLowerCase().trim();
      return _rows.where((r) {
        final cell = (r[column] ?? '').toString().toLowerCase().trim();
        return cell == v || cell.contains(v) || v.contains(cell);
      }).toList();
    }

    String? findMentionedValue() {
      final quote = RegExp("\"([^\"]+)\"|'([^']+)'").firstMatch(question);
      if (quote != null) return (quote.group(1) ?? quote.group(2))?.trim();
      String? best;
      for (final row in _rows.take(200)) {
        for (final h in _headers) {
          final cell = (row[h] ?? '').toString().trim();
          if (cell.isEmpty) continue;
          final cl = cell.toLowerCase();
          if (cl.length < 2) continue;
          // skip pure numbers that are too common/small unless long
          if (q.contains(cl)) {
            if (best == null || cl.length > best.toLowerCase().length) best = cell;
          }
        }
      }
      return best;
    }

    if (RegExp(r'\b(hello|hi|hey|salam|assalam|aoa|namaste)\b').hasMatch(q)) {
      return t(
        'Hello! I can answer questions about this dataset. Ask anything like totals, highest/lowest, filters, counts, or details for a specific value.',
        'Assalam-o-Alaikum! Main is dataset ke baare mein kuch bhi bata sakta hoon. Aap total, sab se zyada/kam, filter, count, ya kisi specific value ke baare mein pooch sakte hain.',
      );
    }

    if (q.contains('help') || q.contains('kya kar') || q.contains('what can you') || q.contains('madad')) {
      return t(
        'You can ask things like:\n- How many rows/columns?\n- Show columns\n- Highest/lowest <column>\n- Average/sum of <column>\n- How many records where <column> is <value>?\n- Show details for <value>\n- Top categories in <column>\n- Summary of the data',
        'Aap aise sawal pooch sakte hain:\n- Total rows/columns kitne hain?\n- Columns ke naam batao\n- <column> ka sab se zyada/kam kya hai?\n- <column> ka average/sum kya hai?\n- <column> me <value> kitni dafa hai?\n- <value> ki details dikhao\n- <column> ki top categories\n- Data ka summary',
      );
    }

    final col = findColumn();
    final colStat = col == null ? null : statFor(col);

    if (q.contains('summary') || q.contains('overview') || q.contains('khulasa') || q.contains('data kya') || q.contains('dataset') && q.contains('about')) {
      final numeric = _stats!.numericColumns.map((c) => c.name).take(6).join(', ');
      final cats = _stats!.categoricalColumns.map((c) => c.name).take(6).join(', ');
      return t(
        'Dataset summary:\n- Rows: ${_stats!.totalRecords}\n- Columns (${_stats!.totalColumns}): ${_headers.join(', ')}\n- Numeric: ${numeric.isEmpty ? 'None' : numeric}\n- Categorical: ${cats.isEmpty ? 'None' : cats}\nAsk me anything specific about any column or value.',
        'Dataset ka khulasa:\n- Rows: ${_stats!.totalRecords}\n- Columns (${_stats!.totalColumns}): ${_headers.join(', ')}\n- Numeric: ${numeric.isEmpty ? 'Koi nahi' : numeric}\n- Categorical: ${cats.isEmpty ? 'Koi nahi' : cats}\nAap kisi bhi column ya value ke baare mein specific sawal pooch sakte hain.',
      );
    }

    if ((q.contains('column') || q.contains('header') || q.contains('field')) &&
        (q.contains('name') || q.contains('list') || q.contains('kaun') || q.contains('kon') || q.contains('kya') || q.contains('show') || q.contains('batao') || q.contains('all'))) {
      return t(
        'Columns (${_stats!.totalColumns}): ${_headers.join(', ')}.',
        'Columns (${_stats!.totalColumns}): ${_headers.join(', ')}.',
      );
    }

    if ((q.contains('row') || q.contains('record') || q.contains('entry') || q.contains('entries')) &&
        (q.contains('total') || q.contains('how many') || q.contains('kitne') || q.contains('kitni') || q.contains('count') || q.contains('number'))) {
      return t(
        'This dataset has ${_stats!.totalRecords} rows/records.',
        'Is dataset me total ${_stats!.totalRecords} rows/records hain.',
      );
    }

    if (q.contains('how many') || q.contains('kitne') || q.contains('kitni') || q.contains('count')) {
      final val = findMentionedValue();
      if (col != null && val != null) {
        final matches = rowsMatching(col, val);
        return t(
          'Found ${matches.length} record(s) where "$col" matches "$val".',
          '"$col" me "$val" ke ${matches.length} record(s) mile.',
        );
      }
      if (val != null) {
        final count = _rows.where((r) => _headers.any((h) => (r[h] ?? '').toString().toLowerCase().contains(val.toLowerCase()))).length;
        return t('Found $count record(s) containing "$val".', '"$val" wale $count record(s) mile.');
      }
      if (q.contains('column') || q.contains('field') || q.contains('header')) {
        return t('This dataset has ${_stats!.totalColumns} columns: ${_headers.join(', ')}.',
                 'Is dataset me ${_stats!.totalColumns} columns hain: ${_headers.join(', ')}.');
      }
      if (col != null && colStat != null && !colStat.isNumeric) {
        return t(
          'Column "$col" has ${colStat.categoryCounts.length} unique values across ${colStat.valueCount} non-empty records.',
          'Column "$col" me ${colStat.categoryCounts.length} unique values hain (${colStat.valueCount} non-empty records).',
        );
      }
      if (q.contains('row') || q.contains('record') || q.contains('entry') || q.contains('data')) {
        return t('This dataset has ${_stats!.totalRecords} rows/records.',
                 'Is dataset me ${_stats!.totalRecords} rows/records hain.');
      }
      return t(
        'This dataset has ${_stats!.totalRecords} rows and ${_stats!.totalColumns} columns.',
        'Is dataset me ${_stats!.totalRecords} rows aur ${_stats!.totalColumns} columns hain.',
      );
    }

    if (q.contains('max') || q.contains('highest') || q.contains('largest') || q.contains('top') || q.contains('sab se zyada') || q.contains('sabse zyada') || q.contains('zyada')) {
      if (col != null && colStat != null) {
        if (colStat.isNumeric) {
          Map<String, dynamic>? bestRow;
          double? bestVal;
          for (final r in _rows) {
            final n = toNum(r[col]);
            if (n == null) continue;
            if (bestVal == null || n > bestVal) { bestVal = n; bestRow = r; }
          }
          if (bestRow != null && bestVal != null) {
            return t(
              'Highest "$col" is ${fmtNum(bestVal)}.\nRecord: ${rowSummary(bestRow)}',
              '"$col" ki sab se zyada value ${fmtNum(bestVal)} hai.\nRecord: ${rowSummary(bestRow)}',
            );
          }
        } else {
          final top = colStat.categoryCounts.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
          if (top.isNotEmpty) {
            final lines = top.take(8).map((e) => '${e.key}: ${e.value}').join('\n');
            return t('Top values in "$col":\n$lines', '"$col" ki top values:\n$lines');
          }
        }
      }
      final numCols = _stats!.numericColumns;
      if (numCols.isNotEmpty) {
        final c = numCols.first;
        return t('Highest "${c.name}" is ${fmtNum(c.max ?? 0)}. Ask "highest <column name>" for another column.',
                 '"${c.name}" ki sab se zyada value ${fmtNum(c.max ?? 0)} hai. Kisi aur column ke liye "highest <column>" likhein.');
      }
    }

    if (q.contains('min') || q.contains('lowest') || q.contains('smallest') || q.contains('sab se kam') || q.contains('sabse kam') || q.contains('minimum')) {
      if (col != null && colStat != null && colStat.isNumeric) {
        Map<String, dynamic>? bestRow;
        double? bestVal;
        for (final r in _rows) {
          final n = toNum(r[col]);
          if (n == null) continue;
          if (bestVal == null || n < bestVal) { bestVal = n; bestRow = r; }
        }
        if (bestRow != null && bestVal != null) {
          return t(
            'Lowest "$col" is ${fmtNum(bestVal)}.\nRecord: ${rowSummary(bestRow)}',
            '"$col" ki sab se kam value ${fmtNum(bestVal)} hai.\nRecord: ${rowSummary(bestRow)}',
          );
        }
      }
      if (col != null && colStat != null && !colStat.isNumeric) {
        return t('"$col" is not numeric.', '"$col" numeric nahi hai.');
      }
    }

    if (q.contains('missing') || q.contains('null') || q.contains('khali') || q.contains('empty')) {
      final miss = _stats!.missingValues;
      final byCol = _stats!.columns.where((c)=>c.missingCount>0).map((c)=>'${c.name}: ${c.missingCount}').join(', ');
      return t(
        'Total missing values: $miss.${byCol.isNotEmpty ? '\nBy column: $byCol' : '\nNo missing values found in columns.'}',
        'Total missing values: $miss.${byCol.isNotEmpty ? '\nColumn wise: $byCol' : '\nKoi missing value nahi mili.'}',
      );
    }

    if (q.contains('duplicate') || q.contains('dupli')) {
      return t('Duplicate rows: ${_stats!.duplicateRows}.', 'Duplicate rows: ${_stats!.duplicateRows} hain.');
    }

    if (q.contains('outlier') || q.contains('unusual')) {
      final outs = _stats!.numericColumns.where((c)=>c.outliers.isNotEmpty).map((c)=>'${c.name}: ${c.outliers.length} outlier(s)').join('\n');
      return t(outs.isEmpty ? 'No outliers detected (IQR method).' : 'Outliers (IQR method):\n$outs',
               outs.isEmpty ? 'Koi outlier nahi mila (IQR method).' : 'Outliers (IQR method):\n$outs');
    }

    if (q.contains('correlation') || q.contains('relationship') || q.contains('relate')) {
      final nums = _stats!.numericColumns.map((c)=>c.name).toList();
      if (nums.length < 2) return t('Need at least 2 numeric columns for correlation.', 'Correlation ke liye kam az kam 2 numeric columns chahiye.');
      final lines = <String>[];
      for (var i=0;i<nums.length && lines.length<6;i++){
        for (var j=i+1;j<nums.length && lines.length<6;j++){
          final r = DatasetStatsService.correlation(rows:_rows,xColumn:nums[i],yColumn:nums[j]);
          if (r!=null) lines.add('${nums[i]} vs ${nums[j]}: ${r.toStringAsFixed(3)}');
        }
      }
      return t(lines.isEmpty ? 'Could not compute correlations.' : 'Correlations (Pearson):\n${lines.join('\n')}',
               lines.isEmpty ? 'Correlation compute nahi ho saki.' : 'Correlations (Pearson):\n${lines.join('\n')}');
    }

    if (q.contains('median')) {
      if (col != null && colStat != null && colStat.isNumeric) {
        return t('Median of "$col" is ${fmtNum(colStat.median ?? 0)}.', '"$col" ka median ${fmtNum(colStat.median ?? 0)} hai.');
      }
      final numeric = _stats!.numericColumns;
      if (numeric.isEmpty) return t('No numeric columns found.', 'Koi numeric column nahi mila.');
      final lines = numeric.take(8).map((c) => '${c.name}: median ${fmtNum(c.median ?? 0)}').join('\n');
      return t('Medians:\n$lines', 'Medians:\n$lines');
    }

    if (q.contains('average') || q.contains('mean') || q.contains('avg') || q.contains('ausat') || q.contains('ausatan')) {
      if (col != null && colStat != null) {
        if (colStat.isNumeric) {
          return t('Average of "$col" is ${fmtNum(colStat.average ?? 0)} (min ${fmtNum(colStat.min ?? 0)}, max ${fmtNum(colStat.max ?? 0)}).',
                   '"$col" ka average ${fmtNum(colStat.average ?? 0)} hai (min ${fmtNum(colStat.min ?? 0)}, max ${fmtNum(colStat.max ?? 0)}).');
        }
        return t('"$col" is not numeric, so average cannot be calculated.', '"$col" numeric nahi hai, average nahi nikal sakta.');
      }
      final numeric = _stats!.numericColumns;
      if (numeric.isEmpty) return t('No numeric columns found.', 'Koi numeric column nahi mila.');
      final lines = numeric.take(8).map((c) => '${c.name}: avg ${fmtNum(c.average ?? 0)}').join('\n');
      return t('Averages:\n$lines', 'Averages:\n$lines');
    }

    if (q.contains('sum') || q.contains('total') || q.contains('jama') || q.contains('kul')) {
      if (col != null && colStat != null) {
        if (colStat.isNumeric) {
          return t('Sum of "$col" is ${fmtNum(colStat.sum ?? 0)}.', '"$col" ka total/sum ${fmtNum(colStat.sum ?? 0)} hai.');
        }
        return t('"$col" is not numeric.', '"$col" numeric nahi hai.');
      }
      return t('Total rows: ${_stats!.totalRecords}, Total columns: ${_stats!.totalColumns}.', 'Total rows: ${_stats!.totalRecords}, Total columns: ${_stats!.totalColumns}.');
    }

    if (q.contains('show') || q.contains('list') || q.contains('dikhao') || q.contains('batao') || q.contains('find') || q.contains('search') || q.contains('details') || q.contains('kis') || q.contains('kon') || q.contains('who') || q.contains('which') || q.contains('kahan')) {
      final val = findMentionedValue();
      if (val != null) {
        final matches = _rows.where((r) => _headers.any((h) => (r[h] ?? '').toString().toLowerCase().contains(val.toLowerCase()))).toList();
        if (matches.isEmpty) return t('No record found for "$val".', '"$val" ke liye koi record nahi mila.');
        final preview = matches.take(5).map((r) => '- ${rowSummary(r)}').join('\n');
        return t('Found ${matches.length} record(s) for "$val":\n$preview', '"$val" ke liye ${matches.length} record(s) mile:\n$preview');
      }
      if (col != null && colStat != null) {
        if (colStat.isNumeric) {
          return t(
            '"$col" stats: min ${fmtNum(colStat.min ?? 0)}, max ${fmtNum(colStat.max ?? 0)}, avg ${fmtNum(colStat.average ?? 0)}, sum ${fmtNum(colStat.sum ?? 0)}.',
            '"$col" stats: min ${fmtNum(colStat.min ?? 0)}, max ${fmtNum(colStat.max ?? 0)}, avg ${fmtNum(colStat.average ?? 0)}, sum ${fmtNum(colStat.sum ?? 0)}.',
          );
        }
        final top = colStat.categoryCounts.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
        final lines = top.take(10).map((e) => '${e.key}: ${e.value}').join('\n');
        return t('"$col" values:\n$lines', '"$col" ki values:\n$lines');
      }
      final preview = _rows.take(3).map((r) => '- ${rowSummary(r, maxCols: 5)}').join('\n');
      return t('Sample records:\n$preview', 'Sample records:\n$preview');
    }

    if (col != null && colStat != null) {
      if (colStat.isNumeric) {
        return t(
          '"$col" (numeric): count ${colStat.valueCount}, min ${fmtNum(colStat.min ?? 0)}, max ${fmtNum(colStat.max ?? 0)}, avg ${fmtNum(colStat.average ?? 0)}, sum ${fmtNum(colStat.sum ?? 0)}.',
          '"$col" (numeric): count ${colStat.valueCount}, min ${fmtNum(colStat.min ?? 0)}, max ${fmtNum(colStat.max ?? 0)}, avg ${fmtNum(colStat.average ?? 0)}, sum ${fmtNum(colStat.sum ?? 0)}.',
        );
      }
      final top = colStat.categoryCounts.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
      final lines = top.take(10).map((e) => '${e.key}: ${e.value}').join('\n');
      return t('"$col" (categorical): ${colStat.valueCount} values, ${colStat.categoryCounts.length} unique.\nTop values:\n$lines',
               '"$col" (categorical): ${colStat.valueCount} values, ${colStat.categoryCounts.length} unique.\nTop values:\n$lines');
    }

    final val = findMentionedValue();
    if (val != null) {
      final matches = _rows.where((r) => _headers.any((h) => (r[h] ?? '').toString().toLowerCase().contains(val.toLowerCase()))).toList();
      if (matches.isNotEmpty) {
        final preview = matches.take(5).map((r) => '- ${rowSummary(r)}').join('\n');
        return t('Found ${matches.length} record(s) matching "$val":\n$preview',
                 '"$val" se match hone wale ${matches.length} record(s):\n$preview');
      }
    }

    // Smart fallback: answer based on actual data context
    final numericNames = _stats!.numericColumns.map((c) => c.name).take(6).join(', ');
    final catNames = _stats!.categoricalColumns.map((c) => c.name).take(6).join(', ');
    final sample = _rows.isNotEmpty ? rowSummary(_rows.first, maxCols: 5) : '';
    return t(
      'I can answer from this file\'s data (no internet/AI model needed).\nRows: ${_stats!.totalRecords}, Columns: ${_headers.join(', ')}\nNumeric: ${numericNames.isEmpty ? 'none' : numericNames}\nCategorical: ${catNames.isEmpty ? 'none' : catNames}\nSample row: $sample\n\nAsk by mentioning a column name or value, e.g. "highest ${_stats!.numericColumns.isNotEmpty ? _stats!.numericColumns.first.name : 'column'}", "how many <value>", or "show details for <value>".',
      'Main is file ke actual data se jawab deta hoon (koi external AI key nahi chahiye).\nRows: ${_stats!.totalRecords}, Columns: ${_headers.join(', ')}\nNumeric: ${numericNames.isEmpty ? 'koi nahi' : numericNames}\nCategorical: ${catNames.isEmpty ? 'koi nahi' : catNames}\nSample row: $sample\n\nAap column ka naam ya koi value likh kar pooch sakte hain, misal: "highest ${_stats!.numericColumns.isNotEmpty ? _stats!.numericColumns.first.name : 'column'}", "kitne <value>", ya "<value> ki details".',
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isTyping) return;

    _addUserMessage(text);
    _messageController.clear();
    setState(() => _isTyping = true);
    _scrollToBottom();

    String answer;
    try {
      // Try Gemini first (uses computed summary, not raw full dump)
      String? geminiAnswer;
      if (_gemini.isConfigured && _stats != null) {
        final summary = DatasetStatsService.buildPromptSummary(
          datasetName: widget.datasetName,
          headers: _headers,
          rows: _rows,
          stats: _stats!,
        );
        geminiAnswer = await _gemini.ask(
          question: text,
          datasetSummary: summary,
          history: _history,
        );
      }
      answer = geminiAnswer ?? _generateAnswer(text);
    } catch (_) {
      answer = _generateAnswer(text);
    }

    if (!mounted) return;
    setState(() {
      _messages.add(
        _ChatMessage(
          text: answer,
          isUser: false,
          isUrdu: _isUrduText(answer),
          time: DateTime.now(),
        ),
      );
      _isTyping = false;
    });
    _history.add({'role': 'user', 'text': text});
    _history.add({'role': 'model', 'text': answer});
    if (_history.length > 20) {
      _history.removeRange(0, _history.length - 20);
    }
    _scrollToBottom();
  }

  void _startNewChat() {
    setState(() {
      _messages.clear();
      _history.clear();
      _isTyping = false;
    });
    _addBotMessage('New chat started. Ask anything about this dataset. / Nayi chat shuru ho gayi, dataset ke baare mein kuch bhi poochein.');
  }

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Widget _buildMessage(_ChatMessage msg) {
    final bubble = Directionality(
      textDirection: msg.isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          gradient: msg.isUser ? kPrimaryGradient : null,
          color: msg.isUser ? null : Colors.white,
          border: msg.isUser ? null : Border.all(color: kBorderColor),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(msg.isUser ? 20 : 5),
            bottomRight: Radius.circular(msg.isUser ? 5 : 20),
          ),
        ),
        child: Text(
          msg.text,
          style: kBodyStyle.copyWith(
            color: msg.isUser ? Colors.white : kTextPrimaryColor,
          ),
        ),
      ),
    );

    final time = Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Text(
        _formatTime(msg.time),
        style: kLabelStyle.copyWith(fontSize: 10.5),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!msg.isUser) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: kPrimaryColor,
              child: const Icon(Icons.auto_awesome_rounded, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
          ],
          Column(
            crossAxisAlignment: msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [bubble, time],
          ),
          if (msg.isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 14,
              backgroundColor: kTextSecondaryColor,
              child: const Icon(Icons.person_rounded, size: 16, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTyping() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 14,
            backgroundColor: kPrimaryColor,
            child: Icon(Icons.auto_awesome_rounded, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: kBorderColor),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(5),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }

  Widget _buildIntro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 30,
              backgroundColor: kPrimaryColor,
              child: Icon(Icons.auto_awesome_rounded, size: 34, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(
              'Ask about your data',
              style: kHeadingStyle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Ask questions about "${widget.datasetName}" in English or Urdu.',
              style: kCaptionStyle,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: const CustomAppBar(title: 'AI Chat'),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: const CustomAppBar(title: 'AI Chat'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: kErrorColor, size: 48),
                const SizedBox(height: 12),
                Text(
                  _loadError!,
                  style: kCaptionStyle,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: CustomAppBar(
        title: 'AI Chat — ${widget.datasetName}',
        showBack: true,
        actions: [
          IconButton(
            tooltip: 'New chat',
            onPressed: _startNewChat,
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: kPrimaryLight,
            child: Text(
              _gemini.isConfigured
                  ? 'AI mode: Gemini (with local data-summary fallback)'
                  : 'AI mode: Local data analysis (set GEMINI_API_KEY via --dart-define to enable Gemini)',
              style: kCaptionStyle.copyWith(fontSize: 11, color: kPrimaryColor),
            ),
          ),
          Expanded(
            child: _messages.isEmpty && !_isTyping
                ? _buildIntro()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    itemCount: _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isTyping && index == _messages.length) {
                        return _buildTyping();
                      }
                      return _buildMessage(_messages[index]);
                    },
                  ),
          ),
          // Input bar
          Container(
            decoration: const BoxDecoration(color: kBackgroundColor),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: kBodyStyle,
                        cursorColor: kPrimaryColor,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Ask a question about your data...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(26),
                            borderSide: const BorderSide(color: kBorderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(26),
                            borderSide: const BorderSide(color: kBorderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(26),
                            borderSide: const BorderSide(color: kPrimaryColor, width: 1.6),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: Colors.transparent,
                      child: Ink(
                        width: 50,
                        height: 50,
                        decoration: const BoxDecoration(
                          gradient: kPrimaryGradient,
                          shape: BoxShape.circle,
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _isTyping ? null : _sendMessage,
                          child: const Icon(
                            Icons.arrow_upward_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three dots that pulse while bot "types".
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = (_controller.value - i * 0.18) % 1.0;
            final strength = math.sin(t * math.pi);
            return Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.25 + 0.75 * strength),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

/// A single chat message.
class _ChatMessage {
  final String text;
  final bool isUser;
  final bool isUrdu;
  final DateTime time;

  _ChatMessage({
    required this.text,
    required this.isUser,
    required this.isUrdu,
    required this.time,
  });
}
