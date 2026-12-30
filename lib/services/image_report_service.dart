import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/models/trip_models.dart';
import '../presentation/widgets/trip_report_card.dart';

/// Captures a [TripReportCard] as a crisp PNG image and shares it offline.
class ImageReportService {
  const ImageReportService._();

  /// Renders [bundle]'s report card off-screen to PNG bytes (works for long
  /// trips without clipping or exceeding display bounds).
  static Future<Uint8List> renderToPng({
    required BuildContext context,
    required TripBundle bundle,
    double pixelRatio = 2.5,
  }) async {
    final key = GlobalKey();
    final overlay = Overlay.of(context, rootOverlay: true);

    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -2000,
        top: 0,
        child: Material(
          color: Colors.transparent,
          child: RepaintBoundary(
            key: key,
            child: TripReportCard(bundle: bundle),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 24));
      await WidgetsBinding.instance.endOfFrame;

      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Could not render report image.');
      }

      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) {
        throw StateError('Could not encode report image as PNG.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }

  /// Renders [bundle] to PNG, saves to temp storage, and shares via OS sheet.
  static Future<void> shareTripImage({
    required BuildContext context,
    required TripBundle bundle,
  }) async {
    final bytes = await renderToPng(context: context, bundle: bundle);
    final dir = await getTemporaryDirectory();
    final safeName = bundle.trip.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        'tripsplit_${safeName.isEmpty ? 'trip' : safeName}_report.png';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'image/png')],
        subject: '${bundle.trip.name} — TripSplit Report',
        text: '${bundle.trip.name} expense report',
      ),
    );
  }

  /// Writes PDF bytes to temp storage and shares via OS sheet.
  static Future<void> sharePdfBytes({
    required String tripName,
    required Uint8List bytes,
  }) async {
    final dir = await getTemporaryDirectory();
    final safeName = tripName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        'tripsplit_${safeName.isEmpty ? 'trip' : safeName}_report.pdf';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'application/pdf')],
        subject: '$tripName — TripSplit PDF Report',
        text: '$tripName expense report (PDF)',
      ),
    );
  }
}
