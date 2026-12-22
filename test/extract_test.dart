import 'package:flutter_test/flutter_test.dart';
import 'package:news_app/extract.dart';

String _articleHtml(String body) => '''
<!doctype html>
<html><head><title>Test</title>
<script>alert("x")</script><style>.x{color:red}</style></head>
<body>
<header><nav>Startseite Politik Sport</nav></header>
<article>
<h1>Ein Titel</h1>
$body
</article>
<aside>Werbung und Randspalte mit vielen Wörtern</aside>
<footer>Impressum Datenschutz</footer>
</body></html>
''';

String _longText(String word, int times) =>
    List.filled(times, '$word steht hier im Absatz und erklärt den Zusammenhang.').join(' ');

void main() {
  group('HTML zu Blöcken', () {
    test('erkennt Überschrift, Absatz, Liste und Zitat', () {
      final blocks = htmlToBlocks('''
<h2>Zwischentitel</h2>
<p>Ein <strong>fetter</strong> Satz mit <a href="/x">Link</a> &amp; Umlauten.</p>
<ul><li>Erster Punkt</li><li>Zweiter Punkt</li></ul>
<blockquote>Ein Zitat</blockquote>
<script>bad()</script>
''');
      expect(blocks.map((b) => b.type).toList(), ['h2', 'p', 'li', 'li', 'quote']);
      expect(blocks[1].text, 'Ein fetter Satz mit Link & Umlauten.');
      expect(blocks.last.text, 'Ein Zitat');
    });

    test('entfernt Skripte und leere Blöcke', () {
      final blocks = htmlToBlocks('<p>Text</p><script>alert(1)</script><p>   </p>');
      expect(blocks, hasLength(1));
      expect(blocks.first.text, 'Text');
    });

    test('plainTextFromHtml entfernt Markup', () {
      expect(plainTextFromHtml('<p>Hallo <b>Welt</b></p>'), 'Hallo Welt');
    });
  });

  group('Artikel-Extraktion', () {
    test('wählt den Artikeltext statt Navigation und Sidebar', () {
      final html = _articleHtml('''
<p>${_longText('Absatz', 12)}</p>
<p>${_longText('Zweiter', 8)}</p>
''');
      final result = extractArticle(html, Uri.parse('https://example.com/a'));
      expect(result.ok, isTrue);
      expect(result.paywall, isFalse);
      expect(result.textLength, greaterThan(400));
      final text = result.blocks.map((b) => b.text).join(' ');
      expect(text, contains('Absatz steht hier'));
      expect(text, isNot(contains('Startseite')));
      expect(text, isNot(contains('Werbung')));
      expect(text, isNot(contains('alert')));
    });

    test('zu kurzer Text gilt als nicht lesbar', () {
      final html = _articleHtml('<p>Nur ein Satz.</p>');
      final result = extractArticle(html, Uri.parse('https://example.com/a'));
      expect(result.ok, isFalse);
      expect(result.reason, isNotNull);
    });

    test('Paywall-Hinweis mit wenig Text wird als nicht lesbar erkannt', () {
      final html = _articleHtml('''
<p>${_longText('Anfang', 2)}</p>
<p>Jetzt weiterlesen mit dem Abo.</p>
''');
      final result = extractArticle(html, Uri.parse('https://example.com/a'));
      expect(result.paywall, isTrue);
      expect(result.ok, isFalse);
    });

    test('langer Artikel mit Paywall-Hinweis bleibt lesbar', () {
      final html = _articleHtml('''
<p>${_longText('Absatz', 30)}</p>
<p>Jetzt weiterlesen mit dem Newsletter.</p>
''');
      final result = extractArticle(html, Uri.parse('https://example.com/a'));
      expect(result.paywall, isFalse);
      expect(result.ok, isTrue);
    });

    test('Cookie-/JavaScript-Wand gilt als nicht lesbar', () {
      final html = _articleHtml('''
<p>Willkommen auf Golem.de!</p>
<h2>Cookies zustimmen</h2>
<p>Besuchen Sie Golem.de wie gewohnt mit Werbung und Tracking, indem Sie der Nutzung aller Cookies zustimmen.</p>
<p>Um der Nutzung von Golem.de mit Cookies zustimmen zu können, müssen Cookies in Ihrem Browser aktiviert sein.</p>
''');
      final result = extractArticle(html, Uri.parse('https://example.com/a'));
      expect(result.ok, isFalse);
      expect(result.reason, 'Cookie- oder JavaScript-Wand');
    });

    test('Seite ohne article-Tag nutzt den textreichsten Container', () {
      final html = '''
<html><body>
<div class="menu"><a href="/a">Menü A</a> <a href="/b">Menü B</a></div>
<div class="post-content">
  <p>${_longText('Inhalt', 12)}</p>
  <p>${_longText('Mehr', 6)}</p>
</div>
<div class="sidebar"><p>Kurzer Teaser</p></div>
</body></html>
''';
      final result = extractArticle(html, Uri.parse('https://example.com/b'));
      expect(result.ok, isTrue);
      expect(result.blocks.map((b) => b.text).join(' '), contains('Inhalt steht hier'));
      expect(result.blocks.map((b) => b.text).join(' '), isNot(contains('Menü A')));
    });
  });
}
