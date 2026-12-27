import 'package:flutter/material.dart';
import '../models/hms_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common_widgets.dart';

class StaffScreen extends StatefulWidget {
  final AppState state;

  const StaffScreen({super.key, required this.state});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  static const _pageSize = 8;
  int _tabIndex = 0; // 0 = Employees & Attendance, 1 = Users & Roles (RBAC Matrix)
  int _page = 1;
  final _searchCtrl = TextEditingController();
  String _dept = 'All Departments';

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = s.staffMembers.where((e) {
      final matchQ = q.isEmpty ||
          e.code.toLowerCase().contains(q) ||
          e.name.toLowerCase().contains(q) ||
          e.role.toLowerCase().contains(q) ||
          e.department.toLowerCase().contains(q);
      final matchD = _dept == 'All Departments' || e.department == _dept;
      return matchQ && matchD;
    }).toList();

    final pendingLeaves = s.leaveRequests.where((l) => l.status == 'Pending').length;
    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 99);
    final safePage = _page.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();

    return AppShell(
      state: s,
      headerTitle: 'Staff Management',
      primaryAction: ElevatedButton(
        onPressed: () => _openAddEmployeeDrawer(context),
        child: const Text('+ Add Employee'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedTabs(
            tabs: const ['Employees & Attendance', 'Users & Roles'],
            activeIndex: _tabIndex,
            onChanged: (i) => setState(() => _tabIndex = i),
          ),
          const SizedBox(height: 18),
          if (_tabIndex == 1)
            _buildRolesMatrix(s)
          else
            SplitLayout(
              main: SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Staff Directory & Attendance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            Wrap(
                              spacing: 8,
                              children: [
                                CountChip(label: 'Total ${s.totalStaffCount}'),
                                CountChip(label: 'Present ${s.presentStaffCount}', bg: AppColors.successBg, fg: AppColors.successText),
                                CountChip(label: 'Leave ${s.onLeaveStaffCount}', bg: AppColors.warningBg, fg: AppColors.warningText),
                                CountChip(label: 'Absent ${s.absentStaffCount}', bg: AppColors.dangerBg, fg: AppColors.dangerText),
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
                                  hintText: 'Search by Employee ID, Name, Department, or Role...',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 165,
                              child: DropdownButtonFormField<String>(
                                value: _dept,
                                items: const ['All Departments', 'Administration', 'Front Desk', 'Laboratory', 'Pharmacy', 'Billing', 'Ward 4A', 'ICU']
                                    .map((d) => DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 12))))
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
                          columns: const [
                            TableCol('Employee ID', flex: 2),
                            TableCol('Name', flex: 3),
                            TableCol('Role', flex: 2),
                            TableCol('Department', flex: 2),
                            TableCol('Attendance', flex: 2),
                            TableCol('Actions', flex: 1, alignment: Alignment.centerRight),
                          ],
                          rows: pageItems.map((e) {
                            final attLabel = e.clockIn != null ? '${e.attendanceStatus} · ${e.clockIn}' : e.attendanceStatus;
                            return [
                              Text(e.code, style: AppTheme.mono()),
                              Text(e.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
                              Text(e.role, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              Text(e.department, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              StatusPill.fromStatus(attLabel),
                              TextButton(
                                onPressed: () => _openEditEmployeeDrawer(context, e),
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                                child: const Text('Edit', softWrap: false, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              ),
                            ];
                          }).toList(),
                        ),
                        PaginationFooter(
                          summary: filtered.isEmpty
                              ? 'No matching staff members'
                              : 'Showing ${startIdx + 1}-${startIdx + pageItems.length} of ${s.totalStaffCount} staff members',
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
                            const Expanded(
                              child: Text('Leave Requests', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                            ),
                            CountChip(label: '$pendingLeaves Pending', bg: AppColors.warningBg, fg: AppColors.warningText),
                            const SizedBox(width: 6),
                            TextButton(
                              onPressed: () => _openLeaveRequestDrawer(context),
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), minimumSize: Size.zero),
                              child: const Text('+ Request', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        ...s.leaveRequests.map((l) => Container(
                              padding: const EdgeInsets.only(bottom: 14),
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.rowDivider))),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('${l.staffName} · ${l.roleUnit}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                      StatusPill.fromStatus(l.status),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(l.leaveDetail, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                  if (l.status == 'Pending') ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        ElevatedButton(
                                          onPressed: () {
                                            s.decideLeave(l.id, 'Approved');
                                            showToast(context, 'Approved leave for ${l.staffName}');
                                          },
                                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                                          child: const Text('Approve', style: TextStyle(fontSize: 12)),
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton(
                                          onPressed: () async {
                                            final ok = await confirmAction(
                                              context,
                                              title: 'Decline leave request?',
                                              message: 'Decline ${l.staffName}\'s request (${l.leaveDetail})?',
                                              confirmLabel: 'Decline',
                                            );
                                            if (ok) {
                                              s.decideLeave(l.id, 'Declined');
                                              if (context.mounted) showToast(context, 'Declined leave for ${l.staffName}');
                                            }
                                          },
                                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                                          child: const Text('Decline', style: TextStyle(fontSize: 12)),
                                        ),
                                      ],
                                    ),
                                  ],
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

  void _openLeaveRequestDrawer(BuildContext context) {
    final s = widget.state;
    String staffName = s.staffMembers.first.name;
    String leaveType = 'Annual Leave';
    final datesCtrl = TextEditingController(text: '${s.todayShortDate} 2026 (1 day)');
    String? err;

    showSlideOverDrawer(
      context: context,
      title: 'Submit Leave Request',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FormFieldBlock(
              label: 'Employee',
              required: true,
              child: DropdownButtonFormField<String>(
                value: staffName,
                items: s.staffMembers.map((e) => DropdownMenuItem(value: e.name, child: Text('${e.name} (${e.department})'))).toList(),
                onChanged: (v) => setModalState(() => staffName = v ?? staffName),
              ),
            ),
            FormFieldBlock(
              label: 'Leave Type',
              child: DropdownButtonFormField<String>(
                value: leaveType,
                items: const ['Annual Leave', 'Medical Leave', 'Casual Leave', 'Emergency Leave']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setModalState(() => leaveType = v ?? leaveType),
              ),
            ),
            FormFieldBlock(
              label: 'Date Range & Duration',
              required: true,
              error: err,
              child: TextField(
                controller: datesCtrl,
                decoration: const InputDecoration(hintText: 'e.g. 04-05 Jan 2027 (2 days)'),
                onChanged: (_) {
                  if (err != null) setModalState(() => err = null);
                },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (datesCtrl.text.trim().isEmpty) {
                    setModalState(() => err = 'Enter the leave date range.');
                    return;
                  }
                  final emp = s.staffMembers.firstWhere((e) => e.name == staffName, orElse: () => s.staffMembers.first);
                  s.submitLeaveRequest(
                    staffName: emp.name,
                    roleUnit: emp.department,
                    leaveDetail: '$leaveType · ${datesCtrl.text.trim()}',
                  );
                  Navigator.of(ctx).pop();
                  showToast(context, 'Leave request submitted for ${emp.name}');
                },
                child: const Text('Submit Leave Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRolesMatrix(AppState s) {
    final roles = s.rolePermissions.keys.toList();
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Role Access Matrix', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text('Module permissions across all 7 hospital user roles. Click any cell to toggle access.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const Divider(height: 20),
          AppDataTable(
            columns: [
              const TableCol('Module', flex: 3),
              ...roles.map((r) => TableCol(r, flex: 2, alignment: Alignment.center)),
            ],
            rows: AppRoute.values.map((mod) {
              return [
                Text(mod.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.ink)),
                ...roles.map((role) {
                  final allowed = s.rolePermissions[role]?[mod.key] == true;
                  final locked = role == 'Administrator';
                  return Tooltip(
                    message: locked ? 'Administrator always has full access' : 'Toggle ${mod.label} for $role',
                    child: InkWell(
                      onTap: locked
                          ? null
                          : () {
                              s.toggleRolePermission(role, mod.key);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 2),
                                  content: Text('$role access to ${mod.label}: ${!allowed ? 'Granted' : 'Revoked'}'),
                                ),
                              );
                            },
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          allowed ? Icons.check_circle_rounded : Icons.remove_rounded,
                          size: 18,
                          color: allowed ? AppColors.successText : AppColors.textMuted,
                        ),
                      ),
                    ),
                  );
                }),
              ];
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _openAddEmployeeDrawer(BuildContext context) {
    final nameCtrl = TextEditingController();
    String role = 'Nurse';
    String dept = 'Ward 4A';

    showSlideOverDrawer(
      context: context,
      title: 'Register Hospital Employee',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Full Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(controller: nameCtrl),
            const SizedBox(height: 14),
            const Text('User Role', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: role,
              items: const ['Administrator', 'Doctor', 'Nurse', 'Receptionist', 'Laboratory Staff', 'Pharmacist', 'Accountant']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => setModalState(() => role = v ?? role),
            ),
            const SizedBox(height: 14),
            const Text('Department Assignment', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: dept,
              items: const ['Administration', 'Front Desk', 'Laboratory', 'Pharmacy', 'Billing', 'Ward 4A', 'ICU']
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setModalState(() => dept = v ?? dept),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  widget.state.addEmployee(name: nameCtrl.text.trim(), role: role, department: dept);
                  Navigator.of(ctx).pop();
                },
                child: const Text('Register Employee'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEditEmployeeDrawer(BuildContext context, StaffMember member) {
    final nameCtrl = TextEditingController(text: member.name);
    String role = member.role;
    String dept = member.department;
    String attendance = member.attendanceStatus;

    showSlideOverDrawer(
      context: context,
      title: 'Edit Staff Member (${member.code})',
      body: StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Full Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(controller: nameCtrl),
            const SizedBox(height: 14),
            const Text('User Role (RBAC)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: role,
              items: const ['Administrator', 'Doctor', 'Nurse', 'Receptionist', 'Laboratory Staff', 'Pharmacist', 'Accountant']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => setModalState(() => role = v ?? role),
            ),
            const SizedBox(height: 14),
            const Text('Department Assignment', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: dept,
              items: const ['Administration', 'Front Desk', 'Laboratory', 'Pharmacy', 'Billing', 'Ward 4A', 'ICU']
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setModalState(() => dept = v ?? dept),
            ),
            const SizedBox(height: 14),
            const Text('Today Attendance Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: attendance,
              items: const ['Present', 'On Leave', 'Absent']
                  .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                  .toList(),
              onChanged: (v) => setModalState(() => attendance = v ?? attendance),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  widget.state.updateStaffMember(member.copyWith(
                    name: nameCtrl.text.trim(),
                    role: role,
                    department: dept,
                    attendanceStatus: attendance,
                  ));
                  Navigator.of(ctx).pop();
                },
                child: const Text('Save Staff Changes'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  widget.state.resetStaffPassword(member);
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Temporary password reset logged for ${member.name} (${member.code}).')),
                  );
                },
                child: const Text('Reset Staff Password'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
