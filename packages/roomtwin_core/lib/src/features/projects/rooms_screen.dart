import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/project_repository.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/message_view.dart';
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
        title: Text(l10n.roomsTitle),
        actions: [
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Icons.tune),
            onPressed: () => context.go(Routes.settings),
          ),
        ],
      ),
      body: switch (ref.watch(projectsProvider)) {
        AsyncValue(value: final projects?) =>
          projects.isEmpty
              ? MessageView(
                  title: l10n.roomsEmptyTitle,
                  body: l10n.roomsEmptyBody,
                  actionLabel: l10n.scanRoom,
                  onAction: () => context.go(Routes.scan),
                  secondLabel: l10n.drawRoom,
                  onSecond: () => context.go(Routes.newRoom),
                  thirdLabel: l10n.openSample,
                  onThird: () => _openSample(context, ref),
                )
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

class _RoomList extends StatelessWidget {
  const _RoomList(this.projects);

  final List<ProjectSummary> projects;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final list = ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: Gap.s),
      itemCount: projects.length,
      itemBuilder: (context, index) {
        final project = projects[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: Gap.xl),
          minTileHeight: 64,
          title: Text(
            project.isSample ? l10n.sampleRoomName : project.name,
            style: text.titleMedium,
          ),
          subtitle: project.isSample
              ? Text(l10n.sampleBadge, style: text.bodySmall)
              : null,
          onTap: () => context.go(Routes.room(project.id)),
        );
      },
    );
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: list),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.s, Gap.xl, Gap.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: () => context.go(Routes.scan),
                  child: Text(l10n.scanRoom),
                ),
                TextButton(
                  onPressed: () => context.go(Routes.newRoom),
                  child: Text(l10n.drawRoom),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
