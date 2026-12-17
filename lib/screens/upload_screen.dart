import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:datamagic_lite/data/app_state.dart';
import 'package:datamagic_lite/data/dataset_repository.dart';
import 'package:datamagic_lite/data/spreadsheet_parser.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';
import 'package:datamagic_lite/widgets/primary_button.dart';

/// Upload screen - pick a CSV/Excel file (local only, no backend/API).
///
/// Uses file_picker to select .csv/.xlsx/.xls files.
/// Fake loading then navigates to DashboardScreen.
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  PlatformFile? _pickedFile;
  bool _isUploading = false;
  final DatasetRepository _repository = DatasetRepository();

  String? get _uid => AppProvider.of(context).auth.currentUser?.uid;

  Future<void> _pickFile() async {
    if (_isUploading) return;

    final result = await FilePicker.platform.pickFiles(
      allowedExtensions: const ['csv', 'xlsx', 'xls'],
      type: FileType.custom,
      withData: true,
    );

    if (result == null) return;

    setState(() {
      _pickedFile = result.files.first;
    });
  }

  Future<void> _handleUpload() async {
    final file = _pickedFile;
    if (file == null) return;

    setState(() => _isUploading = true);
    try {
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw const FormatException('Could not read the selected file. Please select it again.');
      }
      final parsed = SpreadsheetParser.parse(file.name, bytes);
      if (parsed.rows.isEmpty) {
        throw const FormatException(
          'File mein sirf headers hain, koi data rows nahi hain. '
          'Please upload a CSV/Excel file jisme asli data ho (headers ke neeche rows hon).',
        );
      }
      final ownerId = _uid;
      if (ownerId == null) {
        throw const FormatException('No signed-in user. Please log in again.');
      }
      await _repository.createDataset(
        ownerId: ownerId,
        name: file.name,
        type: file.extension?.toLowerCase() ?? '',
        headers: parsed.headers,
        rows: parsed.rows,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${parsed.rows.length} rows saved to Firestore.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  String _formatSize(int? bytes) {
    if (bytes == null) return '-';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final file = _pickedFile;

    return Scaffold(
      appBar: const CustomAppBar(title: 'Upload file'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: file == null
                  ? _DropZone(key: const ValueKey('zone'), onTap: _pickFile)
                  : _FilePanel(
                      key: const ValueKey('file'),
                      name: file.name,
                      extension: file.extension ?? '',
                      size: _formatSize(file.size),
                      uploading: _isUploading,
                      onRemove: () => setState(() => _pickedFile = null),
                      onChange: _pickFile,
                    ),
            ),
            const SizedBox(height: kSpacingLarge),
            PrimaryButton(
              text: _isUploading
                  ? 'Building dashboard'
                  : 'Upload and build dashboard',
              icon: Icons.auto_graph_rounded,
              loading: _isUploading,
              onPressed: file == null ? null : _handleUpload,
            ),
            const SizedBox(height: 32),
            const Text('What you get', style: kTitleStyle),
            const SizedBox(height: 14),
            const _Benefit(
              icon: Icons.insert_chart_outlined_rounded,
              color: kPrimaryColor,
              title: 'Charts built for you',
              text: 'Bar, line, donut and scatter charts from your columns.',
            ),
            const SizedBox(height: 12),
            const _Benefit(
              icon: Icons.chat_bubble_outline_rounded,
              color: kAccentColor,
              title: 'Ask in English or Urdu',
              text: 'Type a question and get an answer about your data.',
            ),
            const SizedBox(height: 12),
            const _Benefit(
              icon: Icons.ios_share_rounded,
              color: kSkyColor,
              title: 'Export and share',
              text: 'Save the dashboard as an image or PDF.',
            ),
          ],
        ),
      ),
    );
  }
}

class _DropZone extends StatelessWidget {
  final VoidCallback onTap;
  const _DropZone({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedBorderPainter(
        color: kPrimaryColor.withValues(alpha: 0.55),
        radius: kRadiusPanel,
      ),
      child: Material(
        color: kPrimaryLight.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(kRadiusPanel),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: kPrimaryColor.withValues(alpha: 0.2),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.upload_file_rounded,
                      size: 36,
                      color: kPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Choose a CSV or Excel file', style: kTitleStyle),
                  const SizedBox(height: 6),
                  const Text(
                    'CSV and Excel files are parsed and saved to Firestore',
                    style: kCaptionStyle,
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: kPrimaryColor,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Text(
                      'Browse files',
                      style: TextStyle(
                        fontFamily: kFontFamily,
                        fontSize: 13.5,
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
      ),
    );
  }
}

class _FilePanel extends StatelessWidget {
  final String name;
  final String extension;
  final String size;
  final bool uploading;
  final VoidCallback onRemove;
  final VoidCallback onChange;

  const _FilePanel({
    super.key,
    required this.name,
    required this.extension,
    required this.size,
    required this.uploading,
    required this.onRemove,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final isCsv = extension.toLowerCase() == 'csv';
    final tileColor = isCsv ? kAccentColor : kSkyColor;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: kPanelDecoration,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tileColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  extension.isEmpty ? 'FILE' : extension.toUpperCase(),
                  style: TextStyle(
                    fontFamily: kFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: tileColor,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kTitleStyle.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 3),
                    Text(size, style: kCaptionStyle),
                  ],
                ),
              ),
              if (!uploading)
                IconButton(
                  tooltip: 'Remove file',
                  icon: const Icon(Icons.close_rounded),
                  color: kTextSecondaryColor,
                  onPressed: onRemove,
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (uploading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(
                minHeight: 6,
                color: kPrimaryColor,
                backgroundColor: kPrimaryLight,
              ),
            ),
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Reading your data...', style: kLabelStyle),
            ),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onChange,
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: const Text('Choose a different file'),
                style: TextButton.styleFrom(
                  foregroundColor: kPrimaryColor,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontFamily: kFontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  const _Benefit({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 21, color: color),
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
              const SizedBox(height: 1),
              Text(text, style: kCaptionStyle),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    const dash = 8.0;
    const gap = 6.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
