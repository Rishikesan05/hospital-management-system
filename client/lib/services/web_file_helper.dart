import 'dart:typed_data';

import 'web_file_helper_stub.dart'
    if (dart.library.js_interop) 'web_file_helper_web.dart' as impl;

class PickedDeviceFile {
  final String name;
  final Uint8List bytes;
  final String mimeType;

  const PickedDeviceFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
  });

  String get sizeLabel {
    if (bytes.lengthInBytes < 1024) return '${bytes.lengthInBytes} B';
    final kb = bytes.lengthInBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }
}

void downloadBytes(Uint8List bytes, String fileName, {String mimeType = 'application/octet-stream'}) {
  impl.downloadBytesImpl(bytes, fileName, mimeType: mimeType);
}

void openOrPrintPdf(Uint8List pdfBytes, String fileName, {bool triggerPrint = false}) {
  impl.openOrPrintPdfImpl(pdfBytes, fileName, triggerPrint: triggerPrint);
}

void openDocumentBytes(Uint8List bytes, String fileName, {String mimeType = 'application/pdf'}) {
  impl.openDocumentBytesImpl(bytes, fileName, mimeType: mimeType);
}

Future<PickedDeviceFile?> pickFileFromDevice({String accept = '.pdf,.png,.jpg,.jpeg,.doc,.docx'}) {
  return impl.pickFileFromDeviceImpl(accept: accept);
}
