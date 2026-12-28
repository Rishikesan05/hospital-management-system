import 'dart:typed_data';
import 'web_file_helper.dart';

void downloadBytesImpl(Uint8List bytes, String fileName, {String mimeType = 'application/octet-stream'}) {}

void openOrPrintPdfImpl(Uint8List pdfBytes, String fileName, {bool triggerPrint = false}) {}

void openDocumentBytesImpl(Uint8List bytes, String fileName, {String mimeType = 'application/pdf'}) {}

Future<PickedDeviceFile?> pickFileFromDeviceImpl({String accept = '.pdf,.png,.jpg,.jpeg,.doc,.docx'}) async {
  return null;
}
