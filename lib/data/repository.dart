import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// Error with a short code the screens turn into friendly text.
class AppException implements Exception {
  const AppException(this.code, [this.detail]);

  /// One of: invalid_login, email_taken, weak_password, network, not_signed_in,
  /// confirm_email, unknown.
  final String code;
  final Object? detail;

  @override
  String toString() => 'AppException($code, $detail)';
}

/// Photos picked in demo mode live only in memory, under keys like "mem:3".
class MemoryPhotos {
  static final _store = <String, Uint8List>{};
  static int _next = 0;

  static String put(List<int> bytes) {
    final key = 'mem:${_next++}';
    _store[key] = Uint8List.fromList(bytes);
    return key;
  }

  static Uint8List? get(String key) => _store[key];
}

/// Everything the app reads and writes: accounts, items, saved items and chats.
/// [SupabaseRepository] is the real online one; [DemoRepository] keeps sample
/// data on the phone so the app can be tried before the online setup is done.
abstract class Repository extends ChangeNotifier {
  bool get isDemo;

  /// The signed-in person, or null.
  Profile? get me;
  bool get signedIn => me != null;

  /// Ids of items the signed-in person saved.
  Set<String> get favoriteIds;

  /// People the signed-in person blocked: their items and chats are hidden
  /// and no messages go either way.
  Set<String> get blockedIds;
  bool isBlocked(String userId) => blockedIds.contains(userId);
  Future<void> setBlocked(String userId, bool blocked);

  /// Drops items posted by blocked people.
  @protected
  List<Item> hideBlocked(List<Item> items) => blockedIds.isEmpty
      ? items
      : [
          for (final i in items)
            if (!blockedIds.contains(i.ownerId)) i,
        ];

  /// Unread messages across all chats.
  int get unreadTotal;

  /// Goes up whenever an item is added, changed or removed, so lists know
  /// to reload.
  int get itemsVersion => _itemsVersion;
  int _itemsVersion = 0;
  @protected
  void itemsChanged() {
    _itemsVersion++;
    notifyListeners();
  }

  /// The country whose feed is shown and where new items are posted (ISO
  /// code). Each country is its own marketplace.
  String get country => _country;
  String _country = 'JO';
  set country(String code) {
    if (code == _country) return;
    _country = code;
    itemsChanged();
  }

  Future<void> init();

  // Account -----------------------------------------------------------------

  /// Returns true when the person must confirm their email before logging in.
  Future<bool> signUp({required String name, required String email, required String password, required String city});
  Future<void> signIn({required String email, required String password});

  /// Confirms a new account with the code from the email, then signs in.
  Future<void> verifySignupCode({required String email, required String code});
  Future<void> resendSignupCode(String email);

  /// Sets a new password using the code from the reset email, then signs in.

  /// Password reset, step 1: uses up the emailed code (each works only once).
  Future<void> verifyResetCode({required String email, required String code});

  /// Step 2: saves the new password. Can be tried again without a new code.
  Future<void> setNewPassword(String password);
  Future<void> resetPassword(String email);
  Future<void> signOut();
  Future<void> updateProfile({
    String? name,
    String? city,
    String? country,
    String? bio,
    String? phone,
    NewPhoto? avatar,
  });
  Future<void> deleteAccount();

  // Items -------------------------------------------------------------------

  static const pageSize = 20;

  Future<List<Item>> items(ItemFilter filter, {int page = 0});
  Future<Item?> item(String id);
  Future<List<Item>> itemsOf(String userId);
  Future<Profile?> profile(String id);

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
  });
  Future<void> deleteItem(Item item);
  Future<void> setExchanged(Item item, bool exchanged);
  Future<void> report(Item item, String reason);

  // Saved -------------------------------------------------------------------

  bool isFavorite(String itemId) => favoriteIds.contains(itemId);
  Future<void> toggleFavorite(Item item);
  Future<List<Item>> favorites();

  // Chats -------------------------------------------------------------------

  Future<List<Conversation>> conversations();

  /// Opens (or creates) the chat with the owner of [item].
  Future<Conversation> openConversation(Item item);
  Stream<List<Message>> messages(String conversationId);
  Future<void> send(String conversationId, String body);
  Future<void> markRead(String conversationId);
  Future<void> refreshUnread();
}
