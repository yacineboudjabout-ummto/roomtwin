import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../assistant/assistant.dart';
import '../../data/preferences_repository.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/card_group.dart';
import '../../widgets/problem_line.dart';
import '../../widgets/run_and_report.dart';
import 'assistant_texts.dart';

/// Says what the assistant sends and to whom, and turns it on or off.
class AssistantScreen extends ConsumerWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(preferencesProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.assistant)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: Gap.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.l, Gap.l, Gap.l, 0),
                child: Text(l10n.assistantIntro),
              ),
              _Facts(
                title: l10n.sentTitle,
                icon: Icons.upload_outlined,
                lines: [
                  l10n.sentWish,
                  l10n.sentRoom,
                  l10n.sentItems,
                  l10n.sentReasons,
                ],
              ),
              _Facts(
                title: l10n.notSentTitle,
                icon: Icons.lock_outline,
                lines: [
                  l10n.notSentPictures,
                  l10n.notSentNames,
                  l10n.notSentPlace,
                ],
              ),
              _Facts(
                title: l10n.whoGetsItTitle,
                icon: Icons.dns_outlined,
                lines: [l10n.whoGetsIt],
              ),
              if (now != null)
                Padding(
                  padding: const EdgeInsets.all(Gap.l),
                  child: now.agreedToAssistant ? _TurnOff(now) : _TurnOn(now),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.title, required this.icon, required this.lines});

  final String title;
  final IconData icon;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => CardGroup(
    title: title,
    icon: icon,
    children: [
      for (final line in lines)
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.l,
            vertical: Gap.m,
          ),
          child: Text(line),
        ),
    ],
  );
}

class _TurnOff extends ConsumerWidget {
  const _TurnOff(this.now);

  final Preferences now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.assistantIsOn),
        if (now.assistantAccess case final access?)
          // Addresses are read from left to right in every language.
          Text('\u2066${access.address}\u2069'),
        const SizedBox(height: Gap.m),
        ActionButton(
          icon: Icons.power_settings_new,
          label: l10n.turnOff,
          onPressed: () => unawaited(
            runAndReport(
              context,
              () => ref
                  .read(preferencesRepositoryProvider)
                  .save(now.copyWith(agreedToAssistant: false)),
            ),
          ),
        ),
      ],
    );
  }
}

class _TurnOn extends ConsumerStatefulWidget {
  const _TurnOn(this.now);

  final Preferences now;

  @override
  ConsumerState<_TurnOn> createState() => _TurnOnState();
}

class _TurnOnState extends ConsumerState<_TurnOn> {
  late final _address = TextEditingController(
    text: widget.now.assistantAccess?.address.toString(),
  );
  late final _code = TextEditingController(
    text: widget.now.assistantAccess?.code,
  );
  var _tried = false;
  var _isChecking = false;
  AssistantProblem? _problem;

  @override
  void dispose() {
    _address.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _agree() async {
    final (address, code) = (serverAddress(_address.text), _code.text.trim());
    setState(() {
      _tried = true;
      _problem = null;
    });
    if (address == null || code.isEmpty) return;
    final access = AssistantAccess(address: address, code: code);
    setState(() => _isChecking = true);
    try {
      await ref.read(connectAssistantProvider)(access).check();
    } on AssistantException catch (error) {
      if (mounted) setState(() => _problem = error.problem);
      return;
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
    // Whoever left before the answer came has not agreed.
    if (!mounted) return;
    await runAndReport(
      context,
      () => ref
          .read(preferencesRepositoryProvider)
          .save(
            widget.now.copyWith(
              agreedToAssistant: true,
              assistantAccess: access,
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problem = _problem;
    void changed(String _) => setState(() => _problem = null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.serverHint),
        const SizedBox(height: Gap.m),
        TextField(
          controller: _address,
          keyboardType: TextInputType.url,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          onChanged: changed,
          decoration: InputDecoration(
            labelText: l10n.serverAddress,
            errorMaxLines: 3,
            errorText: _tried && serverAddress(_address.text) == null
                ? l10n.addressWrong
                : null,
          ),
        ),
        const SizedBox(height: Gap.m),
        TextField(
          controller: _code,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: changed,
          onSubmitted: (_) => unawaited(_agree()),
          decoration: InputDecoration(
            labelText: l10n.accessCode,
            errorMaxLines: 3,
            errorText: _tried && _code.text.trim().isEmpty
                ? l10n.accessCodeMissing
                : null,
          ),
        ),
        if (problem != null) ProblemLine(assistantProblemText(l10n, problem)),
        const SizedBox(height: Gap.l),
        ActionButton(
          icon: Icons.check,
          label: l10n.agreeAndTurnOn,
          isMain: true,
          onPressed: _isChecking ? null : () => unawaited(_agree()),
        ),
        if (_isChecking)
          const Padding(
            padding: EdgeInsets.only(top: Gap.m),
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}
