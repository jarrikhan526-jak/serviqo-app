import 'package:flutter/material.dart';
import '../../models/tracking.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_nav.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import 'tracking_widgets.dart';

bool get _isWorker => AuthService.instance.user?['role'] == 'worker';

// ─── 06 Notifications ───────────────────────────────────────────────────────
class NotificationsScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  final bool? worker;
  const NotificationsScreen({super.key, this.repository, this.worker});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final repo = trackingFor(widget.repository);
  String _filter = 'all';
  bool _marking = false;
  bool get _worker => widget.worker ?? _isWorker;

  @override
  void initState() {
    super.initState();
    repo.refresh();
  }

  bool _matches(AppNotification n) => switch (_filter) {
        'unread' => !n.read,
        'jobs' => n.kind != NoticeKind.message && n.kind != NoticeKind.account,
        'account' => n.kind == NoticeKind.account,
        _ => true,
      };

  /// Notifications carry a type but no job reference, so they open the
  /// screen where that kind of update is managed.
  void _open(AppNotification n) {
    final route = switch (n.type) {
      'bid_received' => AppRoutes.jobs,
      'bid_accepted' ||
      'job_completed' =>
        _worker ? AppRoutes.assignedJobs : AppRoutes.activeJobs,
      'bid_not_selected' => AppRoutes.myProposals,
      'worker_verification' => AppRoutes.home,
      _ => null,
    };
    if (route != null) Navigator.of(context).pushNamed(route);
  }

  Future<void> _markAll() async {
    setState(() => _marking = true);
    try {
      await repo.markAllRead();
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  IconData _icon(NoticeKind kind) => switch (kind) {
        NoticeKind.message => Icons.chat_bubble_outline_rounded,
        NoticeKind.proposal => Icons.description_outlined,
        NoticeKind.completion => Icons.task_alt_rounded,
        NoticeKind.account => Icons.verified_user_outlined,
        NoticeKind.jobUpdate => Icons.assignment_outlined,
      };

  Widget _card(AppNotification n) => SqCard(
      onTap: () => _open(n),
      color: n.read ? AppColors.surface : AppColors.cyan50,
      borderColor:
          n.read ? AppColors.border : AppColors.cyan500.withValues(alpha: .45),
      padding: const EdgeInsets.all(16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SqIconBox(icon: _icon(n.kind), size: 56, teal: !n.read),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(n.title, style: SqText.cardTitle.copyWith(fontSize: 16.5)),
          const SizedBox(height: 4),
          Text(n.body, style: SqText.meta),
          const SizedBox(height: 6),
          Text(compactStamp(n.at), style: SqText.caption),
        ])),
        if (!n.read)
          Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(left: 8, top: 4),
              decoration: const BoxDecoration(
                  color: AppColors.cyan500, shape: BoxShape.circle)),
      ]));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final all = repo.notifications;
        final shown = all.where(_matches).toList();
        final now = DateTime.now();
        bool isToday(DateTime d) =>
            d.year == now.year && d.month == now.month && d.day == now.day;
        final today = shown.where((n) => isToday(n.at)).toList();
        final earlier = shown.where((n) => !isToday(n.at)).toList();
        return MobilePage(
            title: 'Notifications',
            trailing: SqTextAction(
                label: 'Mark all read',
                onTap: !_marking && all.any((n) => !n.read) ? _markAll : null),
            bottomNav: _worker
                ? null
                : const AppBottomNav(current: NavTab.home, role: 'customer'),
            child: PageBody(onRefresh: repo.refresh, children: [
              SqPageHeading(
                  title: 'Notifications',
                  subtitle: _worker
                      ? 'Stay updated on your proposals and assigned jobs.'
                      : 'Stay updated on your service requests.'),
              const SizedBox(height: 16),
              SqFilterChips<String>(
                  options: const {
                    'all': 'All',
                    'unread': 'Unread',
                    'jobs': 'Job Updates',
                    'account': 'Account'
                  },
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v)),
              const SizedBox(height: 18),
              TrackingStateView(
                  repo: repo,
                  empty: shown.isEmpty,
                  emptyState: SqEmptyState(
                      art: SqArtKind.bell,
                      title: _filter == 'unread'
                          ? "You're all caught up"
                          : 'No notifications',
                      message: 'Updates about your jobs will appear here.'),
                  children: [
                    if (today.isNotEmpty) ...[
                      const SqSectionHeader(title: 'Today'),
                      for (final n in today) _card(n),
                      const SizedBox(height: 10),
                    ],
                    if (earlier.isNotEmpty) ...[
                      const SqSectionHeader(title: 'Earlier'),
                      for (final n in earlier) _card(n),
                    ],
                  ]),
            ]));
      });
}

// ─── 07 Messages Inbox ──────────────────────────────────────────────────────
class MessagesInboxScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  final bool? worker;
  const MessagesInboxScreen({super.key, this.repository, this.worker});
  @override
  State<MessagesInboxScreen> createState() => _MessagesInboxScreenState();
}

class _MessagesInboxScreenState extends State<MessagesInboxScreen> {
  late final repo = trackingFor(widget.repository);
  final _search = TextEditingController();
  String _filter = 'all';
  bool get _worker => widget.worker ?? _isWorker;

  @override
  void initState() {
    super.initState();
    repo.refresh();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _card(Conversation c) {
    final unread = c.unread > 0;
    return SqCard(
        onTap: () => Navigator.of(context)
            .pushNamed(AppRoutes.conversation, arguments: c.id),
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SqAvatar(name: c.counterpartName, size: 64),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: Text(c.counterpartName,
                          style: SqText.cardTitle.copyWith(fontSize: 17))),
                  const SizedBox(width: 8),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    if (c.lastMessageAt != null)
                      Text(compactStamp(c.lastMessageAt!),
                          style: SqText.caption),
                    if (unread)
                      Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                              color: AppColors.cyan500,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text('${c.unread}',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy900))),
                  ]),
                ]),
                const SizedBox(height: 4),
                Text(c.counterpartRole, style: SqText.meta),
                if (c.jobTitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SqMetaLine(icon: Icons.assignment_outlined, text: c.jobTitle),
                ],
                if (c.lastMessage.isNotEmpty)
                  Text(c.lastMessage,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15,
                          height: 1.35,
                          fontWeight:
                              unread ? FontWeight.w700 : FontWeight.w400,
                          color: unread
                              ? AppColors.navy900
                              : AppColors.textSecondary)),
              ])),
        ]));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final query = _search.text.trim().toLowerCase();
        final shown = repo.conversations.where((c) {
          final passes = switch (_filter) {
            'unread' => c.unread > 0,
            'active' => c.jobStatus == 'active',
            _ => true,
          };
          return passes &&
              (query.isEmpty ||
                  c.counterpartName.toLowerCase().contains(query) ||
                  c.jobTitle.toLowerCase().contains(query) ||
                  c.lastMessage.toLowerCase().contains(query));
        }).toList();
        return MobilePage(
            title: 'Messages',
            showBack: Navigator.of(context).canPop() && _worker,
            trailing: SqIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                dot: repo.notifications.any((n) => !n.read),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.notifications)),
            bottomNav: _worker
                ? null
                : const AppBottomNav(
                    current: NavTab.messages, role: 'customer'),
            child: PageBody(onRefresh: repo.refresh, children: [
              SqPageHeading(
                  title: 'Messages',
                  subtitle: _worker
                      ? 'Stay connected with your customers.'
                      : 'Stay connected with your professionals.'),
              const SizedBox(height: 16),
              TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      hintText: 'Search conversations',
                      prefixIcon: Icon(Icons.search_rounded))),
              const SizedBox(height: 14),
              SqFilterChips<String>(
                  options: const {
                    'all': 'All',
                    'unread': 'Unread',
                    'active': 'Active Jobs'
                  },
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v)),
              const SizedBox(height: 18),
              TrackingStateView(
                  repo: repo,
                  empty: shown.isEmpty,
                  emptyState: SqEmptyState(
                      art: SqArtKind.conversation,
                      title: 'No conversations',
                      message: _worker
                          ? 'Conversations with your customers appear here.'
                          : 'Conversations with your professionals appear here.'),
                  children: [for (final c in shown) _card(c)]),
            ]));
      });
}

// ─── 08 Job Conversation ────────────────────────────────────────────────────
class ConversationScreen extends StatefulWidget {
  final JobTrackingRepository? repository;
  final String? conversationId;
  final bool? worker;
  const ConversationScreen(
      {super.key, this.repository, this.conversationId, this.worker});
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  late final repo = trackingFor(widget.repository);
  final _input = TextEditingController();
  final _scroll = ScrollController();
  String? _id;
  int _seen = 0;
  bool get _worker => widget.worker ?? _isWorker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      _id = widget.conversationId ?? (args is String ? args : null);
      if (_id != null) {
        repo.loadMessages(_id!);
        if (repo.conversation(_id!) == null) repo.refresh();
      }
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut);
        }
      });

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _id == null) return;
    _input.clear();
    setState(() {});
    await repo.sendMessage(_id!, text);
  }

  void _openJob(Conversation c) {
    if (c.jobId.isEmpty) return;
    Navigator.of(context).pushNamed(
        _worker ? AppRoutes.assignedJobDetail : AppRoutes.trackJob,
        arguments: c.jobId);
  }

  Widget _header(Conversation? c) => Padding(
      padding: const EdgeInsets.fromLTRB(Sq.gutter, 10, Sq.gutter, 8),
      child: Row(children: [
        const SqBackButton(),
        const SizedBox(width: 12),
        SqAvatar(name: c?.counterpartName ?? '?', size: 44),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c?.counterpartName ?? 'Conversation',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SqText.cardTitle.copyWith(fontSize: 17)),
          if (c != null) Text(c.counterpartRole, style: SqText.caption),
        ])),
      ]));

  Widget _jobStrip(Conversation c) {
    final status = switch (c.jobStatus) {
      'active' => const SqStatusBadge(label: 'In Progress', tone: SqTone.blue),
      'completed' =>
        const SqStatusBadge(label: 'Completed', tone: SqTone.green),
      'open' => const SqStatusBadge(label: 'Open', tone: SqTone.teal),
      _ => null,
    };
    return Container(
        margin: const EdgeInsets.fromLTRB(Sq.gutter, 4, Sq.gutter, 0),
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
            color: const Color(0xFFF2F4FD),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border)),
        child: Row(children: [
          const SqIconBox(icon: Icons.assignment_outlined, size: 40),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(c.jobTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SqText.cardTitle.copyWith(fontSize: 14.5)),
                if (status != null) ...[const SizedBox(height: 4), status],
              ])),
          TextButton(
              onPressed: () => _openJob(c),
              child: const Text('View Job →',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy600))),
        ]));
  }

  Widget _composer() => Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border)),
      child: Row(children: [
        Expanded(
            child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _send(),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                    hintText: 'Type a message...',
                    filled: false,
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12)))),
        const SizedBox(width: 6),
        Semantics(
            button: true,
            label: 'Send message',
            child: Material(
                color: _input.text.trim().isEmpty
                    ? AppColors.cyan500.withValues(alpha: .45)
                    : AppColors.cyan500,
                shape: const CircleBorder(),
                child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _input.text.trim().isEmpty ? null : _send,
                    child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(Icons.send_rounded,
                            size: 21, color: AppColors.navy900))))),
      ]));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final id = _id;
        if (id == null) {
          return const MobilePage(
              title: 'Conversation',
              child: Center(
                  child: SqEmptyState(
                      art: SqArtKind.conversation,
                      title: 'Conversation not found',
                      message: 'Open a conversation from Messages.')));
        }
        final c = repo.conversation(id);
        final messages = repo.messages(id);
        final loading = repo.messagesLoading(id);
        final error = repo.messagesError(id);
        if (messages.length != _seen) {
          _seen = messages.length;
          _toBottom();
        }
        final items = <Widget>[];
        DateTime? day;
        for (final m in messages) {
          final d = DateTime(m.at.year, m.at.month, m.at.day);
          if (day != d) {
            day = d;
            items.add(DateDivider(label: formatDate(d)));
          }
          items.add(ChatBubble(
              message: m, onRetry: () => repo.retryMessage(id, m.id)));
        }
        Widget body;
        if (messages.isEmpty && loading) {
          body = const Center(child: CircularProgressIndicator());
        } else if (messages.isEmpty && error != null) {
          body = Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(error.toString(),
                        textAlign: TextAlign.center, style: SqText.body),
                    const SizedBox(height: 14),
                    SqPrimaryButton(
                        label: 'Try again',
                        onPressed: () => repo.loadMessages(id)),
                  ])));
        } else if (messages.isEmpty) {
          body = const Center(
              child: SingleChildScrollView(
                  padding: EdgeInsets.all(24),
                  child: SqEmptyState(
                      art: SqArtKind.conversation,
                      title: 'Start the conversation',
                      message: 'Send a message about this job.')));
        } else {
          body = RefreshIndicator(
              onRefresh: () => repo.loadMessages(id),
              child: ListView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding:
                      const EdgeInsets.fromLTRB(Sq.gutter, 4, Sq.gutter, 8),
                  children: items));
        }
        return MobilePage(
            title: c?.counterpartName ?? 'Conversation',
            showHeader: false,
            footer: _composer(),
            child: Column(children: [
              _header(c),
              if (c != null && c.jobTitle.isNotEmpty) _jobStrip(c),
              Expanded(child: body),
            ]));
      });
}
