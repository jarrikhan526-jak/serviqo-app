import 'package:flutter/foundation.dart';

/// Module 5 view models. The backend lifecycle is open → active → completed:
/// a job becomes active when the customer accepts a proposal (worker
/// assigned, work in progress) and completed only when the owning customer
/// confirms it.
enum TrackStage { posted, inProgress, completed, cancelled }

TrackStage stageFromStatus(String status) => switch (status) {
      'active' => TrackStage.inProgress,
      'completed' => TrackStage.completed,
      'cancelled' => TrackStage.cancelled,
      _ => TrackStage.posted,
    };

class TrackEvent {
  final String title;
  final String description;
  final DateTime at;
  final bool milestone;
  const TrackEvent(this.title, this.description, this.at,
      {this.milestone = false});
}

class TrackedJob {
  final String id;
  final String title;
  final String category;
  final String location;
  final String description;
  final String budget;
  final String schedule;
  final String customerId;
  final String customerName;
  final String workerId;
  final String workerName;
  final String workerSummary;
  final num? agreedPrice;
  final TrackStage stage;
  final DateTime postedAt;
  final DateTime? assignedAt;
  final DateTime? completedAt;

  const TrackedJob(
      {required this.id,
      required this.title,
      required this.category,
      required this.location,
      required this.description,
      required this.budget,
      required this.schedule,
      required this.customerId,
      required this.customerName,
      required this.workerId,
      required this.workerName,
      required this.workerSummary,
      required this.agreedPrice,
      required this.stage,
      required this.postedAt,
      this.assignedAt,
      this.completedAt});

  bool get isActive => stage == TrackStage.inProgress;
  bool get isPast =>
      stage == TrackStage.completed || stage == TrackStage.cancelled;
  bool get hasWorker => workerName.isNotEmpty;
  DateTime get lastActivity => completedAt ?? assignedAt ?? postedAt;

  /// Lifecycle records derived from saved timestamps, newest first.
  List<TrackEvent> get events => [
        TrackEvent('Job Posted', 'Service request was published.', postedAt),
        if (assignedAt != null)
          TrackEvent(
              'Worker Assigned',
              '${workerName.isEmpty ? 'A worker' : workerName} was assigned; the job is in progress.',
              assignedAt!),
        if (completedAt != null && stage == TrackStage.completed)
          TrackEvent(
              'Job Completed', 'Customer confirmed completion.', completedAt!,
              milestone: true),
      ]..sort((a, b) => b.at.compareTo(a.at));
}

enum NoticeKind { jobUpdate, message, proposal, completion, account }

class AppNotification {
  final String id;
  final NoticeKind kind;
  final String type;
  final String title;
  final String body;
  final DateTime at;
  final bool read;
  const AppNotification(
      {required this.id,
      required this.kind,
      required this.type,
      required this.title,
      required this.body,
      required this.at,
      required this.read});
}

enum MessageState { sent, sending, failed }

class ChatMessage {
  final String id;
  final bool mine;
  final String text;
  final DateTime at;
  final MessageState state;
  final bool read;
  const ChatMessage(this.id, this.mine, this.text, this.at,
      {this.state = MessageState.sent, this.read = false});
  ChatMessage copyWith({String? id, MessageState? state, DateTime? at}) =>
      ChatMessage(id ?? this.id, mine, text, at ?? this.at,
          state: state ?? this.state, read: read);
}

class Conversation {
  final String id;
  final String jobId;
  final String jobTitle;
  final String jobStatus;
  final String counterpartId;
  final String counterpartName;
  final String counterpartRole;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unread;
  const Conversation(
      {required this.id,
      required this.jobId,
      required this.jobTitle,
      required this.jobStatus,
      required this.counterpartId,
      required this.counterpartName,
      required this.counterpartRole,
      required this.lastMessage,
      required this.lastMessageAt,
      required this.unread});
}

class RepoActionException implements Exception {
  final String message;
  RepoActionException(this.message);
  @override
  String toString() => message;
}

/// Contract used by the Module 5 screens. The app uses the API-backed
/// implementation; tests supply an in-memory one.
abstract class JobTrackingRepository extends ChangeNotifier {
  bool get loading;
  Object? get error;
  List<TrackedJob> get jobs;
  TrackedJob? job(String id);
  List<AppNotification> get notifications;
  List<Conversation> get conversations;
  Conversation? conversation(String id);
  List<ChatMessage> messages(String conversationId);
  bool messagesLoading(String conversationId);
  Object? messagesError(String conversationId);

  Future<void> refresh();
  Future<TrackedJob?> loadJob(String id);
  Future<void> loadMessages(String conversationId);

  /// Opens (or reuses) the conversation between the signed-in user and the
  /// other party of [jobId]. Returns the conversation id.
  Future<String> openJobConversation(String jobId);
  Future<void> confirmCompletion(String jobId);
  Future<void> sendMessage(String conversationId, String text);
  Future<void> retryMessage(String conversationId, String messageId);
  Future<void> markAllRead();
}
