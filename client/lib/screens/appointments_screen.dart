import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/hms_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class AppointmentsScreen extends StatefulWidget {
  final AppState state;

  const AppointmentsScreen({super.key, required this.state});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  static const _pageSize = 8;
  final _searchCtrl = TextEditingController();
  String _doctorFilter = 'All Doctors';
  String _statusFilter = 'All Status';
  String _calendarMonth = 'Nov';
  int? _selectedDay; // null = All Dates; tapping a day filters the queue
  int _page = 1;

  String? get _activeDateFilter =>
      _selectedDay != null ? '${_selectedDay!.toString().padLeft(2, '0')} $_calendarMonth' : null;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final dateFilter = _activeDateFilter;
    final ownDoctor = s.currentDoctorName;
    final filtered = s.appointments.where((a) {
      final matchQ = q.isEmpty ||
          a.code.toLowerCase().contains(q) ||
          a.token.toLowerCase().contains(q) ||
          a.patientName.toLowerCase().contains(q);
      final matchDoc = ownDoctor != null
          ? a.doctorName == ownDoctor
          : (_doctorFilter == 'All Doctors' || a.doctorName == _doctorFilter);
      final matchSt = _statusFilter == 'All Status' || a.status == _statusFilter;
      final matchDate = dateFilter == null || a.dateLabel.toLowerCase() == dateFilter.toLowerCase();
      return matchQ && matchDoc && matchSt && matchDate;
    }).toList();

    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();

    return AppShell(
      state: s,
      headerTitle: ownDoctor != null ? 'My Appointments' : 'Appointments',
      primaryAction: s.can('appointment.book')
          ? ElevatedButton(
              onPressed: () => _openBookDrawer(context),
              child: const Text('+ Book Appointment'),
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
                      const Text('Appointment Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 6,
                        children: [
                          CountChip(label: 'Today ${s.todayAppointmentsCount}'),
                          CountChip(label: 'Done ${s.doneAppointmentsCount}', bg: AppColors.successBg, fg: AppColors.successText),
                          CountChip(label: 'In ${s.inConsultAppointmentsCount}', bg: AppColors.infoBg, fg: AppColors.infoText),
                          CountChip(label: 'Wait ${s.waitingAppointmentsCount}', bg: AppColors.warningBg, fg: AppColors.warningText),
                          CountChip(label: 'Canc ${s.cancelledAppointmentsCount}'),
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
                            hintText: 'Search ID, Token, Patient...',
                          ),
                        ),
                      ),
                      if (ownDoctor == null) ...[
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 170,
                          child: DropdownButtonFormField<String>(
                            value: _doctorFilter,
                            isExpanded: true,
                            items: ['All Doctors', ...s.doctors.map((d) => d.fullName)]
                                .map((d) => DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))))
                                .toList(),
                            onChanged: (v) => setState(() {
                              _doctorFilter = v ?? 'All Doctors';
                              _page = 1;
                            }),
                          ),
                        ),
                      ],
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          value: _statusFilter,
                          isExpanded: true,
                          items: const ['All Status', 'Completed', 'In Consultation', 'Checked-In', 'Waiting', 'Rescheduled', 'Cancelled']
                              .map((st) => DropdownMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) => setState(() => _statusFilter = v ?? 'All Status'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(onPressed: () => setState(() {}), child: const Text('Search')),
                    ],
                  ),
                  if (dateFilter != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.infoBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFBAE6FD)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Filtered by Date: $dateFilter (${filtered.length} found)',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.primary),
                              ),
                              const SizedBox(width: 6),
                              InkWell(
                                onTap: () => setState(() {
                                  _selectedDay = null;
                                  _page = 1;
                                }),
                                child: const Icon(Icons.close_rounded, size: 15, color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (pageItems.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Column(
                          children: [
                            Text(
                              dateFilter != null
                                  ? 'No appointments scheduled on $dateFilter.'
                                  : 'No appointments match your current filters.',
                              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                            ),
                            if (dateFilter != null) ...[
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () => setState(() => _selectedDay = null),
                                child: const Text('Show All Dates'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  else
                    AppDataTable(
                      columns: const [
                        TableCol('Apt ID & Token', flex: 3),
                        TableCol('Patient', flex: 4),
                        TableCol('Doctor & Dept', flex: 4),
                        TableCol('Date & Slot', flex: 3),
                        TableCol('Status', flex: 4),
                        TableCol('Actions', flex: 4, alignment: Alignment.centerRight),
                      ],
                      rows: pageItems.map((a) {
                        return [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(a.code, style: AppTheme.mono(size: 11.5)),
                              Text(a.token, style: AppTheme.mono(size: 11, color: AppColors.textMuted)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(a.patientName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              Text(a.patientCode, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(a.doctorName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                              Text(a.department, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(a.dateLabel, style: AppTheme.mono(size: 11.5, weight: FontWeight.w500, color: AppColors.ink)),
                              Text(a.timeSlot, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                            ],
                          ),
                          StatusPill.fromStatus(a.status),
                          _appointmentActions(context, s, a),
                        ];
                      }).toList(),
                    ),
                  PaginationFooter(
                    summary: filtered.isEmpty
                        ? 'No matching appointments'
                        : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${filtered.length} appointments',
                    currentPage: safePage,
                    totalPages: totalPages,
                    onPageChanged: (p) => setState(() => _page = p),
                  ),
                ],
              ),
            ),
        side: Column(
          children: [
            _calendarCard(),
            const SizedBox(height: 16),
            _slotAvailabilityCard(),
          ],
        ),
      ),
    );
  }

  /// Next-step action for the appointment status flow (PDF 3.4 Status Tracking),
  /// plus a compact overflow menu for Reschedule / Cancel.
  Widget _appointmentActions(BuildContext context, AppState s, Appointment a) {
    String? nextLabel;
    String? nextStatus;
    if ((a.status == 'Waiting' || a.status == 'Rescheduled') && s.can('appointment.checkin')) {
      nextLabel = 'Check In';
      nextStatus = 'Checked-In';
    } else if (a.status == 'Checked-In' && s.can('appointment.consult')) {
      nextLabel = 'Start';
      nextStatus = 'In Consultation';
    } else if (a.status == 'In Consultation' && s.can('appointment.consult')) {
      nextLabel = 'Complete';
      nextStatus = 'Completed';
    }

    final compact = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final canManage = s.can('appointment.book') && a.status != 'Completed' && a.status != 'Cancelled';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (nextLabel != null)
          TextButton(
            style: compact,
            onPressed: () {
              s.updateAppointmentStatus(a.id, nextStatus!);
              showToast(context, '${a.token} ${a.patientName}: $nextStatus');
            },
            child: Text(nextLabel, softWrap: false, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          )
        else if (a.status == 'Completed' && (s.session?.canAccess('emr') ?? false))
          TextButton(
            style: compact,
            onPressed: () => s.navigate(AppRoute.emr),
            child: const Text('EMR', softWrap: false, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        if (canManage)
          PopupMenuButton<String>(
            tooltip: 'More actions',
            icon: const Icon(Icons.more_horiz, size: 18, color: AppColors.textSecondary),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 150),
            onSelected: (v) async {
              if (v == 'reschedule') {
                _openRescheduleDrawer(context, a);
              } else if (v == 'cancel') {
                final ok = await confirmAction(
                  context,
                  title: 'Cancel ${a.token}?',
                  message: '${a.patientName} with ${a.doctorName} on ${a.dateLabel} at ${a.timeSlot} will be cancelled.',
                  confirmLabel: 'Cancel Appointment',
                );
                if (ok) {
                  s.updateAppointmentStatus(a.id, 'Cancelled');
                  if (context.mounted) showToast(context, '${a.token} cancelled');
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'reschedule', child: Text('Reschedule', style: TextStyle(fontSize: 13))),
              PopupMenuItem(value: 'cancel', child: Text('Cancel', style: TextStyle(fontSize: 13, color: AppColors.dangerText))),
            ],
          ),
        if (nextLabel == null && !canManage && a.status != 'Completed')
          const Text('-', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _calendarCard() {
    const days = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
    final daysInMonth = _calendarMonth == 'Nov' ? 30 : 31;
    final scheduledDays = widget.state.appointments
        .where((a) => a.dateLabel.endsWith(_calendarMonth))
        .map((a) => int.tryParse(a.dateLabel.split(' ').first))
        .whereType<int>()
        .toSet();

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _calendarMonth == 'Nov' ? 'November 2026' : 'December 2026',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => setState(() {
                      _calendarMonth = _calendarMonth == 'Nov' ? 'Dec' : 'Nov';
                      _selectedDay = null;
                    }),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        _calendarMonth == 'Nov' ? 'Dec →' : '← Nov',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                      ),
                    ),
                  ),
                  if (_selectedDay != null) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => setState(() => _selectedDay = null),
                      child: const CountChip(label: 'All', bg: AppColors.neutralBg, fg: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: days
                .map((d) => Expanded(child: Center(child: Text(d, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted)))))
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4, childAspectRatio: 1.25),
            itemBuilder: (_, idx) {
              final day = idx + 1;
              final selected = day == _selectedDay;
              final hasLoad = scheduledDays.contains(day);
              return InkWell(
                onTap: () => setState(() {
                  _selectedDay = selected ? null : day;
                  _page = 1;
                }),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : (hasLoad ? AppColors.infoBg : Colors.transparent),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected || hasLoad ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? Colors.white : (hasLoad ? AppColors.primary : AppColors.ink),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _slotAvailabilityCard() {
    final s = widget.state;
    final doctorsOnDuty = s.doctors
        .where((d) => d.status == 'On Duty')
        .where((d) => s.currentDoctorName == null || d.fullName == s.currentDoctorName)
        .take(5)
        .toList();
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Doctor Slot Availability', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const Divider(height: 20),
          if (doctorsOnDuty.isEmpty)
            const Text('No doctors on duty.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ...doctorsOnDuty.map((d) {
            final booked = s.appointments.where((a) => a.doctorName == d.fullName && a.status != 'Cancelled').toList();
            final capacity = d.schedule.isNotEmpty ? d.schedule.first.slots : 12;
            final next = booked.where((a) => a.status == 'Checked-In' || a.status == 'Waiting').toList();
            final full = booked.length >= capacity;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.fullName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text(
                          '${d.department} · ${booked.length} / $capacity booked',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: full ? AppColors.dangerText : AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(next.isNotEmpty ? 'Next: ${next.first.token}' : 'Free', style: AppTheme.mono(size: 12)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _openRescheduleDrawer(BuildContext context, Appointment apt) {
    DateTime pickedDate = DateTime.now().add(const Duration(days: 1));
    String slot = apt.timeSlot;
    const slots = ['08:30 AM', '09:00 AM', '09:30 AM', '10:00 AM', '10:15 AM', '11:00 AM', '02:00 PM'];
    if (!slots.contains(slot)) slot = '10:15 AM';

    showSlideOverDrawer(
      context: context,
      title: 'Reschedule (${apt.code})',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${apt.patientName} · ${apt.doctorName}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            const Text('New Appointment Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: ctx,
                  initialDate: pickedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 90)),
                );
                if (picked != null) setModalState(() => pickedDate = picked);
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: Text(DateFormat('EEE, dd MMM yyyy').format(pickedDate)),
            ),
            const SizedBox(height: 16),
            const Text('New Time Slot', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: slots.map((t) {
                final active = t == slot;
                return ChoiceChip(
                  label: Text(t),
                  selected: active,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(fontSize: 12, color: active ? Colors.white : AppColors.ink),
                  onSelected: (_) => setModalState(() => slot = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.state.updateAppointmentStatus(
                    apt.id,
                    'Rescheduled',
                    dateLabel: DateFormat('dd MMM').format(pickedDate),
                    timeSlot: slot,
                  );
                  Navigator.of(ctx).pop();
                },
                child: const Text('Confirm Reschedule'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openBookDrawer(BuildContext context) {
    String patientCode = widget.state.patients.first.code;
    String doctorName = widget.state.doctors.first.fullName;
    DateTime pickedDate = DateTime.now();
    String slot = '09:30 AM';
    final visitCtrl = TextEditingController(text: 'Specialist Consultation');

    showSlideOverDrawer(
      context: context,
      title: 'Book Appointment',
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
              value: doctorName,
              items: widget.state.doctors.map((d) => DropdownMenuItem(value: d.fullName, child: Text('${d.fullName} · ${d.department}'))).toList(),
              onChanged: (v) => setModalState(() => doctorName = v ?? doctorName),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: ctx,
                  initialDate: pickedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 90)),
                );
                if (picked != null) setModalState(() => pickedDate = picked);
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: Text(DateFormat('EEE, dd MMM yyyy').format(pickedDate)),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['09:30 AM', '09:45 AM', '10:00 AM', '10:15 AM', '11:00 AM'].map((t) {
                final active = t == slot;
                return ChoiceChip(
                  label: Text(t),
                  selected: active,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(fontSize: 12, color: active ? Colors.white : AppColors.ink),
                  onSelected: (_) => setModalState(() => slot = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(controller: visitCtrl, decoration: const InputDecoration(labelText: 'Visit Type')),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.state.bookAppointment(
                    patientCode: patientCode,
                    doctorName: doctorName,
                    dateLabel: DateFormat('dd MMM').format(pickedDate),
                    timeSlot: slot,
                    visitType: visitCtrl.text.trim(),
                  );
                  Navigator.of(ctx).pop();
                },
                child: const Text('Confirm Booking'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
