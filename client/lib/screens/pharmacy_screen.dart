import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class PharmacyScreen extends StatefulWidget {
  final AppState state;

  const PharmacyScreen({super.key, required this.state});

  @override
  State<PharmacyScreen> createState() => _PharmacyScreenState();
}

class _PharmacyScreenState extends State<PharmacyScreen> {
  static const _pageSize = 8;
  final _searchCtrl = TextEditingController();
  String _rxFilter = 'All Prescriptions';
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = s.prescriptions.where((rx) {
      final matchQ = q.isEmpty ||
          rx.code.toLowerCase().contains(q) ||
          rx.patientName.toLowerCase().contains(q) ||
          rx.doctorName.toLowerCase().contains(q);
      final matchSt = _rxFilter == 'All Prescriptions' || rx.status == _rxFilter;
      return matchQ && matchSt;
    }).toList();

    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();

    return AppShell(
      state: s,
      headerTitle: 'Pharmacy',
      primaryAction: ElevatedButton(
        onPressed: () => _openAddMedicineDrawer(context),
        child: const Text('+ Add Medicine'),
      ),
      body: SplitLayout(
        main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Prescription Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 8,
                        children: [
                          CountChip(label: 'Active Rx ${s.activeRxCount}'),
                          CountChip(label: 'Dispensed ${s.dispensedRxCount}', bg: AppColors.successBg, fg: AppColors.successText),
                          CountChip(label: 'Low Stock ${s.lowStockCount}', bg: AppColors.warningBg, fg: AppColors.warningText),
                          CountChip(label: 'Expiring Soon ${s.expiringSoonCount}', bg: AppColors.dangerBg, fg: AppColors.dangerText),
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
                            hintText: 'Search by Rx ID, Patient ID, Name, or Medicine...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 165,
                        child: DropdownButtonFormField<String>(
                          value: _rxFilter,
                          items: const ['All Prescriptions', 'Ready to Dispense', 'Dispensed']
                              .map((st) => DropdownMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) => setState(() => _rxFilter = v ?? 'All Prescriptions'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(onPressed: () => setState(() {}), child: const Text('Search')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppDataTable(
                    columns: const [
                      TableCol('Rx ID', flex: 2),
                      TableCol('Patient', flex: 3),
                      TableCol('Doctor & Invoice', flex: 3),
                      TableCol('Amount', flex: 2),
                      TableCol('Status', flex: 3),
                      TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
                    ],
                    rows: pageItems.map((rx) {
                      return [
                        Text(rx.code, style: AppTheme.mono()),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(rx.patientName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            Text(rx.patientCode, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(rx.doctorName, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            Text(rx.invoiceNo, style: AppTheme.mono(size: 11, weight: FontWeight.w400)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(formatLkr(rx.amountLkr), style: AppTheme.mono(size: 12, color: AppColors.ink)),
                            Text('${rx.medCount} Meds', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                          ],
                        ),
                        StatusPill.fromStatus(rx.status),
                        rx.status == 'Ready to Dispense'
                            ? TextButton(
                                onPressed: () {
                                  s.dispensePrescription(rx.id);
                                  showToast(context, '${rx.code} dispensed and stock deducted');
                                },
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                child: const Text('Dispense', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              )
                            : TextButton(
                                onPressed: () => showToast(context, '${rx.code} dispensed to ${rx.patientName}'),
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                child: const Text('View', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ),
                      ];
                    }).toList(),
                  ),
                  PaginationFooter(
                    summary: filtered.isEmpty
                        ? 'No matching prescriptions'
                        : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${s.activeRxCount} prescriptions',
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
                      const Text('Stock & Expiry', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text('${122 + s.inventory.length} SKUs', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                  const Divider(height: 18),
                  ...s.inventory.map((m) {
                    final badge = m.isExpiringSoon
                        ? 'Expiring'
                        : m.isLowStock
                            ? 'Low Stock'
                            : 'In Stock';
                    final sub = m.isExpiringSoon
                        ? 'Exp: ${m.expiryLabel} · ${m.batchNo}'
                        : m.isLowStock
                            ? '${m.stockQty} / ${m.minStock} ${m.unit} · ${m.batchNo}'
                            : '${m.stockQty} ${m.unit} · ${m.batchNo}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(sub, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusPill.fromStatus(badge),
                          const SizedBox(width: 6),
                          TextButton(
                            onPressed: () => _openRestockDrawer(context, m.id, m.name, m.batchNo, m.unit),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Restock', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
      ),
    );
  }

  void _openRestockDrawer(BuildContext context, int medId, String name, String batchNo, String unit) {
    final qtyCtrl = TextEditingController(text: '200');
    final batchCtrl = TextEditingController(text: batchNo);
    String? err;

    showSlideOverDrawer(
      context: context,
      title: 'Restock $name',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FormFieldBlock(
              label: 'Quantity to Add ($unit)',
              required: true,
              error: err,
              child: TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) {
                  if (err != null) setModalState(() => err = null);
                },
              ),
            ),
            FormFieldBlock(
              label: 'Batch Number',
              child: TextField(controller: batchCtrl),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                  if (qty <= 0) {
                    setModalState(() => err = 'Enter a positive quantity.');
                    return;
                  }
                  widget.state.restockMedicine(medId, qty, batchNo: batchCtrl.text.trim());
                  Navigator.of(ctx).pop();
                  showToast(context, 'Restocked $name (+$qty $unit)');
                },
                child: const Text('Confirm Restock'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddMedicineDrawer(BuildContext context) {
    final nameCtrl = TextEditingController();
    final batchCtrl = TextEditingController(text: 'B-2611');
    final qtyCtrl = TextEditingController(text: '500');
    final priceCtrl = TextEditingController(text: '35');
    final expCtrl = TextEditingController(text: 'Nov 2028');

    showSlideOverDrawer(
      context: context,
      title: 'Add Medicine Stock',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Medicine Name & Strength', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'e.g., Losartan 50mg')),
          const SizedBox(height: 14),
          const Text('Batch Number', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextField(controller: batchCtrl),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock Qty'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Unit Price (LKR)'))),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Expiry Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextField(controller: expCtrl),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                widget.state.addMedicineStock(
                  name: nameCtrl.text.trim(),
                  batchNo: batchCtrl.text.trim(),
                  qty: int.tryParse(qtyCtrl.text) ?? 100,
                  unit: 'Tabs',
                  expiryLabel: expCtrl.text.trim(),
                  priceLkr: double.tryParse(priceCtrl.text) ?? 20,
                );
                Navigator.of(context).pop();
              },
              child: const Text('Save Inventory Batch'),
            ),
          ),
        ],
      ),
    );
  }
}
