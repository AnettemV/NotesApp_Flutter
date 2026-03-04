import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  Future<String> resumirTexto(String texto) async {
    try {
      final url =
          Uri.parse("https://notesapp-backend-gzut.onrender.com/resumir");

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "texto": texto,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["resumen"];
      } else {
        return "Error del servidor: ${response.statusCode}";
      }
    } catch (e) {
      return "Error de conexión";
    }
  }
}
