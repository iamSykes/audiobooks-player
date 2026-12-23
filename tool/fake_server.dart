// A pretend Audiobookshelf server with sample books, for trying the app.
// Run: dart run tool/fake_server.dart
// Only reachable from this computer. Books cannot be played from it.
import '../test/support/fake_abs.dart';
import '../test/support/sample_library.dart';

Future<void> main() async {
  final server = await FakeAbs.start(port: 13399);
  fillSampleLibrary(server);
  // ignore: avoid_print
  print(
    'Address: ${server.url}\n'
    'Username: ${FakeAbs.username}\nPassword: ${FakeAbs.password}',
  );
}
