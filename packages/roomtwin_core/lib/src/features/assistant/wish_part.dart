import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../assistant/assistant.dart';
import '../../assistant/messages.dart';
import '../../data/providers.dart';
import '../../engine/layout_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/design.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/problem_line.dart';
import 'assistant_texts.dart';
import 'wish_keeper.dart';

/// Asks what the user would like, and shows what the AI made of it. Only for
/// those who turned the assistant on.
class WishPart extends ConsumerStatefulWidget {
  const WishPart({
    required this.projectId,
    required this.design,
    required this.spots,
    required this.granted,
    required this.onWishes,
    super.key,
  });

  final int projectId;
  final Design design;

  /// Where the items stand now.
  final List<EngineSpot> spots;

  /// Which wishes came true in the layout on the screen. Null when it was not
  /// made for them.
  final List<bool>? granted;

  /// Null when the wish is forgotten.
  final ValueChanged<EngineWishes?> onWishes;

  @override
  ConsumerState<WishPart> createState() => _WishPartState();
}

class _WishPartState extends ConsumerState<WishPart> {
  final _wish = TextEditingController();

  @override
  void dispose() {
    _wish.dispose();
    super.dispose();
  }

  WishKeeper get _keeper => ref.read(wishProvider(widget.projectId).notifier);

  Future<void> _ask(Assistant assistant) async {
    if (_wish.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final understood = await _keeper.ask(
      assistant,
      _wish.text,
      design: widget.design,
      spots: widget.spots,
      language: AppLocalizations.of(context).localeName,
    );
    if (understood == null || !mounted) return;
    widget.onWishes(understood.changesLayouts ? understood.wishes : null);
  }

  void _forget() {
    _wish.clear();
    _keeper.forget();
    widget.onWishes(null);
  }

  Future<void> _showMessage() {
    final l10n = AppLocalizations.of(context);
    final message = wishMessage(
      _wish.text,
      design: widget.design,
      spots: widget.spots,
      language: l10n.localeName,
    );
    return showFormSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.sentTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Gap.l),
          Text(
            const JsonEncoder.withIndent('  ').convert(message),
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assistant = ref.watch(assistantProvider);
    if (assistant == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(wishProvider(widget.projectId));
    final understood = state.understood;
    void ask() => unawaited(_ask(assistant));
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _wish,
            minLines: 1,
            maxLines: 4,
            maxLength: longestWish,
            textInputAction: TextInputAction.send,
            onSubmitted: state.isAsking ? null : (_) => ask(),
            decoration: InputDecoration(
              labelText: l10n.wishLabel,
              hintText: l10n.wishExample,
              counterText: '',
            ),
          ),
          const SizedBox(height: Gap.s),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ActionButton(
                icon: Icons.auto_awesome_outlined,
                label: l10n.wishAsk,
                onPressed: state.isAsking ? null : ask,
              ),
              TextButton(
                onPressed: () => unawaited(_showMessage()),
                child: Text(l10n.seeWhatIsSent),
              ),
            ],
          ),
          if (state.isAsking)
            Padding(
              padding: const EdgeInsets.only(top: Gap.m),
              child: LinearProgressIndicator(semanticsLabel: l10n.wishAsking),
            ),
          if (state.problem case final problem?)
            ProblemLine(assistantProblemText(l10n, problem)),
          if (understood != null) _understood(l10n, understood),
        ],
      ),
    );
  }

  Widget _understood(AppLocalizations l10n, UnderstoodWish understood) {
    final text = Theme.of(context).textTheme;
    final tokens = RoomTwinTokens.of(context);
    final EngineWishes(:list, :weights) = understood.wishes;
    final granted = widget.granted;
    final isJudged = granted != null && granted.length == list.length;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Gap.l),
          Text(l10n.understood, style: text.titleMedium),
          for (final line in weightTexts(l10n, weights))
            _Line(Icons.tune, tokens.pencil, line),
          for (final (index, wish) in list.indexed)
            if (!isJudged)
              _Line(
                Icons.tune,
                tokens.pencil,
                wishText(l10n, widget.design.items, wish),
              )
            else if (granted[index])
              _Line(
                Icons.check,
                tokens.action,
                wishText(l10n, widget.design.items, wish),
              )
            else
              _Line(
                Icons.close,
                tokens.redline,
                l10n.wishMissed(wishText(l10n, widget.design.items, wish)),
              ),
          if (understood.notPossible case final note?)
            _Line(Icons.info_outline, tokens.pencil, note)
          else if (!understood.changesLayouts)
            _Line(Icons.info_outline, tokens.pencil, l10n.understoodNothing),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _forget,
            child: Text(l10n.wishForget),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.color, this.text);

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Gap.s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: Gap.s),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
