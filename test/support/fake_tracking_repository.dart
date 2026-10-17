import 'package:serviqo/models/tracking.dart';

/// In-memory JobTrackingRepository for widget tests. It records the actions
/// screens request so tests can assert them without a server.
class FakeTrackingRepository extends JobTrackingRepository {
  FakeTrackingRepository({this.worker = false}) {
    _seed();
  }

  final bool worker;
  bool failNextAction = false;
  final List<String> actions = [];
  final Map<String, TrackedJob> _jobs = {};
  List<AppNotification> _notifications = [];
  List<Conversation> _conversations = [];
  final Map<String, List<ChatMessage>> _messages = {};
  int _seq = 0;

  @override
  bool get loading => false;
  @override
  Object? get error => null;
  @override
  List<TrackedJob> get jobs => _jobs.values.toList()
    ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
  @override
  TrackedJob? job(String id) => _jobs[id];
  @override
  List<AppNotification> get notifications => _notifications;
  @override
  List<Conversation> get conversations => _conversations;
  @override
  Conversation? conversation(String id) =>
      _conversations.where((c) => c.id == id).firstOrNull;
  @override
  List<ChatMessage> messages(String id) => _messages[id] ?? const [];
  @override
  bool messagesLoading(String id) => false;
  @override
  Object? messagesError(String id) => null;

  @override
  Future<void> refresh() async => actions.add('refresh');
  @override
  Future<TrackedJob?> loadJob(String id) async => _jobs[id];
  @override
  Future<void> loadMessages(String id) async => actions.add('load:$id');

  void _maybeFail() {
    if (failNextAction) {
      failNextAction = false;
      throw RepoActionException('Simulated server error');
    }
  }

  @override
  Future<String> openJobConversation(String jobId) async {
    actions.add('open:$jobId');
    return _conversations.firstWhere((c) => c.jobId == jobId).id;
  }

  @override
  Future<void> confirmCompletion(String jobId) async {
    actions.add('complete:$jobId');
    _maybeFail();
    final j = _jobs[jobId]!;
    if (j.stage != TrackStage.inProgress) {
      throw RepoActionException('Only active jobs can be marked complete.');
    }
    _jobs[jobId] =
        _copy(j, TrackStage.completed, DateTime(2026, 10, 17, 14, 30));
    notifyListeners();
  }

  @override
  Future<void> sendMessage(String id, String text) async {
    final local = ChatMessage(
        'm${_seq++}', true, text, DateTime(2026, 10, 15, 11),
        state: MessageState.sending);
    _messages[id] = [...messages(id), local];
    notifyListeners();
    await _deliver(id, local);
  }

  @override
  Future<void> retryMessage(String id, String messageId) async {
    final m = messages(id).firstWhere((m) => m.id == messageId);
    await _deliver(id, m);
  }

  Future<void> _deliver(String id, ChatMessage m) async {
    MessageState state;
    try {
      _maybeFail();
      actions.add('send:${m.text}');
      state = MessageState.sent;
    } catch (_) {
      state = MessageState.failed;
    }
    _messages[id] = [
      for (final x in messages(id)) x.id == m.id ? x.copyWith(state: state) : x
    ];
    notifyListeners();
  }

  @override
  Future<void> markAllRead() async {
    actions.add('markAllRead');
    _notifications = [
      for (final n in _notifications)
        AppNotification(
            id: n.id,
            kind: n.kind,
            type: n.type,
            title: n.title,
            body: n.body,
            at: n.at,
            read: true)
    ];
    notifyListeners();
  }

  TrackedJob _copy(TrackedJob j, TrackStage stage, DateTime? completedAt) =>
      TrackedJob(
          id: j.id,
          title: j.title,
          category: j.category,
          location: j.location,
          description: j.description,
          budget: j.budget,
          schedule: j.schedule,
          customerId: j.customerId,
          customerName: j.customerName,
          workerId: j.workerId,
          workerName: j.workerName,
          workerSummary: j.workerSummary,
          agreedPrice: j.agreedPrice,
          stage: stage,
          postedAt: j.postedAt,
          assignedAt: j.assignedAt,
          completedAt: completedAt);

  TrackedJob _job(String id, String title, String category, String location,
          TrackStage stage,
          {required num price, required String other, DateTime? completed}) =>
      TrackedJob(
          id: id,
          title: title,
          category: category,
          location: location,
          description:
              'I need a ceiling fan installed in my bedroom. The mounting point and wiring are already available.',
          budget: 'PKR 2,000 – 3,000',
          schedule: '17 Oct 2026 · 10:00 AM – 12:00 PM',
          customerId: 'customer-1',
          customerName: worker ? other : 'Ayesha Khan',
          workerId: 'worker-1',
          workerName: worker ? 'Ahmed Khan' : other,
          workerSummary: '$category · 4.8 rating · 12 jobs completed',
          agreedPrice: price,
          stage: stage,
          postedAt: DateTime(2026, 10, 14, 11),
          assignedAt: DateTime(2026, 10, 15, 16, 20),
          completedAt: completed);

  void _seed() {
    for (final j in [
      _job('job-sink', 'Kitchen Sink Leak Repair', 'Plumber',
          'DHA Phase 5, Lahore', TrackStage.inProgress,
          price: 3500, other: worker ? 'Ayesha Khan' : 'Bilal Ahmed'),
      _job('job-fan', 'Bedroom Fan Installation', 'Electrician',
          'Johar Town, Lahore', TrackStage.inProgress,
          price: 2500, other: worker ? 'Sara Ahmed' : 'Ahmed Khan'),
      _job('job-switch', 'Switch & Socket Repair', 'Electrician',
          'Model Town, Lahore', TrackStage.completed,
          price: 1800,
          other: worker ? 'Sara Ahmed' : 'Ahmed Khan',
          completed: DateTime(2026, 10, 12, 12, 40)),
    ]) {
      _jobs[j.id] = j;
    }
    final today = DateTime.now();
    _notifications = [
      AppNotification(
          id: 'n1',
          kind: NoticeKind.proposal,
          type: 'bid_received',
          title: 'New proposal received',
          body: 'Bilal Ahmed sent an offer for "Kitchen Sink Leak Repair".',
          at: DateTime(today.year, today.month, today.day, 10, 42),
          read: false),
      AppNotification(
          id: 'n2',
          kind: NoticeKind.completion,
          type: 'job_completed',
          title: 'Job completed',
          body: 'The customer confirmed "Switch & Socket Repair" is complete.',
          at: DateTime(2026, 10, 12, 12, 40),
          read: true),
    ];
    _conversations = [
      Conversation(
          id: 'c-sink',
          jobId: 'job-sink',
          jobTitle: 'Kitchen Sink Leak Repair',
          jobStatus: 'active',
          counterpartId: 'worker-1',
          counterpartName: worker ? 'Ayesha Khan' : 'Bilal Ahmed',
          counterpartRole: worker ? 'Customer' : 'Worker',
          lastMessage: "You're welcome. I'll see you tomorrow.",
          lastMessageAt: DateTime(2026, 10, 15, 10, 42),
          unread: 1),
      Conversation(
          id: 'c-fan',
          jobId: 'job-fan',
          jobTitle: 'Bedroom Fan Installation',
          jobStatus: 'active',
          counterpartId: 'worker-2',
          counterpartName: worker ? 'Sara Ahmed' : 'Ahmed Khan',
          counterpartRole: worker ? 'Customer' : 'Worker',
          lastMessage: "I've started checking the wiring.",
          lastMessageAt: DateTime(2026, 10, 15, 9, 15),
          unread: 0),
    ];
    _messages['c-sink'] = [
      ChatMessage('c1', false, "Hello, I've reviewed the sink repair details.",
          DateTime(2026, 10, 15, 10, 32)),
      ChatMessage('c2', true, 'Can you come tomorrow morning?',
          DateTime(2026, 10, 15, 10, 35)),
      ChatMessage('c3', false, "Yes, I'll arrive at 10 AM.",
          DateTime(2026, 10, 15, 10, 38)),
    ];
  }
}
