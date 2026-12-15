import '../../models/etiqueta_produto.dart';
import '../../models/leitura_ocr.dart';
import 'associacao_precos.dart';
import 'leitura_etiqueta.dart';

class EtiquetaPesoParser {
  static EtiquetaProduto extrair(String texto) =>
      extrairLeitura(AssociacaoPrecos(LeituraEtiqueta(LeituraOcr(texto))));

  static EtiquetaProduto extrairLeitura(AssociacaoPrecos associacao) {
    final leitura = associacao.leitura;
    double? valorDe(CampoEtiqueta campo) {
      final valores = associacao.pares.entries
          .where((p) => associacao.campo(p.key) == campo)
          .map((p) => p.value.valor!)
          .where((valor) => valor > 0)
          .toSet();
      return valores.length == 1 ? valores.single : null;
    }

    var peso = valorDe(CampoEtiqueta.peso);
    var precoKg = valorDe(CampoEtiqueta.precoKg);
    var total = valorDe(CampoEtiqueta.total);
    final livres = associacao.valoresLivres.where((v) => v.valor! > 0).toList();
    final medidas = livres.where((v) => v.medida).toList();
    if (!associacao.ambiguo && peso == null && medidas.length == 1) {
      peso = medidas.single.valor;
    }

    final precos = livres.where((v) => !v.medida).toList();
    if (!associacao.ambiguo) {
      final porKg = precos.where((v) => v.porKg || v.kgAvulso).toList();
      if (precoKg == null && porKg.length == 1) {
        precoKg = porKg.single.valor;
        precos.remove(porKg.single);
      }
      if (precoKg == null &&
          precos.length == 1 &&
          (leitura.linhasKg.isNotEmpty ||
              (!leitura.espacial && total != null))) {
        precoKg = precos.removeLast().valor;
      }
      if (!leitura.espacial &&
          peso != null &&
          precoKg == null &&
          total == null &&
          precos.length == 2) {
        // Etiquetas de balança sem títulos preservam a ordem do texto.
        precoKg = precos.removeAt(0).valor;
      }
      if (!leitura.espacial &&
          peso != null &&
          precoKg != null &&
          total == null &&
          precos.length == 1) {
        total = precos.single.valor;
      }
    }
    final nome = leitura.nome(associacao.precosPrincipais);
    return EtiquetaProduto(
      produto: nome,
      moeda: leitura.moeda,
      peso: peso,
      precoKg: precoKg,
      total: total,
      requerRevisao:
          associacao.ambiguo ||
          leitura.nomeIncerto ||
          leitura.moeda == null ||
          nome.isEmpty ||
          peso == null ||
          precoKg == null,
    );
  }
}
