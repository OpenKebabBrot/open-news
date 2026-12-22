import 'models.dart';

const String kTopRuleText =
    'Die Top 10 werden ohne KI und ohne Personalisierung nur aus den geladenen '
    'Meldungen berechnet:\n\n'
    '1. Aktualität: 0–60 Punkte, linear über 48 Stunden (frisch = 60, älter als 48 h = 0).\n'
    '2. Mehrfachmeldung: 15 Punkte je zusätzlicher Quelle, die dieselbe Meldung '
    'bringt, höchstens 30 Punkte. Gleiche Meldungen werden an ähnlichen Titelwörtern '
    'erkannt und zusammengefasst.\n'
    '3. Sprache: 10 Punkte, wenn die Meldung auf Deutsch ist.\n'
    '4. Höchstens 3 Meldungen je Kategorie. Die Kategorie wird je Meldung aus '
    'Stichwörtern in Titel, Feed-Rubrik und Teaser bestimmt; ohne Treffer gilt '
    'die der Quelle.\n'
    '5. Sind weniger als 10 Meldungen frisch, werden ältere Meldungen bis 7 Tage '
    'als Lückenfüller zugelassen (0 Aktualitäts-Punkte).\n'
    '6. Bei Gleichstand steht die neuere Meldung vorn.\n\n'
    'Nicht lesbare Artikel (Paywall, Login, kein Text) verschwinden erst, nachdem '
    'du sie einmal geöffnet hast; die Markierung gilt 24 Stunden. '
    'Die Reihenfolge innerhalb einer Kategorie ist rein zeitlich.';

const _stopwords = {
  // Deutsch
  'aber', 'alle', 'allem', 'allen', 'aller', 'alles', 'also', 'andere', 'anderen',
  'auch', 'auf', 'aus', 'bei', 'beim', 'bereits', 'bin', 'bis', 'bist', 'daher',
  'dann', 'dass', 'dazu', 'dem', 'den', 'denn', 'der', 'des', 'dessen', 'die',
  'dies', 'diese', 'diesem', 'diesen', 'dieser', 'dieses', 'doch', 'dort', 'drei',
  'ein', 'eine', 'einem', 'einen', 'einer', 'eines', 'einige', 'er',
  'erst', 'es', 'etwa', 'für', 'gegen', 'gibt', 'hat', 'haben', 'hatte', 'hier',
  'hin', 'hinter', 'ich', 'ihm', 'ihn', 'ihnen', 'ihr', 'ihre', 'im', 'in', 'ist',
  'jede', 'jeden', 'jeder', 'jedes', 'jetzt', 'kann', 'kein', 'keine', 'mehr',
  'mit', 'muss', 'nach', 'nicht', 'nichts', 'noch', 'nun', 'nur', 'ob', 'oder',
  'ohne', 'sehr', 'sein', 'seine', 'seit', 'sie', 'sind', 'so', 'soll', 'sollen',
  'sondern', 'sonst', 'über', 'um', 'und', 'uns', 'unser', 'unter', 'vom', 'von',
  'vor', 'war', 'waren', 'was', 'weil', 'weiter', 'welche', 'wenn', 'wer', 'werden',
  'wie', 'wieder', 'will', 'wir', 'wird', 'wo', 'wollen', 'wurde', 'wurden', 'zu',
  'zum', 'zur', 'zwei', 'zwischen', 'sich', 'damit', 'dabei', 'davon', 'dafür',
  'darauf', 'daraus', 'durch', 'immer', 'schon', 'viele', 'viel', 'neue', 'neuen',
  'neuer', 'neues', 'jahr', 'jahre', 'jahres', 'heute', 'gestern', 'morgen',
  // Englisch
  'about', 'after', 'again', 'against', 'all', 'among', 'and', 'another',
  'are', 'around', 'because', 'been', 'before', 'being', 'between', 'both', 'but',
  'can', 'could', 'did', 'does', 'doing', 'down', 'during', 'each', 'few', 'for',
  'from', 'further', 'had', 'has', 'have', 'having', 'her', 'here', 'hers', 'him',
  'his', 'how', 'into', 'its', 'itself', 'just', 'like', 'more', 'most', 'new',
  'not', 'now', 'off', 'once', 'only', 'other', 'our', 'out', 'over', 'own',
  'same', 'she', 'should', 'some', 'such', 'than', 'that', 'the', 'their', 'them',
  'then', 'there', 'these', 'they', 'this', 'those', 'through', 'too', 'under',
  'until', 'very', 'were', 'what', 'when', 'where', 'which', 'while', 'who',
  'why', 'with', 'would', 'you', 'your', 'years', 'year', 'says', 'said',
};

List<String> titleTokens(String title) {
  final cleaned = title
      .toLowerCase()
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss');
  final tokens = cleaned
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.length >= 4 && !_stopwords.contains(w))
      .toSet()
      .toList();
  tokens.sort();
  return tokens;
}

/// Lexikalischer Dubletten-Test: gleiche Titel oder mindestens drei gemeinsame
/// signifikante Wörter, die mindestens 60 % des kürzeren Titels abdecken und
/// einen Dice-Wert von mindestens 0,8 ergeben (trennt "Zölle gegen China" von
/// "Zölle gegen Indien").
bool sameStory(String a, String b) {
  final ta = titleTokens(a);
  final tb = titleTokens(b);
  if (ta.isEmpty || tb.isEmpty) return false;
  if (ta.join(' ') == tb.join(' ')) return true;
  final setB = tb.toSet();
  var overlap = 0;
  for (final t in ta) {
    if (setB.contains(t)) overlap++;
  }
  final minLen = ta.length < tb.length ? ta.length : tb.length;
  return overlap >= 3 &&
      overlap / minLen >= 0.6 &&
      2 * overlap / (ta.length + tb.length) >= 0.8;
}

class TopStory {
  final Article main;
  final List<Article> duplicates;
  final double score;
  final double freshness;
  final int multiBonus;
  final int languageBonus;

  const TopStory({
    required this.main,
    required this.duplicates,
    required this.score,
    required this.freshness,
    required this.multiBonus,
    required this.languageBonus,
  });

  int get providerCount =>
      {main.provider, ...duplicates.map((d) => d.provider)}.length;

  List<String> get otherSources {
    final seen = {main.sourceName};
    final out = <String>[];
    for (final d in duplicates) {
      if (seen.add(d.sourceName)) out.add(d.sourceName);
    }
    return out;
  }
}

double _freshness(DateTime published, DateTime now) {
  final ageHours = now.difference(published).inMinutes / 60.0;
  if (ageHours <= 0) return 60;
  if (ageHours >= 48) return 0;
  return 60 * (1 - ageHours / 48);
}

List<TopStory> rankTop({
  required List<Article> articles,
  required DateTime now,
  int maxItems = 10,
  int maxPerCategory = 3,
}) {
  final candidates = articles.where((a) {
    final p = a.published;
    if (p == null) return false;
    final age = now.difference(p);
    return age <= const Duration(days: 7) && age >= const Duration(hours: -48);
  }).toList();

  candidates.sort((a, b) {
    final cmp = b.published!.compareTo(a.published!);
    return cmp != 0 ? cmp : a.id.compareTo(b.id);
  });

  final clusters = <List<Article>>[];
  for (final a in candidates) {
    List<Article>? target;
    for (final c in clusters) {
      // Nur gegen den neuesten Titel (Kandidaten sind nach Datum sortiert).
      if (sameStory(c.first.title, a.title)) {
        target = c;
        break;
      }
    }
    if (target != null) {
      target.add(a);
    } else {
      clusters.add([a]);
    }
  }

  final stories = <TopStory>[];
  for (final c in clusters) {
    // Neueste zuerst; bei gleichem Datum bevorzugt Deutsch als Hauptmeldung.
    c.sort((a, b) {
      final cmp = b.published!.compareTo(a.published!);
      if (cmp != 0) return cmp;
      final langCmp = (a.language == 'de' ? 0 : 1)
          .compareTo(b.language == 'de' ? 0 : 1);
      return langCmp != 0 ? langCmp : a.id.compareTo(b.id);
    });
    final main = c.first;
    final newest = c
        .map((a) => a.published!)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final distinctProviders = c.map((a) => a.provider).toSet().length;
    final multi = (distinctProviders - 1) * 15;
    final multiBonus = multi > 30 ? 30 : (multi < 0 ? 0 : multi);
    final langBonus = main.language == 'de' ? 10 : 0;
    final fresh = _freshness(newest, now);
    final score = ((fresh + multiBonus + langBonus) * 100).round() / 100.0;
    stories.add(TopStory(
      main: main,
      duplicates: c.sublist(1),
      score: score,
      freshness: (fresh * 100).round() / 100.0,
      multiBonus: multiBonus,
      languageBonus: langBonus,
    ));
  }

  stories.sort((a, b) {
    final cmp = b.score.compareTo(a.score);
    if (cmp != 0) return cmp;
    final dateCmp = b.main.published!.compareTo(a.main.published!);
    return dateCmp != 0 ? dateCmp : a.main.id.compareTo(b.main.id);
  });

  final perCategory = <Category, int>{};
  final out = <TopStory>[];
  for (final s in stories) {
    final cat = s.main.categories.isEmpty
        ? Category.deutschland
        : s.main.categories.first;
    final used = perCategory[cat] ?? 0;
    if (used >= maxPerCategory) continue;
    perCategory[cat] = used + 1;
    out.add(s);
    if (out.length >= maxItems) break;
  }
  return out;
}
