import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';

import '../../domain/sunny/letterboxd.dart';

/// Asks for a Letterboxd export (the ZIP it mails, or one of its CSV
/// files) and reads the files the import uses. Null when nothing was
/// chosen; empty when the file holds none of them.
Future<Map<String, String>?> pickLetterboxdExport() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['zip', 'csv'],
  );
  if (file == null) return null;
  return readLetterboxdExport(file.name, await file.readAsBytes());
}

/// The CSV files of a Letterboxd export in [bytes] (a ZIP, or one CSV
/// named [name]), by name.
Map<String, String> readLetterboxdExport(String name, Uint8List bytes) {
  String text(List<int> b) => utf8.decode(b, allowMalformed: true);
  if (!name.toLowerCase().endsWith('.zip')) {
    // One of its files, perhaps renamed: told by its columns.
    final csv = text(bytes);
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
  return {
    for (final f in zip.files)
      if (f.isFile && LetterboxdExport.reads(f.name)) f.name: text(f.content),
  };
}
