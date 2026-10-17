import 'package:flutter/material.dart';
import '../../models/proposal.dart';
import '../../routes/app_routes.dart';
import '../../services/bid_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_nav.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import '../worker/worker_widgets.dart';
import 'bidding_widgets.dart';

class MyProposalsScreen extends StatefulWidget {
  final BidService? service;
  const MyProposalsScreen({super.key, this.service});
  @override
  State<MyProposalsScreen> createState() => _MyProposalsScreenState();
}

class _MyProposalsScreenState extends State<MyProposalsScreen> {
  late final BidService _service = widget.service ?? BidService();
  List<Proposal>? _items;
  Object? _error;
  String _status = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _items = null;
    });
    try {
      final items = await _service.mine();
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final shown =
        items?.where((p) => _status.isEmpty || p.status == _status).toList();
    return MobilePage(
        title: 'My Proposals',
        bottomNav:
            const AppBottomNav(current: NavTab.proposals, role: 'worker'),
        child: PageBody(onRefresh: _load, children: [
          const SqPageHeading(
              title: 'My Proposals',
              subtitle: "Track the offers you've sent to customers."),
          const SizedBox(height: 18),
          SqFilterChips<String>(
              options: const {
                '': 'All',
                'pending': 'Pending',
                'accepted': 'Accepted',
                'rejected': 'Not Selected'
              },
              selected: _status,
              onSelected: (value) => setState(() => _status = value)),
          const SizedBox(height: 18),
          if (_error != null)
            WorkerError(error: _error!, retry: _load)
          else if (shown == null)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (shown.isEmpty) ...[
            SqEmptyState(
                art: SqArtKind.document,
                title: items!.isEmpty ? 'No proposals yet' : 'Nothing here yet',
                message: items.isEmpty
                    ? 'Browse open jobs and send your first offer to a customer.'
                    : 'No proposals match this status.'),
            const SizedBox(height: 20),
            if (items.isEmpty)
              SqPrimaryButton(
                  label: 'Browse Available Jobs',
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.findJobs)),
          ] else ...[
            for (final proposal in shown)
              MyProposalCard(
                  proposal: proposal,
                  onTap: () async {
                    await Navigator.of(context).pushNamed(
                        AppRoutes.myProposalDetail,
                        arguments: proposal);
                    if (mounted) _load();
                  }),
            const SizedBox(height: 4),
            const SqInfoBanner(
                circled: true,
                icon: Icons.notifications_none_rounded,
                text:
                    'Proposal statuses update when customers make a decision. Pull down to refresh.'),
          ],
        ]));
  }
}

/// Worker proposal detail; the layout follows the proposal's status.
class MyProposalDetailScreen extends StatelessWidget {
  final Proposal? proposal;
  const MyProposalDetailScreen({super.key, this.proposal});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final p = proposal ?? (args is Proposal ? args : null);
    if (p == null) {
      return MobilePage(
          title: 'Proposal Details',
          child: WorkerError(
              error: 'Choose a proposal from My Proposals.',
              retry: () => Navigator.of(context).maybePop()));
    }
    return switch (p.status) {
      'accepted' => _ProposalOutcome(proposal: p, accepted: true),
      'rejected' => _ProposalOutcome(proposal: p, accepted: false),
      _ => _PendingProposal(proposal: p),
    };
  }
}

class _PendingProposal extends StatelessWidget {
  final Proposal proposal;
  const _PendingProposal({required this.proposal});
  @override
  Widget build(BuildContext context) {
    final job = proposal.job;
    return MobilePage(
        title: 'Proposal Details',
        centerTitle: true,
        footer: SqPrimaryButton(
            label: 'Back to My Proposals',
            onPressed: () => Navigator.of(context).canPop()
                ? Navigator.of(context).pop()
                : Navigator.of(context)
                    .pushReplacementNamed(AppRoutes.myProposals)),
        child: PageBody(children: [
          Wrap(
              spacing: 14,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const SqStatusBadge(
                    label: 'Pending Review',
                    tone: SqTone.lavender,
                    icon: Icons.schedule_rounded),
                if (proposal.createdAt != null)
                  Text('Submitted ${formatDate(proposal.createdAt!)}',
                      style: SqText.meta),
              ]),
          const SizedBox(height: 16),
          if (job != null)
            JobContextCard(job: job, tinted: false, budgetPrefix: '', extra: [
              SqMetaLine(
                  icon: Icons.account_balance_wallet_outlined,
                  text: 'Customer budget: ${job.text('budgetRange')}',
                  gap: 0),
            ]),
          const SizedBox(height: 6),
          const SqSectionHeader(title: 'Your Offer'),
          SqCard(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                SqLabeledValue(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Your Proposed Price',
                    value: formatPkr(proposal.amount),
                    valueSize: 26),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 14),
                SqLabeledValue(
                    icon: Icons.calendar_today_outlined,
                    label: 'Estimated Duration',
                    value: proposal.durationLabel,
                    tealIcon: true),
              ])),
          const SizedBox(height: 6),
          const SqSectionHeader(title: 'Your Message'),
          SqCard(
              padding: const EdgeInsets.all(18),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SqIconBox(icon: Icons.chat_outlined, size: 48),
                const SizedBox(width: 16),
                Expanded(
                    child: Text(proposal.message,
                        style: const TextStyle(
                            fontSize: 15,
                            height: 1.55,
                            color: AppColors.navy900))),
              ])),
          const SqInfoBanner(
              icon: Icons.schedule_rounded,
              text: 'Waiting for the customer to review your proposal.'),
        ]));
  }
}

class _ProposalOutcome extends StatelessWidget {
  final Proposal proposal;
  final bool accepted;
  const _ProposalOutcome({required this.proposal, required this.accepted});
  @override
  Widget build(BuildContext context) {
    final job = proposal.job;
    final summary = SqCard(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ServiceGlyphBox(category: job?.text('category') ?? '', size: 60),
            const SizedBox(width: 14),
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(job?.text('title') ?? 'Service request',
                        style: SqText.cardTitle))),
            const SizedBox(width: 8),
            accepted
                ? const SqStatusBadge(label: 'Assigned', tone: SqTone.teal)
                : proposalBadge('rejected'),
          ]),
          const SizedBox(height: 10),
          const Divider(height: 1),
          if (job != null && job.locationLabel.isNotEmpty)
            SqKeyValueRow(
                icon: Icons.location_on_outlined,
                label: 'Location',
                value: job.locationLabel),
          SqKeyValueRow(
              icon: Icons.account_balance_wallet_outlined,
              label: accepted ? 'Accepted Offer' : 'Your Offer',
              value: formatPkr(proposal.amount),
              divider: false),
        ]));
    return MobilePage(
        title: accepted ? 'Proposal accepted' : 'Proposal Update',
        centerTitle: !accepted,
        footer: Column(mainAxisSize: MainAxisSize.min, children: [
          if (accepted)
            SqPrimaryButton(
                label: 'View Assigned Job',
                onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.workerJobDetail,
                    arguments: proposal.jobId))
          else
            SqPrimaryButton(
                label: 'Browse Available Jobs',
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.findJobs, (route) => route.isFirst)),
          const SizedBox(height: 12),
          SqSecondaryButton(
              label: accepted ? 'Back to Proposals' : 'My Proposals',
              onPressed: () => Navigator.of(context).canPop()
                  ? Navigator.of(context).pop()
                  : Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.myProposals)),
        ]),
        child: PageBody(children: [
          Center(
              child: accepted
                  ? const SqSuccessHero()
                  : Container(
                      width: 128,
                      height: 128,
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                          color: AppColors.navy50,
                          borderRadius: BorderRadius.circular(32)),
                      child: const Icon(Icons.playlist_remove_rounded,
                          size: 62, color: AppColors.navy600))),
          const SizedBox(height: 22),
          Text(
              accepted
                  ? 'Your proposal was accepted!'
                  : 'Proposal not selected',
              textAlign: TextAlign.center,
              style: SqText.pageTitle),
          const SizedBox(height: 10),
          Text(
              accepted
                  ? 'The customer has selected you for this job.'
                  : 'The customer chose another professional for this job.',
              textAlign: TextAlign.center,
              style: SqText.subtitle),
          const SizedBox(height: 24),
          summary,
          SqInfoBanner(
              circled: true,
              icon: accepted
                  ? Icons.schedule_rounded
                  : Icons.info_outline_rounded,
              text: accepted
                  ? 'Review the job details and coordinate the next steps with your customer.'
                  : 'More opportunities are available. Keep your profile updated and explore new jobs.'),
        ]));
  }
}
