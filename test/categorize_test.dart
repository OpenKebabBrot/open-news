import 'package:flutter_test/flutter_test.dart';
import 'package:news_app/categorize.dart';
import 'package:news_app/models.dart';

List<Category> cat(String title,
        {String summary = '',
        List<String> feed = const [],
        List<Category> fallback = const [Category.welt]}) =>
    categorize(
        title: title, summary: summary, feedCategories: feed, fallback: fallback);

void main() {
  test('KI-Artikel von heise zählt als KI & Tech, nicht als Cybersecurity', () {
    final c = cat('OpenAI stellt neues Sprachmodell vor',
        fallback: [Category.kiTech, Category.cybersecurity]);
    expect(c.first, Category.kiTech);
    expect(c, isNot(contains(Category.cybersecurity)));
  });

  test('Sicherheitslücke wird Cybersecurity, auch bei Tech-Quelle', () {
    expect(
        cat('Kritische Sicherheitslücke in Router entdeckt',
                fallback: [Category.kiTech])
            .first,
        Category.cybersecurity);
  });

  test('Wissenschaft ohne Stichwort bleibt beim Quellen-Rückfall', () {
    expect(cat('Warum der Große Bär gerade besonders gut zu sehen ist'),
        [Category.welt]);
    expect(cat('ESA-Mission: Wozu der neue Satellit gebraucht wird'),
        [Category.welt]);
  });

  test('Feed-Rubrik zählt doppelt, einzelner Teaser-Treffer reicht nicht', () {
    expect(cat('Neue Regeln', feed: ['Bitcoin']).first, Category.krypto);
    expect(cat('Neue Regeln', summary: 'Es geht um Aktien.'), [Category.welt]);
    expect(cat('Neue Regeln', summary: 'Aktien, Börse und Zinsen.').first,
        Category.finanzen);
  });

  test('Kürzel nur als ganzes Wort', () {
    expect(cat('Kinder spielen im Mai im Park'), [Category.welt]);
    expect(cat('Neue KI-Regeln der EU').first, Category.kiTech);
  });

  test('Krypto und Finanzen: bester zuerst', () {
    final c = cat('Bitcoin fällt unter 90.000 Dollar');
    expect(c.first, Category.krypto);
  });
}
