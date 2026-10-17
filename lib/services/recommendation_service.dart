import '../models/worker_profile.dart';
import 'auth_service.dart';

/// One recommended worker as validated and returned by the backend.
class WorkerRecommendation {
  final Map<String, dynamic> worker;

  /// Weighted relevance score (0–100) used to order this list. It is a
  /// relative ranking signal, not a probability.
  final double score;
  final List<String> reasons;
  final int helpfulVotes;
  final int notHelpfulVotes;
  const WorkerRecommendation(
      {required this.worker,
      required this.score,
      required this.reasons,
      required this.helpfulVotes,
      required this.notHelpfulVotes});

  String get id => worker['_id']?.toString() ?? '';
  String get name => worker['name']?.toString() ?? 'Worker';
  String get category => worker['serviceCategory']?.toString() ?? '';
  String get city => worker['city']?.toString() ?? '';
  String get photo => worker['profilePicture']?.toString() ?? '';
  List<String> get skills =>
      (worker['skills'] as List? ?? const []).whereType<String>().toList();
  num get experience => (worker['experience'] as num?) ?? 0;
  num get rating => (worker['rating'] as num?) ?? 0;
  int get totalReviews => (worker['totalReviews'] as num?)?.toInt() ?? 0;
  int get completedJobs => (worker['completedJobs'] as num?)?.toInt() ?? 0;
  num? get hourlyRate => worker['hourlyRate'] as num?;

  factory WorkerRecommendation.fromJson(Map<String, dynamic> json) {
    final feedback = json['feedback'] is Map
        ? Map<String, dynamic>.from(json['feedback'])
        : const <String, dynamic>{};
    return WorkerRecommendation(
        worker: Map<String, dynamic>.from(json['worker'] as Map),
        score: (json['score'] as num?)?.toDouble() ?? 0,
        reasons:
            (json['reasons'] as List? ?? const []).whereType<String>().toList(),
        helpfulVotes: (feedback['helpful'] as num?)?.toInt() ?? 0,
        notHelpfulVotes: (feedback['notHelpful'] as num?)?.toInt() ?? 0);
  }
}

class RecommendationResult {
  /// `gemini_hybrid` when Gemini analysed the request; `no_candidates` when
  /// no eligible worker exists.
  final String analysisMode;
  final List<String> requiredSkills;
  final List<WorkerRecommendation> recommendations;
  const RecommendationResult(
      this.analysisMode, this.requiredSkills, this.recommendations);
}

/// Module 9: Express validates ownership and eligibility, calls the Python
/// AI service, and returns only verified workers from MongoDB.
class RecommendationService {
  final AuthService auth;
  RecommendationService({AuthService? auth})
      : auth = auth ?? AuthService.instance;

  Future<RecommendationResult> forJob(String jobId) async {
    final result =
        await auth.api('jobs/${Uri.encodeComponent(jobId)}/recommendations');
    if (result['recommendations'] is! List) {
      throw ApiException('The server returned unexpected recommendations.');
    }
    final items = <WorkerRecommendation>[];
    for (final raw in result['recommendations'] as List) {
      if (raw is Map && raw['worker'] is Map && raw['worker']['_id'] != null) {
        items
            .add(WorkerRecommendation.fromJson(Map<String, dynamic>.from(raw)));
      }
    }
    return RecommendationResult(
        result['analysisMode']?.toString() ?? '',
        (result['requiredSkills'] as List? ?? const [])
            .whereType<String>()
            .toList(),
        items);
  }

  Future<void> feedback(String jobId, String workerId, bool helpful) async {
    await auth.api(
        'jobs/${Uri.encodeComponent(jobId)}/recommendations/feedback',
        method: 'PUT',
        body: {'workerId': workerId, 'helpful': helpful});
  }

  /// Public worker profile and recent reviews.
  Future<(WorkerProfile, List<WorkerReview>)> workerProfile(
      String workerId) async {
    final result = await auth.api('workers/${Uri.encodeComponent(workerId)}');
    if (result['worker'] is! Map) {
      throw ApiException('Worker not found.');
    }
    return (
      WorkerProfile(Map<String, dynamic>.from(result['worker'] as Map)),
      (result['reviews'] as List? ?? const [])
          .whereType<Map>()
          .map((r) => WorkerReview(Map<String, dynamic>.from(r)))
          .toList()
    );
  }
}
