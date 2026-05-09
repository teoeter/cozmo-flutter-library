import 'package:cozmonaut_link/cozmonaut_link.dart';
import 'package:cozmonaut_link/src/frame.dart';
import 'package:cozmonaut_link/src/protocol_declaration.dart';

void main() {
  // After fix: _sendReset uses firstSeq=0, seq=0, ack=oobSeq
  final frame = Frame(
    type: FrameType.reset,
    firstSeq: 0,
    seq: 0,
    ack: oobSeq,
    pkts: [],
  );
  final bytes = frame.toBytes();
  print('Fixed RESET frame: ${bytes.length} bytes');
  print('Hex: ${bytes.map((b) => b.toRadixString(16).padLeft(2, "0")).join(" ")}');
  print('Expected (pycozmo): 43 4f 5a 03 52 45 01 01 01 00 01 00 00 00');
  print('Match: ${bytes.map((b) => b.toRadixString(16).padLeft(2, "0")).join(" ") == "43 4f 5a 03 52 45 01 01 01 00 01 00 00 00"}'  );
}
