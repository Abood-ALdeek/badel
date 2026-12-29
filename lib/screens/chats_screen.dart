import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';
import '../widgets/layout.dart';
import '../widgets/how_it_works.dart';
import '../widgets/fillers.dart';

/// List of the person's chats, newest first.
class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  List<Conversation>? _chats;
  String? _error;
  Repository? _repo;
  int _seenUnread = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    _repo = context.repo..addListener(_onRepo);
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _repo?.removeListener(_onRepo);
    super.dispose();
  }

  // New messages change the unread count; reload the list then.
  void _onRepo() {
    if (_repo!.unreadTotal != _seenUnread) _load();
  }

  Future<void> _load() async {
    final repo = _repo!;
    _seenUnread = repo.unreadTotal;
    try {
      final chats = await repo.conversations();
      if (mounted) {
        setState(() {
          _chats = chats;
          _error = null;
        });
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.code);
    }
  }

  /// The chat shown beside the list on computers.
  Conversation? _picked;

  Future<void> _open(Conversation c) async {
    if (isWide(context)) {
      setState(() => _picked = c);
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChatScreen(conversation: c)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final chats = _chats;
    final list = _list(s, chats);
    if (!isWide(context) || (chats?.isEmpty ?? true)) return list;
    final picked = _picked;
    return Row(
      children: [
        SizedBox(width: MediaQuery.sizeOf(context).width < 1200 ? 300 : 380, child: list),
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(0, 20, 20, 20),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: softShadow(AppColors.primaryDark, 0.8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: picked == null
                    ? ColoredBox(
                        color: Colors.white,
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
                            child: Column(
                              children: [
                                EmptyState(icon: Icons.forum_rounded, title: s.pickChat, body: s.pickChatBody),
                                const SizedBox(height: 14),
                                const HowItWorks(across: true),
                              ],
                            ),
                          ),
                        ),
                      )
                    // The chat lays itself out for this pane, not the window.
                    : LayoutBuilder(
                        builder: (context, box) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(size: box.biggest),
                          child: ChatScreen(key: ValueKey(picked.id), conversation: picked),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _list(S s, List<Conversation>? chats) {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: AppColors.actionGradient,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.forum_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Text(s.chatsTitle, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ),
          if (_error != null && chats == null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: s.error(_error!),
                  body: '',
                  action: s.retry,
                  onAction: _load,
                  color: AppColors.danger,
                ),
              ),
            )
          else if (chats == null)
            SliverList.separated(
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, _) =>
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Shimmer(height: 84, radius: 22)),
            )
          else if (chats.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, isWide(context) ? 50 : 10, 20, 0),
                child: Column(
                  children: [
                    EmptyState(icon: Icons.chat_bubble_outline_rounded, title: s.chatsEmpty, body: s.chatsEmptyBody),
                    const SizedBox(height: 20),
                    isWide(context)
                        ? const MaxWidth(width: 900, child: HowItWorks(across: true))
                        : const SectionCard(padding: EdgeInsets.all(20), child: HowItWorks()),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.separated(
                itemCount: chats.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => AppearIn(
                  index: i,
                  child: _ChatTile(
                    chat: chats[i],
                    selected: isWide(context) && chats[i].id == _picked?.id,
                    onTap: () => _open(chats[i]),
                  ),
                ),
              ),
            ),
          // Phones: something useful under a short list.
          if (!isWide(context) && chats != null && chats.isNotEmpty && chats.length < 4)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  children: [
                    SectionCard(padding: EdgeInsets.all(20), child: HowItWorks()),
                    SizedBox(height: 14),
                    SafetyCard(),
                  ],
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.chat, required this.onTap, this.selected = false});

  final bool selected;

  final Conversation chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final unread = chat.unread > 0;
    final item = chat.item;
    return Container(
      decoration: BoxDecoration(
        color: selected ? AppColors.mint : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: selected ? Border.all(color: AppColors.primaryLight, width: 1.5) : null,
        boxShadow: softShadow(AppColors.primaryDark, 0.5),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(
                  width: 60,
                  height: 60,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Avatar(profile: chat.other, size: 56),
                      if (item != null)
                        PositionedDirectional(
                          end: -4,
                          bottom: -4,
                          child: Container(
                            width: 30,
                            height: 30,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: ItemPhoto(source: item.cover, category: item.category, iconSize: 14),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.other?.name.isNotEmpty == true ? chat.other!.name : s.deletedUser,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                            ),
                          ),
                          Text(
                            s.timeAgo(chat.lastAt),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: unread ? AppColors.primary : AppColors.muted,
                              fontWeight: unread ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (item != null)
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.lastMessage.isEmpty ? s.startChat : chat.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: unread ? AppColors.ink : AppColors.muted,
                                fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (unread)
                            Container(
                              margin: const EdgeInsetsDirectional.only(start: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.coral,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${chat.unread}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
