import 'package:flutter/material.dart';
import '../../models/service_job.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/job_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_nav.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import '../worker/worker_catalog.dart';
import '../worker/worker_widgets.dart';
import 'bidding_widgets.dart';

/// Server-side filters (`q`, `category`, `city`) plus a local sort.
class JobFilter {
  final String query;
  final String category;
  final String city;
  final String sort; // newest | budget
  const JobFilter(
      {this.query = '',
      this.category = '',
      this.city = '',
      this.sort = 'newest'});
  JobFilter copyWith(
          {String? query, String? category, String? city, String? sort}) =>
      JobFilter(
          query: query ?? this.query,
          category: category ?? this.category,
          city: city ?? this.city,
          sort: sort ?? this.sort);
  bool get isEmpty =>
      query.isEmpty && category.isEmpty && city.isEmpty && sort == 'newest';
}

/// Highest PKR figure in a free-text budget such as "PKR 2,000 – 3,000".
num budgetCeiling(String text) {
  final values = RegExp(r'\d[\d,]*')
      .allMatches(text)
      .map((m) => num.tryParse(m.group(0)!.replaceAll(',', '')) ?? 0);
  return values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
}

class AvailableJobsScreen extends StatefulWidget {
  final JobService? service;
  const AvailableJobsScreen({super.key, this.service});
  @override
  State<AvailableJobsScreen> createState() => _AvailableJobsScreenState();
}

class _AvailableJobsScreenState extends State<AvailableJobsScreen> {
  late final JobService _service = widget.service ?? JobService();
  final _search = TextEditingController();
  JobFilter _filter = const JobFilter();
  String _chip = 'all';
  final List<ServiceJob> _jobs = [];
  int _page = 0, _pages = 1, _request = 0;
  bool _loading = false;
  Object? _error;

  String get _myCategory =>
      AuthService.instance.user?['serviceCategory']?.toString() ?? '';
  String get _myCity => AuthService.instance.user?['city']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _request++;
    _search.dispose();
    super.dispose();
  }

  JobFilter get _effective => switch (_chip) {
        'mine' => _filter.copyWith(category: _myCategory),
        'nearby' => _filter.copyWith(city: _myCity),
        _ => _filter,
      };

  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      if (!more) {
        _jobs.clear();
        _page = 0;
      }
    });
    try {
      final f = _effective;
      final result = await _service.list(
          query: f.query, category: f.category, city: f.city, page: _page + 1);
      if (!mounted || request != _request) return;
      setState(() {
        _jobs.addAll(result.jobs.where((j) => j.status == 'open'));
        _page = result.page;
        _pages = result.totalPages;
        if (f.sort == 'budget') {
          _jobs.sort((a, b) => budgetCeiling(b.text('budgetRange'))
              .compareTo(budgetCeiling(a.text('budgetRange'))));
        }
      });
    } catch (e) {
      if (mounted && request == _request) setState(() => _error = e);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _openFilters() async {
    final result = await Navigator.of(context).push<JobFilter>(
        MaterialPageRoute(
            builder: (_) => JobFilterScreen(
                initial: _filter.copyWith(query: _search.text.trim()))));
    if (result == null || !mounted) return;
    _search.text = result.query;
    setState(() => _filter = result);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final chips = <String, String>{
      'all': 'For You',
      if (_myCategory.isNotEmpty) 'mine': _myCategory,
      if (_myCity.isNotEmpty) 'nearby': 'Nearby',
    };
    return MobilePage(
        title: 'Available Jobs',
        showBack: false,
        trailing: SqIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications)),
        bottomNav: const AppBottomNav(current: NavTab.findJobs, role: 'worker'),
        child: PageBody(
            onRefresh: _load,
            padding: const EdgeInsets.fromLTRB(Sq.gutter, 0, Sq.gutter, 24),
            children: [
              const SqPageHeading(
                  eyebrow: 'Find your next job',
                  title: 'Available Jobs',
                  subtitle: 'Explore service requests that match your skills.'),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: _search,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          setState(() =>
                              _filter = _filter.copyWith(query: value.trim()));
                          _load();
                        },
                        style: const TextStyle(
                            fontSize: 15, color: AppColors.navy900),
                        decoration: const InputDecoration(
                            hintText: 'Search jobs by title',
                            prefixIcon: Icon(Icons.search_rounded)))),
                const SizedBox(width: 10),
                SizedBox(
                    width: 52,
                    height: 52,
                    child: SqIconButton(
                        icon: Icons.tune_rounded,
                        tooltip: 'Filter jobs',
                        dot: !_filter.copyWith(query: '').isEmpty,
                        onTap: _openFilters)),
              ]),
              const SizedBox(height: 14),
              SqFilterChips<String>(
                  options: chips,
                  selected: chips.containsKey(_chip) ? _chip : 'all',
                  onSelected: (value) {
                    setState(() => _chip = value);
                    _load();
                  }),
              const SizedBox(height: 20),
              const SqSectionHeader(title: 'Jobs you may like'),
              if (_error != null)
                WorkerError(error: _error!, retry: _load)
              else if (_jobs.isEmpty && _loading)
                const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()))
              else if (_jobs.isEmpty)
                const SqEmptyState(
                    art: SqArtKind.clipboard,
                    title: 'No open jobs found',
                    message:
                        'Try another search or filter. New service requests appear here when customers post them.')
              else ...[
                for (final job in _jobs)
                  OpenJobCard(
                      job: job,
                      onView: () async {
                        await Navigator.of(context).pushNamed(
                            AppRoutes.workerJobDetail,
                            arguments: job.id);
                        if (mounted) _load();
                      }),
                if (_page < _pages)
                  Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : SqSecondaryButton(
                              label: 'Load more jobs',
                              onPressed: () => _load(more: true))),
              ],
            ]));
  }
}

class JobFilterScreen extends StatefulWidget {
  final JobFilter initial;
  const JobFilterScreen({super.key, this.initial = const JobFilter()});
  @override
  State<JobFilterScreen> createState() => _JobFilterScreenState();
}

class _JobFilterScreenState extends State<JobFilterScreen> {
  late final _query = TextEditingController(text: widget.initial.query);
  late final _city = TextEditingController(text: widget.initial.city);
  late String _category = widget.initial.category;
  late String _sort = widget.initial.sort;

  @override
  void dispose() {
    _query.dispose();
    _city.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
        _query.clear();
        _city.clear();
        _category = '';
        _sort = 'newest';
      });

  Widget _label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 18),
      child: Text(text, style: SqText.label.copyWith(fontSize: 15.5)));

  @override
  Widget build(BuildContext context) {
    final categories = [
      ...serviceCategories.map((c) => c.name),
      if (_category.isNotEmpty &&
          !serviceCategories.any((c) => c.name == _category))
        _category
    ];
    return MobilePage(
        title: 'Filter Jobs',
        centerTitle: true,
        trailing: SqTextAction(label: 'Reset', onTap: _reset),
        footer: SqPrimaryButton(
            label: 'Show Available Jobs',
            onPressed: () => Navigator.of(context).pop(JobFilter(
                query: _query.text.trim(),
                category: _category,
                city: _city.text.trim(),
                sort: _sort))),
        child: PageBody(
            padding: const EdgeInsets.fromLTRB(Sq.gutter, 0, Sq.gutter, 24),
            children: [
              _label('Search keywords'),
              ValueListenableBuilder(
                  valueListenable: _query,
                  builder: (context, value, _) => TextField(
                      controller: _query,
                      decoration: InputDecoration(
                          hintText: 'e.g. fan installation',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: value.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear keywords',
                                  onPressed: _query.clear,
                                  icon: const Icon(Icons.cancel_rounded,
                                      color: Color(0xFFB5BCDA)))))),
              _label('Service category'),
              DropdownButtonFormField<String>(
                  key: ValueKey(_category),
                  initialValue: _category,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  decoration: InputDecoration(
                      prefixIcon: Padding(
                          padding: const EdgeInsets.all(13),
                          child: _category.isEmpty
                              ? const Icon(Icons.grid_view_rounded,
                                  color: AppColors.navy600)
                              : ServiceGlyph(category: _category, size: 22))),
                  items: [
                    const DropdownMenuItem(
                        value: '', child: Text('All categories')),
                    for (final c in categories)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (value) =>
                      setState(() => _category = value ?? '')),
              _label('City'),
              TextField(
                  controller: _city,
                  decoration: const InputDecoration(
                      hintText: 'e.g. Lahore',
                      prefixIcon: Icon(Icons.location_on_outlined))),
              _label('Sort by'),
              SqSelectCard(
                  title: 'Newest first',
                  icon: Icons.schedule_rounded,
                  selected: _sort == 'newest',
                  onTap: () => setState(() => _sort = 'newest')),
              const SizedBox(height: 10),
              SqSelectCard(
                  title: 'Highest budget',
                  subtitle: 'Orders the jobs loaded on your list.',
                  icon: Icons.bar_chart_rounded,
                  selected: _sort == 'budget',
                  onTap: () => setState(() => _sort = 'budget')),
              _label('Job status'),
              Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
                      decoration: BoxDecoration(
                          color: AppColors.cyan50,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: AppColors.cyan500.withValues(alpha: .4))),
                      child:
                          const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.check_circle_outline_rounded,
                            color: AppColors.cyan700, size: 22),
                        SizedBox(width: 10),
                        Text('Open jobs only',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.cyan700)),
                      ]))),
              const SizedBox(height: 16),
              const SqInfoBanner(
                  text:
                      'Only open service requests accept proposals. City matches the exact city name entered by the customer.'),
            ]));
  }
}
