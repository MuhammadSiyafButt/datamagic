import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/dummy_data.dart';
import 'package:datamagic_lite/data/dataset_repository.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';

/// Raw data table screen showing dummy dataset rows with pagination.
///
/// Displays 50 rows x 5 columns of hardcoded dummy data in a scrollable
/// [DataTable]. Shows 10 rows per page with previous / next buttons.
class DataTableScreen extends StatefulWidget {
  final String? datasetId;
  const DataTableScreen({super.key, this.datasetId});

  @override
  State<DataTableScreen> createState() => _DataTableScreenState();
}

class _DataTableScreenState extends State<DataTableScreen> {
  static const int rowsPerPage = 10;
  int _currentPage = 0;

  int get _totalPages {
    return (DummyData.tableRows.length / rowsPerPage).ceil();
  }

  int get _startIndex => _currentPage * rowsPerPage;

  int get _endIndex =>
      (_startIndex + rowsPerPage).clamp(0, DummyData.tableRows.length);

  List<List<String>> get _currentPageRows {
    return DummyData.tableRows.sublist(_startIndex, _endIndex);
  }

  void _previousPage() {
    if (_currentPage > 0) {
      setState(() {
        _currentPage--;
      });
    }
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      setState(() {
        _currentPage++;
      });
    }
  }

  Color _productColor(String product) {
    switch (product) {
      case 'Laptop Pro':
        return kPrimaryColor;
      case 'Smartphone X':
        return kSkyColor;
      case 'Wireless Headphones':
        return kAccentColor;
      case 'Smart Watch':
        return kAmberColor;
      default:
        return kCoralColor;
    }
  }

  Widget _buildCell(int column, String value) {
    switch (column) {
      case 0: // Order ID
        return Text(
          value,
          style: kBodyStyle.copyWith(
            fontWeight: FontWeight.w600,
            color: kPrimaryColor,
          ),
        );
      case 2: // Product
        final color = _productColor(value);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontFamily: kFontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        );
      case 3: // Amount
        return Text(
          value,
          style: kBodyStyle.copyWith(fontWeight: FontWeight.w700),
        );
      case 4: // Date
        return Text(
          value,
          style: kBodyStyle.copyWith(color: kTextSecondaryColor),
        );
      default:
        return Text(value, style: kBodyStyle);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.datasetId != null) {
      return _FirestoreDataTable(datasetId: widget.datasetId!);
    }
    return Scaffold(
      appBar: const CustomAppBar(title: 'Data table'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Row(
              children: [
                _InfoChip(
                  icon: Icons.table_rows_outlined,
                  text: '${DummyData.tableRows.length} rows',
                ),
                const SizedBox(width: 8),
                _InfoChip(
                  icon: Icons.view_column_outlined,
                  text: '${DummyData.tableHeaders.length} columns',
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: Container(
                width: double.infinity,
                decoration: kPanelDecoration,
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: kBorderColor),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        columnSpacing: 28,
                        horizontalMargin: 18,
                        headingRowHeight: 48,
                        dataRowMinHeight: 54,
                        dataRowMaxHeight: 54,
                        dividerThickness: 0.8,
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFFF7F6FD),
                        ),
                        headingTextStyle: kLabelStyle.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: kTextSecondaryColor,
                        ),
                        columns: DummyData.tableHeaders
                            .map((header) => DataColumn(label: Text(header)))
                            .toList(),
                        rows: _currentPageRows.map((row) {
                          return DataRow(
                            cells: [
                              for (var c = 0; c < row.length; c++)
                                DataCell(_buildCell(c, row[c])),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: kBorderColor)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Row(
                  children: [
                    _PageButton(
                      icon: Icons.chevron_left_rounded,
                      onPressed: _currentPage == 0 ? null : _previousPage,
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'Page ${_currentPage + 1} of $_totalPages',
                            style: kBodyStyle.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rows ${_startIndex + 1}-$_endIndex of ${DummyData.tableRows.length}',
                            style: kLabelStyle,
                          ),
                        ],
                      ),
                    ),
                    _PageButton(
                      icon: Icons.chevron_right_rounded,
                      onPressed: _currentPage == _totalPages - 1
                          ? null
                          : _nextPage,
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

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: kPrimaryColor),
          const SizedBox(width: 6),
          Text(
            text,
            style: kLabelStyle.copyWith(
              color: kTextPrimaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PageButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  const _PageButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Material(
      color: enabled ? kPrimaryColor : kBackgroundColor,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: 48,
          height: 44,
          child: Icon(
            icon,
            size: 26,
            color: enabled
                ? Colors.white
                : kTextSecondaryColor.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}


class _FirestoreDataTable extends StatefulWidget {
  final String datasetId;
  const _FirestoreDataTable({required this.datasetId});

  @override
  State<_FirestoreDataTable> createState() => _FirestoreDataTableState();
}

class _FirestoreDataTableState extends State<_FirestoreDataTable> {
  final DatasetRepository _repo = DatasetRepository();

  Future<void> _editRow(List<String> headers, Map<String, dynamic> row,
      int position) async {
    final controllers = <String, TextEditingController>{
      for (final h in headers)
        h: TextEditingController(text: row[h]?.toString() ?? ''),
    };
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(position < 0 ? 'Add row' : 'Edit row'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final h in headers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: controllers[h],
                    decoration: InputDecoration(labelText: h),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              for (final h in headers) h: controllers[h]!.text,
            }),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    for (final c in controllers.values) {
      c.dispose();
    }
    if (result == null) return;
    try {
      if (position < 0) {
        await _repo.addRow(widget.datasetId, result);
      } else {
        await _repo.updateRow(widget.datasetId, position, result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    }
  }

  Future<void> _deleteRow(int position) async {
    try {
      await _repo.deleteRow(widget.datasetId, position);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DatasetRecord?>(
      future: _repo.getDataset(widget.datasetId),
      builder: (context, meta) {
        if (!meta.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final dataset = meta.data;
        if (dataset == null) {
          return const Scaffold(body: Center(child: Text('Dataset not found.')));
        }
        final headers = dataset.headers;
        return Scaffold(
          appBar: const CustomAppBar(title: 'Data table'),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _editRow(headers, {}, -1),
            icon: const Icon(Icons.add),
            label: const Text('Add row'),
          ),
          body: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _repo.watchRows(widget.datasetId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Could not load rows: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data!;
              if (rows.isEmpty) return const Center(child: Text('No rows in this dataset.'));
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    columns: [
                      for (final h in headers) DataColumn(label: Text(h)),
                      const DataColumn(label: Text('Actions')),
                    ],
                    rows: [
                      for (var i = 0; i < rows.length; i++)
                        DataRow(cells: [
                          for (final h in headers)
                            DataCell(Text(rows[i][h]?.toString() ?? '')),
                          DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                              tooltip: 'Edit row',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _editRow(headers, rows[i], rows[i]['_position'] as int? ?? i),
                            ),
                            IconButton(
                              tooltip: 'Delete row',
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _deleteRow(rows[i]['_position'] as int? ?? i),
                            ),
                          ])),
                        ]),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
