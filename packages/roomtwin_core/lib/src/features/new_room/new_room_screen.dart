import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../engine/room_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/room.dart';
import '../../plan/plan_view.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../units/display_measure.dart';
import '../../widgets/action_button.dart';
import '../../widgets/choice_row.dart';
import '../../widgets/length_field.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/problem_line.dart';
import '../../widgets/problem_text.dart';
import '../../widgets/run_and_report.dart';

enum _Shape { rectangle, l }

/// Type the sizes of a room and watch its plan appear.
class NewRoomScreen extends ConsumerStatefulWidget {
  const NewRoomScreen({super.key});

  @override
  ConsumerState<NewRoomScreen> createState() => _NewRoomScreenState();
}

class _NewRoomScreenState extends ConsumerState<NewRoomScreen> {
  final _name = TextEditingController();
  final _width = LengthController();
  final _depth = LengthController();
  final _cutWidth = LengthController();
  final _cutDepth = LengthController();
  final _ceiling = LengthController();
  var _shape = _Shape.rectangle;

  /// Mistakes are shown once the user has tried to create the room.
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    for (final field in [_width, _depth, _cutWidth, _cutDepth, _ceiling]) {
      field.dispose();
    }
    super.dispose();
  }

  /// The room as typed so far. Both are null while a number is missing.
  ({Room? room, EngineProblem? problem}) _read(LengthUnit unit) {
    final width = _width.read(unit);
    final depth = _depth.read(unit);
    final ceiling = _ceiling.read(unit);
    if (width == null || depth == null || ceiling == null) {
      return (room: null, problem: null);
    }
    try {
      switch (_shape) {
        case _Shape.rectangle:
          return (
            room: drawRectangle(
              width: width,
              depth: depth,
              ceilingHeight: ceiling,
            ),
            problem: null,
          );
        case _Shape.l:
          final cutWidth = _cutWidth.read(unit);
          final cutDepth = _cutDepth.read(unit);
          if (cutWidth == null || cutDepth == null) {
            return (room: null, problem: null);
          }
          return (
            room: drawLShape(
              width: width,
              depth: depth,
              cutWidth: cutWidth,
              cutDepth: cutDepth,
              ceilingHeight: ceiling,
            ),
            problem: null,
          );
      }
    } on EngineFailure catch (failure) {
      return (room: null, problem: failure.problem);
    }
  }

  Future<void> _create(LengthUnit unit) async {
    setState(() => _tried = true);
    final room = _read(unit).room;
    if (room == null) return;
    final typed = _name.text.trim();
    final name = typed.isEmpty
        ? AppLocalizations.of(context).defaultRoomName
        : typed;
    final id = await runAndReport(
      context,
      () => ref.read(projectRepositoryProvider).create(name: name, room: room),
    );
    if (id != null && mounted) context.go(Routes.room(id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final unit = MeasureFormat.watch(context, ref).unit;
    final (:room, :problem) = _read(unit);

    Widget field(LengthController controller, String label) => Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: LengthField(
        controller: controller,
        label: label,
        showError: _tried,
        onChanged: () => setState(() {}),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.newRoom)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.xl, 0, Gap.xl, Gap.xxl),
          children: [
            Container(
              // Large words need more room than a plan.
              height: room == null ? null : 240,
              constraints: const BoxConstraints(minHeight: 240),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: RoomTwinTokens.of(context).actionSoft,
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: room == null
                  ? Padding(
                      padding: const EdgeInsets.all(Gap.l),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SignPatch(Icons.architecture, size: 64),
                          const SizedBox(height: Gap.m),
                          Text(
                            l10n.previewEmpty,
                            textAlign: TextAlign.center,
                            style: text.bodyMedium,
                          ),
                        ],
                      ),
                    )
                  : ExcludeSemantics(
                      child: PlanDrawing(room: room, showHandles: false),
                    ),
            ),
            const SizedBox(height: Gap.l),
            ChoiceRow(
              label: l10n.shape,
              selected: _shape,
              onSelected: (shape) => setState(() => _shape = shape),
              options: {
                _Shape.rectangle: l10n.shapeRectangle,
                _Shape.l: l10n.shapeL,
              },
            ),
            field(_width, l10n.roomWidth),
            field(_depth, l10n.roomDepth),
            if (_shape == _Shape.l) ...[
              field(_cutWidth, l10n.cutWidth),
              field(_cutDepth, l10n.cutDepth),
            ],
            field(_ceiling, l10n.ceilingHeight),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.l),
              child: TextField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.roomName),
              ),
            ),
            if (_tried && problem != null)
              ProblemLine(problemText(l10n, problem)),
            FilledButton(
              onPressed: () => _create(unit),
              child: Text(l10n.createRoom),
            ),
          ],
        ),
      ),
    );
  }
}
