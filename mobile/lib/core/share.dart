import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the phone's share sheet for a text or a file. Tests replace it.
Future<void> Function(BuildContext context, {String? text, File? file}) share =
    _share;

Future<void> _share(BuildContext context, {String? text, File? file}) {
  // An iPad shows the sheet as a bubble that points at this box.
  final box = context.findRenderObject()! as RenderBox;
  return SharePlus.instance.share(
    ShareParams(
      text: text,
      files: file == null ? null : [XFile(file.path)],
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}
