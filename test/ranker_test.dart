import 'package:flutter_test/flutter_test.dart';
import 'package:news_app/models.dart';
import 'package:news_app/ranker.dart';

Article makeArticle(
  String id,
  String title, {
  Category category = Category.welt,
  DateTime? published,
  String provider = 'provider',
  String source = 'Quelle',
  String language = 'de',
}) {
  return Article(
    id: id,
    sourceId: id,
    provider: provider,
    sourceName: source,
    language: language,
    categories: [category],
    title: title,
    link: 'https://example.com/$id',
    published: published,
    summary: '',
  );
}

void main() {
  final now = DateTime(2026, 12, 22, 12, 0);

  group('Dubletten', () {
    test('erkennt ähnliche Titel', () {
      expect(
        sameStory(
          'Unverständnis nach AfD-Verbots-Absage von Kanzler Merz',
          'Kritik an Kanzler Merz nach AfD-Verbots-Absage',
        ),
        isTrue,
      );
      expect(
        sameStory('Solarpark in Bayern genehmigt', 'Rheinbrücke nach Unfall gesperrt'),
        isFalse,
      );
      expect(sameStory('Der und die', 'Das und der'), isFalse);
    });

    test('trennt ähnliche, aber verschiedene Meldungen', () {
      for (final p in [
        ['Trump verhängt Zölle gegen China', 'Trump verhängt Zölle gegen Indien'],
        [
          'Bitcoin Kurs steigt über 100.000 Dollar',
          'Bitcoin Kurs fällt unter 90.000 Dollar'
        ],
        ['Bundestag beschließt Haushalt 2026', 'Bundestag beschließt Rentenpaket'],
      ]) {
        expect(sameStory(p[0], p[1]), isFalse, reason: p.join(' / '));
      }
    });

    test('erkennt echte Dubletten mit drei gemeinsamen Wörtern', () {
      expect(
        sameStory('Bundesregierung beschließt Rentenpaket nach langem Streit',
            'Rentenpaket: Bundesregierung beschließt Reform nach Streit'),
        isTrue,
      );
    });

    test('gleicher Titel gilt als Dublette', () {
      expect(sameStory('Neue Regeln für KI', 'Neue Regeln für KI'), isTrue);
    });
  });

  group('Top 10 Ranking', () {
    test('Mehrfachmeldung bündelt Quellen und vergibt Bonus', () {
      final articles = [
        makeArticle('a1', 'Unverständnis nach AfD-Verbots-Absage von Kanzler Merz',
            category: Category.deutschland,
            published: now.subtract(const Duration(hours: 1)),
            provider: 'tagesschau',
            source: 'tagesschau'),
        makeArticle('a2', 'Kritik an Kanzler Merz nach AfD-Verbots-Absage',
            category: Category.deutschland,
            published: now.subtract(const Duration(hours: 2)),
            provider: 'taz',
            source: 'taz'),
        for (final t in [
          'Rheinbrücke nach Unfall gesperrt',
          'Solarpark in Bayern genehmigt',
          'Haushalt im Parlament beschlossen',
          'Zugverkehr am Wochenende eingeschränkt',
        ])
          makeArticle('x$t', t,
              published: now.subtract(const Duration(hours: 2)),
              provider: 'p$t'),
      ];

      final top = rankTop(articles: articles, now: now);
      final story = top.first;
      expect(story.main.id, 'a1');
      expect(story.duplicates.map((d) => d.id), ['a2']);
      expect(story.providerCount, 2);
      expect(story.otherSources, ['taz']);
      expect(story.multiBonus, 15);
      expect(story.languageBonus, 10);
      expect(story.freshness, closeTo(58.75, 0.01));
      expect(story.score, closeTo(83.75, 0.01));
    });

    test('drei Quellen geben höchstens 30 Bonuspunkte, Englisch keinen Sprachbonus', () {
      const title = 'Major security breach reported';
      final articles = [
        makeArticle('e1', title,
            category: Category.cybersecurity,
            published: now.subtract(const Duration(hours: 1)),
            provider: 'p1',
            language: 'en'),
        makeArticle('e2', title,
            category: Category.cybersecurity,
            published: now.subtract(const Duration(hours: 1)),
            provider: 'p2',
            language: 'en'),
        makeArticle('e3', title,
            category: Category.cybersecurity,
            published: now.subtract(const Duration(hours: 1)),
            provider: 'p3',
            language: 'en'),
      ];
      final top = rankTop(articles: articles, now: now);
      expect(top, hasLength(1));
      expect(top.first.multiBonus, 30);
      expect(top.first.languageBonus, 0);
      expect(top.first.providerCount, 3);
      expect(top.first.duplicates, hasLength(2));
    });

    test('höchstens drei Meldungen je Kategorie', () {
      final articles = <Article>[
        for (final w in ['Haushalt', 'Renten', 'Bahn', 'Klima', 'Polizei'])
          makeArticle('d$w', '$w im Bundestag',
              category: Category.deutschland,
              published: now.subtract(const Duration(hours: 1)),
              provider: 'd$w'),
        for (final w in ['Rheinbrücke', 'Solarpark', 'Hafen'])
          makeArticle('w$w', '$w Weltmeldung',
              category: Category.welt,
              published: now.subtract(const Duration(hours: 1)),
              provider: 'w$w'),
        for (final w in ['Bottnetz', 'Phishingwelle', 'Datenleck'])
          makeArticle('c$w', '$w Sicherheitsmeldung',
              category: Category.cybersecurity,
              published: now.subtract(const Duration(hours: 1)),
              provider: 'c$w'),
        for (final w in ['Sprachmodell', 'Chipfabrik', 'Roboter'])
          makeArticle('k$w', '$w Technikmeldung',
              category: Category.kiTech,
              published: now.subtract(const Duration(hours: 1)),
              provider: 'k$w'),
        for (final w in ['Leitzins', 'Inflationsrate', 'Anleihen'])
          makeArticle('f$w', '$w Finanzmeldung',
              category: Category.finanzen,
              published: now.subtract(const Duration(hours: 1)),
              provider: 'f$w'),
      ];
      final top = rankTop(articles: articles, now: now);
      expect(top, hasLength(10));
      final deutschland =
          top.where((s) => s.main.categories.first == Category.deutschland).length;
      expect(deutschland, lessThanOrEqualTo(3));
    });

    test('ältere Meldungen füllen nur Lücken und > 7 Tage fallen raus', () {
      final articles = <Article>[
        makeArticle('fresh1', 'Rheinbrücke nach Unfall gesperrt',
            category: Category.welt,
            published: now.subtract(const Duration(hours: 1))),
        makeArticle('fresh2', 'Solarpark in Bayern genehmigt',
            category: Category.kiTech,
            published: now.subtract(const Duration(hours: 1))),
        for (final w in ['Haushalt', 'Renten', 'Bahn', 'Klima', 'Polizei'])
          makeArticle('old$w', '$w Meldung',
              category: Category.values[w.length % Category.values.length],
              published: now.subtract(const Duration(days: 3)),
              provider: 'old$w'),
        makeArticle('tooold', 'Uralte Meldung Nummer eins',
            published: now.subtract(const Duration(days: 8)),
            provider: 'tooold'),
      ];
      final top = rankTop(articles: articles, now: now);
      expect(top.map((s) => s.main.id), isNot(contains('tooold')));
      expect(top, hasLength(7));
      expect(top.first.freshness, greaterThan(0));
      expect(top.last.freshness, 0);
    });

    test('neuere Meldung steht bei sonst gleichen Bedingungen vorn', () {
      final articles = [
        makeArticle('alt', 'Rheinbrücke nach Unfall gesperrt',
            published: now.subtract(const Duration(hours: 10)), provider: 'a'),
        makeArticle('neu', 'Solarpark in Bayern genehmigt',
            published: now.subtract(const Duration(hours: 1)), provider: 'b'),
      ];
      final top = rankTop(articles: articles, now: now);
      expect(top.first.main.id, 'neu');
    });
  });
}
