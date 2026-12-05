String inlineSvgClassStyles(String svg) {
  var normalized = svg
      .replaceFirst(RegExp(r'^\s*<\?xml[^>]*\?>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<!DOCTYPE[^>]*>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
  final classStyles = <String, Map<String, String>>{};
  final styleBlocks = RegExp(
    r'<style\b[^>]*>([\s\S]*?)</style\s*>',
    caseSensitive: false,
  );
  const supportedProperties = {
    'fill',
    'stroke',
    'fill-rule',
    'clip-rule',
    'stroke-width',
    'stroke-linecap',
    'stroke-linejoin',
    'opacity',
    'fill-opacity',
    'stroke-opacity',
  };

  for (final block in styleBlocks.allMatches(normalized)) {
    final css = block.group(1) ?? '';
    for (final rule in RegExp(r'\.([\w-]+)\s*\{([^{}]*)\}').allMatches(css)) {
      final properties = <String, String>{};
      for (final declaration in RegExp(
        r'([\w-]+)\s*:\s*([^;]+)',
      ).allMatches(rule.group(2)!)) {
        final property = declaration.group(1)!.toLowerCase();
        if (supportedProperties.contains(property)) {
          properties[property] = declaration
              .group(2)!
              .trim()
              .replaceAll(RegExp(r'\s*!important\s*$'), '');
        }
      }
      if (properties.isNotEmpty) {
        classStyles[rule.group(1)!] = properties;
      }
    }
  }

  normalized = normalized.replaceAllMapped(
    RegExp(r'<([A-Za-z][\w:.-]*)([^<>]*?)(/?)>'),
    (tagMatch) {
      final tagName = tagMatch.group(1)!;
      var attributes = tagMatch.group(2)!;
      final classMatch = RegExp(r'''\s*\bclass\s*=\s*(["'])(.*?)\1''')
          .firstMatch(attributes);
      if (classMatch == null) return tagMatch.group(0)!;

      final inlineStyles = <String, String>{};
      for (final className in classMatch.group(2)!.split(RegExp(r'\s+'))) {
        inlineStyles.addAll(classStyles[className] ?? const {});
      }

      attributes = attributes.replaceRange(
        classMatch.start,
        classMatch.end,
        '',
      );
      final injectedStyles = StringBuffer();
      for (final entry in inlineStyles.entries) {
        final attributeExists = RegExp(
          '\\b${RegExp.escape(entry.key)}\\s*=',
          caseSensitive: false,
        ).hasMatch(attributes);
        if (attributeExists) continue;
        final value = entry.value
            .replaceAll('&', '&amp;')
            .replaceAll('"', '&quot;')
            .replaceAll('<', '&lt;');
        injectedStyles.write(' ${entry.key}="$value"');
      }

      return '<$tagName$attributes${injectedStyles.toString()}${tagMatch.group(3)}>';
    },
  );
  normalized = normalized.replaceAll(styleBlocks, '');

  normalized = normalized.replaceFirstMapped(RegExp(r'<svg\b([^>]*)>'), (tag) {
    var attributes = tag.group(1)!;
    if (RegExp(r'\bviewBox\s*=', caseSensitive: false).hasMatch(attributes)) {
      attributes = attributes.replaceAll(
        RegExp(
          r'''\s+(?:width|height)\s*=\s*(["'])[^"']*(?:mm|cm|in|pt|pc)["']''',
          caseSensitive: false,
        ),
        '',
      );
    }
    return '<svg$attributes>';
  });
  return normalized;
}
