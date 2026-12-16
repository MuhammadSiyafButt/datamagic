import 'package:flutter/material.dart';
import 'package:datamagic_lite/theme/app_style.dart';

/// A single dataset row used on the HomeScreen.
///
/// Shows a file-type tile, name, row count, upload date and a delete button.
/// Tapping the card opens the dashboard; tapping delete removes it.
class DatasetCard extends StatelessWidget {
  final String name;
  final String type;
  final int rowCount;
  final String uploadDate;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const DatasetCard({
    super.key,
    required this.name,
    required this.type,
    required this.rowCount,
    required this.uploadDate,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isCsv = type.toLowerCase() == 'csv';
    final tileColor = isCsv ? kAccentColor : kSkyColor;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kBorderColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: tileColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  type.toUpperCase(),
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
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        _Meta(
                          icon: Icons.table_rows_outlined,
                          text: '${formatInt(rowCount)} rows',
                        ),
                        _Meta(
                          icon: Icons.calendar_today_outlined,
                          text: uploadDate,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline_rounded),
                color: kTextSecondaryColor,
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: kTextSecondaryColor),
        const SizedBox(width: 5),
        Text(text, style: kLabelStyle),
      ],
    );
  }
}
