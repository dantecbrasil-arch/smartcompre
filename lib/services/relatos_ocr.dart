import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/etiqueta_produto.dart';
import '../models/leitura_ocr.dart';
import 'etiqueta_parser.dart';
import 'ocr_service.dart';

class DiagnosticoOcr {
  final EtiquetaProduto etiqueta;
  final String? codigoBarras;
  final BarcodeFormat? formatoCodigoBarras;
  final LeituraOcr? leitura;
  final LeituraOcr? releitura;
  final Rect? regiaoReleitura;
  final String? falha;
  final Uint8List? recorte;

  const DiagnosticoOcr({
    required this.etiqueta,
    this.codigoBarras,
    this.formatoCodigoBarras,
    this.leitura,
    this.releitura,
    this.regiaoReleitura,
    this.falha,
    this.recorte,
  });

  factory DiagnosticoOcr.incompleto(String falha, {Uint8List? recorte}) =>
      DiagnosticoOcr(
        etiqueta: EtiquetaProduto(produto: '', requerRevisao: true),
        falha: falha,
        recorte: recorte,
      );

  static Future<DiagnosticoOcr> capturar(
    String caminho, {
    Uint8List? recorte,
  }) async {
    final codigoBarras = OCRService.extrairCodigoBarras(caminho);
    final LeituraOcr leitura;
    try {
      leitura = await OCRService.extrairLeitura(caminho);
    } catch (_) {
      final codigo = await codigoBarras;
      return DiagnosticoOcr(
        etiqueta: EtiquetaProduto(produto: '', requerRevisao: true),
        codigoBarras: codigo?.valor,
        formatoCodigoBarras: codigo?.formato,
        falha: 'ocr',
        recorte: recorte,
      );
    }

    LeituraOcr? releitura;
    Rect? regiao;
    String? falha;
    EtiquetaProduto etiqueta;
    try {
      etiqueta = await EtiquetaParser.extrairComReleitura(
        leitura,
        reler: (limites) async {
          regiao = limites;
          try {
            return releitura = await OCRService.relerRecorte(caminho, limites);
          } catch (_) {
            falha = 'releitura';
            rethrow;
          }
        },
      );
    } catch (_) {
      etiqueta = EtiquetaProduto(produto: '', requerRevisao: true);
      falha = 'interpretacao';
    }
    final codigo = await codigoBarras;
    return DiagnosticoOcr(
      etiqueta: etiqueta,
      codigoBarras: codigo?.valor,
      formatoCodigoBarras: codigo?.formato,
      leitura: leitura,
      releitura: releitura,
      regiaoReleitura: regiao,
      falha: falha,
      recorte: recorte,
    );
  }

  Map<String, Object?> paraRelato(Map<String, Object?> camposConferidos) => {
    'leitura': _leitura(leitura),
    if (regiaoReleitura != null) 'regiaoReleitura': _posicao(regiaoReleitura),
    if (releitura != null) 'releitura': _leitura(releitura),
    if (falha != null) 'falha': falha,
    'resultadoOriginal': {
      'nome': etiqueta.produto,
      'peso': _finito(etiqueta.peso),
      'precoKg': _finito(etiqueta.precoKg),
      'total': _finito(etiqueta.total),
      'moeda': etiqueta.moeda,
      'requerRevisao': etiqueta.requerRevisao,
      'opcoes': [
        for (final opcao in etiqueta.opcoesPreco)
          {
            'descricao': opcao.descricao,
            'valor': _finito(opcao.valor),
            'quantidadeMinima': opcao.quantidadeMinima,
            'minimoSugerido': opcao.minimoSugerido,
            'exigeCartao': opcao.exigeCartao,
          },
      ],
    },
    'camposConferidos': camposConferidos,
  };

  static double? _finito(double? valor) =>
      valor?.isFinite == true ? valor : null;

  static List<double>? _posicao(Rect? limites) => limites?.isFinite == true
      ? [limites!.left, limites.top, limites.right, limites.bottom]
      : null;

  static Map<String, Object?>? _leitura(LeituraOcr? ocr) => ocr == null
      ? null
      : {
          'texto': ocr.texto,
          'linhas': [
            for (final linha in ocr.linhas)
              {
                'texto': linha.texto,
                'posicao': _posicao(linha.limites),
                'elementos': [
                  for (final elemento in linha.elementos)
                    {
                      'texto': elemento.texto,
                      'posicao': _posicao(elemento.limites),
                    },
                ],
              },
          ],
        };
}

class RelatosOcr {
  static const _canal = MethodChannel('smartcompre/relatos_ocr');

  static Future<({String id, String automatico})> salvar(
    DiagnosticoOcr diagnostico,
    Map<String, Object?> camposConferidos, {
    required bool incluirRecorte,
    bool enviarEquipe = false,
  }) async {
    final salvo = await _canal.invokeMapMethod<String, Object?>('salvar', {
      'relato': diagnostico.paraRelato(camposConferidos),
      if (enviarEquipe) 'enviarEquipe': true,
      if (incluirRecorte && diagnostico.recorte != null)
        'recorte': diagnostico.recorte,
    });
    final id = salvo?['id'];
    if (id is! String) {
      throw StateError('Relato sem confirmação de gravação.');
    }
    return (id: id, automatico: salvo?['automatico'] as String? ?? 'desligado');
  }

  static Future<String> exportar() async =>
      await _canal.invokeMethod<String>('exportar') ?? 'cancelado';

  static Future<bool> pastaVinculada() async =>
      await _canal.invokeMethod<bool>('pastaVinculada') ?? false;

  static Future<bool> vincularPasta() async =>
      await _canal.invokeMethod<String>('vincularPasta') == 'vinculado';

  static Future<void> desvincularPasta() =>
      _canal.invokeMethod<void>('desvincularPasta');
}
