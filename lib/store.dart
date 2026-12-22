import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' hide Category;
import 'package:path_provider/path_provider.dart';

import 'fetch.dart';
import 'fulltext.dart';
import 'models.dart';
import 'ranker.dart';
import 'sources.dart';

class SourceState {
  DateTime? fetchedAt;
  String? error;
  List<Article> articles = [];
}

class BodyState {
  final List<Block> blocks;
  final bool unreadable;
  final String? reason;
  final DateTime at;

  const BodyState({
    required this.blocks,
    required this.unreadable,
    required this.reason,
    required this.at,
  });
}

class NewsStore extends ChangeNotifier {
  final Map<String, SourceState> sources = {
    for (final s in kSources) s.id: SourceState(),
  };
  final Map<String, BodyState> bodies = {};
  final Set<String> loadingBodies = {};
  final List<DateTime> _tagesschauCalls = [];
  bool refreshing = false;
  bool initialized = false;
  String? initError;
  Directory? _cacheDir;

  static const int tagesschauHourlyLimit = 55; // Sicherheitsabstand zu 60/h

  static const bodyMaxAge = Duration(days: 14);
  static const unreadableMaxAge = Duration(hours: 24);

  Future<void> init() async {
    try {
      await _init();
    } catch (e) {
      initError = shortError(e);
      notifyListeners();
    }
  }

  Future<void> _init() async {
    final base = await getApplicationDocumentsDirectory();
    _cacheDir = Directory('${base.path}/news_cache');
    await _cacheDir!.create(recursive: true);
    await _loadFeeds();
    await _loadBodies();
    if (_pruneBodies()) await _saveBodies();
    await _loadTagesschauCalls();
    initialized = true;
    notifyListeners();
    DateTime? newest;
    for (final st in sources.values) {
      final f = st.fetchedAt;
      if (f != null && (newest == null || f.isAfter(newest))) newest = f;
    }
    if (newest == null ||
        DateTime.now().difference(newest) > const Duration(minutes: 30)) {
      unawaited(refreshAll());
    }
  }

  File _file(String name) => File('${_cacheDir!.path}/$name');

  Future<void> _writeJson(String name, Object data) async {
    final file = _file(name);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(encodeJson(data));
    if (await file.exists()) await file.delete();
    await tmp.rename(file.path);
  }

  Future<void> _loadFeeds() async {
    final file = _file('feeds.json');
    if (!await file.exists()) return;
    try {
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      for (final entry in data.entries) {
        final st = sources[entry.key];
        if (st == null) continue;
        final m = entry.value as Map<String, dynamic>;
        st.fetchedAt = DateTime.tryParse(m['fetchedAt'] as String? ?? '');
        st.error = m['error'] as String?;
        st.articles = ((m['articles'] as List?) ?? const [])
            .map((e) => Article.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      // Beschädigter Cache wird ignoriert und neu geladen.
    }
  }

  Future<void> _saveFeeds() async {
    if (_cacheDir == null) return;
    await _writeJson('feeds.json', {
      for (final e in sources.entries)
        e.key: {
          'fetchedAt': e.value.fetchedAt?.toIso8601String(),
          'error': e.value.error,
          'articles': e.value.articles.map((a) => a.toJson()).toList(),
        },
    });
  }

  Future<void> _loadBodies() async {
    final file = _file('bodies.json');
    if (!await file.exists()) return;
    try {
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      for (final entry in data.entries) {
        final m = entry.value as Map<String, dynamic>;
        bodies[entry.key] = BodyState(
          blocks: ((m['blocks'] as List?) ?? const [])
              .map((b) => Block.fromJson(b as Map<String, dynamic>))
              .toList(),
          unreadable: m['unreadable'] as bool? ?? false,
          reason: m['reason'] as String?,
          at: DateTime.tryParse(m['at'] as String? ?? '') ?? DateTime.now(),
        );
      }
    } catch (_) {
      // Beschädigter Cache wird ignoriert.
    }
  }

  /// Volltexte nach 14 Tagen löschen, Unlesbar-Markierungen nach 24 h.
  bool _pruneBodies() {
    final now = DateTime.now();
    final before = bodies.length;
    bodies.removeWhere((_, b) =>
        now.difference(b.at) > (b.unreadable ? unreadableMaxAge : bodyMaxAge));
    return bodies.length != before;
  }

  Future<void> _saveBodies() async {
    if (_cacheDir == null) return;
    await _writeJson('bodies.json', {
      for (final e in bodies.entries)
        e.key: {
          'blocks': e.value.blocks.map((b) => b.toJson()).toList(),
          'unreadable': e.value.unreadable,
          'reason': e.value.reason,
          'at': e.value.at.toIso8601String(),
        },
    });
  }

  Future<void> _loadTagesschauCalls() async {
    final file = _file('tagesschau_calls.json');
    if (!await file.exists()) return;
    try {
      final data = jsonDecode(await file.readAsString()) as List;
      for (final v in data) {
        final t = DateTime.tryParse(v as String? ?? '');
        if (t != null) _tagesschauCalls.add(t);
      }
    } catch (_) {
      // ignorieren
    }
  }

  Future<void> _saveTagesschauCalls() async {
    if (_cacheDir == null) return;
    await _writeJson('tagesschau_calls.json',
        _tagesschauCalls.map((t) => t.toIso8601String()).toList());
  }

  Future<bool> _takeTagesschauCall() async {
    final now = DateTime.now();
    _tagesschauCalls
        .removeWhere((t) => now.difference(t) >= const Duration(hours: 1));
    if (_tagesschauCalls.length >= tagesschauHourlyLimit) return false;
    _tagesschauCalls.add(now);
    await _saveTagesschauCalls();
    return true;
  }

  Future<void> refreshAll({bool force = false}) async {
    if (refreshing) return;
    refreshing = true;
    notifyListeners();
    try {
      for (final s in kSources) {
        final st = sources[s.id]!;
        if (!force &&
            st.fetchedAt != null &&
            DateTime.now().difference(st.fetchedAt!) <
                const Duration(minutes: 15)) {
          continue;
        }
        try {
          if (s.kind == SourceKind.tagesschau) {
            if (!await _takeTagesschauCall()) {
              throw FetchException(
                  'Abruflimit erreicht (max. 60/Stunde). Bitte später erneut.');
            }
          }
          final resp = await safeFetch(Uri.parse(s.url),
              timeout: const Duration(seconds: 15));
          final parsed = parseFeed(resp.body, s);
          if (parsed.isEmpty) {
            throw FetchException('Feed ohne lesbare Einträge');
          }
          st.articles = parsed;
          st.fetchedAt = DateTime.now();
          st.error = null;
        } catch (e) {
          // Alte Artikel bleiben sichtbar; Fehler pro Quelle wird angezeigt.
          st.error = shortError(e);
        }
        notifyListeners();
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      await _saveFeeds();
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  bool isUnreadable(String id) {
    final b = bodies[id];
    if (b == null || !b.unreadable) return false;
    return DateTime.now().difference(b.at) <= unreadableMaxAge;
  }
  bool isLoadingBody(String id) => loadingBodies.contains(id);
  BodyState? bodyFor(String id) => bodies[id];

  List<Article> _visible(Iterable<Article> list) =>
      list.where((a) => !isUnreadable(a.id)).toList();

  List<Article> articlesFor(Category c) {
    final byLink = <String, Article>{};
    for (final s in kSources) {
      if (!s.categories.contains(c)) continue;
      for (final a in _visible(sources[s.id]!.articles)) {
        byLink.putIfAbsent(a.link, () => a);
      }
    }
    final list = byLink.values.toList();
    list.sort((a, b) {
      final pa = a.published, pb = b.published;
      if (pa == null && pb == null) return a.id.compareTo(b.id);
      if (pa == null) return 1;
      if (pb == null) return -1;
      final cmp = pb.compareTo(pa);
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    });
    return list;
  }

  List<Article> allVisibleArticles() {
    final out = <Article>[];
    for (final s in kSources) {
      out.addAll(_visible(sources[s.id]!.articles));
    }
    return out;
  }

  List<TopStory> topStories([DateTime? now]) =>
      rankTop(articles: allVisibleArticles(), now: now ?? DateTime.now());

  /// (Quellenname, Fehlermeldung), dedupliziert.
  List<(String, String)> failuresFor(Category? c) {
    final seen = <String>{};
    final out = <(String, String)>[];
    for (final s in kSources) {
      if (c != null && !s.categories.contains(c)) continue;
      final st = sources[s.id]!;
      if (st.error == null) continue;
      if (seen.add('${s.name}|${st.error}')) out.add((s.name, st.error!));
    }
    return out;
  }

  DateTime? get lastUpdated {
    DateTime? newest;
    for (final st in sources.values) {
      final f = st.fetchedAt;
      if (f != null && (newest == null || f.isAfter(newest))) newest = f;
    }
    return newest;
  }

  Future<void> loadFullText(Article a, {bool force = false}) async {
    final existing = bodies[a.id];
    if (!force && existing != null) {
      if (existing.unreadable ? isUnreadable(a.id) : existing.blocks.isNotEmpty) {
        return;
      }
    }
    if (loadingBodies.contains(a.id)) return;
    loadingBodies.add(a.id);
    notifyListeners();
    try {
      final source = sourceById(a.sourceId);
      if (source?.kind == SourceKind.tagesschau) {
        if (!await _takeTagesschauCall()) {
          throw FetchException(
              'Tagesschau-Abruflimit erreicht (max. 60/Stunde). Bitte später erneut.');
        }
      }
      final outcome = await fetchFullText(a, source);
      if (outcome.unreadable) {
        await _setUnreadable(a, outcome.reason ?? 'Nicht lesbar');
        return;
      }
      bodies[a.id] = BodyState(
        blocks: outcome.blocks,
        unreadable: false,
        reason: null,
        at: DateTime.now(),
      );
      await _saveBodies();
    } finally {
      loadingBodies.remove(a.id);
      notifyListeners();
    }
  }

  Future<void> _setUnreadable(Article a, String reason) async {
    bodies[a.id] = BodyState(
      blocks: const [],
      unreadable: true,
      reason: reason,
      at: DateTime.now(),
    );
    await _saveBodies();
  }
}
