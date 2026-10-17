import 'package:flutter/material.dart';
import '../../models/service_job.dart';
import '../../routes/app_routes.dart';
import '../../services/job_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import '../worker/worker_widgets.dart';
import 'job_widgets.dart';

class JobDetailScreen extends StatefulWidget {
  final JobService? service;
  final String? jobId;
  const JobDetailScreen({super.key, this.service, this.jobId});
  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late final JobService _service = widget.service ?? JobService();
  ServiceJob? _job;
  Object? _error;
  bool _started = false, _busy = false;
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
      if (id.isEmpty) {
        throw Exception('Choose a request from My Service Requests.');
      }
      final job = await _service.detail(id);
      if (mounted) setState(() => _job = job);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _action({required bool delete}) async {
    final job = _job!;
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text(delete
                    ? 'Delete this request?'
                    : 'Mark this job complete?'),
                content: Text(delete
                    ? 'This permanently deletes the open request and its photos. It does not keep a cancelled record.'
                    : 'Confirm that the assigned worker has finished the service.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Keep request')),
                  TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(delete ? 'Delete request' : 'Mark complete'))
                ]));
    if (!mounted || confirmed != true) return;
    setState(() => _busy = true);
    try {
      if (delete) {
        await _service.delete(job.id);
        if (mounted) {
          authMessage(context, 'Request deleted.');
          Navigator.of(context).pop(true);
        }
      } else {
        final saved = await _service.complete(job.id);
        if (mounted) {
          setState(() => _job = saved);
          authMessage(context, 'Job marked complete.');
        }
      }
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    await Navigator.of(context).pushNamed(AppRoutes.jobCreate, arguments: _job);
    if (mounted) _load();
  }

  Future<void> _proposals() async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.jobProposals, arguments: _job!.id);
    if (mounted) _load();
  }

  Widget _proposalCard(ServiceJob job) {
    if (job.status == 'active' && job.workerName.isNotEmpty) {
      return SqCard(
          onTap: _proposals,
          child: Row(children: [
            SqAvatar(name: job.workerName, size: 52),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Assigned worker', style: SqText.caption),
                  const SizedBox(height: 2),
                  Text(job.workerName, style: SqText.cardTitle),
                  if (job.agreedAmount != null)
                    Text('Agreed proposal: ${formatPkr(job.agreedAmount!)}',
                        style: SqText.meta),
                ])),
            const SqStatusBadge(label: 'Assigned', tone: SqTone.teal),
          ]));
    }
    final count = job.totalBids;
    return SqCard(
        onTap: count == 0 && job.status == 'open' ? null : _proposals,
        child: Row(children: [
          const SqIconBox(icon: Icons.assignment_ind_outlined, size: 52),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(
                    count == 0
                        ? 'No proposals yet'
                        : '$count proposal${count == 1 ? '' : 's'} received',
                    style: SqText.cardTitle),
                const SizedBox(height: 3),
                Text(
                    count == 0
                        ? "You'll see worker offers here when they arrive."
                        : 'Review offers and choose the right professional.',
                    style: SqText.caption),
              ])),
          if (count > 0 || job.status != 'open')
            const Icon(Icons.chevron_right_rounded, color: AppColors.navy900),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    return PopScope(
        canPop: !_busy,
        child: MobilePage(
            title: 'Job Details',
            centerTitle: true,
            trailing: job != null && job.editable
                ? PopupMenuButton<String>(
                    tooltip: 'More actions',
                    enabled: !_busy,
                    onSelected: (value) =>
                        value == 'edit' ? _edit() : _action(delete: true),
                    itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit job')),
                          PopupMenuItem(
                              value: 'delete', child: Text('Delete request')),
                        ],
                    child: const IgnorePointer(
                        child: SqIconButton(
                            icon: Icons.more_vert_rounded,
                            tooltip: 'More actions')))
                : null,
            footer: job == null
                ? null
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    if (job.editable) ...[
                      Row(children: [
                        Expanded(
                            child: SqSecondaryButton(
                                label: 'Edit Job',
                                icon: Icons.edit_outlined,
                                onPressed: _busy ? null : _edit)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: SqSecondaryButton(
                                label: 'Delete Job',
                                icon: Icons.delete_outline_rounded,
                                color: AppColors.error,
                                onPressed: _busy
                                    ? null
                                    : () => _action(delete: true))),
                      ]),
                      const SizedBox(height: 10),
                    ],
                    if (job.status == 'active') ...[
                      SqSecondaryButton(
                          label: 'Mark complete',
                          icon: Icons.task_alt_rounded,
                          onPressed:
                              _busy ? null : () => _action(delete: false)),
                      const SizedBox(height: 10),
                    ],
                    SqPrimaryButton(
                        label: 'Back to My Jobs',
                        loading: _busy,
                        onPressed: () => Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.jobs)),
                  ]),
            child: _error != null
                ? WorkerError(error: _error!, retry: _load)
                : job == null
                    ? const Center(child: CircularProgressIndicator())
                    : PageBody(
                        onRefresh: _busy ? () async {} : _load,
                        children: [
                            Wrap(
                                spacing: 12,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  JobStatus(job: job),
                                  if (job.createdAt != null)
                                    Text('Posted ${formatDate(job.createdAt!)}',
                                        style: SqText.meta),
                                ]),
                            const SizedBox(height: 12),
                            Text(job.text('title'),
                                style: SqText.pageTitle.copyWith(fontSize: 26)),
                            const SizedBox(height: 8),
                            Row(children: [
                              ServiceGlyphBox(
                                  category: job.text('category'), size: 38),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Text(job.text('category'),
                                      style: SqText.subtitle)),
                            ]),
                            const SizedBox(height: 16),
                            SqCard(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(job.text('description'),
                                          style: const TextStyle(
                                              fontSize: 15,
                                              height: 1.5,
                                              color: AppColors.navy900)),
                                      const SizedBox(height: 14),
                                      const Divider(height: 1),
                                      const SizedBox(height: 14),
                                      SqLabeledValue(
                                          icon: Icons.location_on_outlined,
                                          label: 'Location',
                                          value: job.locationLabel),
                                      const SizedBox(height: 12),
                                      SqLabeledValue(
                                          icon: Icons
                                              .account_balance_wallet_outlined,
                                          label: 'Budget',
                                          value: job.text('budgetRange')),
                                      const SizedBox(height: 12),
                                      SqLabeledValue(
                                          icon: Icons.calendar_today_outlined,
                                          label: 'Preferred Time',
                                          value: job.text('urgency')),
                                    ])),
                            if (job.images.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const SqSectionHeader(title: 'Job Photos'),
                              JobGallery(images: job.images),
                              const SizedBox(height: 16),
                            ],
                            const SizedBox(height: 8),
                            SqSectionHeader(
                                title: job.status == 'active'
                                    ? 'Assigned Worker'
                                    : 'Worker Proposals'),
                            _proposalCard(job),
                            if (job.status == 'open')
                              SqCard(
                                  onTap: () => Navigator.of(context).pushNamed(
                                      AppRoutes.recommendations,
                                      arguments: job.id),
                                  child: const Row(children: [
                                    SqIconBox(
                                        icon: Icons.auto_awesome_outlined,
                                        size: 52,
                                        teal: true),
                                    SizedBox(width: 14),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text('Recommended workers',
                                              style: SqText.cardTitle),
                                          SizedBox(height: 3),
                                          Text(
                                              'See verified workers that match this request.',
                                              style: SqText.caption),
                                        ])),
                                    Icon(Icons.chevron_right_rounded,
                                        color: AppColors.navy900),
                                  ])),
                            if (job.status == 'active')
                              SqCard(
                                  onTap: () => Navigator.of(context).pushNamed(
                                      AppRoutes.trackJob,
                                      arguments: job.id),
                                  child: const Row(children: [
                                    SqIconBox(
                                        icon: Icons.track_changes_rounded,
                                        size: 52),
                                    SizedBox(width: 14),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text('Track this job',
                                              style: SqText.cardTitle),
                                          SizedBox(height: 3),
                                          Text(
                                              'Progress, messages and completion.',
                                              style: SqText.caption),
                                        ])),
                                    Icon(Icons.chevron_right_rounded,
                                        color: AppColors.navy900),
                                  ])),
                          ])));
  }
}
