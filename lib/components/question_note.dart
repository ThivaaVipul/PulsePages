import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/theme.dart';

/// A sticky note with something the AI can't know. The user taps an answer,
/// types one or skips it.
class QuestionNote extends StatefulWidget {
  final String question;
  final List<String> answers;

  /// Gets an empty text when the question was skipped.
  final ValueChanged<String> onAnswer;

  const QuestionNote({
    super.key,
    required this.question,
    required this.answers,
    required this.onAnswer,
  });

  @override
  State<QuestionNote> createState() => _QuestionNoteState();
}

class _QuestionNoteState extends State<QuestionNote> {
  final _answer = TextEditingController();
  late bool _isTyping = widget.answers.isEmpty;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _sendTyped() {
    final answer = _answer.text.trim();
    if (answer.isNotEmpty) widget.onAnswer(answer);
  }

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 1.2 * pi / 180,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Material(
            color: const Color(0xFFFFF3B8),
            elevation: 6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 12, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.question,
                    style: const TextStyle(
                      fontSize: 21,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isTyping)
                    _buildField()
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (index, answer) in widget.answers.indexed)
                          ComicButton(
                            answer,
                            color:
                                index == 0 ? AppColors.yellow : AppColors.paper,
                            onPressed: () => widget.onAnswer(answer),
                          ),
                        ComicButton(
                          'Type it…',
                          onPressed: () => setState(() => _isTyping = true),
                        ),
                      ],
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => widget.onAnswer(''),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.muted,
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: -11,
            child: Transform.rotate(
              angle: -0.05,
              child: const ColoredBox(
                color: Color(0xD9FF8FB4),
                child: SizedBox(width: 74, height: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _answer,
            // Not without a tap, because the keyboard would cover the day.
            autofocus: widget.answers.isNotEmpty,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Your answer',
              counterText: '',
            ),
            onSubmitted: (_) => _sendTyped(),
          ),
        ),
        const SizedBox(width: 8),
        ComicButton.main('OK', onPressed: _sendTyped),
      ],
    );
  }
}
