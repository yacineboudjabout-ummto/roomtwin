/// Flutter writes Arabic dates with other digits than RoomTwin writes sizes.
/// This makes them the same, because they stand next to each other.
String withSameDigits(String text) => text.replaceAllMapped(
  RegExp('[\u0660-\u0669]'),
  (digit) => '${digit[0]!.codeUnitAt(0) - 0x0660}',
);
