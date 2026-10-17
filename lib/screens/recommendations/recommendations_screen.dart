import 'package:flutter/material.dart';
import '../../models/service_job.dart';
import '../../models/worker_profile.dart';
import '../../routes/app_routes.dart';
import '../../services/job_service.dart';
import '../../services/message_service.dart';
import '../../services/recommendation_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../bidding/bidding_widgets.dart';
import '../worker/worker_widgets.dart';

/// Module 9 — recommended workers for a customer's open service request.
class RecommendationsScreen extends StatefulWidget {
  final String? jobId;
  final JobService? jobs;
  final RecommendationService? service;
  final MessageService? messages;
  const RecommendationsScreen(
      {super.key, this.jobId, this.jobs, this.service, this.messages});
  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  late final JobService _jobs = widget.jobs ?? JobService();
  late final RecommendationService _service =
      widget.service ?? RecommendationService();
  late final MessageService _messages = widget.messages ?? MessageService();
  String? _jobId;
  ServiceJob? _job;
  Object? _jobError;
  RecommendationResult? _result;
  Object? _error;
  bool _loading = false;
  final Map<String, bool> _feedback = {};
  final Set<String> _busyFeedback = {};
  String? _opening;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_jobId == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      _jobId = widget.jobId ?? (args is String ? args : null);
      _loadJob();
    }
  }

  Future<void> _loadJob() async {
    final id = _jobId;
    if (id == null) {
      setState(() => _jobError = 'Open recommendations from one of your jobs.');
      return;
    }
    try {
      final job = await _jobs.detail(id);
      if (mounted) setState(() => _job = job);
    } catch (e) {
      if (mounted) setState(() => _jobError = e);
    }
  }

  Future<void> _recommend() async {
    if (_loading || _job == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.forJob(_job!.id);
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _rate(WorkerRecommendation r, bool helpful) async {
    if (_busyFeedback.contains(r.id)) return;
    setState(() => _busyFeedback.add(r.id));
    try {
      await _service.feedback(_job!.id, r.id, helpful);
      if (mounted) setState(() => _feedback[r.id] = helpful);
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busyFeedback.remove(r.id));
    }
  }

  Future<void> _message(WorkerRecommendation r) async {
    if (_opening != null) return;
    setState(() => _opening = r.id);
    try {
      final conversation =
          await _messages.open(participantId: r.id, jobId: _job!.id);
      if (mounted) {
        Navigator.of(context).pushNamed(AppRoutes.conversation,
            arguments: conversation['_id']?.toString());
      }
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  Widget _chip(IconData icon, String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: AppColors.navy50, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: AppColors.navy600),
        const SizedBox(width: 6),
        Flexible(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy900))),
      ]));

  Widget _card(WorkerRecommendation r, int rank) {
    final vote = _feedback[r.id];
    return SqCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            PersonAvatar(name: r.name, photo: r.photo, size: 60),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                        child: Text('$rank. ${r.name}',
                            style: SqText.cardTitle.copyWith(fontSize: 17))),
                    const SqBadgeSlot(
                        child: SqStatusBadge(
                            label: 'Verified',
                            tone: SqTone.teal,
                            icon: Icons.verified_outlined)),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                      [r.category, r.city]
                          .where((s) => s.isNotEmpty)
                          .join(' · '),
                      style: SqText.meta),
                ])),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (r.experience > 0)
              _chip(Icons.work_outline_rounded,
                  '${r.experience.toStringAsFixed(r.experience % 1 == 0 ? 0 : 1)} yrs experience'),
            _chip(
                Icons.star_border_rounded,
                r.totalReviews > 0
                    ? '${r.rating.toStringAsFixed(1)} (${r.totalReviews} reviews)'
                    : 'No reviews yet'),
            if (r.completedJobs > 0)
              _chip(
                  Icons.task_alt_rounded, '${r.completedJobs} jobs completed'),
            if (r.hourlyRate != null)
              _chip(Icons.account_balance_wallet_outlined,
                  '${formatPkr(r.hourlyRate!)}/hr'),
          ]),
          if (r.skills.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Skills: ${r.skills.take(5).join(', ')}',
                style: SqText.caption),
          ],
          if (r.reasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: AppColors.cyan50,
                    borderRadius: BorderRadius.circular(12)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Why this worker',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.cyan700)),
                      const SizedBox(height: 6),
                      for (final reason in r.reasons)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(Icons.check_rounded,
                                          size: 16, color: AppColors.cyan700)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(reason,
                                          style: const TextStyle(
                                              fontSize: 13.5,
                                              height: 1.35,
                                              color: AppColors.navy900))),
                                ])),
                    ])),
          ],
          const SizedBox(height: 10),
          Tooltip(
              message:
                  'A weighted score used to order these workers. It is not a probability or a guarantee.',
              child: Text('Relevance score ${r.score.toStringAsFixed(0)} / 100',
                  style: SqText.caption.copyWith(fontWeight: FontWeight.w600))),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            SqPillButton(
                label: 'View Profile',
                onTap: () => Navigator.of(context)
                    .pushNamed(AppRoutes.workerPublicProfile, arguments: r.id)),
            SqPillButtonPlain(
                label: _opening == r.id ? 'Opening…' : 'Message',
                icon: Icons.chat_bubble_outline_rounded,
                onTap: _opening == null ? () => _message(r) : null),
          ]),
          const Divider(height: 26),
          Row(children: [
            const Expanded(
                child: Text('Was this recommendation helpful?',
                    style: SqText.caption)),
            for (final helpful in [true, false])
              IconButton(
                  tooltip: helpful ? 'Helpful' : 'Not helpful',
                  isSelected: vote == helpful,
                  onPressed: _busyFeedback.contains(r.id)
                      ? null
                      : () => _rate(r, helpful),
                  icon: Icon(
                      helpful
                          ? (vote == true
                              ? Icons.thumb_up_rounded
                              : Icons.thumb_up_outlined)
                          : (vote == false
                              ? Icons.thumb_down_rounded
                              : Icons.thumb_down_outlined),
                      size: 20,
                      color: vote == helpful
                          ? AppColors.cyan700
                          : AppColors.textSecondary)),
          ]),
        ]));
  }

  List<Widget> _results(RecommendationResult result) {
    if (result.recommendations.isEmpty) {
      return const [
        SqEmptyState(
            art: SqArtKind.document,
            title: 'No matching workers yet',
            message:
                'No verified worker is currently eligible for this request. Proposals from workers will still appear on your job.'),
      ];
    }
    return [
      if (result.requiredSkills.isNotEmpty) ...[
        const Text('Skills identified in your request', style: SqText.label),
        const SizedBox(height: 8),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            children: result.requiredSkills
                .map((s) => SqStatusBadge(label: s, tone: SqTone.lavender))
                .toList()),
        const SizedBox(height: 18),
      ],
      SqSectionHeader(
          title:
              '${result.recommendations.length} Recommended Worker${result.recommendations.length == 1 ? '' : 's'}'),
      for (final (i, r) in result.recommendations.indexed) _card(r, i + 1),
      const SqInfoBanner(
          text:
              'Recommendations use your job details, worker skills, location, availability, experience and ratings. Only verified workers are shown.'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    return MobilePage(
        title: 'Recommended Workers',
        footer: job == null || _result != null
            ? null
            : SqPrimaryButton(
                label:
                    _error == null ? 'Find Recommended Workers' : 'Try Again',
                leadingIcon: Icons.auto_awesome_outlined,
                arrow: false,
                loading: _loading,
                onPressed: job.status == 'open' ? _recommend : null),
        child: _jobError != null
            ? WorkerError(error: _jobError!, retry: _loadJob)
            : job == null
                ? const Center(child: CircularProgressIndicator())
                : PageBody(
                    onRefresh: _result == null ? null : _recommend,
                    children: [
                        const SqPageHeading(
                            title: 'Recommended Workers',
                            subtitle:
                                'Find verified professionals that match your request.'),
                        const SizedBox(height: 18),
                        JobContextCard(job: job, tinted: true),
                        const SizedBox(height: 4),
                        if (job.status != 'open')
                          const SqInfoBanner(
                              text:
                                  'Recommendations are available for open requests only.')
                        else if (_loading)
                          const Padding(
                              padding: EdgeInsets.symmetric(vertical: 36),
                              child: Column(children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text(
                                    'Analysing your request and matching workers…',
                                    textAlign: TextAlign.center,
                                    style: SqText.meta),
                              ]))
                        else if (_error != null)
                          SqInfoBanner(
                              icon: Icons.cloud_off_outlined,
                              text: _error.toString())
                        else if (_result != null)
                          ..._results(_result!)
                        else
                          const SqInfoBanner(
                              circled: true,
                              icon: Icons.auto_awesome_outlined,
                              text:
                                  'Serviqo analyses your job title and description with Google Gemini to rank verified workers. Phone numbers, emails and CNIC numbers are removed first.'),
                      ]));
  }
}

/// Read-only public worker profile (`GET /api/workers/:id`).
class WorkerPublicProfileScreen extends StatefulWidget {
  final String? workerId;
  final RecommendationService? service;
  const WorkerPublicProfileScreen({super.key, this.workerId, this.service});
  @override
  State<WorkerPublicProfileScreen> createState() =>
      _WorkerPublicProfileScreenState();
}

class _WorkerPublicProfileScreenState extends State<WorkerPublicProfileScreen> {
  late final RecommendationService _service =
      widget.service ?? RecommendationService();
  (WorkerProfile, List<WorkerReview>)? _data;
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
      _data = null;
    });
    try {
      final args = ModalRoute.of(context)?.settings.arguments;
      final id = widget.workerId ?? (args is String ? args : null);
      if (id == null) throw Exception('Worker not found.');
      final data = await _service.workerProfile(id);
      if (mounted) setState(() => _data = data);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return MobilePage(
        title: 'Worker Profile',
        centerTitle: true,
        child: _error != null
            ? WorkerError(error: _error!, retry: _load)
            : data == null
                ? const Center(child: CircularProgressIndicator())
                : PageBody(onRefresh: _load, children: [
                    WorkerProfileBody(profile: data.$1),
                    if (data.$2.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      const SqSectionHeader(title: 'Recent Reviews'),
                      for (final review in data.$2.take(5))
                        SqCard(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Row(children: [
                                Expanded(
                                    child: Text(review.name,
                                        style: SqText.cardTitle)),
                                Text('${review.rating}/5', style: SqText.value),
                              ]),
                              if (review.comment.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(review.comment, style: SqText.body),
                              ],
                            ])),
                    ],
                  ]));
  }
}
