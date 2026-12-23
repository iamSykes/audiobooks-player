import 'package:audiobooks/core/html_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('descriptions keep their lines and lose their tags', () {
    expect(
      htmlToText('<p>One &amp; <b>two</b></p>\n<p>Three<br>Four&#8217;s</p>'),
      'One & two\n\nThree\nFour’s',
    );
    expect(htmlToText('<ul><li>A</li><li>B</li></ul>'), '• A\n• B');
    expect(htmlToText('Plain\n\ntext, 3 < 4 > 2'), 'Plain\n\ntext, 3 < 4 > 2');
    // Escaped tags are text, and nonsense codes stay as they are.
    expect(
      htmlToText('<p>&lt;b&gt; &unknown; &#xD800;</p>'),
      '<b> &unknown; &#xD800;',
    );
    expect(htmlToText(''), '');
  });
}
