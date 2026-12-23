import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'receipt_parser.dart';

class ReceiptScannerService {
  ReceiptScannerService({TextRecognizer? recognizer}) : _recognizer = recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  Future<ReceiptScanResult> scanImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizedText = await _recognizer.processImage(inputImage);
    return ReceiptParser.parse(recognizedText.text);
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}
