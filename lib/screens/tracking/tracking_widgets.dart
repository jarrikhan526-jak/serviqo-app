import 'package:flutter/material.dart';
import '../../models/tracking.dart';
import '../../services/tracking_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';

/// The signed-in account's Module 5 data from the central API.
JobTrackingRepository trackingFor(JobTrackingRepository? given) =>
    given ?? ApiJobTrackingRepository.forCurrentUser();

SqStatusBadge stageBadge(TrackedJob job) => switch (job.stage) {
      TrackStage.posted =>
        const SqStatusBadge(label: 'Open', tone: SqTone.teal),
      TrackStage.inProgress =>
        const SqStatusBadge(label: 'In Progress', tone: SqTone.blue),
      TrackStage.completed =>
        const SqStatusBadge(label: 'Completed', tone: SqTone.green),
      TrackStage.cancelled =>
        const SqStatusBadge(label: 'Cancelled', tone: SqTone.red),
    };

/// Agreed price when a proposal was accepted, otherwise the posted budget.
String priceLabel(TrackedJob job) =>
    job.agreedPrice != null ? formatPkr(job.agreedPrice!) : job.budget;

/// Loading / error / empty wrapper shared by the Module 5 lists.
class TrackingStateView extends StatelessWidget {
  final JobTrackingRepository repo;
  final bool empty;
  final Widget emptyState;
  final List<Widget> children;
  const TrackingStateView(
      {super.key,
      required this.repo,
      required this.empty,
      required this.emptyState,
      required this.children});
  @override
  Widget build(BuildContext context) {
    if (repo.loading && empty) {
      return const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()));
    }
    if (repo.error != null && empty) {
      return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(children: [
            const SqIconBox(icon: Icons.cloud_off_outlined, size: 64),
            const SizedBox(height: 14),
            Text(repo.error.toString(),
                textAlign: TextAlign.center, style: SqText.body),
            const SizedBox(height: 16),
            SqPrimaryButton(label: 'Try again', onPressed: repo.refresh),
          ]));
    }
    if (empty) return emptyState;
    return Column(children: [
      if (repo.error != null)
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SqInfoBanner(
                icon: Icons.cloud_off_outlined,
                text: 'Showing the last loaded data. ${repo.error}')),
      ...children,
    ]);
  }
}

/// Job card with glyph, title, badge, three meta lines and a footer action.
class TrackJobCard extends StatelessWidget {
  final TrackedJob job;
  final bool workerView;
  final String actionLabel;
  final VoidCallback onTap;
  const TrackJobCard(
      {super.key,
      required this.job,
      required this.onTap,
      required this.actionLabel,
      this.workerView = false});
  @override
  Widget build(BuildContext context) {
    final lines = workerView
        ? [
            if (job.customerName.isNotEmpty)
              SqMetaLine(
                  icon: Icons.person_outline_rounded, text: job.customerName),
            SqMetaLine(icon: Icons.location_on_outlined, text: job.location),
            SqMetaLine(
                icon: Icons.account_balance_wallet_outlined,
                text: priceLabel(job)),
            if (job.isActive && job.schedule.isNotEmpty)
              SqMetaLine(
                  icon: Icons.calendar_today_outlined,
                  text: job.schedule,
                  gap: 0),
          ]
        : [
            SqMetaLine(icon: Icons.location_on_outlined, text: job.location),
            if (job.hasWorker)
              SqMetaLine(
                  icon: Icons.person_outline_rounded, text: job.workerName),
            SqMetaLine(
                icon: Icons.account_balance_wallet_outlined,
                text: priceLabel(job),
                gap: 0),
          ];
    return SqCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ServiceGlyphBox(category: job.category, size: 60),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(job.title, style: SqText.cardTitle)),
                    const SizedBox(width: 8),
                    SqBadgeSlot(child: stageBadge(job)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: Column(children: lines)),
                    if (!workerView)
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.navy900),
                  ]),
                ])),
          ]),
          const SizedBox(height: 8),
          if (workerView)
            Align(
                alignment: Alignment.centerRight,
                child: SqPillButton(label: actionLabel, onTap: onTap))
          else ...[
            const Divider(height: 14),
            Row(children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 18, color: Sq.muted),
              const SizedBox(width: 10),
              Expanded(
                  child:
                      Text(formatDate(job.lastActivity), style: SqText.meta)),
              SqArrowLink(label: actionLabel, onTap: onTap),
            ]),
          ],
        ]));
  }
}

/// Compact card header used on detail screens.
class TrackJobHeader extends StatelessWidget {
  final TrackedJob job;
  final List<Widget> lines;
  final bool badge;
  const TrackJobHeader(
      {super.key, required this.job, required this.lines, this.badge = true});
  @override
  Widget build(BuildContext context) => SqCard(
      padding: const EdgeInsets.all(16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ServiceGlyphBox(category: job.category, size: 60),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(job.title, style: SqText.cardTitle)),
            if (badge) ...[
              const SizedBox(width: 8),
              SqBadgeSlot(child: stageBadge(job))
            ],
          ]),
          const SizedBox(height: 8),
          ...lines,
        ])),
      ]));
}

class _Step {
  final String title;
  final List<String> lines;
  final bool done;
  final bool current;
  const _Step(this.title, this.lines,
      {this.done = false, this.current = false});
}

/// Vertical Posted → Assigned → In Progress → Completed tracker (screen 02).
/// Accepting a proposal assigns the worker and starts the job (status
/// "active"); only the owning customer can mark it completed.
class StageProgress extends StatelessWidget {
  final TrackedJob job;
  const StageProgress({super.key, required this.job});

  List<_Step> get _steps {
    final s = job.stage;
    final assigned = s == TrackStage.inProgress || s == TrackStage.completed;
    final done = s == TrackStage.completed;
    return [
      _Step('Posted',
          [formatDate(job.postedAt), 'Your service request was posted.'],
          done: true),
      _Step(
          'Assigned',
          assigned
              ? [
                  if (job.hasWorker) '${job.workerName} selected',
                  if (job.assignedAt != null) formatDate(job.assignedAt!),
                  'You accepted a proposal for this job.'
                ]
              : ['Waiting for you to accept a proposal.'],
          done: assigned),
      _Step(
          'In Progress',
          assigned
              ? [
                  done
                      ? 'The assigned worker carried out the job.'
                      : 'The job is active with your assigned worker.',
                  if (!done) 'Message your worker for progress updates.'
                ]
              : ['Starts when a worker is assigned.'],
          done: done,
          current: s == TrackStage.inProgress),
      _Step(
          'Completed',
          done
              ? [
                  if (job.completedAt != null) formatDate(job.completedAt!),
                  'You confirmed the work is complete.'
                ]
              : [
                  'Pending your confirmation.',
                  'Confirm once you are satisfied the agreed work is finished.'
                ],
          done: done),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    return Column(children: [
      for (var i = 0; i < steps.length; i++)
        _row(steps[i],
            first: i == 0,
            last: i == steps.length - 1,
            nextDone: i + 1 < steps.length &&
                (steps[i + 1].done || steps[i + 1].current)),
    ]);
  }

  Widget _row(_Step step,
      {required bool first, required bool last, required bool nextDone}) {
    final marker = step.done
        ? Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
                color: AppColors.cyan500, shape: BoxShape.circle),
            child:
                const Icon(Icons.check_rounded, size: 18, color: Colors.white))
        : step.current
            ? Container(
                width: 30,
                height: 30,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.cyan500, width: 2.5)),
                child: Container(
                    decoration: const BoxDecoration(
                        color: AppColors.navy600, shape: BoxShape.circle)))
            : Container(
                width: 26,
                height: 26,
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFB7BFE3), width: 2)));
    return Semantics(
        label:
            '${step.title}: ${step.done ? 'done' : step.current ? 'current' : 'upcoming'}',
        child: Container(
            decoration: step.current
                ? BoxDecoration(
                    color: AppColors.cyan50,
                    borderRadius: BorderRadius.circular(14))
                : null,
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
            child: IntrinsicHeight(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  SizedBox(
                      width: 30,
                      child: Column(children: [
                        Container(
                            width: 2,
                            height: 12,
                            color: first
                                ? Colors.transparent
                                : step.done || step.current
                                    ? AppColors.cyan500
                                    : const Color(0xFFB7BFE3)),
                        marker,
                        Expanded(
                            child: Container(
                                width: 2,
                                color: last
                                    ? Colors.transparent
                                    : nextDone && step.done
                                        ? AppColors.cyan500
                                        : const Color(0xFFB7BFE3))),
                      ])),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Padding(
                          padding: const EdgeInsets.only(top: 14, bottom: 16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(step.title, style: SqText.cardTitle),
                                const SizedBox(height: 3),
                                for (final (i, line) in step.lines.indexed)
                                  Text(line,
                                      style: i == 0 &&
                                              step.done &&
                                              step.title == 'Assigned'
                                          ? SqText.value.copyWith(
                                              fontWeight: FontWeight.w500)
                                          : SqText.caption
                                              .copyWith(fontSize: 13.5)),
                              ]))),
                ]))));
  }
}

/// Horizontal four-stage summary (screen 04).
class StageStepper extends StatelessWidget {
  final TrackedJob job;
  const StageStepper({super.key, required this.job});
  @override
  Widget build(BuildContext context) {
    final current = switch (job.stage) {
      TrackStage.posted => 0,
      TrackStage.inProgress => 2,
      _ => 3,
    };
    const labels = ['Posted', 'Assigned', 'In Progress', 'Completed'];
    final complete = job.stage == TrackStage.completed;
    return Column(children: [
      Row(children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0)
            Expanded(
                child: Container(
                    height: 2.5,
                    color: i <= current
                        ? AppColors.cyan500
                        : const Color(0xFFD5DAF0))),
          _dot(i < current || complete, i == current && !complete),
        ],
      ]),
      const SizedBox(height: 8),
      Row(children: [
        for (var i = 0; i < 4; i++)
          Expanded(
              child: Text(labels[i],
                  textAlign: i == 0
                      ? TextAlign.left
                      : i == 3
                          ? TextAlign.right
                          : TextAlign.center,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          i == current ? FontWeight.w700 : FontWeight.w500,
                      color: i == current
                          ? AppColors.navy900
                          : AppColors.textSecondary))),
      ]),
    ]);
  }

  Widget _dot(bool done, bool current) => Container(
      width: 28,
      height: 28,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppColors.cyan500 : Colors.white,
          border: Border.all(
              color:
                  done || current ? AppColors.cyan500 : const Color(0xFFB7BFE3),
              width: 2.5)),
      child: done
          ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
          : current
              ? Container(
                  decoration: const BoxDecoration(
                      color: AppColors.cyan500, shape: BoxShape.circle))
              : null);
}

/// Vertical activity timeline card (screen 12).
class ActivityTimeline extends StatelessWidget {
  final List<TrackEvent> events;
  const ActivityTimeline({super.key, required this.events});
  @override
  Widget build(BuildContext context) => SqCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Column(children: [
        for (var i = 0; i < events.length; i++)
          IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                SizedBox(
                    width: 26,
                    child: Column(children: [
                      Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: events[i].milestone
                                  ? AppColors.cyan500
                                  : AppColors.cyan50,
                              border: Border.all(
                                  color: AppColors.cyan500, width: 2)),
                          child: Icon(Icons.check_rounded,
                              size: 14,
                              color: events[i].milestone
                                  ? Colors.white
                                  : AppColors.cyan700)),
                      if (i < events.length - 1)
                        Expanded(
                            child: Container(
                                width: 2,
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                color: const Color(0xFFD5DAF0))),
                    ])),
                const SizedBox(width: 14),
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(events[i].title,
                                  style: SqText.cardTitle.copyWith(
                                      color: events[i].milestone
                                          ? AppColors.cyan700
                                          : AppColors.navy900)),
                              const SizedBox(height: 2),
                              Text(events[i].description, style: SqText.meta),
                              const SizedBox(height: 4),
                              Text(
                                  '${formatDate(events[i].at)} · ${formatTime(events[i].at)}',
                                  style: SqText.caption
                                      .copyWith(fontWeight: FontWeight.w600)),
                            ]))),
              ])),
      ]));
}

class DateDivider extends StatelessWidget {
  final String label;
  const DateDivider({super.key, required this.label});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(children: [
        const Expanded(child: Divider(color: AppColors.border)),
        Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
                color: AppColors.navy50,
                borderRadius: BorderRadius.circular(20)),
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary))),
        const Expanded(child: Divider(color: AppColors.border)),
      ]));
}

class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onRetry;
  const ChatBubble({super.key, required this.message, this.onRetry});
  @override
  Widget build(BuildContext context) {
    final mine = message.mine;
    final status = switch (message.state) {
      MessageState.sending => 'Sending…',
      MessageState.failed => 'Not sent',
      MessageState.sent => formatTime(message.at),
    };
    return Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .74),
            child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                    crossAxisAlignment: mine
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Container(
                          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                          decoration: BoxDecoration(
                              color:
                                  mine ? AppColors.navy600 : AppColors.surface,
                              border: mine
                                  ? null
                                  : Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(18),
                                  topRight: const Radius.circular(18),
                                  bottomLeft: Radius.circular(mine ? 18 : 4),
                                  bottomRight: Radius.circular(mine ? 4 : 18))),
                          child: Text(message.text,
                              style: TextStyle(
                                  fontSize: 15,
                                  height: 1.4,
                                  color: mine
                                      ? Colors.white
                                      : AppColors.navy900))),
                      const SizedBox(height: 4),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        if (message.state == MessageState.failed)
                          const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: Icon(Icons.error_outline_rounded,
                                  size: 14, color: AppColors.error)),
                        Text(status,
                            style: TextStyle(
                                fontSize: 11.5,
                                color: message.state == MessageState.failed
                                    ? AppColors.error
                                    : AppColors.textSecondary)),
                        if (message.state == MessageState.failed &&
                            onRetry != null)
                          TextButton(
                              onPressed: onRetry,
                              style: TextButton.styleFrom(
                                  minimumSize: const Size(44, 28),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8)),
                              child: const Text('Retry')),
                      ]),
                    ]))));
  }
}
