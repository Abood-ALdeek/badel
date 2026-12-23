import 'dart:math' as math;
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'item_screen.dart';
import 'user_screen.dart';
import '../widgets/layout.dart';

/// Private live chat about one item.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversation});

  final Conversation conversation;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  late final Repository _repo;
  late final Stream<List<Message>> _stream;
  StreamSubscription<List<Message>>? _sub;
  List<Message>? _messages;
  bool _sending = false;
  bool _started = false;

  Conversation get c => widget.conversation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _repo = context.repo;
    _stream = _repo.messages(c.id);
    _sub = _stream.listen((m) {
      if (!mounted) return;
      setState(() => _messages = m);
      final me = _repo.me?.id;
      if (m.any((x) => x.senderId != me && x.readAt == null)) _repo.markRead(c.id).catchError((_) {});
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final body = (preset ?? _text.text).trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    if (preset == null) _text.clear();
    try {
      await _repo.send(c.id, body);
    } on AppException catch (e) {
      if (mounted) {
        if (preset == null) _text.text = body;
        showSnack(context, S.of(context).error(e.code));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleBlock(Profile other) async {
    final s = S.of(context);
    final blocked = _repo.isBlocked(other.id);
    if (!blocked) {
      final ok = await confirmDialog(
        context,
        title: s.blockTitle(other.name),
        body: s.blockBody,
        confirm: s.block,
        danger: true,
      );
      if (!ok) return;
    }
    try {
      await _repo.setBlocked(other.id, !blocked);
      if (!mounted) return;
      setState(() {});
      showSnack(context, blocked ? s.unblockedDone : s.blockedDone, icon: Icons.block_rounded);
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final other = c.other;
    final me = _repo.me?.id;
    final messages = _messages;
    return Scaffold(
      backgroundColor: const Color(0xFFF3F1FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        centerTitle: false,
        titleSpacing: 0,
        title: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: other == null
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => UserScreen(userId: other.id, initial: other),
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              children: [
                Avatar(profile: other, size: 40),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    other?.name.isNotEmpty == true ? other!.name : s.deletedUser,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (other != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              onSelected: (_) => _toggleBlock(other),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(
                        _repo.isBlocked(other.id) ? Icons.lock_open_rounded : Icons.block_rounded,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _repo.isBlocked(other.id) ? s.unblock : s.block,
                        style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
        bottom: c.item == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(66),
                child: _ItemStrip(item: c.item!),
              ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messages == null
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5))
                : messages.isEmpty
                ? _EmptyChat(onPick: _send)
                : MaxWidth(
                    width: 860,
                    child: _MessageList(messages: messages, me: me),
                  ),
          ),
          if (other != null && _repo.isBlocked(other.id))
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.paddingOf(context).bottom),
              child: Row(
                children: [
                  const Icon(Icons.block_rounded, color: AppColors.danger),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(s.youBlockedThem, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  TextButton(onPressed: () => _toggleBlock(other), child: Text(s.unblock)),
                ],
              ),
            )
          else
            _Composer(controller: _text, sending: _sending, onSend: _send),
        ],
      ),
    );
  }
}

class _ItemStrip extends StatelessWidget {
  const _ItemStrip({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () => Navigator.of(context).push(itemRoute(item)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(
                  dimension: 46,
                  child: ItemPhoto(source: item.cover, category: item.category, iconSize: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.swap_horiz_rounded, size: 15, color: AppColors.primary),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            item.wants,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (item.exchanged)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    s.exchanged,
                    style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                )
              else
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 30),
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
            child: const Icon(Icons.waving_hand_rounded, size: 46, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(s.startChat, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in s.quickReplies)
                ActionChip(
                  label: Text(q),
                  backgroundColor: Colors.white,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                  onPressed: () => onPick(q),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.messages, required this.me});

  final List<Message> messages;
  final String? me;

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    // Newest at the bottom: build the list reversed.
    final reversed = messages.reversed.toList();
    final lastMineIndex = reversed.indexWhere((m) => m.senderId == me);
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      itemCount: reversed.length,
      itemBuilder: (context, i) {
        final m = reversed[i];
        final mine = m.senderId == me;
        final older = i + 1 < reversed.length ? reversed[i + 1] : null;
        final newer = i > 0 ? reversed[i - 1] : null;
        final showDate = older == null || !_sameDay(older.createdAt, m.createdAt);
        final groupedWithNewer =
            newer != null && newer.senderId == m.senderId && _sameDay(newer.createdAt, m.createdAt);
        return Column(
          children: [
            if (showDate) _DateChip(date: m.createdAt),
            _BubbleEntrance(
              key: ValueKey(m.id),
              mine: mine,
              // Only brand-new messages pop in; older ones just appear.
              animate: DateTime.now().difference(m.createdAt).inSeconds < 4,
              child: _Bubble(
                message: m,
                mine: mine,
                tail: !groupedWithNewer,
                status: mine && i == lastMineIndex ? (m.readAt != null ? s.seen : s.sent) : null,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    final label = diff == 0 ? s.today : (diff == 1 ? s.yesterday : s.shortDate(date));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _BubbleEntrance extends StatelessWidget {
  const _BubbleEntrance({super.key, required this.mine, required this.animate, required this.child});

  final bool mine;
  final bool animate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: 0.6 + 0.4 * t,
          alignment: mine
              ? AlignmentDirectional.bottomEnd.resolve(Directionality.of(context))
              : AlignmentDirectional.bottomStart.resolve(Directionality.of(context)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine, required this.tail, this.status});

  final Message message;
  final bool mine;
  final bool tail;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    const r = Radius.circular(20);
    const small = Radius.circular(6);
    // "Start" is the right side in Arabic, so corners use directional radii.
    final radius = BorderRadiusDirectional.only(
      topStart: r,
      topEnd: r,
      bottomStart: mine || !tail ? r : small,
      bottomEnd: mine && tail ? small : r,
    );
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Padding(
        padding: EdgeInsets.only(bottom: tail ? 8 : 3),
        child: Column(
          crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: math.min(520, MediaQuery.sizeOf(context).width * 0.76)),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
                decoration: BoxDecoration(
                  gradient: mine ? AppColors.actionGradient : null,
                  color: mine ? null : Colors.white,
                  borderRadius: radius,
                  boxShadow: mine ? null : softShadow(AppColors.primaryDark, 0.4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.body,
                      style: TextStyle(
                        color: mine ? Colors.white : AppColors.ink,
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.clock(message.createdAt),
                      style: TextStyle(
                        fontSize: 10.5,
                        color: mine ? Colors.white.withValues(alpha: 0.75) : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (status != null)
              Padding(
                padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      message.readAt != null ? Icons.done_all_rounded : Icons.done_rounded,
                      size: 14,
                      color: message.readAt != null ? AppColors.primary : AppColors.muted,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      status!,
                      style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.sending, required this.onSend});

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final side = sidePad(context, max: 836, min: 12);
    return Container(
      padding: EdgeInsets.fromLTRB(side, 10, side, 10 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: s.typeMessage,
                counterText: '',
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final ready = controller.text.trim().isNotEmpty && !sending;
              return AnimatedScale(
                scale: ready ? 1 : 0.9,
                duration: const Duration(milliseconds: 150),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: ready ? AppColors.actionGradient : null,
                    color: ready ? null : AppColors.line,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: ready ? onSend : null,
                    icon: Transform.flip(
                      flipX: Directionality.of(context) == TextDirection.rtl,
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
