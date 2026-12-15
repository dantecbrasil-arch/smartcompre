import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/leitura_ocr.dart';

class OCRService {
  static const _formatosProduto = [
    BarcodeFormat.ean8,
    BarcodeFormat.ean13,
    BarcodeFormat.upcA,
    BarcodeFormat.upcE,
  ];

  static Future<({String valor, BarcodeFormat formato})?> extrairCodigoBarras(
    String caminhoImagem,
  ) async {
    try {
      final captura = await MobileScannerPlatform.instance.analyzeImage(
        caminhoImagem,
        formats: _formatosProduto,
      );
      if (captura == null) return null;

      final codigos = {
        for (final codigo in captura.barcodes)
          if (_formatosProduto.contains(codigo.format))
            if (codigo.rawValue?.trim() case final String valor
                when valor.isNotEmpty)
              (valor: valor, formato: codigo.format),
      };
      return codigos.length == 1 ? codigos.single : null;
    } catch (erro) {
      if (kDebugMode) debugPrint('ERRO CÓDIGO DE BARRAS: ${erro.runtimeType}');
      return null;
    }
  }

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
    } catch (erro) {
      if (kDebugMode) debugPrint('ERRO OCR: ${erro.runtimeType}');
      rethrow;
    } finally {
      await recognizer.close();
    }
  }

  static Future<String> extrairTexto(String caminhoImagem) async =>
      (await extrairLeitura(caminhoImagem)).texto;

  static Future<LeituraOcr?> relerRecorte(
    String caminhoImagem,
    Rect regiao, {
    Future<LeituraOcr> Function(String) reconhecer = extrairLeitura,
  }) async {
    final decodificada = img.decodeImage(
      await File(caminhoImagem).readAsBytes(),
    );
    if (decodificada == null || !regiao.isFinite) return null;
    final imagem = img.bakeOrientation(decodificada);
    final limites = regiao.intersect(
      Rect.fromLTWH(0, 0, imagem.width.toDouble(), imagem.height.toDouble()),
    );
    if (limites.isEmpty) return null;
    final x = limites.left.floor();
    final y = limites.top.floor();
    final recorte = img.copyCrop(
      imagem,
      x: x,
      y: y,
      width: limites.right.ceil() - x,
      height: limites.bottom.ceil() - y,
    );
    final ampliado = img.copyResize(
      recorte,
      width: 2 * recorte.width,
      height: 2 * recorte.height,
      interpolation: img.Interpolation.linear,
    );
    img.adjustColor(ampliado, contrast: 1.5);
    ampliado.exif = img.ExifData();

    final pasta = await Directory.systemTemp.createTemp(
      'smartcompre_releitura_',
    );
    try {
      final arquivo = File('${pasta.path}/atacado.jpg');
      await arquivo.writeAsBytes(img.encodeJpg(ampliado, quality: 95));
      return await reconhecer(arquivo.path);
    } finally {
      await pasta.delete(recursive: true);
    }
  }
}
