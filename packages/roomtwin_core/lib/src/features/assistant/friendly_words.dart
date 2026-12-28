import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../assistant/assistant.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/problem_line.dart';
import 'assistant_texts.dart';

/// Offers to say the reasons for a layout in friendlier words. The exact ones
/// always stay on the screen below. Only for those who turned the assistant on.
class FriendlyWords extends ConsumerStatefulWidget {
  const FriendlyWords({required this.better, required this.worse, super.key});

  /// Without any names the user gave: this is what is sent.
  final List<String> better;
  final List<String> worse;

  @override
  ConsumerState<FriendlyWords> createState() => _FriendlyWordsState();
}

class _FriendlyWordsState extends ConsumerState<FriendlyWords> {
  String? _text;
  AssistantProblem? _problem;
  var _isAsking = false;

  @override
  void didUpdateWidget(FriendlyWords old) {
    super.didUpdateWidget(old);
    if (_isSame(old)) return;
    // Words about another layout would be wrong here.
    _text = null;
    _problem = null;
    _isAsking = false;
  }

  bool _isSame(FriendlyWords other) =>
      listEquals(other.better, widget.better) &&
      listEquals(other.worse, widget.worse);

  Future<void> _ask(Assistant assistant) async {
    final asked = widget;
    setState(() {
      _isAsking = true;
      _problem = null;
    });
    String? text;
    AssistantProblem? problem;
    try {
      text = await assistant.explain(
        better: asked.better,
        worse: asked.worse,
        language: AppLocalizations.of(context).localeName,
      );
    } on AssistantException catch (error) {
      problem = error.problem;
    }
    if (!mounted || !_isSame(asked)) return;
    setState(() {
      _text = text;
      _problem = problem;
      _isAsking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final assistant = ref.watch(assistantProvider);
    if (assistant == null || widget.better.isEmpty && widget.worse.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final (words, problem) = (_text, _problem);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: words != null
          ? Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(words, style: text.bodyLarge),
                  const SizedBox(height: Gap.xs),
                  Text(l10n.writtenByAi, style: text.bodySmall),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ActionButton(
                  icon: Icons.auto_awesome_outlined,
                  label: l10n.sayItSimply,
                  onPressed: _isAsking
                      ? null
                      : () => unawaited(_ask(assistant)),
                ),
                if (_isAsking)
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.m),
                    child: LinearProgressIndicator(
                      semanticsLabel: l10n.sayingItSimply,
                    ),
                  ),
                if (problem != null)
                  ProblemLine(assistantProblemText(l10n, problem)),
              ],
            ),
    );
  }
}
