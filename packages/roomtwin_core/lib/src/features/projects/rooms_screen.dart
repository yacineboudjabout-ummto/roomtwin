import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/project_repository.dart';
import '../../data/providers.dart';
import '../../engine/furniture_engine.dart';
import '../../engine/room_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/design.dart';
import '../../plan/plan_view.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/message_view.dart';
import '../../widgets/room_picture.dart';
import '../../widgets/run_and_report.dart';
import 'sample_room.dart';

class RoomsScreen extends ConsumerWidget {
  const RoomsScreen({super.key});

  Future<void> _openSample(BuildContext context, WidgetRef ref) async {
    final name = AppLocalizations.of(context).sampleRoomName;
    final id = await runAndReport(
      context,
      () => ref
          .read(projectRepositoryProvider)
          .openSample(name: name, room: sampleRoom()),
    );
    if (id != null && context.mounted) context.go(Routes.room(id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: Gap.xl,
        title: Text(
          l10n.roomsTitle,
          style: Theme.of(context).textTheme.displaySmall,
        ),
        toolbarHeight: MediaQuery.orientationOf(context) == Orientation.portrait
            ? 72
            : null,
        actions: [
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go(Routes.settings),
          ),
        ],
      ),
      body: switch (ref.watch(projectsProvider)) {
        AsyncValue(value: final projects?) =>
          projects.isEmpty
              ? _Welcome(onOpenSample: () => _openSample(context, ref))
              : _RoomList(projects),
        AsyncError() => MessageView(
          title: l10n.loadFailed,
          actionLabel: l10n.tryAgain,
          onAction: () => ref.invalidate(projectsProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// The first thing anyone sees: what this is for, and how to begin.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.onOpenSample});

  final VoidCallback onOpenSample;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _StartCard(pictureHeight: 270),
            const SizedBox(height: Gap.xl),
            Text(l10n.roomsEmptyTitle, style: text.titleLarge),
            const SizedBox(height: Gap.xs),
            Text(l10n.roomsEmptyBody, style: text.bodyMedium),
            const SizedBox(height: Gap.l),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ActionButton(
                icon: Icons.bedroom_parent_outlined,
                label: l10n.openSample,
                onPressed: onOpenSample,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Both ways to a new room.
class _StartCard extends StatelessWidget {
  const _StartCard({required this.pictureHeight});

  final double pictureHeight;

  /// The same by day and by night: it is a picture, not a page.
  static const _blue = Color(0xFF2B46D6);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width > size.height;
    return Container(
      padding: const EdgeInsets.all(Gap.l),
      decoration: BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.circular(28),
      ),
      child: isWide
          ? SizedBox(
              height: math.max(pictureHeight, 130),
              child: Row(
                children: [
                  const Expanded(child: RoomPicture()),
                  const SizedBox(width: Gap.l),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(child: _buttons(context)),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: pictureHeight, child: const RoomPicture()),
                const SizedBox(height: Gap.m),
                _buttons(context),
              ],
            ),
    );
  }

  Widget _buttons(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: _blue,
            minimumSize: const Size(48, 54),
          ),
          onPressed: () => context.go(Routes.scan),
          child: _Words(Icons.view_in_ar, l10n.scanRoom),
        ),
        const SizedBox(height: Gap.s),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xFF1F35AE),
            foregroundColor: Colors.white,
          ),
          onPressed: () => context.go(Routes.newRoom),
          child: _Words(Icons.straighten, l10n.drawRoom),
        ),
      ],
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(icon, size: 22),
      const SizedBox(width: Gap.s),
      Flexible(child: Text(label)),
    ],
  );
}

class _RoomList extends StatelessWidget {
  const _RoomList(this.projects);

  final List<ProjectSummary> projects;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isLarge = MediaQuery.textScalerOf(context).scale(10) > 13;
    final columns = isLarge ? 1 : math.max(2, size.width ~/ 220);
    final rows = (projects.length / columns).ceil();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.xl),
        children: [
          _StartCard(pictureHeight: math.min(200, size.height * 0.24)),
          const SizedBox(height: Gap.l),
          for (var row = 0; row < rows; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.m),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Gap.m,
                  children: [
                    for (var i = row * columns; i < (row + 1) * columns; i++)
                      Expanded(
                        child: i < projects.length
                            ? _RoomCard(projects[i])
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A room as its own plan.
class _RoomCard extends ConsumerWidget {
  const _RoomCard(this.project);

  final ProjectSummary project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final tokens = RoomTwinTokens.of(context);
    final format = MeasureFormat.watch(context, ref);
    final design = ref.watch(roomPreviewProvider(project.id)).value;
    return Material(
      color: tokens.sheet,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(Routes.room(project.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 128,
              color: tokens.actionSoft,
              padding: const EdgeInsets.all(Gap.xs),
              child: design == null
                  ? null
                  : ExcludeSemantics(child: _plan(design)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.isSample ? l10n.sampleRoomName : project.name,
                    style: text.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(_details(l10n, format, design), style: text.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _details(AppLocalizations l10n, MeasureFormat format, Design? design) {
    if (project.isSample) return l10n.sampleBadge;
    if (design == null) return '';
    try {
      final area = measureRoom(design.room).area;
      return format.area(area.value, area.uncertainty).value;
    } on EngineFailure {
      // The room itself explains what is wrong when it is opened.
      return '';
    }
  }

  Widget _plan(Design design) {
    try {
      // The drawing needs the same numbers, but cannot say what is wrong.
      measureRoom(design.room);
      return PlanDrawing.sketch(
        room: design.room,
        items: design.items,
        fits: [
          for (var i = 0; i < design.items.length; i++) checkFit(design, i),
        ],
        hasGrid: false,
      );
    } on EngineFailure {
      return const SizedBox.shrink();
    }
  }
}
