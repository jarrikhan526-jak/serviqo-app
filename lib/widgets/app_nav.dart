import 'package:flutter/material.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

enum NavTab { home, myJobs, messages, profile, findJobs, proposals, myWork }

class _NavItem {
  final NavTab tab;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  const _NavItem(this.tab, this.label, this.icon, this.activeIcon, this.route);
}

const _customerTabs = [
  _NavItem(NavTab.home, 'Home', Icons.home_outlined, Icons.home_rounded,
      AppRoutes.home),
  _NavItem(NavTab.myJobs, 'My Jobs', Icons.assignment_outlined,
      Icons.assignment_rounded, AppRoutes.jobs),
  _NavItem(NavTab.messages, 'Messages', Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded, AppRoutes.messages),
  _NavItem(NavTab.profile, 'Profile', Icons.person_outline_rounded,
      Icons.person_rounded, AppRoutes.account),
];

const _workerTabs = [
  _NavItem(NavTab.home, 'Home', Icons.home_outlined, Icons.home_rounded,
      AppRoutes.home),
  _NavItem(NavTab.findJobs, 'Find Jobs', Icons.assignment_outlined,
      Icons.assignment_rounded, AppRoutes.findJobs),
  _NavItem(NavTab.proposals, 'Proposals', Icons.description_outlined,
      Icons.description_rounded, AppRoutes.myProposals),
  _NavItem(NavTab.myWork, 'My Jobs', Icons.work_outline_rounded,
      Icons.work_rounded, AppRoutes.assignedJobs),
  _NavItem(NavTab.profile, 'Profile', Icons.person_outline_rounded,
      Icons.person_rounded, AppRoutes.workerProfile),
];

/// Role-aware bottom navigation matching the reference tab bars.
class AppBottomNav extends StatelessWidget {
  final NavTab current;
  final String? role;
  const AppBottomNav({super.key, required this.current, this.role});

  void _go(BuildContext context, _NavItem item) {
    if (item.tab == current) return;
    if (item.route == AppRoutes.home) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil(
          item.route, (route) => route.settings.name == AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final worker = (role ?? AuthService.instance.user?['role']) == 'worker';
    final items = worker ? _workerTabs : _customerTabs;
    return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Container(
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.navy600.withValues(alpha: .05),
                      blurRadius: 16,
                      offset: const Offset(0, -4))
                ]),
            child: SafeArea(
                top: false,
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                    child: Row(
                        children: items.map((item) {
                      final active = item.tab == current;
                      return Expanded(
                          child: Semantics(
                              selected: active,
                              button: true,
                              child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => _go(context, item),
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 4),
                                      child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                                active
                                                    ? item.activeIcon
                                                    : item.icon,
                                                size: 26,
                                                color: active
                                                    ? AppColors.navy600
                                                    : const Color(0xFF6B78A8)),
                                            const SizedBox(height: 3),
                                            Text(item.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: active
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: active
                                                        ? AppColors.navy600
                                                        : const Color(
                                                            0xFF6B78A8))),
                                            const SizedBox(height: 5),
                                            AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 200),
                                                width: active ? 26 : 0,
                                                height: 3,
                                                decoration: BoxDecoration(
                                                    color: AppColors.cyan500,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            2))),
                                          ])))));
                    }).toList())))));
  }
}
