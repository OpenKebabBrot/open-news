import 'package:flutter_test/flutter_test.dart';
import 'package:news_app/fetch.dart';
import 'package:news_app/models.dart';

void main() {
  group('Datum', () {
    test('ISO 8601', () {
      final d = parseDate('2026-12-22T18:55:17+01:00');
      expect(d, isNotNull);
      expect(d!.toUtc(), DateTime.utc(2026, 12, 22, 17, 55, 17));
    });

    test('RFC 822 mit Zeitzone', () {
      final d = parseDate('Tue, 22 Dec 2026 18:00:00 +0100');
      expect(d!.toUtc(), DateTime.utc(2026, 12, 22, 17, 0, 0));
    });

    test('RFC 822 mit GMT', () {
      final d = parseDate('Tue, 22 Dec 2026 18:00:00 GMT');
      expect(d!.toUtc(), DateTime.utc(2026, 12, 22, 18, 0, 0));
    });

    test('ungültige Eingabe', () {
      expect(parseDate(''), isNull);
      expect(parseDate('gestern'), isNull);
    });
  });

  group('RSS/Atom', () {
    const rssSource = FeedSource(
      id: 'test',
      provider: 'test',
      name: 'Test',
      url: 'https://example.com/feed',
      language: 'de',
      categories: [Category.kiTech],
      feedFullText: true,
    );

    test('liest RSS mit content:encoded und Dubletten-Schutz', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:content="http://purl.org/rss/1.0/modules/content/">
<channel><title>Test</title>
<item>
  <title>Erste Meldung</title>
  <link>https://example.com/1</link>
  <pubDate>Tue, 22 Dec 2026 18:00:00 +0100</pubDate>
  <description><![CDATA[<p>Teaser <b>eins</b></p>]]></description>
  <content:encoded><![CDATA[<p>Volltext eins.</p><p>Zweiter Absatz.</p>]]></content:encoded>
</item>
<item>
  <title>Zweite Meldung</title>
  <link>https://example.com/2</link>
  <pubDate>2026-12-22T17:00:00Z</pubDate>
  <description>Nur Teaser zwei</description>
</item>
<item>
  <title>Doppelt</title>
  <link>https://example.com/1</link>
  <pubDate>Tue, 22 Dec 2026 18:00:00 +0100</pubDate>
</item>
<item>
  <title>Ohne Link</title>
</item>
</channel></rss>''';
      final items = parseFeed(xml, rssSource);
      expect(items, hasLength(2));
      expect(items.first.title, 'Erste Meldung');
      expect(items.first.id, 'test|https://example.com/1');
      expect(items.first.provider, 'test');
      expect(items.first.categories, [Category.kiTech]);
      expect(items.first.summary, 'Teaser eins');
      expect(items.first.contentHtml, contains('Volltext eins.'));
      expect(items.first.published!.toUtc(), DateTime.utc(2026, 12, 22, 17, 0));
      expect(items[1].contentHtml, isNull);
      expect(items[1].published!.toUtc(), DateTime.utc(2026, 12, 22, 17, 0));
    });

    test('liest Atom mit Link-Attribut und content', () {
      const atom = '''<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
<entry>
  <title>Atom Artikel</title>
  <link rel="alternate" href="https://example.com/atom-1"/>
  <id>tag:example.com,2026:1</id>
  <updated>2026-12-22T16:30:00Z</updated>
  <summary>Kurzfassung</summary>
  <content type="html">&lt;p&gt;Atom Volltext.&lt;/p&gt;</content>
</entry>
</feed>''';
      final items = parseFeed(atom, rssSource);
      expect(items, hasLength(1));
      expect(items.first.link, 'https://example.com/atom-1');
      expect(items.first.contentHtml, '<p>Atom Volltext.</p>');
      expect(items.first.published!.toUtc(), DateTime.utc(2026, 12, 22, 16, 30));
    });
  });

  group('Tagesschau', () {
    test('baut Detail-URL aus Artikellink', () {
      expect(
        tagesschauDetailUrl(
            'https://www.tagesschau.de/inland/innenpolitik/beispiel-100.html'),
        'https://www.tagesschau.de/api2u/inland/innenpolitik/beispiel-100.json',
      );
      expect(
        tagesschauDetailUrl('https://www.tagesschau.de/infoservices/alle-meldungen-100.html'),
        isNull,
      );
      expect(tagesschauDetailUrl('https://example.com/artikel-100.html'), isNull);
      expect(tagesschauDetailUrl('https://www.tagesschau.de/video/foo-100.html'),
          isNotNull);
    });

    test('liest content-Liste aus Detail-JSON', () {
      const json = '''{
        "content": [
          {"type": "text", "value": "<strong>Lead</strong> Erster Absatz."},
          {"type": "headline", "value": "Zwischentitel"},
          {"type": "text", "value": "Zweiter Absatz."},
          {"type": "box", "value": ""},
          {"type": "video", "value": ""},
          {"type": "quote", "value": "Ein Zitat."}
        ]
      }''';
      final blocks = tagesschauBlocks(json);
      expect(blocks.map((b) => b.type).toList(),
          ['p', 'h2', 'p', 'quote']);
      expect(blocks.first.text, 'Lead Erster Absatz.');
      expect(blocks[1].text, 'Zwischentitel');
    });
  });
}
