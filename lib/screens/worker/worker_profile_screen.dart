import 'package:flutter/material.dart';
import '../../models/worker_profile.dart';
import '../../routes/app_routes.dart';
import '../../services/worker_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/common_widgets.dart';
import 'worker_widgets.dart';

class WorkerProfileScreen extends StatefulWidget {
  final WorkerService? service;
  const WorkerProfileScreen({super.key, this.service});
  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  late final WorkerService _service = widget.service ?? WorkerService();
  WorkerProfile? _profile;
  Object? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _profile = null;
    });
    try {
      final profile = await _service.profile();
      if (mounted) setState(() => _profile = profile);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _edit(int step) async {
    await Navigator.of(context).pushNamed(AppRoutes.workerSetup,
        arguments: {'step': step, 'editing': true});
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => WorkerPage(
      title: 'My Worker Profile',
      child: _error != null
          ? WorkerError(error: _error!, retry: _load)
          : _profile == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.all(20), children: [
                    if (_profile!.needsSetup)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: PrimaryButton(
                              label: 'Complete your profile',
                              onPressed: () async {
                                await Navigator.of(context)
                                    .pushNamed(AppRoutes.workerSetup);
                                if (mounted) _load();
                              })),
                    WorkerProfileBody(
                        profile: _profile!,
                        edit: _edit,
                        showReviews: () => Navigator.of(context).pushNamed(
                            AppRoutes.workerReviews,
                            arguments: _profile!.id)),
                    SecondaryButton(
                        label: 'Log out',
                        onPressed: () async {
                          final done = await authTask(context, () async {
                            await AuthService.instance.logout();
                            return true;
                          });
                          if (context.mounted && done == true) {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                                AppRoutes.login, (_) => false);
                          }
                        }),
                  ])));
}
