import 'package:engrew_mob_app/features/practice/domain/entities/practice_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PracticeShortItem', () {
    test('resolves localized title and Drive thumbnail automatically', () {
      final item = PracticeShortItem.fromJson({
        'id': 'short-1',
        'title': 'Greetings',
        'titleHe': 'ברכות',
        'titleAr': 'تحيات',
        'videoUrl':
            'https://drive.google.com/file/d/1AbCdEfGhIjKlMnOpQrStUvWxYz/view',
        'levelCode': 'A1',
        'likeCount': 12,
        'interactions': [
          {'isLiked': true, 'isSaved': false},
        ],
      });

      expect(item.localizedTitle('he'), 'ברכות');
      expect(item.localizedTitle('ar'), 'تحيات');
      expect(item.localizedTitle('en'), 'Greetings');
      expect(item.isLiked, isTrue);
      expect(item.isSaved, isFalse);
      expect(
        item.resolvedThumbnail,
        'https://drive.google.com/thumbnail?id=1AbCdEfGhIjKlMnOpQrStUvWxYz&sz=w1000',
      );
    });
  });

  group('GameItem', () {
    test('extracts flashcards from configJson cleanly', () {
      final game = GameItem.fromJson({
        'id': 'g-1',
        'title': 'Basics',
        'titleHe': 'בסיס',
        'gameType': 'FLASHCARD',
        'level': 'BEGINNER',
        'pointsReward': 30,
        'configJson': {
          'cards': [
            {
              'hebrew': 'שָׁלוֹם',
              'english': 'Hello / Peace',
              'transliteration': 'Shalom',
            },
          ],
        },
      });

      final cards = game.extractFlashcards();
      expect(cards.length, 1);
      expect(cards.first.front, 'שָׁלוֹם');
      expect(cards.first.back, 'Hello / Peace');
      expect(cards.first.transliteration, 'Shalom');
    });
  });

  group('StoreCosmeticItem', () {
    test('localizes name across EN, HE, AR', () {
      final item = StoreCosmeticItem.fromJson({
        'id': 'item-1',
        'type': 'AVATAR_FRAME',
        'rarity': 'LEGENDARY',
        'coinCost': 150,
        'nameEn': 'Rainbow Crown',
        'nameHe': 'כתר קשת',
        'nameAr': 'تاج قوس قزح',
      });
      expect(item.localizedName('he'), 'כתר קשת');
      expect(item.localizedName('ar'), 'تاج قوس قزح');
      expect(item.coinCost, 150);
    });
  });
}
