import 'package:flutter_test/flutter_test.dart';
import 'package:football_app/news_service.dart';

const String kSampleFeed = '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:media="http://search.yahoo.com/mrss/">
  <channel>
    <title>Football News</title>
    <item>
      <title>ليفربول يفوز على تشيلسي في قمة الجولة</title>
      <link>https://example.com/news/liverpool-chelsea</link>
      <pubDate>Fri, 05 Dec 2026 10:00:00 GMT</pubDate>
      <media:content url="https://example.com/img1.jpg" type="image/jpeg" />
    </item>
    <item>
      <title>Arsenal beat Manchester City 2-0</title>
      <link>https://example.com/news/arsenal-city</link>
      <pubDate>Fri, 05 Dec 2026 08:30:00 GMT</pubDate>
    </item>
    <item>
      <title>Item without a link is dropped</title>
      <pubDate>Fri, 05 Dec 2026 07:00:00 GMT</pubDate>
    </item>
    <item>
      <title>Bad date still parses, just without a timestamp</title>
      <link>https://example.com/news/bad-date</link>
      <pubDate>not a date</pubDate>
    </item>
  </channel>
</rss>
''';

const NewsFeed kTestFeed = NewsFeed(
  id: 'test',
  nameAr: 'اختبار',
  nameEn: 'Test',
  url: 'https://example.com/rss',
);

void main() {
  test('RSS parsing extracts headline, link, image and date', () {
    final items = NewsRepository.parseFeed(kSampleFeed, kTestFeed);
    expect(items.length, 3);

    final first = items[0];
    expect(first.title, 'ليفربول يفوز على تشيلسي في قمة الجولة');
    expect(first.link, 'https://example.com/news/liverpool-chelsea');
    expect(first.imageUrl, 'https://example.com/img1.jpg');
    expect(first.publishedAt, DateTime.utc(2026, 12, 5, 10, 0, 0));
    expect(first.sourceId, 'test');

    final second = items[1];
    expect(second.title, 'Arsenal beat Manchester City 2-0');
    expect(second.imageUrl, isNull);
    expect(second.publishedAt, DateTime.utc(2026, 12, 5, 8, 30, 0));

    // Item without a link is dropped; bad date yields null timestamp.
    expect(items[2].publishedAt, isNull);
  });

  test('RSS parsing returns empty list for garbage', () {
    expect(NewsRepository.parseFeed('not xml at all', kTestFeed), isEmpty);
    expect(NewsRepository.parseFeed('', kTestFeed), isEmpty);
    expect(
      NewsRepository.parseFeed('<rss><channel></channel></rss>', kTestFeed),
      isEmpty,
    );
  });

  test('merge dedupes by link and sorts newest first', () {
    final a = NewsItem(
      title: 'Old',
      link: 'https://example.com/a',
      sourceId: 'x',
      publishedAt: DateTime.utc(2026, 12, 4, 9),
    );
    final b = NewsItem(
      title: 'New',
      link: 'https://example.com/b',
      sourceId: 'x',
      publishedAt: DateTime.utc(2026, 12, 5, 9),
    );
    final dup = NewsItem(
      title: 'New copy',
      link: 'https://example.com/b',
      sourceId: 'y',
      publishedAt: DateTime.utc(2026, 12, 5, 9),
    );
    final undated = NewsItem(
      title: 'No date',
      link: 'https://example.com/c',
      sourceId: 'x',
    );
    final merged = NewsRepository.mergeAndSort([a, dup, undated, b]);
    expect(merged.length, 3);
    expect(merged[0].link, 'https://example.com/b');
    expect(merged[1].link, 'https://example.com/a');
    expect(merged[2].link, 'https://example.com/c');
  });

  test('news feed list has the three verified sources', () {
    expect(kNewsFeeds.length, 3);
    expect(kNewsFeeds.map((f) => f.id), containsAll(['gn_ar', 'gn_eg', 'bbc']));
    for (final f in kNewsFeeds) {
      expect(f.url.startsWith('https://'), isTrue);
      expect(f.nameAr.isNotEmpty, isTrue);
      expect(f.nameEn.isNotEmpty, isTrue);
    }
  });
}
