import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  final AppState state;

  const DashboardScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final role = state.session?.role ?? 'Administrator';
    switch (role) {
      case 'Doctor':
        return _DoctorWorkspaceView(state: state);
      case 'Nurse':
        return _NurseDashboardView(state: state);
      case 'Receptionist':
        return _ReceptionistDashboardView(state: state);
      case 'Laboratory Staff':
        return _LabDashboardView(state: state);
      case 'Pharmacist':
        return _PharmacyDashboardView(state: state);
      case 'Accountant':
        return _AccountantDashboardView(state: state);
      default:
        return _AdminDashboardView(state: state);
    }
  }
}

class _AdminDashboardView extends StatelessWidget {
  final AppState state;

  const _AdminDashboardView({required this.state});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isTablet = width < 1024;
    final pendingLabs = state.labTests.where((l) => l.status != 'Completed').take(2).toList();
    final rxAlerts = state.inventory.where((m) => m.isLowStock || m.isExpiringSoon).take(4).toList();
    final numFmt = NumberFormat('#,##0', 'en_US');
    final totalPatientsStr = numFmt.format(state.totalPatientsCount);
    final opdStr = numFmt.format(state.opdPatientsCount);
    final alertsStr = state.pharmacyAlertsCount.toString().padLeft(2, '0');
    final revStr = formatLkrCompact(state.dailyRevenueLkr);

    return AppShell(
      state: state,
      headerTitle: 'Dashboard',
      primaryAction: ElevatedButton(
        onPressed: () => state.navigate(AppRoute.appointments),
        child: const Text('+ Book Appointment'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isTablet)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: KpiCard(title: 'Total Patients', value: totalPatientsStr, subtitle: '${state.admittedPatientsCount} currently admitted', subtitleColor: AppColors.successText)),
                    const SizedBox(width: 14),
                    Expanded(child: KpiCard(title: 'Today Appointments', value: '${state.todayAppointmentsCount}', subtitle: '${state.doneAppointmentsCount} done · ${state.inConsultAppointmentsCount} in · ${state.waitingAppointmentsCount} waiting · ${state.cancelledAppointmentsCount} canc')),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: KpiCard(title: 'Pending Lab Tests', value: '${state.pendingLabCount}', subtitle: '${state.collectionLabCount} collection · ${state.analysisLabCount} analysis', subtitleColor: AppColors.warningText)),
                    const SizedBox(width: 14),
                    Expanded(child: KpiCard(title: 'Today Revenue', value: revStr, subtitle: '${state.todayInvoicesCount} invoices (${state.paidInvoicesCount} paid · ${state.pendingInvoicesCount} pend · ${state.partialInvoicesCount} part)')),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(child: KpiCard(title: 'Total Patients', value: totalPatientsStr, subtitle: '${state.admittedPatientsCount} admitted · $opdStr OPD', subtitleColor: AppColors.successText)),
                const SizedBox(width: 16),
                Expanded(child: KpiCard(title: "Today's Appointments", value: '${state.todayAppointmentsCount}', subtitle: '${state.doneAppointmentsCount} done · ${state.inConsultAppointmentsCount} in · ${state.waitingAppointmentsCount} wait · ${state.cancelledAppointmentsCount} canc', valueColor: AppColors.primary)),
                const SizedBox(width: 16),
                Expanded(child: KpiCard(title: 'Pharmacy Alerts', value: alertsStr, subtitle: '${state.lowStockCount} low stock · ${state.expiringSoonCount} expiring', valueColor: AppColors.dangerText)),
                const SizedBox(width: 16),
                Expanded(child: KpiCard(title: 'Pending Lab Tests', value: '${state.pendingLabCount}', subtitle: '${state.collectionLabCount} collection · ${state.analysisLabCount} analysis', valueColor: AppColors.warningText)),
                const SizedBox(width: 16),
                Expanded(child: KpiCard(title: 'Daily Revenue', value: revStr, subtitle: '${state.todayInvoicesCount} invoices · ${state.paidInvoicesCount} paid', subtitleColor: AppColors.successText)),
              ],
            ),
          const SizedBox(height: 20),
          if (isTablet) ...[
            _appointmentsCard(compact: true),
            const SizedBox(height: 16),
            _wardCard(tabletGrid: true),
            const SizedBox(height: 16),
            _pharmacyAlertsCard(rxAlerts, tabletGrid: true),
          ] else
            SplitLayout(
              main: _appointmentsCard(compact: false),
              side: Column(
                children: [
                  _pendingLabCard(pendingLabs),
                  const SizedBox(height: 16),
                  _pharmacyAlertsCard(rxAlerts, tabletGrid: false),
                  const SizedBox(height: 16),
                  _wardCard(tabletGrid: false),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _appointmentsCard({required bool compact}) {
    final rows = state.appointments.take(compact ? 3 : 8).toList();
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Today's Appointments", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
              TextButton(
                onPressed: () => state.navigate(AppRoute.appointments),
                child: Text(compact ? 'View All →' : 'View all ${state.todayAppointmentsCount} →'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppDataTable(
            columns: compact
                ? const [
                    TableCol('Token', flex: 2),
                    TableCol('Patient', flex: 4),
                    TableCol('Doctor', flex: 4),
                    TableCol('Status', flex: 3, alignment: Alignment.centerRight),
                  ]
                : const [
                    TableCol('Token', flex: 2),
                    TableCol('Patient', flex: 4),
                    TableCol('Doctor & Department', flex: 6),
                    TableCol('Time', flex: 2),
                    TableCol('Status', flex: 3, alignment: Alignment.centerRight),
                  ],
            rows: rows.map((a) {
              if (compact) {
                return [
                  Text(a.token, style: AppTheme.mono(size: 12)),
                  Text(a.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  Text(a.doctorName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  StatusPill.fromStatus(a.status),
                ];
              }
              return [
                Text(a.token, style: AppTheme.mono(size: 12)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    const SizedBox(height: 1),
                    Text(a.patientCode, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                  ],
                ),
                Text('${a.doctorName} · ${a.department}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                Text(a.timeSlot, style: AppTheme.mono(size: 12, weight: FontWeight.w400, color: AppColors.textSecondary)),
                StatusPill.fromStatus(a.status),
              ];
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _pendingLabCard(List pendingLabs) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Pending Lab Requests', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
              TextButton(onPressed: () => state.navigate(AppRoute.laboratory), child: const Text('Open Lab')),
            ],
          ),
          const Divider(height: 20),
          ...pendingLabs.map((l) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.patientName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                          const SizedBox(height: 2),
                          Text('${l.code} · ${l.testName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill.fromStatus(l.status),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _pharmacyAlertsCard(List rxAlerts, {required bool tabletGrid}) {
    Widget itemRow(dynamic m) {
      final badge = m.isExpiringSoon ? 'Expiring' : 'Low Stock';
      final detail = m.isExpiringSoon ? 'Exp: ${m.expiryLabel} · ${m.batchNo}' : '${m.stockQty} / ${m.minStock} ${m.unit} · ${m.batchNo}';
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(detail, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusPill.fromStatus(badge),
        ],
      );
    }

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Pharmacy Alerts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
              TextButton(onPressed: () => state.navigate(AppRoute.pharmacy), child: const Text('Open Pharmacy')),
            ],
          ),
          const Divider(height: 20),
          if (tabletGrid)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 3.4,
              children: rxAlerts
                  .map((m) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: itemRow(m),
                      ))
                  .toList(),
            )
          else
            ...rxAlerts.map((m) => Padding(padding: const EdgeInsets.only(bottom: 12), child: itemRow(m))),
        ],
      ),
    );
  }

  Widget _wardCard({required bool tabletGrid}) {
    final wards = [
      ('General Wards (4A, 4B)', '${state.wardGeneralOccupied} / 40 Occupied'),
      ('ICU Beds', '${state.wardIcuOccupied} / 10 Occupied'),
      ('Emergency Observation', '${state.wardErOccupied} / 8 Occupied'),
    ];
    final totalOccupied = state.wardGeneralOccupied + state.wardIcuOccupied + state.wardErOccupied;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Ward & Bed Status', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
              TextButton(
                onPressed: () => state.navigate(AppRoute.patients),
                child: Text(tabletGrid ? '$totalOccupied / 58 Occupied' : 'Admissions'),
              ),
            ],
          ),
          const Divider(height: 20),
          if (tabletGrid)
            Row(
              children: wards
                  .map((w) => Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(w.$1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink)),
                              const SizedBox(height: 4),
                              Text(w.$2, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
            )
          else
            ...wards.map((w) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(w.$1, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                      Text(w.$2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

// Doctor Role Consultation Workspace (RBAC: own queue only; no Billing, Pharmacy, or Staff)
class _DoctorWorkspaceView extends StatelessWidget {
  final AppState state;

  const _DoctorWorkspaceView({required this.state});

  @override
  Widget build(BuildContext context) {
    final docName = state.currentDoctorName ?? 'Dr. S. Wijesinghe';
    final docQueue = state.appointments.where((a) => a.doctorName == docName).take(8).toList();
    final dept = state.session?.department ?? 'Cardiology';
    final seenCount = docQueue.where((a) => a.status == 'Completed').length;
    final checkedInCount = docQueue.where((a) => a.status == 'Checked-In' || a.status == 'In Consultation').length;
    final waitingCount = docQueue.where((a) => a.status == 'Waiting').length;
    final briefApt = docQueue.firstWhere(
      (a) => a.status == 'Checked-In' || a.status == 'In Consultation',
      orElse: () => docQueue.isNotEmpty ? docQueue.first : state.appointments.first,
    );
    final briefPatient = state.patients.where((p) => p.code == briefApt.patientCode).toList();
    final briefLab = state.labTests.where((l) => l.patientCode == briefApt.patientCode).toList();

    return AppShell(
      state: state,
      headerTitle: 'Doctor Consultation Workspace',
      headerMeta: '${state.todayHeaderDate} · $dept',
      primaryAction: ElevatedButton(
        onPressed: () => state.navigate(AppRoute.emr),
        child: const Text('+ New Diagnosis & Rx'),
      ),
      body: SplitLayout(
        main: SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text('My Patient Queue ($dept)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        CountChip(label: 'Today ${docQueue.length}'),
                        CountChip(label: 'Seen $seenCount', bg: AppColors.successBg, fg: AppColors.successText),
                        CountChip(label: 'Active $checkedInCount', bg: AppColors.infoBg, fg: AppColors.infoText),
                        CountChip(label: 'Waiting $waitingCount', bg: AppColors.warningBg, fg: AppColors.warningText),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (docQueue.isEmpty)
                const EmptyState(message: 'No patients queued for your clinic today.')
              else
                AppDataTable(
                  columns: const [
                    TableCol('Token', flex: 2),
                    TableCol('Patient', flex: 4),
                    TableCol('Visit Type', flex: 4),
                    TableCol('Time', flex: 2),
                    TableCol('Status', flex: 3),
                    TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
                  ],
                  rows: docQueue.map((a) {
                    return [
                      Text(a.token, style: AppTheme.mono()),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          Text(a.patientCode, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                        ],
                      ),
                      Text(a.visitType, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                      Text(a.timeSlot, style: AppTheme.mono(size: 12, weight: FontWeight.w400, color: AppColors.textSecondary)),
                      StatusPill.fromStatus(a.status),
                      TextButton(onPressed: () => state.navigate(AppRoute.emr), child: const Text('Open EMR')),
                    ];
                  }).toList(),
                ),
              PaginationFooter(summary: 'Showing 1-${docQueue.length} of ${docQueue.length} patients in your queue'),
            ],
          ),
        ),
        side: SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const Text('Current Patient Brief', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    Text(briefApt.patientCode, style: AppTheme.mono(size: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (briefPatient.isNotEmpty && briefPatient.first.allergies != null) ...[
                AllergyBanner(text: 'Allergy Alert: ${briefPatient.first.allergies}'),
                const SizedBox(height: 14),
              ],
              Text(
                briefPatient.isNotEmpty
                    ? '${briefPatient.first.fullName} · ${briefPatient.first.ageYears}Y ${briefPatient.first.gender} · ${briefPatient.first.bloodGroup}'
                    : briefApt.patientName,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text('Visit: ${briefApt.visitType}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const Divider(height: 24),
              if (briefLab.isNotEmpty) ...[
                Text('Recent Lab Result (${briefLab.first.code})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ...briefLab.first.parameters.take(3).map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        '${p.name}: ${p.value}',
                        style: TextStyle(fontSize: 12, color: p.isHigh ? AppColors.warningText : AppColors.successText),
                      ),
                    )),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => state.navigate(AppRoute.laboratory),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text('View Full Lab Report →'),
                ),
              ] else
                const Text('No lab results on file yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

// Nurse Dashboard (no revenue, focused on wards, admissions, check-ins, and sample collection)
class _NurseDashboardView extends StatelessWidget {
  final AppState state;

  const _NurseDashboardView({required this.state});

  @override
  Widget build(BuildContext context) {
    final activeAdmissions = state.admissions.where((a) => a.status != 'Discharged').toList();
    final pendingSamples = state.labTests.where((l) => l.status == 'Pending Collection').toList();
    return AppShell(
      state: state,
      headerTitle: 'Nursing Station Dashboard',
      headerMeta: '${state.todayHeaderDate} · ${state.session?.department ?? 'Wards'}',
      primaryAction: ElevatedButton(
        onPressed: () => state.navigate(AppRoute.patients),
        child: const Text('Manage Admissions'),
      ),
      body: Column(
        children: [
          Row(
            children: [
              Expanded(child: KpiCard(title: 'Admitted Patients', value: '${state.admittedPatientsCount}', subtitle: 'General ${state.wardGeneralOccupied}/40 · ICU ${state.wardIcuOccupied}/10')),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Waiting Check-In', value: '${state.waitingAppointmentsCount}', subtitle: 'OPD patients awaiting triage', valueColor: AppColors.primary)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Samples to Collect', value: '${state.collectionLabCount}', subtitle: 'Pending phlebotomy / lab', valueColor: AppColors.warningText)),
            ],
          ),
          const SizedBox(height: 20),
          SplitLayout(
            main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Current Inpatients', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  if (activeAdmissions.isEmpty)
                    const EmptyState(message: 'No active inpatient admissions.')
                  else
                    AppDataTable(
                      columns: const [
                        TableCol('Admission', flex: 3),
                        TableCol('Patient', flex: 4),
                        TableCol('Ward & Bed', flex: 3),
                        TableCol('Doctor', flex: 4),
                        TableCol('Status', flex: 3, alignment: Alignment.centerRight),
                      ],
                      rows: activeAdmissions
                          .map((a) => [
                                Text(a.code, style: AppTheme.mono()),
                                Text(a.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text(a.wardBed, style: const TextStyle(fontSize: 12.5)),
                                Text(a.doctorName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                StatusPill.fromStatus(a.status),
                              ])
                          .toList(),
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
                      const Text('Pending Sample Collection', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      TextButton(onPressed: () => state.navigate(AppRoute.laboratory), child: const Text('Open Lab')),
                    ],
                  ),
                  const Divider(height: 18),
                  if (pendingSamples.isEmpty)
                    const EmptyState(message: 'All ordered samples collected.')
                  else
                    ...pendingSamples.map((l) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l.patientName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    Text('${l.code} · ${l.testName}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  state.collectLabSample(l.id);
                                  showToast(context, 'Sample collected for ${l.code}');
                                },
                                child: const Text('Collect'),
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Receptionist Dashboard (front desk: registration, appointments, pending invoices — no EMR/Lab/Pharmacy)
class _ReceptionistDashboardView extends StatelessWidget {
  final AppState state;

  const _ReceptionistDashboardView({required this.state});

  @override
  Widget build(BuildContext context) {
    final pendingInv = state.invoices.where((i) => i.status != 'Paid').take(4).toList();
    return AppShell(
      state: state,
      headerTitle: 'Front Desk Dashboard',
      headerMeta: '${state.todayHeaderDate} · Reception',
      primaryAction: ElevatedButton(
        onPressed: () => state.navigate(AppRoute.appointments),
        child: const Text('+ Book Appointment'),
      ),
      body: Column(
        children: [
          Row(
            children: [
              Expanded(child: KpiCard(title: 'Registered Patients', value: NumberFormat('#,##0', 'en_US').format(state.totalPatientsCount), subtitle: '${state.opdPatientsCount} OPD · ${state.admittedPatientsCount} admitted')),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: "Today's Appointments", value: '${state.todayAppointmentsCount}', subtitle: '${state.waitingAppointmentsCount} waiting · ${state.inConsultAppointmentsCount} active', valueColor: AppColors.primary)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Pending Invoices', value: '${state.pendingInvoicesCount + state.partialInvoicesCount}', subtitle: '${state.pendingInvoicesCount} unpaid · ${state.partialInvoicesCount} partial', valueColor: AppColors.warningText)),
            ],
          ),
          const SizedBox(height: 20),
          SplitLayout(
            main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Reception Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      TextButton(onPressed: () => state.navigate(AppRoute.appointments), child: const Text('Manage Queue →')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppDataTable(
                    columns: const [
                      TableCol('Token', flex: 2),
                      TableCol('Patient', flex: 4),
                      TableCol('Doctor', flex: 4),
                      TableCol('Time', flex: 2),
                      TableCol('Status', flex: 3, alignment: Alignment.centerRight),
                    ],
                    rows: state.appointments.take(7).map((a) => [
                          Text(a.token, style: AppTheme.mono()),
                          Text(a.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          Text(a.doctorName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                          Text(a.timeSlot, style: AppTheme.mono(size: 12, weight: FontWeight.w400)),
                          StatusPill.fromStatus(a.status),
                        ]).toList(),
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
                      const Text('Pending Payments', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      TextButton(onPressed: () => state.navigate(AppRoute.billing), child: const Text('Open Billing')),
                    ],
                  ),
                  const Divider(height: 18),
                  if (pendingInv.isEmpty)
                    const EmptyState(message: 'No pending invoices right now.')
                  else
                    ...pendingInv.map((i) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(i.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    Text(i.invoiceNo, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                              Text(formatLkrCompact(i.balanceDue), style: AppTheme.mono(size: 12)),
                            ],
                          ),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Laboratory Staff Dashboard (only lab metrics & queue)
class _LabDashboardView extends StatelessWidget {
  final AppState state;

  const _LabDashboardView({required this.state});

  @override
  Widget build(BuildContext context) {
    final pending = state.labTests.where((l) => l.status != 'Completed').toList();
    return AppShell(
      state: state,
      headerTitle: 'Laboratory Dashboard',
      headerMeta: '${state.todayHeaderDate} · Diagnostics',
      primaryAction: ElevatedButton(
        onPressed: () => state.navigate(AppRoute.laboratory),
        child: const Text('Open Lab Queue'),
      ),
      body: Column(
        children: [
          Row(
            children: [
              Expanded(child: KpiCard(title: 'Tests Today', value: '${state.todayLabCount}', subtitle: 'All diagnostic requests')),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Pending Collection', value: '${state.collectionLabCount}', subtitle: 'Awaiting sample', valueColor: AppColors.warningText)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'In Analysis', value: '${state.analysisLabCount}', subtitle: 'Ready for result entry', valueColor: AppColors.primary)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Completed', value: '${state.completedLabCount}', subtitle: 'Reports published', valueColor: AppColors.successText)),
            ],
          ),
          const SizedBox(height: 20),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Active Diagnostic Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (pending.isEmpty)
                  const EmptyState(message: 'All lab tests have been completed.')
                else
                  AppDataTable(
                    columns: const [
                      TableCol('Lab ID', flex: 2),
                      TableCol('Patient', flex: 4),
                      TableCol('Test', flex: 4),
                      TableCol('Ordered By', flex: 3),
                      TableCol('Status', flex: 3, alignment: Alignment.centerRight),
                    ],
                    rows: pending
                        .map((t) => [
                              Text(t.code, style: AppTheme.mono()),
                              Text(t.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              Text(t.testName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                              Text(t.doctorName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                              StatusPill.fromStatus(t.status),
                            ])
                        .toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Pharmacist Dashboard (only prescriptions & stock/expiry alerts)
class _PharmacyDashboardView extends StatelessWidget {
  final AppState state;

  const _PharmacyDashboardView({required this.state});

  @override
  Widget build(BuildContext context) {
    final ready = state.prescriptions.where((r) => r.status == 'Ready to Dispense').toList();
    final alerts = state.inventory.where((m) => m.isLowStock || m.isExpiringSoon).toList();
    return AppShell(
      state: state,
      headerTitle: 'Pharmacy Dashboard',
      headerMeta: '${state.todayHeaderDate} · Dispensary',
      primaryAction: ElevatedButton(
        onPressed: () => state.navigate(AppRoute.pharmacy),
        child: const Text('Open Dispensary'),
      ),
      body: Column(
        children: [
          Row(
            children: [
              Expanded(child: KpiCard(title: 'Active Prescriptions', value: '${state.activeRxCount}', subtitle: '${ready.length} ready to dispense', valueColor: AppColors.primary)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Dispensed Today', value: '${state.dispensedRxCount}', subtitle: 'Completed orders', valueColor: AppColors.successText)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Low Stock Items', value: '${state.lowStockCount}', subtitle: 'Below reorder threshold', valueColor: AppColors.warningText)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Expiring Soon', value: '${state.expiringSoonCount}', subtitle: 'Review batch dates', valueColor: AppColors.dangerText)),
            ],
          ),
          const SizedBox(height: 20),
          SplitLayout(
            main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Prescriptions Ready to Dispense', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  if (ready.isEmpty)
                    const EmptyState(message: 'All prescriptions have been dispensed.')
                  else
                    AppDataTable(
                      columns: const [
                        TableCol('Rx ID', flex: 2),
                        TableCol('Patient', flex: 4),
                        TableCol('Doctor', flex: 4),
                        TableCol('Items', flex: 2),
                        TableCol('Action', flex: 2, alignment: Alignment.centerRight),
                      ],
                      rows: ready
                          .map((r) => [
                                Text(r.code, style: AppTheme.mono()),
                                Text(r.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text(r.doctorName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                Text('${r.medCount} Meds', style: const TextStyle(fontSize: 12)),
                                TextButton(
                                  onPressed: () {
                                    state.dispensePrescription(r.id);
                                    showToast(context, '${r.code} dispensed and stock updated');
                                  },
                                  child: const Text('Dispense'),
                                ),
                              ])
                          .toList(),
                    ),
                ],
              ),
            ),
            side: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Stock & Expiry Alerts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const Divider(height: 18),
                  if (alerts.isEmpty)
                    const EmptyState(message: 'No stock or expiry alerts.')
                  else
                    ...alerts.map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    Text(
                                      m.isExpiringSoon ? 'Exp: ${m.expiryLabel}' : '${m.stockQty} / ${m.minStock} ${m.unit}',
                                      style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              StatusPill.fromStatus(m.isExpiringSoon ? 'Expiring' : 'Low Stock'),
                            ],
                          ),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Accountant Dashboard (only revenue, invoices & receipts — zero clinical records)
class _AccountantDashboardView extends StatelessWidget {
  final AppState state;

  const _AccountantDashboardView({required this.state});

  @override
  Widget build(BuildContext context) {
    final pendingTotal = state.invoices.fold<double>(0, (sum, i) => sum + i.balanceDue);
    return AppShell(
      state: state,
      headerTitle: 'Finance & Billing Dashboard',
      headerMeta: '${state.todayHeaderDate} · Accounts',
      primaryAction: ElevatedButton(
        onPressed: () => state.navigate(AppRoute.billing),
        child: const Text('Open Billing'),
      ),
      body: Column(
        children: [
          Row(
            children: [
              Expanded(child: KpiCard(title: 'Daily Revenue', value: formatLkrCompact(state.dailyRevenueLkr), subtitle: '${state.paidInvoicesCount} paid invoices', valueColor: AppColors.successText)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Pending Receivables', value: formatLkrCompact(pendingTotal), subtitle: '${state.pendingInvoicesCount + state.partialInvoicesCount} open invoices', valueColor: AppColors.warningText)),
              const SizedBox(width: 16),
              Expanded(child: KpiCard(title: 'Invoices Today', value: '${state.todayInvoicesCount}', subtitle: '${state.paidInvoicesCount} paid · ${state.pendingInvoicesCount} pending · ${state.partialInvoicesCount} partial')),
            ],
          ),
          const SizedBox(height: 20),
          SplitLayout(
            main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Invoices Requiring Collection', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  AppDataTable(
                    columns: const [
                      TableCol('Invoice ID', flex: 3),
                      TableCol('Patient', flex: 4),
                      TableCol('Services', flex: 4),
                      TableCol('Balance Due', flex: 3),
                      TableCol('Status', flex: 2, alignment: Alignment.centerRight),
                    ],
                    rows: state.invoices.where((i) => i.status != 'Paid').map((i) => [
                          Text(i.invoiceNo, style: AppTheme.mono()),
                          Text(i.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          Text(i.servicesSummary, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          Text(formatLkr(i.balanceDue), softWrap: false, style: AppTheme.mono(size: 12)),
                          StatusPill.fromStatus(i.status),
                        ]).toList(),
                  ),
                ],
              ),
            ),
            side: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recent Receipts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const Divider(height: 18),
                  ...state.receipts.take(5).map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  Text('${r.receiptNo} · ${r.method}', style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                                ],
                              ),
                            ),
                            Text(formatLkrCompact(r.amountLkr), style: AppTheme.mono(size: 12, color: AppColors.successText)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
