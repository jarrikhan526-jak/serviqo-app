import 'package:flutter/material.dart';
import '../../demo/job_tracking_demo.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_nav.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import 'tracking_widgets.dart';

String? _jobArg(BuildContext context, String? given) {
  final args = ModalRoute.of(context)?.settings.arguments;
  return given ?? (args is String ? args : null);
}

Widget _unavailable(BuildContext context, String title) => MobilePage(
    title: title,
    child: Center(
        child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SqEmptyState(
                  art: SqArtKind.history,
                  title: 'Job not found',
                  message: 'Open this job from My Active Jobs.'),
              const SizedBox(height: 20),
              SqPrimaryButton(
                  label: 'My Active Jobs',
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.activeJobs)),
            ]))));

void _openConversation(
    BuildContext context, JobTrackingRepository repo, TrackedJob job) {
  final c = repo.conversationForJob(job.id);
  if (c == null) {
    authMessage(context, 'No conversation for this demo job yet.');
    return;
  }
  Navigator.of(context).pushNamed(AppRoutes.conversation, arguments: c.id);
}

// ─── 01 My Active Jobs ──────────────────────────────────────────────────────
class ActiveJobsScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  const ActiveJobsScreen({super.key, this.repository});
  @override
  State<ActiveJobsScreen> createState() => _ActiveJobsScreenState();
}

class _ActiveJobsScreenState extends State<ActiveJobsScreen> {
  late final repo = trackingFor(widget.repository);
  String _filter = 'all';

  bool _matches(TrackedJob j) => switch (_filter) {
        'assigned' => j.stage == TrackStage.assigned,
        'progress' => j.stage == TrackStage.inProgress,
        'completed' => j.stage == TrackStage.completed,
        _ => j.stage != TrackStage.cancelled,
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final jobs = repo.jobs.where(_matches).toList()
          ..sort((a, b) => a.isPast == b.isPast
              ? b.lastActivity.compareTo(a.lastActivity)
              : a.isPast
                  ? 1
                  : -1);
        final unread = repo.notifications.any((n) => !n.read);
        return MobilePage(
            title: 'My Active Jobs',
            trailing: SqIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                dot: unread,
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.notifications)),
            bottomNav:
                const AppBottomNav(current: NavTab.myJobs, role: 'customer'),
            child: PageBody(children: [
              const SqPageHeading(
                  title: 'My Active Jobs',
                  subtitle: 'Track your ongoing service requests.'),
              const SizedBox(height: 16),
              const SqDemoNotice(),
              SqFilterChips<String>(
                  options: const {
                    'all': 'All',
                    'assigned': 'Assigned',
                    'progress': 'In Progress',
                    'completed': 'Completed'
                  },
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v)),
              const SizedBox(height: 18),
              const SqSectionHeader(title: 'Your Jobs'),
              if (jobs.isEmpty)
                const SqEmptyState(
                    art: SqArtKind.clipboard,
                    title: 'No jobs here',
                    message: 'Jobs with this status will appear here.')
              else
                for (final job in jobs)
                  TrackJobCard(
                      job: job,
                      actionLabel: job.isPast ? 'View Details' : 'Track Job',
                      onTap: () => Navigator.of(context).pushNamed(
                          job.isPast
                              ? AppRoutes.jobHistory
                              : AppRoutes.trackJob,
                          arguments: job.id)),
              const SizedBox(height: 4),
              SqCard(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.jobHistory),
                  child: const Row(children: [
                    SqIconBox(icon: Icons.history_rounded, size: 44),
                    SizedBox(width: 14),
                    Expanded(
                        child: Text('Job History & Activity',
                            style: SqText.cardTitle)),
                    Icon(Icons.chevron_right_rounded, color: AppColors.navy900),
                  ])),
            ]));
      });
}

// ─── 02 Track Job ───────────────────────────────────────────────────────────
class TrackJobScreen extends StatelessWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const TrackJobScreen({super.key, this.repository, this.jobId});

  @override
  Widget build(BuildContext context) {
    final repo = trackingFor(repository);
    final id = _jobArg(context, jobId);
    return ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final job = id == null ? null : repo.job(id);
          if (job == null) return _unavailable(context, 'Track Job');
          void activity() => Navigator.of(context)
              .pushNamed(AppRoutes.jobHistory, arguments: job.id);
          return MobilePage(
              title: 'Track Job',
              centerTitle: true,
              trailing: PopupMenuButton<String>(
                  tooltip: 'More actions',
                  onSelected: (v) => v == 'chat'
                      ? _openConversation(context, repo, job)
                      : activity(),
                  itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'activity',
                            child: Text('View job activity')),
                        PopupMenuItem(
                            value: 'chat', child: Text('Message worker')),
                      ],
                  child: const IgnorePointer(
                      child: SqIconButton(
                          icon: Icons.more_vert_rounded,
                          tooltip: 'More actions'))),
              footer: Column(mainAxisSize: MainAxisSize.min, children: [
                SqSecondaryButton(
                    label: 'Message Worker',
                    onPressed: () => _openConversation(context, repo, job)),
                const SizedBox(height: 12),
                if (job.awaitingConfirmation)
                  SqPrimaryButton(
                      label: 'Review & Confirm',
                      onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.confirmCompletion,
                          arguments: job.id))
                else
                  SqPrimaryButton(
                      label: 'View Job Activity', onPressed: activity),
              ]),
              child: PageBody(children: [
                const SqDemoNotice(
                    text:
                        'Preview with sample data. Job progress is not connected to the server yet.'),
                TrackJobHeader(job: job, lines: [
                  SqMetaLine(
                      icon: Icons.location_on_outlined, text: job.location),
                  SqMetaLine(
                      icon: Icons.account_balance_wallet_outlined,
                      text: formatPkr(job.price)),
                  SqMetaLine(
                      icon: Icons.calendar_today_outlined,
                      text: job.schedule,
                      gap: 0),
                ]),
                const SizedBox(height: 8),
                const SqSectionHeader(title: 'Job Progress'),
                StageProgress(job: job),
                if (job.awaitingConfirmation) ...[
                  const SizedBox(height: 12),
                  SqCard(
                      color: AppColors.cyan50,
                      borderColor: AppColors.cyan500.withValues(alpha: .45),
                      child: Row(children: [
                        const SqIconBox(
                            icon: Icons.task_alt_rounded, size: 44, teal: true),
                        const SizedBox(width: 14),
                        Expanded(
                            child: Text(
                                '${job.workerName} marked this job complete. Review the update and confirm.',
                                style: SqText.value)),
                      ])),
                ],
                const SizedBox(height: 14),
                const SqSectionHeader(title: 'Assigned Worker'),
                SqCard(
                    child: Row(children: [
                  SqAvatar(name: job.workerName, size: 60),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(job.workerName,
                            style: SqText.cardTitle.copyWith(fontSize: 17)),
                        const SizedBox(height: 2),
                        Text(
                            '${job.workerTrade} · ${job.workerYears} years experience',
                            style: SqText.meta),
                      ])),
                  SqIconButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      tooltip: 'Message ${job.workerName}',
                      onTap: () => _openConversation(context, repo, job)),
                ])),
                const SqInfoBanner(
                    circled: true,
                    text: 'Updates appear here as your job progresses.'),
              ]));
        });
  }
}

// ─── 10 Confirm Job Completion ──────────────────────────────────────────────
class ConfirmCompletionScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const ConfirmCompletionScreen({super.key, this.repository, this.jobId});
  @override
  State<ConfirmCompletionScreen> createState() =>
      _ConfirmCompletionScreenState();
}

class _ConfirmCompletionScreenState extends State<ConfirmCompletionScreen> {
  late final repo = trackingFor(widget.repository);
  bool _complete = true;
  bool _busy = false;

  Future<void> _confirm(TrackedJob job) async {
    if (_busy) return;
    if (!_complete) {
      _openConversation(context, repo, job);
      return;
    }
    setState(() => _busy = true);
    try {
      await repo.confirmCompletion(job.id);
      if (mounted) {
        Navigator.of(context)
            .pushReplacementNamed(AppRoutes.jobCompleted, arguments: job.id);
      }
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = _jobArg(context, widget.jobId);
    final job = id == null ? null : repo.job(id);
    if (job == null) return _unavailable(context, 'Confirm Job Completion');
    final ready = job.awaitingConfirmation;
    return PopScope(
        canPop: !_busy,
        child: MobilePage(
            title: 'Confirm Job Completion',
            footer: ready
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    SqSecondaryButton(
                        label: 'Message Worker',
                        onPressed: _busy
                            ? null
                            : () => _openConversation(context, repo, job)),
                    const SizedBox(height: 12),
                    SqPrimaryButton(
                        label: _complete
                            ? 'Confirm Completion'
                            : 'Discuss the Issue',
                        loading: _busy,
                        onPressed: () => _confirm(job)),
                  ])
                : SqPrimaryButton(
                    label: 'Back to Track Job',
                    onPressed: () => Navigator.of(context).maybePop()),
            child: AbsorbPointer(
                absorbing: _busy,
                child: PageBody(children: [
                  const SqPageHeading(
                      title: 'Confirm Job Completion',
                      subtitle: 'Review the finished work before confirming.'),
                  const SizedBox(height: 16),
                  const SqDemoNotice(
                      text:
                          'Sample completion update. Confirming changes this demo only; nothing is sent to the server.'),
                  TrackJobHeader(job: job, badge: false, lines: [
                    SqMetaLine(
                        icon: Icons.location_on_outlined, text: job.location),
                    SqMetaLine(
                        icon: Icons.person_outline_rounded,
                        text: 'Worker: ${job.workerName}'),
                    SqMetaLine(
                        icon: Icons.account_balance_wallet_outlined,
                        text: 'Agreed price: ${formatPkr(job.price)}',
                        gap: 0),
                  ]),
                  const SizedBox(height: 6),
                  const SqSectionHeader(title: 'Completion Update'),
                  if (!ready)
                    const SqCard(
                        child: Text(
                            'The worker has not submitted a completion update yet.',
                            style: SqText.meta))
                  else
                    SqCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SqIconBox(
                                  icon: Icons.check_circle_outline_rounded,
                                  size: 40,
                                  teal: true),
                              const SizedBox(width: 14),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    const Text(
                                        'Worker marked this job complete',
                                        style: SqText.cardTitle),
                                    const SizedBox(height: 6),
                                    Text(job.completionNote ?? '',
                                        style: SqText.body),
                                    for (final item in job.completionChecklist)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(top: 6),
                                          child: Row(children: [
                                            const Icon(Icons.check_rounded,
                                                size: 17,
                                                color: AppColors.cyan700),
                                            const SizedBox(width: 8),
                                            Expanded(
                                                child: Text(item,
                                                    style: SqText.caption)),
                                          ])),
                                    const SizedBox(height: 8),
                                    Text(formatDate(job.completionSubmittedAt!),
                                        style: SqText.caption),
                                  ])),
                            ])),
                  if (ready) ...[
                    const SizedBox(height: 10),
                    const Text('Is the work completed?', style: SqText.section),
                    const SizedBox(height: 12),
                    SqSelectCard(
                        title: 'Yes, the work is complete',
                        selected: _complete,
                        onTap: () => setState(() => _complete = true)),
                    const SizedBox(height: 10),
                    SqSelectCard(
                        title: 'I need to discuss an issue',
                        subtitle: 'The job stays In Progress.',
                        selected: !_complete,
                        onTap: () => setState(() => _complete = false)),
                    const SizedBox(height: 14),
                    const SqInfoBanner(
                        text:
                            'Confirm only after you are satisfied that the agreed work is finished.'),
                  ],
                ]))));
  }
}

// ─── 11 Job Completed Successfully ──────────────────────────────────────────
class JobCompletedScreen extends StatelessWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const JobCompletedScreen({super.key, this.repository, this.jobId});
  @override
  Widget build(BuildContext context) {
    final repo = trackingFor(repository);
    final id = _jobArg(context, jobId);
    final job = id == null ? null : repo.job(id);
    if (job == null || job.stage != TrackStage.completed) {
      return _unavailable(context, 'Job completed');
    }
    void toJobs() => Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.activeJobs, (r) => r.settings.name == AppRoutes.home);
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) toJobs();
        },
        child: MobilePage(
            title: 'Job completed',
            showBack: false,
            footer: Column(mainAxisSize: MainAxisSize.min, children: [
              SqPrimaryButton(
                  label: 'View Job History',
                  onPressed: () => Navigator.of(context).pushReplacementNamed(
                      AppRoutes.jobHistory,
                      arguments: job.id)),
              const SizedBox(height: 12),
              SqSecondaryButton(label: 'Back to My Jobs', onPressed: toJobs),
            ]),
            child: PageBody(children: [
              const Center(child: SqSuccessHero()),
              const SizedBox(height: 18),
              const Text('Job completed!',
                  textAlign: TextAlign.center, style: SqText.pageTitle),
              const SizedBox(height: 10),
              const Text(
                  "You've confirmed that your service request is complete.",
                  textAlign: TextAlign.center,
                  style: SqText.subtitle),
              const SizedBox(height: 24),
              TrackJobHeader(job: job, lines: [
                SqMetaLine(
                    icon: Icons.person_outline_rounded,
                    text: 'Worker: ${job.workerName}'),
                SqMetaLine(
                    icon: Icons.location_on_outlined, text: job.location),
                SqMetaLine(
                    icon: Icons.account_balance_wallet_outlined,
                    text: 'Agreed price: ${formatPkr(job.price)}',
                    gap: 0),
              ]),
              const SqInfoBanner(
                  circled: true,
                  icon: Icons.history_rounded,
                  text: 'This job has been added to your job history.'),
              const SizedBox(height: 10),
              const Text('Demo only — not saved to the server.',
                  textAlign: TextAlign.center, style: SqText.caption),
            ])));
  }
}

// ─── 12 Job History & Activity ──────────────────────────────────────────────
class JobHistoryScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const JobHistoryScreen({super.key, this.repository, this.jobId});
  @override
  State<JobHistoryScreen> createState() => _JobHistoryScreenState();
}

class _JobHistoryScreenState extends State<JobHistoryScreen> {
  late final repo = trackingFor(widget.repository);
  String _filter = 'all';
  String? _selected;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _selected = _jobArg(context, widget.jobId);
    }
  }

  List<TrackedJob> get _jobs => repo.jobs
      .where((j) => switch (_filter) {
            'completed' => j.stage == TrackStage.completed,
            'cancelled' => j.stage == TrackStage.cancelled,
            _ => true,
          })
      .toList()
    ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));

  Future<void> _pick(List<TrackedJob> jobs) async {
    final chosen = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        backgroundColor: AppColors.background,
        builder: (context) => SafeArea(
                child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    children: [
                  const Text('Choose a job', style: SqText.section),
                  const SizedBox(height: 12),
                  for (final j in jobs)
                    SqCard(
                        onTap: () => Navigator.of(context).pop(j.id),
                        borderColor: j.id == _selected
                            ? AppColors.cyan500
                            : AppColors.border,
                        child: Row(children: [
                          ServiceGlyphBox(category: j.category, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(j.title, style: SqText.cardTitle),
                                Text(formatDate(j.lastActivity),
                                    style: SqText.caption),
                              ])),
                          stageBadge(j),
                        ])),
                ])));
    if (chosen != null && mounted) setState(() => _selected = chosen);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final jobs = _jobs;
        final job = jobs.where((j) => j.id == _selected).firstOrNull ??
            jobs.firstOrNull;
        return MobilePage(
            title: 'Job History',
            trailing: SqIconButton(
                icon: Icons.filter_alt_outlined,
                tooltip: 'Choose a job',
                onTap: jobs.isEmpty ? null : () => _pick(jobs)),
            footer: SqPrimaryButton(
                label: 'Back to My Jobs',
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.activeJobs,
                    (r) => r.settings.name == AppRoutes.home)),
            child: PageBody(children: [
              const SqPageHeading(
                  title: 'Job History',
                  subtitle: 'Review your past jobs and important updates.'),
              const SizedBox(height: 16),
              const SqDemoNotice(
                  text:
                      'Sample activity records for preview. They are not loaded from the server.'),
              SqFilterChips<String>(
                  options: const {
                    'all': 'All',
                    'completed': 'Completed',
                    'cancelled': 'Cancelled'
                  },
                  selected: _filter,
                  onSelected: (v) => setState(() {
                        _filter = v;
                      })),
              const SizedBox(height: 18),
              if (job == null)
                const SqEmptyState(
                    art: SqArtKind.history,
                    title: 'No jobs in this view',
                    message: 'Completed and cancelled jobs will appear here.')
              else ...[
                SqCard(
                    onTap: jobs.length > 1 ? () => _pick(jobs) : null,
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ServiceGlyphBox(category: job.category, size: 56),
                          const SizedBox(width: 14),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Row(children: [
                                  Expanded(
                                      child: Text(job.title,
                                          style: SqText.cardTitle)),
                                  if (jobs.length > 1)
                                    const Icon(Icons.unfold_more_rounded,
                                        color: AppColors.navy600),
                                ]),
                                const SizedBox(height: 6),
                                SqMetaLine(
                                    icon: Icons.location_on_outlined,
                                    text: job.location),
                                if (job.workerName.isNotEmpty)
                                  SqMetaLine(
                                      icon: Icons.person_outline_rounded,
                                      text: 'Worker: ${job.workerName}'),
                                Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    runSpacing: 4,
                                    children: [
                                      const Text('Status: ',
                                          style: SqText.meta),
                                      SqBadgeSlot(child: stageBadge(job)),
                                    ]),
                              ])),
                        ])),
                if (jobs.length > 1)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                          '${jobs.length} jobs in this view · tap the card to switch',
                          style: SqText.caption)),
                const SizedBox(height: 8),
                const SqSectionHeader(title: 'Activity Timeline'),
                ActivityTimeline(events: job.events),
              ],
            ]));
      });
}
