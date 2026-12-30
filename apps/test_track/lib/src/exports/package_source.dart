/// The app's own package read as what it is, a zip file: on Android the
/// bundled files are inside it, where Flutter lets only the UI thread
/// read them. Here a background worker reads one straight from the
/// package while driving, unpacking it on the way, so nothing is ever
/// copied out onto the phone and the files stay as small as they were
/// sent.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'world_source.dart';

/// Where one file lies in the package.
typedef PackedFile = ({int at, int packed, int size, bool deflated});

/// The list of a package's files, read once.
class PackageIndex {
  PackageIndex._(this.package, this.files);

  /// The package's path.
  final String package;

  /// Its files under the folder asked for, named from there.
  final Map<String, PackedFile> files;

  /// Reads the list of the files under [folder] (`assets/exports/`) in
  /// the zip file [package]. Throws a [FormatException] when it is not
  /// one.
  static Future<PackageIndex> open(String package, String folder) async {
    final f = await File(package).open();
    try {
      final length = await f.length();
      // The end record: the last 22 bytes, or before a comment.
      final tail = math.min(length, 22 + 0xFFFF);
      await f.setPosition(length - tail);
      final end = await _exactly(f, tail, package);
      final e = ByteData.sublistView(end);
      var at = tail - 22;
      while (at >= 0 && e.getUint32(at, Endian.little) != 0x06054b50) {
        at--;
      }
      if (at < 0) throw FormatException('$package: not a package');
      final count = e.getUint16(at + 10, Endian.little);
      final size = e.getUint32(at + 12, Endian.little);
      final start = e.getUint32(at + 16, Endian.little);
      if (count == 0xFFFF || start == 0xFFFFFFFF) {
        throw FormatException('$package: too big a package (zip64)');
      }
      await f.setPosition(start);
      final list = await _exactly(f, size, package);
      final d = ByteData.sublistView(list);
      final files = <String, PackedFile>{};
      var p = 0;
      for (var i = 0; i < count; i++) {
        if (d.getUint32(p, Endian.little) != 0x02014b50) {
          throw FormatException('$package: its list of files is broken');
        }
        final method = d.getUint16(p + 10, Endian.little);
        final name = d.getUint16(p + 28, Endian.little);
        final path = utf8.decode(
          Uint8List.sublistView(list, p + 46, p + 46 + name),
          allowMalformed: true,
        );
        if (path.startsWith(folder) && (method == 0 || method == 8)) {
          files[path.substring(folder.length)] = (
            at: d.getUint32(p + 42, Endian.little),
            packed: d.getUint32(p + 20, Endian.little),
            size: d.getUint32(p + 24, Endian.little),
            deflated: method == 8,
          );
        }
        p +=
            46 +
            name +
            d.getUint16(p + 30, Endian.little) +
            d.getUint16(p + 32, Endian.little);
      }
      return PackageIndex._(package, files);
    } finally {
      await f.close();
    }
  }

  /// The files under [folder] (`rally`) as a world's source.
  PackageSource source(String folder) => PackageSource._(package, {
    for (final e in files.entries)
      if (e.key.startsWith('$folder/'))
        e.key.substring(folder.length + 1): e.value,
  });
}

/// A world's files inside the package (plain data: a worker gets it whole).
class PackageSource implements WorldSource {
  const PackageSource._(this.package, this.files);
  final String package;
  final Map<String, PackedFile> files;

  @override
  Future<Uint8List> read(String file) async {
    final e = files[file];
    if (e == null) throw FileSystemException('not in the package', file);
    final f = await File(package).open();
    try {
      // (Its own header first: how long its name and what follows are.)
      await f.setPosition(e.at);
      final h = ByteData.sublistView(await _exactly(f, 30, file));
      if (h.getUint32(0, Endian.little) != 0x04034b50) {
        throw FormatException('$file: not where the package says');
      }
      await f.setPosition(
        e.at +
            30 +
            h.getUint16(26, Endian.little) +
            h.getUint16(28, Endian.little),
      );
      final packed = await _exactly(f, e.packed, file);
      if (!e.deflated) return packed;
      final out = ZLibCodec(raw: true).decode(packed);
      if (out.length != e.size) throw FormatException('$file: cut short');
      return out is Uint8List ? out : Uint8List.fromList(out);
    } finally {
      await f.close();
    }
  }
}

Future<Uint8List> _exactly(RandomAccessFile f, int n, String what) async {
  final b = await f.read(n);
  if (b.length != n) throw FormatException('$what: cut short');
  return b;
}
