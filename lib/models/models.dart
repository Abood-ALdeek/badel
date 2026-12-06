/// A person using Badel.
class Profile {
  const Profile({
    required this.id,
    required this.name,
    this.city = '',
    this.country = '',
    this.avatarUrl = '',
    this.bio = '',
    this.phone = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String city;

  /// ISO country code like JO or US ('' for older accounts).
  final String country;
  final String avatarUrl;
  final String bio;
  final String phone;
  final DateTime? createdAt;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    // Arabic letters join together, so two of them look like a word: use one.
    if (parts.length == 1 || RegExp(r'[؀-ۿ]').hasMatch(first)) return first;
    return (first + parts[1].characters.first).toUpperCase();
  }

  Profile copyWith({String? name, String? city, String? country, String? avatarUrl, String? bio, String? phone}) =>
      Profile(
        id: id,
        name: name ?? this.name,
        city: city ?? this.city,
        country: country ?? this.country,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        bio: bio ?? this.bio,
        phone: phone ?? this.phone,
        createdAt: createdAt,
      );

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    id: j['id'] as String,
    name: (j['name'] as String?) ?? '',
    city: (j['city'] as String?) ?? '',
    country: (j['country'] as String?) ?? '',
    avatarUrl: (j['avatar_url'] as String?) ?? '',
    bio: (j['bio'] as String?) ?? '',
    phone: (j['phone'] as String?) ?? '',
    createdAt: DateTime.tryParse((j['created_at'] as String?) ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'city': city,
    'country': country,
    'avatar_url': avatarUrl,
    'bio': bio,
    'phone': phone,
    'created_at': createdAt?.toIso8601String(),
  };
}

extension on String {
  Iterable<String> get characters => runes.map(String.fromCharCode);
}

/// A posted item someone wants to swap.
class Item {
  const Item({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.category,
    required this.condition,
    required this.city,
    required this.wants,
    required this.images,
    required this.createdAt,
    this.country = 'JO',
    this.status = 'active',
    this.owner,
    this.views = 0,
  });

  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String category;
  final String condition;
  final String city;

  /// ISO country code; each country has its own feed.
  final String country;

  /// What the owner would like in return.
  final String wants;

  /// Photo URLs (or in-memory keys in demo mode).
  final List<String> images;
  final DateTime createdAt;

  /// 'active' or 'exchanged'.
  final String status;
  final Profile? owner;
  final int views;

  bool get exchanged => status == 'exchanged';
  String get cover => images.isEmpty ? '' : images.first;

  Item copyWith({
    String? title,
    String? description,
    String? category,
    String? condition,
    String? city,
    String? wants,
    List<String>? images,
    String? status,
    Profile? owner,
  }) => Item(
    id: id,
    ownerId: ownerId,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    condition: condition ?? this.condition,
    city: city ?? this.city,
    wants: wants ?? this.wants,
    images: images ?? this.images,
    createdAt: createdAt,
    country: country,
    status: status ?? this.status,
    owner: owner ?? this.owner,
    views: views,
  );

  factory Item.fromJson(Map<String, dynamic> j) => Item(
    id: j['id'] as String,
    ownerId: j['owner_id'] as String,
    title: (j['title'] as String?) ?? '',
    description: (j['description'] as String?) ?? '',
    category: (j['category'] as String?) ?? 'other',
    condition: (j['condition'] as String?) ?? 'used',
    city: (j['city'] as String?) ?? '',
    country: (j['country'] as String?) ?? 'JO',
    wants: (j['wants'] as String?) ?? '',
    images: ((j['images'] as List?) ?? const []).cast<String>(),
    createdAt: DateTime.tryParse((j['created_at'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
    status: (j['status'] as String?) ?? 'active',
    owner: j['owner'] is Map<String, dynamic> ? Profile.fromJson(j['owner'] as Map<String, dynamic>) : null,
    views: (j['views'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'owner_id': ownerId,
    'title': title,
    'description': description,
    'category': category,
    'condition': condition,
    'city': city,
    'country': country,
    'wants': wants,
    'images': images,
    'created_at': createdAt.toIso8601String(),
    'status': status,
  };
}

/// A private chat between an interested person and an item's owner.
class Conversation {
  const Conversation({
    required this.id,
    required this.itemId,
    required this.ownerId,
    required this.requesterId,
    required this.lastMessage,
    required this.lastAt,
    this.item,
    this.other,
    this.unread = 0,
  });

  final String id;
  final String itemId;
  final String ownerId;
  final String requesterId;
  final String lastMessage;
  final DateTime lastAt;
  final Item? item;

  /// The person on the other side of the chat.
  final Profile? other;
  final int unread;

  Conversation copyWith({String? lastMessage, DateTime? lastAt, int? unread, Item? item, Profile? other}) =>
      Conversation(
        id: id,
        itemId: itemId,
        ownerId: ownerId,
        requesterId: requesterId,
        lastMessage: lastMessage ?? this.lastMessage,
        lastAt: lastAt ?? this.lastAt,
        item: item ?? this.item,
        other: other ?? this.other,
        unread: unread ?? this.unread,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'item_id': itemId,
    'owner_id': ownerId,
    'requester_id': requesterId,
    'last_message': lastMessage,
    'last_at': lastAt.toIso8601String(),
    'unread': unread,
  };

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
    id: j['id'] as String,
    itemId: j['item_id'] as String,
    ownerId: j['owner_id'] as String,
    requesterId: j['requester_id'] as String,
    lastMessage: (j['last_message'] as String?) ?? '',
    lastAt: DateTime.tryParse((j['last_at'] as String?) ?? '') ?? DateTime.now(),
    unread: (j['unread'] as num?)?.toInt() ?? 0,
  );
}

/// One chat message.
class Message {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  factory Message.fromJson(Map<String, dynamic> j) => Message(
    id: j['id'].toString(),
    conversationId: j['conversation_id'] as String,
    senderId: j['sender_id'] as String,
    body: (j['body'] as String?) ?? '',
    createdAt: DateTime.tryParse((j['created_at'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
    readAt: DateTime.tryParse((j['read_at'] as String?) ?? '')?.toLocal(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversation_id': conversationId,
    'sender_id': senderId,
    'body': body,
    'created_at': createdAt.toIso8601String(),
    'read_at': readAt?.toIso8601String(),
  };

  Message markedRead() => Message(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    body: body,
    createdAt: createdAt,
    readAt: readAt ?? DateTime.now(),
  );
}

/// Search and filter options for the feed.
class ItemFilter {
  const ItemFilter({this.query = '', this.category, this.city, this.condition});

  final String query;
  final String? category;
  final String? city;
  final String? condition;

  bool get isEmpty => query.trim().isEmpty && category == null && city == null && condition == null;
  int get activeCount => [category, city, condition].where((v) => v != null).length;

  ItemFilter copyWith({
    String? query,
    String? Function()? category,
    String? Function()? city,
    String? Function()? condition,
  }) => ItemFilter(
    query: query ?? this.query,
    category: category != null ? category() : this.category,
    city: city != null ? city() : this.city,
    condition: condition != null ? condition() : this.condition,
  );

  bool matches(Item i) {
    if (category != null && i.category != category) return false;
    if (city != null && i.city != city) return false;
    if (condition != null && i.condition != condition) return false;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return i.title.toLowerCase().contains(q) ||
        i.description.toLowerCase().contains(q) ||
        i.wants.toLowerCase().contains(q);
  }
}

/// Raw photo picked on the phone, waiting to be uploaded.
class NewPhoto {
  const NewPhoto(this.bytes, this.extension);

  final List<int> bytes;
  final String extension;
}
