import 'dart:typed_data';

import '../furniture/catalog.dart' show kindOf;
import '../model/design.dart';
import '../model/item.dart';
import '../model/room.dart';
import 'furniture_engine.dart';
import 'generated/api/layout.dart' as rust;
import 'generated/api/light.dart' as rust;
import 'room_engine.dart';

export 'generated/api/layout.dart'
    show
        EngineAspect,
        EngineBroken,
        EngineChange,
        EngineFocus,
        EngineRule,
        EngineScores,
        EngineSpot,
        EngineWeights,
        EngineWish,
        EngineWishKind,
        EngineWishes;

/// An arrangement of the furniture of a room, and what there is to say about it.
class JudgedLayout {
  const JudgedLayout({required this.items, required this.report});

  final List<Item> items;
  final rust.EngineLayout report;
}

/// The answer of a search.
class LayoutAnswer {
  const LayoutAnswer({
    this.layouts = const [],
    this.obstacle,
    this.isStopped = false,
  });

  /// Up to three. Empty when none was found.
  final List<JudgedLayout> layouts;

  /// Why there is none, if one item is the cause.
  final rust.EngineBroken? obstacle;
  final bool isStopped;
}

/// Looks for layouts away from the UI thread.
abstract interface class LayoutFinder {
  /// Completes early after [stop].
  Future<LayoutAnswer> run();

  /// From 0 to 1.
  double get progress;
  void stop();
}

/// Starts a search. The same [seed] always gives the same layouts. Throws
/// EngineFailure when the room, an item or a wish is impossible.
LayoutFinder findLayouts(
  Design design, {
  required int seed,
  rust.EngineWishes? wishes,
}) => _RustFinder(
  design,
  rust.LayoutSearch(brief: _brief(design), seed: seed, wishes: wishes),
);

/// Judges what stands in the room now, then [others]. All are compared with the
/// first.
Future<List<JudgedLayout>> judgeLayouts(
  Design design,
  List<List<Item>> others,
) async {
  final reports = await rust.judgeLayouts(
    brief: _brief(design),
    others: [for (final items in others) toEngineItems(items)],
  );
  final all = [design.items, ...others];
  return [
    for (final (index, report) in reports.indexed)
      JudgedLayout(items: all[index], report: report),
  ];
}

/// The desk whose screen, chair and light the scores are about.
int? deskOf(List<Item> items) {
  final index = items.indexWhere(
    (item) => switch (kindOf(item.catalogId)) {
      EngineItemKind.desk ||
      EngineItemKind.standingDesk ||
      EngineItemKind.cornerDesk ||
      EngineItemKind.cornerDeskRight => true,
      _ => false,
    },
  );
  return index < 0 ? null : index;
}

class _RustFinder implements LayoutFinder {
  _RustFinder(this._design, this._search);

  final Design _design;
  final rust.LayoutSearch _search;

  @override
  Future<LayoutAnswer> run() async {
    final found = await _search.run();
    return LayoutAnswer(
      layouts: [
        for (final layout in found.layouts)
          JudgedLayout(
            items: itemsFromRust(_design.items, layout.items),
            report: layout,
          ),
      ],
      obstacle: found.obstacle,
      isStopped: found.isStopped,
    );
  }

  @override
  double get progress => _search.progress;

  @override
  void stop() => _search.stop();
}

rust.EngineBrief _brief(Design design) {
  final room = design.room;
  final (latitude, longitude, heading) = (
    room.latitude,
    room.longitude,
    room.heading,
  );
  return rust.EngineBrief(
    room: toEngineRoom(room),
    doors: toEngineDoors(room),
    windows: Uint32List.fromList([
      for (final (index, opening) in room.openings.indexed)
        if (opening.kind == OpeningKind.window) index,
    ]),
    items: toEngineItems(design.items),
    sun: latitude == null || longitude == null || heading == null
        ? null
        : rust.EngineSun(
            place: rust.EnginePlace(latitude: latitude, longitude: longitude),
            heading: heading,
            // The path of the sun hardly changes from year to year.
            year: 2026,
          ),
  );
}
