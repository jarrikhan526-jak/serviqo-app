import '../services/auth_service.dart';
import 'service_job.dart';

/// A worker's bid on a job, as returned by `/api/bids`.
class Proposal {
  final Map<String, dynamic> data;
  Proposal(this.data) {
    if (data['_id'] is! String || data['amount'] is! num) {
      throw ApiException('The server returned an invalid proposal.');
    }
  }
  String get id => data['_id'] as String;
  num get amount => data['amount'] as num;
  String get message => data['proposal']?.toString() ?? '';
  int? get estimatedDays => (data['estimatedDays'] as num?)?.toInt();

  /// `pending`, `accepted` or `rejected`.
  String get status => data['status']?.toString() ?? 'pending';
  DateTime? get createdAt =>
      DateTime.tryParse(data['createdAt']?.toString() ?? '');

  Map<String, dynamic>? _ref(String key) =>
      data[key] is Map ? Map<String, dynamic>.from(data[key] as Map) : null;

  /// Populated on `GET /bids/job/:id` (customer view).
  Map<String, dynamic>? get worker => _ref('worker');
  String get workerId =>
      worker?['_id']?.toString() ?? data['worker']?.toString() ?? '';
  String get workerName => worker?['name']?.toString() ?? 'Worker';
  String get workerCategory => worker?['serviceCategory']?.toString() ?? '';
  String get workerCity => worker?['city']?.toString() ?? '';
  String get workerPhoto => worker?['profilePicture']?.toString() ?? '';
  num? get workerRating => worker?['rating'] as num?;
  int get workerCompletedJobs =>
      (worker?['completedJobs'] as num?)?.toInt() ?? 0;

  /// Populated on `GET /bids/mine` (worker view); null when only an id.
  ServiceJob? get job {
    final value = _ref('job');
    if (value == null) return null;
    try {
      return ServiceJob(value);
    } catch (_) {
      return null;
    }
  }

  String get jobId => job?.id ?? data['job']?.toString() ?? '';

  String get durationLabel => estimatedDays == null
      ? 'To be discussed'
      : '$estimatedDays day${estimatedDays == 1 ? '' : 's'}';
}
