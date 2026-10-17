// MODULE 5 — FRONTEND DEMO DATA ONLY.
//
// The Module 5 backend (job tracking, notifications, messaging, completion
// confirmation, activity history) does not exist yet. Everything in this file
// is illustrative sample data held in memory for the current app session.
// Nothing here is sent to or loaded from the server.
//
// TODO(module5-backend): replace DemoJobTrackingRepository with an
// API-backed JobTrackingRepository once these endpoints exist:
//   • job lifecycle: start work, submit completion, confirm completion
//   • notifications feed + read state
//   • conversations/messages per job
//   • activity events per job
// Screens depend only on the JobTrackingRepository interface.

import 'package:flutter/foundation.dart';

enum TrackStage { posted, assigned, inProgress, completed, cancelled }

String stageLabel(TrackStage stage) => switch (stage) {
      TrackStage.posted => 'Posted',
      TrackStage.assigned => 'Assigned',
      TrackStage.inProgress => 'In Progress',
      TrackStage.completed => 'Completed',
      TrackStage.cancelled => 'Cancelled',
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
  final String customerName;
  final String workerName;
  final String workerTrade;
  final int workerYears;
  final num price;
  final String scheduleDate;
  final String scheduleTime;
  final DateTime postedAt;
  TrackStage stage;
  DateTime? assignedAt;
  DateTime? startedAt;
  DateTime? completionSubmittedAt;
  DateTime? completedAt;
  DateTime? cancelledAt;
  String? completionNote;
  List<String> completionChecklist;

  /// Scripted timestamps so the sample timeline reads in order.
  final DateTime? plannedStart;
  final DateTime? plannedFinish;
  final DateTime? plannedConfirm;

  TrackedJob(
      {required this.id,
      required this.title,
      required this.category,
      required this.location,
      required this.description,
      required this.customerName,
      required this.workerName,
      required this.workerTrade,
      required this.workerYears,
      required this.price,
      required this.scheduleDate,
      required this.scheduleTime,
      required this.postedAt,
      required this.stage,
      this.assignedAt,
      this.startedAt,
      this.completionSubmittedAt,
      this.completedAt,
      this.cancelledAt,
      this.completionNote,
      this.completionChecklist = const [],
      this.plannedStart,
      this.plannedFinish,
      this.plannedConfirm});

  bool get awaitingConfirmation =>
      stage == TrackStage.inProgress && completionSubmittedAt != null;
  bool get isActive =>
      stage == TrackStage.assigned || stage == TrackStage.inProgress;
  bool get isPast =>
      stage == TrackStage.completed || stage == TrackStage.cancelled;
  String get schedule =>
      scheduleTime.isEmpty ? scheduleDate : '$scheduleDate · $scheduleTime';

  DateTime get lastActivity =>
      completedAt ??
      cancelledAt ??
      completionSubmittedAt ??
      startedAt ??
      assignedAt ??
      postedAt;

  /// Lifecycle records, newest first.
  List<TrackEvent> get events => [
        TrackEvent('Job Posted', 'Service request was published.', postedAt),
        if (assignedAt != null)
          TrackEvent('Worker Assigned', '$workerName was assigned to this job.',
              assignedAt!),
        if (startedAt != null)
          TrackEvent(
              'Work Started', 'Job status changed to In Progress.', startedAt!),
        if (completionSubmittedAt != null)
          TrackEvent('Work Finished', 'Worker submitted completion update.',
              completionSubmittedAt!),
        if (completedAt != null)
          TrackEvent(
              'Job Completed', 'Customer confirmed completion.', completedAt!,
              milestone: true),
        if (cancelledAt != null)
          TrackEvent('Job Cancelled', 'The service request was cancelled.',
              cancelledAt!),
      ]..sort((a, b) => b.at.compareTo(a.at));
}

enum NoticeKind { jobUpdate, message, proposal, completion }

class DemoNotification {
  final String id;
  final NoticeKind kind;
  final String title;
  final String body;
  final DateTime at;
  final String? jobId;
  final String? conversationId;
  bool read;
  DemoNotification(
      {required this.id,
      required this.kind,
      required this.title,
      required this.body,
      required this.at,
      this.jobId,
      this.conversationId,
      this.read = false});
}

enum MessageState { sent, sending, failed }

class ChatMessage {
  final String id;
  final bool mine;
  final String text;
  final DateTime at;
  MessageState state;
  ChatMessage(this.id, this.mine, this.text, this.at,
      {this.state = MessageState.sent});
}

class Conversation {
  final String id;
  final String jobId;
  final String jobTitle;
  final String jobCategory;
  final String counterpartName;
  final String counterpartRole;
  final List<ChatMessage> messages;
  int unread;
  Conversation(
      {required this.id,
      required this.jobId,
      required this.jobTitle,
      required this.jobCategory,
      required this.counterpartName,
      required this.counterpartRole,
      required this.messages,
      this.unread = 0});
  ChatMessage? get last => messages.isEmpty ? null : messages.last;
}

class DemoActionException implements Exception {
  final String message;
  DemoActionException(this.message);
  @override
  String toString() => message;
}

/// Contract the Module 5 screens use. A future API-backed implementation
/// replaces the demo one without changing the widgets.
abstract class JobTrackingRepository extends ChangeNotifier {
  bool get isDemo;
  List<TrackedJob> get jobs;
  TrackedJob? job(String id);
  List<DemoNotification> get notifications;
  List<Conversation> get conversations;
  Conversation? conversation(String id);
  Conversation? conversationForJob(String jobId);

  Future<void> startWork(String jobId);
  Future<void> submitCompletion(String jobId,
      {required String note, required List<String> checklist});
  Future<void> confirmCompletion(String jobId);
  Future<void> sendMessage(String conversationId, String text);
  Future<void> retryMessage(String conversationId, String messageId);
  void markRead(String notificationId);
  void markAllRead();
  void openConversation(String conversationId);
}

class DemoJobTrackingRepository extends JobTrackingRepository {
  static final Map<String, DemoJobTrackingRepository> _byRole = {};

  /// One in-memory demo per role for the current app session.
  static DemoJobTrackingRepository forRole(String? role) => _byRole.putIfAbsent(
      role == 'worker' ? 'worker' : 'customer',
      () => DemoJobTrackingRepository(worker: role == 'worker'));

  final bool worker;
  final Duration latency;

  /// Test hook: the next action fails once, to exercise error states.
  bool failNextAction = false;

  final List<TrackedJob> _jobs = [];
  final List<DemoNotification> _notifications = [];
  final List<Conversation> _conversations = [];
  int _seq = 0;

  DemoJobTrackingRepository(
      {this.worker = false,
      this.latency = const Duration(milliseconds: 450),
      DateTime? now}) {
    _seed(now ?? DateTime.now());
  }

  @override
  bool get isDemo => true;
  @override
  List<TrackedJob> get jobs => List.unmodifiable(_jobs);
  @override
  TrackedJob? job(String id) => _jobs.where((j) => j.id == id).firstOrNull;
  @override
  List<DemoNotification> get notifications =>
      [..._notifications]..sort((a, b) => b.at.compareTo(a.at));
  @override
  List<Conversation> get conversations => [..._conversations]..sort((a, b) =>
      (b.last?.at ?? DateTime(0)).compareTo(a.last?.at ?? DateTime(0)));
  @override
  Conversation? conversation(String id) =>
      _conversations.where((c) => c.id == id).firstOrNull;
  @override
  Conversation? conversationForJob(String jobId) =>
      _conversations.where((c) => c.jobId == jobId).firstOrNull;

  Future<void> _simulate() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (failNextAction) {
      failNextAction = false;
      throw DemoActionException(
          'The demo action could not be completed. Please try again.');
    }
  }

  TrackedJob _require(String id) {
    final j = job(id);
    if (j == null) throw DemoActionException('This demo job is unavailable.');
    return j;
  }

  @override
  Future<void> startWork(String jobId) async {
    final j = _require(jobId);
    if (j.stage != TrackStage.assigned) {
      throw DemoActionException('Only assigned jobs can be started.');
    }
    await _simulate();
    j.stage = TrackStage.inProgress;
    j.startedAt = j.plannedStart ?? DateTime.now();
    notifyListeners();
  }

  @override
  Future<void> submitCompletion(String jobId,
      {required String note, required List<String> checklist}) async {
    final j = _require(jobId);
    if (j.stage != TrackStage.inProgress || j.awaitingConfirmation) {
      throw DemoActionException('Start work before submitting completion.');
    }
    if (note.trim().length < 10) {
      throw DemoActionException('Describe the completed work.');
    }
    await _simulate();
    j.completionSubmittedAt = j.plannedFinish ?? DateTime.now();
    j.completionNote = note.trim();
    j.completionChecklist = List.of(checklist);
    notifyListeners();
  }

  @override
  Future<void> confirmCompletion(String jobId) async {
    final j = _require(jobId);
    if (!j.awaitingConfirmation) {
      throw DemoActionException(
          'The worker has not submitted a completion update yet.');
    }
    await _simulate();
    j.stage = TrackStage.completed;
    j.completedAt = j.plannedConfirm ?? DateTime.now();
    for (final n in _notifications.where((n) => n.jobId == jobId)) {
      if (n.kind == NoticeKind.completion) n.read = true;
    }
    notifyListeners();
  }

  @override
  Future<void> sendMessage(String conversationId, String text) async {
    final c = conversation(conversationId);
    if (c == null) throw DemoActionException('Conversation unavailable.');
    final message = ChatMessage('m${++_seq}', true, text.trim(), DateTime.now(),
        state: MessageState.sending);
    c.messages.add(message);
    notifyListeners();
    await _deliver(message);
  }

  @override
  Future<void> retryMessage(String conversationId, String messageId) async {
    final message = conversation(conversationId)
        ?.messages
        .where((m) => m.id == messageId)
        .firstOrNull;
    if (message == null) return;
    message.state = MessageState.sending;
    notifyListeners();
    await _deliver(message);
  }

  Future<void> _deliver(ChatMessage message) async {
    try {
      await _simulate();
      message.state = MessageState.sent;
    } catch (_) {
      message.state = MessageState.failed;
    }
    notifyListeners();
  }

  @override
  void markRead(String notificationId) {
    for (final n in _notifications.where((n) => n.id == notificationId)) {
      n.read = true;
    }
    notifyListeners();
  }

  @override
  void markAllRead() {
    for (final n in _notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  @override
  void openConversation(String conversationId) {
    conversation(conversationId)?.unread = 0;
    notifyListeners();
  }

  // ─── Sample data ─────────────────────────────────────────────────────────
  void _seed(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    DateTime at(int y, int m, int d, int h, int min) =>
        DateTime(y, m, d, h, min);
    if (worker) {
      _jobs.addAll([
        TrackedJob(
            id: 'demo-fan',
            title: 'Bedroom Fan Installation',
            category: 'Electrician',
            location: 'Johar Town, Lahore',
            description:
                'I need a ceiling fan installed in my bedroom. The mounting point and wiring are already available. Please check the connections and install the fan safely.',
            customerName: 'Sara Ahmed',
            workerName: 'Ahmed Khan',
            workerTrade: 'Electrician',
            workerYears: 5,
            price: 2500,
            scheduleDate: '17 Oct 2026',
            scheduleTime: '10:00 AM – 12:00 PM',
            postedAt: at(2026, 10, 14, 11, 0),
            assignedAt: at(2026, 10, 15, 16, 20),
            stage: TrackStage.assigned,
            plannedStart: at(2026, 10, 17, 10, 10),
            plannedFinish: at(2026, 10, 17, 14, 15)),
        TrackedJob(
            id: 'demo-wiring',
            title: 'House Wiring Inspection',
            category: 'Electrician',
            location: 'DHA Phase 6, Lahore',
            description:
                'Please inspect the house wiring and replace any damaged sockets on the ground floor.',
            customerName: 'Ayesha Malik',
            workerName: 'Ahmed Khan',
            workerTrade: 'Electrician',
            workerYears: 5,
            price: 6500,
            scheduleDate: '18 Oct 2026',
            scheduleTime: '11 AM',
            postedAt: at(2026, 10, 12, 9, 30),
            assignedAt: at(2026, 10, 13, 15, 0),
            startedAt: at(2026, 10, 14, 11, 5),
            stage: TrackStage.inProgress),
        TrackedJob(
            id: 'demo-switch',
            title: 'Switch & Socket Repair',
            category: 'Electrician',
            location: 'Model Town, Lahore',
            description:
                'Two loose switches and one faulty socket in the lounge.',
            customerName: 'Sara Ahmed',
            workerName: 'Ahmed Khan',
            workerTrade: 'Electrician',
            workerYears: 5,
            price: 1800,
            scheduleDate: '12 Oct 2026',
            scheduleTime: '',
            postedAt: at(2026, 10, 10, 10, 0),
            assignedAt: at(2026, 10, 11, 12, 30),
            startedAt: at(2026, 10, 12, 9, 30),
            completionSubmittedAt: at(2026, 10, 12, 12, 10),
            completedAt: at(2026, 10, 12, 12, 40),
            completionNote:
                'Replaced the faulty socket and tightened switches.',
            stage: TrackStage.completed),
      ]);
      _conversations.addAll([
        Conversation(
            id: 'demo-c-sara',
            jobId: 'demo-fan',
            jobTitle: 'Bedroom Fan Installation',
            jobCategory: 'Electrician',
            counterpartName: 'Sara Ahmed',
            counterpartRole: 'Customer',
            unread: 1,
            messages: [
              ChatMessage(
                  'w1',
                  false,
                  'Hi Ahmed, the fan box is ready in the bedroom.',
                  at(2026, 10, 15, 9, 40)),
              ChatMessage(
                  'w2',
                  true,
                  'Thank you. I will bring the mounting kit.',
                  at(2026, 10, 15, 9, 48)),
              ChatMessage('w3', false, 'Great, see you on the 17th.',
                  at(2026, 10, 15, 9, 52)),
            ]),
        Conversation(
            id: 'demo-c-ayesha',
            jobId: 'demo-wiring',
            jobTitle: 'House Wiring Inspection',
            jobCategory: 'Electrician',
            counterpartName: 'Ayesha Malik',
            counterpartRole: 'Customer',
            messages: [
              ChatMessage('w4', true, "I've started checking the wiring.",
                  at(2026, 10, 14, 11, 10)),
            ]),
      ]);
      _notifications.addAll([
        DemoNotification(
            id: 'wn1',
            kind: NoticeKind.jobUpdate,
            title: 'Job Assigned',
            body: 'Sara Ahmed selected you for Bedroom Fan Installation.',
            at: today.add(const Duration(hours: 10, minutes: 20)),
            jobId: 'demo-fan'),
        DemoNotification(
            id: 'wn2',
            kind: NoticeKind.message,
            title: 'New Message',
            body:
                'Sara Ahmed sent you a message about Bedroom Fan Installation.',
            at: today.add(const Duration(hours: 9, minutes: 52)),
            conversationId: 'demo-c-sara'),
        DemoNotification(
            id: 'wn3',
            kind: NoticeKind.completion,
            title: 'Job Completed',
            body: 'Sara Ahmed confirmed Switch & Socket Repair is complete.',
            at: at(2026, 10, 12, 12, 40),
            jobId: 'demo-switch',
            read: true),
      ]);
      return;
    }
    _jobs.addAll([
      TrackedJob(
          id: 'demo-sink',
          title: 'Kitchen Sink Leak Repair',
          category: 'Plumber',
          location: 'DHA Phase 5, Lahore',
          description:
              'Kitchen sink leaking underneath. Water collects inside the cabinet when the tap is used.',
          customerName: 'Ayesha',
          workerName: 'Bilal Ahmed',
          workerTrade: 'Plumber',
          workerYears: 6,
          price: 3500,
          scheduleDate: '16 Oct 2026',
          scheduleTime: '10 AM – 12 PM',
          postedAt: at(2026, 10, 14, 9, 0),
          assignedAt: at(2026, 10, 15, 10, 42),
          stage: TrackStage.assigned),
      TrackedJob(
          id: 'demo-fan',
          title: 'Bedroom Fan Installation',
          category: 'Electrician',
          location: 'Johar Town, Lahore',
          description:
              'I need a ceiling fan installed in my bedroom. The mounting point and wiring are already available.',
          customerName: 'Ayesha',
          workerName: 'Ahmed Khan',
          workerTrade: 'Electrician',
          workerYears: 5,
          price: 2500,
          scheduleDate: '17 Oct 2026',
          scheduleTime: '10 AM',
          postedAt: at(2026, 10, 14, 11, 0),
          assignedAt: at(2026, 10, 16, 16, 20),
          startedAt: at(2026, 10, 17, 10, 10),
          completionSubmittedAt: at(2026, 10, 17, 14, 15),
          completionNote:
              'Ceiling fan installed successfully. Wiring connections checked and the fan tested for proper operation.',
          completionChecklist: const [
            'Installation completed',
            'Final safety checks performed'
          ],
          stage: TrackStage.inProgress,
          plannedConfirm: at(2026, 10, 17, 14, 30)),
      TrackedJob(
          id: 'demo-switch',
          title: 'Switch & Socket Repair',
          category: 'Electrician',
          location: 'Model Town, Lahore',
          description:
              'Two loose switches and one faulty socket in the lounge.',
          customerName: 'Ayesha',
          workerName: 'Ahmed Khan',
          workerTrade: 'Electrician',
          workerYears: 5,
          price: 1800,
          scheduleDate: '12 Oct 2026',
          scheduleTime: '',
          postedAt: at(2026, 10, 10, 10, 0),
          assignedAt: at(2026, 10, 11, 12, 30),
          startedAt: at(2026, 10, 12, 9, 30),
          completionSubmittedAt: at(2026, 10, 12, 12, 10),
          completedAt: at(2026, 10, 12, 12, 40),
          completionNote: 'Replaced the faulty socket and tightened switches.',
          stage: TrackStage.completed),
      TrackedJob(
          id: 'demo-ac',
          title: 'AC Gas Refill',
          category: 'AC Technician',
          location: 'Gulberg, Lahore',
          description: 'Split AC is not cooling properly.',
          customerName: 'Ayesha',
          workerName: '',
          workerTrade: 'AC Technician',
          workerYears: 0,
          price: 0,
          scheduleDate: '6 Oct 2026',
          scheduleTime: '',
          postedAt: at(2026, 10, 5, 15, 0),
          cancelledAt: at(2026, 10, 6, 9, 20),
          stage: TrackStage.cancelled),
    ]);
    _conversations.addAll([
      Conversation(
          id: 'demo-c-bilal',
          jobId: 'demo-sink',
          jobTitle: 'Kitchen Sink Leak Repair',
          jobCategory: 'Plumber',
          counterpartName: 'Bilal Ahmed',
          counterpartRole: 'Plumber',
          unread: 1,
          messages: [
            ChatMessage(
                'c1',
                false,
                "Hello Ayesha, I've reviewed the sink repair details.",
                at(2026, 10, 15, 10, 32)),
            ChatMessage('c2', true, 'Hi Bilal, can you come tomorrow morning?',
                at(2026, 10, 15, 10, 35)),
            ChatMessage(
                'c3',
                false,
                'Yes, I can arrive at 10 AM and inspect the leak.',
                at(2026, 10, 15, 10, 38)),
            ChatMessage(
                'c4', true, 'Perfect, thank you!', at(2026, 10, 15, 10, 40)),
            ChatMessage('c5', false, "You're welcome. I'll see you tomorrow.",
                at(2026, 10, 15, 10, 42)),
          ]),
      Conversation(
          id: 'demo-c-ahmed',
          jobId: 'demo-fan',
          jobTitle: 'Bedroom Fan Installation',
          jobCategory: 'Electrician',
          counterpartName: 'Ahmed Khan',
          counterpartRole: 'Electrician',
          messages: [
            ChatMessage(
                'c6',
                true,
                'Hi Ahmed, is the fan installation still on track?',
                at(2026, 10, 15, 9, 5)),
            ChatMessage('c7', false, "I've started checking the wiring.",
                at(2026, 10, 15, 9, 15)),
          ]),
      Conversation(
          id: 'demo-c-usman',
          jobId: 'demo-sink',
          jobTitle: 'Kitchen Sink Leak Repair',
          jobCategory: 'Plumber',
          counterpartName: 'Usman Ali',
          counterpartRole: 'Plumber',
          messages: [
            ChatMessage('c8', false, 'Thank you for reviewing my proposal.',
                at(2026, 10, 14, 18, 20)),
          ]),
    ]);
    _notifications.addAll([
      DemoNotification(
          id: 'n0',
          kind: NoticeKind.completion,
          title: 'Work Marked Complete',
          body:
              'Ahmed Khan marked Bedroom Fan Installation as complete. Review and confirm.',
          at: today.add(const Duration(hours: 11, minutes: 5)),
          jobId: 'demo-fan'),
      DemoNotification(
          id: 'n1',
          kind: NoticeKind.jobUpdate,
          title: 'Worker Assigned',
          body: 'Bilal Ahmed has been assigned to Kitchen Sink Leak Repair.',
          at: today.add(const Duration(hours: 10, minutes: 42)),
          jobId: 'demo-sink'),
      DemoNotification(
          id: 'n2',
          kind: NoticeKind.jobUpdate,
          title: 'Job In Progress',
          body: 'Your Bedroom Fan Installation job is now in progress.',
          at: today.add(const Duration(hours: 9, minutes: 15)),
          jobId: 'demo-fan'),
      DemoNotification(
          id: 'n3',
          kind: NoticeKind.message,
          title: 'New Message',
          body: 'Ahmed Khan sent you a message about your service request.',
          at: today.subtract(const Duration(hours: 6)),
          conversationId: 'demo-c-ahmed',
          read: true),
      DemoNotification(
          id: 'n4',
          kind: NoticeKind.proposal,
          title: 'Proposal Received',
          body: 'A worker submitted an offer for Kitchen Sink Leak Repair.',
          at: at(2026, 10, 14, 15, 30),
          jobId: 'demo-sink',
          read: true),
    ]);
  }
}
