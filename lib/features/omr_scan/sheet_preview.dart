// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';

/// How one answer reads against the key.
enum AnswerGrade { correct, wrong, review }

AnswerGrade gradeAnswer(String answer, String keyLetter) {
  if (answer == '?') {
    return AnswerGrade.review;
  }
  return answer == keyLetter ? AnswerGrade.correct : AnswerGrade.wrong;
}

/// Ink and fill for one grade. Flat colors only.
final class GradeStyle {
  const GradeStyle({required this.ink, required this.fill});

  final Color ink;
  final Color fill;

  static GradeStyle of(AnswerGrade grade) {
    switch (grade) {
      case AnswerGrade.correct:
        return const GradeStyle(
          ink: TdColors.gradeCorrect,
          fill: TdColors.gradeCorrectFill,
        );
      case AnswerGrade.wrong:
        return const GradeStyle(
          ink: TdColors.gradeWrong,
          fill: TdColors.gradeWrongFill,
        );
      case AnswerGrade.review:
        return const GradeStyle(
          ink: TdColors.gradeReview,
          fill: TdColors.reviewFill,
        );
    }
  }
}

/// Zoomable, color-coded map of one graded sheet. It shows how each mark was
/// read. It is not the photo.
class SheetPreview extends StatelessWidget {
  const SheetPreview({
    required this.roll,
    required this.setLetter,
    required this.answers,
    required this.keyLetters,
    super.key,
  });

  /// Ten roll cells: a digit, '?' unclear, or '-' blank.
  final List<String> roll;
  final String setLetter;
  final List<String> answers;
  final String keyLetters;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: TdColors.surface,
        borderRadius: BorderRadius.circular(TdRadius.card),
        border: Border.all(color: TdColors.hairline),
      ),
      child: InteractiveViewer(
        minScale: 1,
        maxScale: 3,
        child: Padding(
          padding: const EdgeInsets.all(TdSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const _Caption('Roll digits'),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: <Widget>[
                  for (final String c in roll)
                    _MiniCell(text: c, style: _rollStyle(c)),
                ],
              ),
              const SizedBox(height: TdSpace.sm),
              const _Caption('Set letter'),
              _MiniCell(text: setLetter, style: _setStyle(setLetter)),
              const SizedBox(height: TdSpace.sm),
              const _Caption('Answers'),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: <Widget>[
                  for (int q = 0; q < answers.length; q++)
                    _MiniCell(
                      text: answers[q],
                      style: GradeStyle.of(
                        gradeAnswer(
                          answers[q],
                          q < keyLetters.length ? keyLetters[q] : '',
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static GradeStyle _rollStyle(String c) {
    if (c == '?') {
      return GradeStyle.of(AnswerGrade.review);
    }
    return const GradeStyle(
      ink: TdColors.gradeRoll,
      fill: TdColors.gradeRollFill,
    );
  }

  static GradeStyle _setStyle(String c) {
    if (c == '?') {
      return GradeStyle.of(AnswerGrade.review);
    }
    return const GradeStyle(
      ink: TdColors.gradeSet,
      fill: TdColors.gradeSetFill,
    );
  }
}

/// Color legend for the preview: Correct, Wrong, Review, Roll, Set.
class GradeLegend extends StatelessWidget {
  const GradeLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: TdSpace.md,
      runSpacing: TdSpace.xs,
      children: <Widget>[
        _LegendItem('Correct', TdColors.gradeCorrect),
        _LegendItem('Wrong', TdColors.gradeWrong),
        _LegendItem('Review', TdColors.gradeReview),
        _LegendItem('Roll', TdColors.gradeRoll),
        _LegendItem('Set', TdColors.gradeSet),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
          child: const SizedBox(width: 12, height: 12),
        ),
        const SizedBox(width: TdSpace.xs),
        TdText(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: TdColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TdSpace.xs),
      child: TdText(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: TdColors.textSecondary,
        ),
      ),
    );
  }
}

class _MiniCell extends StatelessWidget {
  const _MiniCell({required this.text, required this.style});

  final String text;
  final GradeStyle style;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: SizedBox(
        width: 28,
        height: 28,
        child: Center(
          child: TdText(
            text.isEmpty ? '-' : text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: style.ink,
            ),
          ),
        ),
      ),
    );
  }
}
