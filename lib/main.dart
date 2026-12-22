import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'fetch.dart';
import 'models.dart';
import 'ranker.dart';
import 'store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NewsApp());
}

class NewsApp extends StatefulWidget {
  const NewsApp({super.key});

  @override
  State<NewsApp> createState() => _NewsAppState();
}

class _NewsAppState extends State<NewsApp> {
  final NewsStore _store = NewsStore();

  @override
  void initState() {
    super.initState();
    unawaited(_store.init());
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nachrichten',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: HomeShell(store: _store),
    );
  }
}

ThemeData _buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF1E4E58),
    brightness: brightness,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final background = brightness == Brightness.light
      ? const Color(0xFFF7F6F2)
      : const Color(0xFF111514);
  final surface = brightness == Brightness.light
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF181D1C);
  return base.copyWith(
    scaffoldBackgroundColor: background,
    colorScheme: scheme.copyWith(surface: surface),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurfaceVariant,
      indicatorColor: scheme.primary,
      dividerColor: Colors.transparent,
      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      unselectedLabelStyle:
          const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.onSurface.withValues(alpha: 0.10),
      thickness: 1,
      space: 1,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ),
  );
}

String _two(int n) => n.toString().padLeft(2, '0');

String formatDateTime(DateTime? d) {
  if (d == null) return '';
  return '${_two(d.day)}.${_two(d.month)}.${d.year}, ${_two(d.hour)}:${_two(d.minute)}';
}

String relativeTime(DateTime? d) {
  if (d == null) return '';
  final now = DateTime.now();
  final diff = now.difference(d);
  if (diff.isNegative || diff.inMinutes < 1) return 'gerade eben';
  if (diff.inMinutes < 60) return 'vor ${diff.inMinutes} Min.';
  if (diff.inHours < 24) return 'vor ${diff.inHours} Std.';
  return '${_two(d.day)}.${_two(d.month)}.${d.year}';
}

String languageLabel(String lang) => lang == 'de' ? 'Deutsch' : 'Englisch';

class HomeShell extends StatelessWidget {
  final NewsStore store;
  const HomeShell({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final tabs = <String>['Top 10', ...Category.values.map((c) => c.label)];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Nachrichten'),
          actions: [
            ListenableBuilder(
              listenable: store,
              builder: (context, _) => store.refreshing
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Aktualisieren',
                      onPressed: () => unawaited(store.refreshAll(force: true)),
                      icon: const Icon(Icons.refresh),
                    ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tabs: [for (final t in tabs) Tab(text: t, height: 44)],
            ),
          ),
        ),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            if (store.initError != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                      'Start fehlgeschlagen: ${store.initError}\nBitte App neu starten.',
                      textAlign: TextAlign.center),
                ),
              );
            }
            if (!store.initialized) {
              return const Center(child: CircularProgressIndicator());
            }
            return Column(
              children: [
                if (store.refreshing) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: TabBarView(
                    children: [
                      TopTenView(store: store),
                      for (final c in Category.values)
                        CategoryView(store: store, category: c),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class TopTenView extends StatelessWidget {
  final NewsStore store;
  const TopTenView({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stories = store.topStories();
    final failures = store.failuresFor(null);
    final updated = store.lastUpdated;

    return RefreshIndicator(
      onRefresh: () => store.refreshAll(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        updated == null
                            ? 'Regelbasiert, ohne KI'
                            : 'Regelbasiert, ohne KI · Stand ${relativeTime(updated)}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => _showRuleDialog(context),
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: const Text('So wird gewählt'),
                    ),
                  ],
                ),
                if (failures.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: _FailureStrip(failures: failures),
                  ),
              ],
            ),
          ),
          if (stories.isEmpty)
            const _EmptyState(
              text: 'Noch keine Meldungen geladen.\nZum Aktualisieren nach unten ziehen.',
            )
          else
            for (var i = 0; i < stories.length; i++) ...[
              _TopStoryTile(
                store: store,
                rank: i + 1,
                story: stories[i],
                onTap: () => _openArticle(context, store, stories[i].main),
              ),
              if (i < stories.length - 1)
                const Divider(indent: 18, endIndent: 18),
            ],
        ],
      ),
    );
  }
}

void _showRuleDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('So entsteht die Top 10'),
      content: const SingleChildScrollView(child: Text(kTopRuleText)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Schließen'),
        ),
      ],
    ),
  );
}

class _TopStoryTile extends StatelessWidget {
  final NewsStore store;
  final int rank;
  final TopStory story;
  final VoidCallback onTap;

  const _TopStoryTile({
    required this.store,
    required this.rank,
    required this.story,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = story.main;
    final others = story.otherSources;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$rank',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${a.sourceName} · ${relativeTime(a.published)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  if (others.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Auch bei: ${others.join(', ')}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (a.imageUrl != null)
              _NewsImage(store: store, url: a.imageUrl!, size: 76),
          ],
        ),
      ),
    );
  }
}

class CategoryView extends StatelessWidget {
  final NewsStore store;
  final Category category;
  const CategoryView({super.key, required this.store, required this.category});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final articles = store.articlesFor(category);
    final failures = store.failuresFor(category);

    return RefreshIndicator(
      onRefresh: () => store.refreshAll(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${articles.length} Meldungen, neueste zuerst',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                if (failures.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _FailureStrip(failures: failures),
                  ),
              ],
            ),
          ),
          if (articles.isEmpty)
            const _EmptyState(
              text: 'Keine Meldungen in dieser Kategorie.\nZum Aktualisieren nach unten ziehen.',
            )
          else
            for (var i = 0; i < articles.length; i++) ...[
              _ArticleTile(
                store: store,
                article: articles[i],
                onTap: () => _openArticle(context, store, articles[i]),
              ),
              if (i < articles.length - 1)
                const Divider(indent: 18, endIndent: 18),
            ],
        ],
      ),
    );
  }
}

class _ArticleTile extends StatelessWidget {
  final NewsStore store;
  final Article article;
  final VoidCallback onTap;
  const _ArticleTile(
      {required this.store, required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 13, 18, 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${article.sourceName} · ${relativeTime(article.published)} · ${languageLabel(article.language)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (article.imageUrl != null)
              _NewsImage(store: store, url: article.imageUrl!, size: 76),
          ],
        ),
      ),
    );
  }
}

/// Lädt das Bild über den Store (Adresssperre, Größengrenze, Cache). Bei
/// jedem Fehler verschwindet es still. [size] = Kantenlänge der Vorschau,
/// ohne Angabe: volle Breite (Artikelseite).
class _NewsImage extends StatefulWidget {
  final NewsStore store;
  final String url;
  final double? size;
  const _NewsImage({required this.store, required this.url, this.size});

  @override
  State<_NewsImage> createState() => _NewsImageState();
}

class _NewsImageState extends State<_NewsImage> {
  late final Future<Uint8List?> _bytes = widget.store.imageFor(widget.url);

  @override
  Widget build(BuildContext context) {
    final thumb = widget.size != null;
    final width = widget.size ?? double.infinity;
    final height = widget.size ?? 200.0;
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Container(
            width: width,
            height: height,
            margin: EdgeInsets.only(left: thumb ? 12 : 0, bottom: thumb ? 0 : 14),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(6),
            ),
          );
        }
        final bytes = snap.data;
        if (bytes == null) return const SizedBox.shrink();
        return Container(
          margin: EdgeInsets.only(left: thumb ? 12 : 0, bottom: thumb ? 0 : 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.memory(
              bytes,
              width: width,
              height: height,
              fit: BoxFit.cover,
              cacheWidth: thumb ? 200 : 1000,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}

class _FailureStrip extends StatelessWidget {
  final List<(String, String)> failures;
  const _FailureStrip({required this.failures});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = failures.map((f) => '${f.$1} (${f.$2})').join(', ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline,
              size: 18, color: theme.colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Quelle nicht erreichbar: $text',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String text;
  const _EmptyState({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 48, 18, 48),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.5),
        ),
      ),
    );
  }
}

void _openArticle(BuildContext context, NewsStore store, Article article) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ArticlePage(store: store, article: article),
    ),
  );
}

class ArticlePage extends StatefulWidget {
  final NewsStore store;
  final Article article;
  const ArticlePage({super.key, required this.store, required this.article});

  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({bool force = false}) async {
    setState(() => _error = null);
    try {
      await widget.store.loadFullText(widget.article, force: force);
    } catch (e) {
      if (mounted) setState(() => _error = shortError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = widget.article;
    return Scaffold(
      appBar: AppBar(
        title: Text(a.sourceName, style: const TextStyle(fontSize: 16)),
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final body = widget.store.bodyFor(a.id);
          final loading = widget.store.isLoadingBody(a.id);
          if (_error != null) {
            return _MessageView(
              message: 'Volltext konnte nicht geladen werden.\n$_error',
              actionLabel: 'Erneut versuchen',
              onAction: () => _load(force: true),
            );
          }
          if (body?.unreadable == true) {
            return _MessageView(
              message: 'Dieser Artikel ist nicht im Volltext lesbar.\n${body?.reason ?? ''}',
              actionLabel: 'Erneut versuchen',
              onAction: () => _load(force: true),
            );
          }
          if (body == null || body.blocks.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading) const CircularProgressIndicator(),
                  const SizedBox(height: 14),
                  Text(
                    loading ? 'Volltext wird geladen…' : 'Kein Volltext geladen.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            );
          }
          final words = body.blocks
              .fold<int>(0, (sum, b) => sum + b.text.split(RegExp(r'\s+')).length);
          final minutes = (words / 200).ceil().clamp(1, 999);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Text(
                '${a.sourceName} · ${languageLabel(a.language)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              SelectableText(
                a.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${formatDateTime(a.published)} · ca. $minutes Min. Lesezeit',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(),
              ),
              if (a.imageUrl != null)
                _NewsImage(store: widget.store, url: a.imageUrl!),
              for (final b in body.blocks) _BlockView(block: b),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(),
              ),
              Text(
                'Quelle: ${a.sourceName}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              SelectableText(
                a.link,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BlockView extends StatelessWidget {
  final Block block;
  const _BlockView({required this.block});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 17.5,
      height: 1.6,
    );
    switch (block.type) {
      case 'h2':
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 8),
          child: SelectableText(
            block.text,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
          ),
        );
      case 'h3':
        return Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 6),
          child: SelectableText(
            block.text,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
          ),
        );
      case 'li':
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 18,
                child: Text('•', style: bodyStyle),
              ),
              Expanded(child: SelectableText(block.text, style: bodyStyle)),
            ],
          ),
        );
      case 'quote':
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: theme.colorScheme.primary, width: 3),
            ),
          ),
          child: SelectableText(
            block.text,
            style: bodyStyle?.copyWith(
              fontStyle: FontStyle.italic,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        );
      default:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SelectableText(block.text, style: bodyStyle),
        );
    }
  }
}

class _MessageView extends StatelessWidget {
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  const _MessageView({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
