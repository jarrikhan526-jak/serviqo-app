import 'package:flutter/material.dart';
import '../../models/worker_profile.dart';
import '../../services/worker_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import 'worker_widgets.dart';

class WorkerReviewsScreen extends StatefulWidget {
  final WorkerService? service;
  final String? workerId;
  const WorkerReviewsScreen({super.key, this.service, this.workerId});
  @override
  State<WorkerReviewsScreen> createState() => _WorkerReviewsScreenState();
}

class _WorkerReviewsScreenState extends State<WorkerReviewsScreen> {
  List<WorkerReview>? _reviews;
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
      _reviews = null;
      _error = null;
    });
    try {
      final id = widget.workerId ??
          ModalRoute.of(context)?.settings.arguments as String? ??
          AuthService.instance.user?['_id']?.toString();
      if (id == null) throw ApiException('Sign in to view your reviews.');
      final reviews = await (widget.service ?? WorkerService()).reviews(id);
      if (mounted) setState(() => _reviews = reviews);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Widget stars(int rating) => Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
          5,
          (i) => Icon(i < rating ? Icons.star : Icons.star_border,
              size: 17, color: Colors.amber)));
  @override
  Widget build(BuildContext context) {
    final reviews = _reviews;
    return WorkerPage(
        title: 'Ratings & Reviews',
        child: _error != null
            ? WorkerError(error: _error!, retry: _load)
            : reviews == null
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child:
                        ListView(padding: const EdgeInsets.all(20), children: [
                      WorkerCard(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Overall Rating',
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 12),
                            Text(
                                reviews.isEmpty
                                    ? 'No ratings yet'
                                    : (reviews.fold<int>(
                                                0, (sum, r) => sum + r.rating) /
                                            reviews.length)
                                        .toStringAsFixed(1),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            Text('(${reviews.length} reviews)'),
                            const SizedBox(height: 12),
                            for (var rating = 5; rating >= 1; rating--)
                              Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(children: [
                                    Text('$rating'),
                                    const Icon(Icons.star,
                                        color: Colors.amber, size: 16),
                                    const SizedBox(width: 10),
                                    Expanded(
                                        child: LinearProgressIndicator(
                                            value: reviews.isEmpty
                                                ? 0
                                                : reviews
                                                        .where((r) =>
                                                            r.rating == rating)
                                                        .length /
                                                    reviews.length,
                                            color: AppColors.cyan500,
                                            backgroundColor: AppColors.border)),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                        width: 38,
                                        child: Text(
                                            '${reviews.isEmpty ? 0 : (reviews.where((r) => r.rating == rating).length / reviews.length * 100).round()}%')),
                                  ])),
                          ])),
                      const SizedBox(height: 12),
                      Text('Customer Reviews',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      if (reviews.isEmpty)
                        const WorkerCard(
                            child: Text(
                                'Your customer reviews will appear here after completed jobs.')),
                      for (final review in reviews)
                        WorkerCard(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              WorkerImage(
                                  url: review.photo, size: 40, avatar: true),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(review.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    stars(review.rating),
                                    if (review.date != null)
                                      Text(
                                          MaterialLocalizations.of(context)
                                              .formatMediumDate(
                                                  review.date!.toLocal()),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall),
                                    const SizedBox(height: 8),
                                    Text(review.comment.isEmpty
                                        ? 'Rated this service'
                                        : review.comment),
                                  ]))
                            ])),
                    ])));
  }
}
