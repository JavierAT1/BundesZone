import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;

import '../models/league_match.dart';
import '../models/team_crest_catalog.dart';
import '../utils/svg_style_utils.dart';

final Map<String, Future<String>> _svgCache = {};
final Map<String, Future<Uint8List>> _rasterCache = {};

class TeamCrest extends StatelessWidget {
  const TeamCrest({
    required this.team,
    this.catalog = TeamCrestCatalog.empty,
    this.size = 44,
    super.key,
  });

  final LeagueTeam team;
  final TeamCrestCatalog catalog;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = catalog.resolve(team);
    if (url == null) return _fallback();

    final isSvg =
        Uri.tryParse(url)?.path.toLowerCase().endsWith('.svg') == true;
    if (isSvg) {
      return _SvgTeamCrest(url: url, size: size, fallback: _fallback);
    }
    return _RasterTeamCrest(url: url, size: size, fallback: _fallback);
  }

  Widget _fallback() {
    final shortName = team.shortName?.trim();
    final source = shortName == null || shortName.isEmpty
        ? team.name
        : shortName;
    final words = source
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList(growable: false);
    final initials = words.length > 1
        ? words.take(2).map((word) => word.substring(0, 1).toUpperCase()).join()
        : words.isEmpty
        ? ''
        : words.first
              .substring(0, words.first.length > 1 ? 2 : 1)
              .toUpperCase();

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF263541),
        borderRadius: BorderRadius.circular(size * 0.23),
        border: Border.all(color: const Color(0xFF394B59)),
      ),
      child: Text(
        initials.isEmpty ? '⚽' : initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.28,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _SvgTeamCrest extends StatefulWidget {
  const _SvgTeamCrest({
    required this.url,
    required this.size,
    required this.fallback,
  });

  final String url;
  final double size;
  final Widget Function() fallback;

  @override
  State<_SvgTeamCrest> createState() => _SvgTeamCrestState();
}

class _SvgTeamCrestState extends State<_SvgTeamCrest> {
  late Future<String> _svgFuture;

  @override
  void initState() {
    super.initState();
    _svgFuture = _cachedSvg(widget.url);
  }

  @override
  void didUpdateWidget(covariant _SvgTeamCrest oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _svgFuture = _cachedSvg(widget.url);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _svgFuture,
      builder: (context, snapshot) {
        final svg = snapshot.data;
        if (svg == null || snapshot.hasError) return widget.fallback();
        return _crestSurface(
          widget.size,
          SvgPicture.string(
            svg,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) {
              _svgCache.remove(widget.url);
              return widget.fallback();
            },
          ),
        );
      },
    );
  }
}

class _RasterTeamCrest extends StatefulWidget {
  const _RasterTeamCrest({
    required this.url,
    required this.size,
    required this.fallback,
  });

  final String url;
  final double size;
  final Widget Function() fallback;

  @override
  State<_RasterTeamCrest> createState() => _RasterTeamCrestState();
}

class _RasterTeamCrestState extends State<_RasterTeamCrest> {
  late Future<Uint8List> _imageFuture;

  @override
  void initState() {
    super.initState();
    _imageFuture = _cachedRaster(widget.url);
  }

  @override
  void didUpdateWidget(covariant _RasterTeamCrest oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _imageFuture = _cachedRaster(widget.url);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _imageFuture,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || snapshot.hasError) return widget.fallback();
        return _crestSurface(
          widget.size,
          Image.memory(
            bytes,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) {
              _rasterCache.remove(widget.url);
              return widget.fallback();
            },
          ),
        );
      },
    );
  }
}

Widget _crestSurface(double size, Widget child) {
  return Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.04),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(size * 0.2),
    ),
    child: child,
  );
}

Future<String> _cachedSvg(String url) => _svgCache.putIfAbsent(url, () async {
  try {
    final response = await _requestImage(url);
    return inlineSvgClassStyles(response.body);
  } on Object {
    _svgCache.remove(url);
    rethrow;
  }
});

Future<Uint8List> _cachedRaster(String url) =>
    _rasterCache.putIfAbsent(url, () async {
      try {
        final response = await _requestImage(url);
        return response.bodyBytes;
      } on Object {
        _rasterCache.remove(url);
        rethrow;
      }
    });

Future<http.Response> _requestImage(String url) async {
  final uri = Uri.parse(url);
  for (var attempt = 0; attempt < 4; attempt++) {
    late final http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: const {
              'Accept': 'image/svg+xml,image/*;q=0.9,*/*;q=0.8',
              'User-Agent': 'BundesZone Flutter app',
            },
          )
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      if (attempt == 3) rethrow;
      await Future<void>.delayed(Duration(seconds: attempt + 1));
      continue;
    } on SocketException {
      if (attempt == 3) rethrow;
      await Future<void>.delayed(Duration(seconds: attempt + 1));
      continue;
    } on http.ClientException {
      if (attempt == 3) rethrow;
      await Future<void>.delayed(Duration(seconds: attempt + 1));
      continue;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }

    final retryable = response.statusCode == 429 || response.statusCode >= 500;
    if (!retryable || attempt == 3) {
      throw http.ClientException(
        'No se pudo cargar el escudo (${response.statusCode}).',
        uri,
      );
    }

    await Future<void>.delayed(_retryDelay(response, attempt));
  }

  throw http.ClientException('No se pudo cargar el escudo.', uri);
}

Duration _retryDelay(http.Response response, int attempt) {
  final retryAfter = response.headers['retry-after'];
  final seconds = int.tryParse(retryAfter ?? '');
  if (seconds != null && seconds > 0) {
    return Duration(seconds: seconds > 15 ? 15 : seconds);
  }
  if (retryAfter != null) {
    try {
      final retryDate = HttpDate.parse(retryAfter);
      final secondsUntilRetry = retryDate.difference(DateTime.now()).inSeconds;
      if (secondsUntilRetry > 0) {
        return Duration(
          seconds: secondsUntilRetry > 15 ? 15 : secondsUntilRetry,
        );
      }
    } on FormatException {
      // Use exponential backoff when the header is not a valid HTTP date.
    }
  }
  return Duration(seconds: attempt + 1);
}
