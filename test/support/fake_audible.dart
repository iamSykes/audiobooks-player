import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audiobooks/features/trending/audible_charts.dart';

/// Audible's pages and catalog, as far as the app reads them.
class FakeAudible {
  FakeAudible._(this._server);
  final HttpServer _server;
  final asked = <String>[];
  bool broken = false;

  /// Asins in the order of each page.
  final pages = <String, List<String>>{};
  final products = <String, Map<String, dynamic>>{};

  static Future<FakeAudible> start() async {
    final fake = FakeAudible._(await HttpServer.bind('127.0.0.1', 0));
    fake._server.listen((r) {
      fake._answer(r);
      unawaited(r.response.close());
    });
    return fake;
  }

  Uri get url => Uri.parse('http://127.0.0.1:${_server.port}');
  AudibleCharts charts() => AudibleCharts(site: url, catalog: url);

  void add(String asin, String title, String author) => products[asin] = {
    'asin': asin,
    'title': title,
    'authors': [
      {'name': author},
    ],
    'narrators': [
      {'name': 'Some Voice'},
    ],
    'merchandising_summary': '<p>About $title &amp; more.</p>',
    'runtime_length_min': 600,
    'release_date': '2020-05-04',
    'rating': {
      'overall_distribution': {'average_rating': 4.75, 'num_ratings': 1200},
    },
  };

  void _answer(HttpRequest r) {
    asked.add(r.uri.path);
    if (broken || r.headers.value('authorization') != null) {
      r.response.statusCode = 503;
    } else if (r.uri.path == '/1.0/catalog/products') {
      r.response.headers.contentType = ContentType.json;
      r.response.write(
        jsonEncode({
          // Not in the order that was asked for.
          'products': [
            for (final a in r.uri.queryParameters['asins']!.split(',').reversed)
              ?products[a],
          ],
        }),
      );
    } else if (pages[r.uri.path] case final asins?) {
      r.response.headers.contentType = ContentType.html;
      for (final a in asins) {
        // Each book is linked more than once.
        r.response.write(
          '<a href="/pd/Some-Name-Audiobook/$a?ref=1"></a>'
          '<a href="/pd/Some-Name-Audiobook/$a">x</a>',
        );
      }
    } else {
      r.response.statusCode = 404;
    }
  }

  Future<void> stop() => _server.close(force: true);
}
