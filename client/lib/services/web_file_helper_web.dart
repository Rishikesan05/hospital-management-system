import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;
import 'web_file_helper.dart';

void downloadBytesImpl(Uint8List bytes, String fileName, {String mimeType = 'application/octet-stream'}) {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
  anchor.href = url;
  anchor.download = fileName;
  anchor.style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  Future<void>.delayed(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
}

void openOrPrintPdfImpl(Uint8List pdfBytes, String fileName, {bool triggerPrint = false}) {
  final blob = web.Blob(
    <JSAny>[pdfBytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/pdf'),
  );
  final url = web.URL.createObjectURL(blob);

  if (triggerPrint) {
    final iframe = web.document.createElement('iframe') as web.HTMLIFrameElement;
    iframe.style.position = 'fixed';
    iframe.style.right = '0';
    iframe.style.bottom = '0';
    iframe.style.width = '0';
    iframe.style.height = '0';
    iframe.style.border = '0';
    iframe.src = url;
    iframe.onload = ((web.Event _) {
      try {
        iframe.contentWindow?.focus();
        iframe.contentWindow?.print();
      } catch (_) {
        downloadBytesImpl(pdfBytes, fileName, mimeType: 'application/pdf');
      }
    }).toJS;
    web.document.body?.append(iframe);
    Future<void>.delayed(const Duration(minutes: 2), () {
      iframe.remove();
      web.URL.revokeObjectURL(url);
    });
    return;
  }

  final opened = web.window.open(url, '_blank');
  if (opened == null) {
    downloadBytesImpl(pdfBytes, fileName, mimeType: 'application/pdf');
  } else {
    Future<void>.delayed(const Duration(minutes: 2), () => web.URL.revokeObjectURL(url));
  }
}

void openDocumentBytesImpl(Uint8List bytes, String fileName, {String mimeType = 'application/pdf'}) {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final opened = web.window.open(url, '_blank');
  if (opened == null) {
    downloadBytesImpl(bytes, fileName, mimeType: mimeType);
  } else {
    Future<void>.delayed(const Duration(minutes: 2), () => web.URL.revokeObjectURL(url));
  }
}

Future<PickedDeviceFile?> pickFileFromDeviceImpl({String accept = '.pdf,.png,.jpg,.jpeg,.doc,.docx'}) {
  final completer = Completer<PickedDeviceFile?>();
  final input = web.document.createElement('input') as web.HTMLInputElement;
  input.type = 'file';
  input.accept = accept;
  input.style.display = 'none';
  web.document.body?.append(input);

  void cleanup() {
    input.remove();
  }

  input.onchange = ((web.Event _) async {
    try {
      final files = input.files;
      if (files == null || files.length == 0) {
        cleanup();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final file = files.item(0);
      if (file == null) {
        cleanup();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final buffer = await file.arrayBuffer().toDart;
      final bytes = buffer.toDart.asUint8List();
      final mime = file.type.isNotEmpty ? file.type : 'application/octet-stream';
      cleanup();
      if (!completer.isCompleted) {
        completer.complete(PickedDeviceFile(name: file.name, bytes: bytes, mimeType: mime));
      }
    } catch (_) {
      cleanup();
      if (!completer.isCompleted) completer.complete(null);
    }
  }).toJS;

  input.oncancel = ((web.Event _) {
    cleanup();
    if (!completer.isCompleted) completer.complete(null);
  }).toJS;

  input.click();
  return completer.future;
}
