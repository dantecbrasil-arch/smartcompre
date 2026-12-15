import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../models/etiqueta_produto.dart';
import '../models/leitura_ocr.dart';
import 'parsers/associacao_precos.dart';
import 'parsers/classificacao_etiqueta.dart';
import 'parsers/condicao_atacado.dart';
import 'parsers/etiqueta_peso_parser.dart';
import 'parsers/etiqueta_unidade_parser.dart';
import 'parsers/leitura_etiqueta.dart';

class EtiquetaParser {
  static EtiquetaProduto extrair(String texto) =>
      extrairLeitura(LeituraOcr(texto));

  static EtiquetaProduto extrairLeitura(LeituraOcr leitura) {
    final associacao = AssociacaoPrecos(LeituraEtiqueta(leitura));
    final etiqueta = switch (ClassificacaoEtiqueta.identificarLeitura(
      associacao,
    )) {
      TipoEtiqueta.peso => EtiquetaPesoParser.extrairLeitura(associacao),
      TipoEtiqueta.unidade => EtiquetaUnidadeParser.extrairLeitura(associacao),
    };
    if (kDebugMode) _registrarLeitura(leitura, etiqueta);
    return etiqueta;
  }

  static Future<EtiquetaProduto> extrairComReleitura(
    LeituraOcr leitura, {
    required Future<LeituraOcr?> Function(Rect) reler,
  }) async {
    final associacao = AssociacaoPrecos(LeituraEtiqueta(leitura));
    if (ClassificacaoEtiqueta.identificarLeitura(associacao) ==
        TipoEtiqueta.peso) {
      final etiqueta = EtiquetaPesoParser.extrairLeitura(associacao);
      if (kDebugMode) _registrarLeitura(leitura, etiqueta);
      return etiqueta;
    }

    final condicao = CondicaoAtacado.daAssociacao(associacao);
    var minimo = condicao.minimo;
    var sugestao = condicao.sugestao;
    final temPrecoAtacado = associacao.pares.keys.any(
      (t) => associacao.campo(t) == CampoEtiqueta.atacado,
    );
    final recorte = condicao.recorte;
    if (minimo == null &&
        recorte != null &&
        !recorte.isEmpty &&
        temPrecoAtacado) {
      try {
        final novaLeitura = await reler(recorte);
        if (novaLeitura != null) {
          final dados = LeituraEtiqueta(
            novaLeitura,
            permitirMinimoSemUnidade: false,
          );
          final valores = dados.condicoesMinimo.map((c) => c.valor).toSet();
          final recuperado = valores.length == 1 ? valores.single : null;
          if (recuperado != null) {
            final numeros = condicao.numerosNaRegiao;
            if (condicao.minimos.isEmpty &&
                (numeros.isEmpty ||
                    (numeros.length == 1 && numeros.single == recuperado))) {
              minimo = recuperado;
            } else {
              sugestao = recuperado;
            }
          } else if (valores.isNotEmpty) {
            sugestao = null;
          }
        }
      } catch (erro) {
        if (kDebugMode) debugPrint('ERRO RELEITURA OCR: ${erro.runtimeType}');
      }
    }
    final etiqueta = EtiquetaUnidadeParser.extrairLeitura(
      associacao,
      minimoRevisto: (minimo: minimo, sugestao: sugestao),
    );
    if (kDebugMode) _registrarLeitura(leitura, etiqueta);
    return etiqueta;
  }

  static void _registrarLeitura(LeituraOcr leitura, EtiquetaProduto etiqueta) {
    debugPrint('OCR texto: ${leitura.texto}');
    for (final linha in leitura.linhas) {
      final elementos = linha.elementos
          .map((e) => '"${e.texto}" ${e.limites}')
          .join(' | ');
      debugPrint(
        'OCR linha "${linha.texto}" ${linha.limites}; elementos: $elementos',
      );
    }
    debugPrint(
      'OCR resultado: produto="${etiqueta.produto}", peso=${etiqueta.peso}, '
      'preço/kg=${etiqueta.precoKg}, total=${etiqueta.total}, '
      'moeda=${etiqueta.moeda}, revisão=${etiqueta.requerRevisao}',
    );
    for (final opcao in etiqueta.opcoesPreco) {
      debugPrint(
        'OCR opção: ${opcao.descricao}, valor=${opcao.valor}, '
        'mínimo=${opcao.quantidadeMinima}, cartão=${opcao.exigeCartao}',
      );
    }
  }
}
