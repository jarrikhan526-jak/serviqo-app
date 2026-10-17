import 'package:flutter/material.dart';
import '../../models/service_job.dart';
import '../../models/tracking.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/job_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_nav.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../bidding/bidding_widgets.dart';
import '../jobs/job_widgets.dart';
import '../tracking/tracking_widgets.dart';

String _firstName() {
  final name = AuthService.instance.user?['name']?.toString().trim() ?? '';
  return name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;
}

class _Greeting extends StatelessWidget {
  final String subtitle;
  final bool unread;
  const _Greeting({required this.subtitle, required this.unread});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(Sq.gutter, 14, Sq.gutter, 0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Welcome back,', style: SqText.eyebrow),
          const SizedBox(height: 2),
          Text(_firstName(), style: SqText.pageTitle),
          const SizedBox(height: 6),
          Text(subtitle, style: SqText.subtitle),
        ])),
        const SizedBox(width: 12),
        SqIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            dot: unread,
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications)),
      ]));
}

class _Stat {
  final String value;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  const _Stat(this.value, this.label, this.icon, this.onTap);
}

class _StatRow extends StatelessWidget {
  final List<_Stat> stats;
  const _StatRow({required this.stats});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 320 &&
                MediaQuery.textScalerOf(context).scale(14) <= 17
            ? stats.length
            : 1;
        final width = (box.maxWidth - 10 * (columns - 1)) / columns;
        return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: stats
                .map((s) => SizedBox(
                    width: width,
                    child: SqCard(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.all(12),
                        onTap: s.onTap,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SqIconBox(icon: s.icon, size: 36),
                              const SizedBox(height: 10),
                              Text(s.value,
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy900)),
                              Text(s.label, maxLines: 2, style: SqText.caption),
                            ]))))
                .toList());
      });
}

class _QuickLink extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _QuickLink(this.icon, this.title, this.subtitle, this.onTap);
  @override
  Widget build(BuildContext context) => SqCard(
      onTap: onTap,
      child: Row(children: [
        SqIconBox(icon: icon, size: 44),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: SqText.cardTitle),
          const SizedBox(height: 2),
          Text(subtitle, style: SqText.caption),
        ])),
        const Icon(Icons.chevron_right_rounded, color: AppColors.navy900),
      ]));
}

// ─── Customer dashboard ─────────────────────────────────────────────────────
class CustomerDashboardScreen extends StatefulWidget {
  final JobService? jobs;
  final JobTrackingRepository? repository;
  const CustomerDashboardScreen({super.key, this.jobs, this.repository});
  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  late final JobService _jobs = widget.jobs ?? JobService();
  late final repo = trackingFor(widget.repository);
  JobPageData? _open;
  JobPageData? _recent;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final results = await Future.wait([
        _jobs.list(status: 'open', limit: 1),
        _jobs.list(limit: 3),
        repo.refresh(),
      ]);
      if (mounted) {
        setState(() {
          _open = results[0] as JobPageData;
          _recent = results[1] as JobPageData;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _go(String route, [Object? args]) async {
    await Navigator.of(context).pushNamed(route, arguments: args);
    if (mounted) _load();
  }

  Widget _hero() => Container(
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [
            AppColors.navy600,
            Color(0xFF0B3C8C),
            Color(0xFF0A7C8A)
          ]),
          borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Need something fixed?',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        const SizedBox(height: 4),
        Text('Post a job and connect with verified professionals.',
            style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: Colors.white.withValues(alpha: .85))),
        const SizedBox(height: 14),
        Material(
            color: AppColors.cyan500,
            shape: const StadiumBorder(),
            child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => _go(AppRoutes.jobCreate),
                child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.add_rounded,
                          size: 20, color: AppColors.navy900),
                      SizedBox(width: 6),
                      Text('Post a Job',
                          style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy900)),
                    ])))),
      ]));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final active = repo.jobs.where((j) => j.isActive).toList();
        final unreadMessages =
            repo.conversations.fold<int>(0, (sum, c) => sum + c.unread);
        final openRequests = (_recent?.jobs ?? const <ServiceJob>[])
            .where((j) => j.status == 'open')
            .toList();
        return MobilePage(
            title: 'Home',
            showHeader: false,
            bottomNav:
                const AppBottomNav(current: NavTab.home, role: 'customer'),
            child: Column(children: [
              _Greeting(
                  subtitle: 'What do you need help with today?',
                  unread: repo.notifications.any((n) => !n.read)),
              Expanded(
                  child: PageBody(onRefresh: _load, children: [
                if (_error != null)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SqInfoBanner(
                          icon: Icons.cloud_off_outlined,
                          text: _error.toString())),
                _hero(),
                _StatRow(stats: [
                  _Stat(
                      _open == null ? '–' : '${_open!.total}',
                      'Open requests',
                      Icons.assignment_outlined,
                      () => _go(AppRoutes.jobs)),
                  _Stat(
                      repo.loading && repo.jobs.isEmpty
                          ? '–'
                          : '${active.length}',
                      'Active jobs',
                      Icons.timeline_outlined,
                      () => _go(AppRoutes.activeJobs)),
                  _Stat(
                      '$unreadMessages',
                      'Unread messages',
                      Icons.chat_bubble_outline_rounded,
                      () => _go(AppRoutes.messages)),
                ]),
                const SizedBox(height: 22),
                SqSectionHeader(
                    title: 'Active Jobs',
                    trailing: SqArrowLink(
                        label: 'View all',
                        color: AppColors.cyan700,
                        onTap: () => _go(AppRoutes.activeJobs))),
                if (active.isEmpty)
                  SqCard(
                      child: Text(
                          repo.loading
                              ? 'Loading your jobs…'
                              : 'No active jobs. Accept a proposal to start one.',
                          style: SqText.meta))
                else
                  for (final job in active.take(2))
                    TrackJobCard(
                        job: job,
                        actionLabel: 'Track Job',
                        onTap: () => _go(AppRoutes.trackJob, job.id)),
                const SizedBox(height: 10),
                SqSectionHeader(
                    title: 'Recent Requests',
                    trailing: SqArrowLink(
                        label: 'View all',
                        color: AppColors.cyan700,
                        onTap: () => _go(AppRoutes.jobs))),
                if (_recent == null && _error == null)
                  const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()))
                else if ((_recent?.jobs ?? const []).isEmpty)
                  const SqCard(
                      child: Text('You have not posted a service request yet.',
                          style: SqText.meta))
                else
                  for (final job in _recent!.jobs)
                    JobSummary(
                        job: job,
                        onTap: () => _go(AppRoutes.jobDetail, job.id)),
                if (openRequests.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _QuickLink(
                      Icons.auto_awesome_outlined,
                      'Recommended workers',
                      'AI-matched verified workers for "${openRequests.first.text('title')}"',
                      () => _go(
                          AppRoutes.recommendations, openRequests.first.id)),
                ],
                _QuickLink(
                    Icons.history_rounded,
                    'Job History',
                    'Completed jobs and their activity',
                    () => _go(AppRoutes.jobHistory)),
              ])),
            ]));
      });
}

// ─── Worker dashboard ───────────────────────────────────────────────────────
class WorkerDashboardScreen extends StatefulWidget {
  final DashboardService? service;
  final JobService? jobs;
  final JobTrackingRepository? repository;
  const WorkerDashboardScreen(
      {super.key, this.service, this.jobs, this.repository});
  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  late final DashboardService _service = widget.service ?? DashboardService();
  late final JobService _jobs = widget.jobs ?? JobService();
  late final repo = trackingFor(widget.repository);
  WorkerDashboardData? _data;
  JobPageData? _openJobs;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final results = await Future.wait<Object?>([
        _service.worker(),
        _jobs.list(limit: 3),
        repo.refresh(),
      ]);
      if (mounted) {
        setState(() {
          _data = results[0] as WorkerDashboardData;
          _openJobs = results[1] as JobPageData;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _go(String route, [Object? args]) async {
    await Navigator.of(context).pushNamed(route, arguments: args);
    if (mounted) _load();
  }

  Widget _verification(WorkerDashboardData d) {
    if (d.cnicVerified && d.platformVerified) {
      return const SqInfoBanner(
          circled: true,
          icon: Icons.verified_user_outlined,
          text: 'Your account is verified. You can submit proposals.');
    }
    final text = d.rejectionReason.isNotEmpty
        ? 'Identity verification needs changes: ${d.rejectionReason}'
        : d.cnicSubmitted
            ? 'Your identity verification is under review. You can submit proposals once it is approved.'
            : 'Upload your CNIC from the Serviqo web dashboard. Proposals require an approved identity verification.';
    return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFFFF7E8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF4D29C))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.pending_actions_outlined,
              color: AppColors.warning, size: 22),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 14, height: 1.45, color: AppColors.navy900))),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return ListenableBuilder(
        listenable: repo,
        builder: (context, _) => MobilePage(
            title: 'Home',
            showHeader: false,
            bottomNav: const AppBottomNav(current: NavTab.home, role: 'worker'),
            child: Column(children: [
              _Greeting(
                  subtitle: 'Here is your work at a glance.',
                  unread: repo.notifications.any((n) => !n.read)),
              Expanded(
                  child: PageBody(onRefresh: _load, children: [
                if (_error != null)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(children: [
                        SqInfoBanner(
                            icon: Icons.cloud_off_outlined,
                            text: _error.toString()),
                        const SizedBox(height: 10),
                        SqSecondaryButton(label: 'Try again', onPressed: _load),
                      ])),
                if (d != null) ...[
                  _verification(d),
                  const SizedBox(height: 16),
                ],
                _StatRow(stats: [
                  _Stat(
                      d == null ? '–' : '${d.pendingBids}',
                      'Pending proposals',
                      Icons.description_outlined,
                      () => _go(AppRoutes.myProposals)),
                  _Stat(
                      d == null ? '–' : '${d.activeJobs}',
                      'Active jobs',
                      Icons.work_outline_rounded,
                      () => _go(AppRoutes.assignedJobs)),
                  _Stat(
                      d == null ? '–' : '${d.completedJobs}',
                      'Completed',
                      Icons.task_alt_rounded,
                      () => _go(AppRoutes.assignedJobs)),
                ]),
                if (d != null && d.totalReviews > 0) ...[
                  const SizedBox(height: 10),
                  _QuickLink(
                      Icons.star_border_rounded,
                      '${d.rating.toStringAsFixed(1)} rating',
                      '${d.totalReviews} customer reviews',
                      () => _go(AppRoutes.workerReviews,
                          AuthService.instance.user?['_id']?.toString())),
                ],
                const SizedBox(height: 22),
                SqSectionHeader(
                    title: 'Assigned Jobs',
                    trailing: SqArrowLink(
                        label: 'View all',
                        color: AppColors.cyan700,
                        onTap: () => _go(AppRoutes.assignedJobs))),
                if (repo.jobs.where((j) => j.isActive).isEmpty)
                  SqCard(
                      child: Text(
                          repo.loading
                              ? 'Loading your jobs…'
                              : 'No active jobs right now.',
                          style: SqText.meta))
                else
                  for (final job in repo.jobs.where((j) => j.isActive).take(2))
                    TrackJobCard(
                        job: job,
                        workerView: true,
                        actionLabel: 'View Job',
                        onTap: () => _go(AppRoutes.assignedJobDetail, job.id)),
                const SizedBox(height: 10),
                SqSectionHeader(
                    title: 'New Open Jobs',
                    trailing: SqArrowLink(
                        label: 'Find jobs',
                        color: AppColors.cyan700,
                        onTap: () => _go(AppRoutes.findJobs))),
                if (_openJobs == null && _error == null)
                  const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()))
                else if ((_openJobs?.jobs ?? const []).isEmpty)
                  const SqCard(
                      child:
                          Text('No open jobs right now.', style: SqText.meta))
                else
                  for (final job in _openJobs!.jobs)
                    OpenJobCard(
                        job: job,
                        onView: () => _go(AppRoutes.workerJobDetail, job.id)),
                _QuickLink(
                    Icons.chat_bubble_outline_rounded,
                    'Messages',
                    'Conversations with your customers',
                    () => _go(AppRoutes.messages)),
              ])),
            ])));
  }
}
