import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

/// News headlines from public RSS feeds.
///
/// Feeds verified working at build time (5 Dec 2026) by actually
/// fetching and parsing them:
///   - Google News Arabic football search (102 items)
///   - Google News restricted to filgoal.com + yallakora.com (100 items)
///   - BBC Sport football (76 items)
/// Dropped as dead/unparseable (verified the same day):
///   - FilGoal direct RSS (/rss, /feed -> HTML homepage; /rss/news -> 403)
///   - YallaKora direct RSS (no feed; /rss.xml is an error page)
///   - Kooora RSS (/rss -> 404; kooora.com publishes no public RSS)
///   - ESPN soccer news RSS (202 with an empty body)
///
/// Only headlines + image + source + link are kept. The app never copies
/// article text; tapping an item opens the original article in the
/// external browser.

class NewsFeed {
  const NewsFeed({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.url,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String url;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;
}

const List<NewsFeed> kNewsFeeds = <NewsFeed>[
  NewsFeed(
    id: 'gn_ar',
    nameAr: 'أخبار جوجل — كرة القدم',
    nameEn: 'Google News — Football',
    url:
        'https://news.google.com/rss/search?q=%D9%83%D8%B1%D8%A9%20%D8%A7%D9%84%D9%82%D8%AF%D9%85&hl=ar&gl=EG&ceid=EG:ar',
  ),
  NewsFeed(
    id: 'gn_eg',
    nameAr: 'فيل جول ويلا كورة',
    nameEn: 'FilGoal & YallaKora',
    url:
        'https://news.google.com/rss/search?q=site%3Afilgoal.com%20OR%20site%3Ayallakora.com&hl=ar&gl=EG&ceid=EG:ar',
  ),
  NewsFeed(
    id: 'bbc',
    nameAr: 'بي بي سي سبورت',
    nameEn: 'BBC Sport',
    url: 'https://feeds.bbci.co.uk/sport/football/rss.xml',
  ),
];

class NewsItem {
  const NewsItem({
    required this.title,
    required this.link,
    required this.sourceId,
    this.publishedAt,
    this.imageUrl,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      title: json['title'] as String? ?? '',
      link: json['link'] as String? ?? '',
      sourceId: json['sourceId'] as String? ?? '',
      publishedAt: json['publishedAt'] == null
          ? null
          : DateTime.tryParse(json['publishedAt'] as String),
      imageUrl: json['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title,
        'link': link,
        'sourceId': sourceId,
        'publishedAt': publishedAt?.toIso8601String(),
        'imageUrl': imageUrl,
      };

  final String title;
  final String link;
  final String sourceId;
  final DateTime? publishedAt;
  final String? imageUrl;

  String sourceName(bool isArabic) {
    for (final f in kNewsFeeds) {
      if (f.id == sourceId) return f.name(isArabic);
    }
    return sourceId;
  }
}

class NewsRepository {
  DateTime? _fetchedAt;
  List<NewsItem> _items = const [];

  /// Parses one RSS/Atom document into items. Pure and unit-tested.
  static List<NewsItem> parseFeed(String xmlString, NewsFeed feed) {
    final out = <NewsItem>[];
    try {
      final doc = XmlDocument.parse(xmlString);
      for (final item in doc.findAllElements('item')) {
        String? childText(String name) {
          final els = item.findElements(name);
          if (els.isEmpty) return null;
          final text = els.first.innerText.trim();
          return text.isEmpty ? null : text;
        }

        final title = childText('title');
        final link = childText('link');
        if (title == null || link == null) continue;

        DateTime? publishedAt;
        final pub = childText('pubDate') ?? childText('updated');
        if (pub != null) {
          publishedAt = _parseDate(pub);
        }

        String? imageUrl;
        for (final el in item.descendants.whereType<XmlElement>()) {
          final local = el.name.local;
          if (local == 'content' || local == 'thumbnail') {
            final url = el.getAttribute('url');
            if (url != null && url.isNotEmpty) {
              imageUrl = url;
              break;
            }
          } else if (local == 'enclosure') {
            final type = el.getAttribute('type') ?? '';
            final url = el.getAttribute('url');
            if (type.startsWith('image') && url != null && url.isNotEmpty) {
              imageUrl = url;
              break;
            }
          }
        }

        out.add(NewsItem(
          title: title,
          link: link,
          sourceId: feed.id,
          publishedAt: publishedAt,
          imageUrl: imageUrl,
        ));
      }
    } catch (_) {
      return const [];
    }
    return out;
  }

  static DateTime? _parseDate(String raw) {
    try {
      return HttpDate.parse(raw);
    } catch (_) {
      return DateTime.tryParse(raw);
    }
  }

  /// Merges feed results: dedupes by link, newest first, capped.
  static List<NewsItem> mergeAndSort(List<NewsItem> items) {
    final seen = <String>{};
    final unique = <NewsItem>[];
    for (final item in items) {
      if (item.link.isEmpty || !seen.add(item.link)) continue;
      unique.add(item);
    }
    unique.sort((a, b) {
      final at = a.publishedAt;
      final bt = b.publishedAt;
      if (at == null && bt == null) return 0;
      if (at == null) return 1;
      if (bt == null) return -1;
      return bt.compareTo(at);
    });
    return unique.take(80).toList();
  }

  /// Fetches all feeds. A single dead feed never fails the whole fetch.
  /// Results are cached in memory for 15 minutes and persisted locally
  /// so the News tab works offline.
  Future<List<NewsItem>> fetchAll({bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _fetchedAt != null &&
        now.difference(_fetchedAt!).inMinutes < 15 &&
        _items.isNotEmpty) {
      return _items;
    }
    final results = await Future.wait(kNewsFeeds.map(_fetchFeed));
    final all = <NewsItem>[];
    for (final list in results) {
      all.addAll(list);
    }
    final merged = mergeAndSort(all);
    if (merged.isNotEmpty) {
      _items = merged;
      _fetchedAt = now;
      await _saveCache(merged);
    } else if (_items.isEmpty) {
      _items = await loadCached();
    }
    return _items;
  }

  Future<List<NewsItem>> _fetchFeed(NewsFeed feed) async {
    try {
      final res = await http
          .get(
            Uri.parse(feed.url),
            headers: const {'User-Agent': 'FootballApp/1.1 (news reader)'},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return const [];
      return parseFeed(res.body, feed);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveCache(List<NewsItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'news_cache_v1',
        jsonEncode(items.map((i) => i.toJson()).toList()),
      );
      await prefs.setString(
        'news_cache_at',
        DateTime.now().toIso8601String(),
      );
    } catch (_) {
      // Cache is best-effort; the in-memory list is unaffected.
    }
  }

  Future<List<NewsItem>> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('news_cache_v1');
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List;
      final items = list
          .map((e) => NewsItem.fromJson(e as Map<String, dynamic>))
          .where((i) => i.title.isNotEmpty && i.link.isNotEmpty)
          .toList();
      if (items.isNotEmpty) {
        _items = items;
        final at = prefs.getString('news_cache_at');
        _fetchedAt = at == null ? null : DateTime.tryParse(at);
      }
      return items;
    } catch (_) {
      return const [];
    }
  }
}
