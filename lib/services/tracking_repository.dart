import 'dart:async';
import '../models/proposal.dart';
import '../models/service_job.dart';
import '../models/tracking.dart';
import 'auth_service.dart';
import 'bid_service.dart';
import 'job_service.dart';
import 'message_service.dart';
import 'notification_service.dart';
import 'realtime_service.dart';

/// Module 5 data from the central Express API. MongoDB (through the API) is
/// the source of truth; socket events only trigger a refetch.
class ApiJobTrackingRepository extends JobTrackingRepository {
  static ApiJobTrackingRepository? _current;

  /// One repository per signed-in account; switching accounts starts fresh.
  static ApiJobTrackingRepository forCurrentUser() {
    final id = AuthService.instance.user?['_id']?.toString() ?? '';
    final existing = _current;
    if (existing != null && existing.userId == id) return existing;
    existing?.dispose();
    return _current = ApiJobTrackingRepository(userId: id);
  }

  final String userId;
  final JobService _jobsApi;
  final BidService _bidsApi;
  final MessageService _messagesApi;
  final NotificationService _notesApi;
  final RealtimeService? _realtime;
  StreamSubscription<RealtimeEvent>? _subscription;

  ApiJobTrackingRepository(
      {required this.userId,
      JobService? jobs,
      BidService? bids,
      MessageService? messages,
      NotificationService? notifications,
      RealtimeService? realtime,
      bool live = true,
      bool? worker})
      : _jobsApi = jobs ?? JobService(),
        _bidsApi = bids ?? BidService(),
        _messagesApi = messages ?? MessageService(),
        _notesApi = notifications ?? NotificationService(),
        _realtime = live ? (realtime ?? RealtimeService.instance) : null,
        _worker = worker ?? AuthService.instance.user?['role'] == 'worker' {
    final realtime = _realtime;
    if (realtime != null) {
      realtime.connect();
      _subscription = realtime.events.listen(_onEvent);
    }
  }

  final bool _worker;
  bool _loading = false;
  bool _loadedOnce = false;
  Object? _error;
  final Map<String, TrackedJob> _jobs = {};
  List<AppNotification> _notifications = [];
  List<Conversation> _conversations = [];
  final Map<String, List<ChatMessage>> _messages = {};
  final Set<String> _messagesLoading = {};
  final Map<String, Object> _messagesErrors = {};
  final Map<String, num> _workerOffers = {};
  int _localSeq = 0;
  bool _disposed = false;

  @override
  bool get loading => _loading || !_loadedOnce;
  @override
  Object? get error => _error;
  @override
  List<TrackedJob> get jobs => _jobs.values.toList()
    ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
  @override
  TrackedJob? job(String id) => _jobs[id];
  @override
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  @override
  List<Conversation> get conversations => List.unmodifiable(_conversations);
  @override
  Conversation? conversation(String id) =>
      _conversations.where((c) => c.id == id).firstOrNull;
  @override
  List<ChatMessage> messages(String conversationId) =>
      List.unmodifiable(_messages[conversationId] ?? const []);
  @override
  bool messagesLoading(String conversationId) =>
      _messagesLoading.contains(conversationId);
  @override
  Object? messagesError(String conversationId) =>
      _messagesErrors[conversationId];

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }

  // ─── Mapping ─────────────────────────────────────────────────────────────
  TrackedJob _fromJob(ServiceJob job, {num? offer}) {
    final worker = job.assignedWorker;
    final accepted = job.acceptedBid;
    final rating = (worker?['rating'] as num?) ?? 0;
    final done = (worker?['completedJobs'] as num?)?.toInt() ?? 0;
    final summary = [
      job.text('category'),
      if (rating > 0) '${rating.toStringAsFixed(1)} rating',
      if (done > 0) '$done jobs completed',
    ].where((s) => s.isNotEmpty).join(' · ');
    final status = job.status;
    return TrackedJob(
        id: job.id,
        title: job.text('title'),
        category: job.text('category'),
        location: job.locationLabel,
        description: job.text('description'),
        budget: job.text('budgetRange'),
        schedule: job.text('urgency'),
        customerId: job.customer?['_id']?.toString() ??
            job.data['customer']?.toString() ??
            '',
        customerName: job.customerName,
        workerId: worker?['_id']?.toString() ??
            (job.data['assignedWorker'] is String
                ? job.data['assignedWorker'] as String
                : ''),
        workerName: job.workerName,
        workerSummary: summary,
        agreedPrice: (accepted?['amount'] as num?) ?? offer,
        stage: stageFromStatus(status),
        postedAt: job.createdAt ?? DateTime.now(),
        assignedAt: DateTime.tryParse(accepted?['updatedAt']?.toString() ?? ''),
        completedAt: status == 'completed'
            ? DateTime.tryParse(job.text('updatedAt'))
            : null);
  }

  static NoticeKind _kind(String type) => switch (type) {
        'bid_received' || 'bid_not_selected' => NoticeKind.proposal,
        'job_completed' => NoticeKind.completion,
        'worker_verification' => NoticeKind.account,
        'message' => NoticeKind.message,
        _ => NoticeKind.jobUpdate,
      };

  AppNotification _notice(Map<String, dynamic> n) => AppNotification(
      id: n['_id']?.toString() ?? '',
      type: n['type']?.toString() ?? '',
      kind: _kind(n['type']?.toString() ?? ''),
      title: n['title']?.toString() ?? 'Update',
      body: n['message']?.toString() ?? '',
      at: DateTime.tryParse(n['createdAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      read: n['read'] == true);

  Conversation _conversation(Map<String, dynamic> c) {
    final participants = (c['participants'] as List? ?? const [])
        .whereType<Map>()
        .map((p) => Map<String, dynamic>.from(p))
        .toList();
    final other =
        participants.where((p) => p['_id']?.toString() != userId).firstOrNull ??
            const {};
    final job = c['job'] is Map ? Map<String, dynamic>.from(c['job']) : null;
    return Conversation(
        id: c['_id']?.toString() ?? '',
        jobId: job?['_id']?.toString() ?? c['job']?.toString() ?? '',
        jobTitle: job?['title']?.toString() ?? '',
        jobStatus: job?['status']?.toString() ?? '',
        counterpartId: other['_id']?.toString() ?? '',
        counterpartName: other['name']?.toString() ?? 'Serviqo user',
        counterpartRole: other['role'] == 'worker' ? 'Worker' : 'Customer',
        lastMessage: c['lastMessage']?.toString() ?? '',
        lastMessageAt:
            DateTime.tryParse(c['lastMessageAt']?.toString() ?? '')?.toLocal(),
        unread: (c['unreadCount'] as num?)?.toInt() ?? 0);
  }

  ChatMessage _message(Map<String, dynamic> m) {
    final sender = m['sender'];
    final senderId =
        sender is Map ? sender['_id']?.toString() : sender?.toString();
    return ChatMessage(
        m['_id']?.toString() ?? '',
        senderId == userId,
        m['text']?.toString() ?? '',
        DateTime.tryParse(m['createdAt']?.toString() ?? '')?.toLocal() ??
            DateTime.now(),
        read: m['isRead'] == true);
  }

  // ─── Loading ─────────────────────────────────────────────────────────────
  Future<List<TrackedJob>> _loadJobs() async {
    if (_worker) {
      final accepted =
          (await _bidsApi.mine()).where((b) => b.status == 'accepted').toList();
      for (final Proposal bid in accepted) {
        _workerOffers[bid.jobId] = bid.amount;
      }
      // Details include the customer's name (the bid list only has an id).
      return Future.wait(accepted.map((bid) async =>
          _fromJob(await _jobsApi.detail(bid.jobId), offer: bid.amount)));
    }
    final pages = await Future.wait([
      _jobsApi.list(status: 'active', limit: 50),
      _jobsApi.list(status: 'completed', limit: 50),
    ]);
    return [for (final page in pages) ...page.jobs.map(_fromJob)];
  }

  @override
  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    _notify();
    try {
      final results = await Future.wait<Object>([
        _loadJobs(),
        _notesApi.list(),
        _messagesApi.conversations(),
      ]);
      final loaded = results[0] as List<TrackedJob>;
      // Keep richer detail already fetched for jobs that did not change.
      final previous = Map.of(_jobs);
      _jobs
        ..clear()
        ..addEntries(loaded.map((j) {
          final old = previous[j.id];
          final keep = old != null &&
              old.stage == j.stage &&
              old.agreedPrice != null &&
              j.agreedPrice == null;
          return MapEntry(j.id, keep ? old : j);
        }));
      _notifications =
          (results[1] as List<Map<String, dynamic>>).map(_notice).toList();
      _conversations = (results[2] as List<Map<String, dynamic>>)
          .map(_conversation)
          .toList();
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      _loadedOnce = true;
      _notify();
    }
  }

  @override
  Future<TrackedJob?> loadJob(String id) async {
    final detail = await _jobsApi.detail(id);
    final tracked = _fromJob(detail, offer: _workerOffers[id]);
    _jobs[id] = tracked;
    _notify();
    return tracked;
  }

  @override
  Future<void> loadMessages(String conversationId) async {
    if (_messagesLoading.contains(conversationId)) return;
    _messagesLoading.add(conversationId);
    _messagesErrors.remove(conversationId);
    _notify();
    try {
      final list = await _messagesApi.messages(conversationId);
      final pending = (_messages[conversationId] ?? const <ChatMessage>[])
          .where((m) => m.state != MessageState.sent);
      _messages[conversationId] = [...list.map(_message), ...pending];
      _conversations = [
        for (final c in _conversations)
          c.id == conversationId ? _withUnread(c, 0) : c
      ];
    } catch (e) {
      _messagesErrors[conversationId] = e;
    } finally {
      _messagesLoading.remove(conversationId);
      _notify();
    }
  }

  Conversation _withUnread(Conversation c, int unread,
          {String? last, DateTime? at}) =>
      Conversation(
          id: c.id,
          jobId: c.jobId,
          jobTitle: c.jobTitle,
          jobStatus: c.jobStatus,
          counterpartId: c.counterpartId,
          counterpartName: c.counterpartName,
          counterpartRole: c.counterpartRole,
          lastMessage: last ?? c.lastMessage,
          lastMessageAt: at ?? c.lastMessageAt,
          unread: unread);

  // ─── Actions ─────────────────────────────────────────────────────────────
  @override
  Future<String> openJobConversation(String jobId) async {
    final job = _jobs[jobId] ?? await loadJob(jobId);
    if (job == null) throw RepoActionException('Job not found.');
    final other = _worker ? job.customerId : job.workerId;
    if (other.isEmpty) {
      throw RepoActionException(_worker
          ? 'The customer for this job is unavailable.'
          : 'A worker has not been assigned to this job yet.');
    }
    final opened = _conversation(
        await _messagesApi.open(participantId: other, jobId: jobId));
    _conversations = [
      opened,
      ..._conversations.where((c) => c.id != opened.id),
    ];
    _notify();
    return opened.id;
  }

  @override
  Future<void> confirmCompletion(String jobId) async {
    final job = _jobs[jobId];
    if (job != null && job.stage != TrackStage.inProgress) {
      throw RepoActionException('Only active jobs can be marked complete.');
    }
    await _jobsApi.complete(jobId);
    await loadJob(jobId);
  }

  @override
  Future<void> sendMessage(String conversationId, String text) async {
    final value = text.trim();
    if (value.isEmpty) return;
    final local = ChatMessage(
        'local-${_localSeq++}', true, value, DateTime.now(),
        state: MessageState.sending);
    _messages[conversationId] = [...?_messages[conversationId], local];
    _notify();
    await _deliver(conversationId, local);
  }

  @override
  Future<void> retryMessage(String conversationId, String messageId) async {
    final local = _messages[conversationId]
        ?.where((m) => m.id == messageId && m.state == MessageState.failed)
        .firstOrNull;
    if (local == null) return;
    _replace(
        conversationId, messageId, local.copyWith(state: MessageState.sending));
    await _deliver(conversationId, local);
  }

  Future<void> _deliver(String conversationId, ChatMessage local) async {
    try {
      final saved =
          _message(await _messagesApi.send(conversationId, local.text));
      // The socket echo may have added it already.
      final list = _messages[conversationId] ?? [];
      if (list.any((m) => m.id == saved.id)) {
        _messages[conversationId] =
            list.where((m) => m.id != local.id).toList();
      } else {
        _replace(conversationId, local.id, saved);
      }
      _conversations = [
        for (final c in _conversations)
          c.id == conversationId
              ? _withUnread(c, c.unread, last: saved.text, at: saved.at)
              : c
      ];
    } catch (_) {
      _replace(
          conversationId, local.id, local.copyWith(state: MessageState.failed));
    }
    _notify();
  }

  void _replace(String conversationId, String id, ChatMessage message) {
    _messages[conversationId] = [
      for (final m in _messages[conversationId] ?? const <ChatMessage>[])
        m.id == id ? message : m
    ];
    _notify();
  }

  @override
  Future<void> markAllRead() async {
    await _notesApi.markAllRead();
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
    _notify();
  }

  // ─── Live updates ────────────────────────────────────────────────────────
  void _onEvent(RealtimeEvent event) {
    final data =
        event.data is Map ? Map<String, dynamic>.from(event.data) : null;
    switch (event.name) {
      case 'message:created':
      case 'message:sent':
        final conversationId = data?['conversationId']?.toString();
        final raw = data?['message'];
        if (conversationId == null || raw is! Map) return;
        final message = _message(Map<String, dynamic>.from(raw));
        final list = _messages[conversationId];
        if (list != null && !list.any((m) => m.id == message.id)) {
          _messages[conversationId] = [...list, message];
        }
        final known = conversation(conversationId);
        if (known == null) {
          unawaited(refresh());
        } else {
          _conversations = [
            _withUnread(
                known,
                event.name == 'message:created' && list == null
                    ? known.unread + 1
                    : known.unread,
                last: message.text,
                at: message.at),
            ..._conversations.where((c) => c.id != conversationId),
          ];
        }
        _notify();
      case 'notification:created':
        if (data == null) return;
        final notice = _notice(data);
        if (_notifications.any((n) => n.id == notice.id)) return;
        _notifications = [notice, ..._notifications];
        _notify();
      case 'job:status':
      case 'bid:decision':
      case 'bid:created':
      case 'reconnect':
        unawaited(refresh());
    }
  }
}
