import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands [text] (a respaldo) to the phone's share sheet as a file named for
/// the day it was made: saved to Drive, a computer, a chat.
Future<void> shareRespaldo(String text, DateTime at) async {
  final dir = await getTemporaryDirectory();
  String two(int n) => n.toString().padLeft(2, '0');
  final day = '${at.year}-${two(at.month)}-${two(at.day)}';
  final file = File('${dir.path}/constelar-respaldo-$day.json');
  await file.writeAsString(text, flush: true);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path, mimeType: 'application/json')]),
  );
}

/// Asks for a respaldo on the phone; its text, or null when none chosen.
Future<String?> pickRespaldo() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['json'],
  );
  if (file == null) return null;
  return utf8.decode(await file.readAsBytes(), allowMalformed: true);
}
