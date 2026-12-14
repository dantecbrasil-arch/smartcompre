import '../../models/etiqueta_produto.dart';
import '../../models/leitura_ocr.dart';
import '../../models/opcao_preco.dart';
import 'associacao_precos.dart';
import 'leitura_etiqueta.dart';

class EtiquetaUnidadeParser {
  static EtiquetaProduto extrair(String texto) =>
      extrairLeitura(AssociacaoPrecos(LeituraEtiqueta(LeituraOcr(texto))));

  static EtiquetaProduto extrairLeitura(AssociacaoPrecos associacao) {
    final leitura = associacao.leitura;
    final comerciais = associacao.titulos.where(
      (t) => associacao.campo(t).comercial,
    );
    final opcoes = <OpcaoPreco>[];
    var revisar = associacao.ambiguo;
    for (final (campo, descricao) in [
      (CampoEtiqueta.atacado, 'ATACADO'),
      (CampoEtiqueta.cartao, 'PASSAI CRED'),
      (CampoEtiqueta.varejo, 'VAREJO'),
    ]) {
      final rotulos = comerciais.where((t) => associacao.campo(t) == campo);
      if (rotulos.isEmpty) continue;
      final valores = rotulos.map((t) => associacao.pares[t]?.valor).toSet();
      if (valores.length != 1 || valores.single == null) {
        revisar = true;
        continue;
      }
      final atacado = campo == CampoEtiqueta.atacado;
      final minimo = atacado && leitura.minimos.length == 1
          ? leitura.minimos.single
          : null;
      if (atacado && minimo == null) revisar = true;
      opcoes.add(
        OpcaoPreco(
          descricao: descricao,
          valor: valores.single!,
          quantidadeMinima: minimo,
          exigeCartao: campo == CampoEtiqueta.cartao,
        ),
      );
    }
    final precos = associacao.valoresLivres
        .where((v) => !v.medida && !v.porKg && v.valor! > 0)
        .toList();
    final totaisMarcados = associacao.pares.entries
        .where((p) => associacao.campo(p.key) == CampoEtiqueta.total)
        .map((p) => p.value.valor!)
        .toSet();
    double? total;
    if (comerciais.isEmpty &&
        !associacao.ambiguo &&
        !leitura.temCondicaoDeVenda) {
      if (totaisMarcados.length == 1) {
        total = totaisMarcados.single;
      } else if (totaisMarcados.isEmpty &&
          precos.length == 1 &&
          !associacao.auxiliarSemValor) {
        total = precos.single.valor;
      }
    }
    final nome = leitura.nome(associacao.precosPrincipais);
    return EtiquetaProduto(
      produto: nome,
      moeda: leitura.moeda,
      total: total,
      opcoesPreco: opcoes,
      requerRevisao:
          revisar || nome.isEmpty || (total == null && opcoes.isEmpty),
    );
  }
}
