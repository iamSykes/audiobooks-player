import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../core/api/abs_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/http.dart';
import '../../sync/progress_store.dart';

enum ProfilePicture { avatar, banner }

/// The picture and banner on the profile. Each comes from a web address, and a
/// copy is kept so that it also shows offline.
///
/// The server has no place meant for these addresses. They are kept in the
/// description of an empty private playlist, which all devices of this user can
/// read and nobody else. For each picture, the latest change wins.
class ProfilePictures extends ChangeNotifier {
  ProfilePictures(
    this._client,
    this._store,
    this._folder, {
    Dio? dio,
    bool? desktop,
  }) : _dio = dio ?? createDio(),
       _undated = desktop ?? Platform.isWindows ? 2 : 1;

  /// The name of the playlist that holds the addresses.
  static const listName = 'Audiobooks Profile';

  static const _mostBytes = 15 * 1024 * 1024;
  static const _mostTime = Duration(seconds: 30);

  /// How long a copy counts as up to date.
  static const _fresh = Duration(hours: 1);

  /// The time given to addresses from before they were synced. Those set on the
  /// desktop win over those set on a phone.
  final int _undated;

  final AbsClient _client;
  final ProgressStore _store;
  final Directory _folder;

  /// Not the one of the server: its sign-in must not go to other sites.
  final Dio _dio;

  final _links = <ProfilePicture, String>{};

  /// When each address was last changed, or removed.
  final _changed = <ProfilePicture, int>{};
  final _files = <ProfilePicture, File>{};
  Future<void>? _loading;
  Future<void> _syncing = Future.value();
  Future<void> _saving = Future.value();
  DateTime? _checked;
  bool _closed = false;

  String link(ProfilePicture which) => _links[which] ?? '';
  File? file(ProfilePicture which) => _files[which];

  static String _key(ProfilePicture which) => 'profile_${which.name}_link';
  static String _timeKey(ProfilePicture which) =>
      'profile_${which.name}_changed';

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    for (final which in ProfilePicture.values) {
      final link = await _store.setting(_key(which)) ?? '';
      final changed = int.tryParse(await _store.setting(_timeKey(which)) ?? '');
      if (changed != null) {
        _changed[which] = changed;
      } else if (link.isNotEmpty) {
        _changed[which] = _undated;
      }
      if (link.isEmpty) continue;
      _links[which] = link;
      final copies = await _copies(which);
      if (copies.isNotEmpty) _files[which] = copies.last;
    }
    if (!_closed) notifyListeners();
  }

  /// Brings the addresses here and on the server in line. Completes quietly if
  /// the server cannot be reached; the next time makes up for it.
  Future<void> sync() => _syncing = _syncing.then((_) => _sync());

  /// Completes when no sync or file save is running.
  Future<void> get idle => Future.wait([_syncing, _saving]).then((_) {});

  Future<void> _sync() async {
    if (_closed) return;
    try {
      await load();
      final libraries = [
        for (final l in await _client.libraries()) l['id'] as String,
      ];
      final lists = <Json>[
        for (final id in libraries)
          for (final list in await _client.playlists(id))
            if (list['name'] == listName) list,
      ]..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));
      // There are two if two devices made one at the same time.
      for (final list in lists) {
        await _adopt(list['description']);
      }
      if (_closed || _changed.isEmpty || libraries.isEmpty) return;
      final text = jsonEncode({
        for (final which in ProfilePicture.values)
          if (_changed[which] case final changed?)
            which.name: {'link': link(which), 'changed': changed},
      });
      if (lists.isEmpty) {
        await _client.createPlaylist(
          libraries.first,
          listName,
          const [],
          description: text,
        );
      } else if (lists.first['description'] != text) {
        await _client.describePlaylist(lists.first['id'] as String, text);
      }
    } on ApiException catch (_) {}
  }

  /// Takes over what was changed later on another device.
  Future<void> _adopt(Object? description) async {
    final Object? all;
    try {
      all = jsonDecode('$description');
    } on FormatException {
      return; // Someone wrote something else there.
    }
    if (all is! Map) return;
    var fetch = false;
    for (final which in ProfilePicture.values) {
      if (all[which.name]
          case {'link': final String theirs, 'changed': final int changed}
          when theirs.isEmpty || _address(theirs) != null) {
        final before = _changed[which] ?? 0;
        // Of two changes at the same time, the one on the server stays.
        if (_closed ||
            changed < before ||
            (changed == before && theirs == link(which))) {
          continue;
        }
        final same = theirs == link(which);
        await _save(which, theirs, changed);
        if (same) continue;
        if (theirs.isEmpty) {
          await _remove(which);
        } else {
          fetch = true;
        }
      }
    }
    if (!fetch) return;
    _checked = null;
    unawaited(refresh());
  }

  Future<void> _save(ProfilePicture which, String link, int changed) async {
    _links[which] = link;
    if (link.isEmpty) _links.remove(which);
    _changed[which] = changed;
    await _store.saveSettings({_key(which): link, _timeKey(which): '$changed'});
  }

  /// Saves a change made here, and sends it.
  Future<void> _change(ProfilePicture which, String link) async {
    final now = _client.clock.now();
    await _save(which, link, max(now, (_changed[which] ?? 0) + 1));
    unawaited(sync());
  }

  /// One change to the files at a time: a picture may arrive from another
  /// device while one is set here.
  Future<void> _inTurn(Future<void> Function() work) {
    final done = _saving.then((_) => work());
    _saving = done.then((_) {}, onError: (_) {});
    return done;
  }

  Future<void> _remove(ProfilePicture which) => _inTurn(() async {
    if (_links[which] != null) return; // Set again in the meantime.
    _files.remove(which);
    if (!_closed) notifyListeners();
    await _deleteCopies(which);
  });

  static Uri? _address(String link) {
    final uri = Uri.tryParse(link);
    return uri == null ||
            uri.host.isEmpty ||
            (uri.scheme != 'https' && uri.scheme != 'http')
        ? null
        : uri;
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
        await _keep(which, link, bytes);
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
      await _change(which, '');
      await _remove(which);
      return null;
    }
    if (!link.contains('://')) link = 'https://$link';
    final uri = _address(link);
    if (uri == null) {
      return 'Enter a web address that starts with https://';
    }
    try {
      final bytes = await _fetch(uri);
      await _change(which, link);
      await _keep(which, link, bytes);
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

  Future<void> _keep(ProfilePicture which, String link, Uint8List bytes) =>
      _inTurn(() => _write(which, link, bytes));

  Future<void> _write(
    ProfilePicture which,
    String link,
    Uint8List bytes,
  ) async {
    // It may have been changed in the meantime.
    if (_closed || _links[which] != link) return;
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
