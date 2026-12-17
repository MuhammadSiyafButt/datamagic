import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:datamagic_lite/data/dataset_repository.dart';
import 'package:datamagic_lite/data/dataset_stats.dart';
import 'package:datamagic_lite/services/report_service.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';
import 'package:datamagic_lite/widgets/primary_button.dart';

/// Report Preview & Download Screen.
///
/// Dikhta hai dataset ki statistics, charts, aur data preview.
/// User PDF generate karke download ya share kar sakta hai.
class ReportScreen extends StatefulWidget {
  final String datasetId;
  final String datasetName;
  final String datasetType;

  const ReportScreen({
    super.key,
    required this.datasetId,
    required this.datasetName,
    required this.datasetType,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final DatasetRepository _repo = DatasetRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _rows = [];
  List<String> _headers = [];
  DatasetStats? _stats;
  bool _isLoading = true;
  bool _isGenerating = false;
  pw.Document? _pdfDocument;

  @override
  void initState() {
    super.initState();
    _loadDataset();
  }

  Future<void> _loadDataset() async {
    try {
      final dataset = await _repo.getDataset(widget.datasetId).timeout(
            const Duration(seconds: 15),
          );
      if (dataset == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dataset not found.'),
            backgroundColor: kErrorColor,
          ),
        );
        return;
      }

      _headers = dataset.headers;
      final rowsRef = _firestore.collection('datasets').doc(widget.datasetId).collection('rows');
      QuerySnapshot<Map<String, dynamic>> snapshot;
      try {
        snapshot = await rowsRef.orderBy('position').get().timeout(const Duration(seconds: 15));
      } catch (_) {
        snapshot = await rowsRef.get().timeout(const Duration(seconds: 15));
      }
      _rows = snapshot.docs.map((doc) {
        final data = doc.data();
        return <String, dynamic>{
          ...Map<String, dynamic>.from(data['values'] ?? {}),
          '_position': (data['position'] as num?)?.toInt() ?? 0,
        };
      }).toList()
        ..sort((a, b) => ((a['_position'] as int?) ?? 0).compareTo((b['_position'] as int?) ?? 0));

      _stats = DatasetStatsService.compute(_headers, _rows);

      if (!mounted) return;
      setState(() => _isLoading = false);
    } on TimeoutException {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data load timed out. Internet/rules check karein.'),
          backgroundColor: kErrorColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Data load nahi ho saka: $e'),
          backgroundColor: kErrorColor,
        ),
      );
    }
  }

  Future<void> _generatePDF() async {
    if (_stats == null) return;
    setState(() => _isGenerating = true);

    try {
      final pdf = await ReportService.generateReport(
        datasetName: widget.datasetName,
        datasetType: widget.datasetType,
        rowCount: _rows.length,
        headers: _headers,
        rows: _rows,
        stats: _stats!,
      );

      if (!mounted) return;
      setState(() {
        _pdfDocument = pdf;
        _isGenerating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF report generate ho gaya hai!'),
          backgroundColor: kPrimaryColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF generate nahi ho saka: $e'),
          backgroundColor: kErrorColor,
        ),
      );
    }
  }

  Future<void> _downloadPDF() async {
    if (_pdfDocument == null) return;

    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/DataMagic_Report_${widget.datasetName}.pdf');
      await file.writeAsBytes(await _pdfDocument!.save());

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF save ho gaya: ${file.path}'),
          backgroundColor: kPrimaryColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download fail: $e'),
          backgroundColor: kErrorColor,
        ),
      );
    }
  }

  Future<void> _sharePDF() async {
    if (_pdfDocument == null) return;

    try {
      final bytes = await _pdfDocument!.save();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/DataMagic_Report_${widget.datasetName}.pdf');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'DataMagic Lite Report - ${widget.datasetName}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Share fail: $e'),
          backgroundColor: kErrorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_stats == null) {
      return Scaffold(
        appBar: const CustomAppBar(title: 'Report'),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: kErrorColor, size: 48),
              const SizedBox(height: 12),
              Text(
                'Data not available.',
                style: kTitleStyle,
              ),
              const SizedBox(height: 8),
              PrimaryButton(
                text: 'Back',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Report — ${widget.datasetName}',
        showBack: true,
        actions: [
          if (_pdfDocument != null)
            IconButton(
              icon: const Icon(Icons.share_rounded),
              tooltip: 'Share PDF',
              onPressed: _isGenerating ? null : _sharePDF,
            ),
        ],
      ),
      body: Column(
        children: [
          // Header stats
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(gradient: kInkGradient),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.datasetName,
                  style: kHeadingStyle.copyWith(color: Colors.white, fontSize: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_rows.length} records  •  ${_headers.length} columns  •  Type: ${widget.datasetType.toUpperCase()}',
                  style: kCaptionStyle.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Generate / action buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    text: _pdfDocument == null
                        ? 'Generate PDF Report'
                        : 'Regenerate PDF',
                    icon: Icons.picture_as_pdf_rounded,
                    loading: _isGenerating,
                    onPressed: _isGenerating ? null : _generatePDF,
                  ),
                ),
                const SizedBox(width: 10),
                if (_pdfDocument != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Download'),
                      onPressed: _downloadPDF,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kPrimaryColor,
                        side: BorderSide(color: kPrimaryColor),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Preview using printing package
          Expanded(
            child: _pdfDocument == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 64,
                          color: kTextSecondaryColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Generate karne ke liye upar button dabayein.',
                          style: kCaptionStyle,
                        ),
                      ],
                    ),
                  )
                : PdfPreview(
                    build: (format) => _pdfDocument!.save(),
                    initialPageFormat: PdfPageFormat.a4,
                    allowPrinting: true,
                    allowSharing: true,
                    pdfFileName: 'DataMagic_Report_${widget.datasetName}.pdf',
                  ),
          ),
        ],
      ),
    );
  }
}
