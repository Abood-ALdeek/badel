import 'package:badel/data/demo_repository.dart';
import 'package:badel/models/models.dart';
import 'package:badel/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('initials', () {
    expect(const Profile(id: '1', name: 'Abood Aldeek').initials, 'AA');
    expect(const Profile(id: '1', name: 'عبود الديك').initials, 'ع');
    expect(const Profile(id: '1', name: '').initials, '?');
  });

  test('filter matches title, wants and category', () {
    final i = Item(
      id: 'x', ownerId: 'o', title: 'PlayStation 4', description: '', category: 'games',
      condition: 'good', city: 'irbid', wants: 'laptop', images: const [], createdAt: DateTime(2026),
    );
    expect(const ItemFilter(query: 'play').matches(i), isTrue);
    expect(const ItemFilter(query: 'LAPTOP').matches(i), isTrue);
    expect(const ItemFilter(category: 'books').matches(i), isFalse);
    expect(const ItemFilter(city: 'irbid', condition: 'good').matches(i), isTrue);
  });

  test('demo: sign in, post, save, chat, mark exchanged', () async {
    final repo = DemoRepository();
    await repo.signUp(name: 'Me', email: 'me@test.com', password: '123456', city: 'zarqa');
    expect(repo.signedIn, isTrue);
    final item = await repo.saveItem(
      title: 'Bike', description: '', category: 'sports', condition: 'good', city: 'amman',
      wants: 'scooter', keepImages: const [], newPhotos: const [],
    );
    expect((await repo.itemsOf('me')).single.id, item.id);
    expect(await repo.items(const ItemFilter()), hasLength(1), reason: 'no sample posts');
    await repo.toggleFavorite(item);
    expect(repo.isFavorite(item.id), isTrue);
    final other = Item(
      id: 'x', ownerId: 'someone', title: 'Phone', description: '', category: 'phones', condition: 'good',
      city: 'amman', wants: 'tablet', images: const [], createdAt: DateTime(2026),
    );
    final chat = await repo.openConversation(other);
    await repo.send(chat.id, 'hi');
    expect((await repo.messages(chat.id).first).last.body, 'hi');
    await repo.setExchanged(item, true);
    expect((await repo.items(const ItemFilter())).any((i) => i.id == item.id), isFalse);
  });

  test('demo: account, login, city and items survive an app restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = DemoRepository(prefs: prefs);
    await first.init();
    await first.signUp(name: 'Abood', email: 'Abood@Test.com', password: '123456', city: 'zarqa');
    final item = await first.saveItem(
      title: 'Bike', description: '', category: 'sports', condition: 'good', city: 'zarqa',
      wants: 'scooter', keepImages: const [], newPhotos: const [],
    );
    await first.toggleFavorite(item);

    // "Close and reopen the app": a new repository reading the same storage.
    final second = DemoRepository(prefs: prefs);
    await second.init();
    expect(second.signedIn, isTrue);
    expect(second.me!.name, 'Abood');
    expect(second.me!.city, 'zarqa');
    expect((await second.itemsOf('me')).single.id, item.id);
    expect(second.isFavorite(item.id), isTrue);

    // Log out, then log back in: same account and city.
    await second.signOut();
    final third = DemoRepository(prefs: prefs);
    await third.init();
    expect(third.signedIn, isFalse);
    await expectLater(third.signIn(email: 'abood@test.com', password: 'wrong1'), throwsA(isA<AppException>()));
    await third.signIn(email: 'abood@test.com', password: '123456');
    expect(third.me!.city, 'zarqa');
  });

  test('demo: sample posts saved by older versions are removed', () async {
    SharedPreferences.setMockInitialValues({
      'demo_state_v1': '{"ids":100,"items":[{"id":"i1","owner_id":"omar","title":"PS4","description":"","category":"games","condition":"good","city":"irbid","wants":"laptop","images":[],"created_at":"2026-11-27T10:00:00.000","status":"active"},{"id":"d100","owner_id":"me","title":"Bike","description":"","category":"sports","condition":"good","city":"zarqa","wants":"scooter","images":[],"created_at":"2026-11-27T11:00:00.000","status":"active"}],"favorites":["i1"],"conversations":[{"id":"c1","item_id":"i2","owner_id":"sara","requester_id":"me","last_message":"hi","last_at":"2026-11-27T10:00:00.000","unread":1}],"messages":{"c1":[]}}',
    });
    final repo = DemoRepository(prefs: await SharedPreferences.getInstance());
    await repo.init();
    final items = await repo.items(const ItemFilter());
    expect(items.map((i) => i.id), ['d100']);
    expect(repo.favoriteIds, isEmpty);
  });

  test('demo: each country has its own feed', () async {
    final repo = DemoRepository();
    await repo.init();
    await repo.signUp(name: 'Sam', email: 'sam@example.com', password: '123456', city: '5128581');
    repo.country = 'US';
    await repo.saveItem(
      title: 'Bike', description: '', category: 'sports', condition: 'good',
      city: '5128581', wants: 'Skates', keepImages: const [], newPhotos: const [],
    );
    expect((await repo.items(const ItemFilter())).map((i) => i.title), ['Bike']);
    repo.country = 'JO';
    expect(await repo.items(const ItemFilter()), isEmpty);
  });

  test('demo: blocking someone hides their items', () async {
    final repo = DemoRepository();
    await repo.init();
    await repo.signUp(name: 'Sam', email: 'sam@example.com', password: '123456', city: '250439');
    await repo.saveItem(
      title: 'Bike', description: '', category: 'sports', condition: 'good',
      city: '250439', wants: 'Skates', keepImages: const [], newPhotos: const [],
    );
    final owner = (await repo.items(const ItemFilter())).single.ownerId;
    await repo.setBlocked(owner, true);
    expect(await repo.items(const ItemFilter()), isEmpty);
    await repo.setBlocked(owner, false);
    expect(await repo.items(const ItemFilter()), hasLength(1));
  });
}
