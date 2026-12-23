import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import 'api/http.dart';

/// Cover images on disk, so the library looks right offline.
class CoverStore {
  CoverStore(this._baseUrl, this._directory, {Dio? dio})
    : _dio = dio ?? createDio();

  static const _width = 480;
  static const _maxParallel = 6;

  final Uri _baseUrl;
  final Directory _directory;
  final Dio _dio;
  final _pending = <String, Future<File?>>{};
  final _waiting = Queue<Completer<void>>();
  int _active = 0;
  bool _closed = false;

  /// The cover file, downloading it if needed. Null if there is none to show.
  ///
  /// [version] changes when the book does, so a new cover replaces the old.
  Future<File?> get(String itemId, int version) {
    final key = '$itemId/$version';
    return _pending[key] ??= _load(itemId, version).whenComplete(() {
      // Must not return the removed future: it would wait for itself.
      _pending.remove(key);
    });
  }

  Future<File?> _load(String itemId, int version) async {
    final file = File(p.join(_directory.path, itemId, '$version.img'));
    if (await file.exists()) return file;
    if (await _newer(file.parent, version) case final newer?) return newer;
    await _enter();
    try {
      if (_closed) return null;
      final r = await _dio.getUri<List<int>>(
        resolve(_baseUrl, '/api/items/${Uri.encodeComponent(itemId)}/cover', {
          'width': '$_width',
          'ts': '$version',
        }),
        options: Options(responseType: ResponseType.bytes),
      );
      final folder = file.parent;
      await folder.create(recursive: true);
      final temp = File('${file.path}.tmp');
      await temp.writeAsBytes(r.data!, flush: true);
      final old = await folder
          .list()
          .where((f) => f.path != temp.path)
          .toList();
      await temp.rename(file.path);
      for (final f in old) {
        await f.delete();
      }
      return file;
    } on DioException catch (_) {
      return _older(file.parent);
    } on FileSystemException catch (_) {
      return _older(file.parent);
    } finally {
      _leave();
    }
  }

  /// The details kept with a download can be older than the library. They must
  /// not bring an old version back.
  Future<File?> _newer(Directory folder, int version) async {
    if (!await folder.exists()) return null;
    await for (final f in folder.list()) {
      if (f is! File || !f.path.endsWith('.img')) continue;
      final has = int.tryParse(p.basenameWithoutExtension(f.path));
      if (has != null && has > version) return f;
    }
    return null;
  }

  /// An out-of-date cover beats an empty square.
  Future<File?> _older(Directory folder) async {
    if (!await folder.exists()) return null;
    await for (final f in folder.list()) {
      if (f is File && f.path.endsWith('.img')) return f;
    }
    return null;
  }

  Future<void> _enter() async {
    if (_active < _maxParallel) {
      _active++;
      return;
    }
    final turn = Completer<void>();
    _waiting.add(turn);
    await turn.future;
  }

  void _leave() {
    if (_waiting.isEmpty) {
      _active--;
    } else {
      _waiting.removeFirst().complete();
    }
  }

  /// The space all covers take up.
  Future<int> size() async {
    if (!await _directory.exists()) return 0;
    final path = _directory.path;
    return Isolate.run(() {
      var sum = 0;
      try {
        for (final f in Directory(path).listSync(recursive: true)) {
          if (f is File) sum += math.max(0, f.statSync().size);
        }
      } on FileSystemException catch (_) {} // Deleted while counting.
      return sum;
    });
  }

  /// Deletes all covers except those of the books in [keep]. They are fetched
  /// again when needed.
  Future<void> clear({required Set<String> keep}) async {
    if (!await _directory.exists()) return;
    await for (final entry in _directory.list()) {
      if (keep.contains(p.basename(entry.path))) continue;
      try {
        await entry.delete(recursive: true);
      } on FileSystemException catch (_) {} // On screen right now.
    }
  }

  Future<void> close() async {
    _closed = true;
    _dio.close(force: true);
    await Future.wait(_pending.values.toList());
  }
}
