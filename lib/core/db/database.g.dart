// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class Library extends Table with TableInfo<Library, LibraryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Library(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _displayOrderMeta = const VerificationMeta(
    'displayOrder',
  );
  late final GeneratedColumn<int> displayOrder = GeneratedColumn<int>(
    'display_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastCrawlAtMeta = const VerificationMeta(
    'lastCrawlAt',
  );
  late final GeneratedColumn<int> lastCrawlAt = GeneratedColumn<int>(
    'last_crawl_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    displayOrder,
    lastCrawlAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('display_order')) {
      context.handle(
        _displayOrderMeta,
        displayOrder.isAcceptableOrUnknown(
          data['display_order']!,
          _displayOrderMeta,
        ),
      );
    }
    if (data.containsKey('last_crawl_at')) {
      context.handle(
        _lastCrawlAtMeta,
        lastCrawlAt.isAcceptableOrUnknown(
          data['last_crawl_at']!,
          _lastCrawlAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LibraryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      displayOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}display_order'],
      )!,
      lastCrawlAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_crawl_at'],
      ),
    );
  }

  @override
  Library createAlias(String alias) {
    return Library(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LibraryRow extends DataClass implements Insertable<LibraryRow> {
  final String id;
  final String name;
  final String? icon;
  final int displayOrder;
  final int? lastCrawlAt;
  const LibraryRow({
    required this.id,
    required this.name,
    this.icon,
    required this.displayOrder,
    this.lastCrawlAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    map['display_order'] = Variable<int>(displayOrder);
    if (!nullToAbsent || lastCrawlAt != null) {
      map['last_crawl_at'] = Variable<int>(lastCrawlAt);
    }
    return map;
  }

  LibraryCompanion toCompanion(bool nullToAbsent) {
    return LibraryCompanion(
      id: Value(id),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      displayOrder: Value(displayOrder),
      lastCrawlAt: lastCrawlAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCrawlAt),
    );
  }

  factory LibraryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      displayOrder: serializer.fromJson<int>(json['display_order']),
      lastCrawlAt: serializer.fromJson<int?>(json['last_crawl_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'display_order': serializer.toJson<int>(displayOrder),
      'last_crawl_at': serializer.toJson<int?>(lastCrawlAt),
    };
  }

  LibraryRow copyWith({
    String? id,
    String? name,
    Value<String?> icon = const Value.absent(),
    int? displayOrder,
    Value<int?> lastCrawlAt = const Value.absent(),
  }) => LibraryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
    displayOrder: displayOrder ?? this.displayOrder,
    lastCrawlAt: lastCrawlAt.present ? lastCrawlAt.value : this.lastCrawlAt,
  );
  LibraryRow copyWithCompanion(LibraryCompanion data) {
    return LibraryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      displayOrder: data.displayOrder.present
          ? data.displayOrder.value
          : this.displayOrder,
      lastCrawlAt: data.lastCrawlAt.present
          ? data.lastCrawlAt.value
          : this.lastCrawlAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('displayOrder: $displayOrder, ')
          ..write('lastCrawlAt: $lastCrawlAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, icon, displayOrder, lastCrawlAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.displayOrder == this.displayOrder &&
          other.lastCrawlAt == this.lastCrawlAt);
}

class LibraryCompanion extends UpdateCompanion<LibraryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> icon;
  final Value<int> displayOrder;
  final Value<int?> lastCrawlAt;
  final Value<int> rowid;
  const LibraryCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.displayOrder = const Value.absent(),
    this.lastCrawlAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryCompanion.insert({
    required String id,
    required String name,
    this.icon = const Value.absent(),
    this.displayOrder = const Value.absent(),
    this.lastCrawlAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<LibraryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? displayOrder,
    Expression<int>? lastCrawlAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (displayOrder != null) 'display_order': displayOrder,
      if (lastCrawlAt != null) 'last_crawl_at': lastCrawlAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? icon,
    Value<int>? displayOrder,
    Value<int?>? lastCrawlAt,
    Value<int>? rowid,
  }) {
    return LibraryCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      displayOrder: displayOrder ?? this.displayOrder,
      lastCrawlAt: lastCrawlAt ?? this.lastCrawlAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (displayOrder.present) {
      map['display_order'] = Variable<int>(displayOrder.value);
    }
    if (lastCrawlAt.present) {
      map['last_crawl_at'] = Variable<int>(lastCrawlAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('displayOrder: $displayOrder, ')
          ..write('lastCrawlAt: $lastCrawlAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Item extends Table with TableInfo<Item, ItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Item(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pkMeta = const VerificationMeta('pk');
  late final GeneratedColumn<int> pk = GeneratedColumn<int>(
    'pk',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _libraryIdMeta = const VerificationMeta(
    'libraryId',
  );
  late final GeneratedColumn<String> libraryId = GeneratedColumn<String>(
    'library_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES library(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleSortMeta = const VerificationMeta(
    'titleSort',
  );
  late final GeneratedColumn<String> titleSort = GeneratedColumn<String>(
    'title_sort',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _authorDisplayMeta = const VerificationMeta(
    'authorDisplay',
  );
  late final GeneratedColumn<String> authorDisplay = GeneratedColumn<String>(
    'author_display',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _authorSortMeta = const VerificationMeta(
    'authorSort',
  );
  late final GeneratedColumn<String> authorSort = GeneratedColumn<String>(
    'author_sort',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _narratorDisplayMeta = const VerificationMeta(
    'narratorDisplay',
  );
  late final GeneratedColumn<String> narratorDisplay = GeneratedColumn<String>(
    'narrator_display',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _seriesDisplayMeta = const VerificationMeta(
    'seriesDisplay',
  );
  late final GeneratedColumn<String> seriesDisplay = GeneratedColumn<String>(
    'series_display',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _publisherMeta = const VerificationMeta(
    'publisher',
  );
  late final GeneratedColumn<String> publisher = GeneratedColumn<String>(
    'publisher',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _publishedYearMeta = const VerificationMeta(
    'publishedYear',
  );
  late final GeneratedColumn<int> publishedYear = GeneratedColumn<int>(
    'published_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isbnMeta = const VerificationMeta('isbn');
  late final GeneratedColumn<String> isbn = GeneratedColumn<String>(
    'isbn',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _asinMeta = const VerificationMeta('asin');
  late final GeneratedColumn<String> asin = GeneratedColumn<String>(
    'asin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _explicitMeta = const VerificationMeta(
    'explicit',
  );
  late final GeneratedColumn<bool> explicit = GeneratedColumn<bool>(
    'explicit',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _durationSMeta = const VerificationMeta(
    'durationS',
  );
  late final GeneratedColumn<double> durationS = GeneratedColumn<double>(
    'duration_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _numTracksMeta = const VerificationMeta(
    'numTracks',
  );
  late final GeneratedColumn<int> numTracks = GeneratedColumn<int>(
    'num_tracks',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _hasCoverMeta = const VerificationMeta(
    'hasCover',
  );
  late final GeneratedColumn<bool> hasCover = GeneratedColumn<bool>(
    'has_cover',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _coverPaletteMeta = const VerificationMeta(
    'coverPalette',
  );
  late final GeneratedColumn<String> coverPalette = GeneratedColumn<String>(
    'cover_palette',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _detailUpdatedAtMeta = const VerificationMeta(
    'detailUpdatedAt',
  );
  late final GeneratedColumn<int> detailUpdatedAt = GeneratedColumn<int>(
    'detail_updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _lastSeenCrawlMeta = const VerificationMeta(
    'lastSeenCrawl',
  );
  late final GeneratedColumn<int> lastSeenCrawl = GeneratedColumn<int>(
    'last_seen_crawl',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _removedAtMeta = const VerificationMeta(
    'removedAt',
  );
  late final GeneratedColumn<int> removedAt = GeneratedColumn<int>(
    'removed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    pk,
    id,
    libraryId,
    mediaId,
    title,
    titleSort,
    subtitle,
    authorDisplay,
    authorSort,
    narratorDisplay,
    seriesDisplay,
    description,
    publisher,
    publishedYear,
    language,
    isbn,
    asin,
    explicit,
    durationS,
    sizeBytes,
    numTracks,
    hasCover,
    coverPalette,
    addedAt,
    updatedAt,
    detailUpdatedAt,
    lastSeenCrawl,
    removedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pk')) {
      context.handle(_pkMeta, pk.isAcceptableOrUnknown(data['pk']!, _pkMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('library_id')) {
      context.handle(
        _libraryIdMeta,
        libraryId.isAcceptableOrUnknown(data['library_id']!, _libraryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_libraryIdMeta);
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_sort')) {
      context.handle(
        _titleSortMeta,
        titleSort.isAcceptableOrUnknown(data['title_sort']!, _titleSortMeta),
      );
    } else if (isInserting) {
      context.missing(_titleSortMeta);
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    }
    if (data.containsKey('author_display')) {
      context.handle(
        _authorDisplayMeta,
        authorDisplay.isAcceptableOrUnknown(
          data['author_display']!,
          _authorDisplayMeta,
        ),
      );
    }
    if (data.containsKey('author_sort')) {
      context.handle(
        _authorSortMeta,
        authorSort.isAcceptableOrUnknown(data['author_sort']!, _authorSortMeta),
      );
    }
    if (data.containsKey('narrator_display')) {
      context.handle(
        _narratorDisplayMeta,
        narratorDisplay.isAcceptableOrUnknown(
          data['narrator_display']!,
          _narratorDisplayMeta,
        ),
      );
    }
    if (data.containsKey('series_display')) {
      context.handle(
        _seriesDisplayMeta,
        seriesDisplay.isAcceptableOrUnknown(
          data['series_display']!,
          _seriesDisplayMeta,
        ),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('publisher')) {
      context.handle(
        _publisherMeta,
        publisher.isAcceptableOrUnknown(data['publisher']!, _publisherMeta),
      );
    }
    if (data.containsKey('published_year')) {
      context.handle(
        _publishedYearMeta,
        publishedYear.isAcceptableOrUnknown(
          data['published_year']!,
          _publishedYearMeta,
        ),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('isbn')) {
      context.handle(
        _isbnMeta,
        isbn.isAcceptableOrUnknown(data['isbn']!, _isbnMeta),
      );
    }
    if (data.containsKey('asin')) {
      context.handle(
        _asinMeta,
        asin.isAcceptableOrUnknown(data['asin']!, _asinMeta),
      );
    }
    if (data.containsKey('explicit')) {
      context.handle(
        _explicitMeta,
        explicit.isAcceptableOrUnknown(data['explicit']!, _explicitMeta),
      );
    }
    if (data.containsKey('duration_s')) {
      context.handle(
        _durationSMeta,
        durationS.isAcceptableOrUnknown(data['duration_s']!, _durationSMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('num_tracks')) {
      context.handle(
        _numTracksMeta,
        numTracks.isAcceptableOrUnknown(data['num_tracks']!, _numTracksMeta),
      );
    }
    if (data.containsKey('has_cover')) {
      context.handle(
        _hasCoverMeta,
        hasCover.isAcceptableOrUnknown(data['has_cover']!, _hasCoverMeta),
      );
    }
    if (data.containsKey('cover_palette')) {
      context.handle(
        _coverPaletteMeta,
        coverPalette.isAcceptableOrUnknown(
          data['cover_palette']!,
          _coverPaletteMeta,
        ),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('detail_updated_at')) {
      context.handle(
        _detailUpdatedAtMeta,
        detailUpdatedAt.isAcceptableOrUnknown(
          data['detail_updated_at']!,
          _detailUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_seen_crawl')) {
      context.handle(
        _lastSeenCrawlMeta,
        lastSeenCrawl.isAcceptableOrUnknown(
          data['last_seen_crawl']!,
          _lastSeenCrawlMeta,
        ),
      );
    }
    if (data.containsKey('removed_at')) {
      context.handle(
        _removedAtMeta,
        removedAt.isAcceptableOrUnknown(data['removed_at']!, _removedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pk};
  @override
  ItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemRow(
      pk: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pk'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      libraryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}library_id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      titleSort: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_sort'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      ),
      authorDisplay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_display'],
      ),
      authorSort: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_sort'],
      ),
      narratorDisplay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}narrator_display'],
      ),
      seriesDisplay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series_display'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      publisher: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}publisher'],
      ),
      publishedYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}published_year'],
      ),
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      ),
      isbn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}isbn'],
      ),
      asin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asin'],
      ),
      explicit: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}explicit'],
      )!,
      durationS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}duration_s'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      numTracks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}num_tracks'],
      )!,
      hasCover: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_cover'],
      )!,
      coverPalette: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_palette'],
      ),
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      detailUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}detail_updated_at'],
      ),
      lastSeenCrawl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_crawl'],
      )!,
      removedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}removed_at'],
      ),
    );
  }

  @override
  Item createAlias(String alias) {
    return Item(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ItemRow extends DataClass implements Insertable<ItemRow> {
  final int pk;

  /// also the FTS rowid
  final String id;

  /// ABS libraryItemId
  final String libraryId;
  final String mediaId;

  /// ABS book id
  final String title;
  final String titleSort;
  final String? subtitle;
  final String? authorDisplay;

  /// "A, B": avoids joins in lists
  final String? authorSort;
  final String? narratorDisplay;
  final String? seriesDisplay;
  final String? description;

  /// as the server has it, often HTML
  final String? publisher;
  final int? publishedYear;
  final String? language;
  final String? isbn;
  final String? asin;
  final bool explicit;
  final double durationS;
  final int sizeBytes;
  final int numTracks;
  final bool hasCover;
  final String? coverPalette;

  /// JSON, sampled on device for Now Playing
  final int addedAt;
  final int updatedAt;

  /// from the server list
  final int? detailUpdatedAt;

  /// updated_at when tracks/chapters were last stored
  final int lastSeenCrawl;
  final int? removedAt;
  const ItemRow({
    required this.pk,
    required this.id,
    required this.libraryId,
    required this.mediaId,
    required this.title,
    required this.titleSort,
    this.subtitle,
    this.authorDisplay,
    this.authorSort,
    this.narratorDisplay,
    this.seriesDisplay,
    this.description,
    this.publisher,
    this.publishedYear,
    this.language,
    this.isbn,
    this.asin,
    required this.explicit,
    required this.durationS,
    required this.sizeBytes,
    required this.numTracks,
    required this.hasCover,
    this.coverPalette,
    required this.addedAt,
    required this.updatedAt,
    this.detailUpdatedAt,
    required this.lastSeenCrawl,
    this.removedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pk'] = Variable<int>(pk);
    map['id'] = Variable<String>(id);
    map['library_id'] = Variable<String>(libraryId);
    map['media_id'] = Variable<String>(mediaId);
    map['title'] = Variable<String>(title);
    map['title_sort'] = Variable<String>(titleSort);
    if (!nullToAbsent || subtitle != null) {
      map['subtitle'] = Variable<String>(subtitle);
    }
    if (!nullToAbsent || authorDisplay != null) {
      map['author_display'] = Variable<String>(authorDisplay);
    }
    if (!nullToAbsent || authorSort != null) {
      map['author_sort'] = Variable<String>(authorSort);
    }
    if (!nullToAbsent || narratorDisplay != null) {
      map['narrator_display'] = Variable<String>(narratorDisplay);
    }
    if (!nullToAbsent || seriesDisplay != null) {
      map['series_display'] = Variable<String>(seriesDisplay);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || publisher != null) {
      map['publisher'] = Variable<String>(publisher);
    }
    if (!nullToAbsent || publishedYear != null) {
      map['published_year'] = Variable<int>(publishedYear);
    }
    if (!nullToAbsent || language != null) {
      map['language'] = Variable<String>(language);
    }
    if (!nullToAbsent || isbn != null) {
      map['isbn'] = Variable<String>(isbn);
    }
    if (!nullToAbsent || asin != null) {
      map['asin'] = Variable<String>(asin);
    }
    map['explicit'] = Variable<bool>(explicit);
    map['duration_s'] = Variable<double>(durationS);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['num_tracks'] = Variable<int>(numTracks);
    map['has_cover'] = Variable<bool>(hasCover);
    if (!nullToAbsent || coverPalette != null) {
      map['cover_palette'] = Variable<String>(coverPalette);
    }
    map['added_at'] = Variable<int>(addedAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || detailUpdatedAt != null) {
      map['detail_updated_at'] = Variable<int>(detailUpdatedAt);
    }
    map['last_seen_crawl'] = Variable<int>(lastSeenCrawl);
    if (!nullToAbsent || removedAt != null) {
      map['removed_at'] = Variable<int>(removedAt);
    }
    return map;
  }

  ItemCompanion toCompanion(bool nullToAbsent) {
    return ItemCompanion(
      pk: Value(pk),
      id: Value(id),
      libraryId: Value(libraryId),
      mediaId: Value(mediaId),
      title: Value(title),
      titleSort: Value(titleSort),
      subtitle: subtitle == null && nullToAbsent
          ? const Value.absent()
          : Value(subtitle),
      authorDisplay: authorDisplay == null && nullToAbsent
          ? const Value.absent()
          : Value(authorDisplay),
      authorSort: authorSort == null && nullToAbsent
          ? const Value.absent()
          : Value(authorSort),
      narratorDisplay: narratorDisplay == null && nullToAbsent
          ? const Value.absent()
          : Value(narratorDisplay),
      seriesDisplay: seriesDisplay == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesDisplay),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      publisher: publisher == null && nullToAbsent
          ? const Value.absent()
          : Value(publisher),
      publishedYear: publishedYear == null && nullToAbsent
          ? const Value.absent()
          : Value(publishedYear),
      language: language == null && nullToAbsent
          ? const Value.absent()
          : Value(language),
      isbn: isbn == null && nullToAbsent ? const Value.absent() : Value(isbn),
      asin: asin == null && nullToAbsent ? const Value.absent() : Value(asin),
      explicit: Value(explicit),
      durationS: Value(durationS),
      sizeBytes: Value(sizeBytes),
      numTracks: Value(numTracks),
      hasCover: Value(hasCover),
      coverPalette: coverPalette == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPalette),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
      detailUpdatedAt: detailUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(detailUpdatedAt),
      lastSeenCrawl: Value(lastSeenCrawl),
      removedAt: removedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(removedAt),
    );
  }

  factory ItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemRow(
      pk: serializer.fromJson<int>(json['pk']),
      id: serializer.fromJson<String>(json['id']),
      libraryId: serializer.fromJson<String>(json['library_id']),
      mediaId: serializer.fromJson<String>(json['media_id']),
      title: serializer.fromJson<String>(json['title']),
      titleSort: serializer.fromJson<String>(json['title_sort']),
      subtitle: serializer.fromJson<String?>(json['subtitle']),
      authorDisplay: serializer.fromJson<String?>(json['author_display']),
      authorSort: serializer.fromJson<String?>(json['author_sort']),
      narratorDisplay: serializer.fromJson<String?>(json['narrator_display']),
      seriesDisplay: serializer.fromJson<String?>(json['series_display']),
      description: serializer.fromJson<String?>(json['description']),
      publisher: serializer.fromJson<String?>(json['publisher']),
      publishedYear: serializer.fromJson<int?>(json['published_year']),
      language: serializer.fromJson<String?>(json['language']),
      isbn: serializer.fromJson<String?>(json['isbn']),
      asin: serializer.fromJson<String?>(json['asin']),
      explicit: serializer.fromJson<bool>(json['explicit']),
      durationS: serializer.fromJson<double>(json['duration_s']),
      sizeBytes: serializer.fromJson<int>(json['size_bytes']),
      numTracks: serializer.fromJson<int>(json['num_tracks']),
      hasCover: serializer.fromJson<bool>(json['has_cover']),
      coverPalette: serializer.fromJson<String?>(json['cover_palette']),
      addedAt: serializer.fromJson<int>(json['added_at']),
      updatedAt: serializer.fromJson<int>(json['updated_at']),
      detailUpdatedAt: serializer.fromJson<int?>(json['detail_updated_at']),
      lastSeenCrawl: serializer.fromJson<int>(json['last_seen_crawl']),
      removedAt: serializer.fromJson<int?>(json['removed_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pk': serializer.toJson<int>(pk),
      'id': serializer.toJson<String>(id),
      'library_id': serializer.toJson<String>(libraryId),
      'media_id': serializer.toJson<String>(mediaId),
      'title': serializer.toJson<String>(title),
      'title_sort': serializer.toJson<String>(titleSort),
      'subtitle': serializer.toJson<String?>(subtitle),
      'author_display': serializer.toJson<String?>(authorDisplay),
      'author_sort': serializer.toJson<String?>(authorSort),
      'narrator_display': serializer.toJson<String?>(narratorDisplay),
      'series_display': serializer.toJson<String?>(seriesDisplay),
      'description': serializer.toJson<String?>(description),
      'publisher': serializer.toJson<String?>(publisher),
      'published_year': serializer.toJson<int?>(publishedYear),
      'language': serializer.toJson<String?>(language),
      'isbn': serializer.toJson<String?>(isbn),
      'asin': serializer.toJson<String?>(asin),
      'explicit': serializer.toJson<bool>(explicit),
      'duration_s': serializer.toJson<double>(durationS),
      'size_bytes': serializer.toJson<int>(sizeBytes),
      'num_tracks': serializer.toJson<int>(numTracks),
      'has_cover': serializer.toJson<bool>(hasCover),
      'cover_palette': serializer.toJson<String?>(coverPalette),
      'added_at': serializer.toJson<int>(addedAt),
      'updated_at': serializer.toJson<int>(updatedAt),
      'detail_updated_at': serializer.toJson<int?>(detailUpdatedAt),
      'last_seen_crawl': serializer.toJson<int>(lastSeenCrawl),
      'removed_at': serializer.toJson<int?>(removedAt),
    };
  }

  ItemRow copyWith({
    int? pk,
    String? id,
    String? libraryId,
    String? mediaId,
    String? title,
    String? titleSort,
    Value<String?> subtitle = const Value.absent(),
    Value<String?> authorDisplay = const Value.absent(),
    Value<String?> authorSort = const Value.absent(),
    Value<String?> narratorDisplay = const Value.absent(),
    Value<String?> seriesDisplay = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> publisher = const Value.absent(),
    Value<int?> publishedYear = const Value.absent(),
    Value<String?> language = const Value.absent(),
    Value<String?> isbn = const Value.absent(),
    Value<String?> asin = const Value.absent(),
    bool? explicit,
    double? durationS,
    int? sizeBytes,
    int? numTracks,
    bool? hasCover,
    Value<String?> coverPalette = const Value.absent(),
    int? addedAt,
    int? updatedAt,
    Value<int?> detailUpdatedAt = const Value.absent(),
    int? lastSeenCrawl,
    Value<int?> removedAt = const Value.absent(),
  }) => ItemRow(
    pk: pk ?? this.pk,
    id: id ?? this.id,
    libraryId: libraryId ?? this.libraryId,
    mediaId: mediaId ?? this.mediaId,
    title: title ?? this.title,
    titleSort: titleSort ?? this.titleSort,
    subtitle: subtitle.present ? subtitle.value : this.subtitle,
    authorDisplay: authorDisplay.present
        ? authorDisplay.value
        : this.authorDisplay,
    authorSort: authorSort.present ? authorSort.value : this.authorSort,
    narratorDisplay: narratorDisplay.present
        ? narratorDisplay.value
        : this.narratorDisplay,
    seriesDisplay: seriesDisplay.present
        ? seriesDisplay.value
        : this.seriesDisplay,
    description: description.present ? description.value : this.description,
    publisher: publisher.present ? publisher.value : this.publisher,
    publishedYear: publishedYear.present
        ? publishedYear.value
        : this.publishedYear,
    language: language.present ? language.value : this.language,
    isbn: isbn.present ? isbn.value : this.isbn,
    asin: asin.present ? asin.value : this.asin,
    explicit: explicit ?? this.explicit,
    durationS: durationS ?? this.durationS,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    numTracks: numTracks ?? this.numTracks,
    hasCover: hasCover ?? this.hasCover,
    coverPalette: coverPalette.present ? coverPalette.value : this.coverPalette,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    detailUpdatedAt: detailUpdatedAt.present
        ? detailUpdatedAt.value
        : this.detailUpdatedAt,
    lastSeenCrawl: lastSeenCrawl ?? this.lastSeenCrawl,
    removedAt: removedAt.present ? removedAt.value : this.removedAt,
  );
  ItemRow copyWithCompanion(ItemCompanion data) {
    return ItemRow(
      pk: data.pk.present ? data.pk.value : this.pk,
      id: data.id.present ? data.id.value : this.id,
      libraryId: data.libraryId.present ? data.libraryId.value : this.libraryId,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      title: data.title.present ? data.title.value : this.title,
      titleSort: data.titleSort.present ? data.titleSort.value : this.titleSort,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      authorDisplay: data.authorDisplay.present
          ? data.authorDisplay.value
          : this.authorDisplay,
      authorSort: data.authorSort.present
          ? data.authorSort.value
          : this.authorSort,
      narratorDisplay: data.narratorDisplay.present
          ? data.narratorDisplay.value
          : this.narratorDisplay,
      seriesDisplay: data.seriesDisplay.present
          ? data.seriesDisplay.value
          : this.seriesDisplay,
      description: data.description.present
          ? data.description.value
          : this.description,
      publisher: data.publisher.present ? data.publisher.value : this.publisher,
      publishedYear: data.publishedYear.present
          ? data.publishedYear.value
          : this.publishedYear,
      language: data.language.present ? data.language.value : this.language,
      isbn: data.isbn.present ? data.isbn.value : this.isbn,
      asin: data.asin.present ? data.asin.value : this.asin,
      explicit: data.explicit.present ? data.explicit.value : this.explicit,
      durationS: data.durationS.present ? data.durationS.value : this.durationS,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      numTracks: data.numTracks.present ? data.numTracks.value : this.numTracks,
      hasCover: data.hasCover.present ? data.hasCover.value : this.hasCover,
      coverPalette: data.coverPalette.present
          ? data.coverPalette.value
          : this.coverPalette,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      detailUpdatedAt: data.detailUpdatedAt.present
          ? data.detailUpdatedAt.value
          : this.detailUpdatedAt,
      lastSeenCrawl: data.lastSeenCrawl.present
          ? data.lastSeenCrawl.value
          : this.lastSeenCrawl,
      removedAt: data.removedAt.present ? data.removedAt.value : this.removedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemRow(')
          ..write('pk: $pk, ')
          ..write('id: $id, ')
          ..write('libraryId: $libraryId, ')
          ..write('mediaId: $mediaId, ')
          ..write('title: $title, ')
          ..write('titleSort: $titleSort, ')
          ..write('subtitle: $subtitle, ')
          ..write('authorDisplay: $authorDisplay, ')
          ..write('authorSort: $authorSort, ')
          ..write('narratorDisplay: $narratorDisplay, ')
          ..write('seriesDisplay: $seriesDisplay, ')
          ..write('description: $description, ')
          ..write('publisher: $publisher, ')
          ..write('publishedYear: $publishedYear, ')
          ..write('language: $language, ')
          ..write('isbn: $isbn, ')
          ..write('asin: $asin, ')
          ..write('explicit: $explicit, ')
          ..write('durationS: $durationS, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('numTracks: $numTracks, ')
          ..write('hasCover: $hasCover, ')
          ..write('coverPalette: $coverPalette, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('detailUpdatedAt: $detailUpdatedAt, ')
          ..write('lastSeenCrawl: $lastSeenCrawl, ')
          ..write('removedAt: $removedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    pk,
    id,
    libraryId,
    mediaId,
    title,
    titleSort,
    subtitle,
    authorDisplay,
    authorSort,
    narratorDisplay,
    seriesDisplay,
    description,
    publisher,
    publishedYear,
    language,
    isbn,
    asin,
    explicit,
    durationS,
    sizeBytes,
    numTracks,
    hasCover,
    coverPalette,
    addedAt,
    updatedAt,
    detailUpdatedAt,
    lastSeenCrawl,
    removedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemRow &&
          other.pk == this.pk &&
          other.id == this.id &&
          other.libraryId == this.libraryId &&
          other.mediaId == this.mediaId &&
          other.title == this.title &&
          other.titleSort == this.titleSort &&
          other.subtitle == this.subtitle &&
          other.authorDisplay == this.authorDisplay &&
          other.authorSort == this.authorSort &&
          other.narratorDisplay == this.narratorDisplay &&
          other.seriesDisplay == this.seriesDisplay &&
          other.description == this.description &&
          other.publisher == this.publisher &&
          other.publishedYear == this.publishedYear &&
          other.language == this.language &&
          other.isbn == this.isbn &&
          other.asin == this.asin &&
          other.explicit == this.explicit &&
          other.durationS == this.durationS &&
          other.sizeBytes == this.sizeBytes &&
          other.numTracks == this.numTracks &&
          other.hasCover == this.hasCover &&
          other.coverPalette == this.coverPalette &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt &&
          other.detailUpdatedAt == this.detailUpdatedAt &&
          other.lastSeenCrawl == this.lastSeenCrawl &&
          other.removedAt == this.removedAt);
}

class ItemCompanion extends UpdateCompanion<ItemRow> {
  final Value<int> pk;
  final Value<String> id;
  final Value<String> libraryId;
  final Value<String> mediaId;
  final Value<String> title;
  final Value<String> titleSort;
  final Value<String?> subtitle;
  final Value<String?> authorDisplay;
  final Value<String?> authorSort;
  final Value<String?> narratorDisplay;
  final Value<String?> seriesDisplay;
  final Value<String?> description;
  final Value<String?> publisher;
  final Value<int?> publishedYear;
  final Value<String?> language;
  final Value<String?> isbn;
  final Value<String?> asin;
  final Value<bool> explicit;
  final Value<double> durationS;
  final Value<int> sizeBytes;
  final Value<int> numTracks;
  final Value<bool> hasCover;
  final Value<String?> coverPalette;
  final Value<int> addedAt;
  final Value<int> updatedAt;
  final Value<int?> detailUpdatedAt;
  final Value<int> lastSeenCrawl;
  final Value<int?> removedAt;
  const ItemCompanion({
    this.pk = const Value.absent(),
    this.id = const Value.absent(),
    this.libraryId = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.title = const Value.absent(),
    this.titleSort = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.authorDisplay = const Value.absent(),
    this.authorSort = const Value.absent(),
    this.narratorDisplay = const Value.absent(),
    this.seriesDisplay = const Value.absent(),
    this.description = const Value.absent(),
    this.publisher = const Value.absent(),
    this.publishedYear = const Value.absent(),
    this.language = const Value.absent(),
    this.isbn = const Value.absent(),
    this.asin = const Value.absent(),
    this.explicit = const Value.absent(),
    this.durationS = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.numTracks = const Value.absent(),
    this.hasCover = const Value.absent(),
    this.coverPalette = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.detailUpdatedAt = const Value.absent(),
    this.lastSeenCrawl = const Value.absent(),
    this.removedAt = const Value.absent(),
  });
  ItemCompanion.insert({
    this.pk = const Value.absent(),
    required String id,
    required String libraryId,
    required String mediaId,
    required String title,
    required String titleSort,
    this.subtitle = const Value.absent(),
    this.authorDisplay = const Value.absent(),
    this.authorSort = const Value.absent(),
    this.narratorDisplay = const Value.absent(),
    this.seriesDisplay = const Value.absent(),
    this.description = const Value.absent(),
    this.publisher = const Value.absent(),
    this.publishedYear = const Value.absent(),
    this.language = const Value.absent(),
    this.isbn = const Value.absent(),
    this.asin = const Value.absent(),
    this.explicit = const Value.absent(),
    this.durationS = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.numTracks = const Value.absent(),
    this.hasCover = const Value.absent(),
    this.coverPalette = const Value.absent(),
    required int addedAt,
    required int updatedAt,
    this.detailUpdatedAt = const Value.absent(),
    this.lastSeenCrawl = const Value.absent(),
    this.removedAt = const Value.absent(),
  }) : id = Value(id),
       libraryId = Value(libraryId),
       mediaId = Value(mediaId),
       title = Value(title),
       titleSort = Value(titleSort),
       addedAt = Value(addedAt),
       updatedAt = Value(updatedAt);
  static Insertable<ItemRow> custom({
    Expression<int>? pk,
    Expression<String>? id,
    Expression<String>? libraryId,
    Expression<String>? mediaId,
    Expression<String>? title,
    Expression<String>? titleSort,
    Expression<String>? subtitle,
    Expression<String>? authorDisplay,
    Expression<String>? authorSort,
    Expression<String>? narratorDisplay,
    Expression<String>? seriesDisplay,
    Expression<String>? description,
    Expression<String>? publisher,
    Expression<int>? publishedYear,
    Expression<String>? language,
    Expression<String>? isbn,
    Expression<String>? asin,
    Expression<bool>? explicit,
    Expression<double>? durationS,
    Expression<int>? sizeBytes,
    Expression<int>? numTracks,
    Expression<bool>? hasCover,
    Expression<String>? coverPalette,
    Expression<int>? addedAt,
    Expression<int>? updatedAt,
    Expression<int>? detailUpdatedAt,
    Expression<int>? lastSeenCrawl,
    Expression<int>? removedAt,
  }) {
    return RawValuesInsertable({
      if (pk != null) 'pk': pk,
      if (id != null) 'id': id,
      if (libraryId != null) 'library_id': libraryId,
      if (mediaId != null) 'media_id': mediaId,
      if (title != null) 'title': title,
      if (titleSort != null) 'title_sort': titleSort,
      if (subtitle != null) 'subtitle': subtitle,
      if (authorDisplay != null) 'author_display': authorDisplay,
      if (authorSort != null) 'author_sort': authorSort,
      if (narratorDisplay != null) 'narrator_display': narratorDisplay,
      if (seriesDisplay != null) 'series_display': seriesDisplay,
      if (description != null) 'description': description,
      if (publisher != null) 'publisher': publisher,
      if (publishedYear != null) 'published_year': publishedYear,
      if (language != null) 'language': language,
      if (isbn != null) 'isbn': isbn,
      if (asin != null) 'asin': asin,
      if (explicit != null) 'explicit': explicit,
      if (durationS != null) 'duration_s': durationS,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (numTracks != null) 'num_tracks': numTracks,
      if (hasCover != null) 'has_cover': hasCover,
      if (coverPalette != null) 'cover_palette': coverPalette,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (detailUpdatedAt != null) 'detail_updated_at': detailUpdatedAt,
      if (lastSeenCrawl != null) 'last_seen_crawl': lastSeenCrawl,
      if (removedAt != null) 'removed_at': removedAt,
    });
  }

  ItemCompanion copyWith({
    Value<int>? pk,
    Value<String>? id,
    Value<String>? libraryId,
    Value<String>? mediaId,
    Value<String>? title,
    Value<String>? titleSort,
    Value<String?>? subtitle,
    Value<String?>? authorDisplay,
    Value<String?>? authorSort,
    Value<String?>? narratorDisplay,
    Value<String?>? seriesDisplay,
    Value<String?>? description,
    Value<String?>? publisher,
    Value<int?>? publishedYear,
    Value<String?>? language,
    Value<String?>? isbn,
    Value<String?>? asin,
    Value<bool>? explicit,
    Value<double>? durationS,
    Value<int>? sizeBytes,
    Value<int>? numTracks,
    Value<bool>? hasCover,
    Value<String?>? coverPalette,
    Value<int>? addedAt,
    Value<int>? updatedAt,
    Value<int?>? detailUpdatedAt,
    Value<int>? lastSeenCrawl,
    Value<int?>? removedAt,
  }) {
    return ItemCompanion(
      pk: pk ?? this.pk,
      id: id ?? this.id,
      libraryId: libraryId ?? this.libraryId,
      mediaId: mediaId ?? this.mediaId,
      title: title ?? this.title,
      titleSort: titleSort ?? this.titleSort,
      subtitle: subtitle ?? this.subtitle,
      authorDisplay: authorDisplay ?? this.authorDisplay,
      authorSort: authorSort ?? this.authorSort,
      narratorDisplay: narratorDisplay ?? this.narratorDisplay,
      seriesDisplay: seriesDisplay ?? this.seriesDisplay,
      description: description ?? this.description,
      publisher: publisher ?? this.publisher,
      publishedYear: publishedYear ?? this.publishedYear,
      language: language ?? this.language,
      isbn: isbn ?? this.isbn,
      asin: asin ?? this.asin,
      explicit: explicit ?? this.explicit,
      durationS: durationS ?? this.durationS,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      numTracks: numTracks ?? this.numTracks,
      hasCover: hasCover ?? this.hasCover,
      coverPalette: coverPalette ?? this.coverPalette,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      detailUpdatedAt: detailUpdatedAt ?? this.detailUpdatedAt,
      lastSeenCrawl: lastSeenCrawl ?? this.lastSeenCrawl,
      removedAt: removedAt ?? this.removedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pk.present) {
      map['pk'] = Variable<int>(pk.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (libraryId.present) {
      map['library_id'] = Variable<String>(libraryId.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleSort.present) {
      map['title_sort'] = Variable<String>(titleSort.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (authorDisplay.present) {
      map['author_display'] = Variable<String>(authorDisplay.value);
    }
    if (authorSort.present) {
      map['author_sort'] = Variable<String>(authorSort.value);
    }
    if (narratorDisplay.present) {
      map['narrator_display'] = Variable<String>(narratorDisplay.value);
    }
    if (seriesDisplay.present) {
      map['series_display'] = Variable<String>(seriesDisplay.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (publisher.present) {
      map['publisher'] = Variable<String>(publisher.value);
    }
    if (publishedYear.present) {
      map['published_year'] = Variable<int>(publishedYear.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (isbn.present) {
      map['isbn'] = Variable<String>(isbn.value);
    }
    if (asin.present) {
      map['asin'] = Variable<String>(asin.value);
    }
    if (explicit.present) {
      map['explicit'] = Variable<bool>(explicit.value);
    }
    if (durationS.present) {
      map['duration_s'] = Variable<double>(durationS.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (numTracks.present) {
      map['num_tracks'] = Variable<int>(numTracks.value);
    }
    if (hasCover.present) {
      map['has_cover'] = Variable<bool>(hasCover.value);
    }
    if (coverPalette.present) {
      map['cover_palette'] = Variable<String>(coverPalette.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (detailUpdatedAt.present) {
      map['detail_updated_at'] = Variable<int>(detailUpdatedAt.value);
    }
    if (lastSeenCrawl.present) {
      map['last_seen_crawl'] = Variable<int>(lastSeenCrawl.value);
    }
    if (removedAt.present) {
      map['removed_at'] = Variable<int>(removedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemCompanion(')
          ..write('pk: $pk, ')
          ..write('id: $id, ')
          ..write('libraryId: $libraryId, ')
          ..write('mediaId: $mediaId, ')
          ..write('title: $title, ')
          ..write('titleSort: $titleSort, ')
          ..write('subtitle: $subtitle, ')
          ..write('authorDisplay: $authorDisplay, ')
          ..write('authorSort: $authorSort, ')
          ..write('narratorDisplay: $narratorDisplay, ')
          ..write('seriesDisplay: $seriesDisplay, ')
          ..write('description: $description, ')
          ..write('publisher: $publisher, ')
          ..write('publishedYear: $publishedYear, ')
          ..write('language: $language, ')
          ..write('isbn: $isbn, ')
          ..write('asin: $asin, ')
          ..write('explicit: $explicit, ')
          ..write('durationS: $durationS, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('numTracks: $numTracks, ')
          ..write('hasCover: $hasCover, ')
          ..write('coverPalette: $coverPalette, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('detailUpdatedAt: $detailUpdatedAt, ')
          ..write('lastSeenCrawl: $lastSeenCrawl, ')
          ..write('removedAt: $removedAt')
          ..write(')'))
        .toString();
  }
}

class Track extends Table with TableInfo<Track, TrackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Track(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES item(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _trackIndexMeta = const VerificationMeta(
    'trackIndex',
  );
  late final GeneratedColumn<int> trackIndex = GeneratedColumn<int>(
    'track_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _inoMeta = const VerificationMeta('ino');
  late final GeneratedColumn<String> ino = GeneratedColumn<String>(
    'ino',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _filenameMeta = const VerificationMeta(
    'filename',
  );
  late final GeneratedColumn<String> filename = GeneratedColumn<String>(
    'filename',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _codecMeta = const VerificationMeta('codec');
  late final GeneratedColumn<String> codec = GeneratedColumn<String>(
    'codec',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _startOffsetSMeta = const VerificationMeta(
    'startOffsetS',
  );
  late final GeneratedColumn<double> startOffsetS = GeneratedColumn<double>(
    'start_offset_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _durationSMeta = const VerificationMeta(
    'durationS',
  );
  late final GeneratedColumn<double> durationS = GeneratedColumn<double>(
    'duration_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    trackIndex,
    ino,
    filename,
    mimeType,
    codec,
    startOffsetS,
    durationS,
    sizeBytes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('track_index')) {
      context.handle(
        _trackIndexMeta,
        trackIndex.isAcceptableOrUnknown(data['track_index']!, _trackIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_trackIndexMeta);
    }
    if (data.containsKey('ino')) {
      context.handle(
        _inoMeta,
        ino.isAcceptableOrUnknown(data['ino']!, _inoMeta),
      );
    } else if (isInserting) {
      context.missing(_inoMeta);
    }
    if (data.containsKey('filename')) {
      context.handle(
        _filenameMeta,
        filename.isAcceptableOrUnknown(data['filename']!, _filenameMeta),
      );
    } else if (isInserting) {
      context.missing(_filenameMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('codec')) {
      context.handle(
        _codecMeta,
        codec.isAcceptableOrUnknown(data['codec']!, _codecMeta),
      );
    }
    if (data.containsKey('start_offset_s')) {
      context.handle(
        _startOffsetSMeta,
        startOffsetS.isAcceptableOrUnknown(
          data['start_offset_s']!,
          _startOffsetSMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startOffsetSMeta);
    }
    if (data.containsKey('duration_s')) {
      context.handle(
        _durationSMeta,
        durationS.isAcceptableOrUnknown(data['duration_s']!, _durationSMeta),
      );
    } else if (isInserting) {
      context.missing(_durationSMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, trackIndex};
  @override
  TrackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      trackIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_index'],
      )!,
      ino: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ino'],
      )!,
      filename: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filename'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      codec: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codec'],
      ),
      startOffsetS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}start_offset_s'],
      )!,
      durationS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}duration_s'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      ),
    );
  }

  @override
  Track createAlias(String alias) {
    return Track(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (item_id, track_index)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class TrackRow extends DataClass implements Insertable<TrackRow> {
  final String itemId;
  final int trackIndex;
  final String ino;

  /// file id used in ABS file URLs
  final String filename;
  final String? mimeType;
  final String? codec;
  final double startOffsetS;
  final double durationS;
  final int? sizeBytes;
  const TrackRow({
    required this.itemId,
    required this.trackIndex,
    required this.ino,
    required this.filename,
    this.mimeType,
    this.codec,
    required this.startOffsetS,
    required this.durationS,
    this.sizeBytes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['track_index'] = Variable<int>(trackIndex);
    map['ino'] = Variable<String>(ino);
    map['filename'] = Variable<String>(filename);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || codec != null) {
      map['codec'] = Variable<String>(codec);
    }
    map['start_offset_s'] = Variable<double>(startOffsetS);
    map['duration_s'] = Variable<double>(durationS);
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    return map;
  }

  TrackCompanion toCompanion(bool nullToAbsent) {
    return TrackCompanion(
      itemId: Value(itemId),
      trackIndex: Value(trackIndex),
      ino: Value(ino),
      filename: Value(filename),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      codec: codec == null && nullToAbsent
          ? const Value.absent()
          : Value(codec),
      startOffsetS: Value(startOffsetS),
      durationS: Value(durationS),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
    );
  }

  factory TrackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      trackIndex: serializer.fromJson<int>(json['track_index']),
      ino: serializer.fromJson<String>(json['ino']),
      filename: serializer.fromJson<String>(json['filename']),
      mimeType: serializer.fromJson<String?>(json['mime_type']),
      codec: serializer.fromJson<String?>(json['codec']),
      startOffsetS: serializer.fromJson<double>(json['start_offset_s']),
      durationS: serializer.fromJson<double>(json['duration_s']),
      sizeBytes: serializer.fromJson<int?>(json['size_bytes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'track_index': serializer.toJson<int>(trackIndex),
      'ino': serializer.toJson<String>(ino),
      'filename': serializer.toJson<String>(filename),
      'mime_type': serializer.toJson<String?>(mimeType),
      'codec': serializer.toJson<String?>(codec),
      'start_offset_s': serializer.toJson<double>(startOffsetS),
      'duration_s': serializer.toJson<double>(durationS),
      'size_bytes': serializer.toJson<int?>(sizeBytes),
    };
  }

  TrackRow copyWith({
    String? itemId,
    int? trackIndex,
    String? ino,
    String? filename,
    Value<String?> mimeType = const Value.absent(),
    Value<String?> codec = const Value.absent(),
    double? startOffsetS,
    double? durationS,
    Value<int?> sizeBytes = const Value.absent(),
  }) => TrackRow(
    itemId: itemId ?? this.itemId,
    trackIndex: trackIndex ?? this.trackIndex,
    ino: ino ?? this.ino,
    filename: filename ?? this.filename,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    codec: codec.present ? codec.value : this.codec,
    startOffsetS: startOffsetS ?? this.startOffsetS,
    durationS: durationS ?? this.durationS,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
  );
  TrackRow copyWithCompanion(TrackCompanion data) {
    return TrackRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      trackIndex: data.trackIndex.present
          ? data.trackIndex.value
          : this.trackIndex,
      ino: data.ino.present ? data.ino.value : this.ino,
      filename: data.filename.present ? data.filename.value : this.filename,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      codec: data.codec.present ? data.codec.value : this.codec,
      startOffsetS: data.startOffsetS.present
          ? data.startOffsetS.value
          : this.startOffsetS,
      durationS: data.durationS.present ? data.durationS.value : this.durationS,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackRow(')
          ..write('itemId: $itemId, ')
          ..write('trackIndex: $trackIndex, ')
          ..write('ino: $ino, ')
          ..write('filename: $filename, ')
          ..write('mimeType: $mimeType, ')
          ..write('codec: $codec, ')
          ..write('startOffsetS: $startOffsetS, ')
          ..write('durationS: $durationS, ')
          ..write('sizeBytes: $sizeBytes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    itemId,
    trackIndex,
    ino,
    filename,
    mimeType,
    codec,
    startOffsetS,
    durationS,
    sizeBytes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackRow &&
          other.itemId == this.itemId &&
          other.trackIndex == this.trackIndex &&
          other.ino == this.ino &&
          other.filename == this.filename &&
          other.mimeType == this.mimeType &&
          other.codec == this.codec &&
          other.startOffsetS == this.startOffsetS &&
          other.durationS == this.durationS &&
          other.sizeBytes == this.sizeBytes);
}

class TrackCompanion extends UpdateCompanion<TrackRow> {
  final Value<String> itemId;
  final Value<int> trackIndex;
  final Value<String> ino;
  final Value<String> filename;
  final Value<String?> mimeType;
  final Value<String?> codec;
  final Value<double> startOffsetS;
  final Value<double> durationS;
  final Value<int?> sizeBytes;
  const TrackCompanion({
    this.itemId = const Value.absent(),
    this.trackIndex = const Value.absent(),
    this.ino = const Value.absent(),
    this.filename = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.codec = const Value.absent(),
    this.startOffsetS = const Value.absent(),
    this.durationS = const Value.absent(),
    this.sizeBytes = const Value.absent(),
  });
  TrackCompanion.insert({
    required String itemId,
    required int trackIndex,
    required String ino,
    required String filename,
    this.mimeType = const Value.absent(),
    this.codec = const Value.absent(),
    required double startOffsetS,
    required double durationS,
    this.sizeBytes = const Value.absent(),
  }) : itemId = Value(itemId),
       trackIndex = Value(trackIndex),
       ino = Value(ino),
       filename = Value(filename),
       startOffsetS = Value(startOffsetS),
       durationS = Value(durationS);
  static Insertable<TrackRow> custom({
    Expression<String>? itemId,
    Expression<int>? trackIndex,
    Expression<String>? ino,
    Expression<String>? filename,
    Expression<String>? mimeType,
    Expression<String>? codec,
    Expression<double>? startOffsetS,
    Expression<double>? durationS,
    Expression<int>? sizeBytes,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (trackIndex != null) 'track_index': trackIndex,
      if (ino != null) 'ino': ino,
      if (filename != null) 'filename': filename,
      if (mimeType != null) 'mime_type': mimeType,
      if (codec != null) 'codec': codec,
      if (startOffsetS != null) 'start_offset_s': startOffsetS,
      if (durationS != null) 'duration_s': durationS,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
    });
  }

  TrackCompanion copyWith({
    Value<String>? itemId,
    Value<int>? trackIndex,
    Value<String>? ino,
    Value<String>? filename,
    Value<String?>? mimeType,
    Value<String?>? codec,
    Value<double>? startOffsetS,
    Value<double>? durationS,
    Value<int?>? sizeBytes,
  }) {
    return TrackCompanion(
      itemId: itemId ?? this.itemId,
      trackIndex: trackIndex ?? this.trackIndex,
      ino: ino ?? this.ino,
      filename: filename ?? this.filename,
      mimeType: mimeType ?? this.mimeType,
      codec: codec ?? this.codec,
      startOffsetS: startOffsetS ?? this.startOffsetS,
      durationS: durationS ?? this.durationS,
      sizeBytes: sizeBytes ?? this.sizeBytes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (trackIndex.present) {
      map['track_index'] = Variable<int>(trackIndex.value);
    }
    if (ino.present) {
      map['ino'] = Variable<String>(ino.value);
    }
    if (filename.present) {
      map['filename'] = Variable<String>(filename.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (codec.present) {
      map['codec'] = Variable<String>(codec.value);
    }
    if (startOffsetS.present) {
      map['start_offset_s'] = Variable<double>(startOffsetS.value);
    }
    if (durationS.present) {
      map['duration_s'] = Variable<double>(durationS.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackCompanion(')
          ..write('itemId: $itemId, ')
          ..write('trackIndex: $trackIndex, ')
          ..write('ino: $ino, ')
          ..write('filename: $filename, ')
          ..write('mimeType: $mimeType, ')
          ..write('codec: $codec, ')
          ..write('startOffsetS: $startOffsetS, ')
          ..write('durationS: $durationS, ')
          ..write('sizeBytes: $sizeBytes')
          ..write(')'))
        .toString();
  }
}

class Chapter extends Table with TableInfo<Chapter, ChapterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Chapter(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES item(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _chapterIndexMeta = const VerificationMeta(
    'chapterIndex',
  );
  late final GeneratedColumn<int> chapterIndex = GeneratedColumn<int>(
    'chapter_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _startSMeta = const VerificationMeta('startS');
  late final GeneratedColumn<double> startS = GeneratedColumn<double>(
    'start_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _endSMeta = const VerificationMeta('endS');
  late final GeneratedColumn<double> endS = GeneratedColumn<double>(
    'end_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    chapterIndex,
    title,
    startS,
    endS,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chapter';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChapterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('chapter_index')) {
      context.handle(
        _chapterIndexMeta,
        chapterIndex.isAcceptableOrUnknown(
          data['chapter_index']!,
          _chapterIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterIndexMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('start_s')) {
      context.handle(
        _startSMeta,
        startS.isAcceptableOrUnknown(data['start_s']!, _startSMeta),
      );
    } else if (isInserting) {
      context.missing(_startSMeta);
    }
    if (data.containsKey('end_s')) {
      context.handle(
        _endSMeta,
        endS.isAcceptableOrUnknown(data['end_s']!, _endSMeta),
      );
    } else if (isInserting) {
      context.missing(_endSMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, chapterIndex};
  @override
  ChapterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChapterRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      chapterIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter_index'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      startS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}start_s'],
      )!,
      endS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}end_s'],
      )!,
    );
  }

  @override
  Chapter createAlias(String alias) {
    return Chapter(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (item_id, chapter_index)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ChapterRow extends DataClass implements Insertable<ChapterRow> {
  final String itemId;
  final int chapterIndex;
  final String title;
  final double startS;
  final double endS;
  const ChapterRow({
    required this.itemId,
    required this.chapterIndex,
    required this.title,
    required this.startS,
    required this.endS,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['chapter_index'] = Variable<int>(chapterIndex);
    map['title'] = Variable<String>(title);
    map['start_s'] = Variable<double>(startS);
    map['end_s'] = Variable<double>(endS);
    return map;
  }

  ChapterCompanion toCompanion(bool nullToAbsent) {
    return ChapterCompanion(
      itemId: Value(itemId),
      chapterIndex: Value(chapterIndex),
      title: Value(title),
      startS: Value(startS),
      endS: Value(endS),
    );
  }

  factory ChapterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChapterRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      chapterIndex: serializer.fromJson<int>(json['chapter_index']),
      title: serializer.fromJson<String>(json['title']),
      startS: serializer.fromJson<double>(json['start_s']),
      endS: serializer.fromJson<double>(json['end_s']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'chapter_index': serializer.toJson<int>(chapterIndex),
      'title': serializer.toJson<String>(title),
      'start_s': serializer.toJson<double>(startS),
      'end_s': serializer.toJson<double>(endS),
    };
  }

  ChapterRow copyWith({
    String? itemId,
    int? chapterIndex,
    String? title,
    double? startS,
    double? endS,
  }) => ChapterRow(
    itemId: itemId ?? this.itemId,
    chapterIndex: chapterIndex ?? this.chapterIndex,
    title: title ?? this.title,
    startS: startS ?? this.startS,
    endS: endS ?? this.endS,
  );
  ChapterRow copyWithCompanion(ChapterCompanion data) {
    return ChapterRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      chapterIndex: data.chapterIndex.present
          ? data.chapterIndex.value
          : this.chapterIndex,
      title: data.title.present ? data.title.value : this.title,
      startS: data.startS.present ? data.startS.value : this.startS,
      endS: data.endS.present ? data.endS.value : this.endS,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChapterRow(')
          ..write('itemId: $itemId, ')
          ..write('chapterIndex: $chapterIndex, ')
          ..write('title: $title, ')
          ..write('startS: $startS, ')
          ..write('endS: $endS')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, chapterIndex, title, startS, endS);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChapterRow &&
          other.itemId == this.itemId &&
          other.chapterIndex == this.chapterIndex &&
          other.title == this.title &&
          other.startS == this.startS &&
          other.endS == this.endS);
}

class ChapterCompanion extends UpdateCompanion<ChapterRow> {
  final Value<String> itemId;
  final Value<int> chapterIndex;
  final Value<String> title;
  final Value<double> startS;
  final Value<double> endS;
  const ChapterCompanion({
    this.itemId = const Value.absent(),
    this.chapterIndex = const Value.absent(),
    this.title = const Value.absent(),
    this.startS = const Value.absent(),
    this.endS = const Value.absent(),
  });
  ChapterCompanion.insert({
    required String itemId,
    required int chapterIndex,
    required String title,
    required double startS,
    required double endS,
  }) : itemId = Value(itemId),
       chapterIndex = Value(chapterIndex),
       title = Value(title),
       startS = Value(startS),
       endS = Value(endS);
  static Insertable<ChapterRow> custom({
    Expression<String>? itemId,
    Expression<int>? chapterIndex,
    Expression<String>? title,
    Expression<double>? startS,
    Expression<double>? endS,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (chapterIndex != null) 'chapter_index': chapterIndex,
      if (title != null) 'title': title,
      if (startS != null) 'start_s': startS,
      if (endS != null) 'end_s': endS,
    });
  }

  ChapterCompanion copyWith({
    Value<String>? itemId,
    Value<int>? chapterIndex,
    Value<String>? title,
    Value<double>? startS,
    Value<double>? endS,
  }) {
    return ChapterCompanion(
      itemId: itemId ?? this.itemId,
      chapterIndex: chapterIndex ?? this.chapterIndex,
      title: title ?? this.title,
      startS: startS ?? this.startS,
      endS: endS ?? this.endS,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (chapterIndex.present) {
      map['chapter_index'] = Variable<int>(chapterIndex.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (startS.present) {
      map['start_s'] = Variable<double>(startS.value);
    }
    if (endS.present) {
      map['end_s'] = Variable<double>(endS.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChapterCompanion(')
          ..write('itemId: $itemId, ')
          ..write('chapterIndex: $chapterIndex, ')
          ..write('title: $title, ')
          ..write('startS: $startS, ')
          ..write('endS: $endS')
          ..write(')'))
        .toString();
  }
}

class Author extends Table with TableInfo<Author, AuthorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Author(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'author';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuthorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuthorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuthorRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  Author createAlias(String alias) {
    return Author(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AuthorRow extends DataClass implements Insertable<AuthorRow> {
  final String id;
  final String name;
  const AuthorRow({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  AuthorCompanion toCompanion(bool nullToAbsent) {
    return AuthorCompanion(id: Value(id), name: Value(name));
  }

  factory AuthorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuthorRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  AuthorRow copyWith({String? id, String? name}) =>
      AuthorRow(id: id ?? this.id, name: name ?? this.name);
  AuthorRow copyWithCompanion(AuthorCompanion data) {
    return AuthorRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuthorRow(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuthorRow && other.id == this.id && other.name == this.name);
}

class AuthorCompanion extends UpdateCompanion<AuthorRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> rowid;
  const AuthorCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AuthorCompanion.insert({
    required String id,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<AuthorRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AuthorCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return AuthorCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuthorCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ItemAuthor extends Table with TableInfo<ItemAuthor, ItemAuthorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ItemAuthor(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES item(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES author(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [itemId, authorId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_author';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemAuthorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, authorId};
  @override
  ItemAuthorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemAuthorRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  ItemAuthor createAlias(String alias) {
    return ItemAuthor(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (item_id, author_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ItemAuthorRow extends DataClass implements Insertable<ItemAuthorRow> {
  final String itemId;
  final String authorId;
  final int position;
  const ItemAuthorRow({
    required this.itemId,
    required this.authorId,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['author_id'] = Variable<String>(authorId);
    map['position'] = Variable<int>(position);
    return map;
  }

  ItemAuthorCompanion toCompanion(bool nullToAbsent) {
    return ItemAuthorCompanion(
      itemId: Value(itemId),
      authorId: Value(authorId),
      position: Value(position),
    );
  }

  factory ItemAuthorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemAuthorRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      authorId: serializer.fromJson<String>(json['author_id']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'author_id': serializer.toJson<String>(authorId),
      'position': serializer.toJson<int>(position),
    };
  }

  ItemAuthorRow copyWith({String? itemId, String? authorId, int? position}) =>
      ItemAuthorRow(
        itemId: itemId ?? this.itemId,
        authorId: authorId ?? this.authorId,
        position: position ?? this.position,
      );
  ItemAuthorRow copyWithCompanion(ItemAuthorCompanion data) {
    return ItemAuthorRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemAuthorRow(')
          ..write('itemId: $itemId, ')
          ..write('authorId: $authorId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, authorId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemAuthorRow &&
          other.itemId == this.itemId &&
          other.authorId == this.authorId &&
          other.position == this.position);
}

class ItemAuthorCompanion extends UpdateCompanion<ItemAuthorRow> {
  final Value<String> itemId;
  final Value<String> authorId;
  final Value<int> position;
  const ItemAuthorCompanion({
    this.itemId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.position = const Value.absent(),
  });
  ItemAuthorCompanion.insert({
    required String itemId,
    required String authorId,
    required int position,
  }) : itemId = Value(itemId),
       authorId = Value(authorId),
       position = Value(position);
  static Insertable<ItemAuthorRow> custom({
    Expression<String>? itemId,
    Expression<String>? authorId,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (authorId != null) 'author_id': authorId,
      if (position != null) 'position': position,
    });
  }

  ItemAuthorCompanion copyWith({
    Value<String>? itemId,
    Value<String>? authorId,
    Value<int>? position,
  }) {
    return ItemAuthorCompanion(
      itemId: itemId ?? this.itemId,
      authorId: authorId ?? this.authorId,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemAuthorCompanion(')
          ..write('itemId: $itemId, ')
          ..write('authorId: $authorId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class Series extends Table with TableInfo<Series, SeriesRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Series(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'series';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeriesRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SeriesRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeriesRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  Series createAlias(String alias) {
    return Series(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class SeriesRow extends DataClass implements Insertable<SeriesRow> {
  final String id;
  final String name;
  const SeriesRow({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  SeriesCompanion toCompanion(bool nullToAbsent) {
    return SeriesCompanion(id: Value(id), name: Value(name));
  }

  factory SeriesRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeriesRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  SeriesRow copyWith({String? id, String? name}) =>
      SeriesRow(id: id ?? this.id, name: name ?? this.name);
  SeriesRow copyWithCompanion(SeriesCompanion data) {
    return SeriesRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeriesRow(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeriesRow && other.id == this.id && other.name == this.name);
}

class SeriesCompanion extends UpdateCompanion<SeriesRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> rowid;
  const SeriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeriesCompanion.insert({
    required String id,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<SeriesRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return SeriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ItemSeries extends Table with TableInfo<ItemSeries, ItemSeriesRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ItemSeries(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES item(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _seriesIdMeta = const VerificationMeta(
    'seriesId',
  );
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
    'series_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES series(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  late final GeneratedColumn<String> sequence = GeneratedColumn<String>(
    'sequence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sequenceSortMeta = const VerificationMeta(
    'sequenceSort',
  );
  late final GeneratedColumn<double> sequenceSort = GeneratedColumn<double>(
    'sequence_sort',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    seriesId,
    sequence,
    sequenceSort,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_series';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemSeriesRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('series_id')) {
      context.handle(
        _seriesIdMeta,
        seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta),
      );
    } else if (isInserting) {
      context.missing(_seriesIdMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('sequence_sort')) {
      context.handle(
        _sequenceSortMeta,
        sequenceSort.isAcceptableOrUnknown(
          data['sequence_sort']!,
          _sequenceSortMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, seriesId};
  @override
  ItemSeriesRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemSeriesRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      seriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series_id'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sequence'],
      ),
      sequenceSort: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sequence_sort'],
      ),
    );
  }

  @override
  ItemSeries createAlias(String alias) {
    return ItemSeries(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (item_id, series_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ItemSeriesRow extends DataClass implements Insertable<ItemSeriesRow> {
  final String itemId;
  final String seriesId;
  final String? sequence;

  /// ABS allows "1.5", "2-3"
  final double? sequenceSort;
  const ItemSeriesRow({
    required this.itemId,
    required this.seriesId,
    this.sequence,
    this.sequenceSort,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['series_id'] = Variable<String>(seriesId);
    if (!nullToAbsent || sequence != null) {
      map['sequence'] = Variable<String>(sequence);
    }
    if (!nullToAbsent || sequenceSort != null) {
      map['sequence_sort'] = Variable<double>(sequenceSort);
    }
    return map;
  }

  ItemSeriesCompanion toCompanion(bool nullToAbsent) {
    return ItemSeriesCompanion(
      itemId: Value(itemId),
      seriesId: Value(seriesId),
      sequence: sequence == null && nullToAbsent
          ? const Value.absent()
          : Value(sequence),
      sequenceSort: sequenceSort == null && nullToAbsent
          ? const Value.absent()
          : Value(sequenceSort),
    );
  }

  factory ItemSeriesRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemSeriesRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      seriesId: serializer.fromJson<String>(json['series_id']),
      sequence: serializer.fromJson<String?>(json['sequence']),
      sequenceSort: serializer.fromJson<double?>(json['sequence_sort']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'series_id': serializer.toJson<String>(seriesId),
      'sequence': serializer.toJson<String?>(sequence),
      'sequence_sort': serializer.toJson<double?>(sequenceSort),
    };
  }

  ItemSeriesRow copyWith({
    String? itemId,
    String? seriesId,
    Value<String?> sequence = const Value.absent(),
    Value<double?> sequenceSort = const Value.absent(),
  }) => ItemSeriesRow(
    itemId: itemId ?? this.itemId,
    seriesId: seriesId ?? this.seriesId,
    sequence: sequence.present ? sequence.value : this.sequence,
    sequenceSort: sequenceSort.present ? sequenceSort.value : this.sequenceSort,
  );
  ItemSeriesRow copyWithCompanion(ItemSeriesCompanion data) {
    return ItemSeriesRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      sequenceSort: data.sequenceSort.present
          ? data.sequenceSort.value
          : this.sequenceSort,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemSeriesRow(')
          ..write('itemId: $itemId, ')
          ..write('seriesId: $seriesId, ')
          ..write('sequence: $sequence, ')
          ..write('sequenceSort: $sequenceSort')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, seriesId, sequence, sequenceSort);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemSeriesRow &&
          other.itemId == this.itemId &&
          other.seriesId == this.seriesId &&
          other.sequence == this.sequence &&
          other.sequenceSort == this.sequenceSort);
}

class ItemSeriesCompanion extends UpdateCompanion<ItemSeriesRow> {
  final Value<String> itemId;
  final Value<String> seriesId;
  final Value<String?> sequence;
  final Value<double?> sequenceSort;
  const ItemSeriesCompanion({
    this.itemId = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.sequence = const Value.absent(),
    this.sequenceSort = const Value.absent(),
  });
  ItemSeriesCompanion.insert({
    required String itemId,
    required String seriesId,
    this.sequence = const Value.absent(),
    this.sequenceSort = const Value.absent(),
  }) : itemId = Value(itemId),
       seriesId = Value(seriesId);
  static Insertable<ItemSeriesRow> custom({
    Expression<String>? itemId,
    Expression<String>? seriesId,
    Expression<String>? sequence,
    Expression<double>? sequenceSort,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (seriesId != null) 'series_id': seriesId,
      if (sequence != null) 'sequence': sequence,
      if (sequenceSort != null) 'sequence_sort': sequenceSort,
    });
  }

  ItemSeriesCompanion copyWith({
    Value<String>? itemId,
    Value<String>? seriesId,
    Value<String?>? sequence,
    Value<double?>? sequenceSort,
  }) {
    return ItemSeriesCompanion(
      itemId: itemId ?? this.itemId,
      seriesId: seriesId ?? this.seriesId,
      sequence: sequence ?? this.sequence,
      sequenceSort: sequenceSort ?? this.sequenceSort,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<String>(sequence.value);
    }
    if (sequenceSort.present) {
      map['sequence_sort'] = Variable<double>(sequenceSort.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemSeriesCompanion(')
          ..write('itemId: $itemId, ')
          ..write('seriesId: $seriesId, ')
          ..write('sequence: $sequence, ')
          ..write('sequenceSort: $sequenceSort')
          ..write(')'))
        .toString();
  }
}

class ItemFacet extends Table with TableInfo<ItemFacet, ItemFacetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ItemFacet(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES item(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (kind IN (\'narrator\', \'genre\', \'tag\'))',
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [itemId, kind, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_facet';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemFacetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, kind, value};
  @override
  ItemFacetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemFacetRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  ItemFacet createAlias(String alias) {
    return ItemFacet(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (item_id, kind, value)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ItemFacetRow extends DataClass implements Insertable<ItemFacetRow> {
  final String itemId;
  final String kind;
  final String value;
  const ItemFacetRow({
    required this.itemId,
    required this.kind,
    required this.value,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['kind'] = Variable<String>(kind);
    map['value'] = Variable<String>(value);
    return map;
  }

  ItemFacetCompanion toCompanion(bool nullToAbsent) {
    return ItemFacetCompanion(
      itemId: Value(itemId),
      kind: Value(kind),
      value: Value(value),
    );
  }

  factory ItemFacetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemFacetRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      kind: serializer.fromJson<String>(json['kind']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'kind': serializer.toJson<String>(kind),
      'value': serializer.toJson<String>(value),
    };
  }

  ItemFacetRow copyWith({String? itemId, String? kind, String? value}) =>
      ItemFacetRow(
        itemId: itemId ?? this.itemId,
        kind: kind ?? this.kind,
        value: value ?? this.value,
      );
  ItemFacetRow copyWithCompanion(ItemFacetCompanion data) {
    return ItemFacetRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      kind: data.kind.present ? data.kind.value : this.kind,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemFacetRow(')
          ..write('itemId: $itemId, ')
          ..write('kind: $kind, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, kind, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemFacetRow &&
          other.itemId == this.itemId &&
          other.kind == this.kind &&
          other.value == this.value);
}

class ItemFacetCompanion extends UpdateCompanion<ItemFacetRow> {
  final Value<String> itemId;
  final Value<String> kind;
  final Value<String> value;
  const ItemFacetCompanion({
    this.itemId = const Value.absent(),
    this.kind = const Value.absent(),
    this.value = const Value.absent(),
  });
  ItemFacetCompanion.insert({
    required String itemId,
    required String kind,
    required String value,
  }) : itemId = Value(itemId),
       kind = Value(kind),
       value = Value(value);
  static Insertable<ItemFacetRow> custom({
    Expression<String>? itemId,
    Expression<String>? kind,
    Expression<String>? value,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (kind != null) 'kind': kind,
      if (value != null) 'value': value,
    });
  }

  ItemFacetCompanion copyWith({
    Value<String>? itemId,
    Value<String>? kind,
    Value<String>? value,
  }) {
    return ItemFacetCompanion(
      itemId: itemId ?? this.itemId,
      kind: kind ?? this.kind,
      value: value ?? this.value,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemFacetCompanion(')
          ..write('itemId: $itemId, ')
          ..write('kind: $kind, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }
}

class ItemFts extends Table
    with TableInfo<ItemFts, ItemFt>, VirtualTableInfo<ItemFts, ItemFt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ItemFts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _authorsMeta = const VerificationMeta(
    'authors',
  );
  late final GeneratedColumn<String> authors = GeneratedColumn<String>(
    'authors',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _narratorsMeta = const VerificationMeta(
    'narrators',
  );
  late final GeneratedColumn<String> narrators = GeneratedColumn<String>(
    'narrators',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _seriesMeta = const VerificationMeta('series');
  late final GeneratedColumn<String> series = GeneratedColumn<String>(
    'series',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _genresMeta = const VerificationMeta('genres');
  late final GeneratedColumn<String> genres = GeneratedColumn<String>(
    'genres',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    title,
    subtitle,
    authors,
    narrators,
    series,
    genres,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_fts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemFt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    } else if (isInserting) {
      context.missing(_subtitleMeta);
    }
    if (data.containsKey('authors')) {
      context.handle(
        _authorsMeta,
        authors.isAcceptableOrUnknown(data['authors']!, _authorsMeta),
      );
    } else if (isInserting) {
      context.missing(_authorsMeta);
    }
    if (data.containsKey('narrators')) {
      context.handle(
        _narratorsMeta,
        narrators.isAcceptableOrUnknown(data['narrators']!, _narratorsMeta),
      );
    } else if (isInserting) {
      context.missing(_narratorsMeta);
    }
    if (data.containsKey('series')) {
      context.handle(
        _seriesMeta,
        series.isAcceptableOrUnknown(data['series']!, _seriesMeta),
      );
    } else if (isInserting) {
      context.missing(_seriesMeta);
    }
    if (data.containsKey('genres')) {
      context.handle(
        _genresMeta,
        genres.isAcceptableOrUnknown(data['genres']!, _genresMeta),
      );
    } else if (isInserting) {
      context.missing(_genresMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  ItemFt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemFt(
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      )!,
      authors: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}authors'],
      )!,
      narrators: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}narrators'],
      )!,
      series: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series'],
      )!,
      genres: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genres'],
      )!,
    );
  }

  @override
  ItemFts createAlias(String alias) {
    return ItemFts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(title, subtitle, authors, narrators, series, genres, tokenize = \'unicode61 remove_diacritics 2\', prefix = \'2 3\')';
}

class ItemFt extends DataClass implements Insertable<ItemFt> {
  final String title;
  final String subtitle;
  final String authors;
  final String narrators;
  final String series;
  final String genres;
  const ItemFt({
    required this.title,
    required this.subtitle,
    required this.authors,
    required this.narrators,
    required this.series,
    required this.genres,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['title'] = Variable<String>(title);
    map['subtitle'] = Variable<String>(subtitle);
    map['authors'] = Variable<String>(authors);
    map['narrators'] = Variable<String>(narrators);
    map['series'] = Variable<String>(series);
    map['genres'] = Variable<String>(genres);
    return map;
  }

  ItemFtsCompanion toCompanion(bool nullToAbsent) {
    return ItemFtsCompanion(
      title: Value(title),
      subtitle: Value(subtitle),
      authors: Value(authors),
      narrators: Value(narrators),
      series: Value(series),
      genres: Value(genres),
    );
  }

  factory ItemFt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemFt(
      title: serializer.fromJson<String>(json['title']),
      subtitle: serializer.fromJson<String>(json['subtitle']),
      authors: serializer.fromJson<String>(json['authors']),
      narrators: serializer.fromJson<String>(json['narrators']),
      series: serializer.fromJson<String>(json['series']),
      genres: serializer.fromJson<String>(json['genres']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'title': serializer.toJson<String>(title),
      'subtitle': serializer.toJson<String>(subtitle),
      'authors': serializer.toJson<String>(authors),
      'narrators': serializer.toJson<String>(narrators),
      'series': serializer.toJson<String>(series),
      'genres': serializer.toJson<String>(genres),
    };
  }

  ItemFt copyWith({
    String? title,
    String? subtitle,
    String? authors,
    String? narrators,
    String? series,
    String? genres,
  }) => ItemFt(
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    authors: authors ?? this.authors,
    narrators: narrators ?? this.narrators,
    series: series ?? this.series,
    genres: genres ?? this.genres,
  );
  ItemFt copyWithCompanion(ItemFtsCompanion data) {
    return ItemFt(
      title: data.title.present ? data.title.value : this.title,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      authors: data.authors.present ? data.authors.value : this.authors,
      narrators: data.narrators.present ? data.narrators.value : this.narrators,
      series: data.series.present ? data.series.value : this.series,
      genres: data.genres.present ? data.genres.value : this.genres,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemFt(')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('authors: $authors, ')
          ..write('narrators: $narrators, ')
          ..write('series: $series, ')
          ..write('genres: $genres')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(title, subtitle, authors, narrators, series, genres);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemFt &&
          other.title == this.title &&
          other.subtitle == this.subtitle &&
          other.authors == this.authors &&
          other.narrators == this.narrators &&
          other.series == this.series &&
          other.genres == this.genres);
}

class ItemFtsCompanion extends UpdateCompanion<ItemFt> {
  final Value<String> title;
  final Value<String> subtitle;
  final Value<String> authors;
  final Value<String> narrators;
  final Value<String> series;
  final Value<String> genres;
  final Value<int> rowid;
  const ItemFtsCompanion({
    this.title = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.authors = const Value.absent(),
    this.narrators = const Value.absent(),
    this.series = const Value.absent(),
    this.genres = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItemFtsCompanion.insert({
    required String title,
    required String subtitle,
    required String authors,
    required String narrators,
    required String series,
    required String genres,
    this.rowid = const Value.absent(),
  }) : title = Value(title),
       subtitle = Value(subtitle),
       authors = Value(authors),
       narrators = Value(narrators),
       series = Value(series),
       genres = Value(genres);
  static Insertable<ItemFt> custom({
    Expression<String>? title,
    Expression<String>? subtitle,
    Expression<String>? authors,
    Expression<String>? narrators,
    Expression<String>? series,
    Expression<String>? genres,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (title != null) 'title': title,
      if (subtitle != null) 'subtitle': subtitle,
      if (authors != null) 'authors': authors,
      if (narrators != null) 'narrators': narrators,
      if (series != null) 'series': series,
      if (genres != null) 'genres': genres,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItemFtsCompanion copyWith({
    Value<String>? title,
    Value<String>? subtitle,
    Value<String>? authors,
    Value<String>? narrators,
    Value<String>? series,
    Value<String>? genres,
    Value<int>? rowid,
  }) {
    return ItemFtsCompanion(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      authors: authors ?? this.authors,
      narrators: narrators ?? this.narrators,
      series: series ?? this.series,
      genres: genres ?? this.genres,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (authors.present) {
      map['authors'] = Variable<String>(authors.value);
    }
    if (narrators.present) {
      map['narrators'] = Variable<String>(narrators.value);
    }
    if (series.present) {
      map['series'] = Variable<String>(series.value);
    }
    if (genres.present) {
      map['genres'] = Variable<String>(genres.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemFtsCompanion(')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('authors: $authors, ')
          ..write('narrators: $narrators, ')
          ..write('series: $series, ')
          ..write('genres: $genres, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Shelf extends Table with TableInfo<Shelf, ShelfRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Shelf(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (kind IN (\'collection\', \'playlist\'))',
  );
  static const VerificationMeta _libraryIdMeta = const VerificationMeta(
    'libraryId',
  );
  late final GeneratedColumn<String> libraryId = GeneratedColumn<String>(
    'library_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES library(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    libraryId,
    name,
    description,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shelf';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShelfRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('library_id')) {
      context.handle(
        _libraryIdMeta,
        libraryId.isAcceptableOrUnknown(data['library_id']!, _libraryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_libraryIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShelfRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShelfRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      libraryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}library_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  Shelf createAlias(String alias) {
    return Shelf(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ShelfRow extends DataClass implements Insertable<ShelfRow> {
  final String id;
  final String kind;
  final String libraryId;
  final String name;
  final String? description;
  final int? updatedAt;
  const ShelfRow({
    required this.id,
    required this.kind,
    required this.libraryId,
    required this.name,
    this.description,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['library_id'] = Variable<String>(libraryId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<int>(updatedAt);
    }
    return map;
  }

  ShelfCompanion toCompanion(bool nullToAbsent) {
    return ShelfCompanion(
      id: Value(id),
      kind: Value(kind),
      libraryId: Value(libraryId),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory ShelfRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShelfRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      libraryId: serializer.fromJson<String>(json['library_id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      updatedAt: serializer.fromJson<int?>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'library_id': serializer.toJson<String>(libraryId),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'updated_at': serializer.toJson<int?>(updatedAt),
    };
  }

  ShelfRow copyWith({
    String? id,
    String? kind,
    String? libraryId,
    String? name,
    Value<String?> description = const Value.absent(),
    Value<int?> updatedAt = const Value.absent(),
  }) => ShelfRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    libraryId: libraryId ?? this.libraryId,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  ShelfRow copyWithCompanion(ShelfCompanion data) {
    return ShelfRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      libraryId: data.libraryId.present ? data.libraryId.value : this.libraryId,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShelfRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('libraryId: $libraryId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kind, libraryId, name, description, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShelfRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.libraryId == this.libraryId &&
          other.name == this.name &&
          other.description == this.description &&
          other.updatedAt == this.updatedAt);
}

class ShelfCompanion extends UpdateCompanion<ShelfRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> libraryId;
  final Value<String> name;
  final Value<String?> description;
  final Value<int?> updatedAt;
  final Value<int> rowid;
  const ShelfCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.libraryId = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShelfCompanion.insert({
    required String id,
    required String kind,
    required String libraryId,
    required String name,
    this.description = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       libraryId = Value(libraryId),
       name = Value(name);
  static Insertable<ShelfRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? libraryId,
    Expression<String>? name,
    Expression<String>? description,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (libraryId != null) 'library_id': libraryId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShelfCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? libraryId,
    Value<String>? name,
    Value<String?>? description,
    Value<int?>? updatedAt,
    Value<int>? rowid,
  }) {
    return ShelfCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      libraryId: libraryId ?? this.libraryId,
      name: name ?? this.name,
      description: description ?? this.description,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (libraryId.present) {
      map['library_id'] = Variable<String>(libraryId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShelfCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('libraryId: $libraryId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ShelfItem extends Table with TableInfo<ShelfItem, ShelfItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ShelfItem(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _shelfIdMeta = const VerificationMeta(
    'shelfId',
  );
  late final GeneratedColumn<String> shelfId = GeneratedColumn<String>(
    'shelf_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES shelf(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [shelfId, itemId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shelf_item';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShelfItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('shelf_id')) {
      context.handle(
        _shelfIdMeta,
        shelfId.isAcceptableOrUnknown(data['shelf_id']!, _shelfIdMeta),
      );
    } else if (isInserting) {
      context.missing(_shelfIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {shelfId, itemId};
  @override
  ShelfItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShelfItemRow(
      shelfId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shelf_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  ShelfItem createAlias(String alias) {
    return ShelfItem(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (shelf_id, item_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ShelfItemRow extends DataClass implements Insertable<ShelfItemRow> {
  final String shelfId;
  final String itemId;
  final int position;
  const ShelfItemRow({
    required this.shelfId,
    required this.itemId,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['shelf_id'] = Variable<String>(shelfId);
    map['item_id'] = Variable<String>(itemId);
    map['position'] = Variable<int>(position);
    return map;
  }

  ShelfItemCompanion toCompanion(bool nullToAbsent) {
    return ShelfItemCompanion(
      shelfId: Value(shelfId),
      itemId: Value(itemId),
      position: Value(position),
    );
  }

  factory ShelfItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShelfItemRow(
      shelfId: serializer.fromJson<String>(json['shelf_id']),
      itemId: serializer.fromJson<String>(json['item_id']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'shelf_id': serializer.toJson<String>(shelfId),
      'item_id': serializer.toJson<String>(itemId),
      'position': serializer.toJson<int>(position),
    };
  }

  ShelfItemRow copyWith({String? shelfId, String? itemId, int? position}) =>
      ShelfItemRow(
        shelfId: shelfId ?? this.shelfId,
        itemId: itemId ?? this.itemId,
        position: position ?? this.position,
      );
  ShelfItemRow copyWithCompanion(ShelfItemCompanion data) {
    return ShelfItemRow(
      shelfId: data.shelfId.present ? data.shelfId.value : this.shelfId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShelfItemRow(')
          ..write('shelfId: $shelfId, ')
          ..write('itemId: $itemId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(shelfId, itemId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShelfItemRow &&
          other.shelfId == this.shelfId &&
          other.itemId == this.itemId &&
          other.position == this.position);
}

class ShelfItemCompanion extends UpdateCompanion<ShelfItemRow> {
  final Value<String> shelfId;
  final Value<String> itemId;
  final Value<int> position;
  const ShelfItemCompanion({
    this.shelfId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.position = const Value.absent(),
  });
  ShelfItemCompanion.insert({
    required String shelfId,
    required String itemId,
    required int position,
  }) : shelfId = Value(shelfId),
       itemId = Value(itemId),
       position = Value(position);
  static Insertable<ShelfItemRow> custom({
    Expression<String>? shelfId,
    Expression<String>? itemId,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (shelfId != null) 'shelf_id': shelfId,
      if (itemId != null) 'item_id': itemId,
      if (position != null) 'position': position,
    });
  }

  ShelfItemCompanion copyWith({
    Value<String>? shelfId,
    Value<String>? itemId,
    Value<int>? position,
  }) {
    return ShelfItemCompanion(
      shelfId: shelfId ?? this.shelfId,
      itemId: itemId ?? this.itemId,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (shelfId.present) {
      map['shelf_id'] = Variable<String>(shelfId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShelfItemCompanion(')
          ..write('shelfId: $shelfId, ')
          ..write('itemId: $itemId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class Progress extends Table with TableInfo<Progress, ProgressRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Progress(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _positionSMeta = const VerificationMeta(
    'positionS',
  );
  late final GeneratedColumn<double> positionS = GeneratedColumn<double>(
    'position_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _durationSMeta = const VerificationMeta(
    'durationS',
  );
  late final GeneratedColumn<double> durationS = GeneratedColumn<double>(
    'duration_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _isFinishedMeta = const VerificationMeta(
    'isFinished',
  );
  late final GeneratedColumn<bool> isFinished = GeneratedColumn<bool>(
    'is_finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  late final GeneratedColumn<int> finishedAt = GeneratedColumn<int>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _basePositionSMeta = const VerificationMeta(
    'basePositionS',
  );
  late final GeneratedColumn<double> basePositionS = GeneratedColumn<double>(
    'base_position_s',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _baseIsFinishedMeta = const VerificationMeta(
    'baseIsFinished',
  );
  late final GeneratedColumn<bool> baseIsFinished = GeneratedColumn<bool>(
    'base_is_finished',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _baseUpdatedAtMeta = const VerificationMeta(
    'baseUpdatedAt',
  );
  late final GeneratedColumn<int> baseUpdatedAt = GeneratedColumn<int>(
    'base_updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    serverId,
    positionS,
    durationS,
    isFinished,
    startedAt,
    finishedAt,
    hidden,
    updatedAt,
    dirty,
    basePositionS,
    baseIsFinished,
    baseUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProgressRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('position_s')) {
      context.handle(
        _positionSMeta,
        positionS.isAcceptableOrUnknown(data['position_s']!, _positionSMeta),
      );
    }
    if (data.containsKey('duration_s')) {
      context.handle(
        _durationSMeta,
        durationS.isAcceptableOrUnknown(data['duration_s']!, _durationSMeta),
      );
    }
    if (data.containsKey('is_finished')) {
      context.handle(
        _isFinishedMeta,
        isFinished.isAcceptableOrUnknown(data['is_finished']!, _isFinishedMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    if (data.containsKey('base_position_s')) {
      context.handle(
        _basePositionSMeta,
        basePositionS.isAcceptableOrUnknown(
          data['base_position_s']!,
          _basePositionSMeta,
        ),
      );
    }
    if (data.containsKey('base_is_finished')) {
      context.handle(
        _baseIsFinishedMeta,
        baseIsFinished.isAcceptableOrUnknown(
          data['base_is_finished']!,
          _baseIsFinishedMeta,
        ),
      );
    }
    if (data.containsKey('base_updated_at')) {
      context.handle(
        _baseUpdatedAtMeta,
        baseUpdatedAt.isAcceptableOrUnknown(
          data['base_updated_at']!,
          _baseUpdatedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  ProgressRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProgressRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      positionS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}position_s'],
      )!,
      durationS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}duration_s'],
      )!,
      isFinished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_finished'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      ),
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}finished_at'],
      ),
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
      basePositionS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}base_position_s'],
      ),
      baseIsFinished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}base_is_finished'],
      ),
      baseUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_updated_at'],
      ),
    );
  }

  @override
  Progress createAlias(String alias) {
    return Progress(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ProgressRow extends DataClass implements Insertable<ProgressRow> {
  final String itemId;
  final String? serverId;

  /// ABS mediaProgress id
  final double positionS;
  final double durationS;
  final bool isFinished;
  final int? startedAt;
  final int? finishedAt;
  final bool hidden;

  /// hideFromContinueListening
  final int updatedAt;
  final bool dirty;
  final double? basePositionS;
  final bool? baseIsFinished;
  final int? baseUpdatedAt;
  const ProgressRow({
    required this.itemId,
    this.serverId,
    required this.positionS,
    required this.durationS,
    required this.isFinished,
    this.startedAt,
    this.finishedAt,
    required this.hidden,
    required this.updatedAt,
    required this.dirty,
    this.basePositionS,
    this.baseIsFinished,
    this.baseUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    map['position_s'] = Variable<double>(positionS);
    map['duration_s'] = Variable<double>(durationS);
    map['is_finished'] = Variable<bool>(isFinished);
    if (!nullToAbsent || startedAt != null) {
      map['started_at'] = Variable<int>(startedAt);
    }
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<int>(finishedAt);
    }
    map['hidden'] = Variable<bool>(hidden);
    map['updated_at'] = Variable<int>(updatedAt);
    map['dirty'] = Variable<bool>(dirty);
    if (!nullToAbsent || basePositionS != null) {
      map['base_position_s'] = Variable<double>(basePositionS);
    }
    if (!nullToAbsent || baseIsFinished != null) {
      map['base_is_finished'] = Variable<bool>(baseIsFinished);
    }
    if (!nullToAbsent || baseUpdatedAt != null) {
      map['base_updated_at'] = Variable<int>(baseUpdatedAt);
    }
    return map;
  }

  ProgressCompanion toCompanion(bool nullToAbsent) {
    return ProgressCompanion(
      itemId: Value(itemId),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      positionS: Value(positionS),
      durationS: Value(durationS),
      isFinished: Value(isFinished),
      startedAt: startedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      hidden: Value(hidden),
      updatedAt: Value(updatedAt),
      dirty: Value(dirty),
      basePositionS: basePositionS == null && nullToAbsent
          ? const Value.absent()
          : Value(basePositionS),
      baseIsFinished: baseIsFinished == null && nullToAbsent
          ? const Value.absent()
          : Value(baseIsFinished),
      baseUpdatedAt: baseUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUpdatedAt),
    );
  }

  factory ProgressRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProgressRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      serverId: serializer.fromJson<String?>(json['server_id']),
      positionS: serializer.fromJson<double>(json['position_s']),
      durationS: serializer.fromJson<double>(json['duration_s']),
      isFinished: serializer.fromJson<bool>(json['is_finished']),
      startedAt: serializer.fromJson<int?>(json['started_at']),
      finishedAt: serializer.fromJson<int?>(json['finished_at']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      updatedAt: serializer.fromJson<int>(json['updated_at']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      basePositionS: serializer.fromJson<double?>(json['base_position_s']),
      baseIsFinished: serializer.fromJson<bool?>(json['base_is_finished']),
      baseUpdatedAt: serializer.fromJson<int?>(json['base_updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'server_id': serializer.toJson<String?>(serverId),
      'position_s': serializer.toJson<double>(positionS),
      'duration_s': serializer.toJson<double>(durationS),
      'is_finished': serializer.toJson<bool>(isFinished),
      'started_at': serializer.toJson<int?>(startedAt),
      'finished_at': serializer.toJson<int?>(finishedAt),
      'hidden': serializer.toJson<bool>(hidden),
      'updated_at': serializer.toJson<int>(updatedAt),
      'dirty': serializer.toJson<bool>(dirty),
      'base_position_s': serializer.toJson<double?>(basePositionS),
      'base_is_finished': serializer.toJson<bool?>(baseIsFinished),
      'base_updated_at': serializer.toJson<int?>(baseUpdatedAt),
    };
  }

  ProgressRow copyWith({
    String? itemId,
    Value<String?> serverId = const Value.absent(),
    double? positionS,
    double? durationS,
    bool? isFinished,
    Value<int?> startedAt = const Value.absent(),
    Value<int?> finishedAt = const Value.absent(),
    bool? hidden,
    int? updatedAt,
    bool? dirty,
    Value<double?> basePositionS = const Value.absent(),
    Value<bool?> baseIsFinished = const Value.absent(),
    Value<int?> baseUpdatedAt = const Value.absent(),
  }) => ProgressRow(
    itemId: itemId ?? this.itemId,
    serverId: serverId.present ? serverId.value : this.serverId,
    positionS: positionS ?? this.positionS,
    durationS: durationS ?? this.durationS,
    isFinished: isFinished ?? this.isFinished,
    startedAt: startedAt.present ? startedAt.value : this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    hidden: hidden ?? this.hidden,
    updatedAt: updatedAt ?? this.updatedAt,
    dirty: dirty ?? this.dirty,
    basePositionS: basePositionS.present
        ? basePositionS.value
        : this.basePositionS,
    baseIsFinished: baseIsFinished.present
        ? baseIsFinished.value
        : this.baseIsFinished,
    baseUpdatedAt: baseUpdatedAt.present
        ? baseUpdatedAt.value
        : this.baseUpdatedAt,
  );
  ProgressRow copyWithCompanion(ProgressCompanion data) {
    return ProgressRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      positionS: data.positionS.present ? data.positionS.value : this.positionS,
      durationS: data.durationS.present ? data.durationS.value : this.durationS,
      isFinished: data.isFinished.present
          ? data.isFinished.value
          : this.isFinished,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      basePositionS: data.basePositionS.present
          ? data.basePositionS.value
          : this.basePositionS,
      baseIsFinished: data.baseIsFinished.present
          ? data.baseIsFinished.value
          : this.baseIsFinished,
      baseUpdatedAt: data.baseUpdatedAt.present
          ? data.baseUpdatedAt.value
          : this.baseUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProgressRow(')
          ..write('itemId: $itemId, ')
          ..write('serverId: $serverId, ')
          ..write('positionS: $positionS, ')
          ..write('durationS: $durationS, ')
          ..write('isFinished: $isFinished, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('hidden: $hidden, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty, ')
          ..write('basePositionS: $basePositionS, ')
          ..write('baseIsFinished: $baseIsFinished, ')
          ..write('baseUpdatedAt: $baseUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    itemId,
    serverId,
    positionS,
    durationS,
    isFinished,
    startedAt,
    finishedAt,
    hidden,
    updatedAt,
    dirty,
    basePositionS,
    baseIsFinished,
    baseUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProgressRow &&
          other.itemId == this.itemId &&
          other.serverId == this.serverId &&
          other.positionS == this.positionS &&
          other.durationS == this.durationS &&
          other.isFinished == this.isFinished &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.hidden == this.hidden &&
          other.updatedAt == this.updatedAt &&
          other.dirty == this.dirty &&
          other.basePositionS == this.basePositionS &&
          other.baseIsFinished == this.baseIsFinished &&
          other.baseUpdatedAt == this.baseUpdatedAt);
}

class ProgressCompanion extends UpdateCompanion<ProgressRow> {
  final Value<String> itemId;
  final Value<String?> serverId;
  final Value<double> positionS;
  final Value<double> durationS;
  final Value<bool> isFinished;
  final Value<int?> startedAt;
  final Value<int?> finishedAt;
  final Value<bool> hidden;
  final Value<int> updatedAt;
  final Value<bool> dirty;
  final Value<double?> basePositionS;
  final Value<bool?> baseIsFinished;
  final Value<int?> baseUpdatedAt;
  final Value<int> rowid;
  const ProgressCompanion({
    this.itemId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.positionS = const Value.absent(),
    this.durationS = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.hidden = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.basePositionS = const Value.absent(),
    this.baseIsFinished = const Value.absent(),
    this.baseUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProgressCompanion.insert({
    required String itemId,
    this.serverId = const Value.absent(),
    this.positionS = const Value.absent(),
    this.durationS = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.hidden = const Value.absent(),
    required int updatedAt,
    this.dirty = const Value.absent(),
    this.basePositionS = const Value.absent(),
    this.baseIsFinished = const Value.absent(),
    this.baseUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId),
       updatedAt = Value(updatedAt);
  static Insertable<ProgressRow> custom({
    Expression<String>? itemId,
    Expression<String>? serverId,
    Expression<double>? positionS,
    Expression<double>? durationS,
    Expression<bool>? isFinished,
    Expression<int>? startedAt,
    Expression<int>? finishedAt,
    Expression<bool>? hidden,
    Expression<int>? updatedAt,
    Expression<bool>? dirty,
    Expression<double>? basePositionS,
    Expression<bool>? baseIsFinished,
    Expression<int>? baseUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (serverId != null) 'server_id': serverId,
      if (positionS != null) 'position_s': positionS,
      if (durationS != null) 'duration_s': durationS,
      if (isFinished != null) 'is_finished': isFinished,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (hidden != null) 'hidden': hidden,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (dirty != null) 'dirty': dirty,
      if (basePositionS != null) 'base_position_s': basePositionS,
      if (baseIsFinished != null) 'base_is_finished': baseIsFinished,
      if (baseUpdatedAt != null) 'base_updated_at': baseUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProgressCompanion copyWith({
    Value<String>? itemId,
    Value<String?>? serverId,
    Value<double>? positionS,
    Value<double>? durationS,
    Value<bool>? isFinished,
    Value<int?>? startedAt,
    Value<int?>? finishedAt,
    Value<bool>? hidden,
    Value<int>? updatedAt,
    Value<bool>? dirty,
    Value<double?>? basePositionS,
    Value<bool?>? baseIsFinished,
    Value<int?>? baseUpdatedAt,
    Value<int>? rowid,
  }) {
    return ProgressCompanion(
      itemId: itemId ?? this.itemId,
      serverId: serverId ?? this.serverId,
      positionS: positionS ?? this.positionS,
      durationS: durationS ?? this.durationS,
      isFinished: isFinished ?? this.isFinished,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      hidden: hidden ?? this.hidden,
      updatedAt: updatedAt ?? this.updatedAt,
      dirty: dirty ?? this.dirty,
      basePositionS: basePositionS ?? this.basePositionS,
      baseIsFinished: baseIsFinished ?? this.baseIsFinished,
      baseUpdatedAt: baseUpdatedAt ?? this.baseUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (positionS.present) {
      map['position_s'] = Variable<double>(positionS.value);
    }
    if (durationS.present) {
      map['duration_s'] = Variable<double>(durationS.value);
    }
    if (isFinished.present) {
      map['is_finished'] = Variable<bool>(isFinished.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<int>(finishedAt.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (basePositionS.present) {
      map['base_position_s'] = Variable<double>(basePositionS.value);
    }
    if (baseIsFinished.present) {
      map['base_is_finished'] = Variable<bool>(baseIsFinished.value);
    }
    if (baseUpdatedAt.present) {
      map['base_updated_at'] = Variable<int>(baseUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProgressCompanion(')
          ..write('itemId: $itemId, ')
          ..write('serverId: $serverId, ')
          ..write('positionS: $positionS, ')
          ..write('durationS: $durationS, ')
          ..write('isFinished: $isFinished, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('hidden: $hidden, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty, ')
          ..write('basePositionS: $basePositionS, ')
          ..write('baseIsFinished: $baseIsFinished, ')
          ..write('baseUpdatedAt: $baseUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Planned extends Table with TableInfo<Planned, PlannedRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Planned(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _libraryIdMeta = const VerificationMeta(
    'libraryId',
  );
  late final GeneratedColumn<String> libraryId = GeneratedColumn<String>(
    'library_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [itemId, libraryId, position, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'planned';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlannedRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('library_id')) {
      context.handle(
        _libraryIdMeta,
        libraryId.isAcceptableOrUnknown(data['library_id']!, _libraryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_libraryIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  PlannedRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlannedRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      libraryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}library_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  Planned createAlias(String alias) {
    return Planned(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class PlannedRow extends DataClass implements Insertable<PlannedRow> {
  final String itemId;
  final String libraryId;
  final int position;
  final int addedAt;
  const PlannedRow({
    required this.itemId,
    required this.libraryId,
    required this.position,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['library_id'] = Variable<String>(libraryId);
    map['position'] = Variable<int>(position);
    map['added_at'] = Variable<int>(addedAt);
    return map;
  }

  PlannedCompanion toCompanion(bool nullToAbsent) {
    return PlannedCompanion(
      itemId: Value(itemId),
      libraryId: Value(libraryId),
      position: Value(position),
      addedAt: Value(addedAt),
    );
  }

  factory PlannedRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlannedRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      libraryId: serializer.fromJson<String>(json['library_id']),
      position: serializer.fromJson<int>(json['position']),
      addedAt: serializer.fromJson<int>(json['added_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'library_id': serializer.toJson<String>(libraryId),
      'position': serializer.toJson<int>(position),
      'added_at': serializer.toJson<int>(addedAt),
    };
  }

  PlannedRow copyWith({
    String? itemId,
    String? libraryId,
    int? position,
    int? addedAt,
  }) => PlannedRow(
    itemId: itemId ?? this.itemId,
    libraryId: libraryId ?? this.libraryId,
    position: position ?? this.position,
    addedAt: addedAt ?? this.addedAt,
  );
  PlannedRow copyWithCompanion(PlannedCompanion data) {
    return PlannedRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      libraryId: data.libraryId.present ? data.libraryId.value : this.libraryId,
      position: data.position.present ? data.position.value : this.position,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlannedRow(')
          ..write('itemId: $itemId, ')
          ..write('libraryId: $libraryId, ')
          ..write('position: $position, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, libraryId, position, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlannedRow &&
          other.itemId == this.itemId &&
          other.libraryId == this.libraryId &&
          other.position == this.position &&
          other.addedAt == this.addedAt);
}

class PlannedCompanion extends UpdateCompanion<PlannedRow> {
  final Value<String> itemId;
  final Value<String> libraryId;
  final Value<int> position;
  final Value<int> addedAt;
  final Value<int> rowid;
  const PlannedCompanion({
    this.itemId = const Value.absent(),
    this.libraryId = const Value.absent(),
    this.position = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlannedCompanion.insert({
    required String itemId,
    required String libraryId,
    required int position,
    required int addedAt,
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId),
       libraryId = Value(libraryId),
       position = Value(position),
       addedAt = Value(addedAt);
  static Insertable<PlannedRow> custom({
    Expression<String>? itemId,
    Expression<String>? libraryId,
    Expression<int>? position,
    Expression<int>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (libraryId != null) 'library_id': libraryId,
      if (position != null) 'position': position,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlannedCompanion copyWith({
    Value<String>? itemId,
    Value<String>? libraryId,
    Value<int>? position,
    Value<int>? addedAt,
    Value<int>? rowid,
  }) {
    return PlannedCompanion(
      itemId: itemId ?? this.itemId,
      libraryId: libraryId ?? this.libraryId,
      position: position ?? this.position,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (libraryId.present) {
      map['library_id'] = Variable<String>(libraryId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlannedCompanion(')
          ..write('itemId: $itemId, ')
          ..write('libraryId: $libraryId, ')
          ..write('position: $position, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Bookmark extends Table with TableInfo<Bookmark, BookmarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Bookmark(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _timeSMeta = const VerificationMeta('timeS');
  late final GeneratedColumn<int> timeS = GeneratedColumn<int>(
    'time_s',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _onServerMeta = const VerificationMeta(
    'onServer',
  );
  late final GeneratedColumn<bool> onServer = GeneratedColumn<bool>(
    'on_server',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    timeS,
    title,
    createdAt,
    onServer,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmark';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookmarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('time_s')) {
      context.handle(
        _timeSMeta,
        timeS.isAcceptableOrUnknown(data['time_s']!, _timeSMeta),
      );
    } else if (isInserting) {
      context.missing(_timeSMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('on_server')) {
      context.handle(
        _onServerMeta,
        onServer.isAcceptableOrUnknown(data['on_server']!, _onServerMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, timeS};
  @override
  BookmarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookmarkRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      timeS: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_s'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      onServer: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}on_server'],
      )!,
    );
  }

  @override
  Bookmark createAlias(String alias) {
    return Bookmark(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const ['PRIMARY KEY (item_id, time_s)'];
  @override
  bool get dontWriteConstraints => true;
}

class BookmarkRow extends DataClass implements Insertable<BookmarkRow> {
  final String itemId;
  final int timeS;

  /// ABS identifies a bookmark by (item, time)
  final String title;
  final int createdAt;
  final bool onServer;
  const BookmarkRow({
    required this.itemId,
    required this.timeS,
    required this.title,
    required this.createdAt,
    required this.onServer,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['time_s'] = Variable<int>(timeS);
    map['title'] = Variable<String>(title);
    map['created_at'] = Variable<int>(createdAt);
    map['on_server'] = Variable<bool>(onServer);
    return map;
  }

  BookmarkCompanion toCompanion(bool nullToAbsent) {
    return BookmarkCompanion(
      itemId: Value(itemId),
      timeS: Value(timeS),
      title: Value(title),
      createdAt: Value(createdAt),
      onServer: Value(onServer),
    );
  }

  factory BookmarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookmarkRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      timeS: serializer.fromJson<int>(json['time_s']),
      title: serializer.fromJson<String>(json['title']),
      createdAt: serializer.fromJson<int>(json['created_at']),
      onServer: serializer.fromJson<bool>(json['on_server']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'time_s': serializer.toJson<int>(timeS),
      'title': serializer.toJson<String>(title),
      'created_at': serializer.toJson<int>(createdAt),
      'on_server': serializer.toJson<bool>(onServer),
    };
  }

  BookmarkRow copyWith({
    String? itemId,
    int? timeS,
    String? title,
    int? createdAt,
    bool? onServer,
  }) => BookmarkRow(
    itemId: itemId ?? this.itemId,
    timeS: timeS ?? this.timeS,
    title: title ?? this.title,
    createdAt: createdAt ?? this.createdAt,
    onServer: onServer ?? this.onServer,
  );
  BookmarkRow copyWithCompanion(BookmarkCompanion data) {
    return BookmarkRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      timeS: data.timeS.present ? data.timeS.value : this.timeS,
      title: data.title.present ? data.title.value : this.title,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      onServer: data.onServer.present ? data.onServer.value : this.onServer,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookmarkRow(')
          ..write('itemId: $itemId, ')
          ..write('timeS: $timeS, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('onServer: $onServer')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, timeS, title, createdAt, onServer);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookmarkRow &&
          other.itemId == this.itemId &&
          other.timeS == this.timeS &&
          other.title == this.title &&
          other.createdAt == this.createdAt &&
          other.onServer == this.onServer);
}

class BookmarkCompanion extends UpdateCompanion<BookmarkRow> {
  final Value<String> itemId;
  final Value<int> timeS;
  final Value<String> title;
  final Value<int> createdAt;
  final Value<bool> onServer;
  const BookmarkCompanion({
    this.itemId = const Value.absent(),
    this.timeS = const Value.absent(),
    this.title = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.onServer = const Value.absent(),
  });
  BookmarkCompanion.insert({
    required String itemId,
    required int timeS,
    required String title,
    required int createdAt,
    this.onServer = const Value.absent(),
  }) : itemId = Value(itemId),
       timeS = Value(timeS),
       title = Value(title),
       createdAt = Value(createdAt);
  static Insertable<BookmarkRow> custom({
    Expression<String>? itemId,
    Expression<int>? timeS,
    Expression<String>? title,
    Expression<int>? createdAt,
    Expression<bool>? onServer,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (timeS != null) 'time_s': timeS,
      if (title != null) 'title': title,
      if (createdAt != null) 'created_at': createdAt,
      if (onServer != null) 'on_server': onServer,
    });
  }

  BookmarkCompanion copyWith({
    Value<String>? itemId,
    Value<int>? timeS,
    Value<String>? title,
    Value<int>? createdAt,
    Value<bool>? onServer,
  }) {
    return BookmarkCompanion(
      itemId: itemId ?? this.itemId,
      timeS: timeS ?? this.timeS,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      onServer: onServer ?? this.onServer,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (timeS.present) {
      map['time_s'] = Variable<int>(timeS.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (onServer.present) {
      map['on_server'] = Variable<bool>(onServer.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarkCompanion(')
          ..write('itemId: $itemId, ')
          ..write('timeS: $timeS, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('onServer: $onServer')
          ..write(')'))
        .toString();
  }
}

class ItemNote extends Table with TableInfo<ItemNote, ItemNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ItemNote(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (rating BETWEEN 1 AND 5)',
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [itemId, rating, note, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_note';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemNoteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  ItemNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemNoteRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  ItemNote createAlias(String alias) {
    return ItemNote(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ItemNoteRow extends DataClass implements Insertable<ItemNoteRow> {
  final String itemId;
  final int? rating;
  final String? note;
  final int updatedAt;
  const ItemNoteRow({
    required this.itemId,
    this.rating,
    this.note,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ItemNoteCompanion toCompanion(bool nullToAbsent) {
    return ItemNoteCompanion(
      itemId: Value(itemId),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      updatedAt: Value(updatedAt),
    );
  }

  factory ItemNoteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemNoteRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      rating: serializer.fromJson<int?>(json['rating']),
      note: serializer.fromJson<String?>(json['note']),
      updatedAt: serializer.fromJson<int>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'rating': serializer.toJson<int?>(rating),
      'note': serializer.toJson<String?>(note),
      'updated_at': serializer.toJson<int>(updatedAt),
    };
  }

  ItemNoteRow copyWith({
    String? itemId,
    Value<int?> rating = const Value.absent(),
    Value<String?> note = const Value.absent(),
    int? updatedAt,
  }) => ItemNoteRow(
    itemId: itemId ?? this.itemId,
    rating: rating.present ? rating.value : this.rating,
    note: note.present ? note.value : this.note,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ItemNoteRow copyWithCompanion(ItemNoteCompanion data) {
    return ItemNoteRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      rating: data.rating.present ? data.rating.value : this.rating,
      note: data.note.present ? data.note.value : this.note,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemNoteRow(')
          ..write('itemId: $itemId, ')
          ..write('rating: $rating, ')
          ..write('note: $note, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, rating, note, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemNoteRow &&
          other.itemId == this.itemId &&
          other.rating == this.rating &&
          other.note == this.note &&
          other.updatedAt == this.updatedAt);
}

class ItemNoteCompanion extends UpdateCompanion<ItemNoteRow> {
  final Value<String> itemId;
  final Value<int?> rating;
  final Value<String?> note;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ItemNoteCompanion({
    this.itemId = const Value.absent(),
    this.rating = const Value.absent(),
    this.note = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItemNoteCompanion.insert({
    required String itemId,
    this.rating = const Value.absent(),
    this.note = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId),
       updatedAt = Value(updatedAt);
  static Insertable<ItemNoteRow> custom({
    Expression<String>? itemId,
    Expression<int>? rating,
    Expression<String>? note,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (rating != null) 'rating': rating,
      if (note != null) 'note': note,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItemNoteCompanion copyWith({
    Value<String>? itemId,
    Value<int?>? rating,
    Value<String?>? note,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ItemNoteCompanion(
      itemId: itemId ?? this.itemId,
      rating: rating ?? this.rating,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemNoteCompanion(')
          ..write('itemId: $itemId, ')
          ..write('rating: $rating, ')
          ..write('note: $note, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ListeningSession extends Table
    with TableInfo<ListeningSession, ListeningSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ListeningSession(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _displayTitleMeta = const VerificationMeta(
    'displayTitle',
  );
  late final GeneratedColumn<String> displayTitle = GeneratedColumn<String>(
    'display_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _displayAuthorMeta = const VerificationMeta(
    'displayAuthor',
  );
  late final GeneratedColumn<String> displayAuthor = GeneratedColumn<String>(
    'display_author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _durationSMeta = const VerificationMeta(
    'durationS',
  );
  late final GeneratedColumn<double> durationS = GeneratedColumn<double>(
    'duration_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _startPositionSMeta = const VerificationMeta(
    'startPositionS',
  );
  late final GeneratedColumn<double> startPositionS = GeneratedColumn<double>(
    'start_position_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _positionSMeta = const VerificationMeta(
    'positionS',
  );
  late final GeneratedColumn<double> positionS = GeneratedColumn<double>(
    'position_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _listenedSMeta = const VerificationMeta(
    'listenedS',
  );
  late final GeneratedColumn<double> listenedS = GeneratedColumn<double>(
    'listened_s',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _playMethodMeta = const VerificationMeta(
    'playMethod',
  );
  late final GeneratedColumn<int> playMethod = GeneratedColumn<int>(
    'play_method',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _isOpenMeta = const VerificationMeta('isOpen');
  late final GeneratedColumn<bool> isOpen = GeneratedColumn<bool>(
    'is_open',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  late final GeneratedColumn<int> syncedAt = GeneratedColumn<int>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemId,
    mediaId,
    displayTitle,
    displayAuthor,
    durationS,
    startPositionS,
    positionS,
    listenedS,
    playMethod,
    startedAt,
    updatedAt,
    isOpen,
    syncedAt,
    attempts,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'listening_session';
  @override
  VerificationContext validateIntegrity(
    Insertable<ListeningSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('display_title')) {
      context.handle(
        _displayTitleMeta,
        displayTitle.isAcceptableOrUnknown(
          data['display_title']!,
          _displayTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayTitleMeta);
    }
    if (data.containsKey('display_author')) {
      context.handle(
        _displayAuthorMeta,
        displayAuthor.isAcceptableOrUnknown(
          data['display_author']!,
          _displayAuthorMeta,
        ),
      );
    }
    if (data.containsKey('duration_s')) {
      context.handle(
        _durationSMeta,
        durationS.isAcceptableOrUnknown(data['duration_s']!, _durationSMeta),
      );
    } else if (isInserting) {
      context.missing(_durationSMeta);
    }
    if (data.containsKey('start_position_s')) {
      context.handle(
        _startPositionSMeta,
        startPositionS.isAcceptableOrUnknown(
          data['start_position_s']!,
          _startPositionSMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startPositionSMeta);
    }
    if (data.containsKey('position_s')) {
      context.handle(
        _positionSMeta,
        positionS.isAcceptableOrUnknown(data['position_s']!, _positionSMeta),
      );
    } else if (isInserting) {
      context.missing(_positionSMeta);
    }
    if (data.containsKey('listened_s')) {
      context.handle(
        _listenedSMeta,
        listenedS.isAcceptableOrUnknown(data['listened_s']!, _listenedSMeta),
      );
    }
    if (data.containsKey('play_method')) {
      context.handle(
        _playMethodMeta,
        playMethod.isAcceptableOrUnknown(data['play_method']!, _playMethodMeta),
      );
    } else if (isInserting) {
      context.missing(_playMethodMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_open')) {
      context.handle(
        _isOpenMeta,
        isOpen.isAcceptableOrUnknown(data['is_open']!, _isOpenMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ListeningSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ListeningSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      displayTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_title'],
      )!,
      displayAuthor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_author'],
      ),
      durationS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}duration_s'],
      )!,
      startPositionS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}start_position_s'],
      )!,
      positionS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}position_s'],
      )!,
      listenedS: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}listened_s'],
      )!,
      playMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}play_method'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      isOpen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_open'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}synced_at'],
      ),
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  ListeningSession createAlias(String alias) {
    return ListeningSession(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['CHECK (listened_s >= 0)'];
  @override
  bool get dontWriteConstraints => true;
}

class ListeningSessionRow extends DataClass
    implements Insertable<ListeningSessionRow> {
  final String id;

  /// client UUIDv4, reused as the ABS session id
  final String itemId;
  final String mediaId;
  final String displayTitle;
  final String? displayAuthor;
  final double durationS;
  final double startPositionS;
  final double positionS;
  final double listenedS;

  /// wall-clock seconds, as ABS counts them
  final int playMethod;

  /// ABS PlayMethod value
  final int startedAt;
  final int updatedAt;
  final bool isOpen;
  final int? syncedAt;

  /// updated_at value the server last accepted
  final int attempts;
  final String? lastError;
  const ListeningSessionRow({
    required this.id,
    required this.itemId,
    required this.mediaId,
    required this.displayTitle,
    this.displayAuthor,
    required this.durationS,
    required this.startPositionS,
    required this.positionS,
    required this.listenedS,
    required this.playMethod,
    required this.startedAt,
    required this.updatedAt,
    required this.isOpen,
    this.syncedAt,
    required this.attempts,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<String>(itemId);
    map['media_id'] = Variable<String>(mediaId);
    map['display_title'] = Variable<String>(displayTitle);
    if (!nullToAbsent || displayAuthor != null) {
      map['display_author'] = Variable<String>(displayAuthor);
    }
    map['duration_s'] = Variable<double>(durationS);
    map['start_position_s'] = Variable<double>(startPositionS);
    map['position_s'] = Variable<double>(positionS);
    map['listened_s'] = Variable<double>(listenedS);
    map['play_method'] = Variable<int>(playMethod);
    map['started_at'] = Variable<int>(startedAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['is_open'] = Variable<bool>(isOpen);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<int>(syncedAt);
    }
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  ListeningSessionCompanion toCompanion(bool nullToAbsent) {
    return ListeningSessionCompanion(
      id: Value(id),
      itemId: Value(itemId),
      mediaId: Value(mediaId),
      displayTitle: Value(displayTitle),
      displayAuthor: displayAuthor == null && nullToAbsent
          ? const Value.absent()
          : Value(displayAuthor),
      durationS: Value(durationS),
      startPositionS: Value(startPositionS),
      positionS: Value(positionS),
      listenedS: Value(listenedS),
      playMethod: Value(playMethod),
      startedAt: Value(startedAt),
      updatedAt: Value(updatedAt),
      isOpen: Value(isOpen),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory ListeningSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ListeningSessionRow(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<String>(json['item_id']),
      mediaId: serializer.fromJson<String>(json['media_id']),
      displayTitle: serializer.fromJson<String>(json['display_title']),
      displayAuthor: serializer.fromJson<String?>(json['display_author']),
      durationS: serializer.fromJson<double>(json['duration_s']),
      startPositionS: serializer.fromJson<double>(json['start_position_s']),
      positionS: serializer.fromJson<double>(json['position_s']),
      listenedS: serializer.fromJson<double>(json['listened_s']),
      playMethod: serializer.fromJson<int>(json['play_method']),
      startedAt: serializer.fromJson<int>(json['started_at']),
      updatedAt: serializer.fromJson<int>(json['updated_at']),
      isOpen: serializer.fromJson<bool>(json['is_open']),
      syncedAt: serializer.fromJson<int?>(json['synced_at']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['last_error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'item_id': serializer.toJson<String>(itemId),
      'media_id': serializer.toJson<String>(mediaId),
      'display_title': serializer.toJson<String>(displayTitle),
      'display_author': serializer.toJson<String?>(displayAuthor),
      'duration_s': serializer.toJson<double>(durationS),
      'start_position_s': serializer.toJson<double>(startPositionS),
      'position_s': serializer.toJson<double>(positionS),
      'listened_s': serializer.toJson<double>(listenedS),
      'play_method': serializer.toJson<int>(playMethod),
      'started_at': serializer.toJson<int>(startedAt),
      'updated_at': serializer.toJson<int>(updatedAt),
      'is_open': serializer.toJson<bool>(isOpen),
      'synced_at': serializer.toJson<int?>(syncedAt),
      'attempts': serializer.toJson<int>(attempts),
      'last_error': serializer.toJson<String?>(lastError),
    };
  }

  ListeningSessionRow copyWith({
    String? id,
    String? itemId,
    String? mediaId,
    String? displayTitle,
    Value<String?> displayAuthor = const Value.absent(),
    double? durationS,
    double? startPositionS,
    double? positionS,
    double? listenedS,
    int? playMethod,
    int? startedAt,
    int? updatedAt,
    bool? isOpen,
    Value<int?> syncedAt = const Value.absent(),
    int? attempts,
    Value<String?> lastError = const Value.absent(),
  }) => ListeningSessionRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    mediaId: mediaId ?? this.mediaId,
    displayTitle: displayTitle ?? this.displayTitle,
    displayAuthor: displayAuthor.present
        ? displayAuthor.value
        : this.displayAuthor,
    durationS: durationS ?? this.durationS,
    startPositionS: startPositionS ?? this.startPositionS,
    positionS: positionS ?? this.positionS,
    listenedS: listenedS ?? this.listenedS,
    playMethod: playMethod ?? this.playMethod,
    startedAt: startedAt ?? this.startedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isOpen: isOpen ?? this.isOpen,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  ListeningSessionRow copyWithCompanion(ListeningSessionCompanion data) {
    return ListeningSessionRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      displayTitle: data.displayTitle.present
          ? data.displayTitle.value
          : this.displayTitle,
      displayAuthor: data.displayAuthor.present
          ? data.displayAuthor.value
          : this.displayAuthor,
      durationS: data.durationS.present ? data.durationS.value : this.durationS,
      startPositionS: data.startPositionS.present
          ? data.startPositionS.value
          : this.startPositionS,
      positionS: data.positionS.present ? data.positionS.value : this.positionS,
      listenedS: data.listenedS.present ? data.listenedS.value : this.listenedS,
      playMethod: data.playMethod.present
          ? data.playMethod.value
          : this.playMethod,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isOpen: data.isOpen.present ? data.isOpen.value : this.isOpen,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ListeningSessionRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('mediaId: $mediaId, ')
          ..write('displayTitle: $displayTitle, ')
          ..write('displayAuthor: $displayAuthor, ')
          ..write('durationS: $durationS, ')
          ..write('startPositionS: $startPositionS, ')
          ..write('positionS: $positionS, ')
          ..write('listenedS: $listenedS, ')
          ..write('playMethod: $playMethod, ')
          ..write('startedAt: $startedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isOpen: $isOpen, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    itemId,
    mediaId,
    displayTitle,
    displayAuthor,
    durationS,
    startPositionS,
    positionS,
    listenedS,
    playMethod,
    startedAt,
    updatedAt,
    isOpen,
    syncedAt,
    attempts,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ListeningSessionRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.mediaId == this.mediaId &&
          other.displayTitle == this.displayTitle &&
          other.displayAuthor == this.displayAuthor &&
          other.durationS == this.durationS &&
          other.startPositionS == this.startPositionS &&
          other.positionS == this.positionS &&
          other.listenedS == this.listenedS &&
          other.playMethod == this.playMethod &&
          other.startedAt == this.startedAt &&
          other.updatedAt == this.updatedAt &&
          other.isOpen == this.isOpen &&
          other.syncedAt == this.syncedAt &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError);
}

class ListeningSessionCompanion extends UpdateCompanion<ListeningSessionRow> {
  final Value<String> id;
  final Value<String> itemId;
  final Value<String> mediaId;
  final Value<String> displayTitle;
  final Value<String?> displayAuthor;
  final Value<double> durationS;
  final Value<double> startPositionS;
  final Value<double> positionS;
  final Value<double> listenedS;
  final Value<int> playMethod;
  final Value<int> startedAt;
  final Value<int> updatedAt;
  final Value<bool> isOpen;
  final Value<int?> syncedAt;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<int> rowid;
  const ListeningSessionCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.displayTitle = const Value.absent(),
    this.displayAuthor = const Value.absent(),
    this.durationS = const Value.absent(),
    this.startPositionS = const Value.absent(),
    this.positionS = const Value.absent(),
    this.listenedS = const Value.absent(),
    this.playMethod = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isOpen = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ListeningSessionCompanion.insert({
    required String id,
    required String itemId,
    required String mediaId,
    required String displayTitle,
    this.displayAuthor = const Value.absent(),
    required double durationS,
    required double startPositionS,
    required double positionS,
    this.listenedS = const Value.absent(),
    required int playMethod,
    required int startedAt,
    required int updatedAt,
    this.isOpen = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemId = Value(itemId),
       mediaId = Value(mediaId),
       displayTitle = Value(displayTitle),
       durationS = Value(durationS),
       startPositionS = Value(startPositionS),
       positionS = Value(positionS),
       playMethod = Value(playMethod),
       startedAt = Value(startedAt),
       updatedAt = Value(updatedAt);
  static Insertable<ListeningSessionRow> custom({
    Expression<String>? id,
    Expression<String>? itemId,
    Expression<String>? mediaId,
    Expression<String>? displayTitle,
    Expression<String>? displayAuthor,
    Expression<double>? durationS,
    Expression<double>? startPositionS,
    Expression<double>? positionS,
    Expression<double>? listenedS,
    Expression<int>? playMethod,
    Expression<int>? startedAt,
    Expression<int>? updatedAt,
    Expression<bool>? isOpen,
    Expression<int>? syncedAt,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (mediaId != null) 'media_id': mediaId,
      if (displayTitle != null) 'display_title': displayTitle,
      if (displayAuthor != null) 'display_author': displayAuthor,
      if (durationS != null) 'duration_s': durationS,
      if (startPositionS != null) 'start_position_s': startPositionS,
      if (positionS != null) 'position_s': positionS,
      if (listenedS != null) 'listened_s': listenedS,
      if (playMethod != null) 'play_method': playMethod,
      if (startedAt != null) 'started_at': startedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isOpen != null) 'is_open': isOpen,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ListeningSessionCompanion copyWith({
    Value<String>? id,
    Value<String>? itemId,
    Value<String>? mediaId,
    Value<String>? displayTitle,
    Value<String?>? displayAuthor,
    Value<double>? durationS,
    Value<double>? startPositionS,
    Value<double>? positionS,
    Value<double>? listenedS,
    Value<int>? playMethod,
    Value<int>? startedAt,
    Value<int>? updatedAt,
    Value<bool>? isOpen,
    Value<int?>? syncedAt,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return ListeningSessionCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      mediaId: mediaId ?? this.mediaId,
      displayTitle: displayTitle ?? this.displayTitle,
      displayAuthor: displayAuthor ?? this.displayAuthor,
      durationS: durationS ?? this.durationS,
      startPositionS: startPositionS ?? this.startPositionS,
      positionS: positionS ?? this.positionS,
      listenedS: listenedS ?? this.listenedS,
      playMethod: playMethod ?? this.playMethod,
      startedAt: startedAt ?? this.startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isOpen: isOpen ?? this.isOpen,
      syncedAt: syncedAt ?? this.syncedAt,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (displayTitle.present) {
      map['display_title'] = Variable<String>(displayTitle.value);
    }
    if (displayAuthor.present) {
      map['display_author'] = Variable<String>(displayAuthor.value);
    }
    if (durationS.present) {
      map['duration_s'] = Variable<double>(durationS.value);
    }
    if (startPositionS.present) {
      map['start_position_s'] = Variable<double>(startPositionS.value);
    }
    if (positionS.present) {
      map['position_s'] = Variable<double>(positionS.value);
    }
    if (listenedS.present) {
      map['listened_s'] = Variable<double>(listenedS.value);
    }
    if (playMethod.present) {
      map['play_method'] = Variable<int>(playMethod.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (isOpen.present) {
      map['is_open'] = Variable<bool>(isOpen.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<int>(syncedAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListeningSessionCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('mediaId: $mediaId, ')
          ..write('displayTitle: $displayTitle, ')
          ..write('displayAuthor: $displayAuthor, ')
          ..write('durationS: $durationS, ')
          ..write('startPositionS: $startPositionS, ')
          ..write('positionS: $positionS, ')
          ..write('listenedS: $listenedS, ')
          ..write('playMethod: $playMethod, ')
          ..write('startedAt: $startedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isOpen: $isOpen, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Outbox extends Table with TableInfo<Outbox, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Outbox(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _entityKeyMeta = const VerificationMeta(
    'entityKey',
  );
  late final GeneratedColumn<String> entityKey = GeneratedColumn<String>(
    'entity_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (kind IN (\'progress.set\', \'progress.hide\', \'bookmark.put\', \'bookmark.delete\', \'planned.push\'))',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (json_valid(payload))',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  late final GeneratedColumn<int> nextAttemptAt = GeneratedColumn<int>(
    'next_attempt_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    entityKey,
    kind,
    payload,
    createdAt,
    attempts,
    nextAttemptAt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('entity_key')) {
      context.handle(
        _entityKeyMeta,
        entityKey.isAcceptableOrUnknown(data['entity_key']!, _entityKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_entityKeyMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      entityKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_key'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  Outbox createAlias(String alias) {
    return Outbox(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final int seq;
  final String entityKey;

  /// e.g. 'bookmark:<item>:<time>'
  final String kind;
  final String payload;
  final int createdAt;
  final int attempts;
  final int nextAttemptAt;
  final String? lastError;
  const OutboxRow({
    required this.seq,
    required this.entityKey,
    required this.kind,
    required this.payload,
    required this.createdAt,
    required this.attempts,
    required this.nextAttemptAt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['entity_key'] = Variable<String>(entityKey);
    map['kind'] = Variable<String>(kind);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<int>(createdAt);
    map['attempts'] = Variable<int>(attempts);
    map['next_attempt_at'] = Variable<int>(nextAttemptAt);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      seq: Value(seq),
      entityKey: Value(entityKey),
      kind: Value(kind),
      payload: Value(payload),
      createdAt: Value(createdAt),
      attempts: Value(attempts),
      nextAttemptAt: Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      seq: serializer.fromJson<int>(json['seq']),
      entityKey: serializer.fromJson<String>(json['entity_key']),
      kind: serializer.fromJson<String>(json['kind']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<int>(json['created_at']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextAttemptAt: serializer.fromJson<int>(json['next_attempt_at']),
      lastError: serializer.fromJson<String?>(json['last_error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'entity_key': serializer.toJson<String>(entityKey),
      'kind': serializer.toJson<String>(kind),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<int>(createdAt),
      'attempts': serializer.toJson<int>(attempts),
      'next_attempt_at': serializer.toJson<int>(nextAttemptAt),
      'last_error': serializer.toJson<String?>(lastError),
    };
  }

  OutboxRow copyWith({
    int? seq,
    String? entityKey,
    String? kind,
    String? payload,
    int? createdAt,
    int? attempts,
    int? nextAttemptAt,
    Value<String?> lastError = const Value.absent(),
  }) => OutboxRow(
    seq: seq ?? this.seq,
    entityKey: entityKey ?? this.entityKey,
    kind: kind ?? this.kind,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  OutboxRow copyWithCompanion(OutboxCompanion data) {
    return OutboxRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      entityKey: data.entityKey.present ? data.entityKey.value : this.entityKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('seq: $seq, ')
          ..write('entityKey: $entityKey, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    entityKey,
    kind,
    payload,
    createdAt,
    attempts,
    nextAttemptAt,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.seq == this.seq &&
          other.entityKey == this.entityKey &&
          other.kind == this.kind &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.attempts == this.attempts &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError);
}

class OutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<int> seq;
  final Value<String> entityKey;
  final Value<String> kind;
  final Value<String> payload;
  final Value<int> createdAt;
  final Value<int> attempts;
  final Value<int> nextAttemptAt;
  final Value<String?> lastError;
  const OutboxCompanion({
    this.seq = const Value.absent(),
    this.entityKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.seq = const Value.absent(),
    required String entityKey,
    required String kind,
    required String payload,
    required int createdAt,
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
  }) : entityKey = Value(entityKey),
       kind = Value(kind),
       payload = Value(payload),
       createdAt = Value(createdAt);
  static Insertable<OutboxRow> custom({
    Expression<int>? seq,
    Expression<String>? entityKey,
    Expression<String>? kind,
    Expression<String>? payload,
    Expression<int>? createdAt,
    Expression<int>? attempts,
    Expression<int>? nextAttemptAt,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (entityKey != null) 'entity_key': entityKey,
      if (kind != null) 'kind': kind,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? seq,
    Value<String>? entityKey,
    Value<String>? kind,
    Value<String>? payload,
    Value<int>? createdAt,
    Value<int>? attempts,
    Value<int>? nextAttemptAt,
    Value<String?>? lastError,
  }) {
    return OutboxCompanion(
      seq: seq ?? this.seq,
      entityKey: entityKey ?? this.entityKey,
      kind: kind ?? this.kind,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (entityKey.present) {
      map['entity_key'] = Variable<String>(entityKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('seq: $seq, ')
          ..write('entityKey: $entityKey, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

class SyncConflict extends Table with TableInfo<SyncConflict, SyncConflictRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncConflict(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _keptMeta = const VerificationMeta('kept');
  late final GeneratedColumn<String> kept = GeneratedColumn<String>(
    'kept',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (kept IN (\'local\', \'remote\'))',
  );
  static const VerificationMeta _localStateMeta = const VerificationMeta(
    'localState',
  );
  late final GeneratedColumn<String> localState = GeneratedColumn<String>(
    'local_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (json_valid(local_state))',
  );
  static const VerificationMeta _remoteStateMeta = const VerificationMeta(
    'remoteState',
  );
  late final GeneratedColumn<String> remoteState = GeneratedColumn<String>(
    'remote_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (json_valid(remote_state))',
  );
  static const VerificationMeta _detectedAtMeta = const VerificationMeta(
    'detectedAt',
  );
  late final GeneratedColumn<int> detectedAt = GeneratedColumn<int>(
    'detected_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  late final GeneratedColumn<int> resolvedAt = GeneratedColumn<int>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemId,
    kept,
    localState,
    remoteState,
    detectedAt,
    resolvedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_conflict';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncConflictRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('kept')) {
      context.handle(
        _keptMeta,
        kept.isAcceptableOrUnknown(data['kept']!, _keptMeta),
      );
    } else if (isInserting) {
      context.missing(_keptMeta);
    }
    if (data.containsKey('local_state')) {
      context.handle(
        _localStateMeta,
        localState.isAcceptableOrUnknown(data['local_state']!, _localStateMeta),
      );
    } else if (isInserting) {
      context.missing(_localStateMeta);
    }
    if (data.containsKey('remote_state')) {
      context.handle(
        _remoteStateMeta,
        remoteState.isAcceptableOrUnknown(
          data['remote_state']!,
          _remoteStateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_remoteStateMeta);
    }
    if (data.containsKey('detected_at')) {
      context.handle(
        _detectedAtMeta,
        detectedAt.isAcceptableOrUnknown(data['detected_at']!, _detectedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_detectedAtMeta);
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncConflictRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncConflictRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      kept: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kept'],
      )!,
      localState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_state'],
      )!,
      remoteState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_state'],
      )!,
      detectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}detected_at'],
      )!,
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resolved_at'],
      ),
    );
  }

  @override
  SyncConflict createAlias(String alias) {
    return SyncConflict(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class SyncConflictRow extends DataClass implements Insertable<SyncConflictRow> {
  final int id;
  final String itemId;
  final String kept;
  final String localState;
  final String remoteState;
  final int detectedAt;
  final int? resolvedAt;
  const SyncConflictRow({
    required this.id,
    required this.itemId,
    required this.kept,
    required this.localState,
    required this.remoteState,
    required this.detectedAt,
    this.resolvedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['item_id'] = Variable<String>(itemId);
    map['kept'] = Variable<String>(kept);
    map['local_state'] = Variable<String>(localState);
    map['remote_state'] = Variable<String>(remoteState);
    map['detected_at'] = Variable<int>(detectedAt);
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<int>(resolvedAt);
    }
    return map;
  }

  SyncConflictCompanion toCompanion(bool nullToAbsent) {
    return SyncConflictCompanion(
      id: Value(id),
      itemId: Value(itemId),
      kept: Value(kept),
      localState: Value(localState),
      remoteState: Value(remoteState),
      detectedAt: Value(detectedAt),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
    );
  }

  factory SyncConflictRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncConflictRow(
      id: serializer.fromJson<int>(json['id']),
      itemId: serializer.fromJson<String>(json['item_id']),
      kept: serializer.fromJson<String>(json['kept']),
      localState: serializer.fromJson<String>(json['local_state']),
      remoteState: serializer.fromJson<String>(json['remote_state']),
      detectedAt: serializer.fromJson<int>(json['detected_at']),
      resolvedAt: serializer.fromJson<int?>(json['resolved_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'item_id': serializer.toJson<String>(itemId),
      'kept': serializer.toJson<String>(kept),
      'local_state': serializer.toJson<String>(localState),
      'remote_state': serializer.toJson<String>(remoteState),
      'detected_at': serializer.toJson<int>(detectedAt),
      'resolved_at': serializer.toJson<int?>(resolvedAt),
    };
  }

  SyncConflictRow copyWith({
    int? id,
    String? itemId,
    String? kept,
    String? localState,
    String? remoteState,
    int? detectedAt,
    Value<int?> resolvedAt = const Value.absent(),
  }) => SyncConflictRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    kept: kept ?? this.kept,
    localState: localState ?? this.localState,
    remoteState: remoteState ?? this.remoteState,
    detectedAt: detectedAt ?? this.detectedAt,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
  );
  SyncConflictRow copyWithCompanion(SyncConflictCompanion data) {
    return SyncConflictRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      kept: data.kept.present ? data.kept.value : this.kept,
      localState: data.localState.present
          ? data.localState.value
          : this.localState,
      remoteState: data.remoteState.present
          ? data.remoteState.value
          : this.remoteState,
      detectedAt: data.detectedAt.present
          ? data.detectedAt.value
          : this.detectedAt,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('kept: $kept, ')
          ..write('localState: $localState, ')
          ..write('remoteState: $remoteState, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    itemId,
    kept,
    localState,
    remoteState,
    detectedAt,
    resolvedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncConflictRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.kept == this.kept &&
          other.localState == this.localState &&
          other.remoteState == this.remoteState &&
          other.detectedAt == this.detectedAt &&
          other.resolvedAt == this.resolvedAt);
}

class SyncConflictCompanion extends UpdateCompanion<SyncConflictRow> {
  final Value<int> id;
  final Value<String> itemId;
  final Value<String> kept;
  final Value<String> localState;
  final Value<String> remoteState;
  final Value<int> detectedAt;
  final Value<int?> resolvedAt;
  const SyncConflictCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.kept = const Value.absent(),
    this.localState = const Value.absent(),
    this.remoteState = const Value.absent(),
    this.detectedAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
  });
  SyncConflictCompanion.insert({
    this.id = const Value.absent(),
    required String itemId,
    required String kept,
    required String localState,
    required String remoteState,
    required int detectedAt,
    this.resolvedAt = const Value.absent(),
  }) : itemId = Value(itemId),
       kept = Value(kept),
       localState = Value(localState),
       remoteState = Value(remoteState),
       detectedAt = Value(detectedAt);
  static Insertable<SyncConflictRow> custom({
    Expression<int>? id,
    Expression<String>? itemId,
    Expression<String>? kept,
    Expression<String>? localState,
    Expression<String>? remoteState,
    Expression<int>? detectedAt,
    Expression<int>? resolvedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (kept != null) 'kept': kept,
      if (localState != null) 'local_state': localState,
      if (remoteState != null) 'remote_state': remoteState,
      if (detectedAt != null) 'detected_at': detectedAt,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
    });
  }

  SyncConflictCompanion copyWith({
    Value<int>? id,
    Value<String>? itemId,
    Value<String>? kept,
    Value<String>? localState,
    Value<String>? remoteState,
    Value<int>? detectedAt,
    Value<int?>? resolvedAt,
  }) {
    return SyncConflictCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      kept: kept ?? this.kept,
      localState: localState ?? this.localState,
      remoteState: remoteState ?? this.remoteState,
      detectedAt: detectedAt ?? this.detectedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (kept.present) {
      map['kept'] = Variable<String>(kept.value);
    }
    if (localState.present) {
      map['local_state'] = Variable<String>(localState.value);
    }
    if (remoteState.present) {
      map['remote_state'] = Variable<String>(remoteState.value);
    }
    if (detectedAt.present) {
      map['detected_at'] = Variable<int>(detectedAt.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<int>(resolvedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('kept: $kept, ')
          ..write('localState: $localState, ')
          ..write('remoteState: $remoteState, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }
}

class Download extends Table with TableInfo<Download, DownloadRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Download(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (status IN (\'queued\', \'running\', \'paused\', \'complete\', \'failed\'))',
  );
  static const VerificationMeta _itemUpdatedAtMeta = const VerificationMeta(
    'itemUpdatedAt',
  );
  late final GeneratedColumn<int> itemUpdatedAt = GeneratedColumn<int>(
    'item_updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _metadataMeta = const VerificationMeta(
    'metadata',
  );
  late final GeneratedColumn<String> metadata = GeneratedColumn<String>(
    'metadata',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (json_valid(metadata))',
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _requestedAtMeta = const VerificationMeta(
    'requestedAt',
  );
  late final GeneratedColumn<int> requestedAt = GeneratedColumn<int>(
    'requested_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _keepMeta = const VerificationMeta('keep');
  late final GeneratedColumn<bool> keep = GeneratedColumn<bool>(
    'keep',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    status,
    itemUpdatedAt,
    metadata,
    totalBytes,
    requestedAt,
    completedAt,
    keep,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('item_updated_at')) {
      context.handle(
        _itemUpdatedAtMeta,
        itemUpdatedAt.isAcceptableOrUnknown(
          data['item_updated_at']!,
          _itemUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_itemUpdatedAtMeta);
    }
    if (data.containsKey('metadata')) {
      context.handle(
        _metadataMeta,
        metadata.isAcceptableOrUnknown(data['metadata']!, _metadataMeta),
      );
    } else if (isInserting) {
      context.missing(_metadataMeta);
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
    }
    if (data.containsKey('requested_at')) {
      context.handle(
        _requestedAtMeta,
        requestedAt.isAcceptableOrUnknown(
          data['requested_at']!,
          _requestedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestedAtMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('keep')) {
      context.handle(
        _keepMeta,
        keep.isAcceptableOrUnknown(data['keep']!, _keepMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  DownloadRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      itemUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_updated_at'],
      )!,
      metadata: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata'],
      )!,
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      )!,
      requestedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}requested_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_at'],
      ),
      keep: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}keep'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  Download createAlias(String alias) {
    return Download(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class DownloadRow extends DataClass implements Insertable<DownloadRow> {
  final String itemId;
  final String status;
  final int itemUpdatedAt;

  /// server version that was downloaded
  final String metadata;

  /// title/chapters/tracks snapshot
  final int totalBytes;
  final int requestedAt;
  final int? completedAt;
  final bool keep;

  /// exempt from auto-delete
  final String? lastError;
  const DownloadRow({
    required this.itemId,
    required this.status,
    required this.itemUpdatedAt,
    required this.metadata,
    required this.totalBytes,
    required this.requestedAt,
    this.completedAt,
    required this.keep,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['status'] = Variable<String>(status);
    map['item_updated_at'] = Variable<int>(itemUpdatedAt);
    map['metadata'] = Variable<String>(metadata);
    map['total_bytes'] = Variable<int>(totalBytes);
    map['requested_at'] = Variable<int>(requestedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    map['keep'] = Variable<bool>(keep);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  DownloadCompanion toCompanion(bool nullToAbsent) {
    return DownloadCompanion(
      itemId: Value(itemId),
      status: Value(status),
      itemUpdatedAt: Value(itemUpdatedAt),
      metadata: Value(metadata),
      totalBytes: Value(totalBytes),
      requestedAt: Value(requestedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      keep: Value(keep),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory DownloadRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      status: serializer.fromJson<String>(json['status']),
      itemUpdatedAt: serializer.fromJson<int>(json['item_updated_at']),
      metadata: serializer.fromJson<String>(json['metadata']),
      totalBytes: serializer.fromJson<int>(json['total_bytes']),
      requestedAt: serializer.fromJson<int>(json['requested_at']),
      completedAt: serializer.fromJson<int?>(json['completed_at']),
      keep: serializer.fromJson<bool>(json['keep']),
      lastError: serializer.fromJson<String?>(json['last_error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'status': serializer.toJson<String>(status),
      'item_updated_at': serializer.toJson<int>(itemUpdatedAt),
      'metadata': serializer.toJson<String>(metadata),
      'total_bytes': serializer.toJson<int>(totalBytes),
      'requested_at': serializer.toJson<int>(requestedAt),
      'completed_at': serializer.toJson<int?>(completedAt),
      'keep': serializer.toJson<bool>(keep),
      'last_error': serializer.toJson<String?>(lastError),
    };
  }

  DownloadRow copyWith({
    String? itemId,
    String? status,
    int? itemUpdatedAt,
    String? metadata,
    int? totalBytes,
    int? requestedAt,
    Value<int?> completedAt = const Value.absent(),
    bool? keep,
    Value<String?> lastError = const Value.absent(),
  }) => DownloadRow(
    itemId: itemId ?? this.itemId,
    status: status ?? this.status,
    itemUpdatedAt: itemUpdatedAt ?? this.itemUpdatedAt,
    metadata: metadata ?? this.metadata,
    totalBytes: totalBytes ?? this.totalBytes,
    requestedAt: requestedAt ?? this.requestedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    keep: keep ?? this.keep,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  DownloadRow copyWithCompanion(DownloadCompanion data) {
    return DownloadRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      status: data.status.present ? data.status.value : this.status,
      itemUpdatedAt: data.itemUpdatedAt.present
          ? data.itemUpdatedAt.value
          : this.itemUpdatedAt,
      metadata: data.metadata.present ? data.metadata.value : this.metadata,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      requestedAt: data.requestedAt.present
          ? data.requestedAt.value
          : this.requestedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      keep: data.keep.present ? data.keep.value : this.keep,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadRow(')
          ..write('itemId: $itemId, ')
          ..write('status: $status, ')
          ..write('itemUpdatedAt: $itemUpdatedAt, ')
          ..write('metadata: $metadata, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('keep: $keep, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    itemId,
    status,
    itemUpdatedAt,
    metadata,
    totalBytes,
    requestedAt,
    completedAt,
    keep,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadRow &&
          other.itemId == this.itemId &&
          other.status == this.status &&
          other.itemUpdatedAt == this.itemUpdatedAt &&
          other.metadata == this.metadata &&
          other.totalBytes == this.totalBytes &&
          other.requestedAt == this.requestedAt &&
          other.completedAt == this.completedAt &&
          other.keep == this.keep &&
          other.lastError == this.lastError);
}

class DownloadCompanion extends UpdateCompanion<DownloadRow> {
  final Value<String> itemId;
  final Value<String> status;
  final Value<int> itemUpdatedAt;
  final Value<String> metadata;
  final Value<int> totalBytes;
  final Value<int> requestedAt;
  final Value<int?> completedAt;
  final Value<bool> keep;
  final Value<String?> lastError;
  final Value<int> rowid;
  const DownloadCompanion({
    this.itemId = const Value.absent(),
    this.status = const Value.absent(),
    this.itemUpdatedAt = const Value.absent(),
    this.metadata = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.requestedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.keep = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DownloadCompanion.insert({
    required String itemId,
    required String status,
    required int itemUpdatedAt,
    required String metadata,
    this.totalBytes = const Value.absent(),
    required int requestedAt,
    this.completedAt = const Value.absent(),
    this.keep = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId),
       status = Value(status),
       itemUpdatedAt = Value(itemUpdatedAt),
       metadata = Value(metadata),
       requestedAt = Value(requestedAt);
  static Insertable<DownloadRow> custom({
    Expression<String>? itemId,
    Expression<String>? status,
    Expression<int>? itemUpdatedAt,
    Expression<String>? metadata,
    Expression<int>? totalBytes,
    Expression<int>? requestedAt,
    Expression<int>? completedAt,
    Expression<bool>? keep,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (status != null) 'status': status,
      if (itemUpdatedAt != null) 'item_updated_at': itemUpdatedAt,
      if (metadata != null) 'metadata': metadata,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (requestedAt != null) 'requested_at': requestedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (keep != null) 'keep': keep,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DownloadCompanion copyWith({
    Value<String>? itemId,
    Value<String>? status,
    Value<int>? itemUpdatedAt,
    Value<String>? metadata,
    Value<int>? totalBytes,
    Value<int>? requestedAt,
    Value<int?>? completedAt,
    Value<bool>? keep,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return DownloadCompanion(
      itemId: itemId ?? this.itemId,
      status: status ?? this.status,
      itemUpdatedAt: itemUpdatedAt ?? this.itemUpdatedAt,
      metadata: metadata ?? this.metadata,
      totalBytes: totalBytes ?? this.totalBytes,
      requestedAt: requestedAt ?? this.requestedAt,
      completedAt: completedAt ?? this.completedAt,
      keep: keep ?? this.keep,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (itemUpdatedAt.present) {
      map['item_updated_at'] = Variable<int>(itemUpdatedAt.value);
    }
    if (metadata.present) {
      map['metadata'] = Variable<String>(metadata.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (requestedAt.present) {
      map['requested_at'] = Variable<int>(requestedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (keep.present) {
      map['keep'] = Variable<bool>(keep.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadCompanion(')
          ..write('itemId: $itemId, ')
          ..write('status: $status, ')
          ..write('itemUpdatedAt: $itemUpdatedAt, ')
          ..write('metadata: $metadata, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('keep: $keep, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DownloadFile extends Table with TableInfo<DownloadFile, DownloadFileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DownloadFile(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES download(item_id) ON DELETE CASCADE',
  );
  static const VerificationMeta _trackIndexMeta = const VerificationMeta(
    'trackIndex',
  );
  late final GeneratedColumn<int> trackIndex = GeneratedColumn<int>(
    'track_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _expectedBytesMeta = const VerificationMeta(
    'expectedBytes',
  );
  late final GeneratedColumn<int> expectedBytes = GeneratedColumn<int>(
    'expected_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _receivedBytesMeta = const VerificationMeta(
    'receivedBytes',
  );
  late final GeneratedColumn<int> receivedBytes = GeneratedColumn<int>(
    'received_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (status IN (\'queued\', \'running\', \'paused\', \'complete\', \'failed\'))',
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    trackIndex,
    relativePath,
    expectedBytes,
    receivedBytes,
    taskId,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download_file';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadFileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('track_index')) {
      context.handle(
        _trackIndexMeta,
        trackIndex.isAcceptableOrUnknown(data['track_index']!, _trackIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_trackIndexMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('expected_bytes')) {
      context.handle(
        _expectedBytesMeta,
        expectedBytes.isAcceptableOrUnknown(
          data['expected_bytes']!,
          _expectedBytesMeta,
        ),
      );
    }
    if (data.containsKey('received_bytes')) {
      context.handle(
        _receivedBytesMeta,
        receivedBytes.isAcceptableOrUnknown(
          data['received_bytes']!,
          _receivedBytesMeta,
        ),
      );
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, trackIndex};
  @override
  DownloadFileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadFileRow(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      trackIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_index'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      expectedBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_bytes'],
      ),
      receivedBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_bytes'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  DownloadFile createAlias(String alias) {
    return DownloadFile(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (item_id, track_index)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class DownloadFileRow extends DataClass implements Insertable<DownloadFileRow> {
  final String itemId;
  final int trackIndex;

  /// -1 = cover
  final String relativePath;

  /// relative to the downloads folder, so it can move
  final int? expectedBytes;
  final int receivedBytes;
  final String? taskId;
  final String status;
  const DownloadFileRow({
    required this.itemId,
    required this.trackIndex,
    required this.relativePath,
    this.expectedBytes,
    required this.receivedBytes,
    this.taskId,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['track_index'] = Variable<int>(trackIndex);
    map['relative_path'] = Variable<String>(relativePath);
    if (!nullToAbsent || expectedBytes != null) {
      map['expected_bytes'] = Variable<int>(expectedBytes);
    }
    map['received_bytes'] = Variable<int>(receivedBytes);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    map['status'] = Variable<String>(status);
    return map;
  }

  DownloadFileCompanion toCompanion(bool nullToAbsent) {
    return DownloadFileCompanion(
      itemId: Value(itemId),
      trackIndex: Value(trackIndex),
      relativePath: Value(relativePath),
      expectedBytes: expectedBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(expectedBytes),
      receivedBytes: Value(receivedBytes),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      status: Value(status),
    );
  }

  factory DownloadFileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadFileRow(
      itemId: serializer.fromJson<String>(json['item_id']),
      trackIndex: serializer.fromJson<int>(json['track_index']),
      relativePath: serializer.fromJson<String>(json['relative_path']),
      expectedBytes: serializer.fromJson<int?>(json['expected_bytes']),
      receivedBytes: serializer.fromJson<int>(json['received_bytes']),
      taskId: serializer.fromJson<String?>(json['task_id']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'item_id': serializer.toJson<String>(itemId),
      'track_index': serializer.toJson<int>(trackIndex),
      'relative_path': serializer.toJson<String>(relativePath),
      'expected_bytes': serializer.toJson<int?>(expectedBytes),
      'received_bytes': serializer.toJson<int>(receivedBytes),
      'task_id': serializer.toJson<String?>(taskId),
      'status': serializer.toJson<String>(status),
    };
  }

  DownloadFileRow copyWith({
    String? itemId,
    int? trackIndex,
    String? relativePath,
    Value<int?> expectedBytes = const Value.absent(),
    int? receivedBytes,
    Value<String?> taskId = const Value.absent(),
    String? status,
  }) => DownloadFileRow(
    itemId: itemId ?? this.itemId,
    trackIndex: trackIndex ?? this.trackIndex,
    relativePath: relativePath ?? this.relativePath,
    expectedBytes: expectedBytes.present
        ? expectedBytes.value
        : this.expectedBytes,
    receivedBytes: receivedBytes ?? this.receivedBytes,
    taskId: taskId.present ? taskId.value : this.taskId,
    status: status ?? this.status,
  );
  DownloadFileRow copyWithCompanion(DownloadFileCompanion data) {
    return DownloadFileRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      trackIndex: data.trackIndex.present
          ? data.trackIndex.value
          : this.trackIndex,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      expectedBytes: data.expectedBytes.present
          ? data.expectedBytes.value
          : this.expectedBytes,
      receivedBytes: data.receivedBytes.present
          ? data.receivedBytes.value
          : this.receivedBytes,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadFileRow(')
          ..write('itemId: $itemId, ')
          ..write('trackIndex: $trackIndex, ')
          ..write('relativePath: $relativePath, ')
          ..write('expectedBytes: $expectedBytes, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('taskId: $taskId, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    itemId,
    trackIndex,
    relativePath,
    expectedBytes,
    receivedBytes,
    taskId,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadFileRow &&
          other.itemId == this.itemId &&
          other.trackIndex == this.trackIndex &&
          other.relativePath == this.relativePath &&
          other.expectedBytes == this.expectedBytes &&
          other.receivedBytes == this.receivedBytes &&
          other.taskId == this.taskId &&
          other.status == this.status);
}

class DownloadFileCompanion extends UpdateCompanion<DownloadFileRow> {
  final Value<String> itemId;
  final Value<int> trackIndex;
  final Value<String> relativePath;
  final Value<int?> expectedBytes;
  final Value<int> receivedBytes;
  final Value<String?> taskId;
  final Value<String> status;
  const DownloadFileCompanion({
    this.itemId = const Value.absent(),
    this.trackIndex = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.expectedBytes = const Value.absent(),
    this.receivedBytes = const Value.absent(),
    this.taskId = const Value.absent(),
    this.status = const Value.absent(),
  });
  DownloadFileCompanion.insert({
    required String itemId,
    required int trackIndex,
    required String relativePath,
    this.expectedBytes = const Value.absent(),
    this.receivedBytes = const Value.absent(),
    this.taskId = const Value.absent(),
    required String status,
  }) : itemId = Value(itemId),
       trackIndex = Value(trackIndex),
       relativePath = Value(relativePath),
       status = Value(status);
  static Insertable<DownloadFileRow> custom({
    Expression<String>? itemId,
    Expression<int>? trackIndex,
    Expression<String>? relativePath,
    Expression<int>? expectedBytes,
    Expression<int>? receivedBytes,
    Expression<String>? taskId,
    Expression<String>? status,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (trackIndex != null) 'track_index': trackIndex,
      if (relativePath != null) 'relative_path': relativePath,
      if (expectedBytes != null) 'expected_bytes': expectedBytes,
      if (receivedBytes != null) 'received_bytes': receivedBytes,
      if (taskId != null) 'task_id': taskId,
      if (status != null) 'status': status,
    });
  }

  DownloadFileCompanion copyWith({
    Value<String>? itemId,
    Value<int>? trackIndex,
    Value<String>? relativePath,
    Value<int?>? expectedBytes,
    Value<int>? receivedBytes,
    Value<String?>? taskId,
    Value<String>? status,
  }) {
    return DownloadFileCompanion(
      itemId: itemId ?? this.itemId,
      trackIndex: trackIndex ?? this.trackIndex,
      relativePath: relativePath ?? this.relativePath,
      expectedBytes: expectedBytes ?? this.expectedBytes,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      taskId: taskId ?? this.taskId,
      status: status ?? this.status,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (trackIndex.present) {
      map['track_index'] = Variable<int>(trackIndex.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (expectedBytes.present) {
      map['expected_bytes'] = Variable<int>(expectedBytes.value);
    }
    if (receivedBytes.present) {
      map['received_bytes'] = Variable<int>(receivedBytes.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadFileCompanion(')
          ..write('itemId: $itemId, ')
          ..write('trackIndex: $trackIndex, ')
          ..write('relativePath: $relativePath, ')
          ..write('expectedBytes: $expectedBytes, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('taskId: $taskId, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }
}

class ListeningDay extends Table with TableInfo<ListeningDay, ListeningDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ListeningDay(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (day GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\')',
  );
  static const VerificationMeta _secondsMeta = const VerificationMeta(
    'seconds',
  );
  late final GeneratedColumn<double> seconds = GeneratedColumn<double>(
    'seconds',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [day, seconds];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'listening_day';
  @override
  VerificationContext validateIntegrity(
    Insertable<ListeningDayRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('seconds')) {
      context.handle(
        _secondsMeta,
        seconds.isAcceptableOrUnknown(data['seconds']!, _secondsMeta),
      );
    } else if (isInserting) {
      context.missing(_secondsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  ListeningDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ListeningDayRow(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      seconds: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}seconds'],
      )!,
    );
  }

  @override
  ListeningDay createAlias(String alias) {
    return ListeningDay(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  bool get dontWriteConstraints => true;
}

class ListeningDayRow extends DataClass implements Insertable<ListeningDayRow> {
  /// from /me/listening-stats "days"
  final String day;
  final double seconds;
  const ListeningDayRow({required this.day, required this.seconds});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['seconds'] = Variable<double>(seconds);
    return map;
  }

  ListeningDayCompanion toCompanion(bool nullToAbsent) {
    return ListeningDayCompanion(day: Value(day), seconds: Value(seconds));
  }

  factory ListeningDayRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ListeningDayRow(
      day: serializer.fromJson<String>(json['day']),
      seconds: serializer.fromJson<double>(json['seconds']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'seconds': serializer.toJson<double>(seconds),
    };
  }

  ListeningDayRow copyWith({String? day, double? seconds}) =>
      ListeningDayRow(day: day ?? this.day, seconds: seconds ?? this.seconds);
  ListeningDayRow copyWithCompanion(ListeningDayCompanion data) {
    return ListeningDayRow(
      day: data.day.present ? data.day.value : this.day,
      seconds: data.seconds.present ? data.seconds.value : this.seconds,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ListeningDayRow(')
          ..write('day: $day, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, seconds);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ListeningDayRow &&
          other.day == this.day &&
          other.seconds == this.seconds);
}

class ListeningDayCompanion extends UpdateCompanion<ListeningDayRow> {
  final Value<String> day;
  final Value<double> seconds;
  const ListeningDayCompanion({
    this.day = const Value.absent(),
    this.seconds = const Value.absent(),
  });
  ListeningDayCompanion.insert({required String day, required double seconds})
    : day = Value(day),
      seconds = Value(seconds);
  static Insertable<ListeningDayRow> custom({
    Expression<String>? day,
    Expression<double>? seconds,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (seconds != null) 'seconds': seconds,
    });
  }

  ListeningDayCompanion copyWith({Value<String>? day, Value<double>? seconds}) {
    return ListeningDayCompanion(
      day: day ?? this.day,
      seconds: seconds ?? this.seconds,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (seconds.present) {
      map['seconds'] = Variable<double>(seconds.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListeningDayCompanion(')
          ..write('day: $day, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }
}

class Kv extends Table with TableInfo<Kv, KvRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Kv(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kv';
  @override
  VerificationContext validateIntegrity(
    Insertable<KvRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  KvRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KvRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  Kv createAlias(String alias) {
    return Kv(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  bool get dontWriteConstraints => true;
}

class KvRow extends DataClass implements Insertable<KvRow> {
  final String key;
  final String value;
  const KvRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  KvCompanion toCompanion(bool nullToAbsent) {
    return KvCompanion(key: Value(key), value: Value(value));
  }

  factory KvRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KvRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  KvRow copyWith({String? key, String? value}) =>
      KvRow(key: key ?? this.key, value: value ?? this.value);
  KvRow copyWithCompanion(KvCompanion data) {
    return KvRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KvRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KvRow && other.key == this.key && other.value == this.value);
}

class KvCompanion extends UpdateCompanion<KvRow> {
  final Value<String> key;
  final Value<String> value;
  const KvCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
  });
  KvCompanion.insert({required String key, required String value})
    : key = Value(key),
      value = Value(value);
  static Insertable<KvRow> custom({
    Expression<String>? key,
    Expression<String>? value,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
    });
  }

  KvCompanion copyWith({Value<String>? key, Value<String>? value}) {
    return KvCompanion(key: key ?? this.key, value: value ?? this.value);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KvCompanion(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final Library library = Library(this);
  late final Item item = Item(this);
  late final Index itemByTitle = Index(
    'item_by_title',
    'CREATE INDEX item_by_title ON item (library_id, title_sort) WHERE removed_at IS NULL AND num_tracks > 0',
  );
  late final Index itemByAuthor = Index(
    'item_by_author',
    'CREATE INDEX item_by_author ON item (library_id, author_sort, title_sort) WHERE removed_at IS NULL AND num_tracks > 0',
  );
  late final Index itemByAdded = Index(
    'item_by_added',
    'CREATE INDEX item_by_added ON item (library_id, added_at) WHERE removed_at IS NULL AND num_tracks > 0',
  );
  late final Index itemByDuration = Index(
    'item_by_duration',
    'CREATE INDEX item_by_duration ON item (library_id, duration_s) WHERE removed_at IS NULL AND num_tracks > 0',
  );
  late final Index itemNeedsDetail = Index(
    'item_needs_detail',
    'CREATE INDEX item_needs_detail ON item (pk) WHERE removed_at IS NULL AND (detail_updated_at IS NULL OR detail_updated_at < updated_at)',
  );
  late final Track track = Track(this);
  late final Chapter chapter = Chapter(this);
  late final Author author = Author(this);
  late final ItemAuthor itemAuthor = ItemAuthor(this);
  late final Index itemAuthorRev = Index(
    'item_author_rev',
    'CREATE INDEX item_author_rev ON item_author (author_id)',
  );
  late final Series series = Series(this);
  late final ItemSeries itemSeries = ItemSeries(this);
  late final Index itemSeriesRev = Index(
    'item_series_rev',
    'CREATE INDEX item_series_rev ON item_series (series_id, sequence_sort)',
  );
  late final ItemFacet itemFacet = ItemFacet(this);
  late final Index itemFacetRev = Index(
    'item_facet_rev',
    'CREATE INDEX item_facet_rev ON item_facet (kind, value)',
  );
  late final ItemFts itemFts = ItemFts(this);
  late final Shelf shelf = Shelf(this);
  late final ShelfItem shelfItem = ShelfItem(this);
  late final Index shelfItemOrder = Index(
    'shelf_item_order',
    'CREATE INDEX shelf_item_order ON shelf_item (shelf_id, position)',
  );
  late final Progress progress = Progress(this);
  late final Index progressCurrent = Index(
    'progress_current',
    'CREATE INDEX progress_current ON progress (updated_at) WHERE is_finished = 0 AND hidden = 0',
  );
  late final Index progressFinished = Index(
    'progress_finished',
    'CREATE INDEX progress_finished ON progress (finished_at) WHERE is_finished = 1',
  );
  late final Planned planned = Planned(this);
  late final Index plannedOrder = Index(
    'planned_order',
    'CREATE INDEX planned_order ON planned (library_id, position)',
  );
  late final Bookmark bookmark = Bookmark(this);
  late final ItemNote itemNote = ItemNote(this);
  late final ListeningSession listeningSession = ListeningSession(this);
  late final Index listeningSessionUnsynced = Index(
    'listening_session_unsynced',
    'CREATE INDEX listening_session_unsynced ON listening_session (updated_at) WHERE synced_at IS NULL OR synced_at < updated_at',
  );
  late final Outbox outbox = Outbox(this);
  late final SyncConflict syncConflict = SyncConflict(this);
  late final Download download = Download(this);
  late final DownloadFile downloadFile = DownloadFile(this);
  late final ListeningDay listeningDay = ListeningDay(this);
  late final Kv kv = Kv(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    library,
    item,
    itemByTitle,
    itemByAuthor,
    itemByAdded,
    itemByDuration,
    itemNeedsDetail,
    track,
    chapter,
    author,
    itemAuthor,
    itemAuthorRev,
    series,
    itemSeries,
    itemSeriesRev,
    itemFacet,
    itemFacetRev,
    itemFts,
    shelf,
    shelfItem,
    shelfItemOrder,
    progress,
    progressCurrent,
    progressFinished,
    planned,
    plannedOrder,
    bookmark,
    itemNote,
    listeningSession,
    listeningSessionUnsynced,
    outbox,
    syncConflict,
    download,
    downloadFile,
    listeningDay,
    kv,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'library',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('item', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'item',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('track', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'item',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('chapter', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'item',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('item_author', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'author',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('item_author', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'item',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('item_series', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'series',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('item_series', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'item',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('item_facet', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'library',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('shelf', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shelf',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('shelf_item', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'download',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('download_file', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $LibraryCreateCompanionBuilder = LibraryCompanion Function({
  required String id,
  required String name,
  Value<String?> icon,
  Value<int> displayOrder,
  Value<int?> lastCrawlAt,
  Value<int> rowid,
});
typedef $LibraryUpdateCompanionBuilder = LibraryCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> icon,
  Value<int> displayOrder,
  Value<int?> lastCrawlAt,
  Value<int> rowid,
});

final class $LibraryReferences
    extends BaseReferences<_$AppDatabase, Library, LibraryRow> {
  $LibraryReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<Item, List<ItemRow>> _itemRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.item,
    aliasName: 'library__id__item__library_id',
  );

  $ItemProcessedTableManager get itemRefs {
    final manager = $ItemTableManager(
      $_db,
      $_db.item,
    ).filter((f) => f.libraryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Shelf, List<ShelfRow>> _shelfRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.shelf,
    aliasName: 'library__id__shelf__library_id',
  );

  $ShelfProcessedTableManager get shelfRefs {
    final manager = $ShelfTableManager(
      $_db,
      $_db.shelf,
    ).filter((f) => f.libraryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_shelfRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LibraryFilterComposer extends Composer<_$AppDatabase, Library> {
  $LibraryFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastCrawlAt => $composableBuilder(
    column: $table.lastCrawlAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> itemRefs(
    Expression<bool> Function($ItemFilterComposer f) f,
  ) {
    final $ItemFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.libraryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFilterComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> shelfRefs(
    Expression<bool> Function($ShelfFilterComposer f) f,
  ) {
    final $ShelfFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shelf,
      getReferencedColumn: (t) => t.libraryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ShelfFilterComposer(
            $db: $db,
            $table: $db.shelf,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LibraryOrderingComposer extends Composer<_$AppDatabase, Library> {
  $LibraryOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastCrawlAt => $composableBuilder(
    column: $table.lastCrawlAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LibraryAnnotationComposer extends Composer<_$AppDatabase, Library> {
  $LibraryAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastCrawlAt => $composableBuilder(
    column: $table.lastCrawlAt,
    builder: (column) => column,
  );

  Expression<T> itemRefs<T extends Object>(
    Expression<T> Function($ItemAnnotationComposer a) f,
  ) {
    final $ItemAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.libraryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAnnotationComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> shelfRefs<T extends Object>(
    Expression<T> Function($ShelfAnnotationComposer a) f,
  ) {
    final $ShelfAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shelf,
      getReferencedColumn: (t) => t.libraryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ShelfAnnotationComposer(
            $db: $db,
            $table: $db.shelf,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LibraryTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Library,
          LibraryRow,
          $LibraryFilterComposer,
          $LibraryOrderingComposer,
          $LibraryAnnotationComposer,
          $LibraryCreateCompanionBuilder,
          $LibraryUpdateCompanionBuilder,
          (LibraryRow, $LibraryReferences),
          LibraryRow,
          PrefetchHooks Function({bool itemRefs, bool shelfRefs})
        > {
  $LibraryTableManager(_$AppDatabase db, Library table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LibraryFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LibraryOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LibraryAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int> displayOrder = const Value.absent(),
                Value<int?> lastCrawlAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryCompanion(
                id: id,
                name: name,
                icon: icon,
                displayOrder: displayOrder,
                lastCrawlAt: lastCrawlAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<int> displayOrder = const Value.absent(),
                Value<int?> lastCrawlAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                displayOrder: displayOrder,
                lastCrawlAt: lastCrawlAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Library, LibraryRow>(table),
                  $LibraryReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemRefs = false, shelfRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (itemRefs) db.item,
                if (shelfRefs) db.shelf,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (itemRefs)
                    await $_getPrefetchedDataByColumns<
                      LibraryRow,
                      Library,
                      ItemRow,
                      Item
                    >(
                      currentTable: table,
                      referencedTable: $LibraryReferences._itemRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $LibraryReferences(db, table, p0).itemRefs,
                      currentColumn: 'id',
                      referencedColumn: 'library_id',
                      typedResults: items,
                    ),
                  if (shelfRefs)
                    await $_getPrefetchedDataByColumns<
                      LibraryRow,
                      Library,
                      ShelfRow,
                      Shelf
                    >(
                      currentTable: table,
                      referencedTable: $LibraryReferences._shelfRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $LibraryReferences(db, table, p0).shelfRefs,
                      currentColumn: 'id',
                      referencedColumn: 'library_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $LibraryProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Library,
      LibraryRow,
      $LibraryFilterComposer,
      $LibraryOrderingComposer,
      $LibraryAnnotationComposer,
      $LibraryCreateCompanionBuilder,
      $LibraryUpdateCompanionBuilder,
      (LibraryRow, $LibraryReferences),
      LibraryRow,
      PrefetchHooks Function({bool itemRefs, bool shelfRefs})
    >;
typedef $ItemCreateCompanionBuilder = ItemCompanion Function({
  Value<int> pk,
  required String id,
  required String libraryId,
  required String mediaId,
  required String title,
  required String titleSort,
  Value<String?> subtitle,
  Value<String?> authorDisplay,
  Value<String?> authorSort,
  Value<String?> narratorDisplay,
  Value<String?> seriesDisplay,
  Value<String?> description,
  Value<String?> publisher,
  Value<int?> publishedYear,
  Value<String?> language,
  Value<String?> isbn,
  Value<String?> asin,
  Value<bool> explicit,
  Value<double> durationS,
  Value<int> sizeBytes,
  Value<int> numTracks,
  Value<bool> hasCover,
  Value<String?> coverPalette,
  required int addedAt,
  required int updatedAt,
  Value<int?> detailUpdatedAt,
  Value<int> lastSeenCrawl,
  Value<int?> removedAt,
});
typedef $ItemUpdateCompanionBuilder = ItemCompanion Function({
  Value<int> pk,
  Value<String> id,
  Value<String> libraryId,
  Value<String> mediaId,
  Value<String> title,
  Value<String> titleSort,
  Value<String?> subtitle,
  Value<String?> authorDisplay,
  Value<String?> authorSort,
  Value<String?> narratorDisplay,
  Value<String?> seriesDisplay,
  Value<String?> description,
  Value<String?> publisher,
  Value<int?> publishedYear,
  Value<String?> language,
  Value<String?> isbn,
  Value<String?> asin,
  Value<bool> explicit,
  Value<double> durationS,
  Value<int> sizeBytes,
  Value<int> numTracks,
  Value<bool> hasCover,
  Value<String?> coverPalette,
  Value<int> addedAt,
  Value<int> updatedAt,
  Value<int?> detailUpdatedAt,
  Value<int> lastSeenCrawl,
  Value<int?> removedAt,
});

final class $ItemReferences
    extends BaseReferences<_$AppDatabase, Item, ItemRow> {
  $ItemReferences(super.$_db, super.$_table, super.$_typedResult);

  static Library _libraryIdTable(_$AppDatabase db) =>
      db.library.createAlias('item__library_id__library__id');

  $LibraryProcessedTableManager get libraryId {
    final $_column = $_itemColumn<String>('library_id')!;

    final manager = $LibraryTableManager(
      $_db,
      $_db.library,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_libraryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<Track, List<TrackRow>> _trackRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.track,
    aliasName: 'item__id__track__item_id',
  );

  $TrackProcessedTableManager get trackRefs {
    final manager = $TrackTableManager(
      $_db,
      $_db.track,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trackRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Chapter, List<ChapterRow>> _chapterRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.chapter,
    aliasName: 'item__id__chapter__item_id',
  );

  $ChapterProcessedTableManager get chapterRefs {
    final manager = $ChapterTableManager(
      $_db,
      $_db.chapter,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_chapterRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<ItemAuthor, List<ItemAuthorRow>>
  _itemAuthorRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.itemAuthor,
    aliasName: 'item__id__item_author__item_id',
  );

  $ItemAuthorProcessedTableManager get itemAuthorRefs {
    final manager = $ItemAuthorTableManager(
      $_db,
      $_db.itemAuthor,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemAuthorRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<ItemSeries, List<ItemSeriesRow>>
  _itemSeriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.itemSeries,
    aliasName: 'item__id__item_series__item_id',
  );

  $ItemSeriesProcessedTableManager get itemSeriesRefs {
    final manager = $ItemSeriesTableManager(
      $_db,
      $_db.itemSeries,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemSeriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<ItemFacet, List<ItemFacetRow>> _itemFacetRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.itemFacet,
    aliasName: 'item__id__item_facet__item_id',
  );

  $ItemFacetProcessedTableManager get itemFacetRefs {
    final manager = $ItemFacetTableManager(
      $_db,
      $_db.itemFacet,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemFacetRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $ItemFilterComposer extends Composer<_$AppDatabase, Item> {
  $ItemFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get pk => $composableBuilder(
    column: $table.pk,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleSort => $composableBuilder(
    column: $table.titleSort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorDisplay => $composableBuilder(
    column: $table.authorDisplay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorSort => $composableBuilder(
    column: $table.authorSort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get narratorDisplay => $composableBuilder(
    column: $table.narratorDisplay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seriesDisplay => $composableBuilder(
    column: $table.seriesDisplay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get publishedYear => $composableBuilder(
    column: $table.publishedYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get isbn => $composableBuilder(
    column: $table.isbn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asin => $composableBuilder(
    column: $table.asin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get explicit => $composableBuilder(
    column: $table.explicit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get numTracks => $composableBuilder(
    column: $table.numTracks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasCover => $composableBuilder(
    column: $table.hasCover,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPalette => $composableBuilder(
    column: $table.coverPalette,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get detailUpdatedAt => $composableBuilder(
    column: $table.detailUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeenCrawl => $composableBuilder(
    column: $table.lastSeenCrawl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get removedAt => $composableBuilder(
    column: $table.removedAt,
    builder: (column) => ColumnFilters(column),
  );

  $LibraryFilterComposer get libraryId {
    final $LibraryFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.libraryId,
      referencedTable: $db.library,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LibraryFilterComposer(
            $db: $db,
            $table: $db.library,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> trackRefs(
    Expression<bool> Function($TrackFilterComposer f) f,
  ) {
    final $TrackFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.track,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TrackFilterComposer(
            $db: $db,
            $table: $db.track,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> chapterRefs(
    Expression<bool> Function($ChapterFilterComposer f) f,
  ) {
    final $ChapterFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapter,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ChapterFilterComposer(
            $db: $db,
            $table: $db.chapter,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> itemAuthorRefs(
    Expression<bool> Function($ItemAuthorFilterComposer f) f,
  ) {
    final $ItemAuthorFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemAuthor,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAuthorFilterComposer(
            $db: $db,
            $table: $db.itemAuthor,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> itemSeriesRefs(
    Expression<bool> Function($ItemSeriesFilterComposer f) f,
  ) {
    final $ItemSeriesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemSeries,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemSeriesFilterComposer(
            $db: $db,
            $table: $db.itemSeries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> itemFacetRefs(
    Expression<bool> Function($ItemFacetFilterComposer f) f,
  ) {
    final $ItemFacetFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemFacet,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFacetFilterComposer(
            $db: $db,
            $table: $db.itemFacet,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $ItemOrderingComposer extends Composer<_$AppDatabase, Item> {
  $ItemOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get pk => $composableBuilder(
    column: $table.pk,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleSort => $composableBuilder(
    column: $table.titleSort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorDisplay => $composableBuilder(
    column: $table.authorDisplay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorSort => $composableBuilder(
    column: $table.authorSort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get narratorDisplay => $composableBuilder(
    column: $table.narratorDisplay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seriesDisplay => $composableBuilder(
    column: $table.seriesDisplay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get publishedYear => $composableBuilder(
    column: $table.publishedYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get isbn => $composableBuilder(
    column: $table.isbn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asin => $composableBuilder(
    column: $table.asin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get explicit => $composableBuilder(
    column: $table.explicit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get numTracks => $composableBuilder(
    column: $table.numTracks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasCover => $composableBuilder(
    column: $table.hasCover,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPalette => $composableBuilder(
    column: $table.coverPalette,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get detailUpdatedAt => $composableBuilder(
    column: $table.detailUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeenCrawl => $composableBuilder(
    column: $table.lastSeenCrawl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get removedAt => $composableBuilder(
    column: $table.removedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $LibraryOrderingComposer get libraryId {
    final $LibraryOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.libraryId,
      referencedTable: $db.library,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LibraryOrderingComposer(
            $db: $db,
            $table: $db.library,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemAnnotationComposer extends Composer<_$AppDatabase, Item> {
  $ItemAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get pk =>
      $composableBuilder(column: $table.pk, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleSort =>
      $composableBuilder(column: $table.titleSort, builder: (column) => column);

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get authorDisplay => $composableBuilder(
    column: $table.authorDisplay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get authorSort => $composableBuilder(
    column: $table.authorSort,
    builder: (column) => column,
  );

  GeneratedColumn<String> get narratorDisplay => $composableBuilder(
    column: $table.narratorDisplay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get seriesDisplay => $composableBuilder(
    column: $table.seriesDisplay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get publisher =>
      $composableBuilder(column: $table.publisher, builder: (column) => column);

  GeneratedColumn<int> get publishedYear => $composableBuilder(
    column: $table.publishedYear,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get isbn =>
      $composableBuilder(column: $table.isbn, builder: (column) => column);

  GeneratedColumn<String> get asin =>
      $composableBuilder(column: $table.asin, builder: (column) => column);

  GeneratedColumn<bool> get explicit =>
      $composableBuilder(column: $table.explicit, builder: (column) => column);

  GeneratedColumn<double> get durationS =>
      $composableBuilder(column: $table.durationS, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get numTracks =>
      $composableBuilder(column: $table.numTracks, builder: (column) => column);

  GeneratedColumn<bool> get hasCover =>
      $composableBuilder(column: $table.hasCover, builder: (column) => column);

  GeneratedColumn<String> get coverPalette => $composableBuilder(
    column: $table.coverPalette,
    builder: (column) => column,
  );

  GeneratedColumn<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get detailUpdatedAt => $composableBuilder(
    column: $table.detailUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSeenCrawl => $composableBuilder(
    column: $table.lastSeenCrawl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get removedAt =>
      $composableBuilder(column: $table.removedAt, builder: (column) => column);

  $LibraryAnnotationComposer get libraryId {
    final $LibraryAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.libraryId,
      referencedTable: $db.library,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LibraryAnnotationComposer(
            $db: $db,
            $table: $db.library,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> trackRefs<T extends Object>(
    Expression<T> Function($TrackAnnotationComposer a) f,
  ) {
    final $TrackAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.track,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $TrackAnnotationComposer(
            $db: $db,
            $table: $db.track,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> chapterRefs<T extends Object>(
    Expression<T> Function($ChapterAnnotationComposer a) f,
  ) {
    final $ChapterAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapter,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ChapterAnnotationComposer(
            $db: $db,
            $table: $db.chapter,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> itemAuthorRefs<T extends Object>(
    Expression<T> Function($ItemAuthorAnnotationComposer a) f,
  ) {
    final $ItemAuthorAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemAuthor,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAuthorAnnotationComposer(
            $db: $db,
            $table: $db.itemAuthor,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> itemSeriesRefs<T extends Object>(
    Expression<T> Function($ItemSeriesAnnotationComposer a) f,
  ) {
    final $ItemSeriesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemSeries,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemSeriesAnnotationComposer(
            $db: $db,
            $table: $db.itemSeries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> itemFacetRefs<T extends Object>(
    Expression<T> Function($ItemFacetAnnotationComposer a) f,
  ) {
    final $ItemFacetAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemFacet,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFacetAnnotationComposer(
            $db: $db,
            $table: $db.itemFacet,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $ItemTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Item,
          ItemRow,
          $ItemFilterComposer,
          $ItemOrderingComposer,
          $ItemAnnotationComposer,
          $ItemCreateCompanionBuilder,
          $ItemUpdateCompanionBuilder,
          (ItemRow, $ItemReferences),
          ItemRow,
          PrefetchHooks Function({
            bool libraryId,
            bool trackRefs,
            bool chapterRefs,
            bool itemAuthorRefs,
            bool itemSeriesRefs,
            bool itemFacetRefs,
          })
        > {
  $ItemTableManager(_$AppDatabase db, Item table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ItemFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ItemOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ItemAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> pk = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> libraryId = const Value.absent(),
                Value<String> mediaId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> titleSort = const Value.absent(),
                Value<String?> subtitle = const Value.absent(),
                Value<String?> authorDisplay = const Value.absent(),
                Value<String?> authorSort = const Value.absent(),
                Value<String?> narratorDisplay = const Value.absent(),
                Value<String?> seriesDisplay = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<int?> publishedYear = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> isbn = const Value.absent(),
                Value<String?> asin = const Value.absent(),
                Value<bool> explicit = const Value.absent(),
                Value<double> durationS = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> numTracks = const Value.absent(),
                Value<bool> hasCover = const Value.absent(),
                Value<String?> coverPalette = const Value.absent(),
                Value<int> addedAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> detailUpdatedAt = const Value.absent(),
                Value<int> lastSeenCrawl = const Value.absent(),
                Value<int?> removedAt = const Value.absent(),
              }) => ItemCompanion(
                pk: pk,
                id: id,
                libraryId: libraryId,
                mediaId: mediaId,
                title: title,
                titleSort: titleSort,
                subtitle: subtitle,
                authorDisplay: authorDisplay,
                authorSort: authorSort,
                narratorDisplay: narratorDisplay,
                seriesDisplay: seriesDisplay,
                description: description,
                publisher: publisher,
                publishedYear: publishedYear,
                language: language,
                isbn: isbn,
                asin: asin,
                explicit: explicit,
                durationS: durationS,
                sizeBytes: sizeBytes,
                numTracks: numTracks,
                hasCover: hasCover,
                coverPalette: coverPalette,
                addedAt: addedAt,
                updatedAt: updatedAt,
                detailUpdatedAt: detailUpdatedAt,
                lastSeenCrawl: lastSeenCrawl,
                removedAt: removedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> pk = const Value.absent(),
                required String id,
                required String libraryId,
                required String mediaId,
                required String title,
                required String titleSort,
                Value<String?> subtitle = const Value.absent(),
                Value<String?> authorDisplay = const Value.absent(),
                Value<String?> authorSort = const Value.absent(),
                Value<String?> narratorDisplay = const Value.absent(),
                Value<String?> seriesDisplay = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<int?> publishedYear = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> isbn = const Value.absent(),
                Value<String?> asin = const Value.absent(),
                Value<bool> explicit = const Value.absent(),
                Value<double> durationS = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> numTracks = const Value.absent(),
                Value<bool> hasCover = const Value.absent(),
                Value<String?> coverPalette = const Value.absent(),
                required int addedAt,
                required int updatedAt,
                Value<int?> detailUpdatedAt = const Value.absent(),
                Value<int> lastSeenCrawl = const Value.absent(),
                Value<int?> removedAt = const Value.absent(),
              }) => ItemCompanion.insert(
                pk: pk,
                id: id,
                libraryId: libraryId,
                mediaId: mediaId,
                title: title,
                titleSort: titleSort,
                subtitle: subtitle,
                authorDisplay: authorDisplay,
                authorSort: authorSort,
                narratorDisplay: narratorDisplay,
                seriesDisplay: seriesDisplay,
                description: description,
                publisher: publisher,
                publishedYear: publishedYear,
                language: language,
                isbn: isbn,
                asin: asin,
                explicit: explicit,
                durationS: durationS,
                sizeBytes: sizeBytes,
                numTracks: numTracks,
                hasCover: hasCover,
                coverPalette: coverPalette,
                addedAt: addedAt,
                updatedAt: updatedAt,
                detailUpdatedAt: detailUpdatedAt,
                lastSeenCrawl: lastSeenCrawl,
                removedAt: removedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Item, ItemRow>(table),
                  $ItemReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                libraryId = false,
                trackRefs = false,
                chapterRefs = false,
                itemAuthorRefs = false,
                itemSeriesRefs = false,
                itemFacetRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (trackRefs) db.track,
                    if (chapterRefs) db.chapter,
                    if (itemAuthorRefs) db.itemAuthor,
                    if (itemSeriesRefs) db.itemSeries,
                    if (itemFacetRefs) db.itemFacet,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (libraryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.libraryId,
                            referencedTable: $ItemReferences._libraryIdTable(
                              db,
                            ),
                            referencedColumn: $ItemReferences
                                ._libraryIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (trackRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          Item,
                          TrackRow,
                          Track
                        >(
                          currentTable: table,
                          referencedTable: $ItemReferences._trackRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $ItemReferences(db, table, p0).trackRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (chapterRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          Item,
                          ChapterRow,
                          Chapter
                        >(
                          currentTable: table,
                          referencedTable: $ItemReferences._chapterRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $ItemReferences(db, table, p0).chapterRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (itemAuthorRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          Item,
                          ItemAuthorRow,
                          ItemAuthor
                        >(
                          currentTable: table,
                          referencedTable: $ItemReferences._itemAuthorRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $ItemReferences(db, table, p0).itemAuthorRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (itemSeriesRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          Item,
                          ItemSeriesRow,
                          ItemSeries
                        >(
                          currentTable: table,
                          referencedTable: $ItemReferences._itemSeriesRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $ItemReferences(db, table, p0).itemSeriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (itemFacetRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          Item,
                          ItemFacetRow,
                          ItemFacet
                        >(
                          currentTable: table,
                          referencedTable: $ItemReferences._itemFacetRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $ItemReferences(db, table, p0).itemFacetRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $ItemProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Item,
      ItemRow,
      $ItemFilterComposer,
      $ItemOrderingComposer,
      $ItemAnnotationComposer,
      $ItemCreateCompanionBuilder,
      $ItemUpdateCompanionBuilder,
      (ItemRow, $ItemReferences),
      ItemRow,
      PrefetchHooks Function({
        bool libraryId,
        bool trackRefs,
        bool chapterRefs,
        bool itemAuthorRefs,
        bool itemSeriesRefs,
        bool itemFacetRefs,
      })
    >;
typedef $TrackCreateCompanionBuilder = TrackCompanion Function({
  required String itemId,
  required int trackIndex,
  required String ino,
  required String filename,
  Value<String?> mimeType,
  Value<String?> codec,
  required double startOffsetS,
  required double durationS,
  Value<int?> sizeBytes,
});
typedef $TrackUpdateCompanionBuilder = TrackCompanion Function({
  Value<String> itemId,
  Value<int> trackIndex,
  Value<String> ino,
  Value<String> filename,
  Value<String?> mimeType,
  Value<String?> codec,
  Value<double> startOffsetS,
  Value<double> durationS,
  Value<int?> sizeBytes,
});

final class $TrackReferences
    extends BaseReferences<_$AppDatabase, Track, TrackRow> {
  $TrackReferences(super.$_db, super.$_table, super.$_typedResult);

  static Item _itemIdTable(_$AppDatabase db) =>
      db.item.createAlias('track__item_id__item__id');

  $ItemProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $ItemTableManager(
      $_db,
      $_db.item,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $TrackFilterComposer extends Composer<_$AppDatabase, Track> {
  $TrackFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ino => $composableBuilder(
    column: $table.ino,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filename => $composableBuilder(
    column: $table.filename,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get startOffsetS => $composableBuilder(
    column: $table.startOffsetS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  $ItemFilterComposer get itemId {
    final $ItemFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFilterComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TrackOrderingComposer extends Composer<_$AppDatabase, Track> {
  $TrackOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ino => $composableBuilder(
    column: $table.ino,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filename => $composableBuilder(
    column: $table.filename,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get startOffsetS => $composableBuilder(
    column: $table.startOffsetS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  $ItemOrderingComposer get itemId {
    final $ItemOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemOrderingComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TrackAnnotationComposer extends Composer<_$AppDatabase, Track> {
  $TrackAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ino =>
      $composableBuilder(column: $table.ino, builder: (column) => column);

  GeneratedColumn<String> get filename =>
      $composableBuilder(column: $table.filename, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<String> get codec =>
      $composableBuilder(column: $table.codec, builder: (column) => column);

  GeneratedColumn<double> get startOffsetS => $composableBuilder(
    column: $table.startOffsetS,
    builder: (column) => column,
  );

  GeneratedColumn<double> get durationS =>
      $composableBuilder(column: $table.durationS, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  $ItemAnnotationComposer get itemId {
    final $ItemAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAnnotationComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $TrackTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Track,
          TrackRow,
          $TrackFilterComposer,
          $TrackOrderingComposer,
          $TrackAnnotationComposer,
          $TrackCreateCompanionBuilder,
          $TrackUpdateCompanionBuilder,
          (TrackRow, $TrackReferences),
          TrackRow,
          PrefetchHooks Function({bool itemId})
        > {
  $TrackTableManager(_$AppDatabase db, Track table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TrackFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TrackOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TrackAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<int> trackIndex = const Value.absent(),
                Value<String> ino = const Value.absent(),
                Value<String> filename = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<String?> codec = const Value.absent(),
                Value<double> startOffsetS = const Value.absent(),
                Value<double> durationS = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
              }) => TrackCompanion(
                itemId: itemId,
                trackIndex: trackIndex,
                ino: ino,
                filename: filename,
                mimeType: mimeType,
                codec: codec,
                startOffsetS: startOffsetS,
                durationS: durationS,
                sizeBytes: sizeBytes,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required int trackIndex,
                required String ino,
                required String filename,
                Value<String?> mimeType = const Value.absent(),
                Value<String?> codec = const Value.absent(),
                required double startOffsetS,
                required double durationS,
                Value<int?> sizeBytes = const Value.absent(),
              }) => TrackCompanion.insert(
                itemId: itemId,
                trackIndex: trackIndex,
                ino: ino,
                filename: filename,
                mimeType: mimeType,
                codec: codec,
                startOffsetS: startOffsetS,
                durationS: durationS,
                sizeBytes: sizeBytes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Track, TrackRow>(table),
                  $TrackReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $TrackReferences._itemIdTable(db),
                        referencedColumn: $TrackReferences._itemIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $TrackProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Track,
      TrackRow,
      $TrackFilterComposer,
      $TrackOrderingComposer,
      $TrackAnnotationComposer,
      $TrackCreateCompanionBuilder,
      $TrackUpdateCompanionBuilder,
      (TrackRow, $TrackReferences),
      TrackRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $ChapterCreateCompanionBuilder = ChapterCompanion Function({
  required String itemId,
  required int chapterIndex,
  required String title,
  required double startS,
  required double endS,
});
typedef $ChapterUpdateCompanionBuilder = ChapterCompanion Function({
  Value<String> itemId,
  Value<int> chapterIndex,
  Value<String> title,
  Value<double> startS,
  Value<double> endS,
});

final class $ChapterReferences
    extends BaseReferences<_$AppDatabase, Chapter, ChapterRow> {
  $ChapterReferences(super.$_db, super.$_table, super.$_typedResult);

  static Item _itemIdTable(_$AppDatabase db) =>
      db.item.createAlias('chapter__item_id__item__id');

  $ItemProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $ItemTableManager(
      $_db,
      $_db.item,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $ChapterFilterComposer extends Composer<_$AppDatabase, Chapter> {
  $ChapterFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get chapterIndex => $composableBuilder(
    column: $table.chapterIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get startS => $composableBuilder(
    column: $table.startS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get endS => $composableBuilder(
    column: $table.endS,
    builder: (column) => ColumnFilters(column),
  );

  $ItemFilterComposer get itemId {
    final $ItemFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFilterComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ChapterOrderingComposer extends Composer<_$AppDatabase, Chapter> {
  $ChapterOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get chapterIndex => $composableBuilder(
    column: $table.chapterIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get startS => $composableBuilder(
    column: $table.startS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get endS => $composableBuilder(
    column: $table.endS,
    builder: (column) => ColumnOrderings(column),
  );

  $ItemOrderingComposer get itemId {
    final $ItemOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemOrderingComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ChapterAnnotationComposer extends Composer<_$AppDatabase, Chapter> {
  $ChapterAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get chapterIndex => $composableBuilder(
    column: $table.chapterIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<double> get startS =>
      $composableBuilder(column: $table.startS, builder: (column) => column);

  GeneratedColumn<double> get endS =>
      $composableBuilder(column: $table.endS, builder: (column) => column);

  $ItemAnnotationComposer get itemId {
    final $ItemAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAnnotationComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ChapterTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Chapter,
          ChapterRow,
          $ChapterFilterComposer,
          $ChapterOrderingComposer,
          $ChapterAnnotationComposer,
          $ChapterCreateCompanionBuilder,
          $ChapterUpdateCompanionBuilder,
          (ChapterRow, $ChapterReferences),
          ChapterRow,
          PrefetchHooks Function({bool itemId})
        > {
  $ChapterTableManager(_$AppDatabase db, Chapter table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ChapterFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ChapterOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ChapterAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<int> chapterIndex = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<double> startS = const Value.absent(),
                Value<double> endS = const Value.absent(),
              }) => ChapterCompanion(
                itemId: itemId,
                chapterIndex: chapterIndex,
                title: title,
                startS: startS,
                endS: endS,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required int chapterIndex,
                required String title,
                required double startS,
                required double endS,
              }) => ChapterCompanion.insert(
                itemId: itemId,
                chapterIndex: chapterIndex,
                title: title,
                startS: startS,
                endS: endS,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Chapter, ChapterRow>(table),
                  $ChapterReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $ChapterReferences._itemIdTable(db),
                        referencedColumn: $ChapterReferences
                            ._itemIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $ChapterProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Chapter,
      ChapterRow,
      $ChapterFilterComposer,
      $ChapterOrderingComposer,
      $ChapterAnnotationComposer,
      $ChapterCreateCompanionBuilder,
      $ChapterUpdateCompanionBuilder,
      (ChapterRow, $ChapterReferences),
      ChapterRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $AuthorCreateCompanionBuilder = AuthorCompanion Function({
  required String id,
  required String name,
  Value<int> rowid,
});
typedef $AuthorUpdateCompanionBuilder = AuthorCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> rowid,
});

final class $AuthorReferences
    extends BaseReferences<_$AppDatabase, Author, AuthorRow> {
  $AuthorReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<ItemAuthor, List<ItemAuthorRow>>
  _itemAuthorRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.itemAuthor,
    aliasName: 'author__id__item_author__author_id',
  );

  $ItemAuthorProcessedTableManager get itemAuthorRefs {
    final manager = $ItemAuthorTableManager(
      $_db,
      $_db.itemAuthor,
    ).filter((f) => f.authorId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemAuthorRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $AuthorFilterComposer extends Composer<_$AppDatabase, Author> {
  $AuthorFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> itemAuthorRefs(
    Expression<bool> Function($ItemAuthorFilterComposer f) f,
  ) {
    final $ItemAuthorFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemAuthor,
      getReferencedColumn: (t) => t.authorId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAuthorFilterComposer(
            $db: $db,
            $table: $db.itemAuthor,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $AuthorOrderingComposer extends Composer<_$AppDatabase, Author> {
  $AuthorOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AuthorAnnotationComposer extends Composer<_$AppDatabase, Author> {
  $AuthorAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  Expression<T> itemAuthorRefs<T extends Object>(
    Expression<T> Function($ItemAuthorAnnotationComposer a) f,
  ) {
    final $ItemAuthorAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemAuthor,
      getReferencedColumn: (t) => t.authorId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAuthorAnnotationComposer(
            $db: $db,
            $table: $db.itemAuthor,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $AuthorTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Author,
          AuthorRow,
          $AuthorFilterComposer,
          $AuthorOrderingComposer,
          $AuthorAnnotationComposer,
          $AuthorCreateCompanionBuilder,
          $AuthorUpdateCompanionBuilder,
          (AuthorRow, $AuthorReferences),
          AuthorRow,
          PrefetchHooks Function({bool itemAuthorRefs})
        > {
  $AuthorTableManager(_$AppDatabase db, Author table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AuthorFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AuthorOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AuthorAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AuthorCompanion(id: id, name: name, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<int> rowid = const Value.absent(),
          }) => AuthorCompanion.insert(id: id, name: name, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Author, AuthorRow>(table),
                  $AuthorReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemAuthorRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (itemAuthorRefs) db.itemAuthor],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (itemAuthorRefs)
                    await $_getPrefetchedDataByColumns<
                      AuthorRow,
                      Author,
                      ItemAuthorRow,
                      ItemAuthor
                    >(
                      currentTable: table,
                      referencedTable: $AuthorReferences._itemAuthorRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $AuthorReferences(db, table, p0).itemAuthorRefs,
                      currentColumn: 'id',
                      referencedColumn: 'author_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $AuthorProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Author,
      AuthorRow,
      $AuthorFilterComposer,
      $AuthorOrderingComposer,
      $AuthorAnnotationComposer,
      $AuthorCreateCompanionBuilder,
      $AuthorUpdateCompanionBuilder,
      (AuthorRow, $AuthorReferences),
      AuthorRow,
      PrefetchHooks Function({bool itemAuthorRefs})
    >;
typedef $ItemAuthorCreateCompanionBuilder = ItemAuthorCompanion Function({
  required String itemId,
  required String authorId,
  required int position,
});
typedef $ItemAuthorUpdateCompanionBuilder = ItemAuthorCompanion Function({
  Value<String> itemId,
  Value<String> authorId,
  Value<int> position,
});

final class $ItemAuthorReferences
    extends BaseReferences<_$AppDatabase, ItemAuthor, ItemAuthorRow> {
  $ItemAuthorReferences(super.$_db, super.$_table, super.$_typedResult);

  static Item _itemIdTable(_$AppDatabase db) =>
      db.item.createAlias('item_author__item_id__item__id');

  $ItemProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $ItemTableManager(
      $_db,
      $_db.item,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static Author _authorIdTable(_$AppDatabase db) =>
      db.author.createAlias('item_author__author_id__author__id');

  $AuthorProcessedTableManager get authorId {
    final $_column = $_itemColumn<String>('author_id')!;

    final manager = $AuthorTableManager(
      $_db,
      $_db.author,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_authorIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $ItemAuthorFilterComposer extends Composer<_$AppDatabase, ItemAuthor> {
  $ItemAuthorFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $ItemFilterComposer get itemId {
    final $ItemFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFilterComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $AuthorFilterComposer get authorId {
    final $AuthorFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.authorId,
      referencedTable: $db.author,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AuthorFilterComposer(
            $db: $db,
            $table: $db.author,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemAuthorOrderingComposer extends Composer<_$AppDatabase, ItemAuthor> {
  $ItemAuthorOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $ItemOrderingComposer get itemId {
    final $ItemOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemOrderingComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $AuthorOrderingComposer get authorId {
    final $AuthorOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.authorId,
      referencedTable: $db.author,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AuthorOrderingComposer(
            $db: $db,
            $table: $db.author,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemAuthorAnnotationComposer
    extends Composer<_$AppDatabase, ItemAuthor> {
  $ItemAuthorAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $ItemAnnotationComposer get itemId {
    final $ItemAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAnnotationComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $AuthorAnnotationComposer get authorId {
    final $AuthorAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.authorId,
      referencedTable: $db.author,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AuthorAnnotationComposer(
            $db: $db,
            $table: $db.author,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemAuthorTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ItemAuthor,
          ItemAuthorRow,
          $ItemAuthorFilterComposer,
          $ItemAuthorOrderingComposer,
          $ItemAuthorAnnotationComposer,
          $ItemAuthorCreateCompanionBuilder,
          $ItemAuthorUpdateCompanionBuilder,
          (ItemAuthorRow, $ItemAuthorReferences),
          ItemAuthorRow,
          PrefetchHooks Function({bool itemId, bool authorId})
        > {
  $ItemAuthorTableManager(_$AppDatabase db, ItemAuthor table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ItemAuthorFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ItemAuthorOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ItemAuthorAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String> authorId = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => ItemAuthorCompanion(
                itemId: itemId,
                authorId: authorId,
                position: position,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required String authorId,
                required int position,
              }) => ItemAuthorCompanion.insert(
                itemId: itemId,
                authorId: authorId,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ItemAuthor, ItemAuthorRow>(table),
                  $ItemAuthorReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false, authorId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $ItemAuthorReferences._itemIdTable(db),
                        referencedColumn: $ItemAuthorReferences
                            ._itemIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (authorId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.authorId,
                        referencedTable: $ItemAuthorReferences._authorIdTable(
                          db,
                        ),
                        referencedColumn: $ItemAuthorReferences
                            ._authorIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $ItemAuthorProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ItemAuthor,
      ItemAuthorRow,
      $ItemAuthorFilterComposer,
      $ItemAuthorOrderingComposer,
      $ItemAuthorAnnotationComposer,
      $ItemAuthorCreateCompanionBuilder,
      $ItemAuthorUpdateCompanionBuilder,
      (ItemAuthorRow, $ItemAuthorReferences),
      ItemAuthorRow,
      PrefetchHooks Function({bool itemId, bool authorId})
    >;
typedef $SeriesCreateCompanionBuilder = SeriesCompanion Function({
  required String id,
  required String name,
  Value<int> rowid,
});
typedef $SeriesUpdateCompanionBuilder = SeriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> rowid,
});

final class $SeriesReferences
    extends BaseReferences<_$AppDatabase, Series, SeriesRow> {
  $SeriesReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<ItemSeries, List<ItemSeriesRow>>
  _itemSeriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.itemSeries,
    aliasName: 'series__id__item_series__series_id',
  );

  $ItemSeriesProcessedTableManager get itemSeriesRefs {
    final manager = $ItemSeriesTableManager(
      $_db,
      $_db.itemSeries,
    ).filter((f) => f.seriesId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemSeriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $SeriesFilterComposer extends Composer<_$AppDatabase, Series> {
  $SeriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> itemSeriesRefs(
    Expression<bool> Function($ItemSeriesFilterComposer f) f,
  ) {
    final $ItemSeriesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemSeries,
      getReferencedColumn: (t) => t.seriesId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemSeriesFilterComposer(
            $db: $db,
            $table: $db.itemSeries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $SeriesOrderingComposer extends Composer<_$AppDatabase, Series> {
  $SeriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SeriesAnnotationComposer extends Composer<_$AppDatabase, Series> {
  $SeriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  Expression<T> itemSeriesRefs<T extends Object>(
    Expression<T> Function($ItemSeriesAnnotationComposer a) f,
  ) {
    final $ItemSeriesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemSeries,
      getReferencedColumn: (t) => t.seriesId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemSeriesAnnotationComposer(
            $db: $db,
            $table: $db.itemSeries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $SeriesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Series,
          SeriesRow,
          $SeriesFilterComposer,
          $SeriesOrderingComposer,
          $SeriesAnnotationComposer,
          $SeriesCreateCompanionBuilder,
          $SeriesUpdateCompanionBuilder,
          (SeriesRow, $SeriesReferences),
          SeriesRow,
          PrefetchHooks Function({bool itemSeriesRefs})
        > {
  $SeriesTableManager(_$AppDatabase db, Series table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SeriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SeriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SeriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SeriesCompanion(id: id, name: name, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<int> rowid = const Value.absent(),
          }) => SeriesCompanion.insert(id: id, name: name, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Series, SeriesRow>(table),
                  $SeriesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemSeriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (itemSeriesRefs) db.itemSeries],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (itemSeriesRefs)
                    await $_getPrefetchedDataByColumns<
                      SeriesRow,
                      Series,
                      ItemSeriesRow,
                      ItemSeries
                    >(
                      currentTable: table,
                      referencedTable: $SeriesReferences._itemSeriesRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $SeriesReferences(db, table, p0).itemSeriesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'series_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $SeriesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Series,
      SeriesRow,
      $SeriesFilterComposer,
      $SeriesOrderingComposer,
      $SeriesAnnotationComposer,
      $SeriesCreateCompanionBuilder,
      $SeriesUpdateCompanionBuilder,
      (SeriesRow, $SeriesReferences),
      SeriesRow,
      PrefetchHooks Function({bool itemSeriesRefs})
    >;
typedef $ItemSeriesCreateCompanionBuilder = ItemSeriesCompanion Function({
  required String itemId,
  required String seriesId,
  Value<String?> sequence,
  Value<double?> sequenceSort,
});
typedef $ItemSeriesUpdateCompanionBuilder = ItemSeriesCompanion Function({
  Value<String> itemId,
  Value<String> seriesId,
  Value<String?> sequence,
  Value<double?> sequenceSort,
});

final class $ItemSeriesReferences
    extends BaseReferences<_$AppDatabase, ItemSeries, ItemSeriesRow> {
  $ItemSeriesReferences(super.$_db, super.$_table, super.$_typedResult);

  static Item _itemIdTable(_$AppDatabase db) =>
      db.item.createAlias('item_series__item_id__item__id');

  $ItemProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $ItemTableManager(
      $_db,
      $_db.item,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static Series _seriesIdTable(_$AppDatabase db) =>
      db.series.createAlias('item_series__series_id__series__id');

  $SeriesProcessedTableManager get seriesId {
    final $_column = $_itemColumn<String>('series_id')!;

    final manager = $SeriesTableManager(
      $_db,
      $_db.series,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_seriesIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $ItemSeriesFilterComposer extends Composer<_$AppDatabase, ItemSeries> {
  $ItemSeriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sequenceSort => $composableBuilder(
    column: $table.sequenceSort,
    builder: (column) => ColumnFilters(column),
  );

  $ItemFilterComposer get itemId {
    final $ItemFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFilterComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $SeriesFilterComposer get seriesId {
    final $SeriesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.seriesId,
      referencedTable: $db.series,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SeriesFilterComposer(
            $db: $db,
            $table: $db.series,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemSeriesOrderingComposer extends Composer<_$AppDatabase, ItemSeries> {
  $ItemSeriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sequenceSort => $composableBuilder(
    column: $table.sequenceSort,
    builder: (column) => ColumnOrderings(column),
  );

  $ItemOrderingComposer get itemId {
    final $ItemOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemOrderingComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $SeriesOrderingComposer get seriesId {
    final $SeriesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.seriesId,
      referencedTable: $db.series,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SeriesOrderingComposer(
            $db: $db,
            $table: $db.series,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemSeriesAnnotationComposer
    extends Composer<_$AppDatabase, ItemSeries> {
  $ItemSeriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<double> get sequenceSort => $composableBuilder(
    column: $table.sequenceSort,
    builder: (column) => column,
  );

  $ItemAnnotationComposer get itemId {
    final $ItemAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAnnotationComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $SeriesAnnotationComposer get seriesId {
    final $SeriesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.seriesId,
      referencedTable: $db.series,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SeriesAnnotationComposer(
            $db: $db,
            $table: $db.series,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemSeriesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ItemSeries,
          ItemSeriesRow,
          $ItemSeriesFilterComposer,
          $ItemSeriesOrderingComposer,
          $ItemSeriesAnnotationComposer,
          $ItemSeriesCreateCompanionBuilder,
          $ItemSeriesUpdateCompanionBuilder,
          (ItemSeriesRow, $ItemSeriesReferences),
          ItemSeriesRow,
          PrefetchHooks Function({bool itemId, bool seriesId})
        > {
  $ItemSeriesTableManager(_$AppDatabase db, ItemSeries table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ItemSeriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ItemSeriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ItemSeriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String> seriesId = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<double?> sequenceSort = const Value.absent(),
              }) => ItemSeriesCompanion(
                itemId: itemId,
                seriesId: seriesId,
                sequence: sequence,
                sequenceSort: sequenceSort,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required String seriesId,
                Value<String?> sequence = const Value.absent(),
                Value<double?> sequenceSort = const Value.absent(),
              }) => ItemSeriesCompanion.insert(
                itemId: itemId,
                seriesId: seriesId,
                sequence: sequence,
                sequenceSort: sequenceSort,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ItemSeries, ItemSeriesRow>(table),
                  $ItemSeriesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false, seriesId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $ItemSeriesReferences._itemIdTable(db),
                        referencedColumn: $ItemSeriesReferences
                            ._itemIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (seriesId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.seriesId,
                        referencedTable: $ItemSeriesReferences._seriesIdTable(
                          db,
                        ),
                        referencedColumn: $ItemSeriesReferences
                            ._seriesIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $ItemSeriesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ItemSeries,
      ItemSeriesRow,
      $ItemSeriesFilterComposer,
      $ItemSeriesOrderingComposer,
      $ItemSeriesAnnotationComposer,
      $ItemSeriesCreateCompanionBuilder,
      $ItemSeriesUpdateCompanionBuilder,
      (ItemSeriesRow, $ItemSeriesReferences),
      ItemSeriesRow,
      PrefetchHooks Function({bool itemId, bool seriesId})
    >;
typedef $ItemFacetCreateCompanionBuilder = ItemFacetCompanion Function({
  required String itemId,
  required String kind,
  required String value,
});
typedef $ItemFacetUpdateCompanionBuilder = ItemFacetCompanion Function({
  Value<String> itemId,
  Value<String> kind,
  Value<String> value,
});

final class $ItemFacetReferences
    extends BaseReferences<_$AppDatabase, ItemFacet, ItemFacetRow> {
  $ItemFacetReferences(super.$_db, super.$_table, super.$_typedResult);

  static Item _itemIdTable(_$AppDatabase db) =>
      db.item.createAlias('item_facet__item_id__item__id');

  $ItemProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $ItemTableManager(
      $_db,
      $_db.item,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $ItemFacetFilterComposer extends Composer<_$AppDatabase, ItemFacet> {
  $ItemFacetFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  $ItemFilterComposer get itemId {
    final $ItemFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemFilterComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemFacetOrderingComposer extends Composer<_$AppDatabase, ItemFacet> {
  $ItemFacetOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  $ItemOrderingComposer get itemId {
    final $ItemOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemOrderingComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemFacetAnnotationComposer extends Composer<_$AppDatabase, ItemFacet> {
  $ItemFacetAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  $ItemAnnotationComposer get itemId {
    final $ItemAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.item,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ItemAnnotationComposer(
            $db: $db,
            $table: $db.item,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ItemFacetTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ItemFacet,
          ItemFacetRow,
          $ItemFacetFilterComposer,
          $ItemFacetOrderingComposer,
          $ItemFacetAnnotationComposer,
          $ItemFacetCreateCompanionBuilder,
          $ItemFacetUpdateCompanionBuilder,
          (ItemFacetRow, $ItemFacetReferences),
          ItemFacetRow,
          PrefetchHooks Function({bool itemId})
        > {
  $ItemFacetTableManager(_$AppDatabase db, ItemFacet table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ItemFacetFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ItemFacetOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ItemFacetAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> itemId = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> value = const Value.absent(),
          }) => ItemFacetCompanion(itemId: itemId, kind: kind, value: value),
          createCompanionCallback:
              ({
                required String itemId,
                required String kind,
                required String value,
              }) => ItemFacetCompanion.insert(
                itemId: itemId,
                kind: kind,
                value: value,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ItemFacet, ItemFacetRow>(table),
                  $ItemFacetReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $ItemFacetReferences._itemIdTable(db),
                        referencedColumn: $ItemFacetReferences
                            ._itemIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $ItemFacetProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ItemFacet,
      ItemFacetRow,
      $ItemFacetFilterComposer,
      $ItemFacetOrderingComposer,
      $ItemFacetAnnotationComposer,
      $ItemFacetCreateCompanionBuilder,
      $ItemFacetUpdateCompanionBuilder,
      (ItemFacetRow, $ItemFacetReferences),
      ItemFacetRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $ItemFtsCreateCompanionBuilder = ItemFtsCompanion Function({
  required String title,
  required String subtitle,
  required String authors,
  required String narrators,
  required String series,
  required String genres,
  Value<int> rowid,
});
typedef $ItemFtsUpdateCompanionBuilder = ItemFtsCompanion Function({
  Value<String> title,
  Value<String> subtitle,
  Value<String> authors,
  Value<String> narrators,
  Value<String> series,
  Value<String> genres,
  Value<int> rowid,
});

class $ItemFtsFilterComposer extends Composer<_$AppDatabase, ItemFts> {
  $ItemFtsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get narrators => $composableBuilder(
    column: $table.narrators,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnFilters(column),
  );
}

class $ItemFtsOrderingComposer extends Composer<_$AppDatabase, ItemFts> {
  $ItemFtsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get narrators => $composableBuilder(
    column: $table.narrators,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ItemFtsAnnotationComposer extends Composer<_$AppDatabase, ItemFts> {
  $ItemFtsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get authors =>
      $composableBuilder(column: $table.authors, builder: (column) => column);

  GeneratedColumn<String> get narrators =>
      $composableBuilder(column: $table.narrators, builder: (column) => column);

  GeneratedColumn<String> get series =>
      $composableBuilder(column: $table.series, builder: (column) => column);

  GeneratedColumn<String> get genres =>
      $composableBuilder(column: $table.genres, builder: (column) => column);
}

class $ItemFtsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ItemFts,
          ItemFt,
          $ItemFtsFilterComposer,
          $ItemFtsOrderingComposer,
          $ItemFtsAnnotationComposer,
          $ItemFtsCreateCompanionBuilder,
          $ItemFtsUpdateCompanionBuilder,
          (ItemFt, BaseReferences<_$AppDatabase, ItemFts, ItemFt>),
          ItemFt,
          PrefetchHooks Function()
        > {
  $ItemFtsTableManager(_$AppDatabase db, ItemFts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ItemFtsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ItemFtsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ItemFtsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> title = const Value.absent(),
                Value<String> subtitle = const Value.absent(),
                Value<String> authors = const Value.absent(),
                Value<String> narrators = const Value.absent(),
                Value<String> series = const Value.absent(),
                Value<String> genres = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItemFtsCompanion(
                title: title,
                subtitle: subtitle,
                authors: authors,
                narrators: narrators,
                series: series,
                genres: genres,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String title,
                required String subtitle,
                required String authors,
                required String narrators,
                required String series,
                required String genres,
                Value<int> rowid = const Value.absent(),
              }) => ItemFtsCompanion.insert(
                title: title,
                subtitle: subtitle,
                authors: authors,
                narrators: narrators,
                series: series,
                genres: genres,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ItemFts, ItemFt>(table),
                  BaseReferences<_$AppDatabase, ItemFts, ItemFt>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ItemFtsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ItemFts,
      ItemFt,
      $ItemFtsFilterComposer,
      $ItemFtsOrderingComposer,
      $ItemFtsAnnotationComposer,
      $ItemFtsCreateCompanionBuilder,
      $ItemFtsUpdateCompanionBuilder,
      (ItemFt, BaseReferences<_$AppDatabase, ItemFts, ItemFt>),
      ItemFt,
      PrefetchHooks Function()
    >;
typedef $ShelfCreateCompanionBuilder = ShelfCompanion Function({
  required String id,
  required String kind,
  required String libraryId,
  required String name,
  Value<String?> description,
  Value<int?> updatedAt,
  Value<int> rowid,
});
typedef $ShelfUpdateCompanionBuilder = ShelfCompanion Function({
  Value<String> id,
  Value<String> kind,
  Value<String> libraryId,
  Value<String> name,
  Value<String?> description,
  Value<int?> updatedAt,
  Value<int> rowid,
});

final class $ShelfReferences
    extends BaseReferences<_$AppDatabase, Shelf, ShelfRow> {
  $ShelfReferences(super.$_db, super.$_table, super.$_typedResult);

  static Library _libraryIdTable(_$AppDatabase db) =>
      db.library.createAlias('shelf__library_id__library__id');

  $LibraryProcessedTableManager get libraryId {
    final $_column = $_itemColumn<String>('library_id')!;

    final manager = $LibraryTableManager(
      $_db,
      $_db.library,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_libraryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<ShelfItem, List<ShelfItemRow>> _shelfItemRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.shelfItem,
    aliasName: 'shelf__id__shelf_item__shelf_id',
  );

  $ShelfItemProcessedTableManager get shelfItemRefs {
    final manager = $ShelfItemTableManager(
      $_db,
      $_db.shelfItem,
    ).filter((f) => f.shelfId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_shelfItemRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $ShelfFilterComposer extends Composer<_$AppDatabase, Shelf> {
  $ShelfFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $LibraryFilterComposer get libraryId {
    final $LibraryFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.libraryId,
      referencedTable: $db.library,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LibraryFilterComposer(
            $db: $db,
            $table: $db.library,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> shelfItemRefs(
    Expression<bool> Function($ShelfItemFilterComposer f) f,
  ) {
    final $ShelfItemFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shelfItem,
      getReferencedColumn: (t) => t.shelfId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ShelfItemFilterComposer(
            $db: $db,
            $table: $db.shelfItem,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $ShelfOrderingComposer extends Composer<_$AppDatabase, Shelf> {
  $ShelfOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $LibraryOrderingComposer get libraryId {
    final $LibraryOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.libraryId,
      referencedTable: $db.library,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LibraryOrderingComposer(
            $db: $db,
            $table: $db.library,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ShelfAnnotationComposer extends Composer<_$AppDatabase, Shelf> {
  $ShelfAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $LibraryAnnotationComposer get libraryId {
    final $LibraryAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.libraryId,
      referencedTable: $db.library,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LibraryAnnotationComposer(
            $db: $db,
            $table: $db.library,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> shelfItemRefs<T extends Object>(
    Expression<T> Function($ShelfItemAnnotationComposer a) f,
  ) {
    final $ShelfItemAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shelfItem,
      getReferencedColumn: (t) => t.shelfId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ShelfItemAnnotationComposer(
            $db: $db,
            $table: $db.shelfItem,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $ShelfTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Shelf,
          ShelfRow,
          $ShelfFilterComposer,
          $ShelfOrderingComposer,
          $ShelfAnnotationComposer,
          $ShelfCreateCompanionBuilder,
          $ShelfUpdateCompanionBuilder,
          (ShelfRow, $ShelfReferences),
          ShelfRow,
          PrefetchHooks Function({bool libraryId, bool shelfItemRefs})
        > {
  $ShelfTableManager(_$AppDatabase db, Shelf table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ShelfFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ShelfOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ShelfAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> libraryId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShelfCompanion(
                id: id,
                kind: kind,
                libraryId: libraryId,
                name: name,
                description: description,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String libraryId,
                required String name,
                Value<String?> description = const Value.absent(),
                Value<int?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShelfCompanion.insert(
                id: id,
                kind: kind,
                libraryId: libraryId,
                name: name,
                description: description,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Shelf, ShelfRow>(table),
                  $ShelfReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({libraryId = false, shelfItemRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (shelfItemRefs) db.shelfItem],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (libraryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.libraryId,
                        referencedTable: $ShelfReferences._libraryIdTable(db),
                        referencedColumn: $ShelfReferences
                            ._libraryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (shelfItemRefs)
                    await $_getPrefetchedDataByColumns<
                      ShelfRow,
                      Shelf,
                      ShelfItemRow,
                      ShelfItem
                    >(
                      currentTable: table,
                      referencedTable: $ShelfReferences._shelfItemRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $ShelfReferences(db, table, p0).shelfItemRefs,
                      currentColumn: 'id',
                      referencedColumn: 'shelf_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $ShelfProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Shelf,
      ShelfRow,
      $ShelfFilterComposer,
      $ShelfOrderingComposer,
      $ShelfAnnotationComposer,
      $ShelfCreateCompanionBuilder,
      $ShelfUpdateCompanionBuilder,
      (ShelfRow, $ShelfReferences),
      ShelfRow,
      PrefetchHooks Function({bool libraryId, bool shelfItemRefs})
    >;
typedef $ShelfItemCreateCompanionBuilder = ShelfItemCompanion Function({
  required String shelfId,
  required String itemId,
  required int position,
});
typedef $ShelfItemUpdateCompanionBuilder = ShelfItemCompanion Function({
  Value<String> shelfId,
  Value<String> itemId,
  Value<int> position,
});

final class $ShelfItemReferences
    extends BaseReferences<_$AppDatabase, ShelfItem, ShelfItemRow> {
  $ShelfItemReferences(super.$_db, super.$_table, super.$_typedResult);

  static Shelf _shelfIdTable(_$AppDatabase db) =>
      db.shelf.createAlias('shelf_item__shelf_id__shelf__id');

  $ShelfProcessedTableManager get shelfId {
    final $_column = $_itemColumn<String>('shelf_id')!;

    final manager = $ShelfTableManager(
      $_db,
      $_db.shelf,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shelfIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $ShelfItemFilterComposer extends Composer<_$AppDatabase, ShelfItem> {
  $ShelfItemFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $ShelfFilterComposer get shelfId {
    final $ShelfFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shelfId,
      referencedTable: $db.shelf,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ShelfFilterComposer(
            $db: $db,
            $table: $db.shelf,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ShelfItemOrderingComposer extends Composer<_$AppDatabase, ShelfItem> {
  $ShelfItemOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $ShelfOrderingComposer get shelfId {
    final $ShelfOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shelfId,
      referencedTable: $db.shelf,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ShelfOrderingComposer(
            $db: $db,
            $table: $db.shelf,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ShelfItemAnnotationComposer extends Composer<_$AppDatabase, ShelfItem> {
  $ShelfItemAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $ShelfAnnotationComposer get shelfId {
    final $ShelfAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shelfId,
      referencedTable: $db.shelf,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ShelfAnnotationComposer(
            $db: $db,
            $table: $db.shelf,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ShelfItemTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ShelfItem,
          ShelfItemRow,
          $ShelfItemFilterComposer,
          $ShelfItemOrderingComposer,
          $ShelfItemAnnotationComposer,
          $ShelfItemCreateCompanionBuilder,
          $ShelfItemUpdateCompanionBuilder,
          (ShelfItemRow, $ShelfItemReferences),
          ShelfItemRow,
          PrefetchHooks Function({bool shelfId})
        > {
  $ShelfItemTableManager(_$AppDatabase db, ShelfItem table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ShelfItemFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ShelfItemOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ShelfItemAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> shelfId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => ShelfItemCompanion(
                shelfId: shelfId,
                itemId: itemId,
                position: position,
              ),
          createCompanionCallback:
              ({
                required String shelfId,
                required String itemId,
                required int position,
              }) => ShelfItemCompanion.insert(
                shelfId: shelfId,
                itemId: itemId,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ShelfItem, ShelfItemRow>(table),
                  $ShelfItemReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({shelfId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (shelfId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.shelfId,
                        referencedTable: $ShelfItemReferences._shelfIdTable(db),
                        referencedColumn: $ShelfItemReferences
                            ._shelfIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $ShelfItemProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ShelfItem,
      ShelfItemRow,
      $ShelfItemFilterComposer,
      $ShelfItemOrderingComposer,
      $ShelfItemAnnotationComposer,
      $ShelfItemCreateCompanionBuilder,
      $ShelfItemUpdateCompanionBuilder,
      (ShelfItemRow, $ShelfItemReferences),
      ShelfItemRow,
      PrefetchHooks Function({bool shelfId})
    >;
typedef $ProgressCreateCompanionBuilder = ProgressCompanion Function({
  required String itemId,
  Value<String?> serverId,
  Value<double> positionS,
  Value<double> durationS,
  Value<bool> isFinished,
  Value<int?> startedAt,
  Value<int?> finishedAt,
  Value<bool> hidden,
  required int updatedAt,
  Value<bool> dirty,
  Value<double?> basePositionS,
  Value<bool?> baseIsFinished,
  Value<int?> baseUpdatedAt,
  Value<int> rowid,
});
typedef $ProgressUpdateCompanionBuilder = ProgressCompanion Function({
  Value<String> itemId,
  Value<String?> serverId,
  Value<double> positionS,
  Value<double> durationS,
  Value<bool> isFinished,
  Value<int?> startedAt,
  Value<int?> finishedAt,
  Value<bool> hidden,
  Value<int> updatedAt,
  Value<bool> dirty,
  Value<double?> basePositionS,
  Value<bool?> baseIsFinished,
  Value<int?> baseUpdatedAt,
  Value<int> rowid,
});

class $ProgressFilterComposer extends Composer<_$AppDatabase, Progress> {
  $ProgressFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get positionS => $composableBuilder(
    column: $table.positionS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get basePositionS => $composableBuilder(
    column: $table.basePositionS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get baseIsFinished => $composableBuilder(
    column: $table.baseIsFinished,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $ProgressOrderingComposer extends Composer<_$AppDatabase, Progress> {
  $ProgressOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get positionS => $composableBuilder(
    column: $table.positionS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get basePositionS => $composableBuilder(
    column: $table.basePositionS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get baseIsFinished => $composableBuilder(
    column: $table.baseIsFinished,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ProgressAnnotationComposer extends Composer<_$AppDatabase, Progress> {
  $ProgressAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<double> get positionS =>
      $composableBuilder(column: $table.positionS, builder: (column) => column);

  GeneratedColumn<double> get durationS =>
      $composableBuilder(column: $table.durationS, builder: (column) => column);

  GeneratedColumn<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<double> get basePositionS => $composableBuilder(
    column: $table.basePositionS,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get baseIsFinished => $composableBuilder(
    column: $table.baseIsFinished,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => column,
  );
}

class $ProgressTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Progress,
          ProgressRow,
          $ProgressFilterComposer,
          $ProgressOrderingComposer,
          $ProgressAnnotationComposer,
          $ProgressCreateCompanionBuilder,
          $ProgressUpdateCompanionBuilder,
          (ProgressRow, BaseReferences<_$AppDatabase, Progress, ProgressRow>),
          ProgressRow,
          PrefetchHooks Function()
        > {
  $ProgressTableManager(_$AppDatabase db, Progress table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ProgressFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ProgressOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ProgressAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<double> positionS = const Value.absent(),
                Value<double> durationS = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<int?> startedAt = const Value.absent(),
                Value<int?> finishedAt = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<double?> basePositionS = const Value.absent(),
                Value<bool?> baseIsFinished = const Value.absent(),
                Value<int?> baseUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProgressCompanion(
                itemId: itemId,
                serverId: serverId,
                positionS: positionS,
                durationS: durationS,
                isFinished: isFinished,
                startedAt: startedAt,
                finishedAt: finishedAt,
                hidden: hidden,
                updatedAt: updatedAt,
                dirty: dirty,
                basePositionS: basePositionS,
                baseIsFinished: baseIsFinished,
                baseUpdatedAt: baseUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                Value<String?> serverId = const Value.absent(),
                Value<double> positionS = const Value.absent(),
                Value<double> durationS = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<int?> startedAt = const Value.absent(),
                Value<int?> finishedAt = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                required int updatedAt,
                Value<bool> dirty = const Value.absent(),
                Value<double?> basePositionS = const Value.absent(),
                Value<bool?> baseIsFinished = const Value.absent(),
                Value<int?> baseUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProgressCompanion.insert(
                itemId: itemId,
                serverId: serverId,
                positionS: positionS,
                durationS: durationS,
                isFinished: isFinished,
                startedAt: startedAt,
                finishedAt: finishedAt,
                hidden: hidden,
                updatedAt: updatedAt,
                dirty: dirty,
                basePositionS: basePositionS,
                baseIsFinished: baseIsFinished,
                baseUpdatedAt: baseUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Progress, ProgressRow>(table),
                  BaseReferences<_$AppDatabase, Progress, ProgressRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ProgressProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Progress,
      ProgressRow,
      $ProgressFilterComposer,
      $ProgressOrderingComposer,
      $ProgressAnnotationComposer,
      $ProgressCreateCompanionBuilder,
      $ProgressUpdateCompanionBuilder,
      (ProgressRow, BaseReferences<_$AppDatabase, Progress, ProgressRow>),
      ProgressRow,
      PrefetchHooks Function()
    >;
typedef $PlannedCreateCompanionBuilder = PlannedCompanion Function({
  required String itemId,
  required String libraryId,
  required int position,
  required int addedAt,
  Value<int> rowid,
});
typedef $PlannedUpdateCompanionBuilder = PlannedCompanion Function({
  Value<String> itemId,
  Value<String> libraryId,
  Value<int> position,
  Value<int> addedAt,
  Value<int> rowid,
});

class $PlannedFilterComposer extends Composer<_$AppDatabase, Planned> {
  $PlannedFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get libraryId => $composableBuilder(
    column: $table.libraryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $PlannedOrderingComposer extends Composer<_$AppDatabase, Planned> {
  $PlannedOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get libraryId => $composableBuilder(
    column: $table.libraryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PlannedAnnotationComposer extends Composer<_$AppDatabase, Planned> {
  $PlannedAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get libraryId =>
      $composableBuilder(column: $table.libraryId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $PlannedTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Planned,
          PlannedRow,
          $PlannedFilterComposer,
          $PlannedOrderingComposer,
          $PlannedAnnotationComposer,
          $PlannedCreateCompanionBuilder,
          $PlannedUpdateCompanionBuilder,
          (PlannedRow, BaseReferences<_$AppDatabase, Planned, PlannedRow>),
          PlannedRow,
          PrefetchHooks Function()
        > {
  $PlannedTableManager(_$AppDatabase db, Planned table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PlannedFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PlannedOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PlannedAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String> libraryId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlannedCompanion(
                itemId: itemId,
                libraryId: libraryId,
                position: position,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required String libraryId,
                required int position,
                required int addedAt,
                Value<int> rowid = const Value.absent(),
              }) => PlannedCompanion.insert(
                itemId: itemId,
                libraryId: libraryId,
                position: position,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Planned, PlannedRow>(table),
                  BaseReferences<_$AppDatabase, Planned, PlannedRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PlannedProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Planned,
      PlannedRow,
      $PlannedFilterComposer,
      $PlannedOrderingComposer,
      $PlannedAnnotationComposer,
      $PlannedCreateCompanionBuilder,
      $PlannedUpdateCompanionBuilder,
      (PlannedRow, BaseReferences<_$AppDatabase, Planned, PlannedRow>),
      PlannedRow,
      PrefetchHooks Function()
    >;
typedef $BookmarkCreateCompanionBuilder = BookmarkCompanion Function({
  required String itemId,
  required int timeS,
  required String title,
  required int createdAt,
  Value<bool> onServer,
});
typedef $BookmarkUpdateCompanionBuilder = BookmarkCompanion Function({
  Value<String> itemId,
  Value<int> timeS,
  Value<String> title,
  Value<int> createdAt,
  Value<bool> onServer,
});

class $BookmarkFilterComposer extends Composer<_$AppDatabase, Bookmark> {
  $BookmarkFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeS => $composableBuilder(
    column: $table.timeS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onServer => $composableBuilder(
    column: $table.onServer,
    builder: (column) => ColumnFilters(column),
  );
}

class $BookmarkOrderingComposer extends Composer<_$AppDatabase, Bookmark> {
  $BookmarkOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeS => $composableBuilder(
    column: $table.timeS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onServer => $composableBuilder(
    column: $table.onServer,
    builder: (column) => ColumnOrderings(column),
  );
}

class $BookmarkAnnotationComposer extends Composer<_$AppDatabase, Bookmark> {
  $BookmarkAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get timeS =>
      $composableBuilder(column: $table.timeS, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get onServer =>
      $composableBuilder(column: $table.onServer, builder: (column) => column);
}

class $BookmarkTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Bookmark,
          BookmarkRow,
          $BookmarkFilterComposer,
          $BookmarkOrderingComposer,
          $BookmarkAnnotationComposer,
          $BookmarkCreateCompanionBuilder,
          $BookmarkUpdateCompanionBuilder,
          (BookmarkRow, BaseReferences<_$AppDatabase, Bookmark, BookmarkRow>),
          BookmarkRow,
          PrefetchHooks Function()
        > {
  $BookmarkTableManager(_$AppDatabase db, Bookmark table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $BookmarkFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $BookmarkOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $BookmarkAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<int> timeS = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<bool> onServer = const Value.absent(),
              }) => BookmarkCompanion(
                itemId: itemId,
                timeS: timeS,
                title: title,
                createdAt: createdAt,
                onServer: onServer,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required int timeS,
                required String title,
                required int createdAt,
                Value<bool> onServer = const Value.absent(),
              }) => BookmarkCompanion.insert(
                itemId: itemId,
                timeS: timeS,
                title: title,
                createdAt: createdAt,
                onServer: onServer,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Bookmark, BookmarkRow>(table),
                  BaseReferences<_$AppDatabase, Bookmark, BookmarkRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $BookmarkProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Bookmark,
      BookmarkRow,
      $BookmarkFilterComposer,
      $BookmarkOrderingComposer,
      $BookmarkAnnotationComposer,
      $BookmarkCreateCompanionBuilder,
      $BookmarkUpdateCompanionBuilder,
      (BookmarkRow, BaseReferences<_$AppDatabase, Bookmark, BookmarkRow>),
      BookmarkRow,
      PrefetchHooks Function()
    >;
typedef $ItemNoteCreateCompanionBuilder = ItemNoteCompanion Function({
  required String itemId,
  Value<int?> rating,
  Value<String?> note,
  required int updatedAt,
  Value<int> rowid,
});
typedef $ItemNoteUpdateCompanionBuilder = ItemNoteCompanion Function({
  Value<String> itemId,
  Value<int?> rating,
  Value<String?> note,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $ItemNoteFilterComposer extends Composer<_$AppDatabase, ItemNote> {
  $ItemNoteFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $ItemNoteOrderingComposer extends Composer<_$AppDatabase, ItemNote> {
  $ItemNoteOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ItemNoteAnnotationComposer extends Composer<_$AppDatabase, ItemNote> {
  $ItemNoteAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $ItemNoteTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ItemNote,
          ItemNoteRow,
          $ItemNoteFilterComposer,
          $ItemNoteOrderingComposer,
          $ItemNoteAnnotationComposer,
          $ItemNoteCreateCompanionBuilder,
          $ItemNoteUpdateCompanionBuilder,
          (ItemNoteRow, BaseReferences<_$AppDatabase, ItemNote, ItemNoteRow>),
          ItemNoteRow,
          PrefetchHooks Function()
        > {
  $ItemNoteTableManager(_$AppDatabase db, ItemNote table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ItemNoteFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ItemNoteOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ItemNoteAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItemNoteCompanion(
                itemId: itemId,
                rating: rating,
                note: note,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                Value<int?> rating = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ItemNoteCompanion.insert(
                itemId: itemId,
                rating: rating,
                note: note,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ItemNote, ItemNoteRow>(table),
                  BaseReferences<_$AppDatabase, ItemNote, ItemNoteRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ItemNoteProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ItemNote,
      ItemNoteRow,
      $ItemNoteFilterComposer,
      $ItemNoteOrderingComposer,
      $ItemNoteAnnotationComposer,
      $ItemNoteCreateCompanionBuilder,
      $ItemNoteUpdateCompanionBuilder,
      (ItemNoteRow, BaseReferences<_$AppDatabase, ItemNote, ItemNoteRow>),
      ItemNoteRow,
      PrefetchHooks Function()
    >;
typedef $ListeningSessionCreateCompanionBuilder =
    ListeningSessionCompanion Function({
      required String id,
      required String itemId,
      required String mediaId,
      required String displayTitle,
      Value<String?> displayAuthor,
      required double durationS,
      required double startPositionS,
      required double positionS,
      Value<double> listenedS,
      required int playMethod,
      required int startedAt,
      required int updatedAt,
      Value<bool> isOpen,
      Value<int?> syncedAt,
      Value<int> attempts,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $ListeningSessionUpdateCompanionBuilder =
    ListeningSessionCompanion Function({
      Value<String> id,
      Value<String> itemId,
      Value<String> mediaId,
      Value<String> displayTitle,
      Value<String?> displayAuthor,
      Value<double> durationS,
      Value<double> startPositionS,
      Value<double> positionS,
      Value<double> listenedS,
      Value<int> playMethod,
      Value<int> startedAt,
      Value<int> updatedAt,
      Value<bool> isOpen,
      Value<int?> syncedAt,
      Value<int> attempts,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $ListeningSessionFilterComposer
    extends Composer<_$AppDatabase, ListeningSession> {
  $ListeningSessionFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayTitle => $composableBuilder(
    column: $table.displayTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayAuthor => $composableBuilder(
    column: $table.displayAuthor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get startPositionS => $composableBuilder(
    column: $table.startPositionS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get positionS => $composableBuilder(
    column: $table.positionS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get listenedS => $composableBuilder(
    column: $table.listenedS,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playMethod => $composableBuilder(
    column: $table.playMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOpen => $composableBuilder(
    column: $table.isOpen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $ListeningSessionOrderingComposer
    extends Composer<_$AppDatabase, ListeningSession> {
  $ListeningSessionOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayTitle => $composableBuilder(
    column: $table.displayTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayAuthor => $composableBuilder(
    column: $table.displayAuthor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get durationS => $composableBuilder(
    column: $table.durationS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get startPositionS => $composableBuilder(
    column: $table.startPositionS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get positionS => $composableBuilder(
    column: $table.positionS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get listenedS => $composableBuilder(
    column: $table.listenedS,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playMethod => $composableBuilder(
    column: $table.playMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOpen => $composableBuilder(
    column: $table.isOpen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ListeningSessionAnnotationComposer
    extends Composer<_$AppDatabase, ListeningSession> {
  $ListeningSessionAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<String> get displayTitle => $composableBuilder(
    column: $table.displayTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayAuthor => $composableBuilder(
    column: $table.displayAuthor,
    builder: (column) => column,
  );

  GeneratedColumn<double> get durationS =>
      $composableBuilder(column: $table.durationS, builder: (column) => column);

  GeneratedColumn<double> get startPositionS => $composableBuilder(
    column: $table.startPositionS,
    builder: (column) => column,
  );

  GeneratedColumn<double> get positionS =>
      $composableBuilder(column: $table.positionS, builder: (column) => column);

  GeneratedColumn<double> get listenedS =>
      $composableBuilder(column: $table.listenedS, builder: (column) => column);

  GeneratedColumn<int> get playMethod => $composableBuilder(
    column: $table.playMethod,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isOpen =>
      $composableBuilder(column: $table.isOpen, builder: (column) => column);

  GeneratedColumn<int> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $ListeningSessionTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ListeningSession,
          ListeningSessionRow,
          $ListeningSessionFilterComposer,
          $ListeningSessionOrderingComposer,
          $ListeningSessionAnnotationComposer,
          $ListeningSessionCreateCompanionBuilder,
          $ListeningSessionUpdateCompanionBuilder,
          (
            ListeningSessionRow,
            BaseReferences<
              _$AppDatabase,
              ListeningSession,
              ListeningSessionRow
            >,
          ),
          ListeningSessionRow,
          PrefetchHooks Function()
        > {
  $ListeningSessionTableManager(_$AppDatabase db, ListeningSession table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ListeningSessionFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ListeningSessionOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ListeningSessionAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> mediaId = const Value.absent(),
                Value<String> displayTitle = const Value.absent(),
                Value<String?> displayAuthor = const Value.absent(),
                Value<double> durationS = const Value.absent(),
                Value<double> startPositionS = const Value.absent(),
                Value<double> positionS = const Value.absent(),
                Value<double> listenedS = const Value.absent(),
                Value<int> playMethod = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<bool> isOpen = const Value.absent(),
                Value<int?> syncedAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListeningSessionCompanion(
                id: id,
                itemId: itemId,
                mediaId: mediaId,
                displayTitle: displayTitle,
                displayAuthor: displayAuthor,
                durationS: durationS,
                startPositionS: startPositionS,
                positionS: positionS,
                listenedS: listenedS,
                playMethod: playMethod,
                startedAt: startedAt,
                updatedAt: updatedAt,
                isOpen: isOpen,
                syncedAt: syncedAt,
                attempts: attempts,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String itemId,
                required String mediaId,
                required String displayTitle,
                Value<String?> displayAuthor = const Value.absent(),
                required double durationS,
                required double startPositionS,
                required double positionS,
                Value<double> listenedS = const Value.absent(),
                required int playMethod,
                required int startedAt,
                required int updatedAt,
                Value<bool> isOpen = const Value.absent(),
                Value<int?> syncedAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListeningSessionCompanion.insert(
                id: id,
                itemId: itemId,
                mediaId: mediaId,
                displayTitle: displayTitle,
                displayAuthor: displayAuthor,
                durationS: durationS,
                startPositionS: startPositionS,
                positionS: positionS,
                listenedS: listenedS,
                playMethod: playMethod,
                startedAt: startedAt,
                updatedAt: updatedAt,
                isOpen: isOpen,
                syncedAt: syncedAt,
                attempts: attempts,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ListeningSession, ListeningSessionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    ListeningSession,
                    ListeningSessionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ListeningSessionProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ListeningSession,
      ListeningSessionRow,
      $ListeningSessionFilterComposer,
      $ListeningSessionOrderingComposer,
      $ListeningSessionAnnotationComposer,
      $ListeningSessionCreateCompanionBuilder,
      $ListeningSessionUpdateCompanionBuilder,
      (
        ListeningSessionRow,
        BaseReferences<_$AppDatabase, ListeningSession, ListeningSessionRow>,
      ),
      ListeningSessionRow,
      PrefetchHooks Function()
    >;
typedef $OutboxCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  required String entityKey,
  required String kind,
  required String payload,
  required int createdAt,
  Value<int> attempts,
  Value<int> nextAttemptAt,
  Value<String?> lastError,
});
typedef $OutboxUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  Value<String> entityKey,
  Value<String> kind,
  Value<String> payload,
  Value<int> createdAt,
  Value<int> attempts,
  Value<int> nextAttemptAt,
  Value<String?> lastError,
});

class $OutboxFilterComposer extends Composer<_$AppDatabase, Outbox> {
  $OutboxFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityKey => $composableBuilder(
    column: $table.entityKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $OutboxOrderingComposer extends Composer<_$AppDatabase, Outbox> {
  $OutboxOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityKey => $composableBuilder(
    column: $table.entityKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $OutboxAnnotationComposer extends Composer<_$AppDatabase, Outbox> {
  $OutboxAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get entityKey =>
      $composableBuilder(column: $table.entityKey, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $OutboxTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Outbox,
          OutboxRow,
          $OutboxFilterComposer,
          $OutboxOrderingComposer,
          $OutboxAnnotationComposer,
          $OutboxCreateCompanionBuilder,
          $OutboxUpdateCompanionBuilder,
          (OutboxRow, BaseReferences<_$AppDatabase, Outbox, OutboxRow>),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $OutboxTableManager(_$AppDatabase db, Outbox table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $OutboxFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $OutboxOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $OutboxAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> entityKey = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => OutboxCompanion(
                seq: seq,
                entityKey: entityKey,
                kind: kind,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String entityKey,
                required String kind,
                required String payload,
                required int createdAt,
                Value<int> attempts = const Value.absent(),
                Value<int> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => OutboxCompanion.insert(
                seq: seq,
                entityKey: entityKey,
                kind: kind,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Outbox, OutboxRow>(table),
                  BaseReferences<_$AppDatabase, Outbox, OutboxRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $OutboxProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Outbox,
      OutboxRow,
      $OutboxFilterComposer,
      $OutboxOrderingComposer,
      $OutboxAnnotationComposer,
      $OutboxCreateCompanionBuilder,
      $OutboxUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$AppDatabase, Outbox, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $SyncConflictCreateCompanionBuilder = SyncConflictCompanion Function({
  Value<int> id,
  required String itemId,
  required String kept,
  required String localState,
  required String remoteState,
  required int detectedAt,
  Value<int?> resolvedAt,
});
typedef $SyncConflictUpdateCompanionBuilder = SyncConflictCompanion Function({
  Value<int> id,
  Value<String> itemId,
  Value<String> kept,
  Value<String> localState,
  Value<String> remoteState,
  Value<int> detectedAt,
  Value<int?> resolvedAt,
});

class $SyncConflictFilterComposer
    extends Composer<_$AppDatabase, SyncConflict> {
  $SyncConflictFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kept => $composableBuilder(
    column: $table.kept,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localState => $composableBuilder(
    column: $table.localState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteState => $composableBuilder(
    column: $table.remoteState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $SyncConflictOrderingComposer
    extends Composer<_$AppDatabase, SyncConflict> {
  $SyncConflictOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kept => $composableBuilder(
    column: $table.kept,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localState => $composableBuilder(
    column: $table.localState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteState => $composableBuilder(
    column: $table.remoteState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SyncConflictAnnotationComposer
    extends Composer<_$AppDatabase, SyncConflict> {
  $SyncConflictAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get kept =>
      $composableBuilder(column: $table.kept, builder: (column) => column);

  GeneratedColumn<String> get localState => $composableBuilder(
    column: $table.localState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteState => $composableBuilder(
    column: $table.remoteState,
    builder: (column) => column,
  );

  GeneratedColumn<int> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );
}

class $SyncConflictTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          SyncConflict,
          SyncConflictRow,
          $SyncConflictFilterComposer,
          $SyncConflictOrderingComposer,
          $SyncConflictAnnotationComposer,
          $SyncConflictCreateCompanionBuilder,
          $SyncConflictUpdateCompanionBuilder,
          (
            SyncConflictRow,
            BaseReferences<_$AppDatabase, SyncConflict, SyncConflictRow>,
          ),
          SyncConflictRow,
          PrefetchHooks Function()
        > {
  $SyncConflictTableManager(_$AppDatabase db, SyncConflict table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SyncConflictFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SyncConflictOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SyncConflictAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> kept = const Value.absent(),
                Value<String> localState = const Value.absent(),
                Value<String> remoteState = const Value.absent(),
                Value<int> detectedAt = const Value.absent(),
                Value<int?> resolvedAt = const Value.absent(),
              }) => SyncConflictCompanion(
                id: id,
                itemId: itemId,
                kept: kept,
                localState: localState,
                remoteState: remoteState,
                detectedAt: detectedAt,
                resolvedAt: resolvedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String itemId,
                required String kept,
                required String localState,
                required String remoteState,
                required int detectedAt,
                Value<int?> resolvedAt = const Value.absent(),
              }) => SyncConflictCompanion.insert(
                id: id,
                itemId: itemId,
                kept: kept,
                localState: localState,
                remoteState: remoteState,
                detectedAt: detectedAt,
                resolvedAt: resolvedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<SyncConflict, SyncConflictRow>(table),
                  BaseReferences<_$AppDatabase, SyncConflict, SyncConflictRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SyncConflictProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      SyncConflict,
      SyncConflictRow,
      $SyncConflictFilterComposer,
      $SyncConflictOrderingComposer,
      $SyncConflictAnnotationComposer,
      $SyncConflictCreateCompanionBuilder,
      $SyncConflictUpdateCompanionBuilder,
      (
        SyncConflictRow,
        BaseReferences<_$AppDatabase, SyncConflict, SyncConflictRow>,
      ),
      SyncConflictRow,
      PrefetchHooks Function()
    >;
typedef $DownloadCreateCompanionBuilder = DownloadCompanion Function({
  required String itemId,
  required String status,
  required int itemUpdatedAt,
  required String metadata,
  Value<int> totalBytes,
  required int requestedAt,
  Value<int?> completedAt,
  Value<bool> keep,
  Value<String?> lastError,
  Value<int> rowid,
});
typedef $DownloadUpdateCompanionBuilder = DownloadCompanion Function({
  Value<String> itemId,
  Value<String> status,
  Value<int> itemUpdatedAt,
  Value<String> metadata,
  Value<int> totalBytes,
  Value<int> requestedAt,
  Value<int?> completedAt,
  Value<bool> keep,
  Value<String?> lastError,
  Value<int> rowid,
});

final class $DownloadReferences
    extends BaseReferences<_$AppDatabase, Download, DownloadRow> {
  $DownloadReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<DownloadFile, List<DownloadFileRow>>
  _downloadFileRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.downloadFile,
    aliasName: 'download__item_id__download_file__item_id',
  );

  $DownloadFileProcessedTableManager get downloadFileRefs {
    final manager = $DownloadFileTableManager($_db, $_db.downloadFile).filter(
      (f) => f.itemId.itemId.sqlEquals($_itemColumn<String>('item_id')!),
    );

    final cache = $_typedResult.readTableOrNull(_downloadFileRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $DownloadFilterComposer extends Composer<_$AppDatabase, Download> {
  $DownloadFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itemUpdatedAt => $composableBuilder(
    column: $table.itemUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadata => $composableBuilder(
    column: $table.metadata,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get keep => $composableBuilder(
    column: $table.keep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> downloadFileRefs(
    Expression<bool> Function($DownloadFileFilterComposer f) f,
  ) {
    final $DownloadFileFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.downloadFile,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $DownloadFileFilterComposer(
            $db: $db,
            $table: $db.downloadFile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $DownloadOrderingComposer extends Composer<_$AppDatabase, Download> {
  $DownloadOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itemUpdatedAt => $composableBuilder(
    column: $table.itemUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadata => $composableBuilder(
    column: $table.metadata,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get keep => $composableBuilder(
    column: $table.keep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $DownloadAnnotationComposer extends Composer<_$AppDatabase, Download> {
  $DownloadAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get itemUpdatedAt => $composableBuilder(
    column: $table.itemUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metadata =>
      $composableBuilder(column: $table.metadata, builder: (column) => column);

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get keep =>
      $composableBuilder(column: $table.keep, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  Expression<T> downloadFileRefs<T extends Object>(
    Expression<T> Function($DownloadFileAnnotationComposer a) f,
  ) {
    final $DownloadFileAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.downloadFile,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $DownloadFileAnnotationComposer(
            $db: $db,
            $table: $db.downloadFile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $DownloadTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Download,
          DownloadRow,
          $DownloadFilterComposer,
          $DownloadOrderingComposer,
          $DownloadAnnotationComposer,
          $DownloadCreateCompanionBuilder,
          $DownloadUpdateCompanionBuilder,
          (DownloadRow, $DownloadReferences),
          DownloadRow,
          PrefetchHooks Function({bool downloadFileRefs})
        > {
  $DownloadTableManager(_$AppDatabase db, Download table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DownloadFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DownloadOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DownloadAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> itemUpdatedAt = const Value.absent(),
                Value<String> metadata = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<int> requestedAt = const Value.absent(),
                Value<int?> completedAt = const Value.absent(),
                Value<bool> keep = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadCompanion(
                itemId: itemId,
                status: status,
                itemUpdatedAt: itemUpdatedAt,
                metadata: metadata,
                totalBytes: totalBytes,
                requestedAt: requestedAt,
                completedAt: completedAt,
                keep: keep,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required String status,
                required int itemUpdatedAt,
                required String metadata,
                Value<int> totalBytes = const Value.absent(),
                required int requestedAt,
                Value<int?> completedAt = const Value.absent(),
                Value<bool> keep = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadCompanion.insert(
                itemId: itemId,
                status: status,
                itemUpdatedAt: itemUpdatedAt,
                metadata: metadata,
                totalBytes: totalBytes,
                requestedAt: requestedAt,
                completedAt: completedAt,
                keep: keep,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Download, DownloadRow>(table),
                  $DownloadReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({downloadFileRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (downloadFileRefs) db.downloadFile],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (downloadFileRefs)
                    await $_getPrefetchedDataByColumns<
                      DownloadRow,
                      Download,
                      DownloadFileRow,
                      DownloadFile
                    >(
                      currentTable: table,
                      referencedTable: $DownloadReferences
                          ._downloadFileRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $DownloadReferences(db, table, p0).downloadFileRefs,
                      currentColumn: 'item_id',
                      referencedColumn: 'item_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $DownloadProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Download,
      DownloadRow,
      $DownloadFilterComposer,
      $DownloadOrderingComposer,
      $DownloadAnnotationComposer,
      $DownloadCreateCompanionBuilder,
      $DownloadUpdateCompanionBuilder,
      (DownloadRow, $DownloadReferences),
      DownloadRow,
      PrefetchHooks Function({bool downloadFileRefs})
    >;
typedef $DownloadFileCreateCompanionBuilder = DownloadFileCompanion Function({
  required String itemId,
  required int trackIndex,
  required String relativePath,
  Value<int?> expectedBytes,
  Value<int> receivedBytes,
  Value<String?> taskId,
  required String status,
});
typedef $DownloadFileUpdateCompanionBuilder = DownloadFileCompanion Function({
  Value<String> itemId,
  Value<int> trackIndex,
  Value<String> relativePath,
  Value<int?> expectedBytes,
  Value<int> receivedBytes,
  Value<String?> taskId,
  Value<String> status,
});

final class $DownloadFileReferences
    extends BaseReferences<_$AppDatabase, DownloadFile, DownloadFileRow> {
  $DownloadFileReferences(super.$_db, super.$_table, super.$_typedResult);

  static Download _itemIdTable(_$AppDatabase db) =>
      db.download.createAlias('download_file__item_id__download__item_id');

  $DownloadProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $DownloadTableManager(
      $_db,
      $_db.download,
    ).filter((f) => f.itemId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $DownloadFileFilterComposer
    extends Composer<_$AppDatabase, DownloadFile> {
  $DownloadFileFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedBytes => $composableBuilder(
    column: $table.expectedBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  $DownloadFilterComposer get itemId {
    final $DownloadFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.download,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $DownloadFilterComposer(
            $db: $db,
            $table: $db.download,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $DownloadFileOrderingComposer
    extends Composer<_$AppDatabase, DownloadFile> {
  $DownloadFileOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedBytes => $composableBuilder(
    column: $table.expectedBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  $DownloadOrderingComposer get itemId {
    final $DownloadOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.download,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $DownloadOrderingComposer(
            $db: $db,
            $table: $db.download,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $DownloadFileAnnotationComposer
    extends Composer<_$AppDatabase, DownloadFile> {
  $DownloadFileAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedBytes => $composableBuilder(
    column: $table.expectedBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  $DownloadAnnotationComposer get itemId {
    final $DownloadAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.download,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $DownloadAnnotationComposer(
            $db: $db,
            $table: $db.download,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $DownloadFileTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          DownloadFile,
          DownloadFileRow,
          $DownloadFileFilterComposer,
          $DownloadFileOrderingComposer,
          $DownloadFileAnnotationComposer,
          $DownloadFileCreateCompanionBuilder,
          $DownloadFileUpdateCompanionBuilder,
          (DownloadFileRow, $DownloadFileReferences),
          DownloadFileRow,
          PrefetchHooks Function({bool itemId})
        > {
  $DownloadFileTableManager(_$AppDatabase db, DownloadFile table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DownloadFileFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DownloadFileOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DownloadFileAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<int> trackIndex = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<int?> expectedBytes = const Value.absent(),
                Value<int> receivedBytes = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String> status = const Value.absent(),
              }) => DownloadFileCompanion(
                itemId: itemId,
                trackIndex: trackIndex,
                relativePath: relativePath,
                expectedBytes: expectedBytes,
                receivedBytes: receivedBytes,
                taskId: taskId,
                status: status,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                required int trackIndex,
                required String relativePath,
                Value<int?> expectedBytes = const Value.absent(),
                Value<int> receivedBytes = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                required String status,
              }) => DownloadFileCompanion.insert(
                itemId: itemId,
                trackIndex: trackIndex,
                relativePath: relativePath,
                expectedBytes: expectedBytes,
                receivedBytes: receivedBytes,
                taskId: taskId,
                status: status,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<DownloadFile, DownloadFileRow>(table),
                  $DownloadFileReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $DownloadFileReferences._itemIdTable(
                          db,
                        ),
                        referencedColumn: $DownloadFileReferences
                            ._itemIdTable(db)
                            .itemId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $DownloadFileProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      DownloadFile,
      DownloadFileRow,
      $DownloadFileFilterComposer,
      $DownloadFileOrderingComposer,
      $DownloadFileAnnotationComposer,
      $DownloadFileCreateCompanionBuilder,
      $DownloadFileUpdateCompanionBuilder,
      (DownloadFileRow, $DownloadFileReferences),
      DownloadFileRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $ListeningDayCreateCompanionBuilder = ListeningDayCompanion Function({
  required String day,
  required double seconds,
});
typedef $ListeningDayUpdateCompanionBuilder = ListeningDayCompanion Function({
  Value<String> day,
  Value<double> seconds,
});

class $ListeningDayFilterComposer
    extends Composer<_$AppDatabase, ListeningDay> {
  $ListeningDayFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnFilters(column),
  );
}

class $ListeningDayOrderingComposer
    extends Composer<_$AppDatabase, ListeningDay> {
  $ListeningDayOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ListeningDayAnnotationComposer
    extends Composer<_$AppDatabase, ListeningDay> {
  $ListeningDayAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<double> get seconds =>
      $composableBuilder(column: $table.seconds, builder: (column) => column);
}

class $ListeningDayTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ListeningDay,
          ListeningDayRow,
          $ListeningDayFilterComposer,
          $ListeningDayOrderingComposer,
          $ListeningDayAnnotationComposer,
          $ListeningDayCreateCompanionBuilder,
          $ListeningDayUpdateCompanionBuilder,
          (
            ListeningDayRow,
            BaseReferences<_$AppDatabase, ListeningDay, ListeningDayRow>,
          ),
          ListeningDayRow,
          PrefetchHooks Function()
        > {
  $ListeningDayTableManager(_$AppDatabase db, ListeningDay table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ListeningDayFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ListeningDayOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ListeningDayAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> day = const Value.absent(),
            Value<double> seconds = const Value.absent(),
          }) => ListeningDayCompanion(day: day, seconds: seconds),
          createCompanionCallback: ({
            required String day,
            required double seconds,
          }) => ListeningDayCompanion.insert(day: day, seconds: seconds),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ListeningDay, ListeningDayRow>(table),
                  BaseReferences<_$AppDatabase, ListeningDay, ListeningDayRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ListeningDayProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ListeningDay,
      ListeningDayRow,
      $ListeningDayFilterComposer,
      $ListeningDayOrderingComposer,
      $ListeningDayAnnotationComposer,
      $ListeningDayCreateCompanionBuilder,
      $ListeningDayUpdateCompanionBuilder,
      (
        ListeningDayRow,
        BaseReferences<_$AppDatabase, ListeningDay, ListeningDayRow>,
      ),
      ListeningDayRow,
      PrefetchHooks Function()
    >;
typedef $KvCreateCompanionBuilder = KvCompanion Function({
  required String key,
  required String value,
});
typedef $KvUpdateCompanionBuilder = KvCompanion Function({
  Value<String> key,
  Value<String> value,
});

class $KvFilterComposer extends Composer<_$AppDatabase, Kv> {
  $KvFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $KvOrderingComposer extends Composer<_$AppDatabase, Kv> {
  $KvOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $KvAnnotationComposer extends Composer<_$AppDatabase, Kv> {
  $KvAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $KvTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Kv,
          KvRow,
          $KvFilterComposer,
          $KvOrderingComposer,
          $KvAnnotationComposer,
          $KvCreateCompanionBuilder,
          $KvUpdateCompanionBuilder,
          (KvRow, BaseReferences<_$AppDatabase, Kv, KvRow>),
          KvRow,
          PrefetchHooks Function()
        > {
  $KvTableManager(_$AppDatabase db, Kv table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $KvFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $KvOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $KvAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
          }) => KvCompanion(key: key, value: value),
          createCompanionCallback: ({
            required String key,
            required String value,
          }) => KvCompanion.insert(key: key, value: value),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Kv, KvRow>(table),
                  BaseReferences<_$AppDatabase, Kv, KvRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $KvProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Kv,
      KvRow,
      $KvFilterComposer,
      $KvOrderingComposer,
      $KvAnnotationComposer,
      $KvCreateCompanionBuilder,
      $KvUpdateCompanionBuilder,
      (KvRow, BaseReferences<_$AppDatabase, Kv, KvRow>),
      KvRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $LibraryTableManager get library => $LibraryTableManager(_db, _db.library);
  $ItemTableManager get item => $ItemTableManager(_db, _db.item);
  $TrackTableManager get track => $TrackTableManager(_db, _db.track);
  $ChapterTableManager get chapter => $ChapterTableManager(_db, _db.chapter);
  $AuthorTableManager get author => $AuthorTableManager(_db, _db.author);
  $ItemAuthorTableManager get itemAuthor =>
      $ItemAuthorTableManager(_db, _db.itemAuthor);
  $SeriesTableManager get series => $SeriesTableManager(_db, _db.series);
  $ItemSeriesTableManager get itemSeries =>
      $ItemSeriesTableManager(_db, _db.itemSeries);
  $ItemFacetTableManager get itemFacet =>
      $ItemFacetTableManager(_db, _db.itemFacet);
  $ItemFtsTableManager get itemFts => $ItemFtsTableManager(_db, _db.itemFts);
  $ShelfTableManager get shelf => $ShelfTableManager(_db, _db.shelf);
  $ShelfItemTableManager get shelfItem =>
      $ShelfItemTableManager(_db, _db.shelfItem);
  $ProgressTableManager get progress =>
      $ProgressTableManager(_db, _db.progress);
  $PlannedTableManager get planned => $PlannedTableManager(_db, _db.planned);
  $BookmarkTableManager get bookmark =>
      $BookmarkTableManager(_db, _db.bookmark);
  $ItemNoteTableManager get itemNote =>
      $ItemNoteTableManager(_db, _db.itemNote);
  $ListeningSessionTableManager get listeningSession =>
      $ListeningSessionTableManager(_db, _db.listeningSession);
  $OutboxTableManager get outbox => $OutboxTableManager(_db, _db.outbox);
  $SyncConflictTableManager get syncConflict =>
      $SyncConflictTableManager(_db, _db.syncConflict);
  $DownloadTableManager get download =>
      $DownloadTableManager(_db, _db.download);
  $DownloadFileTableManager get downloadFile =>
      $DownloadFileTableManager(_db, _db.downloadFile);
  $ListeningDayTableManager get listeningDay =>
      $ListeningDayTableManager(_db, _db.listeningDay);
  $KvTableManager get kv => $KvTableManager(_db, _db.kv);
}
