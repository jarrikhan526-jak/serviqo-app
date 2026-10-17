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
import 'customer_tracking_screens.dart' show openJobChat;
import 'tracking_widgets.dart';

String? _jobArg(BuildContext context, String? given) {
  final args = ModalRoute.of(context)?.settings.arguments;
  return given ?? (args is String ? args : null);
}

/// Loads the assigned job's detail (customer name, accepted proposal).
class _AssignedJob extends StatefulWidget {
  final JobTrackingRepository repo;
  final String? jobId;
  final String title;
  final Widget Function(BuildContext, TrackedJob) builder;
  const _AssignedJob(
      {required this.repo,
      required this.jobId,
      required this.title,
      required this.builder});
  @override
  State<_AssignedJob> createState() => _AssignedJobState();
}

class _AssignedJobState extends State<_AssignedJob> {
  Object? _error;
  bool _loading = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.jobId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.loadJob(widget.jobId!);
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
        final job =
            widget.jobId == null ? null : widget.repo.job(widget.jobId!);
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
                              art: SqArtKind.clipboard,
                              title: 'Job unavailable',
                              message: _error?.toString() ??
                                  'Open this job from My Assigned Jobs.'),
                          const SizedBox(height: 20),
                          SqPrimaryButton(
                              label: widget.jobId == null
                                  ? 'My Assigned Jobs'
                                  : 'Try again',
                              onPressed: widget.jobId == null
                                  ? () => Navigator.of(context)
                                      .pushReplacementNamed(
                                          AppRoutes.assignedJobs)
                                  : _load),
                        ]))));
      });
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
  void initState() {
    super.initState();
    repo.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final jobs = repo.jobs
            .where((j) => switch (_filter) {
                  'progress' => j.stage == TrackStage.inProgress,
                  'completed' => j.stage == TrackStage.completed,
                  _ => j.stage != TrackStage.cancelled,
                })
            .toList()
          ..sort((a, b) => a.isPast == b.isPast
              ? b.lastActivity.compareTo(a.lastActivity)
              : (a.isPast ? 1 : -1));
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
                onRefresh: repo.refresh,
                padding: const EdgeInsets.fromLTRB(Sq.gutter, 0, Sq.gutter, 24),
                children: [
                  const SqPageHeading(
                      eyebrow: 'Your work schedule',
                      title: 'My Assigned Jobs',
                      subtitle:
                          'Manage the jobs customers have assigned to you.'),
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
                  const SqSectionHeader(title: 'Your Current Jobs'),
                  TrackingStateView(
                      repo: repo,
                      empty: jobs.isEmpty,
                      emptyState: Column(children: [
                        const SqEmptyState(
                            art: SqArtKind.clipboard,
                            title: 'No assigned jobs yet',
                            message:
                                'When a customer accepts your proposal, the job appears here.'),
                        const SizedBox(height: 18),
                        SqSecondaryButton(
                            label: 'Browse Available Jobs',
                            onPressed: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.findJobs)),
                      ]),
                      children: [
                        for (final job in jobs)
                          TrackJobCard(
                              job: job,
                              workerView: true,
                              actionLabel:
                                  job.isPast ? 'View Details' : 'View Job',
                              onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.assignedJobDetail,
                                  arguments: job.id)),
                      ]),
                  const SizedBox(height: 4),
                  const SqInfoBanner(
                      circled: true,
                      text:
                          'Keep your customer updated through messages; they confirm when the job is complete.'),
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
    return _AssignedJob(
        repo: repo,
        jobId: _jobArg(context, jobId),
        title: 'Assigned Job',
        builder: (context, job) {
          final hint = switch (job.stage) {
            TrackStage.inProgress =>
              'When the work is finished, tell your customer. They confirm completion.',
            TrackStage.completed =>
              'The customer confirmed this job is complete.',
            _ => 'This job is not active.',
          };
          return MobilePage(
              title: 'Assigned Job',
              centerTitle: true,
              footer: Column(mainAxisSize: MainAxisSize.min, children: [
                SqSecondaryButton(
                    label: 'Message Customer',
                    icon: Icons.chat_outlined,
                    onPressed: () => openJobChat(context, repo, job)),
                if (job.isActive) ...[
                  const SizedBox(height: 12),
                  SqPrimaryButton(
                      label: 'Job Status',
                      onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.updateJobStatus,
                          arguments: job.id)),
                ],
              ]),
              child: PageBody(onRefresh: () => repo.loadJob(job.id), children: [
                Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SqBadgeSlot(child: stageBadge(job)),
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
                SqCard(
                    child: Row(children: [
                  SqAvatar(
                      name: job.customerName.isEmpty ? '?' : job.customerName,
                      size: 64),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(
                            job.customerName.isEmpty
                                ? 'Customer'
                                : job.customerName,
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
                      tooltip: 'Message customer',
                      onTap: () => openJobChat(context, repo, job)),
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
                              label: job.agreedPrice != null
                                  ? 'Agreed Price'
                                  : 'Budget',
                              value: priceLabel(job)),
                          SqKeyValueRow(
                              boxed: true,
                              icon: Icons.calendar_today_outlined,
                              label: 'Preferred Time',
                              value: job.schedule.isEmpty
                                  ? 'Flexible'
                                  : job.schedule,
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

// ─── 05 Job Status (worker) ─────────────────────────────────────────────────
class UpdateJobStatusScreen extends StatelessWidget {
  final JobTrackingRepository? repository;
  final String? jobId;
  const UpdateJobStatusScreen({super.key, this.repository, this.jobId});

  @override
  Widget build(BuildContext context) {
    final repo = trackingFor(repository);
    return _AssignedJob(
        repo: repo,
        jobId: _jobArg(context, jobId),
        title: 'Job Status',
        builder: (context, job) => MobilePage(
            title: 'Job Status',
            badge: 'Job progress',
            badgeIcon: Icons.trending_up_rounded,
            footer: Row(children: [
              Expanded(
                  flex: 2,
                  child: SqSecondaryButton(
                      label: 'Go Back',
                      onPressed: () => Navigator.of(context).maybePop())),
              const SizedBox(width: 12),
              Expanded(
                  flex: 3,
                  child: SqPrimaryButton(
                      label: 'Work Finished',
                      onPressed: job.isActive
                          ? () => Navigator.of(context).pushReplacementNamed(
                              AppRoutes.markCompleted,
                              arguments: job.id)
                          : null)),
            ]),
            child: PageBody(children: [
              const SqPageHeading(
                  title: 'Job status',
                  subtitle: 'See where this job is and what happens next.'),
              const SizedBox(height: 18),
              TrackJobHeader(job: job, lines: [
                if (job.customerName.isNotEmpty)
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
              const Text('What happens next', style: SqText.section),
              const SizedBox(height: 12),
              const SqSelectCard(
                  title: 'Assigned and in progress',
                  subtitle:
                      'The job became active when the customer accepted your proposal.',
                  icon: Icons.play_circle_outline_rounded,
                  selected: true,
                  showIndicator: false),
              const SizedBox(height: 10),
              SqSelectCard(
                  title: 'Tell the customer the work is finished',
                  subtitle: job.isActive
                      ? 'Send a completion message in your job conversation.'
                      : 'Not available for this job.',
                  icon: Icons.task_alt_rounded,
                  selected: false,
                  showIndicator: false,
                  onTap: job.isActive
                      ? () => Navigator.of(context).pushReplacementNamed(
                          AppRoutes.markCompleted,
                          arguments: job.id)
                      : null),
              const SizedBox(height: 14),
              const SqInfoBanner(
                  text:
                      'Only the customer can mark a job as completed. Your status updates reach them as messages.'),
            ])));
  }
}

// ─── 09 Work finished (worker) ──────────────────────────────────────────────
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
  final Map<String, bool> _checklist = {
    'Work completed as agreed': true,
    'Final checks performed': true,
  };
  bool _confirmed = true;
  bool _busy = false;
  bool _sent = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String _messageText() {
    final done = [
      for (final e in _checklist.entries)
        if (e.value) '✓ ${e.key}'
    ];
    return [
      'Work finished: ${_note.text.trim()}',
      ...done,
      'Please review the work and confirm completion in Serviqo.',
    ].join('\n');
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
      final conversationId = await repo.openJobConversation(job.id);
      await repo.sendMessage(conversationId, _messageText());
      // Judge only the message just sent; an earlier failed attempt may
      // still be listed with its retry option.
      final sent = repo.messages(conversationId).where((m) => m.mine);
      final failed = sent.isEmpty || sent.last.state != MessageState.sent;
      if (failed) {
        throw RepoActionException(
            'Your message could not be sent. Open the conversation to retry.');
      }
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _done(TrackedJob job) => MobilePage(
      title: 'Message sent',
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        SqSecondaryButton(
            label: 'Open Conversation',
            onPressed: () => openJobChat(context, repo, job)),
        const SizedBox(height: 12),
        SqPrimaryButton(
            label: 'Back to My Jobs',
            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.assignedJobs, (route) => route.isFirst)),
      ]),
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
        const Text('Customer notified',
            textAlign: TextAlign.center, style: SqText.pageTitle),
        const SizedBox(height: 10),
        Text(
            'Your completion message was sent to ${job.customerName.isEmpty ? 'the customer' : job.customerName}. They confirm when the work is complete.',
            textAlign: TextAlign.center,
            style: SqText.subtitle),
        const SizedBox(height: 22),
        TrackJobHeader(job: job, lines: [
          SqMetaLine(
              icon: Icons.account_balance_wallet_outlined,
              text: priceLabel(job),
              gap: 0),
        ]),
        const SqInfoBanner(
            circled: true,
            icon: Icons.schedule_rounded,
            text: 'The job stays In Progress until the customer confirms.'),
      ]));

  @override
  Widget build(BuildContext context) => _AssignedJob(
      repo: repo,
      jobId: _jobArg(context, widget.jobId),
      title: 'Finish this job',
      builder: (context, job) {
        if (_sent) return _done(job);
        final eligible = job.isActive;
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
                          label: 'Send to Customer',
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
                            if (job.customerName.isNotEmpty)
                              SqMetaLine(
                                  icon: Icons.person_outline_rounded,
                                  text: 'Customer: ${job.customerName}'),
                            SqMetaLine(
                                icon: Icons.account_balance_wallet_outlined,
                                text: priceLabel(job),
                                gap: 0),
                          ]),
                          if (!eligible)
                            const Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: SqInfoBanner(
                                    text:
                                        'This job is not active, so there is nothing to report.')),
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
                                  hintText: 'Describe the work you completed'),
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
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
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
                                  'This sends a message to your customer. Only the customer can mark the job completed.'),
                          const SizedBox(height: 10),
                          Semantics(
                              checked: _confirmed,
                              child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () =>
                                      setState(() => _confirmed = !_confirmed),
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
                                                    color: AppColors.navy900))),
                                      ])))),
                        ])))));
      });
}
