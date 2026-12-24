import 'package:engrew_mob_app/shared/media/engrew_adaptive_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EngrewAdaptiveImage', () {
    test('decodes and caches valid base64 data URI', () {
      const dataUri =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      final first = EngrewAdaptiveImage.decodeDataUri(dataUri);
      final second = EngrewAdaptiveImage.decodeDataUri(dataUri);
      expect(first, isNotNull);
      expect(identical(first, second), isTrue);
    });

    test('resolves relative /uploads/ path with API origin', () {
      final url = EngrewAdaptiveImage.resolveRemoteUrl(
        '/uploads/avatars/a.webp',
        'https://api.engrew.com/',
      );
      expect(url, 'https://api.engrew.com/uploads/avatars/a.webp');
    });
  });
}
