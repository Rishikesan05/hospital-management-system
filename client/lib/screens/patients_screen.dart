import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/hms_models.dart';
import '../services/pdf_service.dart';
import '../services/web_file_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class PatientsScreen extends StatefulWidget {
  final AppState state;

  const PatientsScreen({super.key, required this.state});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  static const _pageSize = 8;
  int _tabIndex = 0;
  int _page = 1;
  final _searchCtrl = TextEditingController();
  String _category = 'All Categories';
  late Patient _selectedPatient;

  @override
  void initState() {
    super.initState();
    _selectedPatient = widget.state.patients.first;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = s.patients.where((p) {
      final matchesQ = q.isEmpty ||
          p.code.toLowerCase().contains(q) ||
          p.fullName.toLowerCase().contains(q) ||
          p.nic.toLowerCase().contains(q) ||
          p.phone.toLowerCase().contains(q);
      final matchesCat = _category == 'All Categories' ||
          (_category == 'OPD' && p.status == 'OPD') ||
          (_category == 'Admitted' && p.status != 'OPD');
      return matchesQ && matchesCat;
    }).toList();

    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();
    final numFmt = NumberFormat('#,##0', 'en_US');

    final selectedIdx = pageItems.indexWhere((p) => p.id == _selectedPatient.id);
    final patientHistory = s.emrRecords.where((e) => e.patientCode == _selectedPatient.code).toList();
    final patientDocs = s.documents.where((d) => d.patientCode == _selectedPatient.code).toList();

    return AppShell(
      state: s,
      headerTitle: 'Patient Management',
      primaryAction: _tabIndex == 0
          ? (s.can('patient.create')
              ? ElevatedButton(onPressed: () => _openPatientDrawer(context), child: const Text('+ Add Patient'))
              : null)
          : (s.can('patient.admit')
              ? ElevatedButton(onPressed: () => _openAdmitDrawer(context), child: const Text('+ Admit Patient'))
              : null),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedTabs(
            tabs: const ['Patient Directory', 'Admissions'],
            activeIndex: _tabIndex,
            onChanged: (i) => setState(() => _tabIndex = i),
          ),
          const SizedBox(height: 18),
          if (_tabIndex == 1)
            _buildAdmissionsView(s)
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 8,
                  child: SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Registered Patients', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            Wrap(
                              spacing: 8,
                              children: [
                                CountChip(label: 'All ${numFmt.format(s.totalPatientsCount)}'),
                                CountChip(label: 'OPD ${numFmt.format(s.opdPatientsCount)}', bg: AppColors.successBg, fg: AppColors.successText),
                                CountChip(label: 'Admitted ${s.admittedPatientsCount}', bg: AppColors.infoBg, fg: AppColors.infoText),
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
                                  hintText: 'Search by Patient ID, Name, NIC, or Phone...',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 150,
                              child: DropdownButtonFormField<String>(
                                value: _category,
                                items: const ['All Categories', 'OPD', 'Admitted']
                                    .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12.5))))
                                    .toList(),
                                onChanged: (v) => setState(() => _category = v ?? 'All Categories'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(onPressed: () => setState(() {}), child: const Text('Search')),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AppDataTable(
                          selectedIndex: selectedIdx >= 0 ? selectedIdx : null,
                          onRowTap: (idx) => setState(() => _selectedPatient = pageItems[idx]),
                          columns: const [
                            TableCol('Patient ID', flex: 3),
                            TableCol('Name & NIC', flex: 5),
                            TableCol('Age / Sex', flex: 3),
                            TableCol('Phone', flex: 4),
                            TableCol('Status', flex: 3),
                            TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
                          ],
                          rows: pageItems.map((p) {
                            return [
                              Text(p.code, style: AppTheme.mono()),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.fullName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  Text(p.nic, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                                ],
                              ),
                              Text('${p.ageYears}Y · ${p.gender}', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                              Text(p.phone, style: AppTheme.mono(size: 12, weight: FontWeight.w400, color: AppColors.textSecondary)),
                              StatusPill.fromStatus(p.status),
                              s.can('patient.edit')
                                  ? TextButton(onPressed: () => _openPatientDrawer(context, existing: p), child: const Text('Edit'))
                                  : TextButton(
                                      onPressed: () => setState(() => _selectedPatient = p),
                                      child: const Text('History'),
                                    ),
                            ];
                          }).toList(),
                        ),
                        PaginationFooter(
                          summary: filtered.isEmpty
                              ? 'No matching patients found'
                              : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${numFmt.format(s.totalPatientsCount)} patients',
                          currentPage: safePage,
                          totalPages: totalPages,
                          onPageChanged: (p) => setState(() => _page = p),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Medical History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                Text(_selectedPatient.code, style: AppTheme.mono()),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (_selectedPatient.allergies != null) ...[
                              AllergyBanner(text: 'Allergy Alert: ${_selectedPatient.allergies}'),
                              const SizedBox(height: 14),
                            ],
                            if (patientHistory.isEmpty)
                              const Text('No prior clinical encounters recorded.', style: TextStyle(fontSize: 12, color: AppColors.textMuted))
                            else
                              ...patientHistory.take(3).map((h) => Container(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    margin: const EdgeInsets.only(bottom: 12),
                                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.rowDivider))),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${h.dateLabel} 2026 · ${h.department} (${h.doctorName})',
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                                        const SizedBox(height: 3),
                                        Text('${h.diagnosis}. ${h.notes}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45)),
                                      ],
                                    ),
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
                                const Text('Patient Documents', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                if (s.can('patient.upload'))
                                  TextButton(onPressed: () => _openUploadDrawer(context), child: const Text('+ Upload')),
                              ],
                            ),
                            const Divider(height: 18),
                            if (patientDocs.isEmpty)
                              const Text('No documents uploaded yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted))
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
                                              Text(
                                                '${d.dateLabel} · ${d.category}${d.sizeLabel != null ? ' · ${d.sizeLabel}' : ''}',
                                                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                              ),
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
                                                patient: _selectedPatient,
                                                issuedBy: s.session?.fullName ?? 'Staff',
                                              );
                                              openOrPrintPdf(pdfBytes, d.fileName);
                                            }
                                          },
                                          child: const Text('View'),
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
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAdmissionsView(AppState s) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Inpatient Admissions & Bed Assignment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          AppDataTable(
            columns: const [
              TableCol('Admission ID', flex: 3),
              TableCol('Patient', flex: 5),
              TableCol('Ward & Bed', flex: 3),
              TableCol('Admit Date', flex: 3),
              TableCol('Attending Doctor', flex: 4),
              TableCol('Status', flex: 3),
              TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
            ],
            rows: s.admissions.map((a) {
              return [
                Text(a.code, style: AppTheme.mono()),
                Text('${a.patientName} (${a.patientCode})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                Text(a.wardBed, style: const TextStyle(fontSize: 12.5)),
                Text(a.admitDate, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                Text(a.doctorName, style: const TextStyle(fontSize: 12.5)),
                StatusPill.fromStatus(a.status),
                a.status == 'Discharged'
                    ? const Text('Completed', style: TextStyle(fontSize: 12, color: AppColors.textMuted))
                    : s.can('patient.discharge')
                        ? TextButton(
                            onPressed: () async {
                              final ok = await confirmAction(
                                context,
                                title: 'Discharge ${a.patientName}?',
                                message: 'This releases ${a.wardBed} and moves the patient back to OPD status.',
                                confirmLabel: 'Discharge',
                              );
                              if (ok) {
                                s.dischargeAdmission(a.id);
                                if (mounted) showToast(context, '${a.patientName} discharged');
                              }
                            },
                            child: const Text('Discharge'),
                          )
                        : const Text('-', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ];
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _openPatientDrawer(BuildContext context, {Patient? existing}) {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final nicCtrl = TextEditingController(text: existing?.nic ?? '');
    final ageCtrl = TextEditingController(text: existing != null ? '${existing.ageYears}' : '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '+94 77 ');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final allergyCtrl = TextEditingController(text: existing?.allergies ?? '');
    String gender = existing?.gender ?? 'Female';
    String blood = existing?.bloodGroup ?? 'O+';

    showSlideOverDrawer(
      context: context,
      title: existing == null ? 'Register New Patient' : 'Edit Patient (${existing.code})',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Full Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(controller: nameCtrl),
            const SizedBox(height: 14),
            const Text('NIC Number', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(controller: nicCtrl),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: TextField(controller: ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age'))),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: gender,
                    items: const ['Female', 'Male', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (v) => setModalState(() => gender = v ?? 'Female'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: blood,
                    items: const ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'].map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                    onChanged: (v) => setModalState(() => blood = v ?? 'O+'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone'))),
              ],
            ),
            const SizedBox(height: 14),
            TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Residential Address')),
            const SizedBox(height: 14),
            TextField(controller: allergyCtrl, decoration: const InputDecoration(labelText: 'Known Allergies (optional)')),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  if (existing == null) {
                    widget.state.registerPatient(
                      fullName: nameCtrl.text.trim(),
                      nic: nicCtrl.text.trim(),
                      ageYears: int.tryParse(ageCtrl.text) ?? 30,
                      gender: gender,
                      bloodGroup: blood,
                      phone: phoneCtrl.text.trim(),
                      address: addressCtrl.text.trim(),
                      allergies: allergyCtrl.text.trim(),
                    );
                  } else {
                    widget.state.updatePatient(existing.copyWith(
                      fullName: nameCtrl.text.trim(),
                      nic: nicCtrl.text.trim(),
                      ageYears: int.tryParse(ageCtrl.text) ?? existing.ageYears,
                      gender: gender,
                      bloodGroup: blood,
                      phone: phoneCtrl.text.trim(),
                      address: addressCtrl.text.trim(),
                      allergies: allergyCtrl.text.trim().isEmpty ? null : allergyCtrl.text.trim(),
                    ));
                  }
                  Navigator.of(ctx).pop();
                },
                child: Text(existing == null ? 'Register Patient' : 'Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openUploadDrawer(BuildContext context) {
    PickedDeviceFile? picked;
    String cat = 'Lab Report';
    String? errorMsg;

    showSlideOverDrawer(
      context: context,
      title: 'Upload Patient Document',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Patient: ${_selectedPatient.fullName} (${_selectedPatient.code})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            InkWell(
              onTap: () async {
                final file = await pickFileFromDevice();
                if (file != null) {
                  setModalState(() {
                    picked = file;
                    errorMsg = null;
                  });
                }
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: picked != null ? AppColors.primary : AppColors.border),
                ),
                child: Column(
                  children: [
                    Icon(
                      picked != null ? Icons.description_outlined : Icons.upload_file_outlined,
                      size: 28,
                      color: picked != null ? AppColors.primary : AppColors.textMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      picked != null ? picked!.name : 'Click to choose file from device',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: picked != null ? AppColors.ink : AppColors.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      picked != null ? '${picked!.sizeLabel} · Ready to attach' : 'Supports PDF, PNG, JPG, DOC, DOCX',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            if (errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(errorMsg!, style: const TextStyle(fontSize: 12, color: AppColors.dangerText)),
            ],
            const SizedBox(height: 16),
            const Text('Document Category', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: cat,
              items: const ['Lab Report', 'Cardiology', 'X-Ray / Scan', 'Referral Letter'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setModalState(() => cat = v ?? 'Lab Report'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (picked == null) {
                    setModalState(() => errorMsg = 'Please choose a file from your device first.');
                    return;
                  }
                  widget.state.addPatientDocument(
                    _selectedPatient.code,
                    picked!.name,
                    cat,
                    bytes: picked!.bytes,
                    mimeType: picked!.mimeType,
                    sizeLabel: picked!.sizeLabel,
                  );
                  Navigator.of(ctx).pop();
                },
                child: const Text('Attach Document'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAdmitDrawer(BuildContext context) {
    String patientCode = widget.state.patients.first.code;
    String ward = 'Ward 4A';
    final bedCtrl = TextEditingController(text: 'Bed 14');
    String doctor = widget.state.doctors.first.fullName;

    showSlideOverDrawer(
      context: context,
      title: 'Admit Patient',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              value: patientCode,
              items: widget.state.patients.map((p) => DropdownMenuItem(value: p.code, child: Text('${p.fullName} (${p.code})'))).toList(),
              onChanged: (v) => setModalState(() => patientCode = v ?? patientCode),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: ward,
              items: const ['Ward 4A', 'Ward 4B', 'ICU', 'Emergency Obs.'].map((w) => DropdownMenuItem(value: w, child: Text(w))).toList(),
              onChanged: (v) => setModalState(() => ward = v ?? ward),
            ),
            const SizedBox(height: 14),
            TextField(controller: bedCtrl, decoration: const InputDecoration(labelText: 'Bed Number')),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: doctor,
              items: widget.state.doctors.map((d) => DropdownMenuItem(value: d.fullName, child: Text('${d.fullName} (${d.department})'))).toList(),
              onChanged: (v) => setModalState(() => doctor = v ?? doctor),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.state.admitPatient(patientCode, ward, bedCtrl.text.trim(), doctor);
                  Navigator.of(ctx).pop();
                },
                child: const Text('Confirm Admission'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
