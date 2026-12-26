import 'package:flutter/material.dart';
import '../models/hms_models.dart';
import '../services/pdf_service.dart';
import '../services/web_file_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class LaboratoryScreen extends StatefulWidget {
  final AppState state;

  const LaboratoryScreen({super.key, required this.state});

  @override
  State<LaboratoryScreen> createState() => _LaboratoryScreenState();
}

class _LaboratoryScreenState extends State<LaboratoryScreen> {
  static const _pageSize = 8;
  final _searchCtrl = TextEditingController();
  String _category = 'All Categories';
  String _status = 'All Statuses';
  int _selectedId = 1;
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = s.labTests.where((t) {
      final matchQ = q.isEmpty ||
          t.code.toLowerCase().contains(q) ||
          t.patientName.toLowerCase().contains(q) ||
          t.testName.toLowerCase().contains(q);
      final matchCat = _category == 'All Categories' || t.category == _category;
      final matchSt = _status == 'All Statuses' || t.status == _status;
      return matchQ && matchCat && matchSt;
    }).toList();

    final selected = s.labTests.firstWhere((t) => t.id == _selectedId, orElse: () => s.labTests.first);
    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();

    return AppShell(
      state: s,
      headerTitle: 'Laboratory',
      primaryAction: s.can('lab.request')
          ? ElevatedButton(
              onPressed: () => _openRequestDrawer(context),
              child: const Text('+ New Test Request'),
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
                      const Text('Diagnostic Test Requests', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 8,
                        children: [
                          CountChip(label: 'Today ${s.todayLabCount}'),
                          CountChip(label: 'Collection ${s.collectionLabCount}', bg: AppColors.warningBg, fg: AppColors.warningText),
                          CountChip(label: 'Analysis ${s.analysisLabCount}', bg: AppColors.infoBg, fg: AppColors.infoText),
                          CountChip(label: 'Completed ${s.completedLabCount}', bg: AppColors.successBg, fg: AppColors.successText),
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
                            prefixIcon: Icon(Icons.search, size: 18, color: AppColors.textMuted),
                            hintText: 'Search by Lab ID, Patient ID, Name, or Test...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          value: _category,
                          items: const ['All Categories', 'Biochemistry', 'Hematology', 'Microbiology']
                              .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) => setState(() => _category = v ?? 'All Categories'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          value: _status,
                          items: const ['All Statuses', 'Completed', 'In Analysis', 'Pending Collection']
                              .map((st) => DropdownMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) => setState(() => _status = v ?? 'All Statuses'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(onPressed: () => setState(() {}), child: const Text('Filter')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppDataTable(
                    columns: const [
                      TableCol('Lab ID & Time', flex: 2),
                      TableCol('Patient', flex: 3),
                      TableCol('Requested Test', flex: 3),
                      TableCol('Ordered By', flex: 2),
                      TableCol('Status', flex: 3),
                      TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
                    ],
                    selectedIndex: (() {
                      final i = pageItems.indexWhere((t) => t.id == selected.id);
                      return i >= 0 ? i : null;
                    })(),
                    onRowTap: (idx) => setState(() => _selectedId = pageItems[idx].id),
                    rows: pageItems.map((t) {
                      return [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(t.code, style: AppTheme.mono()),
                            Text(t.dateTimeLabel, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(t.patientName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            Text(t.patientCode, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(t.testName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            Text(formatLkr(t.feeLkr), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(t.doctorName, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            Text(
                              t.invoiceNo,
                              style: AppTheme.mono(
                                size: 11,
                                weight: FontWeight.w400,
                                color: t.invoiceNo.startsWith('INV') ? AppColors.primary : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        StatusPill.fromStatus(t.status),
                        t.status == 'Pending Collection' && s.can('lab.collect')
                            ? TextButton(
                                onPressed: () {
                                  s.collectLabSample(t.id);
                                  showToast(context, 'Sample collected for ${t.code}');
                                },
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                child: const Text('Collect', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              )
                            : t.status == 'In Analysis' && s.can('lab.result')
                                ? TextButton(
                                    onPressed: () => _openResultDrawer(context, t),
                                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                    child: const Text('Enter Result', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  )
                                : TextButton(
                                    onPressed: () => setState(() => _selectedId = t.id),
                                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                    child: const Text('Result', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  ),
                      ];
                    }).toList(),
                  ),
                  PaginationFooter(
                    summary: filtered.isEmpty
                        ? 'No matching lab requests'
                        : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${s.todayLabCount} requests today',
                    currentPage: safePage,
                    totalPages: totalPages,
                    onPageChanged: (p) => setState(() => _page = p),
                  ),
                ],
              ),
            ),
        side: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Selected Lab Result Preview', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(selected.code, style: AppTheme.mono()),
                    ],
                  ),
                  const Divider(height: 18),
                  Text('${selected.patientName} (${selected.patientCode})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    '${selected.testName} · Sample ${selected.sampleCode ?? 'Pending'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  if (selected.parameters.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Awaiting diagnostic result entry.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    )
                  else
                    ...selected.parameters.map((p) => Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.rowDivider))),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  Text(p.refRange, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                ],
                              ),
                              Text(
                                p.value,
                                style: AppTheme.mono(
                                  size: 12,
                                  color: p.isHigh ? AppColors.warningText : AppColors.successText,
                                ),
                              ),
                            ],
                          ),
                        )),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (s.can('lab.result')) ...[
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _openResultDrawer(context, selected),
                            child: const Text('Edit Result'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final patient = s.patients.cast<Patient?>().firstWhere(
                                  (p) => p?.code == selected.patientCode,
                                  orElse: () => null,
                                );
                            final pdfBytes = await PdfService.buildLabReportPdf(
                              test: selected,
                              patient: patient,
                              issuedBy: s.session?.fullName ?? 'Laboratory Staff',
                            );
                            openOrPrintPdf(pdfBytes, '${selected.code}_Report.pdf');
                          },
                          child: const Text('PDF Report'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      ),
    );
  }

  void _openRequestDrawer(BuildContext context) {
    final s = widget.state;
    String patientCode = s.patients.first.code;
    String doctorName = s.currentDoctorName ?? s.doctors.first.fullName;
    final testCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '1500');
    String cat = 'Hematology';
    String? testError;

    showSlideOverDrawer(
      context: context,
      title: 'New Laboratory Test Request',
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
                label: 'Ordering Doctor',
                child: Text(s.currentDoctorName!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              )
            else
              FormFieldBlock(
                label: 'Ordering Doctor',
                required: true,
                child: DropdownButtonFormField<String>(
                  value: doctorName,
                  items: s.doctors.map((d) => DropdownMenuItem(value: d.fullName, child: Text(d.fullName))).toList(),
                  onChanged: (v) => setModalState(() => doctorName = v ?? doctorName),
                ),
              ),
            FormFieldBlock(
              label: 'Test Panel Name',
              required: true,
              error: testError,
              child: TextField(
                controller: testCtrl,
                decoration: const InputDecoration(hintText: 'e.g. Full Blood Count (FBC)'),
                onChanged: (_) {
                  if (testError != null) setModalState(() => testError = null);
                },
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: FormFieldBlock(
                    label: 'Category',
                    child: DropdownButtonFormField<String>(
                      value: cat,
                      items: const ['Biochemistry', 'Hematology', 'Microbiology'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (v) => setModalState(() => cat = v ?? cat),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FormFieldBlock(
                    label: 'Fee (LKR)',
                    child: TextField(controller: feeCtrl, keyboardType: TextInputType.number),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (testCtrl.text.trim().isEmpty) {
                    setModalState(() => testError = 'Enter a test panel name.');
                    return;
                  }
                  s.requestLabTest(
                    patientCode: patientCode,
                    doctorName: doctorName,
                    testName: testCtrl.text.trim(),
                    category: cat,
                    feeLkr: double.tryParse(feeCtrl.text) ?? 1500,
                  );
                  Navigator.of(ctx).pop();
                  showToast(context, 'Lab test request submitted');
                },
                child: const Text('Submit Lab Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openResultDrawer(BuildContext context, LabTest test) {
    final params = List<LabParameter>.from(
      test.parameters.isNotEmpty
          ? test.parameters
          : [const LabParameter(name: '', refRange: 'Ref: Normal', value: '')],
    );
    final nameCtrls = params.map((p) => TextEditingController(text: p.name)).toList();
    final refCtrls = params.map((p) => TextEditingController(text: p.refRange)).toList();
    final valCtrls = params.map((p) => TextEditingController(text: p.value)).toList();
    final flags = params.map((p) => p.isHigh).toList();
    String? errMsg;

    showSlideOverDrawer(
      context: context,
      title: 'Enter Lab Results (${test.code})',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${test.patientName} · ${test.testName}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ...List.generate(nameCtrls.length, (i) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Parameter ${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        if (nameCtrls.length > 1)
                          IconButton(
                            tooltip: 'Remove parameter',
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                            onPressed: () => setModalState(() {
                              nameCtrls.removeAt(i);
                              refCtrls.removeAt(i);
                              valCtrls.removeAt(i);
                              flags.removeAt(i);
                            }),
                            icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.dangerText),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(controller: nameCtrls[i], decoration: const InputDecoration(hintText: 'Parameter (e.g. Troponin-I)')),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: valCtrls[i], decoration: const InputDecoration(hintText: 'Result (e.g. 0.01 ng/mL)'))),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(controller: refCtrls[i], decoration: const InputDecoration(hintText: 'Ref: < 0.04 ng/mL'))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Checkbox(
                          value: flags[i],
                          onChanged: (v) => setModalState(() => flags[i] = v ?? false),
                        ),
                        const Text('Flag as High / Abnormal', style: TextStyle(fontSize: 12, color: AppColors.warningText)),
                      ],
                    ),
                  ],
                ),
              );
            }),
            OutlinedButton.icon(
              onPressed: () => setModalState(() {
                nameCtrls.add(TextEditingController());
                refCtrls.add(TextEditingController(text: 'Ref: Normal'));
                valCtrls.add(TextEditingController());
                flags.add(false);
              }),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Parameter'),
            ),
            if (errMsg != null) ...[
              const SizedBox(height: 8),
              Text(errMsg!, style: const TextStyle(fontSize: 12, color: AppColors.dangerText)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final out = <LabParameter>[];
                  for (var i = 0; i < nameCtrls.length; i++) {
                    if (nameCtrls[i].text.trim().isNotEmpty && valCtrls[i].text.trim().isNotEmpty) {
                      out.add(LabParameter(
                        name: nameCtrls[i].text.trim(),
                        refRange: refCtrls[i].text.trim().isEmpty ? 'Ref: Standard' : refCtrls[i].text.trim(),
                        value: valCtrls[i].text.trim(),
                        isHigh: flags[i],
                      ));
                    }
                  }
                  if (out.isEmpty) {
                    setModalState(() => errMsg = 'Enter at least one parameter name and value.');
                    return;
                  }
                  widget.state.publishLabResult(test.id, out);
                  Navigator.of(ctx).pop();
                  showToast(context, 'Published ${out.length} result(s) for ${test.code}');
                },
                child: const Text('Verify & Publish Lab Results'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
