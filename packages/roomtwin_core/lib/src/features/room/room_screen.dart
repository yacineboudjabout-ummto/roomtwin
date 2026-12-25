import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../engine/room_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/room.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/message_view.dart';
import '../../widgets/run_and_report.dart';

class RoomScreen extends ConsumerWidget {
  const RoomScreen({required this.projectId, super.key});

  final int projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(projectProvider(projectId));
    final project = state.value;
    // The sample follows the language of the app; other names are the user's.
    final name = project == null
        ? ''
        : project.isSample
        ? l10n.sampleRoomName
        : project.name;
    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          if (project != null)
            IconButton(
              tooltip: l10n.deleteRoom,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref, project.id, name),
            ),
        ],
      ),
      body: switch (state) {
        AsyncData(value: final project?) => _Measurements(project.room),
        AsyncData() => MessageView(
          title: l10n.roomMissing,
          actionLabel: l10n.backToRooms,
          onAction: () => context.go(Routes.rooms),
        ),
        AsyncError() => MessageView(
          title: l10n.loadFailed,
          actionLabel: l10n.tryAgain,
          onAction: () => ref.invalidate(projectProvider(projectId)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    int id,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.deleteRoomQuestion(name)),
          content: Text(l10n.deleteRoomBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.keepRoom),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: RoomTwinTokens.of(context).redline,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.deleteRoom),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await runAndReport(context, () async {
      await ref.read(projectRepositoryProvider).delete(id);
      return true;
    });
    if (deleted != null && context.mounted) context.go(Routes.rooms);
  }
}

class _Measurements extends StatelessWidget {
  const _Measurements(this.room);

  final Room room;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final OutlineReport report;
    try {
      report = measureRoom(room);
    } on OutlineFailure catch (failure) {
      return MessageView(
        title: switch (failure.problem) {
          OutlineProblem.tooFewCorners => l10n.problemTooFewCorners,
          OutlineProblem.notFinite => l10n.problemNotFinite,
          OutlineProblem.noArea => l10n.problemNoArea,
          OutlineProblem.invalidUncertainty => l10n.problemUncertainty,
        },
        actionLabel: l10n.backToRooms,
        onAction: () => context.go(Routes.rooms),
      );
    }
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.s, Gap.xl, Gap.xxl),
        children: [
          Text(l10n.floorArea, style: text.bodySmall),
          MeasureText.area(
            report.area.value,
            report.area.uncertainty,
            style: text.displaySmall,
          ),
          const SizedBox(height: Gap.s),
          Text(l10n.marginMeaning, style: text.bodySmall),
          const SizedBox(height: Gap.xxl),
          Text(l10n.walls, style: text.titleMedium),
          const SizedBox(height: Gap.s),
          for (final (index, wall) in report.walls.indexed)
            _Row(
              label: l10n.wallNumber(index + 1),
              measure: MeasureText.length(wall.value, wall.uncertainty),
            ),
          const SizedBox(height: Gap.xl),
          _Row(
            label: l10n.ceilingHeight,
            measure: MeasureText.length(
              room.ceilingHeight.value,
              room.ceilingHeight.uncertainty,
            ),
          ),
        ],
      ),
    );
  }
}

/// Label and number side by side, or stacked when the text is large.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.measure});

  final String label;
  final Widget measure;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Gap.m),
    child: SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Gap.l,
        children: [Text(label), measure],
      ),
    ),
  );
}
