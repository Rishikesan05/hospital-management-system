import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';
import 'security_modals.dart';

class AppShell extends StatelessWidget {
  final AppState state;
  final String headerTitle;
  final String? headerMeta;
  final Widget? primaryAction;
  final Widget body;

  const AppShell({
    super.key,
    required this.state,
    required this.headerTitle,
    this.headerMeta,
    this.primaryAction,
    required this.body,
  });

  static IconData iconForRoute(AppRoute route) {
    switch (route) {
      case AppRoute.dashboard:
        return Icons.grid_view_rounded;
      case AppRoute.reports:
        return Icons.show_chart_rounded;
      case AppRoute.patients:
        return Icons.people_outline_rounded;
      case AppRoute.doctors:
        return Icons.medical_services_outlined;
      case AppRoute.appointments:
        return Icons.calendar_today_outlined;
      case AppRoute.emr:
        return Icons.description_outlined;
      case AppRoute.laboratory:
        return Icons.science_outlined;
      case AppRoute.pharmacy:
        return Icons.medication_outlined;
      case AppRoute.billing:
        return Icons.credit_card_outlined;
      case AppRoute.staff:
        return Icons.badge_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isTablet = width < 1024;

    return Listener(
      onPointerDown: (_) => state.recordUserActivity(),
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: AppColors.canvas,
            body: Row(
              children: [
                if (isTablet)
                  _TabletSidebar(state: state)
                else
                  _DesktopSidebar(state: state),
                Expanded(
                  child: Column(
                    children: [
                      _TopHeader(
                        title: headerTitle,
                        meta: headerMeta ?? state.todayHeaderDate,
                        primaryAction: primaryAction,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(isTablet ? 18 : 24),
                          child: body,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (state.timeoutWarningOpen) SessionTimeoutOverlay(state: state),
        ],
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  final String title;
  final String meta;
  final Widget? primaryAction;

  const _TopHeader({required this.title, required this.meta, this.primaryAction});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.ink),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    meta,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
          if (primaryAction != null) const SizedBox(width: 12),
          ?primaryAction,
        ],
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final AppState state;

  const _DesktopSidebar({required this.state});

  Widget _group(String title, List<AppRoute> routes) {
    final visible = routes.where((r) => state.session?.canAccess(r.key) ?? false).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 6),
            child: Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.sidebarMuted)),
          ),
          ...visible.map((r) {
            final active = state.activeRoute == r;
            return Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: InkWell(
                onTap: () => state.navigate(r),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: active ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        AppShell.iconForRoute(r),
                        size: 17,
                        color: active ? AppColors.primary : const Color(0xFFCBD5E1),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r.label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                            color: active ? AppColors.primary : const Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = state.session!;
    return Container(
      width: 244,
      color: AppColors.navy,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(left: 8, bottom: 18),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0x1AFFFFFF))),
            ),
            child: Row(
              children: [
                Image.asset('assets/images/sltcare_mark.png', height: 32, fit: BoxFit.contain),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('SLT', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.3)),
                        Text('CARE', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ecoGreen, letterSpacing: -0.3)),
                      ],
                    ),
                    Text('Hospital System', style: TextStyle(fontSize: 11, color: AppColors.sidebarMuted)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _group('Overview', [AppRoute.dashboard, AppRoute.reports]),
                  _group('Clinical', [AppRoute.patients, AppRoute.doctors, AppRoute.appointments, AppRoute.emr]),
                  _group('Operations', [AppRoute.laboratory, AppRoute.pharmacy, AppRoute.billing, AppRoute.staff]),
                ],
              ),
            ),
          ),
          const Divider(color: Color(0x14FFFFFF), height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A5F),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x26FFFFFF)),
                  ),
                  child: Text(
                    session.initials,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.fullName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        (session.department != null &&
                                !session.role.toLowerCase().contains(session.department!.toLowerCase()))
                            ? '${session.role} · ${session.department}'
                            : session.role,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: AppColors.sidebarMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          _SidebarFooterAction(
            icon: Icons.key_outlined,
            label: 'Change Password',
            onTap: () => showChangePasswordModal(context, state),
          ),
          const SizedBox(height: 2),
          _SidebarFooterAction(
            icon: Icons.logout_rounded,
            label: 'Sign Out',
            isDestructive: true,
            onTap: () async {
              final ok = await confirmAction(
                context,
                title: 'Sign out of SLTCARE?',
                message: 'Any unsaved forms or notes will be cleared. You will need to sign in again.',
                confirmLabel: 'Sign Out',
                cancelLabel: 'Stay Signed In',
              );
              if (ok) state.logout();
            },
          ),
        ],
      ),
    );
  }
}

class _SidebarFooterAction extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isDestructive;
  final VoidCallback onTap;

  const _SidebarFooterAction({
    required this.icon,
    required this.label,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  State<_SidebarFooterAction> createState() => _SidebarFooterActionState();
}

class _SidebarFooterActionState extends State<_SidebarFooterAction> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = _hovered
        ? (widget.isDestructive ? const Color(0x1AEF4444) : const Color(0x12FFFFFF))
        : Colors.transparent;
    final fg = _hovered
        ? (widget.isDestructive ? const Color(0xFFFCA5A5) : Colors.white)
        : const Color(0xFF94A3B8);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 16, color: fg),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Screen 15 - Collapsed 72px Tablet Sidebar with 44x44px touch targets
class _TabletSidebar extends StatelessWidget {
  final AppState state;

  const _TabletSidebar({required this.state});

  @override
  Widget build(BuildContext context) {
    final visible = AppRoute.values.where((r) => state.session?.canAccess(r.key) ?? false).toList();
    return Container(
      width: 72,
      color: AppColors.navy,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Image.asset('assets/images/sltcare_mark.png', height: 28),
          ),
          const Divider(color: Color(0x1AFFFFFF), height: 1),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: visible.map((r) {
                  final active = state.activeRoute == r;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Tooltip(
                      message: r.label,
                      child: InkWell(
                        onTap: () => state.navigate(r),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            AppShell.iconForRoute(r),
                            size: 20,
                            color: active ? AppColors.primary : const Color(0xFFCBD5E1),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(color: Color(0x1AFFFFFF), height: 16),
          Tooltip(
            message: 'Change Password',
            child: InkWell(
              onTap: () => showChangePasswordModal(context, state),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: Color(0x1AFFFFFF), shape: BoxShape.circle),
                child: Text(
                  state.session?.initials ?? 'RK',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Tooltip(
            message: 'Logout',
            child: InkWell(
              onTap: state.logout,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0x1AFFFFFF), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.logout_rounded, size: 18, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
