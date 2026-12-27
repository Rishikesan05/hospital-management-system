import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/pdf_service.dart';
import '../services/web_file_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class ReportsScreen extends StatefulWidget {
  final AppState state;

  const ReportsScreen({super.key, required this.state});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _tabIndex = 0; // 0 = Reports, 1 = Audit & Backups
  String _category = 'All Report Categories';

  @override
  Widget build(BuildContext context) {
    final s = widget.state;

    return AppShell(
      state: s,
      headerTitle: 'Reports',
      primaryAction: ElevatedButton(
        onPressed: () => _exportExecutivePdf(s),
        child: const Text('Export Report'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (s.isAdmin) ...[
            SegmentedTabs(
              tabs: const ['Reports', 'Audit & Backups'],
              activeIndex: _tabIndex,
              onChanged: (i) => setState(() => _tabIndex = i),
            ),
            const SizedBox(height: 18),
          ],
          if (_tabIndex == 1 && s.isAdmin) _buildAuditTab(s) else _buildReportsTab(context),
        ],
      ),
    );
  }

  Future<void> _exportExecutivePdf(AppState s) async {
    final numFmt = NumberFormat('#,##0', 'en_US');
    final pdfBytes = await PdfService.buildHospitalReportPdf(
      reportTitle: 'SLTCARE Hospital Executive Report',
      period: 'Monthly Summary - ${s.todayFullDate}',
      kpis: {
        'Total Patients': numFmt.format(s.totalPatientsCount),
        'Today Appointments': '${s.todayAppointmentsCount}',
        'Daily Revenue': formatLkrCompact(s.dailyRevenueLkr),
        'Pending Lab': '${s.pendingLabCount}',
      },
      headers: ['Module', 'Key Metric', 'Status'],
      rows: [
        ['Patient Management', '${numFmt.format(s.totalPatientsCount)} total | ${s.admittedPatientsCount} admitted', 'Active'],
        ['Appointments', '${s.todayAppointmentsCount} today (${s.doneAppointmentsCount} completed)', 'Active'],
        ['Billing & Revenue', '${formatLkrCompact(s.dailyRevenueLkr)} today (${s.paidInvoicesCount} paid)', 'Verified'],
        ['Laboratory', '${s.todayLabCount} requests (${s.completedLabCount} completed)', 'Active'],
        ['Pharmacy', '${s.activeRxCount} Rx | ${s.pharmacyAlertsCount} stock/expiry alerts', 'Monitored'],
        ['Staff Management', '${s.totalStaffCount} total | ${s.presentStaffCount} present today', 'Active'],
      ],
      issuedBy: s.session?.fullName ?? 'Administrator',
    );
    openOrPrintPdf(pdfBytes, 'SLTCARE_Executive_Report.pdf');
  }

  Future<void> _exportSingleReport(AppState s, String reportName, {required bool asCsv}) async {
    final rows = <List<String>>[];
    List<String> headers = ['ID', 'Name', 'Detail', 'Status'];

    if (reportName.contains('Patient')) {
      headers = ['Patient ID', 'Full Name', 'NIC', 'Age/Sex', 'Phone', 'Status'];
      for (final p in s.patients) {
        rows.add([p.code, p.fullName, p.nic, '${p.ageYears}Y ${p.gender}', p.phone, p.status]);
      }
    } else if (reportName.contains('Appointment')) {
      headers = ['Apt ID', 'Token', 'Patient', 'Doctor', 'Date & Slot', 'Status'];
      for (final a in s.appointments) {
        rows.add([a.code, a.token, a.patientName, a.doctorName, '${a.dateLabel} ${a.timeSlot}', a.status]);
      }
    } else if (reportName.contains('Revenue')) {
      headers = ['Invoice ID', 'Patient', 'Services', 'Total (LKR)', 'Paid (LKR)', 'Status'];
      for (final i in s.invoices) {
        rows.add([i.invoiceNo, i.patientName, i.servicesSummary, i.totalLkr.toStringAsFixed(2), i.paidLkr.toStringAsFixed(2), i.status]);
      }
    } else if (reportName.contains('Laboratory')) {
      headers = ['Lab ID', 'Patient', 'Test Name', 'Ordered By', 'Fee (LKR)', 'Status'];
      for (final t in s.labTests) {
        rows.add([t.code, t.patientName, t.testName, t.doctorName, t.feeLkr.toStringAsFixed(2), t.status]);
      }
    } else if (reportName.contains('Pharmacy')) {
      headers = ['Rx ID', 'Patient', 'Doctor', 'Invoice', 'Amount (LKR)', 'Status'];
      for (final r in s.prescriptions) {
        rows.add([r.code, r.patientName, r.doctorName, r.invoiceNo, r.amountLkr.toStringAsFixed(2), r.status]);
      }
    } else {
      headers = ['Employee ID', 'Name', 'Role', 'Department', 'Attendance'];
      for (final e in s.staffMembers) {
        rows.add([e.code, e.name, e.role, e.department, e.attendanceStatus]);
      }
    }

    final slug = reportName.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
    if (asCsv) {
      PdfService.exportCsv(fileName: 'SLTCARE_$slug.csv', headers: headers, rows: rows);
    } else {
      final pdfBytes = await PdfService.buildHospitalReportPdf(
        reportTitle: reportName,
        period: 'Generated ${s.todayFullDate}',
        kpis: {
          'Total Records': '${rows.length}',
          'Daily Revenue': formatLkrCompact(s.dailyRevenueLkr),
          'Total Patients': '${s.totalPatientsCount}',
        },
        headers: headers,
        rows: rows,
        issuedBy: s.session?.fullName ?? 'Administrator',
      );
      openOrPrintPdf(pdfBytes, 'SLTCARE_$slug.pdf');
    }
  }

  Widget _buildReportsTab(BuildContext context) {
    final s = widget.state;
    final numFmt = NumberFormat('#,##0', 'en_US');
    final allReports = [
      ('Patient', 'Patient Registration Report', '${numFmt.format(s.totalPatientsCount)} total · ${s.admittedPatientsCount} admitted', 'Current Month'),
      ('Appointment', 'Appointment Summary', '842 monthly · ${s.todayAppointmentsCount} today', 'Current Month'),
      ('Revenue', 'Revenue & Billing Report', '${formatLkrCompact(s.dailyRevenueLkr)} today · ${s.paidInvoicesCount} paid', 'Current Month'),
      ('Laboratory', 'Laboratory Test Volume', '${s.todayLabCount} today · ${s.completedLabCount} completed', 'Current Month'),
      ('Pharmacy', 'Pharmacy Dispensing & Stock', '${s.activeRxCount} Rx · ${s.pharmacyAlertsCount} stock/expiry alerts', 'Current Month'),
      ('Staff', 'Staff Attendance Summary', '${s.totalStaffCount} active · ${s.presentStaffCount} present today', 'Current Month'),
    ];
    final reports = allReports
        .where((r) => s.canViewReport(r.$1))
        .map((r) => (r.$2, r.$3, r.$4))
        .toList();

    final filtered = _category == 'All Report Categories'
        ? reports
        : reports.where((r) => r.$1.toLowerCase().contains(_category.split(' ').first.toLowerCase())).toList();

    return Column(
      children: [
        if (s.isAdmin || s.canViewReport('Revenue'))
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              children: [
                if (s.isAdmin) ...[
                  Expanded(child: KpiCard(title: 'Total Patients', value: numFmt.format(s.totalPatientsCount), subtitle: '${s.admittedPatientsCount} currently admitted', subtitleColor: AppColors.successText)),
                  const SizedBox(width: 16),
                  Expanded(child: KpiCard(title: "Today's Appointments", value: '${s.todayAppointmentsCount}', subtitle: '${s.doneAppointmentsCount} completed · ${s.waitingAppointmentsCount} waiting')),
                  const SizedBox(width: 16),
                ],
                Expanded(child: KpiCard(title: 'Today Revenue', value: formatLkrCompact(s.dailyRevenueLkr), subtitle: '${s.todayInvoicesCount} invoices · ${s.paidInvoicesCount} paid')),
                if (s.isAdmin) ...[
                  const SizedBox(width: 16),
                  Expanded(child: KpiCard(title: 'Lab & Rx Queue', value: '${s.todayLabCount + s.activeRxCount}', subtitle: '${s.todayLabCount} Lab · ${s.activeRxCount} Pharmacy')),
                ],
              ],
            ),
          ),
        SplitLayout(
          main: SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Hospital Report Summaries', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        Text(s.todayFullDate, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        SizedBox(
                          width: 210,
                          child: DropdownButtonFormField<String>(
                            value: _category,
                            items: const [
                              'All Report Categories',
                              'Patient Reports',
                              'Appointment Reports',
                              'Revenue Reports',
                              'Laboratory Reports',
                              'Pharmacy Reports',
                              'Staff Reports',
                            ].map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12)))).toList(),
                            onChanged: (v) => setState(() => _category = v ?? 'All Report Categories'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const CountChip(label: 'Current Month'),
                        const SizedBox(width: 12),
                        ElevatedButton(onPressed: () => setState(() {}), child: const Text('Filter')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      const EmptyState(message: 'No reports available for this category.')
                    else
                      AppDataTable(
                        columns: const [
                          TableCol('Report Type', flex: 3),
                          TableCol('Key Metric', flex: 3),
                          TableCol('Period', flex: 2),
                          TableCol('Export', flex: 2, alignment: Alignment.centerRight),
                        ],
                        rows: filtered.map((r) {
                          return [
                            Text(r.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            Text(r.$2, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            Text(r.$3, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () => _exportSingleReport(s, r.$1, asCsv: false),
                                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                  child: const Text('PDF', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                ),
                                TextButton(
                                  onPressed: () => _exportSingleReport(s, r.$1, asCsv: true),
                                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                  child: const Text('CSV', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ];
                        }).toList(),
                      ),
                  ],
                ),
              ),
          side: s.canViewReport('Revenue')
              ? SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Today Revenue Breakdown', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          Text(formatLkrCompact(s.dailyRevenueLkr), style: AppTheme.mono()),
                        ],
                      ),
                      const Divider(height: 20),
                      const _ProgressRow('Consultations & OPD', 'LKR 82,500', 0.34, AppColors.primary),
                      const _ProgressRow('Laboratory', 'LKR 68,200', 0.28, AppColors.successText),
                      const _ProgressRow('Pharmacy', 'LKR 52,800', 0.22, Color(0xFF0284C7)),
                      const _ProgressRow('Ward & Admissions', 'LKR 41,500', 0.17, AppColors.warningText),
                    ],
                  ),
                )
              : SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Access Scope', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const Divider(height: 20),
                      Text(
                        'Showing only ${s.session?.role ?? 'your role'} reports. Export any row as PDF or CSV.',
                        style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildAuditTab(AppState s) {
    return Column(
      children: [
        SurfaceCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Database Backup & Disaster Recovery', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(
                      'Daily: 02:00 ✓   ·   Weekly full: Sun 03:00 ✓   ·   Last restore point: ${s.lastBackupTimestamp}',
                      style: const TextStyle(fontSize: 12, color: AppColors.successText, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: s.runManualBackup,
                child: const Text('Run Backup Now'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('System Audit Log', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              AppDataTable(
                columns: const [
                  TableCol('Time', flex: 1),
                  TableCol('User', flex: 2),
                  TableCol('Role', flex: 2),
                  TableCol('Action', flex: 4),
                  TableCol('Record', flex: 2),
                  TableCol('Status', flex: 2, alignment: Alignment.centerRight),
                ],
                rows: s.auditLogs.take(12).map((log) {
                  return [
                    Text(log.time, style: AppTheme.mono(size: 12, weight: FontWeight.w400, color: AppColors.textSecondary)),
                    Text(log.user, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    Text(log.role, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    Text(log.action, style: const TextStyle(fontSize: 12, color: AppColors.ink)),
                    Text(log.recordRef, style: AppTheme.mono(size: 12)),
                    const StatusPill(label: 'Recorded', bg: AppColors.successBg, fg: AppColors.successText),
                  ];
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressRow extends StatelessWidget {
  final String label;
  final String amount;
  final double ratio;
  final Color color;

  const _ProgressRow(this.label, this.amount, this.ratio, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              Text(amount, style: AppTheme.mono(size: 12, color: AppColors.ink)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppColors.neutralBg,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
