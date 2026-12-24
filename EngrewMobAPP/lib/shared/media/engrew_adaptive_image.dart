import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../core/theme/engrew_colors.dart';
import '../../core/utils/drive_url_utils.dart';

/// Hybrid image renderer handling Engrew's mixed backend image formats:
/// 1. Inline `data:image/webp;base64,...` (returned by Vercel Serverless) with
///    an in-memory SHA-1 **LRU `Uint8List` decoded cache** for 120 FPS lists.
/// 2. Relative `/uploads/*` paths (returned by Docker/VPS), prefixed with [apiOrigin].
/// 3. Remote `https://*` URLs (including Google Drive thumbnail normalization).
/// 4. Deterministic branded initials fallback when missing or failed.
class EngrewAdaptiveImage extends StatelessWidget {
  const EngrewAdaptiveImage({
    super.key,
    required this.src,
    required this.size,
    this.apiOrigin = 'https://backend-red-xi-76.vercel.app',
    this.fallbackName = 'E',
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String? src;
  final double size;
  final String apiOrigin;
  final String fallbackName;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  static const int _maxCacheEntries = 100;
  static final LinkedHashMap<String, Uint8List> _base64Cache =
      LinkedHashMap<String, Uint8List>();

  /// Decodes and caches a `data:image/*;base64,...` URI (exposed for testing).
  @visibleForTesting
  static Uint8List? decodeDataUri(String uri) {
    final commaIndex = uri.indexOf(',');
    if (commaIndex == -1 || commaIndex >= uri.length - 1) return null;

    final key = sha1.convert(utf8.encode(uri)).toString();
    final cached = _base64Cache.remove(key);
    if (cached != null) {
      // Refresh LRU recency.
      _base64Cache[key] = cached;
      return cached;
    }

    try {
      final raw = base64Decode(uri.substring(commaIndex + 1).trim());
      if (_base64Cache.length >= _maxCacheEntries) {
        _base64Cache.remove(_base64Cache.keys.first);
      }
      _base64Cache[key] = raw;
      return raw;
    } on FormatException {
      return null;
    }
  }

  /// Resolves relative `/uploads/*` and Google Drive URLs.
  @visibleForTesting
  static String? resolveRemoteUrl(String? raw, String apiOrigin) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('/uploads/')) {
      final normalizedOrigin = apiOrigin.endsWith('/')
          ? apiOrigin.substring(0, apiOrigin.length - 1)
          : apiOrigin;
      return '$normalizedOrigin$trimmed';
    }
    if (trimmed.contains('drive.google.com/file/d/')) {
      return DriveUrlUtils.toDriveThumbnailUrl(trimmed) ?? trimmed;
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(size / 2);
    final raw = src?.trim();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cachePx = (size * dpr).round().clamp(32, 1024);

    Widget content;
    if (raw == null || raw.isEmpty) {
      content = _buildInitials();
    } else if (raw.startsWith('data:image/')) {
      final bytes = decodeDataUri(raw);
      content = bytes != null
          ? Image.memory(
              bytes,
              width: size,
              height: size,
              fit: fit,
              cacheWidth: cachePx,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _buildInitials(),
            )
          : _buildInitials();
    } else {
      final resolvedUrl = resolveRemoteUrl(raw, apiOrigin);
      content =
          (resolvedUrl != null &&
              (resolvedUrl.startsWith('https://') ||
                  resolvedUrl.startsWith('http://')))
          ? CachedNetworkImage(
              imageUrl: resolvedUrl,
              width: size,
              height: size,
              fit: fit,
              memCacheWidth: cachePx,
              placeholder: (_, _) => _buildInitials(muted: true),
              errorWidget: (_, _, _) => _buildInitials(),
            )
          : _buildInitials();
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(width: size, height: size, child: content),
    );
  }

  Widget _buildInitials({bool muted = false}) {
    final letter = fallbackName.trim().isNotEmpty
        ? fallbackName.trim().characters.first.toUpperCase()
        : 'E';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: muted
              ? const [EngrewColors.teal200, EngrewColors.teal100]
              : const [EngrewColors.teal700, EngrewColors.teal900],
        ),
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: muted ? EngrewColors.teal900 : Colors.white,
          fontSize: (size * 0.42).clamp(11, 42),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
