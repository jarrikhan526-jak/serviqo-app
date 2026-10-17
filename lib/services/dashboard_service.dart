import '../models/service_job.dart';
import 'auth_service.dart';

class WorkerDashboardData {
  final int pendingBids;
  final int activeJobs;
  final int completedJobs;
  final Map<String, dynamic> worker;
  final List<ServiceJob> recentJobs;
  const WorkerDashboardData(this.pendingBids, this.activeJobs,
      this.completedJobs, this.worker, this.recentJobs);

  bool get platformVerified => worker['isVerified'] == true;
  bool get cnicVerified => worker['cnicVerified'] == true;
  bool get cnicSubmitted => (worker['cnicFront']?.toString() ?? '').isNotEmpty;
  String get rejectionReason => worker['cnicRejectionReason']?.toString() ?? '';
  num get rating => (worker['rating'] as num?) ?? 0;
  int get totalReviews => (worker['totalReviews'] as num?)?.toInt() ?? 0;
}

/// `GET /api/worker/dashboard` — counts and recent assigned jobs.
class DashboardService {
  final AuthService auth;
  DashboardService({AuthService? auth}) : auth = auth ?? AuthService.instance;

  Future<WorkerDashboardData> worker() async {
    final result = await auth.api('worker/dashboard');
    final stats = result['stats'];
    if (stats is! Map || result['worker'] is! Map) {
      throw ApiException('The server returned an unexpected dashboard.');
    }
    int count(String key) => (stats[key] as num?)?.toInt() ?? 0;
    final jobs = <ServiceJob>[];
    for (final raw in result['recentJobs'] as List? ?? const []) {
      try {
        jobs.add(ServiceJob(Map<String, dynamic>.from(raw as Map)));
      } catch (_) {
        // Skip a malformed record rather than hiding the whole dashboard.
      }
    }
    return WorkerDashboardData(
        count('pendingBids'),
        count('activeJobs'),
        count('completedJobs'),
        Map<String, dynamic>.from(result['worker']),
        jobs);
  }
}
