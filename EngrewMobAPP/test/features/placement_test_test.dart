import 'package:engrew_mob_app/features/placement_test/data/placement_test_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PlacementAssessmentItem and PlacementResult parse accurately', () {
    final assessment = PlacementAssessmentItem.fromJson({
      'id': 'pt-1',
      'slug': 'english-cefr',
      'title': 'English Placement Test',
      'titleHe': 'מבחן רמה באנגלית',
      'targetLanguage': 'en',
      'durationMinutes': 20,
      'maxMistakes': 4,
    });
    final result = PlacementResult.fromJson({
      'submission': {
        'evaluatedLevel': 'B2',
        'score': 28,
        'totalQuestions': 36,
        'stoppedEarly': false,
      },
    });
    expect(assessment.localizedTitle('he'), 'מבחן רמה באנגלית');
    expect(assessment.maxMistakes, 4);
    expect(result.evaluatedLevel, 'B2');
    expect(result.score, 28);
  });
}
