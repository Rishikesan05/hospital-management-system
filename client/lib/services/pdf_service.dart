import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/hms_models.dart';
import 'web_file_helper.dart';

class PdfService {
  static final _currency = NumberFormat('#,##0.00', 'en_US');
  static final _navy = PdfColor.fromInt(0xFF0A192F);
  static final _primary = PdfColor.fromInt(0xFF0055A5);
  static final _slate = PdfColor.fromInt(0xFF475569);
  static final _muted = PdfColor.fromInt(0xFF64748B);
  static final _border = PdfColor.fromInt(0xFFE2E8F0);
  static final _surface = PdfColor.fromInt(0xFFF8FAFC);

  static String _money(double amount) => 'LKR ${_currency.format(amount)}';
  static String _timestamp() => DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

  static pw.Widget _header(String documentTitle, String refCode) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 14),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _border, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('SLTCARE MEDICAL CENTER', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _navy)),
              pw.SizedBox(height: 2),
              pw.Text('Hospital Management System | Official Clinical & Administrative Record', style: pw.TextStyle(fontSize: 9, color: _muted)),
              pw.Text('Lotus Road, Colombo 01, Sri Lanka | Tel: +94 11 202 1000', style: pw.TextStyle(fontSize: 8.5, color: _muted)),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(documentTitle.toUpperCase(), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _primary)),
              pw.SizedBox(height: 3),
              pw.Text('Ref: $refCode', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _navy)),
              pw.Text('Generated: ${_timestamp()}', style: pw.TextStyle(fontSize: 8.5, color: _muted)),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _footer(String generatedBy) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _border, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Issued by: $generatedBy | SLTCARE HMS', style: pw.TextStyle(fontSize: 8, color: _muted)),
          pw.Text('System-verified record | Confidential patient information', style: pw.TextStyle(fontSize: 8, color: _muted)),
        ],
      ),
    );
  }

  static Future<Uint8List> buildReceiptPdf({
    required Invoice invoice,
    PaymentReceipt? receipt,
    required String issuedBy,
  }) async {
    final doc = pw.Document();
    final ref = receipt?.receiptNo ?? invoice.invoiceNo;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _header(receipt != null ? 'Official Payment Receipt' : 'Patient Invoice', ref),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: _surface,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: _border),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('PATIENT DETAILS', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: _muted)),
                      pw.SizedBox(height: 4),
                      pw.Text(invoice.patientName, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _navy)),
                      pw.Text('Patient ID: ${invoice.patientCode}', style: pw.TextStyle(fontSize: 9.5, color: _slate)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('BILLING SUMMARY', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: _muted)),
                      pw.SizedBox(height: 4),
                      pw.Text('Invoice: ${invoice.invoiceNo}', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _navy)),
                      pw.Text('Status: ${invoice.status}${invoice.paymentMode != null ? ' (${invoice.paymentMode})' : ''}', style: pw.TextStyle(fontSize: 9.5, color: _slate)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _navy),
              cellStyle: pw.TextStyle(fontSize: 9.5, color: _slate),
              headerDecoration: pw.BoxDecoration(color: _surface),
              border: pw.TableBorder.all(color: _border, width: 0.7),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              columnWidths: {
                0: const pw.FlexColumnWidth(4),
                1: const pw.FlexColumnWidth(2),
              },
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
              },
              headers: ['Service Description', 'Amount (LKR)'],
              data: invoice.lines.map((l) => [l.label, _money(l.amountLkr)]).toList(),
            ),
            pw.SizedBox(height: 16),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 240,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _surface,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _border),
                ),
                child: pw.Column(
                  children: [
                    _summaryLine('Total Billed', _money(invoice.totalLkr)),
                    pw.SizedBox(height: 4),
                    _summaryLine('Amount Paid', _money(invoice.paidLkr)),
                    pw.Divider(color: _border, height: 14),
                    _summaryLine('Balance Due', _money(invoice.balanceDue), bold: true),
                  ],
                ),
              ),
            ),
            pw.Spacer(),
            _footer(issuedBy),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> buildLabReportPdf({
    required LabTest test,
    Patient? patient,
    required String issuedBy,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _header('Laboratory Diagnostic Report', test.code),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(color: _surface, borderRadius: pw.BorderRadius.circular(6), border: pw.Border.all(color: _border)),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(test.patientName, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _navy)),
                      pw.Text(
                        'ID: ${test.patientCode}${patient != null ? ' | ${patient.ageYears}Y ${patient.gender} | Blood: ${patient.bloodGroup}' : ''}',
                        style: pw.TextStyle(fontSize: 9.5, color: _slate),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Sample: ${test.sampleCode ?? 'Pending'}', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _navy)),
                      pw.Text('Ordered by: ${test.doctorName}', style: pw.TextStyle(fontSize: 9, color: _slate)),
                      pw.Text('Status: ${test.status}', style: pw.TextStyle(fontSize: 9, color: _primary)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Text('Investigation: ${test.testName} (${test.category})', style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: _navy)),
            pw.SizedBox(height: 10),
            if (test.parameters.isEmpty)
              pw.Text('Diagnostic analysis in progress. No finalized parameter values published yet.', style: pw.TextStyle(fontSize: 10, color: _muted))
            else
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _navy),
                cellStyle: pw.TextStyle(fontSize: 9.5, color: _slate),
                headerDecoration: pw.BoxDecoration(color: _surface),
                border: pw.TableBorder.all(color: _border, width: 0.7),
                cellPadding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                headers: ['Parameter', 'Observed Result', 'Reference Range', 'Flag'],
                data: test.parameters.map((p) => [p.name, p.value, p.refRange, p.isHigh ? 'HIGH' : 'NORMAL']).toList(),
              ),
            pw.Spacer(),
            _footer(issuedBy),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> buildEmrSummaryPdf({
    required EmrRecord record,
    Patient? patient,
    required String issuedBy,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _header('Electronic Medical Record Summary', record.code),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(color: _surface, borderRadius: pw.BorderRadius.circular(6), border: pw.Border.all(color: _border)),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('${record.patientName} (${record.patientCode})', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _navy)),
                  if (patient != null)
                    pw.Text('Age/Sex: ${patient.ageYears}Y ${patient.gender} | Blood Group: ${patient.bloodGroup} | Phone: ${patient.phone}', style: pw.TextStyle(fontSize: 9.5, color: _slate)),
                  if (patient?.allergies != null) ...[
                    pw.SizedBox(height: 4),
                    pw.Text('ALLERGY ALERT: ${patient!.allergies}', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.red700)),
                  ],
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            _detailBlock('Attending Physician', '${record.doctorName} | ${record.department}'),
            _detailBlock('Encounter Date', '${record.dateLabel} 2026'),
            _detailBlock('Primary Diagnosis (ICD-10)', record.diagnosis),
            _detailBlock('Clinical Notes & Prescription', record.notes),
            _detailBlock('Prescribed Medications', '${record.medCount} items | Status: ${record.status}'),
            pw.Spacer(),
            _footer(issuedBy),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> buildHospitalReportPdf({
    required String reportTitle,
    required String period,
    required Map<String, String> kpis,
    required List<String> headers,
    required List<List<String>> rows,
    required String issuedBy,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => [
          _header(reportTitle, 'RPT-${DateFormat('yyyyMMdd').format(DateTime.now())}'),
          pw.SizedBox(height: 14),
          pw.Text('Reporting Period: $period', style: pw.TextStyle(fontSize: 10, color: _slate)),
          pw.SizedBox(height: 14),
          pw.Wrap(
            spacing: 10,
            runSpacing: 10,
            children: kpis.entries
                .map((e) => pw.Container(
                      width: 120,
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(color: _surface, borderRadius: pw.BorderRadius.circular(6), border: pw.Border.all(color: _border)),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(e.key, style: pw.TextStyle(fontSize: 8, color: _muted)),
                          pw.SizedBox(height: 4),
                          pw.Text(e.value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _navy)),
                        ],
                      ),
                    ))
                .toList(),
          ),
          pw.SizedBox(height: 18),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _navy),
            cellStyle: pw.TextStyle(fontSize: 8.5, color: _slate),
            headerDecoration: pw.BoxDecoration(color: _surface),
            border: pw.TableBorder.all(color: _border, width: 0.7),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            headers: headers,
            data: rows,
          ),
          pw.SizedBox(height: 24),
          _footer(issuedBy),
        ],
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> buildPatientDocumentPdf({
    required PatientDocument document,
    Patient? patient,
    required String issuedBy,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _header('Patient Medical Document', 'DOC-${document.id}'),
            pw.SizedBox(height: 20),
            _detailBlock('Document File', document.fileName),
            _detailBlock('Category', document.category),
            _detailBlock('Uploaded Date', document.dateLabel),
            _detailBlock('Patient', patient != null ? '${patient.fullName} (${patient.code})' : document.patientCode),
            pw.Spacer(),
            _footer(issuedBy),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static void exportCsv({
    required String fileName,
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    String escape(String value) {
      final escaped = value.replaceAll('"', '""');
      return '"$escaped"';
    }

    final buffer = StringBuffer();
    buffer.writeln(headers.map(escape).join(','));
    for (final row in rows) {
      buffer.writeln(row.map(escape).join(','));
    }
    final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
    downloadBytes(bytes, fileName, mimeType: 'text/csv;charset=utf-8');
  }

  static pw.Widget _summaryLine(String label, String value, {bool bold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 9.5, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: bold ? _navy : _slate)),
        pw.Text(value, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: bold ? _primary : _navy)),
      ],
    );
  }

  static pw.Widget _detailBlock(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label.toUpperCase(), style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: _muted)),
          pw.SizedBox(height: 3),
          pw.Text(value, style: pw.TextStyle(fontSize: 10.5, color: _navy)),
        ],
      ),
    );
  }
}
