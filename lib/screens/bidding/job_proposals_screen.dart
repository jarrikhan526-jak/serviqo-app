import 'package:flutter/material.dart';
import '../../models/proposal.dart';
import '../../models/service_job.dart';
import '../../routes/app_routes.dart';
import '../../services/bid_service.dart';
import '../../services/job_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import '../worker/worker_widgets.dart';
import 'bidding_widgets.dart';

/// Customer list of proposals for one job (`GET /bids/job/:id`).
class JobProposalsScreen extends StatefulWidget {
  final JobService? jobs;
  final BidService? bids;
  final String? jobId;
  const JobProposalsScreen({super.key, this.jobs, this.bids, this.jobId});
  @override
  State<JobProposalsScreen> createState() => _JobProposalsScreenState();
}

class _JobProposalsScreenState extends State<JobProposalsScreen> {
  late final JobService _jobs = widget.jobs ?? JobService();
  late final BidService _bids = widget.bids ?? BidService();
  ServiceJob? _job;
  List<Proposal>? _proposals;
  Object? _error;
  String _sort = 'price';
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _proposals = null;
    });
    try {
      final args = ModalRoute.of(context)?.settings.arguments;
      final id = widget.jobId ?? (args is String ? args : '');
      if (id.isEmpty) throw Exception('Choose a job from My Service Requests.');
      final results = await Future.wait([_jobs.detail(id), _bids.forJob(id)]);
      if (mounted) {
        setState(() {
          _job = results[0] as ServiceJob;
          _proposals = results[1] as List<Proposal>;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<Proposal> get _sorted {
    final list = [...?_proposals];
    int rank(Proposal p) =>
        switch (p.status) { 'accepted' => 0, 'pending' => 1, _ => 2 };
    list.sort((a, b) {
      final byStatus = rank(a).compareTo(rank(b));
      if (byStatus != 0) return byStatus;
      return switch (_sort) {
        'newest' =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
        'rating' => (b.workerRating ?? 0).compareTo(a.workerRating ?? 0),
        _ => a.amount.compareTo(b.amount),
      };
    });
    return list;
  }

  Future<void> _open(String route, Object args) async {
    await Navigator.of(context).pushNamed(route, arguments: args);
    if (mounted) _load();
  }

  static const _sortLabels = {
    'price': 'Lowest Price',
    'newest': 'Newest',
    'rating': 'Highest Rated'
  };

  Widget _card(ServiceJob job, Proposal p, List<Proposal> all) => SqCard(
      onTap: () => _open(AppRoutes.proposalDetail, ProposalArgs(job, p, all)),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PersonAvatar(name: p.workerName, photo: p.workerPhoto, size: 64),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: Text(p.workerName,
                          style: SqText.cardTitle.copyWith(fontSize: 17))),
                  const SizedBox(width: 8),
                  SqBadgeSlot(child: proposalBadge(p.status, customer: true)),
                ]),
                const SizedBox(height: 6),
                if (p.workerCategory.isNotEmpty)
                  SqMetaLine(
                      icon: Icons.build_outlined, text: p.workerCategory),
                SqMetaLine(
                    icon: Icons.star_border_rounded,
                    text: workerTrackRecord(p),
                    gap: 0),
              ])),
        ]),
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 10),
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            spacing: 12,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Offer', style: SqText.caption),
                Text(formatPkr(p.amount),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy900)),
              ]),
              SqPillButton(
                  label: 'View Proposal',
                  onTap: () => _open(
                      AppRoutes.proposalDetail, ProposalArgs(job, p, all))),
            ]),
      ]));

  @override
  Widget build(BuildContext context) {
    final job = _job;
    final proposals = _proposals;
    final pending =
        proposals?.where((p) => p.status == 'pending').toList() ?? [];
    final canCompare =
        job != null && job.status == 'open' && pending.length >= 2;
    final empty = proposals != null && proposals.isEmpty;
    return MobilePage(
        title: 'Worker Proposals',
        trailing: proposals == null || empty
            ? null
            : PopupMenuButton<String>(
                tooltip: 'Sort proposals',
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (_) => [
                      for (final e in _sortLabels.entries)
                        CheckedPopupMenuItem(
                            value: e.key,
                            checked: _sort == e.key,
                            child: Text(e.value)),
                    ],
                child: const IgnorePointer(
                    child: SqIconButton(
                        icon: Icons.more_vert_rounded,
                        tooltip: 'Sort proposals'))),
        footer: job == null || proposals == null
            ? null
            : empty
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    SqPrimaryButton(
                        label: 'Back to Job Details',
                        onPressed: () => Navigator.of(context).maybePop()),
                    const SizedBox(height: 12),
                    SqSecondaryButton(
                        label: 'View My Jobs',
                        onPressed: () => Navigator.of(context)
                            .pushNamedAndRemoveUntil(AppRoutes.jobs,
                                (r) => r.settings.name == AppRoutes.home)),
                  ])
                : canCompare
                    ? SqPrimaryButton(
                        label: 'Compare Proposals',
                        onPressed: () => _open(AppRoutes.compareProposals,
                            ProposalArgs(job, pending.first, pending)))
                    : null,
        child: _error != null
            ? WorkerError(error: _error!, retry: _load)
            : job == null || proposals == null
                ? const Center(child: CircularProgressIndicator())
                : PageBody(onRefresh: _load, children: [
                    SqPageHeading(
                        title: 'Worker Proposals',
                        subtitle: empty
                            ? 'Review offers from professionals for your job.'
                            : 'Review offers and choose the right professional.'),
                    const SizedBox(height: 18),
                    JobContextCard(
                        job: job,
                        budgetPrefix: empty ? '' : 'Your budget: ',
                        tinted: !empty,
                        badge:
                            empty ? SqStatusBadge.forStatus(job.status) : null),
                    if (empty) ...[
                      const SizedBox(height: 12),
                      SqEmptyState(
                          art: SqArtKind.document,
                          title: 'No proposals yet',
                          message: job.status == 'open'
                              ? 'Your job is open. Worker proposals will appear here when professionals respond.'
                              : 'This job did not receive proposals.'),
                      const SizedBox(height: 20),
                      const SqInfoBanner(
                          circled: true,
                          icon: Icons.notifications_none_rounded,
                          text:
                              'Pull down to refresh and check for new offers.'),
                    ] else ...[
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: Text(
                                '${proposals.length} Proposal${proposals.length == 1 ? '' : 's'} Received',
                                style: SqText.section)),
                        Text('Sort: ${_sortLabels[_sort]}', style: SqText.meta),
                      ]),
                      const SizedBox(height: 12),
                      for (final p in _sorted) _card(job, p, proposals),
                      if (job.status != 'open')
                        const SqInfoBanner(
                            text:
                                'A worker has been assigned, so this job no longer accepts new selections.'),
                    ],
                  ]));
  }
}

ProposalArgs? _args(BuildContext context, ProposalArgs? given) {
  final args = ModalRoute.of(context)?.settings.arguments;
  return given ?? (args is ProposalArgs ? args : null);
}

Widget _missing(BuildContext context, String title) => MobilePage(
    title: title,
    child: WorkerError(
        error: 'Open this screen from your job proposals.',
        retry: () => Navigator.of(context).maybePop()));

/// Customer view of one proposal.
class ProposalDetailScreen extends StatefulWidget {
  final ProposalArgs? args;
  final BidService? service;
  const ProposalDetailScreen({super.key, this.args, this.service});
  @override
  State<ProposalDetailScreen> createState() => _ProposalDetailScreenState();
}

class _ProposalDetailScreenState extends State<ProposalDetailScreen> {
  late final BidService _service = widget.service ?? BidService();
  bool _busy = false;
  Proposal? _updated;

  Future<void> _decline(Proposal p) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Decline this proposal?'),
                content: Text(
                    '${p.workerName} will see that this proposal was not selected. This cannot be undone.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Keep proposal')),
                  TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Decline')),
                ]));
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final saved = await _service.reject(p.id);
      if (mounted) {
        setState(() => _updated =
            Proposal({...p.data, ...saved.data, 'worker': p.data['worker']}));
        authMessage(context, 'Proposal declined.');
      }
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = _args(context, widget.args);
    if (args == null) return _missing(context, 'Proposal Details');
    final p = _updated ?? args.proposal;
    final job = args.job;
    final selectable = p.status == 'pending' && job.status == 'open';
    final firstName = p.workerName.split(' ').first;
    return PopScope(
        canPop: !_busy,
        child: MobilePage(
            title: 'Proposal Details',
            centerTitle: true,
            trailing: selectable
                ? PopupMenuButton<String>(
                    tooltip: 'More actions',
                    enabled: !_busy,
                    onSelected: (_) => _decline(p),
                    itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'decline',
                              child: Text('Decline proposal')),
                        ],
                    child: const IgnorePointer(
                        child: SqIconButton(
                            icon: Icons.more_vert_rounded,
                            tooltip: 'More actions')))
                : null,
            footer: Column(mainAxisSize: MainAxisSize.min, children: [
              SqSecondaryButton(
                  label: 'Back to Proposals',
                  onPressed:
                      _busy ? null : () => Navigator.of(context).maybePop()),
              if (selectable) ...[
                const SizedBox(height: 12),
                SqPrimaryButton(
                    label: 'Select This Worker',
                    loading: _busy,
                    onPressed: () => Navigator.of(context).pushNamed(
                        AppRoutes.confirmSelection,
                        arguments: ProposalArgs(job, p, args.all))),
              ],
            ]),
            child: PageBody(children: [
              WorkerIdentityCard(
                  proposal: p,
                  badge: p.status == 'pending'
                      ? null
                      : proposalBadge(p.status, customer: true)),
              const SizedBox(height: 6),
              const SqSectionHeader(title: 'Proposed Offer'),
              SqCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: AppColors.cyan50,
                            borderRadius: BorderRadius.circular(12)),
                        child: SqLabeledValue(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Proposed Price',
                            value: formatPkr(p.amount),
                            valueSize: 26)),
                    const SizedBox(height: 10),
                    _row(Icons.schedule_rounded, 'Estimated Duration',
                        p.durationLabel),
                    if (p.createdAt != null) ...[
                      const SizedBox(height: 10),
                      _row(Icons.calendar_today_outlined, 'Submitted',
                          formatDate(p.createdAt!)),
                    ],
                  ])),
              const SizedBox(height: 6),
              SqSectionHeader(title: 'Message from $firstName'),
              SqCard(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SqIconBox(icon: Icons.chat_outlined, size: 44),
                        const SizedBox(width: 14),
                        Expanded(
                            child: Text(p.message,
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.55,
                                    color: AppColors.navy900))),
                      ])),
              const SizedBox(height: 6),
              const SqSectionHeader(title: 'Related Job'),
              SqCard(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Row(children: [
                    ServiceGlyphBox(category: job.text('category'), size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('For:', style: SqText.caption),
                          Text(job.text('title'), style: SqText.cardTitle),
                        ])),
                  ])),
              SqInfoBanner(
                  text: selectable
                      ? 'You can review other proposals before making a decision.'
                      : p.status == 'accepted'
                          ? 'This worker has been assigned to your job.'
                          : 'This proposal is no longer available for selection.'),
            ])));
  }

  Widget _row(IconData icon, String label, String value) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border)),
      child: Row(children: [
        SqIconBox(icon: icon, size: 38),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: SqText.meta)),
        const SizedBox(width: 8),
        Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: SqText.value.copyWith(fontWeight: FontWeight.w700))),
      ]));
}

/// Side-by-side comparison of pending proposals.
class CompareProposalsScreen extends StatefulWidget {
  final ProposalArgs? args;
  const CompareProposalsScreen({super.key, this.args});
  @override
  State<CompareProposalsScreen> createState() => _CompareProposalsScreenState();
}

class _CompareProposalsScreenState extends State<CompareProposalsScreen> {
  String? _selected;

  Widget _column(Proposal p) {
    final selected = p.id == _selected;
    Widget stat(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 22, color: AppColors.navy600),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(label, style: SqText.caption),
                Text(value,
                    style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy900)),
              ])),
        ]));
    return Semantics(
        selected: selected,
        button: true,
        child: Material(
            color: selected ? AppColors.cyan50 : AppColors.surface,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: selected ? AppColors.cyan500 : AppColors.border,
                    width: selected ? 1.4 : 1)),
            child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _selected = p.id),
                child: Stack(children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                      child: Column(children: [
                        PersonAvatar(
                            name: p.workerName, photo: p.workerPhoto, size: 72),
                        const SizedBox(height: 10),
                        Text(p.workerName,
                            textAlign: TextAlign.center,
                            style: SqText.cardTitle.copyWith(fontSize: 17)),
                        if (p.workerCategory.isNotEmpty)
                          Text(p.workerCategory,
                              textAlign: TextAlign.center, style: SqText.meta),
                        Text(workerTrackRecord(p),
                            textAlign: TextAlign.center, style: SqText.caption),
                        const SizedBox(height: 10),
                        stat(Icons.payments_outlined, 'Offer Amount',
                            formatPkr(p.amount)),
                        stat(Icons.schedule_rounded, 'Estimated Duration',
                            p.durationLabel),
                        stat(
                            Icons.calendar_today_outlined,
                            'Submitted',
                            p.createdAt == null
                                ? '—'
                                : formatDate(p.createdAt!, year: false)),
                      ])),
                  if (selected)
                    const Positioned(
                        top: 10,
                        right: 10,
                        child: SqCheckIndicator(selected: true, size: 24)),
                ]))));
  }

  @override
  Widget build(BuildContext context) {
    final args = _args(context, widget.args);
    if (args == null) return _missing(context, 'Compare Proposals');
    final options = args.all.where((p) => p.status == 'pending').toList();
    _selected ??= options.isEmpty ? null : options.first.id;
    final chosen = options.where((p) => p.id == _selected).firstOrNull;
    return MobilePage(
        title: 'Compare Proposals',
        footer: chosen == null
            ? null
            : Column(mainAxisSize: MainAxisSize.min, children: [
                SqSecondaryButton(
                    label: 'View Full Proposal',
                    onPressed: () => Navigator.of(context).pushNamed(
                        AppRoutes.proposalDetail,
                        arguments: ProposalArgs(args.job, chosen, args.all))),
                const SizedBox(height: 12),
                SqPrimaryButton(
                    label: 'Select ${chosen.workerName}',
                    onPressed: () => Navigator.of(context).pushNamed(
                        AppRoutes.confirmSelection,
                        arguments: ProposalArgs(args.job, chosen, args.all))),
              ]),
        child: PageBody(children: [
          const SqPageHeading(
              title: 'Compare Proposals',
              subtitle: 'Compare offers before choosing a worker.'),
          const SizedBox(height: 18),
          JobContextCard(job: args.job, tinted: false),
          const SizedBox(height: 4),
          LayoutBuilder(builder: (context, box) {
            final columns = box.maxWidth >= 320 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 17
                ? 2
                : 1;
            final width = (box.maxWidth - 12 * (columns - 1)) / columns;
            return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: options
                    .map((p) => SizedBox(width: width, child: _column(p)))
                    .toList());
          }),
          const SizedBox(height: 16),
          const SqInfoBanner(
              text: "Review each proposal's details before assigning the job."),
        ]));
  }
}

/// Confirmation and assignment (`PUT /bids/:id/accept`).
class ConfirmSelectionScreen extends StatefulWidget {
  final ProposalArgs? args;
  final BidService? service;
  const ConfirmSelectionScreen({super.key, this.args, this.service});
  @override
  State<ConfirmSelectionScreen> createState() => _ConfirmSelectionScreenState();
}

class _ConfirmSelectionScreenState extends State<ConfirmSelectionScreen> {
  late final BidService _service = widget.service ?? BidService();
  bool _reviewed = false, _busy = false, _assigned = false;

  Future<void> _assign(ProposalArgs args) async {
    if (_busy || !_reviewed) return;
    setState(() => _busy = true);
    try {
      await _service.accept(args.proposal.id);
      if (mounted) setState(() => _assigned = true);
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _rows(ProposalArgs args, {bool boxed = true}) => [
        SqKeyValueRow(
            boxed: boxed,
            icon: Icons.description_outlined,
            label: 'Job',
            value: args.job.text('title')),
        SqKeyValueRow(
            boxed: boxed,
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: args.job.locationLabel),
        SqKeyValueRow(
            boxed: boxed,
            icon: Icons.account_balance_wallet_outlined,
            label: _assigned ? 'Agreed Proposal' : 'Proposed Price',
            value: formatPkr(args.proposal.amount)),
        SqKeyValueRow(
            boxed: boxed,
            icon: Icons.schedule_rounded,
            label: 'Estimated Duration',
            value: args.proposal.durationLabel),
        SqKeyValueRow(
            boxed: boxed,
            icon: Icons.calendar_today_outlined,
            label: 'Preferred Time',
            value: args.job.text('urgency'),
            divider: false),
      ];

  Widget _success(ProposalArgs args) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.jobs, (r) => r.settings.name == AppRoutes.home);
        }
      },
      child: MobilePage(
          title: 'Worker assigned',
          onBack: () => Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.jobs, (r) => r.settings.name == AppRoutes.home),
          footer: Column(mainAxisSize: MainAxisSize.min, children: [
            SqPrimaryButton(
                label: 'View Job Details',
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.jobDetail,
                    (r) =>
                        r.settings.name == AppRoutes.home ||
                        r.settings.name == AppRoutes.jobs,
                    arguments: args.job.id)),
            const SizedBox(height: 12),
            SqSecondaryButton(
                label: 'Back to My Jobs',
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.jobs, (r) => r.settings.name == AppRoutes.home)),
          ]),
          child: PageBody(children: [
            const Center(child: SqSuccessHero()),
            const SizedBox(height: 18),
            const Text('Worker assigned!',
                textAlign: TextAlign.center, style: SqText.pageTitle),
            const SizedBox(height: 10),
            Text('${args.proposal.workerName} has been assigned to your job.',
                textAlign: TextAlign.center, style: SqText.subtitle),
            const SizedBox(height: 24),
            SqCard(
                child: Column(children: [
              Row(children: [
                PersonAvatar(
                    name: args.proposal.workerName,
                    photo: args.proposal.workerPhoto,
                    size: 64),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(args.proposal.workerName,
                          style: SqText.cardTitle.copyWith(fontSize: 17)),
                      if (args.proposal.workerCategory.isNotEmpty)
                        Text(args.proposal.workerCategory, style: SqText.meta),
                    ])),
                const SqStatusBadge(label: 'Assigned', tone: SqTone.teal),
              ]),
              const SizedBox(height: 8),
              ..._rows(args, boxed: false),
            ])),
            const SqInfoBanner(
                circled: true,
                icon: Icons.task_alt_rounded,
                text:
                    'Your job is now in progress. You can track it from My Jobs.'),
          ])));

  @override
  Widget build(BuildContext context) {
    final args = _args(context, widget.args);
    if (args == null) return _missing(context, 'Confirm Your Selection');
    if (_assigned) return _success(args);
    return PopScope(
        canPop: !_busy,
        child: MobilePage(
            title: 'Confirm Your Selection',
            footer: Column(mainAxisSize: MainAxisSize.min, children: [
              SqPrimaryButton(
                  label: 'Confirm & Assign Job',
                  loading: _busy,
                  onPressed: _reviewed ? () => _assign(args) : null),
              const SizedBox(height: 12),
              SqSecondaryButton(
                  label: 'Go Back',
                  onPressed:
                      _busy ? null : () => Navigator.of(context).maybePop()),
            ]),
            child: PageBody(children: [
              const SqPageHeading(
                  title: 'Confirm Your Selection',
                  subtitle: 'Review the worker and agreed proposal.'),
              const SizedBox(height: 18),
              WorkerIdentityCard(
                  proposal: args.proposal,
                  badge: const SqStatusBadge(
                      label: 'Selected', tone: SqTone.teal)),
              const SizedBox(height: 6),
              const SqSectionHeader(title: 'Job Summary'),
              SqCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(children: _rows(args))),
              const SqInfoBanner(
                  icon: Icons.check_circle_outline_rounded,
                  text:
                      'Assigning this job moves it to In Progress and marks the other proposals as not selected.'),
              const SizedBox(height: 12),
              Semantics(
                  checked: _reviewed,
                  child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _busy
                          ? null
                          : () => setState(() => _reviewed = !_reviewed),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(children: [
                            SqCheckIndicator(
                                selected: _reviewed, size: 26, square: true),
                            const SizedBox(width: 14),
                            const Expanded(
                                child: Text(
                                    "I have reviewed the worker's proposal and job details.",
                                    style: TextStyle(
                                        fontSize: 14.5,
                                        height: 1.4,
                                        color: AppColors.navy900))),
                          ])))),
            ])));
  }
}
