import 'package:flutter/material.dart';
import '../../models/worker_profile.dart';
import '../../services/worker_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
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

  Widget stars(int rating, {double size = 17}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
          5,
          (i) => Icon(
              i < rating ? Icons.star_rounded : Icons.star_border_rounded,
              size: size,
              color: const Color(0xFFF5A524))));

  Widget _summary(List<WorkerReview> reviews) {
    if (reviews.isEmpty) {
      return const SqCard(
          padding: EdgeInsets.all(18),
          child: Row(children: [
            SqIconBox(icon: Icons.star_border_rounded, size: 64),
            SizedBox(width: 18),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('No ratings yet',
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy900)),
                  SizedBox(height: 4),
                  Text('0 reviews', style: SqText.meta),
                ])),
          ]));
    }
    final average =
        reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length;
    return SqCard(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const SqIconBox(icon: Icons.star_border_rounded, size: 64),
            const SizedBox(width: 18),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Overall Rating', style: SqText.meta),
                  Text(average.toStringAsFixed(1),
                      style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy900)),
                  Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        stars(average.round()),
                        Text('(${reviews.length} reviews)',
                            style: SqText.caption),
                      ]),
                ])),
          ]),
          const SizedBox(height: 14),
          for (var rating = 5; rating >= 1; rating--)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(
                      width: 14, child: Text('$rating', style: SqText.value)),
                  const Icon(Icons.star_rounded,
                      color: Color(0xFFF5A524), size: 16),
                  const SizedBox(width: 10),
                  Expanded(
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                              minHeight: 7,
                              value: reviews
                                      .where((r) => r.rating == rating)
                                      .length /
                                  reviews.length,
                              color: AppColors.cyan500,
                              backgroundColor: const Color(0xFFE6E9F5)))),
                  const SizedBox(width: 10),
                  SizedBox(
                      width: 42,
                      child: Text(
                          '${(reviews.where((r) => r.rating == rating).length / reviews.length * 100).round()}%',
                          textAlign: TextAlign.right,
                          style: SqText.caption)),
                ])),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final reviews = _reviews;
    return MobilePage(
        title: 'Ratings & Reviews',
        footer: reviews == null
            ? null
            : SqPrimaryButton(
                label: 'Back to My Profile',
                onPressed: () => Navigator.of(context).maybePop()),
        child: _error != null
            ? WorkerError(error: _error!, retry: _load)
            : reviews == null
                ? const Center(child: CircularProgressIndicator())
                : PageBody(onRefresh: _load, children: [
                    const SqPageHeading(
                        title: 'Ratings & Reviews',
                        subtitle: 'See what customers say about your work.'),
                    const SizedBox(height: 22),
                    _summary(reviews),
                    if (reviews.isEmpty) ...[
                      const SizedBox(height: 24),
                      const SqEmptyState(
                          art: SqArtKind.review,
                          title: 'Your reviews will appear here',
                          message:
                              'Once you complete jobs, customers can leave ratings and feedback on your profile.'),
                      const SizedBox(height: 22),
                      const SqInfoBanner(
                          circled: true,
                          icon: Icons.verified_user_outlined,
                          text:
                              'Build trust by completing jobs professionally and on time.'),
                    ] else ...[
                      const SizedBox(height: 10),
                      const SqSectionHeader(title: 'Customer Reviews'),
                      for (final review in reviews)
                        SqCard(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              WorkerImage(
                                  url: review.photo, size: 44, avatar: true),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(review.name, style: SqText.cardTitle),
                                    const SizedBox(height: 4),
                                    Wrap(
                                        spacing: 8,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          stars(review.rating, size: 16),
                                          if (review.date != null)
                                            Text(
                                                MaterialLocalizations.of(
                                                        context)
                                                    .formatMediumDate(
                                                        review.date!.toLocal()),
                                                style: SqText.caption),
                                        ]),
                                    const SizedBox(height: 8),
                                    Text(
                                        review.comment.isEmpty
                                            ? 'Rated this service'
                                            : review.comment,
                                        style: SqText.body),
                                  ]))
                            ])),
                    ],
                  ]));
  }
}
