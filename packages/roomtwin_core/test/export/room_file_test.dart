import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/export/room_file.dart';

void main() {
  test('room names become file names every system accepts', () {
    expect(fileNameFor('Bedroom', 'pdf'), 'Bedroom.pdf');
    expect(fileNameFor('غرفة النوم', 'png'), 'غرفة النوم.png');
    expect(fileNameFor('Flat 3/4: "blue"?', 'glb'), 'Flat 3 4 blue.glb');
    expect(fileNameFor('../../etc/passwd', 'pdf'), 'etc passwd.pdf');
    expect(fileNameFor('.hidden.', 'pdf'), 'hidden.pdf');
  });

  test('a name without anything usable still gives a file', () {
    expect(fileNameFor('', 'pdf'), 'RoomTwin.pdf');
    expect(fileNameFor(' /// ', 'pdf'), 'RoomTwin.pdf');
  });

  test('long names are cut between letters, not inside them', () {
    // Systems allow 255 bytes, and add some of their own.
    expect(fileNameFor('🛏' * 100, 'pdf'), '${'🛏' * 30}.pdf');
    expect(fileNameFor('غ' * 100, 'pdf'), '${'غ' * 60}.pdf');
  });
}
