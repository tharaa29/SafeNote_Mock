import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';

/// Opens a clean modal sheet showing generated PDF metadata, preview, and export actions.
Future<void> showPdfExportSheet(
  BuildContext context, {
  required PdfDocumentResult document,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PdfExportSheet(document: document),
  );
}

class _PdfExportSheet extends StatelessWidget {
  const _PdfExportSheet({required this.document});

  final PdfDocumentResult document;

  Future<void> _copyBase64Pdf(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: base64Encode(document.bytes)),
    );
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${document.fileName} PDF data copied (${document.formattedSize})'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _copyPreviewText(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: document.previewText));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Report summary copied to clipboard'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Color(0xFFDC2626),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PDF Report Ready',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        document.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Metadata chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetaChip(
                  icon: Icons.insert_drive_file_outlined,
                  label: '${document.pageCount} page${document.pageCount == 1 ? '' : 's'}',
                ),
                _MetaChip(
                  icon: Icons.data_usage_rounded,
                  label: document.formattedSize,
                ),
                const _MetaChip(
                  icon: Icons.verified_rounded,
                  label: 'PDF 1.4',
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Report preview box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkBackground : AppTheme.softBlueTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Text(
                document.previewText,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurface,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 18),

            FilledButton.icon(
              onPressed: () => _copyBase64Pdf(context),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.download_rounded, size: 19),
              label: const Text('Export PDF Data (Base64)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _copyPreviewText(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy Text Summary'),
            ),
            const SizedBox(height: 8),
            Text(
              'Zero-dependency PDF 1.4 bytes generated cleanly on-device for Android & Web.',
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.onPrimaryContainer),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}
