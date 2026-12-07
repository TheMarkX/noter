import 'dart:io';

import 'package:share_plus/share_plus.dart';

class ShareService {
  Future<void> shareFile(String path) async {
    final file = File(path);

    if (!await file.exists()) {
      throw Exception('PDF file does not exist: $path');
    }

    if (await file.length() == 0) {
      throw Exception('PDF file is empty.');
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: 'application/pdf',
            name: file.uri.pathSegments.last,
          ),
        ],
        title: 'Share PDF',
        subject: file.uri.pathSegments.last,
      ),
    );
  }
}
