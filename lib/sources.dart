import 'models.dart';

/// Quellenliste. Politisch eher links, keine Bild, kein Reddit.
/// Deutsch ist Hauptsprache, Englisch ergänzt.
const List<FeedSource> kSources = [
  // tagesschau: Volltext über api2u-Detail-JSON, pro Ressort ein RSS-Feed.
  FeedSource(
    id: 'tagesschau-deutschland',
    provider: 'tagesschau',
    name: 'tagesschau',
    url: 'https://www.tagesschau.de/inland/index~rss2.xml',
    language: 'de',
    categories: [Category.deutschland],
    kind: SourceKind.tagesschau,
  ),
  FeedSource(
    id: 'tagesschau-welt',
    provider: 'tagesschau',
    name: 'tagesschau',
    url: 'https://www.tagesschau.de/ausland/index~rss2.xml',
    language: 'de',
    categories: [Category.welt],
    kind: SourceKind.tagesschau,
  ),
  FeedSource(
    id: 'tagesschau-technik',
    provider: 'tagesschau',
    name: 'tagesschau',
    url: 'https://www.tagesschau.de/wissen/technologie/index~rss2.xml',
    language: 'de',
    categories: [Category.kiTech],
    kind: SourceKind.tagesschau,
  ),
  FeedSource(
    id: 'tagesschau-wirtschaft',
    provider: 'tagesschau',
    name: 'tagesschau',
    url: 'https://www.tagesschau.de/wirtschaft/index~rss2.xml',
    language: 'de',
    categories: [Category.finanzen],
    kind: SourceKind.tagesschau,
  ),

  // Deutsche Quellen mit Volltext im Feed
  FeedSource(
    id: 'netzpolitik',
    provider: 'netzpolitik.org',
    name: 'netzpolitik.org',
    url: 'https://netzpolitik.org/feed/',
    language: 'de',
    categories: [Category.cybersecurity, Category.kiTech, Category.deutschland],
    feedFullText: true,
  ),
  FeedSource(
    id: 'lobbycontrol',
    provider: 'LobbyControl',
    name: 'LobbyControl',
    url: 'https://www.lobbycontrol.de/feed/',
    language: 'de',
    categories: [Category.deutschland, Category.finanzen],
    feedFullText: true,
  ),
  FeedSource(
    id: 'bitcoinblog',
    provider: 'BitcoinBlog',
    name: 'BitcoinBlog.de',
    url: 'https://bitcoinblog.de/feed/',
    language: 'de',
    categories: [Category.krypto],
    feedFullText: true,
  ),

  // Deutsche Quellen mit Teaser-Feeds: Volltext on demand per Extraktion
  FeedSource(
    id: 'taz',
    provider: 'taz',
    name: 'taz',
    url: 'https://taz.de/!p4608;rss/',
    language: 'de',
    categories: [Category.deutschland, Category.welt],
  ),
  FeedSource(
    id: 'nd',
    provider: 'nd',
    name: 'nd',
    url: 'https://www.nd-aktuell.de/rss/aktuell.php',
    language: 'de',
    categories: [Category.deutschland, Category.welt],
  ),
  FeedSource(
    id: 'heise',
    provider: 'heise',
    name: 'heise online',
    url: 'https://www.heise.de/rss/heise-atom.xml',
    language: 'de',
    categories: [Category.cybersecurity, Category.kiTech],
  ),
  FeedSource(
    id: 'freitag',
    provider: 'Der Freitag',
    name: 'Der Freitag',
    url: 'https://www.freitag.de/feed',
    language: 'de',
    categories: [Category.deutschland, Category.welt],
  ),
  FeedSource(
    id: 'correctiv',
    provider: 'Correctiv',
    name: 'Correctiv',
    url: 'https://correctiv.org/feed/',
    language: 'de',
    categories: [Category.deutschland],
  ),

  // Englisch ergänzend
  FeedSource(
    id: 'conversation',
    provider: 'The Conversation',
    name: 'The Conversation',
    url: 'https://theconversation.com/articles.atom',
    language: 'en',
    categories: [Category.welt, Category.kiTech, Category.finanzen],
    feedFullText: true,
  ),
  FeedSource(
    id: 'verge',
    provider: 'The Verge',
    name: 'The Verge',
    url: 'https://www.theverge.com/rss/index.xml',
    language: 'en',
    categories: [Category.kiTech],
    feedFullText: true,
  ),
  FeedSource(
    id: 'krebs',
    provider: 'Krebs on Security',
    name: 'Krebs on Security',
    url: 'https://krebsonsecurity.com/feed/',
    language: 'en',
    categories: [Category.cybersecurity],
    feedFullText: true,
  ),
  FeedSource(
    id: 'schneier',
    provider: 'Schneier on Security',
    name: 'Schneier on Security',
    url: 'https://www.schneier.com/feed/atom/',
    language: 'en',
    categories: [Category.cybersecurity],
    feedFullText: true,
  ),
  FeedSource(
    id: 'dlnews',
    provider: 'DL News',
    name: 'DL News',
    url: 'https://www.dlnews.com/arc/outboundfeeds/rss/',
    language: 'en',
    categories: [Category.krypto],
    feedFullText: true,
  ),
  FeedSource(
    id: 'unchained',
    provider: 'Unchained',
    name: 'Unchained',
    url: 'https://unchainedcrypto.com/feed/',
    language: 'en',
    categories: [Category.krypto],
    feedFullText: true,
  ),
];

FeedSource? sourceById(String id) {
  for (final s in kSources) {
    if (s.id == id) return s;
  }
  return null;
}
