/// Google Drive & YouTube URL helpers ported from
/// `frontend/src/lib/driveUtils.ts`.
abstract final class DriveUrlUtils {
  static final RegExp _driveFilePattern = RegExp(
    r'drive\.google\.com/(?:file/d/|open\?id=|uc\?(?:export=\w+&)?id=|thumbnail\?id=)([a-zA-Z0-9_-]{10,})',
  );
  static final RegExp _driveShortIdPattern = RegExp(r'^[a-zA-Z0-9_-]{20,}$');
  static final RegExp _youtubePattern = RegExp(
    r'(?:youtube\.com/(?:watch\?v=|embed/|shorts/)|youtu\.be/)([a-zA-Z0-9_-]{6,})',
  );

  /// Extracts a Google Drive file ID from a URL or raw ID string.
  static String? extractDriveFileId(String? input) {
    if (input == null) return null;
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final match = _driveFilePattern.firstMatch(trimmed);
    if (match != null) return match.group(1);
    if (!trimmed.contains('/') &&
        !trimmed.contains('.') &&
        _driveShortIdPattern.hasMatch(trimmed)) {
      return trimmed;
    }
    return null;
  }

  /// Extracts a YouTube video ID from standard, short, or Shorts URLs.
  static String? extractYoutubeId(String? url) {
    if (url == null) return null;
    final match = _youtubePattern.firstMatch(url.trim());
    return match?.group(1);
  }

  /// Returns an embeddable Google Drive `/preview` URL for a Drive ID/URL.
  static String? toDrivePreviewUrl(String? input) {
    final id = extractDriveFileId(input);
    if (id == null) return null;
    return 'https://drive.google.com/file/d/$id/preview';
  }

  /// Returns a high-resolution thumbnail URL (`sz=w1000`) for a Drive video.
  static String? toDriveThumbnailUrl(String? input, {int width = 1000}) {
    final id = extractDriveFileId(input);
    if (id == null) return null;
    return 'https://drive.google.com/thumbnail?id=$id&sz=w$width';
  }

  /// Returns `true` when [url] points directly to a native video stream.
  static bool isDirectVideoUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final lower = url.toLowerCase().split('?').first;
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m3u8') ||
        lower.endsWith('.webm');
  }

  /// Allowlist check for sandboxed `InAppWebView` media embeds.
  static bool isAllowedEmbedHost(Uri uri) {
    final host = uri.host.toLowerCase();
    return host == 'drive.google.com' ||
        host == 'docs.google.com' ||
        host.endsWith('.googlevideo.com') ||
        host == 'www.youtube.com' ||
        host == 'youtube.com' ||
        host == 'www.youtube-nocookie.com' ||
        host == 'youtube-nocookie.com';
  }
}
