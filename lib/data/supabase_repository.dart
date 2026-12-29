import 'dart:async';
import 'dart:io' show SocketException;
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'repository.dart';

/// The real online backend (Supabase: accounts, database, photos, live chat).
/// The tables and rules are created by supabase/setup.sql.
class SupabaseRepository extends Repository {
  SupabaseRepository(this._db);

  final SupabaseClient _db;
  static const _itemsBucket = 'items';
  static const _avatarsBucket = 'avatars';
  static const _itemSelect = '*, owner:profiles!items_owner_id_fkey(*)';

  Profile? _me;
  Set<String> _favorites = {};
  Set<String> _blocked = {};
  int _unread = 0;
  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _inbox;

  @override
  bool get isDemo => false;
  @override
  Profile? get me => _me;
  @override
  Set<String> get favoriteIds => _favorites;
  @override
  Set<String> get blockedIds => _blocked;
  @override
  int get unreadTotal => _unread;

  String get _uid {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw const AppException('not_signed_in');
    return id;
  }

  @override
  Future<void> init() async {
    if (_db.auth.currentUser != null) await _loadSession();
    _authSub = _db.auth.onAuthStateChange.listen((state) async {
      if (state.event == AuthChangeEvent.signedIn || state.event == AuthChangeEvent.userUpdated) {
        await _loadSession();
      } else if (state.event == AuthChangeEvent.signedOut) {
        _clearSession();
      }
    });
  }

  Future<void> _loadSession() async {
    try {
      final uid = _uid;
      final row = await _db.from('profiles').select().eq('id', uid).maybeSingle();
      _me = row != null
          ? Profile.fromJson(row)
          : Profile(id: uid, name: (_db.auth.currentUser?.userMetadata?['name'] as String?) ?? '');
      final favs = await _db.from('favorites').select('item_id').eq('user_id', uid);
      _favorites = {for (final f in favs) f['item_id'] as String};
      final blocks = await _db.from('blocks').select('blocked_id').eq('blocker_id', uid);
      _blocked = {for (final b in blocks) b['blocked_id'] as String};
      _listenInbox(uid);
      await refreshUnread();
    } catch (_) {
      // Keep whatever we have; screens retry their own loads.
    }
    notifyListeners();
  }

  void _clearSession() {
    _me = null;
    _favorites = {};
    _blocked = {};
    _unread = 0;
    if (_inbox != null) _db.removeChannel(_inbox!);
    _inbox = null;
    notifyListeners();
  }

  /// Keeps the unread badge fresh when new messages arrive.
  void _listenInbox(String uid) {
    if (_inbox != null) return;
    _inbox = _db
        .channel('inbox-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (_) => refreshUnread(),
        )
        .subscribe();
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AppException {
      rethrow;
    } on AuthRetryableFetchException catch (e) {
      throw AppException('network', e);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('token') && (m.contains('expired') || m.contains('invalid'))) {
        throw AppException('bad_code', e);
      }
      if (e.statusCode == '429' || m.contains('rate limit')) throw AppException('rate_limit', e);
      if (m.contains('invalid login') || m.contains('invalid credentials')) {
        throw AppException('invalid_login', e);
      }
      if (m.contains('already registered') || m.contains('already exists')) throw AppException('email_taken', e);
      if (m.contains('different from the old')) throw AppException('same_password', e);
      if (m.contains('password')) throw AppException('weak_password', e);
      if (m.contains('not confirmed')) throw AppException('confirm_email', e);
      throw AppException('unknown', e);
    } on SocketException catch (e) {
      throw AppException('network', e);
    } on TimeoutException catch (e) {
      throw AppException('network', e);
    } catch (e) {
      final s = e.toString().toLowerCase();
      if (s.contains('blocked')) throw AppException('blocked', e);
      if (s.contains('socket') ||
          s.contains('failed host lookup') ||
          s.contains('network') ||
          s.contains('failed to fetch') || // Browsers' names for the same thing.
          s.contains('load failed') ||
          s.contains('xmlhttprequest')) {
        throw AppException('network', e);
      }
      throw AppException('unknown', e);
    }
  }

  // Account -----------------------------------------------------------------

  @override
  Future<bool> signUp({required String name, required String email, required String password, required String city}) =>
      _guard(() async {
        final res = await _db.auth.signUp(
          email: email.trim(),
          password: password,
          data: {'name': name.trim(), 'city': city, 'country': country},
        );
        // Supabase hides "already registered" behind an empty identities list.
        if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
          throw const AppException('email_taken');
        }
        return res.session == null;
      });

  @override
  Future<void> signIn({required String email, required String password}) => _guard(() async {
    await _db.auth.signInWithPassword(email: email.trim(), password: password);
    await _loadSession();
  });

  @override
  Future<void> verifySignupCode({required String email, required String code}) => _guard(() async {
    await _db.auth.verifyOTP(type: OtpType.signup, email: email.trim(), token: code.trim());
    await _loadSession();
  });

  @override
  Future<void> verifyResetCode({required String email, required String code}) => _guard(() async {
    await _db.auth.verifyOTP(type: OtpType.recovery, email: email.trim(), token: code.trim());
  });

  @override
  Future<void> setNewPassword(String password) async {
    try {
      await _guard(() => _db.auth.updateUser(UserAttributes(password: password)));
    } on AppException catch (e) {
      // No code is sent here: this means the sign-in from step 1 ran out.
      if (e.code == 'bad_code') throw AppException('reset_expired', e);
      rethrow;
    }
    await _loadSession();
  }

  @override
  Future<void> resendSignupCode(String email) =>
      _guard(() => _db.auth.resend(type: OtpType.signup, email: email.trim()));

  @override
  Future<void> resetPassword(String email) => _guard(() => _db.auth.resetPasswordForEmail(email.trim()));

  @override
  Future<void> signOut() => _guard(() async {
    await _db.auth.signOut();
    _clearSession();
  });

  @override
  Future<void> updateProfile({
    String? name,
    String? city,
    String? country,
    String? bio,
    String? phone,
    NewPhoto? avatar,
  }) => _guard(() async {
    final uid = _uid;
    String? avatarUrl;
    if (avatar != null) {
      final path = '$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.${avatar.extension}';
      await _db.storage
          .from(_avatarsBucket)
          .uploadBinary(
            path,
            Uint8List.fromList(avatar.bytes),
            fileOptions: FileOptions(contentType: _mime(avatar.extension), upsert: true),
          );
      avatarUrl = _db.storage.from(_avatarsBucket).getPublicUrl(path);
    }
    final changes = <String, dynamic>{
      'name': ?name?.trim(),
      'city': ?city,
      'country': ?country,
      'bio': ?bio?.trim(),
      'phone': ?phone?.trim(),
      'avatar_url': ?avatarUrl,
    };
    final row = await _db.from('profiles').update(changes).eq('id', uid).select().single();
    _me = Profile.fromJson(row);
    notifyListeners();
  });

  @override
  Future<void> deleteAccount() => _guard(() async {
    await _db.rpc('delete_account');
    await _db.auth.signOut();
    _clearSession();
  });

  // Items -------------------------------------------------------------------

  /// Strips characters that would break the PostgREST "or" filter.
  static String _safe(String q) => q.replaceAll(RegExp(r'[,()%*\\]'), ' ').trim();

  @override
  Future<List<Item>> items(ItemFilter filter, {int page = 0}) => _guard(() async {
    var query = _db.from('items').select(_itemSelect).eq('status', 'active').eq('country', country);
    if (filter.category != null) query = query.eq('category', filter.category!);
    if (filter.city != null) query = query.eq('city', filter.city!);
    if (filter.condition != null) query = query.eq('condition', filter.condition!);
    final q = _safe(filter.query);
    if (q.isNotEmpty) query = query.or('title.ilike.*$q*,description.ilike.*$q*,wants.ilike.*$q*');
    final from = page * Repository.pageSize;
    final rows = await query.order('created_at', ascending: false).range(from, from + Repository.pageSize - 1);
    return hideBlocked([for (final r in rows) Item.fromJson(r)]);
  });

  @override
  Future<Item?> item(String id) => _guard(() async {
    final row = await _db.from('items').select(_itemSelect).eq('id', id).maybeSingle();
    return row == null ? null : Item.fromJson(row);
  });

  @override
  Future<List<Item>> itemsOf(String userId) => _guard(() async {
    final rows = await _db
        .from('items')
        .select(_itemSelect)
        .eq('owner_id', userId)
        .order('created_at', ascending: false);
    return [for (final r in rows) Item.fromJson(r)];
  });

  @override
  Future<Profile?> profile(String id) => _guard(() async {
    final row = await _db.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  });

  static String _mime(String ext) => switch (ext.toLowerCase()) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    _ => 'image/jpeg',
  };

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
  }) => _guard(() async {
    final uid = _uid;
    final urls = [...keepImages];
    final stamp = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < newPhotos.length; i++) {
      final p = newPhotos[i];
      final path = '$uid/${stamp}_$i.${p.extension}';
      await _db.storage
          .from(_itemsBucket)
          .uploadBinary(path, Uint8List.fromList(p.bytes), fileOptions: FileOptions(contentType: _mime(p.extension)));
      urls.add(_db.storage.from(_itemsBucket).getPublicUrl(path));
    }
    final data = {
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'condition': condition,
      'city': city,
      'wants': wants.trim(),
      'images': urls,
    };
    final Map<String, dynamic> row;
    if (existing == null) {
      row = await _db.from('items').insert({...data, 'owner_id': uid, 'country': country}).select(_itemSelect).single();
    } else {
      row = await _db.from('items').update(data).eq('id', existing.id).select(_itemSelect).single();
      final removed = existing.images.where((u) => !keepImages.contains(u)).toList();
      await _removePhotos(removed);
    }
    itemsChanged();
    return Item.fromJson(row);
  });

  Future<void> _removePhotos(List<String> urls) async {
    final marker = '/object/public/$_itemsBucket/';
    final paths = [
      for (final u in urls)
        if (u.contains(marker)) Uri.decodeComponent(u.split(marker).last),
    ];
    if (paths.isEmpty) return;
    try {
      await _db.storage.from(_itemsBucket).remove(paths);
    } catch (_) {
      // Leftover photos are harmless.
    }
  }

  @override
  Future<void> deleteItem(Item item) => _guard(() async {
    await _db.from('items').delete().eq('id', item.id);
    await _removePhotos(item.images);
    _favorites.remove(item.id);
    itemsChanged();
  });

  @override
  Future<void> setExchanged(Item item, bool exchanged) => _guard(() async {
    await _db.from('items').update({'status': exchanged ? 'exchanged' : 'active'}).eq('id', item.id);
    itemsChanged();
  });

  @override
  Future<void> report(Item item, String reason) => _guard(() async {
    await _db.from('reports').insert({'item_id': item.id, 'reporter_id': _uid, 'reason': reason});
  });

  // Saved -------------------------------------------------------------------

  @override
  Future<void> toggleFavorite(Item item) => _guard(() async {
    final uid = _uid;
    final wasSaved = _favorites.contains(item.id);
    // Update the heart at once; undo if the server says no.
    wasSaved ? _favorites.remove(item.id) : _favorites.add(item.id);
    notifyListeners();
    try {
      if (wasSaved) {
        await _db.from('favorites').delete().eq('user_id', uid).eq('item_id', item.id);
      } else {
        await _db.from('favorites').insert({'user_id': uid, 'item_id': item.id});
      }
    } catch (_) {
      wasSaved ? _favorites.add(item.id) : _favorites.remove(item.id);
      notifyListeners();
      rethrow;
    }
  });

  @override
  Future<List<Item>> favorites() => _guard(() async {
    final rows = await _db
        .from('favorites')
        .select('created_at, item:items($_itemSelect)')
        .eq('user_id', _uid)
        .order('created_at', ascending: false);
    return hideBlocked([
      for (final r in rows)
        if (r['item'] is Map<String, dynamic>) Item.fromJson(r['item'] as Map<String, dynamic>),
    ]);
  });

  // Chats -------------------------------------------------------------------

  static const _convSelect =
      '*, item:items($_itemSelect), '
      'owner:profiles!conversations_owner_id_fkey(*), '
      'requester:profiles!conversations_requester_id_fkey(*)';

  Conversation _conv(Map<String, dynamic> r, String uid, Map<String, int> unread) {
    final owner = r['owner'] is Map<String, dynamic> ? Profile.fromJson(r['owner'] as Map<String, dynamic>) : null;
    final requester = r['requester'] is Map<String, dynamic>
        ? Profile.fromJson(r['requester'] as Map<String, dynamic>)
        : null;
    final id = r['id'] as String;
    return Conversation(
      id: id,
      itemId: r['item_id'] as String,
      ownerId: r['owner_id'] as String,
      requesterId: r['requester_id'] as String,
      lastMessage: (r['last_message'] as String?) ?? '',
      lastAt: DateTime.tryParse((r['last_at'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
      item: r['item'] is Map<String, dynamic> ? Item.fromJson(r['item'] as Map<String, dynamic>) : null,
      other: r['owner_id'] == uid ? requester : owner,
      unread: unread[id] ?? 0,
    );
  }

  Future<Map<String, int>> _unreadByConversation(String uid) async {
    final rows = await _db.from('messages').select('conversation_id').isFilter('read_at', null).neq('sender_id', uid);
    final counts = <String, int>{};
    for (final r in rows) {
      final id = r['conversation_id'] as String;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Future<List<Conversation>> conversations() => _guard(() async {
    final uid = _uid;
    final (rows, unread) = await (
      _db
          .from('conversations')
          .select(_convSelect)
          .or('owner_id.eq.$uid,requester_id.eq.$uid')
          .order('last_at', ascending: false),
      _unreadByConversation(uid),
    ).wait;
    return [
      for (final r in rows)
        if (!_blocked.contains(r['owner_id'] == uid ? r['requester_id'] : r['owner_id'])) _conv(r, uid, unread),
    ];
  });

  @override
  Future<void> setBlocked(String userId, bool blocked) => _guard(() async {
    final uid = _uid;
    if (blocked) {
      await _db.from('blocks').upsert({'blocker_id': uid, 'blocked_id': userId});
      _blocked = {..._blocked, userId};
    } else {
      await _db.from('blocks').delete().eq('blocker_id', uid).eq('blocked_id', userId);
      _blocked = {..._blocked}..remove(userId);
    }
    itemsChanged();
  });

  @override
  Future<Conversation> openConversation(Item item) => _guard(() async {
    final uid = _uid;
    var row = await _db
        .from('conversations')
        .select(_convSelect)
        .eq('item_id', item.id)
        .eq('requester_id', uid)
        .maybeSingle();
    row ??= await _db
        .from('conversations')
        .insert({'item_id': item.id, 'owner_id': item.ownerId, 'requester_id': uid})
        .select(_convSelect)
        .single();
    return _conv(row, uid, const {});
  });

  @override
  Stream<List<Message>> messages(String conversationId) => _db
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', conversationId)
      .order('created_at', ascending: true)
      // Oldest first, always: the chat screen puts the newest at the bottom.
      .map((rows) => [for (final r in rows) Message.fromJson(r)]..sort((a, b) => a.createdAt.compareTo(b.createdAt)));

  @override
  Future<void> send(String conversationId, String body) => _guard(() async {
    await _db.from('messages').insert({'conversation_id': conversationId, 'sender_id': _uid, 'body': body.trim()});
  });

  @override
  Future<void> markRead(String conversationId) => _guard(() async {
    await _db
        .from('messages')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .neq('sender_id', _uid)
        .isFilter('read_at', null);
    await refreshUnread();
  });

  @override
  Future<void> refreshUnread() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final counts = await _unreadByConversation(uid);
      final total = counts.values.fold(0, (a, b) => a + b);
      if (total != _unread) {
        _unread = total;
        notifyListeners();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _authSub?.cancel();
    if (_inbox != null) _db.removeChannel(_inbox!);
    super.dispose();
  }
}
