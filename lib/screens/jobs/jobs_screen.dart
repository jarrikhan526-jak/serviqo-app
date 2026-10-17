import 'package:flutter/material.dart';
import '../../models/service_job.dart';
import '../../routes/app_routes.dart';
import '../../services/job_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_nav.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../worker/worker_widgets.dart';
import 'job_widgets.dart';

class JobsScreen extends StatefulWidget {
  final JobService? service;
  const JobsScreen({super.key, this.service});
  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  late final JobService _service = widget.service ?? JobService();
  final _search = TextEditingController(),
      _city = TextEditingController(),
      _category = TextEditingController();
  String _status = '';
  JobPageData? _data;
  Object? _error;
  int _request = 0;
  bool _filters = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _request++;
    _search.dispose();
    _city.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    final request = ++_request;
    setState(() {
      _data = null;
      _error = null;
    });
    try {
      final result = await _service.list(
          status: _status,
          category: _category.text.trim(),
          city: _city.text.trim(),
          query: _search.text.trim(),
          page: page);
      if (mounted && request == _request) setState(() => _data = result);
    } catch (e) {
      if (mounted && request == _request) setState(() => _error = e);
    }
  }

  Future<void> _open(String route, [Object? args]) async {
    await Navigator.of(context).pushNamed(route, arguments: args);
    if (mounted) _load();
  }

  bool get _unfiltered =>
      _status.isEmpty &&
      _search.text.isEmpty &&
      _category.text.isEmpty &&
      _city.text.isEmpty;

  Widget _hero() => Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                AppColors.navy600,
                Color(0xFF0B3C8C),
                Color(0xFF0A7C8A)
              ]),
          borderRadius: BorderRadius.circular(18)),
      child: LayoutBuilder(builder: (context, box) {
        final text =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Need something fixed?',
              style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 4),
          Text('Post a job and connect with skilled professionals.',
              style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: Colors.white.withValues(alpha: .82))),
        ]);
        final button = Material(
            color: AppColors.cyan500,
            shape: const StadiumBorder(),
            child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => _open(AppRoutes.jobCreate),
                child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.add_rounded,
                          size: 20, color: AppColors.navy900),
                      SizedBox(width: 6),
                      Text('Post a Job',
                          style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy900)),
                    ]))));
        final icon = Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.post_add_rounded,
                size: 30, color: Colors.white));
        if (box.maxWidth >= 300 &&
            MediaQuery.textScalerOf(context).scale(14) <= 16) {
          return Row(children: [
            icon,
            const SizedBox(width: 12),
            Expanded(child: text),
            const SizedBox(width: 10),
            button,
          ]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            icon,
            const SizedBox(width: 12),
            Expanded(child: text)
          ]),
          const SizedBox(height: 12),
          button,
        ]);
      }));

  Widget _filterPanel() => SqCard(
          child: Column(children: [
        TextField(
            controller: _search,
            decoration: const InputDecoration(
                labelText: 'Search job titles',
                prefixIcon: Icon(Icons.search_rounded)),
            onSubmitted: (_) => _load()),
        const SizedBox(height: 12),
        TextField(
            controller: _category,
            decoration: const InputDecoration(
                labelText: 'Category (exact label)',
                prefixIcon: Icon(Icons.build_outlined))),
        const SizedBox(height: 12),
        TextField(
            controller: _city,
            decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_on_outlined))),
        const SizedBox(height: 16),
        SqPrimaryButton(label: 'Apply filters', onPressed: () => _load()),
        TextButton(
            onPressed: () {
              _search.clear();
              _category.clear();
              _city.clear();
              setState(() => _status = '');
              _load();
            },
            child: const Text('Clear filters')),
      ]));

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final empty = data != null && data.jobs.isEmpty;
    return MobilePage(
        title: 'My Service Requests',
        trailing: SqIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            dot: true,
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications)),
        bottomNav: const AppBottomNav(current: NavTab.myJobs, role: 'customer'),
        child: PageBody(onRefresh: _load, children: [
          SqPageHeading(
              title: 'My Service Requests',
              subtitle: empty && _unfiltered
                  ? 'Track and manage your service requests.'
                  : "Track and manage the jobs you've posted."),
          const SizedBox(height: 18),
          if (!(empty && _unfiltered)) _hero(),
          SqFilterChips<String>(
              options: const {
                '': 'All',
                'open': 'Open',
                'active': 'In Progress',
                'completed': 'Completed',
                'cancelled': 'Cancelled'
              },
              selected: _status,
              onSelected: (value) {
                setState(() => _status = value);
                _load();
              }),
          const SizedBox(height: 20),
          if (!(empty && _unfiltered))
            SqSectionHeader(
                title: 'Recent Requests',
                trailing: SqIconButton(
                    icon: _filters ? Icons.close_rounded : Icons.tune_rounded,
                    tooltip: 'Search & filters',
                    onTap: () => setState(() => _filters = !_filters))),
          if (_filters) _filterPanel(),
          if (_error != null)
            WorkerError(error: _error!, retry: () => _load())
          else if (data == null)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else ...[
            if (data.jobs.isEmpty) ...[
              SqEmptyState(
                  art: SqArtKind.clipboard,
                  title: _unfiltered
                      ? 'No service requests yet'
                      : 'No matching requests',
                  message: _unfiltered
                      ? 'Post your first job and let skilled professionals know what you need.'
                      : 'Change your filters to see other service requests.'),
              const SizedBox(height: 20),
              if (_unfiltered) ...[
                const SqInfoBanner(
                    text: 'Creating a service request only takes a few steps.'),
                const SizedBox(height: 20),
                SqPrimaryButton(
                    label: 'Post Your First Job',
                    arrow: false,
                    leadingIcon: Icons.add_rounded,
                    onPressed: () => _open(AppRoutes.jobCreate)),
              ],
            ],
            for (final job in data.jobs)
              JobSummary(
                  job: job, onTap: () => _open(AppRoutes.jobDetail, job.id)),
            if (data.totalPages > 1)
              Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton(
                        onPressed: data.page > 1
                            ? () => _load(page: data.page - 1)
                            : null,
                        child: const Text('Previous')),
                    Text('Page ${data.page} of ${data.totalPages}'),
                    OutlinedButton(
                        onPressed: data.page < data.totalPages
                            ? () => _load(page: data.page + 1)
                            : null,
                        child: const Text('Next')),
                  ]),
            const SizedBox(height: 8),
            SqCard(
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.activeJobs),
                child: const Row(children: [
                  SqIconBox(icon: Icons.track_changes_rounded, size: 44),
                  SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Track active jobs', style: SqText.cardTitle),
                        SizedBox(height: 2),
                        Text('Progress, messages and job history · Preview',
                            style: SqText.caption),
                      ])),
                  Icon(Icons.chevron_right_rounded, color: AppColors.navy900),
                ])),
          ],
        ]));
  }
}
