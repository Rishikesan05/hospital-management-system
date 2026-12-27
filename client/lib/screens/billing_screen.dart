import 'package:flutter/material.dart';
import '../services/pdf_service.dart';
import '../services/web_file_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class BillingScreen extends StatefulWidget {
  final AppState state;

  const BillingScreen({super.key, required this.state});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  static const _pageSize = 8;
  final _searchCtrl = TextEditingController();
  final _amountCtrl = TextEditingController(text: '10250.00');
  String _statusFilter = 'All Statuses';
  String _paymentMethod = 'Cash';
  int _selectedInvoiceId = 1;
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = s.invoices.where((i) {
      final matchQ = q.isEmpty ||
          i.invoiceNo.toLowerCase().contains(q) ||
          i.patientName.toLowerCase().contains(q) ||
          i.patientCode.toLowerCase().contains(q);
      final matchSt = _statusFilter == 'All Statuses' || i.status == _statusFilter;
      return matchQ && matchSt;
    }).toList();

    final selected = s.invoices.firstWhere((i) => i.id == _selectedInvoiceId, orElse: () => s.invoices.first);
    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();

    return AppShell(
      state: s,
      headerTitle: 'Billing & Payments',
      primaryAction: ElevatedButton(
        onPressed: () => _openNewInvoiceDrawer(context),
        child: const Text('+ New Invoice'),
      ),
      body: SplitLayout(
        main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Invoices', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 8,
                        children: [
                          CountChip(label: 'Today ${s.todayInvoicesCount}'),
                          CountChip(label: 'Paid ${s.paidInvoicesCount}', bg: AppColors.successBg, fg: AppColors.successText),
                          CountChip(label: 'Pending ${s.pendingInvoicesCount}', bg: AppColors.warningBg, fg: AppColors.warningText),
                          CountChip(label: 'Partial ${s.partialInvoicesCount}', bg: AppColors.dangerBg, fg: AppColors.dangerText),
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
                            hintText: 'Search by Invoice ID, Patient ID, or Name...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 145,
                        child: DropdownButtonFormField<String>(
                          value: _statusFilter,
                          items: const ['All Statuses', 'Pending', 'Paid', 'Partial']
                              .map((st) => DropdownMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) => setState(() => _statusFilter = v ?? 'All Statuses'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(onPressed: () => setState(() {}), child: const Text('Search')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppDataTable(
                    columns: const [
                      TableCol('Invoice ID', flex: 3),
                      TableCol('Patient', flex: 4),
                      TableCol('Services', flex: 3),
                      TableCol('Total', flex: 3),
                      TableCol('Status', flex: 3),
                      TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
                    ],
                    selectedIndex: (() {
                      final i = pageItems.indexWhere((inv) => inv.id == selected.id);
                      return i >= 0 ? i : null;
                    })(),
                    onRowTap: (idx) {
                      final inv = pageItems[idx];
                      setState(() {
                        _selectedInvoiceId = inv.id;
                        _amountCtrl.text = inv.balanceDue.toStringAsFixed(2);
                      });
                    },
                    rows: pageItems.map((inv) {
                      final statusLabel = inv.status == 'Paid' && inv.paymentMode != null
                          ? 'Paid (${inv.paymentMode})'
                          : inv.status == 'Partial'
                              ? 'Due ${inv.balanceDue.toStringAsFixed(0)}'
                              : inv.status;
                      return [
                        Text(inv.invoiceNo, style: AppTheme.mono()),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(inv.patientName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            Text(inv.patientCode, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                          ],
                        ),
                        Text(inv.servicesSummary, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        Text(formatLkr(inv.totalLkr), softWrap: false, style: AppTheme.mono(size: 12, color: AppColors.ink)),
                        StatusPill.fromStatus(statusLabel),
                        TextButton(
                          onPressed: () async {
                            setState(() {
                              _selectedInvoiceId = inv.id;
                              _amountCtrl.text = inv.balanceDue.toStringAsFixed(2);
                            });
                            if (inv.status == 'Paid') {
                              final pdfBytes = await PdfService.buildReceiptPdf(
                                invoice: inv,
                                issuedBy: s.session?.fullName ?? 'Accountant',
                              );
                              openOrPrintPdf(pdfBytes, '${inv.invoiceNo}_Receipt.pdf');
                            }
                          },
                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                          child: Text(
                            inv.status == 'Paid' ? 'Receipt' : 'Collect',
                            softWrap: false,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ];
                    }).toList(),
                  ),
                  PaginationFooter(
                    summary: filtered.isEmpty
                        ? 'No matching invoices'
                        : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${s.todayInvoicesCount} invoices today',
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
                          const Text('Payment Entry', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          Text(selected.invoiceNo, style: AppTheme.mono()),
                        ],
                      ),
                      const Divider(height: 18),
                      Text('${selected.patientName} (${selected.patientCode})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      ...selected.lines.map((line) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(line.label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
                                Text(formatLkr(line.amountLkr), style: AppTheme.mono(size: 12, weight: FontWeight.w500, color: AppColors.ink)),
                              ],
                            ),
                          )),
                      const Divider(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Due', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          Text(formatLkr(selected.balanceDue), style: AppTheme.mono(size: 14, weight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text('Payment Method', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: _paymentMethod,
                        items: const ['Cash', 'Card', 'Bank Transfer', 'Insurance']
                            .map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (v) => setState(() => _paymentMethod = v ?? 'Cash'),
                      ),
                      const SizedBox(height: 12),
                      const Text('Amount Received (LKR)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      TextField(controller: _amountCtrl, keyboardType: TextInputType.number),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: selected.balanceDue <= 0
                              ? null
                              : () async {
                                  final amt = double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;
                                  final receipt = s.recordPayment(selected.id, amt, _paymentMethod);
                                  if (receipt != null) {
                                    final updatedInv = s.invoices.firstWhere((i) => i.id == selected.id, orElse: () => selected);
                                    final pdfBytes = await PdfService.buildReceiptPdf(
                                      invoice: updatedInv,
                                      receipt: receipt,
                                      issuedBy: s.session?.fullName ?? 'Accountant',
                                    );
                                    openOrPrintPdf(pdfBytes, '${receipt.receiptNo}.pdf', triggerPrint: true);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Payment recorded · Official Receipt ${receipt.receiptNo} sent to printer.')),
                                      );
                                    }
                                  }
                                },
                          child: const Text('Record Payment & Print Receipt'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Recent Receipts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const Divider(height: 16),
                      ...s.receipts.take(4).map((r) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.patientName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    Text('${r.receiptNo} · ${r.method}', style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                                  ],
                                ),
                                Text(formatLkrCompact(r.amountLkr), style: AppTheme.mono(size: 12, color: AppColors.successText)),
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

  void _openNewInvoiceDrawer(BuildContext context) {
    final s = widget.state;
    String patientCode = s.patients.first.code;
    final initial = s.estimatePatientCharges(patientCode);
    final consultCtrl = TextEditingController(text: initial.consultFee.toStringAsFixed(0));
    final labCtrl = TextEditingController(text: initial.labFee.toStringAsFixed(0));
    final rxCtrl = TextEditingController(text: initial.pharmacyFee.toStringAsFixed(0));
    final admCtrl = TextEditingController(text: '0');
    String? err;

    showSlideOverDrawer(
      context: context,
      title: 'Generate New Invoice',
      body: StatefulBuilder(
        builder: (ctx, setModalState) {
          final total = (double.tryParse(consultCtrl.text) ?? 0) +
              (double.tryParse(labCtrl.text) ?? 0) +
              (double.tryParse(rxCtrl.text) ?? 0) +
              (double.tryParse(admCtrl.text) ?? 0);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FormFieldBlock(
                label: 'Patient (auto-pulls pending charges)',
                required: true,
                child: DropdownButtonFormField<String>(
                  value: patientCode,
                  items: s.patients.map((p) => DropdownMenuItem(value: p.code, child: Text('${p.fullName} (${p.code})'))).toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    final est = s.estimatePatientCharges(v);
                    setModalState(() {
                      patientCode = v;
                      consultCtrl.text = est.consultFee.toStringAsFixed(0);
                      labCtrl.text = est.labFee.toStringAsFixed(0);
                      rxCtrl.text = est.pharmacyFee.toStringAsFixed(0);
                      err = null;
                    });
                  },
                ),
              ),
              FormFieldBlock(
                label: 'Consultation Charges (LKR)',
                child: TextField(controller: consultCtrl, keyboardType: TextInputType.number, onChanged: (_) => setModalState(() {})),
              ),
              FormFieldBlock(
                label: 'Laboratory Charges (LKR)',
                child: TextField(controller: labCtrl, keyboardType: TextInputType.number, onChanged: (_) => setModalState(() {})),
              ),
              FormFieldBlock(
                label: 'Pharmacy Charges (LKR)',
                child: TextField(controller: rxCtrl, keyboardType: TextInputType.number, onChanged: (_) => setModalState(() {})),
              ),
              FormFieldBlock(
                label: 'Admission Charges (LKR)',
                child: TextField(controller: admCtrl, keyboardType: TextInputType.number, onChanged: (_) => setModalState(() {})),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Invoice Total', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(formatLkr(total), style: AppTheme.mono(size: 14, weight: FontWeight.w700, color: AppColors.primary)),
                  ],
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(fontSize: 12, color: AppColors.dangerText)),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (total <= 0) {
                      setModalState(() => err = 'Enter at least one charge greater than 0.');
                      return;
                    }
                    s.createInvoice(
                      patientCode: patientCode,
                      consultFee: double.tryParse(consultCtrl.text) ?? 0,
                      labFee: double.tryParse(labCtrl.text) ?? 0,
                      pharmacyFee: double.tryParse(rxCtrl.text) ?? 0,
                      admissionFee: double.tryParse(admCtrl.text) ?? 0,
                    );
                    Navigator.of(ctx).pop();
                    showToast(context, 'Invoice generated (${formatLkr(total)})');
                  },
                  child: const Text('Generate Invoice'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
