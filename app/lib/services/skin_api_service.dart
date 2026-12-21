import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SkinApiService {
  // Ganti dengan IP laptop kamu (cek via "ipconfig" di CMD). 
  // Jika pakai Android Emulator, gunakan 'http://10.0.2.2:8000'
  // Jika test di device fisik (HP), gunakan IP laptop misal 'http://192.168.1.5:8000'
  static const String baseUrl = 'http://10.0.2.2:8000';

  static Future<Map<String, dynamic>> analisisKulit(String imagePath) async {
    try {
      final file = File(imagePath);
        var request = http.MultipartRequest(
          'POST',
          Uri.parse('$baseUrl/analyze'),
        );

      request.files.add(
        await http.MultipartFile.fromPath('file', file.path),
      );

      var streamedResponse = await request.send()
          .timeout(const Duration(seconds: 30));
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('Tidak bisa konek ke server. Pastikan FastAPI aktif dan HP & laptop di WiFi yang sama.');
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}