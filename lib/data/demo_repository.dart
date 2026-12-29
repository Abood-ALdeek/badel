import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'repository.dart';

/// Sample data kept on the phone, used until the online backend (Supabase)
/// is set up in keys.json. Lets you try every screen right away.
///
/// With [prefs] everything (your account, login, items, saved items, chats)
/// is saved on the phone and survives closing the app; photos are saved as
/// files in [photoDir]. Without them (tests) it lives in memory only.
class DemoRepository extends Repository {
  DemoRepository({SharedPreferences? prefs, Directory? photoDir}) : _prefs = prefs, _photoDir = photoDir;

  static const _youId = 'me';
  static const _stateKey = 'demo_state_v1';
  static const _accountKey = 'demo_account_v1';
  static const _sessionKey = 'demo_signed_in';

  final SharedPreferences? _prefs;
  final Directory? _photoDir;

  /// The one demo account on this phone: email, password and profile.
  Map<String, dynamic>? _account;
  Profile? _me;
  final _profiles = <String, Profile>{};
  final _items = <Item>[];

  /// Adds people and their items (for screenshots and the showcase video).
  @visibleForTesting
  void debugSeed({required List<Profile> people, required List<Item> items}) {
    for (final p in people) {
      _profiles[p.id] = p;
    }
    _items.addAll(items);
    itemsChanged();
  }

  final _favorites = <String>{};
  final _conversations = <Conversation>[];
  final _messages = <String, List<Message>>{};
  final _streams = <String, StreamController<List<Message>>>{};
  int _ids = 100;
  bool _initialised = false;

  @override
  bool get isDemo => true;
  @override
  Profile? get me => _me;
  @override
  Set<String> get favoriteIds => _favorites;
  final _blocked = <String>{};
  @override
  Set<String> get blockedIds => _blocked;

  @override
  Future<void> setBlocked(String userId, bool blocked) async {
    blocked ? _blocked.add(userId) : _blocked.remove(userId);
    itemsChanged();
  }

  @override
  int get unreadTotal => _me == null ? 0 : _conversations.fold(0, (a, c) => a + c.unread);

  String _id() => 'd${_ids++}';
  Future<void> _wait([int ms = 350]) => Future.delayed(Duration(milliseconds: ms));

  @override
  Future<void> init() async {
    if (_initialised) return;
    _initialised = true;
    final prefs = _prefs;
    if (prefs != null) {
      try {
        final acc = prefs.getString(_accountKey);
        if (acc != null) _account = jsonDecode(acc) as Map<String, dynamic>;
        final raw = prefs.getString(_stateKey);
        if (raw != null) {
          _restore(jsonDecode(raw) as Map<String, dynamic>);
        }
        if (_account != null && (prefs.getBool(_sessionKey) ?? false)) {
          _me = Profile.fromJson(_account!['profile'] as Map<String, dynamic>);
        }
        // Save only after the login is loaded, or saving would log you out.
        if (raw != null) {
          _removeOldSamples();
          _save();
        }
        return;
      } catch (_) {
        // Broken saved data: start fresh.
        _items.clear();
        _favorites.clear();
        _conversations.clear();
        _messages.clear();
      }
    }
  }

  void _ensureInit() => _initialised = true;

  // Saving --------------------------------------------------------------------

  void _save() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setString(
      _stateKey,
      jsonEncode({
        'ids': _ids,
        'items': [for (final i in _items) i.toJson()],
        'favorites': _favorites.toList(),
        'conversations': [for (final c in _conversations) c.toJson()],
        'messages': {
          for (final e in _messages.entries) e.key: [for (final m in e.value) m.toJson()],
        },
      }),
    );
    if (_account != null) prefs.setString(_accountKey, jsonEncode(_account));
    prefs.setBool(_sessionKey, _me != null);
  }

  void _restore(Map<String, dynamic> j) {
    _ids = (j['ids'] as num?)?.toInt() ?? 100;
    _items.addAll([for (final i in (j['items'] as List)) Item.fromJson(i as Map<String, dynamic>)]);
    _favorites.addAll((j['favorites'] as List).cast<String>());
    _conversations.addAll([
      for (final c in (j['conversations'] as List)) Conversation.fromJson(c as Map<String, dynamic>),
    ]);
    (j['messages'] as Map<String, dynamic>).forEach((id, list) {
      _messages[id] = [for (final m in (list as List)) Message.fromJson(m as Map<String, dynamic>)];
    });
  }

  /// Keeps a picked photo: as a file on the phone, or in memory in tests.
  Future<String> _storePhoto(NewPhoto p) async {
    final dir = _photoDir;
    if (dir == null) return MemoryPhotos.put(p.bytes);
    final folder = Directory('${dir.path}${Platform.pathSeparator}demo_photos');
    await folder.create(recursive: true);
    final file = File('${folder.path}${Platform.pathSeparator}${DateTime.now().microsecondsSinceEpoch}.${p.extension}');
    await file.writeAsBytes(p.bytes, flush: true);
    return 'file:${file.path}';
  }

  void _deletePhotos(Iterable<String> sources) {
    for (final s in sources) {
      if (s.startsWith('file:')) {
        try {
          File(s.substring(5)).deleteSync();
        } catch (_) {}
      }
    }
  }

  // Sample data -----------------------------------------------------------------

  /// Ids of the sample people and posts older versions added; they are
  /// removed from phones that still have them saved.
  static const _oldSampleOwners = {'sara', 'omar', 'lina', 'yousef'};

  /// Takes out the sample posts and chat that older versions created.
  void _removeOldSamples() {
    _items.removeWhere((i) => _oldSampleOwners.contains(i.ownerId));
    final gone = _conversations
        .where((c) => _oldSampleOwners.contains(c.ownerId) || _oldSampleOwners.contains(c.requesterId))
        .map((c) => c.id)
        .toSet();
    _conversations.removeWhere((c) => gone.contains(c.id));
    for (final id in gone) {
      _messages.remove(id);
    }
    _favorites.removeWhere((id) => !_items.any((i) => i.id == id));
  }

  Item _withOwner(Item i) => i.copyWith(owner: i.ownerId == _youId ? _me : _profiles[i.ownerId]);

  Profile _requireMe() => _me ?? (throw const AppException('not_signed_in'));

  void _setMe(Profile p) {
    _me = p;
    if (_account != null) _account!['profile'] = p.toJson();
    _save();
    notifyListeners();
  }

  // Account -----------------------------------------------------------------

  static String _normal(String email) => email.trim().toLowerCase();

  @override
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    required String city,
  }) async {
    _ensureInit();
    await _wait(700);
    if (password.length < 6) throw const AppException('weak_password');
    if (_account != null && _account!['email'] == _normal(email)) throw const AppException('email_taken');
    // A new account on this phone replaces the old demo account.
    if (_account != null) _clearMyData();
    final profile = Profile(id: _youId, name: name.trim(), city: city, country: country, createdAt: DateTime.now());
    _account = {'email': _normal(email), 'password': password, 'profile': profile.toJson()};
    _setMe(profile);
    return false;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _ensureInit();
    await _wait(700);
    final acc = _account;
    if (acc == null || acc['email'] != _normal(email) || acc['password'] != password) {
      throw const AppException('invalid_login');
    }
    _setMe(Profile.fromJson(acc['profile'] as Map<String, dynamic>));
  }

  @override
  Future<void> verifySignupCode({required String email, required String code}) => _wait(400);

  @override
  Future<void> resendSignupCode(String email) => _wait(400);

  @override
  Future<void> verifyResetCode({required String email, required String code}) => _wait(400);

  @override
  Future<void> setNewPassword(String password) => _wait(400);

  @override
  Future<void> resetPassword(String email) => _wait(600);

  @override
  Future<void> signOut() async {
    _me = null;
    _save();
    notifyListeners();
  }

  @override
  Future<void> updateProfile({
    String? name,
    String? city,
    String? country,
    String? bio,
    String? phone,
    NewPhoto? avatar,
  }) async {
    final current = _requireMe();
    await _wait();
    String? avatarUrl;
    if (avatar != null) {
      _deletePhotos([current.avatarUrl]);
      avatarUrl = await _storePhoto(avatar);
    }
    _setMe(
      current.copyWith(
        name: name?.trim(),
        city: city,
        country: country,
        bio: bio?.trim(),
        phone: phone?.trim(),
        avatarUrl: avatarUrl,
      ),
    );
  }

  /// Removes everything that belongs to the demo account.
  void _clearMyData() {
    final mine = _items.where((i) => i.ownerId == _youId).toList();
    for (final i in mine) {
      _deletePhotos(i.images);
    }
    _deletePhotos([_me?.avatarUrl ?? '']);
    _items.removeWhere((i) => i.ownerId == _youId);
    _favorites.clear();
    final chats = _conversations.where((c) => c.ownerId == _youId || c.requesterId == _youId).map((c) => c.id).toSet();
    _conversations.removeWhere((c) => chats.contains(c.id));
    for (final id in chats) {
      _messages.remove(id);
    }
  }

  @override
  Future<void> deleteAccount() async {
    await _wait();
    _clearMyData();
    _account = null;
    _me = null;
    _prefs?.remove(_accountKey);
    _save();
    itemsChanged();
  }

  // Items -------------------------------------------------------------------

  @override
  Future<List<Item>> items(ItemFilter filter, {int page = 0}) async {
    _ensureInit();
    await _wait();
    final all = _items.where((i) => !i.exchanged && i.country == country && filter.matches(i)).map(_withOwner).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return hideBlocked(all).skip(page * Repository.pageSize).take(Repository.pageSize).toList();
  }

  @override
  Future<Item?> item(String id) async {
    _ensureInit();
    for (final i in _items) {
      if (i.id == id) return _withOwner(i);
    }
    return null;
  }

  @override
  Future<List<Item>> itemsOf(String userId) async {
    _ensureInit();
    await _wait(250);
    return _items.where((i) => i.ownerId == userId).map(_withOwner).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Profile?> profile(String id) async => id == _youId ? _me : _profiles[id];

  @override
  Future<Item> saveItem({
    Item? existing,
    required String title,
    required String description,
    required String category,
    required String condition,
    required String city,
    required String wants,
    required List<String> keepImages,
    required List<NewPhoto> newPhotos,
  }) async {
    final me = _requireMe();
    await _wait(600);
    final images = [...keepImages, for (final p in newPhotos) await _storePhoto(p)];
    if (existing != null) {
      _deletePhotos(existing.images.where((u) => !keepImages.contains(u)));
      final updated = existing.copyWith(
        title: title.trim(),
        description: description.trim(),
        category: category,
        condition: condition,
        city: city,
        wants: wants.trim(),
        images: images,
      );
      final idx = _items.indexWhere((i) => i.id == existing.id);
      if (idx >= 0) _items[idx] = updated;
      _save();
      itemsChanged();
      return _withOwner(updated);
    }
    final item = Item(
      id: _id(),
      ownerId: me.id,
      title: title.trim(),
      description: description.trim(),
      category: category,
      condition: condition,
      city: city,
      wants: wants.trim(),
      images: images,
      createdAt: DateTime.now(),
      country: country,
    );
    _items.insert(0, item);
    _save();
    itemsChanged();
    return _withOwner(item);
  }

  @override
  Future<void> deleteItem(Item item) async {
    await _wait();
    _deletePhotos(item.images);
    _items.removeWhere((i) => i.id == item.id);
    _favorites.remove(item.id);
    _save();
    itemsChanged();
  }

  @override
  Future<void> setExchanged(Item item, bool exchanged) async {
    await _wait();
    final idx = _items.indexWhere((i) => i.id == item.id);
    if (idx >= 0) _items[idx] = _items[idx].copyWith(status: exchanged ? 'exchanged' : 'active');
    _save();
    itemsChanged();
  }

  @override
  Future<void> report(Item item, String reason) => _wait();

  // Saved -------------------------------------------------------------------

  @override
  Future<void> toggleFavorite(Item item) async {
    _requireMe();
    _favorites.contains(item.id) ? _favorites.remove(item.id) : _favorites.add(item.id);
    _save();
    notifyListeners();
  }

  @override
  Future<List<Item>> favorites() async {
    await _wait(250);
    return [
      for (final i in _items)
        if (_favorites.contains(i.id)) _withOwner(i),
    ];
  }

  // Chats -------------------------------------------------------------------

  Conversation _fill(Conversation c) {
    final otherId = c.ownerId == _youId ? c.requesterId : c.ownerId;
    Item? item;
    for (final i in _items) {
      if (i.id == c.itemId) item = _withOwner(i);
    }
    return c.copyWith(item: item, other: _profiles[otherId]);
  }

  @override
  Future<List<Conversation>> conversations() async {
    _requireMe();
    await _wait(300);
    return _conversations.map(_fill).where((c) => !_blocked.contains(c.other?.id)).toList()
      ..sort((a, b) => b.lastAt.compareTo(a.lastAt));
  }

  @override
  Future<Conversation> openConversation(Item item) async {
    _requireMe();
    for (final c in _conversations) {
      if (c.itemId == item.id && c.requesterId == _youId) return _fill(c);
    }
    final c = Conversation(
      id: _id(),
      itemId: item.id,
      ownerId: item.ownerId,
      requesterId: _youId,
      lastMessage: '',
      lastAt: DateTime.now(),
    );
    _conversations.add(c);
    _messages[c.id] = [];
    _save();
    return _fill(c);
  }

  StreamController<List<Message>> _controller(String id) =>
      _streams.putIfAbsent(id, () => StreamController<List<Message>>.broadcast());

  @override
  Stream<List<Message>> messages(String conversationId) => Stream.multi((out) {
    out.add(List.of(_messages[conversationId] ?? const []));
    final sub = _controller(conversationId).stream.listen(out.add);
    out.onCancel = sub.cancel;
  });

  void _push(String conversationId, Message m) {
    final list = _messages[conversationId] ??= [];
    if (m.senderId != _youId) {
      // They replied, so they have seen everything you sent.
      for (var i = 0; i < list.length; i++) {
        if (list[i].senderId == _youId) list[i] = list[i].markedRead();
      }
    }
    list.add(m);
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx >= 0) {
      final c = _conversations[idx];
      _conversations[idx] = c.copyWith(
        lastMessage: m.body,
        lastAt: m.createdAt,
        unread: m.senderId == _youId ? c.unread : c.unread + 1,
      );
    }
    _save();
    _controller(conversationId).add(List.of(list));
    notifyListeners();
  }

  @override
  Future<void> send(String conversationId, String body) async {
    _requireMe();
    _push(
      conversationId,
      Message(
        id: _id(),
        conversationId: conversationId,
        senderId: _youId,
        body: body.trim(),
        createdAt: DateTime.now(),
      ),
    );
    // The other person answers, so the chat feels alive in demo mode.
    final c = _conversations.firstWhere((c) => c.id == conversationId);
    final otherId = c.ownerId == _youId ? c.requesterId : c.ownerId;
    final count = _messages[conversationId]!.where((m) => m.senderId == otherId).length;
    const replies = [
      'أهلاً! آه الغرض لسا متوفر 😊',
      'تمام، فكرة حلوة. ممكن تبعتلي صورة للغرض اللي عندك؟',
      'اتفقنا 👍 خلينا نحدد مكان ووقت مناسب.',
    ];
    if (count < replies.length) {
      Timer(const Duration(milliseconds: 1600), () {
        _push(
          conversationId,
          Message(
            id: _id(),
            conversationId: conversationId,
            senderId: otherId,
            body: replies[count],
            createdAt: DateTime.now(),
          ),
        );
      });
    }
  }

  @override
  Future<void> markRead(String conversationId) async {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx >= 0 && _conversations[idx].unread > 0) {
      _conversations[idx] = _conversations[idx].copyWith(unread: 0);
      final msgs = _messages[conversationId] ?? [];
      for (var i = 0; i < msgs.length; i++) {
        if (msgs[i].senderId != _youId) msgs[i] = msgs[i].markedRead();
      }
      _save();
      notifyListeners();
    }
  }

  @override
  Future<void> refreshUnread() async {}

  @override
  void dispose() {
    for (final s in _streams.values) {
      s.close();
    }
    super.dispose();
  }
}
