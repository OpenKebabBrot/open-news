import 'dart:convert';

enum Category { deutschland, welt, cybersecurity, kiTech, finanzen, krypto }

extension CategoryLabel on Category {
  String get label => switch (this) {
        Category.deutschland => 'Deutschland',
        Category.welt => 'Welt',
        Category.cybersecurity => 'Cybersecurity',
        Category.kiTech => 'KI & Tech',
        Category.finanzen => 'Finanzen',
        Category.krypto => 'Krypto',
      };
}

enum SourceKind { rss, tagesschau }

class FeedSource {
  final String id;
  final String provider;
  final String name;
  final String url;
  final String language;
  final List<Category> categories;
  final SourceKind kind;
  final bool feedFullText;

  const FeedSource({
    required this.id,
    required this.provider,
    required this.name,
    required this.url,
    required this.language,
    required this.categories,
    this.kind = SourceKind.rss,
    this.feedFullText = false,
  });
}

class Block {
  final String type; // p, h2, h3, li, quote
  final String text;

  const Block(this.type, this.text);

  Map<String, dynamic> toJson() => {'type': type, 'text': text};
  factory Block.fromJson(Map<String, dynamic> j) =>
      Block(j['type'] as String? ?? 'p', j['text'] as String? ?? '');
}

class Article {
  final String id;
  final String sourceId;
  final String provider;
  final String sourceName;
  final String language;
  final List<Category> categories;
  final String title;
  final String link;
  final DateTime? published;
  final String summary;
  final String? contentHtml;
  final String? imageUrl;

  const Article({
    required this.id,
    required this.sourceId,
    required this.provider,
    required this.sourceName,
    required this.language,
    required this.categories,
    required this.title,
    required this.link,
    required this.published,
    required this.summary,
    this.contentHtml,
    this.imageUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': sourceId,
        'provider': provider,
        'sourceName': sourceName,
        'language': language,
        'categories': categories.map((c) => c.name).toList(),
        'title': title,
        'link': link,
        'published': published?.toIso8601String(),
        'summary': summary,
        if (contentHtml != null) 'contentHtml': contentHtml,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };

  factory Article.fromJson(Map<String, dynamic> j) => Article(
        id: j['id'] as String,
        sourceId: j['sourceId'] as String,
        provider: j['provider'] as String? ?? j['sourceId'] as String,
        sourceName: j['sourceName'] as String,
        language: j['language'] as String? ?? 'de',
        categories: ((j['categories'] as List?) ?? const [])
            .map((n) => Category.values.firstWhere((c) => c.name == n,
                orElse: () => Category.deutschland))
            .toList(),
        title: j['title'] as String? ?? '',
        link: j['link'] as String? ?? '',
        published: j['published'] == null
            ? null
            : DateTime.tryParse(j['published'] as String),
        summary: j['summary'] as String? ?? '',
        contentHtml: j['contentHtml'] as String?,
        imageUrl: j['imageUrl'] as String?,
      );
}

String encodeJson(Object value) => const JsonEncoder.withIndent(' ').convert(value);
