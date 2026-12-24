import 'package:engrew_mob_app/core/utils/drive_url_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DriveUrlUtils', () {
    test('extracts file ID from Google Drive share URL and generates preview/thumb', () {
      const url =
          'https://drive.google.com/file/d/1AbCdEfGhIjKlMnOpQrStUvWxYz/view?usp=sharing';
      expect(
        DriveUrlUtils.extractDriveFileId(url),
        '1AbCdEfGhIjKlMnOpQrStUvWxYz',
      );
      expect(
        DriveUrlUtils.toDrivePreviewUrl(url),
        'https://drive.google.com/file/d/1AbCdEfGhIjKlMnOpQrStUvWxYz/preview',
      );
      expect(
        DriveUrlUtils.toDriveThumbnailUrl(url),
        'https://drive.google.com/thumbnail?id=1AbCdEfGhIjKlMnOpQrStUvWxYz&sz=w1000',
      );
    });

    test('extracts YouTube ID from watch and Shorts URLs', () {
      expect(
        DriveUrlUtils.extractYoutubeId(
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        ),
        'dQw4w9WgXcQ',
      );
      expect(
        DriveUrlUtils.extractYoutubeId(
          'https://www.youtube.com/shorts/abc123DEF',
        ),
        'abc123DEF',
      );
    });

    test('enforces WebView embed host allowlist strictly', () {
      expect(
        DriveUrlUtils.isAllowedEmbedHost(
          Uri.parse('https://drive.google.com/file/d/x/preview'),
        ),
        isTrue,
      );
      expect(
        DriveUrlUtils.isAllowedEmbedHost(
          Uri.parse('https://www.youtube-nocookie.com/embed/xyz'),
        ),
        isTrue,
      );
      expect(
        DriveUrlUtils.isAllowedEmbedHost(
          Uri.parse('https://evil.example.com/phish'),
        ),
        isFalse,
      );
    });

    test('detects direct MP4/HLS streams', () {
      expect(
        DriveUrlUtils.isDirectVideoUrl('https://cdn.engrew.com/intro.mp4?v=1'),
        isTrue,
      );
      expect(
        DriveUrlUtils.isDirectVideoUrl(
          'https://drive.google.com/file/d/abc/view',
        ),
        isFalse,
      );
    });
  });
}
