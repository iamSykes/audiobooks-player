import 'dart:async';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../core/api/http.dart';
import '../../sync/progress_store.dart';

enum ProfilePicture { avatar, banner }

/// The picture and banner on the profile. Each comes from a web address, and a
/// copy is kept so that it also shows offline.
///
/// The server has nowhere to keep these addresses, so they stay on this device.
class ProfilePictures extends ChangeNotifier {
  ProfilePictures(this._store, this._folder, {Dio? dio})
    : _dio = dio ?? createDio();

  static const _mostBytes = 15 * 1024 * 1024;
  static const _mostTime = Duration(seconds: 30);

  /// How long a copy counts as up to date.
  static const _fresh = Duration(hours: 1);

  final ProgressStore _store;
  final Directory _folder;

  /// Not the one of the server: its sign-in must not go to other sites.
  final Dio _dio;

  final _links = <ProfilePicture, String>{};
  final _files = <ProfilePicture, File>{};
  Future<void>? _loading;
  DateTime? _checked;
  bool _closed = false;

  String link(ProfilePicture which) => _links[which] ?? '';
  File? file(ProfilePicture which) => _files[which];

  static String _key(ProfilePicture which) => 'profile_${which.name}_link';

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    for (final which in ProfilePicture.values) {
      final link = await _store.setting(_key(which)) ?? '';
      if (link.isEmpty) continue;
      _links[which] = link;
      final copies = await _copies(which);
      if (copies.isNotEmpty) _files[which] = copies.last;
    }
    if (!_closed) notifyListeners();
  }

  /// Oldest first.
  Future<List<File>> _copies(ProfilePicture which) async {
    if (!await _folder.exists()) return const [];
    final found = await _folder
        .list()
        .where(
          (f) =>
              f is File &&
              p.basename(f.path).startsWith('${which.name}-') &&
              f.path.endsWith('.img'),
        )
        .cast<File>()
        .toList();
    return found..sort((a, b) => a.path.compareTo(b.path));
  }

  /// Fetches both again, so a picture changed at its address changes here.
  Future<void> refresh() async {
    await load();
    final now = DateTime.now();
    if (_checked != null && now.difference(_checked!) < _fresh) return;
    _checked = now;
    for (final MapEntry(key: which, value: link) in {..._links}.entries) {
      try {
        final bytes = await _fetch(Uri.parse(link));
        // It may have been changed in the meantime.
        if (_links[which] == link) await _keep(which, bytes);
      } on _Problem catch (_) {
        _checked = null; // The copy stays. Try again next time.
      }
    }
  }

  /// Uses the picture at [text], or none if it is empty. Returns what is wrong
  /// with it, and then nothing has changed.
  Future<String?> set(ProfilePicture which, String text) async {
    await load();
    var link = text.trim();
    if (link.isEmpty) {
      await _store.saveSetting(_key(which), '');
      _links.remove(which);
      _files.remove(which);
      if (!_closed) notifyListeners();
      await _deleteCopies(which);
      return null;
    }
    if (!link.contains('://')) link = 'https://$link';
    final uri = Uri.tryParse(link);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return 'Enter a web address that starts with https://';
    }
    try {
      final bytes = await _fetch(uri);
      await _store.saveSetting(_key(which), link);
      _links[which] = link;
      await _keep(which, bytes);
      return null;
    } on _Problem catch (e) {
      return e.message;
    }
  }

  Future<Uint8List> _fetch(Uri uri) async {
    final cancel = CancelToken();
    final limit = Timer(_mostTime, cancel.cancel);
    try {
      final r = await _dio.getUri<ResponseBody>(
        uri,
        options: Options(responseType: ResponseType.stream),
        cancelToken: cancel,
      );
      final bytes = BytesBuilder(copy: false);
      await for (final part in r.data!.stream) {
        bytes.add(part);
        if (bytes.length > _mostBytes) {
          cancel.cancel();
          throw const _Problem('This picture is larger than 15 MB.');
        }
      }
      final all = bytes.takeBytes();
      await _check(all);
      return all;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      throw _Problem(
        status == null
            ? 'This address could not be reached.'
            : 'There is no picture to get at this address ($status).',
      );
    } on IOException catch (_) {
      throw const _Problem('This address could not be reached.');
    } finally {
      limit.cancel();
    }
  }

  /// Many addresses lead to a page with a picture on it.
  Future<void> _check(Uint8List bytes) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final image = await ui.ImageDescriptor.encoded(buffer);
      image.dispose();
      buffer.dispose();
    } on Object catch (_) {
      throw const _Problem(
        'This is a web page, not a picture. Copy the address of the picture '
        'itself.',
      );
    }
  }

  Future<void> _keep(ProfilePicture which, Uint8List bytes) async {
    if (_closed) return;
    try {
      final old = _files[which];
      if (old != null &&
          await old.exists() &&
          listEquals(await old.readAsBytes(), bytes)) {
        return;
      }
      await _folder.create(recursive: true);
      // A new name each time: images are remembered by their path.
      final now = DateTime.now().microsecondsSinceEpoch;
      final file = File(p.join(_folder.path, '${which.name}-$now.img'));
      final temp = File('${file.path}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
      _files[which] = file;
    } on FileSystemException catch (_) {
      throw const _Problem('The picture could not be saved on this device.');
    }
    if (!_closed) notifyListeners();
    await _deleteCopies(which, except: _files[which]);
  }

  Future<void> _deleteCopies(ProfilePicture which, {File? except}) async {
    for (final f in await _copies(which)) {
      if (f.path == except?.path) continue;
      try {
        await f.delete();
      } on FileSystemException catch (_) {} // On screen right now.
    }
  }

  @override
  void dispose() {
    _closed = true;
    _dio.close(force: true);
    super.dispose();
  }
}

class _Problem implements Exception {
  const _Problem(this.message);
  final String message;
}
