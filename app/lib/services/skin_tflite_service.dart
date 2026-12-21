import 'dart:io';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class SkinTfliteService {
  Interpreter? _interpreter;
  List<String>? _labels;

  // Initialize model and labels
  Future<void> init() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/glowscan_model.tflite');
      final labelsData = await rootBundle.loadString('assets/models/labels.txt');
      _labels = labelsData.split('\n').where((label) => label.isNotEmpty).toList();
      print("TFLite Model and Labels loaded successfully.");
    } catch (e) {
      print("Error loading TFLite model: $e");
    }
  }

  Future<Map<String, dynamic>> analyzeSkin(String imagePath) async {
    if (_interpreter == null || _labels == null) {
      await init();
      if (_interpreter == null) {
         throw Exception("TFLite Interpreter is not initialized.");
      }
    }

    try {
      // 1. Load Image
      File imageFile = File(imagePath);
      final rawImage = img.decodeImage(await imageFile.readAsBytes());
      if (rawImage == null) throw Exception("Gagal decode gambar");

      // 2. Preprocessing
      // Resize to 224x224 (MobileNetV2 input size)
      final resizedImage = img.copyResize(rawImage, width: 224, height: 224);

      // Normalize pixel values to 0.0 - 1.0 (float32 or float16)
      // TFLite input shape is [1, 224, 224, 3]
      var input = List.generate(
        1,
        (i) => List.generate(
          224,
          (y) => List.generate(
            224,
            (x) {
              final pixel = resizedImage.getPixel(x, y);
              return [
                pixel.r / 255.0,
                pixel.g / 255.0,
                pixel.b / 255.0,
              ];
            },
          ),
        ),
      );

      // 3. Inference
      // Output shape is [1, 4] for 4 classes
      var output = List.generate(1, (i) => List.filled(_labels!.length, 0.0));

      _interpreter!.run(input, output);

      // 4. Postprocessing
      final results = output[0];
      
      // Find the index of the highest probability
      int maxIndex = 0;
      double maxProbability = results[0];
      for (int i = 1; i < results.length; i++) {
        if (results[i] > maxProbability) {
          maxProbability = results[i];
          maxIndex = i;
        }
      }

      final kondisiUtama = _labels![maxIndex];
      final keyakinan = maxProbability * 100;

      // Construct detail list
      List<Map<String, dynamic>> detail = [];
      for (int i = 0; i < results.length; i++) {
        detail.add({
          "kondisi": _labels![i],
          "persentase": results[i] * 100,
        });
      }
      
      // Sort detail by percentage descending
      detail.sort((a, b) => (b['persentase'] as double).compareTo(a['persentase'] as double));

      return {
        "status": "sukses",
        "kondisi_utama": kondisiUtama,
        "keyakinan": keyakinan,
        "detail": detail
      };

    } catch (e) {
      throw Exception('TFLite Inference Error: $e');
    }
  }

  void dispose() {
    _interpreter?.close();
  }
}
