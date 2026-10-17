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

Widget _missing(BuildContext context, String title) => MobilePage(
    title: title,
    child: Center(
        child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SqEmptyState(
                  art: SqArtKind.clipboard,
                  title: 'Job not found',
                  message: 'Open this job from My Assigned Jobs.'),
              const SizedBox(height: 20),
              SqPrimaryButton(
                  label: 'My Assigned Jobs',
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.assignedJobs)),
            ]))));

void _message(
    BuildContext context, JobTrackingRepository repo, TrackedJob job) {
  final c = repo.conversationForJob(job.id);
  if (c == null) {
    authMessage(context, 'No conversation for this demo job yet.');
  } else {
    Navigator.of(context).pushNamed(AppRoutes.conversation, arguments: c.id);
  }
}

// ─── 03 My Assigned Jobs ────────────────────────────────────────────────────
class AssignedJobsScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  const AssignedJobsScreen({super.key, this.repository});
  @override
  State<AssignedJobsScreen> createState() => _AssignedJobsScreenState();
}

class _AssignedJobsScreenState extends State<AssignedJobsScreen> {
  late final repo = trackingFor(widget.repository);
  String _filter = 'all';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final jobs = repo.jobs
            .where((j) => switch (_filter) {
                  'assigned' => j.stage == TrackStage.assigned,
                  'progress' => j.stage == TrackStage.inProgress,
                  'completed' => j.stage == TrackStage.completed,
                  _ => j.stage != TrackStage.cancelled,
                })
            .toList()
          ..sort((a, b) => a.isPast == b.isPast ? 0 : (a.isPast ? 1 : -1));
        return MobilePage(
            title: 'My Assigned Jobs',
            showBack: false,
            trailing: SqIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                dot: repo.notifications.any((n) => !n.read),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.notifications)),
            bottomNav:
                const AppBottomNav(current: NavTab.myWork, role: 'worker'),
            child: PageBody(
                padding: const EdgeInsets.fromLTRB(Sq.gutter, 0, Sq.gutter, 24),
                children: [
                  const SqPageHeading(
                      eyebrow: 'Your work schedule',
                      title: 'My Assigned Jobs',
                      subtitle:
                          'Manage the jobs customers have assigned to you.'),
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
                  const SqSectionHeader(title: 'Your Current Jobs'),
                  if (jobs.isEmpty)
                    const SqEmptyState(
                        art: SqArtKind.clipboard,
                        title: 'No jobs here',
                        message: 'Jobs with this status will appear here.')
                  else
                    for (final job in jobs)
                      TrackJobCard(
                          job: job,
                          workerView: true,
                          actionLabel: job.isPast ? 'View Details' : 'View Job',
                          onTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.assignedJobDetail,
                              arguments: job.id)),
                  const SizedBox(height: 4),
                  const SqInfoBanner(
                      circled: true,
                      text:
                          'Keep job statuses updated so customers can track progress.'),
                ]));
      });
}

// ─── 04 Assigned Job Details ────────────────────────────────────────────────
class AssignedJobDetailScreen extends StatelessWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const AssignedJobDetailScreen({super.key, this.repository, this.jobId});

  @override
  Widget build(BuildContext context) {
    final repo = trackingFor(repository);
    final id = _jobArg(context, jobId);
    return ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final job = id == null ? null : repo.job(id);
          if (job == null) return _missing(context, 'Assigned Job');
          final hint = switch (job.stage) {
            TrackStage.assigned => 'Update the job status when you begin work.',
            TrackStage.inProgress when job.awaitingConfirmation =>
              'Waiting for ${job.customerName} to confirm the completed work.',
            TrackStage.inProgress =>
              'Mark the job as completed when the work is finished.',
            TrackStage.completed =>
              'The customer confirmed this job is complete.',
            _ => 'This job is no longer active.',
          };
          final canUpdate = job.isActive && !job.awaitingConfirmation;
          return MobilePage(
              title: 'Assigned Job',
              centerTitle: true,
              footer: Column(mainAxisSize: MainAxisSize.min, children: [
                SqSecondaryButton(
                    label: 'Message Customer',
                    icon: Icons.chat_outlined,
                    onPressed: () => _message(context, repo, job)),
                if (canUpdate) ...[
                  const SizedBox(height: 12),
                  SqPrimaryButton(
                      label: 'Update Job Status',
                      onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.updateJobStatus,
                          arguments: job.id)),
                ],
              ]),
              child: PageBody(children: [
                Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      stageBadge(job),
                      if (job.assignedAt != null)
                        Text('Assigned ${formatDate(job.assignedAt!)}',
                            style: SqText.meta),
                    ]),
                const SizedBox(height: 12),
                Text(job.title, style: SqText.pageTitle.copyWith(fontSize: 26)),
                const SizedBox(height: 8),
                Row(children: [
                  ServiceGlyphBox(category: job.category, size: 38),
                  const SizedBox(width: 12),
                  Text(job.category, style: SqText.subtitle),
                ]),
                const SizedBox(height: 16),
                const SqDemoNotice(
                    text:
                        'Sample job for preview. Status changes are not sent to the server or the customer.'),
                SqCard(
                    child: Row(children: [
                  SqAvatar(name: job.customerName, size: 64),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(job.customerName,
                            style: SqText.cardTitle.copyWith(fontSize: 17)),
                        const SizedBox(height: 6),
                        SqMetaLine(
                            icon: Icons.location_on_outlined,
                            text: job.location),
                        const SqMetaLine(
                            icon: Icons.person_outline_rounded,
                            text: 'Customer',
                            gap: 0),
                      ])),
                  SqIconButton(
                      icon: Icons.chat_outlined,
                      tooltip: 'Message ${job.customerName}',
                      onTap: () => _message(context, repo, job)),
                ])),
                SqCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Job Description', style: SqText.section),
                          const SizedBox(height: 8),
                          Text(job.description, style: SqText.body),
                        ])),
                SqCard(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Job Information', style: SqText.section),
                          const SizedBox(height: 4),
                          SqKeyValueRow(
                              boxed: true,
                              icon: Icons.account_balance_wallet_outlined,
                              label: 'Agreed Price',
                              value: formatPkr(job.price)),
                          SqKeyValueRow(
                              boxed: true,
                              icon: Icons.calendar_today_outlined,
                              label: 'Scheduled Date',
                              value: job.scheduleDate),
                          SqKeyValueRow(
                              boxed: true,
                              icon: Icons.schedule_rounded,
                              label: 'Preferred Time',
                              value: job.scheduleTime.isEmpty
                                  ? 'Flexible'
                                  : job.scheduleTime,
                              divider: false),
                        ])),
                SqCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Progress Summary', style: SqText.section),
                          const SizedBox(height: 14),
                          StageStepper(job: job),
                        ])),
                SqInfoBanner(text: hint),
              ]));
        });
  }
}

// ─── 05 Update Job Status ───────────────────────────────────────────────────
class UpdateJobStatusScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const UpdateJobStatusScreen({super.key, this.repository, this.jobId});
  @override
  State<UpdateJobStatusScreen> createState() => _UpdateJobStatusScreenState();
}

class _UpdateJobStatusScreenState extends State<UpdateJobStatusScreen> {
  late final repo = trackingFor(widget.repository);
  String? _choice;
  bool _busy = false;

  Future<void> _apply(TrackedJob job, String choice) async {
    if (_busy) return;
    if (choice == 'finish') {
      Navigator.of(context)
          .pushReplacementNamed(AppRoutes.markCompleted, arguments: job.id);
      return;
    }
    setState(() => _busy = true);
    try {
      await repo.startWork(job.id);
      if (mounted) {
        authMessage(context, 'Job moved to In Progress (demo).');
        Navigator.of(context).pop();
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
    if (job == null) return _missing(context, 'Update Job Status');
    final assigned = job.stage == TrackStage.assigned;
    final progress =
        job.stage == TrackStage.inProgress && !job.awaitingConfirmation;
    final choice = _choice ??
        (assigned
            ? 'start'
            : progress
                ? 'finish'
                : null);
    return PopScope(
        canPop: !_busy,
        child: MobilePage(
            title: 'Update Job Status',
            badge: 'Job progress',
            badgeIcon: Icons.trending_up_rounded,
            footer: Row(children: [
              Expanded(
                  flex: 2,
                  child: SqSecondaryButton(
                      label: 'Go Back',
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).maybePop())),
              const SizedBox(width: 12),
              Expanded(
                  flex: 3,
                  child: SqPrimaryButton(
                      label: choice == 'finish' ? 'Continue' : 'Start Work',
                      loading: _busy,
                      onPressed:
                          choice == null ? null : () => _apply(job, choice))),
            ]),
            child: PageBody(children: [
              const SqPageHeading(
                  title: 'Update job status',
                  subtitle: 'Let your customer know how the work is going.'),
              const SizedBox(height: 18),
              TrackJobHeader(job: job, lines: [
                SqMetaLine(
                    icon: Icons.person_outline_rounded,
                    text: 'Customer: ${job.customerName}'),
                SqMetaLine(
                    icon: Icons.calendar_today_outlined,
                    text: job.schedule,
                    gap: 0),
              ]),
              SqCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Current status', style: SqText.section),
                        const SizedBox(height: 14),
                        StageStepper(job: job),
                      ])),
              const SizedBox(height: 4),
              const Text('Choose an update', style: SqText.section),
              const SizedBox(height: 12),
              SqSelectCard(
                  title: 'Start work',
                  subtitle: assigned
                      ? 'Move the job to In Progress when you begin.'
                      : 'Work has already started.',
                  icon: Icons.play_circle_outline_rounded,
                  selected: choice == 'start',
                  onTap: assigned
                      ? () => setState(() => _choice = 'start')
                      : null),
              const SizedBox(height: 10),
              SqSelectCard(
                  title: 'Finish this job',
                  subtitle: progress
                      ? 'Submit a completion update for the customer.'
                      : 'Available after you start work.',
                  icon: Icons.task_alt_rounded,
                  selected: choice == 'finish',
                  onTap: progress
                      ? () => setState(() => _choice = 'finish')
                      : null),
              const SizedBox(height: 14),
              const SqInfoBanner(
                  text:
                      'Only the customer can confirm that a job is completed. In this preview, updates stay on this device.'),
            ])));
  }
}

// ─── 09 Mark Job as Completed ───────────────────────────────────────────────
class MarkCompletedScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const MarkCompletedScreen({super.key, this.repository, this.jobId});
  @override
  State<MarkCompletedScreen> createState() => _MarkCompletedScreenState();
}

class _MarkCompletedScreenState extends State<MarkCompletedScreen> {
  late final repo = trackingFor(widget.repository);
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  bool _seeded = false;

  // Sample wording from the Module 5 spec, only for the demo fan job.
  static const _sampleNote =
      'Ceiling fan installed successfully. Wiring connections checked and the fan tested for proper operation.';
  final Map<String, bool> _checklist = {
    'Installation completed': true,
    'Final safety checks performed': true,
  };
  bool _confirmed = true;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit(TrackedJob job) async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    if (!_confirmed) {
      authMessage(context, 'Confirm that the described work is complete.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      await repo.submitCompletion(job.id, note: _note.text, checklist: [
        for (final e in _checklist.entries)
          if (e.value) e.key
      ]);
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _pending(TrackedJob job) => MobilePage(
      title: 'Completion submitted',
      footer: SqPrimaryButton(
          label: 'Back to My Jobs',
          onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.assignedJobs, (route) => route.isFirst)),
      child: PageBody(children: [
        const SizedBox(height: 12),
        Center(
            child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                    color: AppColors.navy50,
                    borderRadius: BorderRadius.circular(30)),
                child: const Icon(Icons.hourglass_top_rounded,
                    size: 54, color: AppColors.navy600))),
        const SizedBox(height: 20),
        const Text('Completion submitted',
            textAlign: TextAlign.center, style: SqText.pageTitle),
        const SizedBox(height: 10),
        Text('Waiting for ${job.customerName} to confirm the completed work.',
            textAlign: TextAlign.center, style: SqText.subtitle),
        const SizedBox(height: 22),
        TrackJobHeader(job: job, lines: [
          SqMetaLine(
              icon: Icons.person_outline_rounded,
              text: 'Customer: ${job.customerName}'),
          SqMetaLine(
              icon: Icons.account_balance_wallet_outlined,
              text: 'Agreed price: ${formatPkr(job.price)}',
              gap: 0),
        ]),
        const SqInfoBanner(
            circled: true,
            icon: Icons.schedule_rounded,
            text:
                'The job stays In Progress until the customer confirms. Demo only — nothing was sent.'),
      ]));

  @override
  Widget build(BuildContext context) {
    final id = _jobArg(context, widget.jobId);
    return ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final job = id == null ? null : repo.job(id);
          if (job == null) return _missing(context, 'Finish this job');
          if (!_seeded) {
            _seeded = true;
            if (job.id == 'demo-fan') _note.text = _sampleNote;
          }
          if (job.awaitingConfirmation) return _pending(job);
          final eligible = job.stage == TrackStage.inProgress;
          return PopScope(
              canPop: !_busy,
              child: MobilePage(
                  title: 'Finish this job',
                  badge: 'Job progress',
                  badgeIcon: Icons.trending_up_rounded,
                  footer: Row(children: [
                    Expanded(
                        child: SqSecondaryButton(
                            label: 'Go Back',
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).maybePop())),
                    const SizedBox(width: 12),
                    Expanded(
                        flex: 2,
                        child: SqPrimaryButton(
                            label: 'Submit Completion',
                            loading: _busy,
                            onPressed: eligible ? () => _submit(job) : null)),
                  ]),
                  child: AbsorbPointer(
                      absorbing: _busy,
                      child: Form(
                          key: _form,
                          child: PageBody(children: [
                            const SqPageHeading(
                                title: 'Finish this job',
                                subtitle:
                                    'Let your customer know the work is complete.'),
                            const SizedBox(height: 18),
                            TrackJobHeader(job: job, lines: [
                              SqMetaLine(
                                  icon: Icons.person_outline_rounded,
                                  text: 'Customer: ${job.customerName}'),
                              SqMetaLine(
                                  icon: Icons.account_balance_wallet_outlined,
                                  text: 'Agreed price: ${formatPkr(job.price)}',
                                  gap: 0),
                            ]),
                            if (!eligible)
                              const Padding(
                                  padding: EdgeInsets.only(bottom: 12),
                                  child: SqInfoBanner(
                                      icon: Icons.play_circle_outline_rounded,
                                      text:
                                          'Start work first. Completion can be submitted once the job is In Progress.')),
                            const SizedBox(height: 4),
                            const Text('Work completed', style: SqText.section),
                            const SizedBox(height: 10),
                            TextFormField(
                                controller: _note,
                                maxLines: 5,
                                minLines: 3,
                                maxLength: 1000,
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.45,
                                    color: AppColors.navy900),
                                decoration: const InputDecoration(
                                    hintText:
                                        'Describe the work you completed'),
                                validator: (v) => (v?.trim().length ?? 0) < 10
                                    ? 'Describe the completed work (at least 10 characters).'
                                    : null),
                            const SizedBox(height: 6),
                            for (final item in _checklist.keys)
                              InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => setState(() =>
                                      _checklist[item] = !_checklist[item]!),
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                      child: Row(children: [
                                        SqCheckIndicator(
                                            selected: _checklist[item]!,
                                            size: 24),
                                        const SizedBox(width: 12),
                                        Expanded(
                                            child: Text(item,
                                                style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.navy900))),
                                      ]))),
                            const SizedBox(height: 10),
                            const SqInfoBanner(
                                text:
                                    'The customer will be asked to confirm the completed work.'),
                            const SizedBox(height: 10),
                            Semantics(
                                checked: _confirmed,
                                child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => setState(
                                        () => _confirmed = !_confirmed),
                                    child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 8),
                                        child: Row(children: [
                                          SqCheckIndicator(
                                              selected: _confirmed,
                                              size: 26,
                                              square: true),
                                          const SizedBox(width: 12),
                                          const Expanded(
                                              child: Text(
                                                  'I confirm the work described above has been completed.',
                                                  style: TextStyle(
                                                      fontSize: 14.5,
                                                      height: 1.4,
                                                      color:
                                                          AppColors.navy900))),
                                        ])))),
                          ])))));
        });
  }
}
