import 'package:flutter/material.dart';
import '../models/hms_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class DoctorsScreen extends StatefulWidget {
  final AppState state;

  const DoctorsScreen({super.key, required this.state});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  static const _pageSize = 8;
  final _searchCtrl = TextEditingController();
  String _dept = 'All Departments';
  int _page = 1;
  int _selectedDoctorId = 1;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = s.doctors.where((d) {
      final matchesQ = q.isEmpty ||
          d.code.toLowerCase().contains(q) ||
          d.fullName.toLowerCase().contains(q) ||
          d.slmcNo.toLowerCase().contains(q) ||
          d.specialization.toLowerCase().contains(q);
      final matchesDept = _dept == 'All Departments' || d.department == _dept;
      return matchesQ && matchesDept;
    }).toList();

    final selectedDoctor = s.doctors.firstWhere((d) => d.id == _selectedDoctorId, orElse: () => s.doctors.first);
    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();
    final selectedIdx = pageItems.indexWhere((d) => d.id == selectedDoctor.id);

    return AppShell(
      state: s,
      headerTitle: 'Doctor Management',
      primaryAction: s.can('doctor.manage')
          ? ElevatedButton(
              onPressed: () => _openDoctorDrawer(context),
              child: const Text('+ Add Doctor'),
            )
          : null,
      body: Row(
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
                      const Text('Hospital Doctors Directory', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 8,
                        children: [
                          CountChip(label: 'All ${s.totalDoctorsCount}'),
                          CountChip(label: 'On Duty ${s.onDutyDoctorsCount}', bg: AppColors.successBg, fg: AppColors.successText),
                          CountChip(label: 'On Leave ${s.onLeaveDoctorsCount}', bg: AppColors.warningBg, fg: AppColors.warningText),
                          const CountChip(label: '5 Depts'),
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
                            hintText: 'Search by Doctor ID, Name, SLMC No, or Specialization...',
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
                    onRowTap: (idx) => setState(() => _selectedDoctorId = pageItems[idx].id),
                    columns: const [
                      TableCol('Doctor ID', flex: 3),
                      TableCol('Doctor & SLMC', flex: 5),
                      TableCol('Department', flex: 3),
                      TableCol('Room', flex: 2),
                      TableCol('Fee (LKR)', flex: 3),
                      TableCol('Status', flex: 3),
                      TableCol('Actions', flex: 2, alignment: Alignment.centerRight),
                    ],
                    rows: pageItems.map((d) {
                      return [
                        Text(d.code, style: AppTheme.mono()),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.fullName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text(d.slmcNo, style: AppTheme.mono(size: 11, weight: FontWeight.w400, color: AppColors.textMuted)),
                          ],
                        ),
                        Text(d.department, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                        Text(d.room, style: AppTheme.mono(size: 12, weight: FontWeight.w400, color: AppColors.textSecondary)),
                        Text(d.feeLkr.toStringAsFixed(2), style: AppTheme.mono(size: 12, color: AppColors.ink)),
                        StatusPill.fromStatus(d.status),
                        s.can('doctor.manage')
                            ? TextButton(
                                onPressed: () {
                                  setState(() => _selectedDoctorId = d.id);
                                  _openDoctorDrawer(context, existing: d);
                                },
                                child: const Text('Edit'),
                              )
                            : TextButton(
                                onPressed: () => setState(() => _selectedDoctorId = d.id),
                                child: const Text('Schedule'),
                              ),
                      ];
                    }).toList(),
                  ),
                  PaginationFooter(
                    summary: filtered.isEmpty
                        ? 'No matching doctors found'
                        : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${s.totalDoctorsCount} doctors',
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
            child: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Doctor Schedule', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(selectedDoctor.fullName, style: AppTheme.mono(size: 12)),
                    ],
                  ),
                  const Divider(height: 22),
                  if (selectedDoctor.schedule.isEmpty)
                    const Text('No recurring clinic shifts assigned yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted))
                  else
                    ...selectedDoctor.schedule.map((shift) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: shift.isToday ? AppColors.infoBg : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: shift.isToday ? const Color(0xFFBAE6FD) : AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(shift.day, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: shift.isToday ? AppColors.primary : AppColors.ink)),
                                    const SizedBox(height: 2),
                                    Text(shift.hours, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                              Text('${shift.slots} Slots', style: AppTheme.mono(size: 12, color: shift.isToday ? AppColors.primary : AppColors.ink)),
                            ],
                          ),
                        )),
                  const SizedBox(height: 8),
                  if (s.can('doctor.manage'))
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _openScheduleDrawer(context, selectedDoctor),
                        child: const Text('Edit Weekly Schedule'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openDoctorDrawer(BuildContext context, {Doctor? existing}) {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final slmcCtrl = TextEditingController(text: existing?.slmcNo ?? 'SLMC-22');
    final specCtrl = TextEditingController(text: existing?.specialization ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? 'Room 09');
    final feeCtrl = TextEditingController(text: existing != null ? existing.feeLkr.toStringAsFixed(0) : '3000');
    String dept = existing?.department ?? 'Cardiology';
    String status = existing?.status ?? 'On Duty';

    showSlideOverDrawer(
      context: context,
      title: existing == null ? 'Add New Doctor' : 'Edit Doctor (${existing.code})',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
            const SizedBox(height: 14),
            TextField(controller: slmcCtrl, decoration: const InputDecoration(labelText: 'SLMC Registration No')),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: dept,
              items: const ['Cardiology', 'General OPD', 'Pediatrics', 'ENT Unit', 'Orthopedics']
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setModalState(() => dept = v ?? dept),
            ),
            const SizedBox(height: 14),
            TextField(controller: specCtrl, decoration: const InputDecoration(labelText: 'Specialization')),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: TextField(controller: roomCtrl, decoration: const InputDecoration(labelText: 'Room'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fee (LKR)'))),
              ],
            ),
            if (existing != null) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: status,
                items: const ['On Duty', 'On Leave']
                    .map((st) => DropdownMenuItem(value: st, child: Text(st)))
                    .toList(),
                onChanged: (v) => setModalState(() => status = v ?? status),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  if (existing == null) {
                    widget.state.addDoctor(
                      fullName: nameCtrl.text.trim(),
                      slmcNo: slmcCtrl.text.trim(),
                      department: dept,
                      specialization: specCtrl.text.trim().isEmpty ? dept : specCtrl.text.trim(),
                      room: roomCtrl.text.trim(),
                      feeLkr: double.tryParse(feeCtrl.text) ?? 2500,
                    );
                  } else {
                    widget.state.updateDoctor(existing.copyWith(
                      fullName: nameCtrl.text.trim(),
                      slmcNo: slmcCtrl.text.trim(),
                      department: dept,
                      specialization: specCtrl.text.trim().isEmpty ? dept : specCtrl.text.trim(),
                      room: roomCtrl.text.trim(),
                      feeLkr: double.tryParse(feeCtrl.text) ?? existing.feeLkr,
                      status: status,
                    ));
                  }
                  Navigator.of(ctx).pop();
                },
                child: Text(existing == null ? 'Save Doctor Profile' : 'Update Doctor Profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openScheduleDrawer(BuildContext context, Doctor doctor) {
    final shifts = List<DoctorShift>.from(doctor.schedule);
    String day = 'Monday';
    final hoursCtrl = TextEditingController(text: '09:00 AM - 12:00 PM · ${doctor.room}');
    final slotsCtrl = TextEditingController(text: '12');

    showSlideOverDrawer(
      context: context,
      title: 'Weekly Schedule (${doctor.fullName})',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Assigned Clinic Shifts', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            if (shifts.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('No shifts assigned.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              )
            else
              ...List.generate(shifts.length, (i) {
                final sh = shifts[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sh.day, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            Text('${sh.hours} (${sh.slots} slots)', style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove shift',
                        onPressed: () => setModalState(() => shifts.removeAt(i)),
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.dangerText),
                      ),
                    ],
                  ),
                );
              }),
            const Divider(height: 24),
            const Text('Add New Shift', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: day,
              items: const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setModalState(() => day = v ?? day),
            ),
            const SizedBox(height: 12),
            TextField(controller: hoursCtrl, decoration: const InputDecoration(labelText: 'Session Hours & Room')),
            const SizedBox(height: 12),
            TextField(controller: slotsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Patient Slots')),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                setModalState(() {
                  shifts.add(DoctorShift(
                    day: day,
                    hours: hoursCtrl.text.trim(),
                    slots: int.tryParse(slotsCtrl.text) ?? 12,
                  ));
                });
              },
              child: const Text('+ Add Shift Slot'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.state.updateDoctorSchedule(doctor.id, shifts);
                  Navigator.of(ctx).pop();
                },
                child: const Text('Save Weekly Schedule'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
