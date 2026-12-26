import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';

import '../../domain/sunny/imdb.dart';
import '../../domain/sunny/letterboxd.dart';

/// Asks for another app's export (Letterboxd's ZIP or one of its CSV files,
/// or one of IMDb's) and reads what the import uses. Null when nothing was
/// chosen; empty when the file holds none of it.
Future<Map<String, String>?> pickImportFile() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['zip', 'csv'],
  );
  if (file == null) return null;
  return readImportFile(file.name, await file.readAsBytes());
}

/// The CSV files an import reads in [bytes] (a ZIP, or one CSV named
/// [name]), by name.
Map<String, String> readImportFile(String name, Uint8List bytes) {
  String text(List<int> b) => utf8.decode(b, allowMalformed: true);
  if (!name.toLowerCase().endsWith('.zip')) {
    final csv = text(bytes);
    // Its columns say whose it is, whatever it's called: IMDb had its own
    // ratings.csv.
    if (ImdbExport.reads(csv)) return {name: csv};
    final file = LetterboxdExport.reads(name)
        ? name
        : LetterboxdExport.guess(csv);
    return file == null ? const {} : {file: csv};
  }
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } on Object {
    return const {};
  }
  final out = <String, String>{};
  for (final f in zip.files) {
    if (!f.isFile || !f.name.toLowerCase().endsWith('.csv')) continue;
    if (LetterboxdExport.reads(f.name)) {
      out[f.name] = text(f.content);
    } else {
      // IMDb's, put together in a ZIP.
      final csv = text(f.content);
      if (ImdbExport.reads(csv)) out[f.name] = csv;
    }
  }
  return out;
}
