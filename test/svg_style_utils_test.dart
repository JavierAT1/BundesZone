import 'package:flutter_test/flutter_test.dart';
import 'package:bundeszone/utils/svg_style_utils.dart';

void main() {
  test('converts SVG class color rules to inline attributes', () {
    const svg = '''
<svg xmlns="http://www.w3.org/2000/svg">
  <style type="text/css">.st0{fill:#FFFFFF;}.st1{fill:#E30613;stroke:#000000;}</style>
  <path class="st0" d="M0 0"/>
  <path class="st1" d="M1 1"/>
</svg>
''';

    final normalized = inlineSvgClassStyles(svg);

    expect(normalized, isNot(contains('<style')));
    expect(normalized, contains('<path d="M0 0" fill="#FFFFFF"/>'));
    expect(
      normalized,
      contains('<path d="M1 1" fill="#E30613" stroke="#000000"/>'),
    );
  });
}
