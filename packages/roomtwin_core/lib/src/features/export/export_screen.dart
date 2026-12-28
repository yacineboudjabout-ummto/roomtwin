import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../editor/room_editor.dart';
import '../../engine/room_engine.dart';
import '../../export/pdf.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/design.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../units/digits.dart';
import '../../widgets/choice_row.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/message_view.dart';
import '../../widgets/problem_text.dart';
import 'file_actions.dart';
import 'plan_sheet.dart';
import 'room_files.dart';

/// Turns a room into a file, and shows what it will look like.
class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({required this.projectId, super.key});

  final int projectId;

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  var _kind = ExportKind.pdf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final editor = ref.watch(roomEditorProvider(widget.projectId));
    final project = ref.watch(projectProvider(widget.projectId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.export)),
      body: switch ((editor, project)) {
        (AsyncData(value: null), _) => MessageView(
          title: l10n.roomMissing,
          actionLabel: l10n.backToRooms,
          onAction: () => context.go(Routes.rooms),
        ),
        (AsyncError(), _) || (_, AsyncError()) => MessageView(
          title: l10n.loadFailed,
          actionLabel: l10n.tryAgain,
          onAction: () => ref
            ..invalidate(roomEditorProvider(widget.projectId))
            ..invalidate(projectProvider(widget.projectId)),
        ),
        (AsyncData(value: final state?), AsyncData(value: final project?)) =>
          _body(
            state.design,
            project.isSample ? l10n.sampleRoomName : project.name,
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _body(Design design, String name) {
    final l10n = AppLocalizations.of(context);
    final PlanSheet sheet;
    try {
      checkRoom(design.room);
      sheet = PlanSheet(
        design: design,
        name: name,
        date: withSameDigits(
          MaterialLocalizations.of(context)
              .formatShortDate(ref.watch(todayProvider)),
        ),
        format: MeasureFormat.watch(context, ref),
        direction: Directionality.of(context),
      );
    } on EngineFailure catch (failure) {
      return MessageView(
        title: problemText(l10n, failure.problem),
        actionLabel: l10n.backToRooms,
        onAction: () => context.go(Routes.rooms),
      );
    }
    final preview = switch (_kind) {
      ExportKind.pdf => sheet.pages,
      ExportKind.picture => [sheet.picture],
      ExportKind.model => const <DrawnPage>[],
    };
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: Gap.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
              child: ChoiceRow(
                selected: _kind,
                onSelected: (kind) => setState(() => _kind = kind),
                options: {
                  ExportKind.pdf: l10n.exportPdf,
                  ExportKind.picture: l10n.exportPicture,
                  ExportKind.model: l10n.exportModel,
                },
              ),
            ),
            if (preview.isNotEmpty) _Preview(preview),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, Gap.s),
              child: Text(switch (_kind) {
                ExportKind.pdf => l10n.exportPdfHelp(sheet.scale.name),
                ExportKind.picture => l10n.exportPictureHelp,
                ExportKind.model => l10n.exportModelHelp,
              }),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
              child: FileActions(
                // A message about one kind says nothing about another.
                key: ValueKey(_kind),
                make: () => makeRoomFile(sheet, _kind),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The pages as they will be, side by side. The words below say the same.
class _Preview extends StatelessWidget {
  const _Preview(this.pages);

  final List<DrawnPage> pages;

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height * 0.45).clamp(
      200.0,
      480.0,
    );
    return ExcludeSemantics(
      child: SizedBox(
        height: height + Gap.l,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, 0),
            child: Row(
              children: [
                for (final (index, page) in pages.indexed) ...[
                  if (index > 0) const SizedBox(width: Gap.m),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: height,
                      maxWidth: constraints.maxWidth - 2 * Gap.xl,
                    ),
                    child: AspectRatio(
                      aspectRatio: page.size.aspectRatio,
                      child: CustomPaint(painter: _PagePainter(page)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PagePainter extends CustomPainter {
  const _PagePainter(this.page);

  final DrawnPage page;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF))
      ..clipRect(Offset.zero & size)
      ..scale(size.width / page.size.width);
    page.paint(canvas);
  }

  @override
  bool shouldRepaint(_PagePainter old) => old.page != page;
}
