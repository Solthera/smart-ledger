import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import '../parser/receipt_parser.dart';

class ReceiptOcrOutput {
  final ReceiptParseResult parsed;
  final String savedAttachmentPath;

  const ReceiptOcrOutput({
    required this.parsed,
    required this.savedAttachmentPath,
  });
}

class ReceiptOcrService {
  Future<ReceiptOcrOutput> processReceipt(String sourceImagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(sourceImagePath);
      final recognized = await recognizer.processImage(inputImage);
      final parsed = ReceiptParser.parse(recognized.text);
      final savedPath = await _persistAttachment(sourceImagePath);
      return ReceiptOcrOutput(parsed: parsed, savedAttachmentPath: savedPath);
    } finally {
      await recognizer.close();
    }
  }

  Future<String> _persistAttachment(String sourcePath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final receiptsDir = Directory('${dir.path}/receipts');
      if (!await receiptsDir.exists()) {
        await receiptsDir.create(recursive: true);
      }
      final ext = sourcePath.contains('.')
          ? '.${sourcePath.split('.').last}'
          : '.jpg';
      final targetPath =
          '${receiptsDir.path}/receipt_${DateTime.now().millisecondsSinceEpoch}$ext';
      final copied = await File(sourcePath).copy(targetPath);
      return copied.path;
    } catch (_) {
      return sourcePath;
    }
  }
}
