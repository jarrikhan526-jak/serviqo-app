import 'package:flutter/material.dart';
import '../../models/proposal.dart';
import '../../models/service_job.dart';
import '../../services/worker_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import '../worker/worker_widgets.dart';

/// Profile photo when the server has one, otherwise initials.
class PersonAvatar extends StatelessWidget {
  final String name;
  final String photo;
  final double size;
  const PersonAvatar(
      {super.key, required this.name, this.photo = '', this.size = 56});
  @override
  Widget build(BuildContext context) => WorkerService.imageUrl(photo).isEmpty
      ? SqAvatar(name: name, size: size)
      : WorkerImage(url: photo, size: size, avatar: true);
}

/// Worker-facing proposal status.
SqStatusBadge proposalBadge(String status, {bool customer = false}) =>
    switch (status) {
      'accepted' => SqStatusBadge(
          label: customer ? 'Selected' : 'Accepted', tone: SqTone.teal),
      'rejected' =>
        const SqStatusBadge(label: 'Not Selected', tone: SqTone.grey),
      _ => SqStatusBadge(
          label: customer ? 'Awaiting Decision' : 'Pending Review',
          tone: SqTone.lavender),
    };

/// Pale-navy job strip used at the top of proposal flows.
class JobContextCard extends StatelessWidget {
  final ServiceJob job;
  final String budgetPrefix;
  final bool tinted;
  final Widget? badge;
  final List<Widget> extra;
  const JobContextCard(
      {super.key,
      required this.job,
      this.budgetPrefix = 'Budget: ',
      this.tinted = true,
      this.badge,
      this.extra = const []});
  @override
  Widget build(BuildContext context) => SqCard(
      color: tinted ? const Color(0xFFF2F4FD) : AppColors.surface,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ServiceGlyphBox(category: job.text('category'), size: 60),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(job.text('title'), style: SqText.cardTitle)),
            if (badge != null) ...[
              const SizedBox(width: 8),
              SqBadgeSlot(child: badge!)
            ],
          ]),
          const SizedBox(height: 8),
          if (job.locationLabel.isNotEmpty)
            SqMetaLine(
                icon: Icons.location_on_outlined, text: job.locationLabel),
          if (budgetPrefix.isNotEmpty && job.text('budgetRange').isNotEmpty)
            SqMetaLine(
                icon: Icons.account_balance_wallet_outlined,
                text: '$budgetPrefix${job.text('budgetRange')}',
                gap: 0),
          ...extra,
        ])),
      ]));
}

/// Worker browse card with "View Job →".
class OpenJobCard extends StatelessWidget {
  final ServiceJob job;
  final VoidCallback onView;
  const OpenJobCard({super.key, required this.job, required this.onView});
  @override
  Widget build(BuildContext context) => SqCard(
      onTap: onView,
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ServiceGlyphBox(category: job.text('category'), size: 60),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: Text(job.text('title'), style: SqText.cardTitle)),
                  const SizedBox(width: 8),
                  SqBadgeSlot(child: SqStatusBadge.forStatus(job.status)),
                ]),
                const SizedBox(height: 8),
                SqMetaLine(
                    icon: Icons.build_outlined, text: job.text('category')),
                SqMetaLine(
                    icon: Icons.location_on_outlined, text: job.locationLabel),
                SqMetaLine(
                    icon: Icons.account_balance_wallet_outlined,
                    text: job.text('budgetRange'),
                    gap: 0),
              ])),
        ]),
        const SizedBox(height: 10),
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.calendar_today_outlined,
                        size: 18, color: Sq.muted),
                    const SizedBox(width: 10),
                    Text(
                        job.createdAt == null
                            ? 'Recently posted'
                            : relativeTime(job.createdAt!),
                        style: SqText.meta),
                  ])),
              SqPillButton(label: 'View Job', onTap: onView),
            ]),
      ]));
}

/// Card for a proposal in "My Proposals" (worker).
class MyProposalCard extends StatelessWidget {
  final Proposal proposal;
  final VoidCallback onTap;
  const MyProposalCard(
      {super.key, required this.proposal, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final job = proposal.job;
    return SqCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ServiceGlyphBox(category: job?.text('category') ?? '', size: 60),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: Text(job?.text('title') ?? 'Service request',
                          style: SqText.cardTitle)),
                  const SizedBox(width: 8),
                  SqBadgeSlot(child: proposalBadge(proposal.status)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: Column(children: [
                    if (job != null && job.locationLabel.isNotEmpty)
                      SqMetaLine(
                          icon: Icons.location_on_outlined,
                          text: job.locationLabel),
                    SqMetaLine(
                        icon: Icons.account_balance_wallet_outlined,
                        text: 'Your Offer: ',
                        emphasis: TextSpan(
                            text: formatPkr(proposal.amount),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy900))),
                    if (proposal.createdAt != null)
                      SqMetaLine(
                          icon: Icons.calendar_today_outlined,
                          text: 'Submitted: ${formatDate(proposal.createdAt!)}',
                          gap: 0),
                  ])),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.navy900),
                ]),
              ])),
        ]));
  }
}

/// Worker identity card used across the customer proposal flow.
class WorkerIdentityCard extends StatelessWidget {
  final Proposal proposal;
  final Widget? badge;
  final double avatar;
  const WorkerIdentityCard(
      {super.key, required this.proposal, this.badge, this.avatar = 84});
  @override
  Widget build(BuildContext context) => SqCard(
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        PersonAvatar(
            name: proposal.workerName,
            photo: proposal.workerPhoto,
            size: avatar),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Text(proposal.workerName,
                    style: SqText.cardTitle.copyWith(fontSize: 19))),
            if (badge != null) ...[
              const SizedBox(width: 8),
              SqBadgeSlot(child: badge!)
            ],
          ]),
          const SizedBox(height: 8),
          if (proposal.workerCategory.isNotEmpty)
            SqMetaLine(
                icon: Icons.build_outlined, text: proposal.workerCategory),
          if (proposal.workerCity.isNotEmpty)
            SqMetaLine(
                icon: Icons.location_on_outlined, text: proposal.workerCity),
          SqMetaLine(
              icon: Icons.star_border_rounded,
              gap: 0,
              text: workerTrackRecord(proposal)),
        ])),
      ]));
}

String workerTrackRecord(Proposal p) {
  final rating = p.workerRating;
  final jobs = p.workerCompletedJobs;
  final parts = [
    if (rating != null && rating > 0) '${rating.toStringAsFixed(1)} rating',
    jobs == 0 ? 'New on Serviqo' : '$jobs job${jobs == 1 ? '' : 's'} completed',
  ];
  return parts.join(' · ');
}

/// Arguments shared by the customer proposal screens.
class ProposalArgs {
  final ServiceJob job;
  final Proposal proposal;
  final List<Proposal> all;
  const ProposalArgs(this.job, this.proposal, [this.all = const []]);
}
