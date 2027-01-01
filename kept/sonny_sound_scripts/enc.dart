import 'dart:io';
import 'dart:typed_data';
import 'package:mp3_kit/mp3_kit.dart';
void main(List<String> a) {
  final b = File(a[0]).readAsBytesSync();
  final pcm = Int16List.sublistView(b, 44);
  File(a[1]).writeAsBytesSync(encodeMp3(pcm, channels: 2, kbps: 192));
}
