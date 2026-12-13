import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

/// Preview and share the exact generated snapshot, without rebuilding from live
/// readings while the document is open.
class PdfReportPreview extends StatelessWidget {
  const PdfReportPreview({
    super.key,
    required this.bytes,
    required this.title,
    required this.filename,
  });

  final Uint8List bytes;
  final String title;
  final String filename;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: PdfPreview(
            build: (_) async => bytes,
            pdfFileName: filename,
            canChangeOrientation: false,
            canChangePageFormat: false,
            canDebug: false,
            maxPageWidth: 900,
            onError: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.picture_as_pdf_outlined, size: 40),
                    const SizedBox(height: 16),
                    const Text('The PDF preview could not be displayed.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          Printing.sharePdf(bytes: bytes, filename: filename),
                      child: const Text('Share PDF'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
