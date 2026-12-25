import 'package:flutter/foundation.dart';

import 'item.dart';
import 'room.dart';

/// A room and the furniture in it.
@immutable
class Design {
  Design({required this.room, List<Item> items = const []})
    : items = List.unmodifiable(items);

  final Room room;
  final List<Item> items;

  Design copyWith({Room? room, List<Item>? items}) =>
      Design(room: room ?? this.room, items: items ?? this.items);

  @override
  bool operator ==(Object other) =>
      other is Design && other.room == room && listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(room, Object.hashAll(items));
}
