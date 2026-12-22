import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:news_app/fetch.dart';
import 'package:news_app/main.dart';
import 'package:news_app/models.dart';
import 'package:news_app/store.dart';

const _src = FeedSource(
  id: 't',
  provider: 't',
  name: 'T',
  url: 'https://example.com/feed',
  language: 'de',
  categories: [Category.kiTech, Category.cybersecurity],
);

Stream<List<int>> _chunks(int total, int chunk) async* {
  var left = total;
  while (left > 0) {
    final n = left < chunk ? left : chunk;
    yield Uint8List(n);
    left -= n;
  }
}

BodyState _body(DateTime at, {bool unreadable = false}) => BodyState(
    blocks: const [Block('p', 'x')], unreadable: unreadable, reason: null, at: at);

void main() {
  group('5-MB-Limit', () {
    const limit = 5 * 1024 * 1024;

    test('genau 5 MB sind erlaubt', () async {
      final b = await readLimited(_chunks(limit, 64 * 1024), limit);
      expect(b.length, limit);
    });

    test('ein Byte mehr bricht mit Meldung ab', () async {
      await expectLater(
        readLimited(_chunks(limit + 1, 64 * 1024), limit),
        throwsA(isA<FetchException>()
            .having((e) => e.message, 'message', contains('zu groß'))),
      );
    });

    test('ein einziger riesiger Block wird ebenfalls abgelehnt', () async {
      await expectLater(
          readLimited(Stream.value(Uint8List(limit + 1)), limit),
          throwsA(isA<FetchException>()));
    });
  });

  group('Cache-Verfall', () {
    final now = DateTime(2026, 12, 22, 12);

    test('Volltext nach 14 Tagen weg, Unlesbar-Markierung nach 24 h', () {
      final s = NewsStore();
      s.bodies['frisch'] = _body(now.subtract(const Duration(days: 13)));
      s.bodies['alt'] = _body(now.subtract(const Duration(days: 15)));
      s.bodies['unl-neu'] =
          _body(now.subtract(const Duration(hours: 23)), unreadable: true);
      s.bodies['unl-alt'] =
          _body(now.subtract(const Duration(hours: 25)), unreadable: true);
      expect(s.pruneBodies(now), isTrue);
      expect(s.bodies.keys.toSet(), {'frisch', 'unl-neu'});
      expect(s.pruneBodies(now), isFalse);
    });

    test('Unlesbar gilt genau 24 Stunden', () {
      final s = NewsStore();
      s.bodies['a'] = _body(now.subtract(const Duration(hours: 24)),
          unreadable: true);
      expect(s.isUnreadable('a', now), isTrue);
      expect(s.isUnreadable('a', now.add(const Duration(minutes: 1))), isFalse);
      expect(s.isUnreadable('fehlt', now), isFalse);
    });

    test('Bild-Cache: frische Datei wird genutzt, abgelaufene gelöscht', () async {
      final dir = await Directory.systemTemp.createTemp('news_img_test');
      addTearDown(() => dir.delete(recursive: true));
      final s = NewsStore()..cacheDir = dir;
      // Gesperrte Adresse: Treffer kann nur aus dem Cache kommen.
      const url = 'http://127.0.0.1/a.jpg';
      final f = s.imageFile(url);
      await f.parent.create(recursive: true);
      await f.writeAsBytes([1, 2, 3]);
      expect(await s.imageFor(url), [1, 2, 3]);

      final s2 = NewsStore()..cacheDir = dir;
      await f.setLastModified(DateTime.now().subtract(const Duration(days: 8)));
      expect(await s2.imageFor(url), isNull);
      expect(await f.exists(), isFalse);
    });
  });

  group('Bilder', () {
    test('gesperrte und ungültige Adressen laden nichts', () async {
      final s = NewsStore();
      for (final u in [
        'http://127.0.0.1/x.png',
        'http://192.168.0.1/x.png',
        'http://localhost/x.png',
        'file:///etc/passwd',
        'nicht-gueltig',
      ]) {
        expect(await s.imageFor(u), isNull, reason: u);
      }
    });

    test('Feed liefert Bild-URL aus Enclosure, media und img, nie Fremdschemata',
        () {
      const xml = '''<?xml version="1.0"?>
<rss version="2.0" xmlns:media="http://search.yahoo.com/mrss/" xmlns:content="http://purl.org/rss/1.0/modules/content/">
<channel>
<item><title>Eins</title><link>https://example.com/1</link>
  <enclosure url="https://img.example.com/e.jpg" type="image/jpeg" length="1"/></item>
<item><title>Zwei</title><link>https://example.com/2</link>
  <media:thumbnail url="https://img.example.com/t.jpg"/></item>
<item><title>Drei</title><link>https://example.com/3</link>
  <description><![CDATA[<img src="https://img.example.com/p.gif" width="1"><img src="https://img.example.com/i.jpg?a=1&amp;b=2">]]></description></item>
<item><title>Vier</title><link>https://example.com/4</link>
  <enclosure url="https://example.com/a.mp3" type="audio/mpeg"/>
  <description><![CDATA[<img src="data:image/png;base64,AAAA"><img src="javascript:alert(1)">]]></description></item>
</channel></rss>''';
      final items = parseFeed(xml, _src);
      expect(items[0].imageUrl, 'https://img.example.com/e.jpg');
      expect(items[1].imageUrl, 'https://img.example.com/t.jpg');
      expect(items[2].imageUrl, 'https://img.example.com/i.jpg?a=1&b=2');
      expect(items[3].imageUrl, isNull);
    });

    test('imageUrl und Kategorien überstehen den Cache (JSON)', () {
      const xml = '''<?xml version="1.0"?>
<rss version="2.0"><channel>
<item><title>Neue Sicherheitslücke bei Router</title><link>https://example.com/1</link>
<category>Security</category></item></channel></rss>''';
      final a = parseFeed(xml, _src).single;
      expect(a.categories.first, Category.cybersecurity);
      final b = Article.fromJson(a.toJson());
      expect(b.categories, a.categories);
      expect(b.imageUrl, a.imageUrl);
    });
  });

  group('Startfehler', () {
    test('init() meldet den Fehler und bleibt nicht initialisiert', () async {
      final s = NewsStore(baseDir: () async => throw const FileSystemException('kaputt'));
      await s.init();
      expect(s.initialized, isFalse);
      expect(s.initError, isNotNull);
    });

    testWidgets('Oberfläche zeigt "Start fehlgeschlagen"', (tester) async {
      final s = NewsStore(baseDir: () async => throw const FileSystemException('kaputt'));
      await s.init();
      await tester.pumpWidget(MaterialApp(home: HomeShell(store: s)));
      expect(find.textContaining('Start fehlgeschlagen'), findsOneWidget);
      expect(find.textContaining('Bitte App neu starten'), findsOneWidget);
    });
  });
}
