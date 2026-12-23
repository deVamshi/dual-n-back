import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/session_record.dart';
import '../domain/stats.dart';

enum ExportFormat { json, csv }

/// Writes the history to a temporary file and opens the system share sheet.
Future<void> exportHistory(
  BuildContext context,
  List<SessionRecord> sessions,
  ExportFormat format,
) async {
  final messenger = ScaffoldMessenger.of(context);
  if (sessions.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('There is no history to export yet.')),
    );
    return;
  }
  // iPad needs an anchor rectangle for the share sheet.
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/dual_n_back_history.${format.name}');
    await file.writeAsString(
      format == ExportFormat.json
          ? toJsonExport(sessions)
          : toCsvExport(sessions),
    );
    await Share.shareXFiles([XFile(file.path)], sharePositionOrigin: origin);
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
  }
}
