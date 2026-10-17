import 'package:flutter/material.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_nav.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';

/// Customer "Profile" tab: signed-in account details and log out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.user ?? const {};
    final name = user['name']?.toString() ?? '';
    String field(String key) => user[key]?.toString() ?? '';
    return MobilePage(
        title: 'My Account',
        centerTitle: true,
        showBack: false,
        bottomNav:
            const AppBottomNav(current: NavTab.profile, role: 'customer'),
        child: PageBody(children: [
          Center(child: SqAvatar(name: name.isEmpty ? '?' : name, size: 96)),
          const SizedBox(height: 14),
          Text(name.isEmpty ? 'Serviqo customer' : name,
              textAlign: TextAlign.center,
              style: SqText.pageTitle.copyWith(fontSize: 24)),
          const SizedBox(height: 4),
          const Text('Customer account',
              textAlign: TextAlign.center, style: SqText.meta),
          const SizedBox(height: 22),
          SqCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(children: [
                if (field('phone').isNotEmpty)
                  SqKeyValueRow(
                      boxed: true,
                      icon: Icons.phone_outlined,
                      label: 'Phone',
                      value: field('phone')),
                if (field('email').isNotEmpty)
                  SqKeyValueRow(
                      boxed: true,
                      icon: Icons.mail_outline_rounded,
                      label: 'Email',
                      value: field('email')),
                SqKeyValueRow(
                    boxed: true,
                    icon: Icons.location_on_outlined,
                    label: 'City',
                    value: field('city').isEmpty ? 'Not set' : field('city'),
                    divider: false),
              ])),
          SqCard(
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.jobs),
              child: const Row(children: [
                SqIconBox(icon: Icons.assignment_outlined, size: 44),
                SizedBox(width: 14),
                Expanded(
                    child:
                        Text('My Service Requests', style: SqText.cardTitle)),
                Icon(Icons.chevron_right_rounded),
              ])),
          SqCard(
              onTap: () =>
                  Navigator.of(context).pushNamed(AppRoutes.jobHistory),
              child: const Row(children: [
                SqIconBox(icon: Icons.history_rounded, size: 44),
                SizedBox(width: 14),
                Expanded(
                    child:
                        Text('Job History · Preview', style: SqText.cardTitle)),
                Icon(Icons.chevron_right_rounded),
              ])),
          const SizedBox(height: 8),
          SqSecondaryButton(
              label: 'Log out',
              icon: Icons.logout_rounded,
              onPressed: () async {
                final done = await authTask(context, () async {
                  await AuthService.instance.logout();
                  return true;
                });
                if (context.mounted && done == true) {
                  Navigator.of(context)
                      .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
                }
              }),
        ]));
  }
}
