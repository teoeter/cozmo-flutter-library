/// Smoke test for the top-level library barrel.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() {
  test('library exports are accessible', () {
    expect(Angle.degrees(0).radians, equals(0.0));
    expect(Distance.mm(0).inches, equals(0.0));
    expect(Speed.mmps(0).mmps, equals(0.0));
    expect(RobotStatusFlag.isMoving, equals(0x1));
    expect(FrameType.engine.value, equals(7));
    expect(PacketType.command.value, equals(4));
  });
}
