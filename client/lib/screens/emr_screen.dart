import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/hms_models.dart';
import '../services/pdf_service.dart';
import '../services/web_file_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class EmrScreen extends StatefulWidget {
  final AppState state;

  const EmrScreen({super.key, required this.state});

  @override
  State<EmrScreen> createState() => _EmrScreenState();
}

class _EmrScreenState extends State<EmrScreen> {
  static const _pageSize = 8;
  final _searchCtrl = TextEditingController();
  String _dept = 'All Departments';
  int _page = 1;
  int _selectedEmrId = 1;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = s.emrRecords.where((e) {
      final matchQ = q.isEmpty ||
          e.code.toLowerCase().contains(q) ||
          e.patientName.toLowerCase().contains(q) ||
          e.diagnosis.toLowerCase().contains(q);
      final matchD = _dept == 'All Departments' || e.department == _dept;
      return matchQ && matchD;
    }).toList();

    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();
    final selected = s.emrRecords.firstWhere((e) => e.id == _selectedEmrId, orElse: () => s.emrRecords.first);
    final selectedIdx = pageItems.indexWhere((e) => e.id == selected.id);
    final selectedPatient = s.patients.cast<Patient?>().firstWhere((p) => p?.code == selected.patientCode, orElse: () => null);
    final patientHistory = s.emrRecords.where((e) => e.patientCode == selected.patientCode).toList();
    final patientDocs = s.documents.where((d) => d.patientCode == selected.patientCode).toList();
    final numFmt = NumberFormat('#,##0', 'en_US');

    return AppShell(
      state: s,
      headerTitle: 'Medical Records (EMR)',
      primaryAction: s.can('emr.write')
          ? ElevatedButton(
              onPressed: () => _openDiagnosisDrawer(context),
              child: const Text('+ New Diagnosis & Rx'),
            )
          : null,
      body: SplitLayout(
        main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Clinical EMR Directory', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 8,
                        children: [
                          CountChip(label: 'Encounters ${numFmt.format(s.totalEmrEncountersCount)}'),
                          CountChip(label: 'Active Rx ${s.activeRxCount}', bg: AppColors.infoBg, fg: AppColors.infoText),
                          CountChip(label: 'Records ${s.emrRecords.length}'),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search, size: 17, color: AppColors.textMuted),
                            hintText: 'Search by EMR ID, Patient ID, Name, or ICD-10 Diagnosis...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 165,
                        child: DropdownButtonFormField<String>(
                          value: _dept,
                          items: const ['All Departments', 'Cardiology', 'General OPD', 'Pediatrics', 'ENT Unit', 'Orthopedics']
                              .map((d) => DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 12.5))))
                              .toList(),
                          onChanged: (v) => setState(() => _dept = v ?? 'All Departments'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(onPressed: () => setState(() {}), child: const Text('Search')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppDataTable(
                    selectedIndex: selectedIdx >= 0 ? selectedIdx : null,
                    onRowTap: (idx) => setState(() => _selectedEmrId = pageItems[idx].id),
                    columns: const [
                      TableCol('EMR ID & Date', flex: 3),
                      TableCol('Patient', flex: 4),
                      TableCol('Doctor', flex: 3),
                      TableCol('Diagnosis (ICD-10)', flex: 4),
                      TableCol('Rx', flex: 2),
                      TableCol('Status', flex: 3),
                      TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
                    ],
                    rows: pageItems.map((e) {
                      return [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.code, style: AppTheme.mono(size: 11.5)),
                            Text(e.dateLabel, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.patientName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text(e.patientCode, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                          ],
                        ),
                        Text(e.doctorName, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        Text(e.diagnosis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                        Text('${e.medCount} Meds', style: const TextStyle(fontSize: 12)),
                        StatusPill.fromStatus(e.status),
                        TextButton(
                          onPressed: () async {
                            setState(() => _selectedEmrId = e.id);
                            final p = s.patients.cast<Patient?>().firstWhere((x) => x?.code == e.patientCode, orElse: () => null);
                            final pdfBytes = await PdfService.buildEmrSummaryPdf(
                              record: e,
                              patient: p,
                              issuedBy: s.session?.fullName ?? 'Clinician',
                            );
                            openOrPrintPdf(pdfBytes, '${e.code}.pdf');
                          },
                          child: const Text('PDF'),
                        ),
                      ];
                    }).toList(),
                  ),
                  PaginationFooter(
                    summary: filtered.isEmpty
                        ? 'No matching clinical encounters'
                        : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${numFmt.format(s.totalEmrEncountersCount)} encounters',
                    currentPage: safePage,
                    totalPages: totalPages,
                    onPageChanged: (p) => setState(() => _page = p),
                  ),
                ],
              ),
            ),
        side: Column(
              children: [
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Treatment History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          Text(selected.patientCode, style: AppTheme.mono()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (selectedPatient?.allergies != null) ...[
                        AllergyBanner(text: 'Drug Allergy: ${selectedPatient!.allergies} (Contraindicated)'),
                        const SizedBox(height: 14),
                      ],
                      ...patientHistory.take(3).map((h) => _HistoryItem(
                            '${h.dateLabel} 2026 · ${h.department}',
                            '${h.diagnosis}. ${h.notes}',
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Medical Reports', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          if (s.can('emr.write'))
                            TextButton(
                              onPressed: () async {
                                final picked = await pickFileFromDevice();
                                if (picked != null) {
                                  s.addPatientDocument(
                                    selected.patientCode,
                                    picked.name,
                                    'Clinical Report',
                                    bytes: picked.bytes,
                                    mimeType: picked.mimeType,
                                    sizeLabel: picked.sizeLabel,
                                  );
                                  if (context.mounted) showToast(context, 'Attached ${picked.name}');
                                }
                              },
                              child: const Text('+ Attach Report'),
                            ),
                        ],
                      ),
                      const Divider(height: 18),
                      if (patientDocs.isEmpty)
                        const Text('No medical reports attached.', style: TextStyle(fontSize: 12, color: AppColors.textMuted))
                      else
                        ...patientDocs.map((d) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(d.fileName, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                        Text('${d.category} · ${d.dateLabel}', style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      if (d.bytes != null) {
                                        openDocumentBytes(d.bytes!, d.fileName, mimeType: d.mimeType);
                                      } else {
                                        final pdfBytes = await PdfService.buildPatientDocumentPdf(
                                          document: d,
                                          patient: selectedPatient,
                                          issuedBy: s.session?.fullName ?? 'Clinician',
                                        );
                                        openOrPrintPdf(pdfBytes, d.fileName);
                                      }
                                    },
                                    child: const Text('PDF'),
                                  ),
                                ],
                              ),
                            )),
                    ],
                  ),
                ),
              ],
            ),
      ),
    );
  }

  void _openDiagnosisDrawer(BuildContext context) {
    final s = widget.state;
    String patientCode = s.patients.first.code;
    String doctorName = s.currentDoctorName ?? s.doctors.first.fullName;
    final dxCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final drugCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final freqCtrl = TextEditingController(text: 'OD');
    final daysCtrl = TextEditingController(text: '14');
    final rxItems = <({String drug, String dose, String freq, String days})>[];
    String? dxError;

    showSlideOverDrawer(
      context: context,
      title: 'New Diagnosis & Prescription',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FormFieldBlock(
              label: 'Patient',
              required: true,
              child: DropdownButtonFormField<String>(
                value: patientCode,
                items: s.patients.map((p) => DropdownMenuItem(value: p.code, child: Text('${p.fullName} (${p.code})'))).toList(),
                onChanged: (v) => setModalState(() => patientCode = v ?? patientCode),
              ),
            ),
            if (s.currentDoctorName != null)
              FormFieldBlock(
                label: 'Attending Doctor',
                child: Text(s.currentDoctorName!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
              )
            else
              FormFieldBlock(
                label: 'Attending Doctor',
                required: true,
                child: DropdownButtonFormField<String>(
                  value: doctorName,
                  items: s.doctors.map((d) => DropdownMenuItem(value: d.fullName, child: Text(d.fullName))).toList(),
                  onChanged: (v) => setModalState(() => doctorName = v ?? doctorName),
                ),
              ),
            FormFieldBlock(
              label: 'Diagnosis (ICD-10)',
              required: true,
              error: dxError,
              child: TextField(
                controller: dxCtrl,
                decoration: const InputDecoration(hintText: 'e.g. I10 - Essential Hypertension'),
                onChanged: (_) {
                  if (dxError != null) setModalState(() => dxError = null);
                },
              ),
            ),
            FormFieldBlock(
              label: 'Clinical Notes',
              child: TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'Findings, vitals, follow-up advice'),
              ),
            ),
            const Divider(height: 20),
            const Text('Prescription Medicines', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            if (rxItems.isNotEmpty) ...[
              ...List.generate(rxItems.length, (i) {
                final item = rxItems[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.drug} · ${item.dose} · ${item.freq} · ${item.days} days',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove medicine',
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        onPressed: () => setModalState(() => rxItems.removeAt(i)),
                        icon: const Icon(Icons.close, size: 16, color: AppColors.dangerText),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(flex: 3, child: TextField(controller: drugCtrl, decoration: const InputDecoration(hintText: 'Medicine (e.g. Amlodipine)'))),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: TextField(controller: doseCtrl, decoration: const InputDecoration(hintText: 'Dose (5mg)'))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: TextField(controller: freqCtrl, decoration: const InputDecoration(hintText: 'Freq (OD/BD/TDS)'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: daysCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Days'))),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    if (drugCtrl.text.trim().isEmpty) return;
                    setModalState(() {
                      rxItems.add((
                        drug: drugCtrl.text.trim(),
                        dose: doseCtrl.text.trim().isEmpty ? '1 tab' : doseCtrl.text.trim(),
                        freq: freqCtrl.text.trim().isEmpty ? 'OD' : freqCtrl.text.trim(),
                        days: daysCtrl.text.trim().isEmpty ? '7' : daysCtrl.text.trim(),
                      ));
                      drugCtrl.clear();
                      doseCtrl.clear();
                    });
                  },
                  child: const Text('+ Add'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (dxCtrl.text.trim().isEmpty) {
                    setModalState(() => dxError = 'Enter a primary diagnosis.');
                    return;
                  }
                  final rxSummary = rxItems.isEmpty
                      ? ''
                      : ' Rx: ${rxItems.map((r) => '${r.drug} ${r.dose} ${r.freq} x${r.days}d').join(', ')}.';
                  final combinedNotes = '${notesCtrl.text.trim()}$rxSummary'.trim();
                  s.addEmrRecord(
                    patientCode: patientCode,
                    doctorName: doctorName,
                    diagnosis: dxCtrl.text.trim(),
                    notes: combinedNotes.isEmpty ? 'Recorded during consultation.' : combinedNotes,
                    medCount: rxItems.length,
                  );
                  Navigator.of(ctx).pop();
                  showToast(
                    context,
                    rxItems.isEmpty
                        ? 'Diagnosis saved to EMR'
                        : 'EMR saved & ${rxItems.length} medicine(s) sent to Pharmacy',
                  );
                },
                child: const Text('Save EMR & Send Rx to Pharmacy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final String heading;
  final String detail;

  const _HistoryItem(this.heading, this.detail);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.rowDivider))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
          const SizedBox(height: 3),
          Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45)),
        ],
      ),
    );
  }
}
