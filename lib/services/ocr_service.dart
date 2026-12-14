import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/leitura_ocr.dart';

class OCRService {
  static Future<LeituraOcr> extrairLeitura(String caminhoImagem) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final resultado = await recognizer.processImage(
        InputImage.fromFilePath(caminhoImagem),
      );
      return LeituraOcr(
        resultado.text,
        linhas: [
          for (final bloco in resultado.blocks)
            for (final linha in bloco.lines)
              LinhaOcr(
                linha.text,
                limites: linha.boundingBox,
                elementos: [
                  for (final elemento in linha.elements)
                    ElementoOcr(elemento.text, elemento.boundingBox),
                ],
              ),
        ],
      );
    } catch (erro, stackTrace) {
      debugPrint('ERRO OCR: $erro\n$stackTrace');
      rethrow;
    } finally {
      await recognizer.close();
    }
  }

  static Future<String> extrairTexto(String caminhoImagem) async =>
      (await extrairLeitura(caminhoImagem)).texto;
}
