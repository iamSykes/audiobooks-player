import 'fake_abs.dart';

/// A believable library for tests and for trying the app without a server.
void fillSampleLibrary(FakeAbs s) {
  const books = [
    ('dune', 'Dune', 'Frank Herbert', 'Science Fiction', 1965, 75600.0),
    ('hobbit', 'The Hobbit', 'J. R. R. Tolkien', 'Fantasy', 1937, 39600.0),
    ('emma', 'Emma', 'Jane Austen', 'Classics', 1815, 57600.0),
    ('dracula', 'Dracula', 'Bram Stoker', 'Horror', 1897, 55800.0),
    (
      'omens',
      'Good Omens',
      'Terry Pratchett, Neil Gaiman',
      'Fantasy',
      1990,
      45000.0,
    ),
    ('sapiens', 'Sapiens', 'Yuval Noah Harari', 'History', 2011, 54900.0),
    (
      'emile',
      'Émile et les détectives',
      'Erich Kästner',
      'Children',
      1929,
      16200.0,
    ),
    (
      'journey',
      'Journey to the Centre of the Earth',
      'Jules Verne',
      'Classics',
      1864,
      29700.0,
    ),
    ('circe', 'Circe', 'Madeline Miller', 'Fantasy', 2018, 43200.0),
    ('martian', 'The Martian', 'Andy Weir', 'Science Fiction', 2011, 39000.0),
    (
      'nocover',
      'A Book Without a Cover',
      'Unknown Person',
      'Classics',
      1900,
      7200.0,
    ),
  ];
  for (final (id, title, author, genre, year, duration) in books) {
    s.addBook(
      id,
      title: title,
      author: author,
      genres: [genre],
      year: year,
      duration: duration,
      chapters: (duration / 1800).round(),
      cover: id != 'nocover',
      series: id == 'dune' ? [('Dune', '1')] : const [],
      description:
          'A sample description for $title. It is long enough to run over '
          'more than one line, so the page can be checked with real text.',
    );
  }
  s.mediaProgress.addAll([
    s.progress('dune', time: 21000),
    s.progress('circe', time: 38000),
    s.progress('emma', finished: true),
  ]);
}
