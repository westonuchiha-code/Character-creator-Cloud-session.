import 'dart:io';
import 'package:synth_engine/synth_engine.dart';
void main(List<String> a) { for (final f in a) { File(f).writeAsStringSync(Score.fromText(File(f).readAsStringSync()).toText()); } }
