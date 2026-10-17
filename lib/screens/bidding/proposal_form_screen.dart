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
import '../jobs/job_widgets.dart';
import '../worker/worker_widgets.dart';
import 'bidding_widgets.dart';

/// Worker view of a job: open jobs offer "Submit a Proposal".
class WorkerJobDetailScreen extends StatefulWidget {
  final JobService? jobs;
  final BidService? bids;
  final String? jobId;
  const WorkerJobDetailScreen({super.key, this.jobs, this.bids, this.jobId});
  @override
  State<WorkerJobDetailScreen> createState() => _WorkerJobDetailScreenState();
}

class _WorkerJobDetailScreenState extends State<WorkerJobDetailScreen> {
  late final JobService _jobs = widget.jobs ?? JobService();
  late final BidService _bids = widget.bids ?? BidService();
  ServiceJob? _job;
  Proposal? _mine;
  Object? _error;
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
      _job = null;
    });
    try {
      final args = ModalRoute.of(context)?.settings.arguments;
      final id = widget.jobId ?? (args is String ? args : '');
      if (id.isEmpty) throw Exception('Choose a job from Available Jobs.');
      final results = await Future.wait([_jobs.detail(id), _bids.mine()]);
      final job = results[0] as ServiceJob;
      final mine = (results[1] as List<Proposal>)
          .where((p) => p.jobId == job.id)
          .firstOrNull;
      if (mounted) {
        setState(() {
          _job = job;
          _mine = mine;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _propose() async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.proposalForm, arguments: _job);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    final canPropose = job != null && job.status == 'open' && _mine == null;
    return MobilePage(
        title: 'Job Details',
        centerTitle: true,
        footer: job == null
            ? null
            : canPropose
                ? SqPrimaryButton(
                    label: 'Submit a Proposal', onPressed: _propose)
                : _mine != null
                    ? SqPrimaryButton(
                        label: 'View My Proposal',
                        onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.myProposalDetail,
                            arguments: _mine))
                    : null,
        child: _error != null
            ? WorkerError(error: _error!, retry: _load)
            : job == null
                ? const Center(child: CircularProgressIndicator())
                : PageBody(onRefresh: _load, children: [
                    Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          JobStatus(job: job),
                          if (job.createdAt != null)
                            Text('Posted ${relativeTime(job.createdAt!)}',
                                style: SqText.meta),
                        ]),
                    const SizedBox(height: 12),
                    Text(job.text('title'),
                        style: SqText.pageTitle.copyWith(fontSize: 26)),
                    const SizedBox(height: 8),
                    Row(children: [
                      ServiceGlyphBox(category: job.text('category'), size: 38),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(job.text('category'),
                              style: SqText.subtitle)),
                    ]),
                    const SizedBox(height: 16),
                    if (job.customerName.isNotEmpty)
                      SqCard(
                          child: Row(children: [
                        PersonAvatar(
                            name: job.customerName,
                            photo:
                                job.customer?['profilePicture']?.toString() ??
                                    '',
                            size: 64),
                        const SizedBox(width: 16),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(job.customerName,
                                  style:
                                      SqText.cardTitle.copyWith(fontSize: 17)),
                              const SizedBox(height: 6),
                              if ((job.customer?['city']?.toString() ?? '')
                                  .isNotEmpty)
                                SqMetaLine(
                                    icon: Icons.location_on_outlined,
                                    text: job.customer!['city'].toString()),
                              const SqMetaLine(
                                  icon: Icons.person_outline_rounded,
                                  text: 'Customer',
                                  gap: 0),
                            ])),
                      ])),
                    SqCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Job Description',
                                  style: SqText.section),
                              const SizedBox(height: 8),
                              Text(job.text('description'), style: SqText.body),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 14),
                              SqLabeledValue(
                                  icon: Icons.account_balance_wallet_outlined,
                                  label: 'Budget',
                                  value: job.text('budgetRange')),
                              const SizedBox(height: 12),
                              SqLabeledValue(
                                  icon: Icons.calendar_today_outlined,
                                  label: 'Preferred Time',
                                  value: job.text('urgency')),
                            ])),
                    SqCard(
                        child: SqLabeledValue(
                            icon: Icons.location_on_outlined,
                            label: 'Location',
                            value: job.locationLabel)),
                    if (job.images.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      const SqSectionHeader(title: 'Job Photos'),
                      JobGallery(images: job.images),
                      const SizedBox(height: 16),
                    ],
                    SqInfoBanner(
                        text: canPropose
                            ? 'Review the job details before submitting your proposal.'
                            : _mine != null
                                ? 'You have already sent a proposal for this job.'
                                : 'This job is no longer accepting proposals.'),
                  ]));
  }
}

/// "Make your offer" — submits a real bid.
class ProposalFormScreen extends StatefulWidget {
  final BidService? service;
  final ServiceJob? job;
  const ProposalFormScreen({super.key, this.service, this.job});
  @override
  State<ProposalFormScreen> createState() => _ProposalFormScreenState();
}

class _ProposalFormScreenState extends State<ProposalFormScreen> {
  late final BidService _service = widget.service ?? BidService();
  final _form = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _message = TextEditingController();
  int? _days;
  bool _busy = false;
  Proposal? _submitted;
  ServiceJob? _job;

  static const _dayChoices = [1, 2, 3, 4, 5, 7, 10, 14, 21, 30];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    _job ??= widget.job ?? (args is ServiceJob ? args : null);
  }

  @override
  void dispose() {
    _price.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      final proposal = await _service.submit(
          jobId: _job!.id,
          amount: _price.text,
          message: _message.text,
          estimatedDays: _days);
      if (mounted) setState(() => _submitted = proposal);
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _success(ServiceJob job, Proposal proposal) => MobilePage(
      title: 'Proposal submitted',
      showBack: false,
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        SqPrimaryButton(
            label: 'View My Proposal',
            onPressed: () => Navigator.of(context).pushReplacementNamed(
                AppRoutes.myProposalDetail,
                arguments: Proposal({...proposal.data, 'job': job.data}))),
        const SizedBox(height: 12),
        SqSecondaryButton(
            label: 'Browse More Jobs',
            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.findJobs, (route) => route.isFirst)),
      ]),
      child: PageBody(children: [
        const Center(child: SqSuccessHero()),
        const SizedBox(height: 18),
        const Text('Proposal submitted!',
            textAlign: TextAlign.center, style: SqText.pageTitle),
        const SizedBox(height: 10),
        const Text('Your offer has been sent to the customer for review.',
            textAlign: TextAlign.center, style: SqText.subtitle),
        const SizedBox(height: 24),
        SqCard(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ServiceGlyphBox(category: job.text('category'), size: 60),
                const SizedBox(width: 14),
                Expanded(
                    child: Text(job.text('title'), style: SqText.cardTitle)),
                const SizedBox(width: 8),
                proposalBadge('pending'),
              ]),
              const SizedBox(height: 14),
              SqLabeledValue(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Your offer',
                  value: formatPkr(proposal.amount)),
              const SizedBox(height: 10),
              SqLabeledValue(
                  icon: Icons.schedule_rounded,
                  label: 'Estimated time',
                  value: proposal.durationLabel),
              const SizedBox(height: 10),
              SqLabeledValue(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  value: job.locationLabel),
            ])),
        const SqInfoBanner(
            circled: true,
            icon: Icons.notifications_none_rounded,
            text: "The customer's decision will appear in My Proposals."),
      ]));

  @override
  Widget build(BuildContext context) {
    final job = _job;
    if (job == null) {
      return MobilePage(
          title: 'New Proposal',
          child: WorkerError(
              error: 'Choose a job from Available Jobs.',
              retry: () => Navigator.of(context).maybePop()));
    }
    if (_submitted != null) {
      return PopScope(
          onPopInvokedWithResult: (didPop, _) {},
          canPop: true,
          child: _success(job, _submitted!));
    }
    return PopScope(
        canPop: !_busy,
        child: MobilePage(
            title: 'New Proposal',
            trailing: const SqStatusBadge(
                label: 'NEW PROPOSAL', tone: SqTone.lavender),
            footer: SqPrimaryButton(
                label: 'Submit Proposal', loading: _busy, onPressed: _submit),
            child: AbsorbPointer(
                absorbing: _busy,
                child: Form(
                    key: _form,
                    child: PageBody(children: [
                      const SqPageHeading(
                          title: 'Make your offer',
                          subtitle: 'Tell the customer how you can help.'),
                      const SizedBox(height: 18),
                      JobContextCard(
                          job: job, budgetPrefix: 'Customer budget: '),
                      const SizedBox(height: 8),
                      const Text('Your offer', style: SqText.section),
                      const SizedBox(height: 4),
                      const Text('Your proposed price', style: SqText.meta),
                      const SizedBox(height: 8),
                      TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy900),
                          decoration: const InputDecoration(
                              hintText: 'Proposed price',
                              prefixIcon:
                                  Icon(Icons.account_balance_wallet_outlined),
                              prefixText: 'PKR  ',
                              prefixStyle: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary)),
                          validator: (value) => BidService.validate(
                                      amount: value ?? '', message: 'x' * 10) ==
                                  null
                              ? null
                              : 'Enter a price greater than zero.'),
                      const SizedBox(height: 16),
                      const Text('Estimated completion time',
                          style: SqText.meta),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int?>(
                          initialValue: _days,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.schedule_rounded)),
                          items: [
                            const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Discuss with customer')),
                            for (final d in _dayChoices)
                              DropdownMenuItem<int?>(
                                  value: d,
                                  child: Text('$d day${d == 1 ? '' : 's'}')),
                          ],
                          onChanged: (value) => setState(() => _days = value)),
                      const SizedBox(height: 22),
                      const Text('Your message', style: SqText.section),
                      const SizedBox(height: 4),
                      const Text('Proposal message', style: SqText.meta),
                      const SizedBox(height: 8),
                      TextFormField(
                          controller: _message,
                          maxLines: 6,
                          minLines: 4,
                          maxLength: 3000,
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              color: AppColors.navy900),
                          decoration: const InputDecoration(
                              hintText:
                                  'Explain how you will do the job and your relevant experience.'),
                          validator: (value) => (value?.trim().length ?? 0) < 10
                              ? 'Write at least 10 characters.'
                              : null),
                      const SizedBox(height: 8),
                      const SqInfoBanner(
                          text:
                              'The customer will review your price and proposal before assigning the job.'),
                    ])))));
  }
}
