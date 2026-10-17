import 'package:flutter/material.dart';
import '../../models/tracking.dart';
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

/// Opens the job conversation with the other party and shows it.
Future<void> openJobChat(
    BuildContext context, JobTrackingRepository repo, TrackedJob job) async {
  try {
    final id = await repo.openJobConversation(job.id);
    if (context.mounted) {
      Navigator.of(context).pushNamed(AppRoutes.conversation, arguments: id);
    }
  } catch (e) {
    if (context.mounted) authMessage(context, e);
  }
}

/// Loads a job's full detail once and rebuilds when the repository changes.
class _JobLoader extends StatefulWidget {
  final JobTrackingRepository repo;
  final String? jobId;
  final String title;
  final Widget Function(BuildContext, TrackedJob) builder;
  const _JobLoader(
      {required this.repo,
      required this.jobId,
      required this.title,
      required this.builder});
  @override
  State<_JobLoader> createState() => _JobLoaderState();
}

class _JobLoaderState extends State<_JobLoader> {
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.jobId;
    if (id == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.loadJob(id);
    } catch (e) {
      _error = e;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.repo,
      builder: (context, _) {
        final id = widget.jobId;
        final job = id == null ? null : widget.repo.job(id);
        if (job != null) return widget.builder(context, job);
        return MobilePage(
            title: widget.title,
            child: Center(
                child: _loading
                    ? const CircularProgressIndicator()
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          SqEmptyState(
                              art: SqArtKind.history,
                              title: 'Job unavailable',
                              message: _error?.toString() ??
                                  'Open this job from My Active Jobs.'),
                          const SizedBox(height: 20),
                          SqPrimaryButton(
                              label:
                                  id == null ? 'My Active Jobs' : 'Try again',
                              onPressed: id == null
                                  ? () => Navigator.of(context)
                                      .pushReplacementNamed(
                                          AppRoutes.activeJobs)
                                  : _load),
                        ]))));
      });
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

  @override
  void initState() {
    super.initState();
    repo.refresh();
  }

  bool _matches(TrackedJob j) => switch (_filter) {
        'progress' => j.stage == TrackStage.inProgress,
        'completed' => j.stage == TrackStage.completed,
        _ =>
          j.stage == TrackStage.inProgress || j.stage == TrackStage.completed,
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
        return MobilePage(
            title: 'My Active Jobs',
            trailing: SqIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                dot: repo.notifications.any((n) => !n.read),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.notifications)),
            bottomNav:
                const AppBottomNav(current: NavTab.myJobs, role: 'customer'),
            child: PageBody(onRefresh: repo.refresh, children: [
              const SqPageHeading(
                  title: 'My Active Jobs',
                  subtitle: 'Track your ongoing service requests.'),
              const SizedBox(height: 16),
              SqFilterChips<String>(
                  options: const {
                    'all': 'All',
                    'progress': 'In Progress',
                    'completed': 'Completed'
                  },
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v)),
              const SizedBox(height: 18),
              const SqSectionHeader(title: 'Your Jobs'),
              TrackingStateView(
                  repo: repo,
                  empty: jobs.isEmpty,
                  emptyState: Column(children: [
                    SqEmptyState(
                        art: SqArtKind.clipboard,
                        title: _filter == 'all'
                            ? 'No jobs to track yet'
                            : 'No jobs here',
                        message: _filter == 'all'
                            ? 'Jobs appear here once you accept a worker\'s proposal.'
                            : 'Jobs with this status will appear here.'),
                    const SizedBox(height: 18),
                    SqSecondaryButton(
                        label: 'My Service Requests',
                        onPressed: () =>
                            Navigator.of(context).pushNamed(AppRoutes.jobs)),
                  ]),
                  children: [
                    for (final job in jobs)
                      TrackJobCard(
                          job: job,
                          actionLabel:
                              job.isPast ? 'View Details' : 'Track Job',
                          onTap: () => Navigator.of(context).pushNamed(
                              job.isPast
                                  ? AppRoutes.jobHistory
                                  : AppRoutes.trackJob,
                              arguments: job.id)),
                  ]),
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
    return _JobLoader(
        repo: repo,
        jobId: _jobArg(context, jobId),
        title: 'Track Job',
        builder: (context, job) {
          void activity() => Navigator.of(context)
              .pushNamed(AppRoutes.jobHistory, arguments: job.id);
          return MobilePage(
              title: 'Track Job',
              centerTitle: true,
              trailing: PopupMenuButton<String>(
                  tooltip: 'More actions',
                  onSelected: (v) => v == 'chat'
                      ? openJobChat(context, repo, job)
                      : v == 'details'
                          ? Navigator.of(context)
                              .pushNamed(AppRoutes.jobDetail, arguments: job.id)
                          : activity(),
                  itemBuilder: (_) => [
                        const PopupMenuItem(
                            value: 'activity',
                            child: Text('View job activity')),
                        const PopupMenuItem(
                            value: 'details', child: Text('Job details')),
                        if (job.hasWorker)
                          const PopupMenuItem(
                              value: 'chat', child: Text('Message worker')),
                      ],
                  child: const IgnorePointer(
                      child: SqIconButton(
                          icon: Icons.more_vert_rounded,
                          tooltip: 'More actions'))),
              footer: Column(mainAxisSize: MainAxisSize.min, children: [
                if (job.hasWorker) ...[
                  SqSecondaryButton(
                      label: 'Message Worker',
                      onPressed: () => openJobChat(context, repo, job)),
                  const SizedBox(height: 12),
                ],
                if (job.isActive)
                  SqPrimaryButton(
                      label: 'Confirm Completion',
                      onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.confirmCompletion,
                          arguments: job.id))
                else
                  SqPrimaryButton(
                      label: 'View Job Activity', onPressed: activity),
              ]),
              child: PageBody(onRefresh: () => repo.loadJob(job.id), children: [
                TrackJobHeader(job: job, lines: [
                  SqMetaLine(
                      icon: Icons.location_on_outlined, text: job.location),
                  SqMetaLine(
                      icon: Icons.account_balance_wallet_outlined,
                      text: priceLabel(job)),
                  SqMetaLine(
                      icon: Icons.calendar_today_outlined,
                      text: job.schedule,
                      gap: 0),
                ]),
                const SizedBox(height: 8),
                const SqSectionHeader(title: 'Job Progress'),
                StageProgress(job: job),
                if (job.hasWorker) ...[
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
                          Text(job.workerSummary, style: SqText.meta),
                        ])),
                    SqIconButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        tooltip: 'Message ${job.workerName}',
                        onTap: () => openJobChat(context, repo, job)),
                  ])),
                ],
                SqInfoBanner(
                    circled: true,
                    text: job.isActive
                        ? 'Only you can mark this job completed. Confirm once the agreed work is finished.'
                        : 'Status updates from your worker and the server appear here.'),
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
      await openJobChat(context, repo, job);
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
  Widget build(BuildContext context) => _JobLoader(
      repo: repo,
      jobId: _jobArg(context, widget.jobId),
      title: 'Confirm Job Completion',
      builder: (context, job) {
        final ready = job.isActive;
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
                                : () => openJobChat(context, repo, job)),
                        const SizedBox(height: 12),
                        SqPrimaryButton(
                            label: _complete
                                ? 'Confirm Completion'
                                : 'Discuss the Issue',
                            loading: _busy,
                            onPressed: () => _confirm(job)),
                      ])
                    : SqPrimaryButton(
                        label: 'Back',
                        onPressed: () => Navigator.of(context).maybePop()),
                child: AbsorbPointer(
                    absorbing: _busy,
                    child: PageBody(children: [
                      const SqPageHeading(
                          title: 'Confirm Job Completion',
                          subtitle:
                              'Review the finished work before confirming.'),
                      const SizedBox(height: 16),
                      TrackJobHeader(job: job, badge: !ready, lines: [
                        SqMetaLine(
                            icon: Icons.location_on_outlined,
                            text: job.location),
                        if (job.hasWorker)
                          SqMetaLine(
                              icon: Icons.person_outline_rounded,
                              text: 'Worker: ${job.workerName}'),
                        SqMetaLine(
                            icon: Icons.account_balance_wallet_outlined,
                            text: job.agreedPrice != null
                                ? 'Agreed price: ${formatPkr(job.agreedPrice!)}'
                                : 'Budget: ${job.budget}',
                            gap: 0),
                      ]),
                      if (!ready)
                        SqInfoBanner(
                            text: job.stage == TrackStage.completed
                                ? 'This job is already completed.'
                                : 'Only active jobs with an assigned worker can be completed.')
                      else ...[
                        const SizedBox(height: 10),
                        const Text('Is the work completed?',
                            style: SqText.section),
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
                                'Confirm only after you are satisfied that the agreed work is finished. This cannot be undone.'),
                      ],
                    ]))));
      });
}

// ─── 11 Job Completed Successfully ──────────────────────────────────────────
class JobCompletedScreen extends StatelessWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const JobCompletedScreen({super.key, this.repository, this.jobId});
  @override
  Widget build(BuildContext context) {
    final repo = trackingFor(repository);
    void toJobs() => Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.activeJobs, (r) => r.settings.name == AppRoutes.home);
    return _JobLoader(
        repo: repo,
        jobId: _jobArg(context, jobId),
        title: 'Job completed',
        builder: (context, job) => PopScope(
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
                      onPressed: () => Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.jobHistory,
                              arguments: job.id)),
                  const SizedBox(height: 12),
                  SqSecondaryButton(
                      label: 'Back to My Jobs', onPressed: toJobs),
                ]),
                child: PageBody(children: [
                  const Center(child: SqSuccessHero()),
                  const SizedBox(height: 18),
                  Text(
                      job.stage == TrackStage.completed
                          ? 'Job completed!'
                          : 'Completion not confirmed',
                      textAlign: TextAlign.center,
                      style: SqText.pageTitle),
                  const SizedBox(height: 10),
                  Text(
                      job.stage == TrackStage.completed
                          ? "You've confirmed that your service request is complete."
                          : 'This job has not been marked completed.',
                      textAlign: TextAlign.center,
                      style: SqText.subtitle),
                  const SizedBox(height: 24),
                  TrackJobHeader(job: job, lines: [
                    if (job.hasWorker)
                      SqMetaLine(
                          icon: Icons.person_outline_rounded,
                          text: 'Worker: ${job.workerName}'),
                    SqMetaLine(
                        icon: Icons.location_on_outlined, text: job.location),
                    SqMetaLine(
                        icon: Icons.account_balance_wallet_outlined,
                        text: priceLabel(job),
                        gap: 0),
                  ]),
                  const SqInfoBanner(
                      circled: true,
                      icon: Icons.history_rounded,
                      text: 'This job has been added to your job history.'),
                ]))));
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
  void initState() {
    super.initState();
    repo.refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _selected = _jobArg(context, widget.jobId);
      if (_selected != null) repo.loadJob(_selected!).catchError((_) => null);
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
                          SqBadgeSlot(child: stageBadge(j)),
                        ])),
                ])));
    if (chosen != null && mounted) {
      setState(() => _selected = chosen);
      repo.loadJob(chosen).catchError((_) => null);
    }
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
            child: PageBody(onRefresh: repo.refresh, children: [
              const SqPageHeading(
                  title: 'Job History',
                  subtitle: 'Review your past jobs and important updates.'),
              const SizedBox(height: 16),
              SqFilterChips<String>(
                  options: const {
                    'all': 'All',
                    'completed': 'Completed',
                    'cancelled': 'Cancelled'
                  },
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v)),
              const SizedBox(height: 18),
              TrackingStateView(
                  repo: repo,
                  empty: job == null,
                  emptyState: const SqEmptyState(
                      art: SqArtKind.history,
                      title: 'No jobs in this view',
                      message:
                          'Jobs with an assigned worker and completed jobs appear here.'),
                  children: job == null
                      ? const []
                      : [
                          SqCard(
                              onTap: jobs.length > 1 ? () => _pick(jobs) : null,
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ServiceGlyphBox(
                                        category: job.category, size: 56),
                                    const SizedBox(width: 14),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Row(children: [
                                            Expanded(
                                                child: Text(job.title,
                                                    style: SqText.cardTitle)),
                                            if (jobs.length > 1)
                                              const Icon(
                                                  Icons.unfold_more_rounded,
                                                  color: AppColors.navy600),
                                          ]),
                                          const SizedBox(height: 6),
                                          SqMetaLine(
                                              icon: Icons.location_on_outlined,
                                              text: job.location),
                                          if (job.hasWorker)
                                            SqMetaLine(
                                                icon: Icons
                                                    .person_outline_rounded,
                                                text:
                                                    'Worker: ${job.workerName}'),
                                          Wrap(
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              runSpacing: 4,
                                              children: [
                                                const Text('Status: ',
                                                    style: SqText.meta),
                                                SqBadgeSlot(
                                                    child: stageBadge(job)),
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
                          const SqInfoBanner(
                              text:
                                  'Activity is based on saved job and proposal timestamps.'),
                        ]),
            ]));
      });
}
