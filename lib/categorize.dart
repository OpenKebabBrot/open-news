import 'models.dart';

// Stichwortregeln je Kategorie. Treffer am Wortanfang (Zusammensetzungen wie
// "Aktienmarkt" zählen), Kürzel wie "KI" nur als ganzes Wort.
// shortcut: Treffer am Wortende ("Staatsanleihe") fehlen, bei Bedarf ergänzen.
final Map<Category, RegExp> _rules = {
  Category.cybersecurity: _re([
    r'sicherheitsl', r'sicherheitsupdate', r'schwachstelle', r'hacker', r'gehackt',
    r'hack(?:s|ed|ing)?\b', r'cyber', r'ransomware', r'malware', r'phishing',
    r'datenleck', r'datenpanne', r'exploit', r'zero-day', r'vulnerab', r'breach',
    r'botnet', r'trojaner', r'spyware', r'ddos', r'verschl[uü]ssel', r'encrypt',
    r'cve-\d', r'2fa\b', r'passkey', r'staatstrojaner', r'bsi\b',
  ]),
  Category.kiTech: _re([
    r'ki\b', r'ai\b', r'k[uü]nstliche intelligenz', r'artificial intelligence',
    r'openai', r'chatgpt', r'anthropic', r'llm', r'sprachmodell', r'chatbot',
    r'machine learning', r'maschinelles lernen', r'halbleiter', r'chips?\b',
    r'smartphone', r'software', r'google', r'apple\b', r'microsoft', r'nvidia',
    r'computer', r'quantencomputer', r'roboter', r'robot', r'algorithm',
    r'internet', r'\bapp\b', r'\bapps\b', r'android', r'\bios\b',
  ]),
  Category.finanzen: _re([
    r'aktie', r'b[oö]rse', r'dax\b', r'dow jones', r'nasdaq', r'wall street',
    r'anleihe', r'zins', r'inflation', r'konjunktur', r'wirtschaft', r'ezb\b',
    r'notenbank', r'bundesbank', r'\bfed\b', r'etf', r'fonds', r'kredit',
    r'schulden', r'insolvenz', r'dividende', r'steuer', r'[oö]konom',
    r'stocks?\b', r'shares\b', r'interest rate', r'central bank', r'economy',
    r'rezession', r'quartalszahlen',
  ]),
  Category.krypto: _re([
    r'bitcoin', r'btc\b', r'ethereum', r'krypto', r'crypto', r'blockchain',
    r'stablecoin', r'token', r'\bnft', r'defi\b', r'solana', r'binance',
    r'coinbase', r'altcoin', r'\beth\b', r'mica\b', r'\bxrp\b',
  ]),
};

RegExp _re(List<String> words) {
  // Wortanfang: kein Buchstabe/Ziffer davor. Muster mit eigenem \b bleiben wie sie sind.
  return RegExp('(?<![a-z0-9äöüß])(?:${words.join('|')})',
      caseSensitive: false);
}

int _hits(RegExp re, String text) => re.allMatches(text).length;

/// Kategorien eines Artikels: Stichwörter in Titel und Feed-Kategorien zählen
/// doppelt, Stichwörter im Teaser einfach. Mindestens 2 Punkte nötig, sonst
/// gilt die Quelle als Rückfall. Mehrere Treffer nur, wenn sie mindestens halb
/// so stark sind wie der beste.
List<Category> categorize({
  required String title,
  required String summary,
  required List<String> feedCategories,
  required List<Category> fallback,
}) {
  final strong = '$title ${feedCategories.join(' ')}';
  final scores = <Category, int>{};
  for (final e in _rules.entries) {
    final s = 2 * _hits(e.value, strong) + _hits(e.value, summary);
    if (s >= 2) scores[e.key] = s;
  }
  if (scores.isEmpty) return fallback;
  final ranked = scores.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.index.compareTo(b.key.index);
    });
  final top = ranked.first.value;
  return [
    for (final r in ranked)
      if (r.value * 2 >= top) r.key,
  ];
}
