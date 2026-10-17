import 'package:flutter/material.dart';
import '../../models/service_job.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import '../worker/worker_widgets.dart';

class JobStatus extends StatelessWidget {
  final ServiceJob job;
  const JobStatus({super.key, required this.job});
  @override
  Widget build(BuildContext context) => SqStatusBadge.forStatus(job.status);
}

/// List card: glyph box, title + status, category/location/budget lines,
/// chevron, and a posted-date footer (reference "Recent Requests").
class JobSummary extends StatelessWidget {
  final ServiceJob job;
  final VoidCallback? onTap;
  final Widget? footerAction;
  final bool showDate;
  const JobSummary(
      {super.key,
      required this.job,
      this.onTap,
      this.footerAction,
      this.showDate = true});
  @override
  Widget build(BuildContext context) => SqCard(
      onTap: onTap,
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
                  SqBadgeSlot(child: JobStatus(job: job)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: Column(children: [
                    SqMetaLine(
                        icon: Icons.build_outlined, text: job.text('category')),
                    SqMetaLine(
                        icon: Icons.location_on_outlined,
                        text: job.locationLabel),
                    SqMetaLine(
                        icon: Icons.account_balance_wallet_outlined,
                        text: job.text('budgetRange'),
                        gap: 0),
                  ])),
                  if (onTap != null && footerAction == null)
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.navy900),
                ]),
              ])),
        ]),
        if (showDate && (job.createdAt != null || footerAction != null)) ...[
          const SizedBox(height: 10),
          Row(children: [
            if (job.createdAt != null) ...[
              const Icon(Icons.calendar_today_outlined,
                  size: 18, color: Sq.muted),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(formatDate(job.createdAt!), style: SqText.meta)),
            ] else
              const Spacer(),
            if (footerAction != null) footerAction!,
          ]),
        ],
      ]));
}

/// Compact summary for success screens: glyph, title, badge, three lines.
class JobCompactCard extends StatelessWidget {
  final ServiceJob job;
  const JobCompactCard({super.key, required this.job});
  @override
  Widget build(BuildContext context) => SqCard(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ServiceGlyphBox(category: job.text('category'), size: 60),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(job.text('title'), style: SqText.cardTitle)),
            const SizedBox(width: 8),
            SqBadgeSlot(child: JobStatus(job: job)),
          ]),
          const SizedBox(height: 10),
          SqMetaLine(icon: Icons.location_on_outlined, text: job.locationLabel),
          SqMetaLine(
              icon: Icons.account_balance_wallet_outlined,
              text: job.text('budgetRange')),
          SqMetaLine(
              icon: Icons.calendar_today_outlined,
              text: job.text('urgency'),
              gap: 0),
        ])),
      ]));
}

/// Kept for callers that list a single labelled line.
class JobLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool compact;
  const JobLine(
      {super.key,
      required this.icon,
      required this.text,
      this.compact = false});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(children: [
        Icon(icon, size: 22, color: AppColors.navy600),
        const SizedBox(width: 16),
        Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 15, height: 1.4, color: AppColors.navy900))),
      ]));
}

class JobGallery extends StatelessWidget {
  final List<String> images;
  const JobGallery({super.key, required this.images});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => Wrap(
          spacing: 10,
          runSpacing: 10,
          children: images
              .map((url) => SizedBox(
                  width: (constraints.maxWidth - 10) / 2,
                  height: (constraints.maxWidth - 10) / 2 * .66,
                  child: WorkerImage(url: url)))
              .toList()));
}
