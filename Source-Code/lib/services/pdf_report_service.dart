import 'dart:convert';
import 'dart:typed_data';

import '../models/incident.dart';
import '../services/incident_service.dart';
import '../utils/date_time_utils.dart';

/// Generated PDF binary metadata returned by [PdfReportService].
class PdfDocumentResult {
  const PdfDocumentResult({
    required this.fileName,
    required this.bytes,
    required this.pageCount,
    required this.previewText,
  });

  final String fileName;
  final Uint8List bytes;
  final int pageCount;
  final String previewText;

  String get formattedSize {
    if (bytes.length < 1024) return '${bytes.length} B';
    final kb = bytes.length / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }
}

/// Pure-Dart, zero-dependency PDF 1.4 report generator for SafeNote.
///
/// Produces standards-compliant downloadable PDF bytes on Android, iOS, and Web
/// using Helvetica/Helvetica-Bold Type1 fonts and SafeNote blue-white styling.
abstract final class PdfReportService {
  static const double _pageWidth = 595.0; // A4 width in pt
  static const double _pageHeight = 842.0; // A4 height in pt
  static const double _marginX = 44.0;

  /// Generates a formatted single-incident PDF report.
  static PdfDocumentResult generateIncidentPdf(Incident incident) {
    final now = DateTime.now();
    final timestamp = incident.occurredAt ?? incident.createdAt;
    final cmds = StringBuffer();

    // Header banner (Safe Blue #1565C0 -> RGB 0.082, 0.396, 0.753)
    _fillRect(cmds, 0, _pageHeight - 96, _pageWidth, 96, 0.082, 0.396, 0.753);
    _text(cmds, 'SafeNote', _marginX, _pageHeight - 42, size: 22, bold: true, r: 1, g: 1, b: 1);
    _text(
      cmds,
      'Incident Report  |  ${incident.id}',
      _marginX,
      _pageHeight - 66,
      size: 11,
      r: 0.86,
      g: 0.92,
      b: 1.0,
    );
    _text(
      cmds,
      'Generated ${DateTimeUtils.formatDateTime(now)}',
      _pageWidth - 220,
      _pageHeight - 66,
      size: 9,
      r: 0.86,
      g: 0.92,
      b: 1.0,
    );

    var y = _pageHeight - 130.0;

    // Title
    for (final line in _wrapText(incident.title, 62)) {
      _text(cmds, line, _marginX, y, size: 17, bold: true, r: 0.06, g: 0.09, b: 0.16);
      y -= 22;
    }
    y -= 6;

    // Light blue metadata box
    _fillRect(cmds, _marginX, y - 92, _pageWidth - (_marginX * 2), 96, 0.95, 0.97, 1.0);
    _strokeRect(cmds, _marginX, y - 92, _pageWidth - (_marginX * 2), 96, 0.84, 0.89, 0.97);

    final col2X = _pageWidth / 2 + 12;
    _metaPair(cmds, 'Category', incident.category, _marginX + 14, y - 18);
    _metaPair(cmds, 'Status', incident.status.label, col2X, y - 18);
    _metaPair(cmds, 'Priority', incident.severity.label, _marginX + 14, y - 48);
    _metaPair(cmds, 'Recorded', DateTimeUtils.formatDateTime(timestamp), col2X, y - 48);
    _metaPair(
      cmds,
      'Location',
      incident.hasCoordinates
          ? '${incident.location} (${incident.formattedCoordinates})'
          : incident.location,
      _marginX + 14,
      y - 78,
    );
    y -= 122;

    // Description section
    _sectionHeading(cmds, 'Description', _marginX, y);
    y -= 20;
    for (final line in _wrapText(incident.description, 88)) {
      if (y < 72) break;
      _text(cmds, line, _marginX, y, size: 10.5, r: 0.22, g: 0.28, b: 0.36);
      y -= 15;
    }
    y -= 14;

    // Reporter & confidentiality
    _sectionHeading(cmds, 'Reporter & Confidentiality', _marginX, y);
    y -= 20;
    final reporterLine = incident.isAnonymous
        ? 'Anonymous (identity hidden by reporter preference)'
        : (incident.contactPhone.isNotEmpty
            ? '${incident.displayReporter}  |  ${incident.contactPhone}'
            : incident.displayReporter);
    _text(cmds, reporterLine, _marginX, y, size: 10.5, r: 0.22, g: 0.28, b: 0.36);
    y -= 26;

    // Evidence & photos
    _sectionHeading(cmds, 'Evidence & Attachments', _marginX, y);
    y -= 20;
    final evidenceLine = incident.evidenceNote.isNotEmpty
        ? incident.evidenceNote
        : 'No reference note attached.';
    for (final line in _wrapText(evidenceLine, 88)) {
      if (y < 72) break;
      _text(cmds, line, _marginX, y, size: 10.5, r: 0.22, g: 0.28, b: 0.36);
      y -= 15;
    }
    _text(
      cmds,
      'Attached photos: ${incident.photos.length}',
      _marginX,
      y - 4,
      size: 10,
      bold: true,
      r: 0.082,
      g: 0.396,
      b: 0.753,
    );
    y -= 28;

    // Status history (if present)
    if (incident.statusHistory.isNotEmpty && y > 110) {
      _sectionHeading(cmds, 'Status History', _marginX, y);
      y -= 20;
      for (final entry in incident.statusHistory) {
        if (y < 68) break;
        final text =
            '${entry.status.label}  -  ${DateTimeUtils.formatDateTime(entry.changedAt)}'
            '${entry.note.isNotEmpty ? '  (${entry.note})' : ''}';
        for (final line in _wrapText(text, 88)) {
          if (y < 68) break;
          _text(cmds, line, _marginX, y, size: 9.5, r: 0.28, g: 0.34, b: 0.42);
          y -= 13;
        }
      }
    }

    _footer(cmds, 1, 1);

    final bytes = _buildPdfBytes(<String>[cmds.toString()]);
    final preview = 'Report: ${incident.id}\n'
        'Title: ${incident.title}\n'
        'Category: ${incident.category} | Status: ${incident.status.label} | Priority: ${incident.severity.label}\n'
        'Location: ${incident.location}\n'
        'Recorded: ${DateTimeUtils.formatDateTime(timestamp)}\n'
        'Reporter: ${incident.displayReporter}\n'
        'Photos: ${incident.photos.length}';

    return PdfDocumentResult(
      fileName: 'SafeNote_${incident.id}.pdf',
      bytes: bytes,
      pageCount: 1,
      previewText: preview,
    );
  }

  /// Generates a paginated summary PDF report across all [incidents].
  static PdfDocumentResult generateSummaryPdf(List<Incident> incidents) {
    final now = DateTime.now();
    final counts = IncidentCounts.fromList(incidents);
    final pages = <String>[];

    StringBuffer startPage(int pageNum) {
      final cmds = StringBuffer();
      _fillRect(cmds, 0, _pageHeight - 82, _pageWidth, 82, 0.082, 0.396, 0.753);
      _text(cmds, 'SafeNote', _marginX, _pageHeight - 36, size: 20, bold: true, r: 1, g: 1, b: 1);
      _text(
        cmds,
        'Incident Summary Report (${incidents.length} records)',
        _marginX,
        _pageHeight - 58,
        size: 10.5,
        r: 0.86,
        g: 0.92,
        b: 1.0,
      );
      _text(
        cmds,
        DateTimeUtils.formatDateTime(now),
        _pageWidth - 165,
        _pageHeight - 58,
        size: 9,
        r: 0.86,
        g: 0.92,
        b: 1.0,
      );
      return cmds;
    }

    var cmds = startPage(1);
    var y = _pageHeight - 114.0;

    // KPI summary row
    final boxW = (_pageWidth - (_marginX * 2) - 24) / 4;
    final kpis = <(String, String)>[
      ('TOTAL', '${counts.total}'),
      ('PENDING', '${counts.pending}'),
      ('IN PROGRESS', '${counts.ongoing}'),
      ('RESOLVED', '${counts.resolved}'),
    ];
    for (var i = 0; i < kpis.length; i++) {
      final x = _marginX + i * (boxW + 8);
      _fillRect(cmds, x, y - 48, boxW, 52, 0.95, 0.97, 1.0);
      _strokeRect(cmds, x, y - 48, boxW, 52, 0.84, 0.89, 0.97);
      _text(cmds, kpis[i].$2, x + 12, y - 22, size: 17, bold: true, r: 0.082, g: 0.396, b: 0.753);
      _text(cmds, kpis[i].$1, x + 12, y - 38, size: 8, bold: true, r: 0.28, g: 0.34, b: 0.42);
    }
    y -= 78;

    _sectionHeading(cmds, 'Submitted Incidents', _marginX, y);
    y -= 18;

    if (incidents.isEmpty) {
      _text(cmds, 'No incident reports recorded.', _marginX, y, size: 11, r: 0.35, g: 0.40, b: 0.48);
    } else {
      for (final incident in incidents) {
        if (y < 95) {
          pages.add(cmds.toString());
          cmds = startPage(pages.length + 1);
          y = _pageHeight - 114.0;
        }
        _fillRect(cmds, _marginX, y - 50, _pageWidth - (_marginX * 2), 54, 0.985, 0.992, 1.0);
        _strokeRect(cmds, _marginX, y - 50, _pageWidth - (_marginX * 2), 54, 0.86, 0.90, 0.96);

        _text(
          cmds,
          '${incident.id}  |  ${incident.category}  |  ${incident.status.label}  |  ${incident.severity.label}',
          _marginX + 10,
          y - 12,
          size: 8.5,
          bold: true,
          r: 0.082,
          g: 0.396,
          b: 0.753,
        );
        _text(
          cmds,
          _truncate(incident.title, 76),
          _marginX + 10,
          y - 27,
          size: 10.5,
          bold: true,
          r: 0.06,
          g: 0.09,
          b: 0.16,
        );
        final ts = incident.occurredAt ?? incident.createdAt;
        _text(
          cmds,
          '${_truncate(incident.location, 34)}  |  ${DateTimeUtils.formatDateTime(ts)}  |  ${incident.displayReporter}',
          _marginX + 10,
          y - 42,
          size: 8.5,
          r: 0.32,
          g: 0.38,
          b: 0.46,
        );
        y -= 64;
      }
    }

    pages.add(cmds.toString());
    final totalPages = pages.length;
    final finalized = <String>[];
    for (var i = 0; i < totalPages; i++) {
      final buf = StringBuffer(pages[i]);
      _footer(buf, i + 1, totalPages);
      finalized.add(buf.toString());
    }

    final bytes = _buildPdfBytes(finalized);
    final preview = 'SafeNote Incident Summary Report\n'
        'Total: ${counts.total} | Pending: ${counts.pending} | '
        'In Progress: ${counts.ongoing} | Resolved: ${counts.resolved}\n'
        'Generated: ${DateTimeUtils.formatDateTime(now)}\n'
        'Pages: $totalPages';

    return PdfDocumentResult(
      fileName: 'SafeNote_Summary_Report.pdf',
      bytes: bytes,
      pageCount: totalPages,
      previewText: preview,
    );
  }

  static void _metaPair(StringBuffer cmds, String label, String value, double x, double y) {
    _text(cmds, '${label.toUpperCase()}: ', x, y, size: 8, bold: true, r: 0.32, g: 0.38, b: 0.46);
    _text(cmds, _truncate(value, 36), x + 56, y, size: 9.5, bold: true, r: 0.06, g: 0.09, b: 0.16);
  }

  static void _sectionHeading(StringBuffer cmds, String title, double x, double y) {
    _text(cmds, title, x, y, size: 12, bold: true, r: 0.082, g: 0.396, b: 0.753);
    cmds.writeln('0.84 0.89 0.97 RG 0.8 w $x ${(y - 5).toStringAsFixed(1)} m ${(_pageWidth - _marginX).toStringAsFixed(1)} ${(y - 5).toStringAsFixed(1)} l S');
  }

  static void _footer(StringBuffer cmds, int page, int totalPages) {
    cmds.writeln('0.86 0.90 0.96 RG 0.6 w $_marginX 44 m ${(_pageWidth - _marginX).toStringAsFixed(1)} 44 l S');
    _text(
      cmds,
      'SafeNote  |  Encrypted Local Incident Database',
      _marginX,
      28,
      size: 8,
      r: 0.45,
      g: 0.50,
      b: 0.58,
    );
    _text(
      cmds,
      'Page $page of $totalPages',
      _pageWidth - _marginX - 48,
      28,
      size: 8,
      r: 0.45,
      g: 0.50,
      b: 0.58,
    );
  }

  static void _fillRect(
    StringBuffer cmds,
    double x,
    double y,
    double w,
    double h,
    double r,
    double g,
    double b,
  ) {
    cmds.writeln('$r $g $b rg ${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)} ${w.toStringAsFixed(1)} ${h.toStringAsFixed(1)} re f');
  }

  static void _strokeRect(
    StringBuffer cmds,
    double x,
    double y,
    double w,
    double h,
    double r,
    double g,
    double b,
  ) {
    cmds.writeln('$r $g $b RG 0.7 w ${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)} ${w.toStringAsFixed(1)} ${h.toStringAsFixed(1)} re S');
  }

  static void _text(
    StringBuffer cmds,
    String text,
    double x,
    double y, {
    required double size,
    bool bold = false,
    double r = 0,
    double g = 0,
    double b = 0,
  }) {
    final fontRef = bold ? '/F2' : '/F1';
    final escaped = _escapePdfText(text);
    cmds.writeln(
      'BT $fontRef ${size.toStringAsFixed(1)} Tf $r $g $b rg '
      '1 0 0 1 ${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)} Tm ($escaped) Tj ET',
    );
  }

  static String _escapePdfText(String input) {
    final buffer = StringBuffer();
    for (final code in input.runes) {
      final safeCode = (code >= 32 && code <= 126) ? code : (code == 8226 || code == 183 ? 45 : 32);
      final ch = String.fromCharCode(safeCode);
      if (ch == r'\' || ch == '(' || ch == ')') {
        buffer.write(r'\');
      }
      buffer.write(ch);
    }
    return buffer.toString();
  }

  static String _truncate(String value, int maxChars) {
    final clean = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= maxChars) return clean;
    return '${clean.substring(0, maxChars - 3)}...';
  }

  static List<String> _wrapText(String text, int maxChars) {
    final words = text.replaceAll(RegExp(r'\s+'), ' ').trim().split(' ');
    final lines = <String>[];
    var current = '';
    for (final word in words) {
      if (current.isEmpty) {
        current = word;
      } else if ((current.length + 1 + word.length) <= maxChars) {
        current = '$current $word';
      } else {
        lines.add(current);
        current = word;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines;
  }

  /// Assembles a valid PDF 1.4 byte array with exact object xref offsets.
  static Uint8List _buildPdfBytes(List<String> pageStreams) {
    final objects = <String>[];
    // 1: Catalog, 2: Pages, 3: Helvetica, 4: Helvetica-Bold
    final pageCount = pageStreams.length;
    final pageObjIds = List<int>.generate(pageCount, (i) => 5 + i * 2);

    objects.add('<< /Type /Catalog /Pages 2 0 R >>');
    objects.add(
      '<< /Type /Pages /Kids [${pageObjIds.map((id) => '$id 0 R').join(' ')}] /Count $pageCount >>',
    );
    objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
    objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>');

    for (var i = 0; i < pageCount; i++) {
      final contentId = 6 + i * 2;
      final stream = pageStreams[i];
      final streamLen = ascii.encode(stream).length;
      objects.add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${_pageWidth.toInt()} ${_pageHeight.toInt()}] '
        '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents $contentId 0 R >>',
      );
      objects.add('<< /Length $streamLen >>\nstream\n$stream\nendstream');
    }

    final out = BytesBuilder(copy: false);
    void writeAscii(String s) => out.add(ascii.encode(s));

    writeAscii('%PDF-1.4\n');
    final offsets = <int>[0];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(out.length);
      writeAscii('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
    }

    final xrefOffset = out.length;
    writeAscii('xref\n0 ${objects.length + 1}\n');
    writeAscii('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      final padded = offsets[i].toString().padLeft(10, '0');
      writeAscii('$padded 00000 n \n');
    }
    writeAscii(
      'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xrefOffset\n%%EOF\n',
    );

    return out.toBytes();
  }
}
