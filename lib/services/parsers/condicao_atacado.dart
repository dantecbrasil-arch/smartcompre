import 'dart:math' as math;
import 'dart:ui';

import 'associacao_precos.dart';
import 'leitura_etiqueta.dart';

class CondicaoAtacado {
  final Set<int> minimos;
  final Set<int> numerosNaRegiao;
  final Rect? recorte;
  final bool temRotuloNaRegiao;

  const CondicaoAtacado({
    this.minimos = const {},
    this.numerosNaRegiao = const {},
    this.recorte,
    this.temRotuloNaRegiao = false,
  });

  int? get minimo => minimos.length == 1 ? minimos.single : null;

  int? get sugestao =>
      minimos.isEmpty && temRotuloNaRegiao && numerosNaRegiao.length == 1
      ? numerosNaRegiao.single
      : null;

  factory CondicaoAtacado.daAssociacao(AssociacaoPrecos associacao) {
    final leitura = associacao.leitura;
    if (!leitura.espacial) {
      return CondicaoAtacado(
        minimos: leitura.condicoesMinimo.map((c) => c.valor).toSet(),
      );
    }

    final regioes = [
      for (final titulo in associacao.titulos)
        if (associacao.campo(titulo).comercial &&
            titulo.limites?.isEmpty == false)
          (
            campo: associacao.campo(titulo),
            area: titulo.limites!.expandToInclude(
              associacao.pares[titulo]?.limites ?? titulo.limites!,
            ),
            altura: titulo.limites!.height,
          ),
    ];
    final atacados = regioes.where((r) => r.campo == CampoEtiqueta.atacado);
    if (atacados.length != 1) return const CondicaoAtacado();
    final atacado = atacados.single;
    final area = atacado.area;
    final altura = atacado.altura;
    final tabela = regioes
        .map((r) => r.area)
        .reduce((a, b) => a.expandToInclude(b));
    final primeira = regioes.first.area.center;
    final alcanceX = regioes
        .map((r) => (r.area.center.dx - primeira.dx).abs())
        .reduce(math.max);
    final alcanceY = regioes
        .map((r) => (r.area.center.dy - primeira.dy).abs())
        .reduce(math.max);
    final colunas = alcanceX >= alcanceY;
    double eixo(Offset ponto) => colunas ? ponto.dx : ponto.dy;

    // A região termina na metade da distância até a modalidade vizinha.
    var esquerda = area.left - (colunas ? altura : 8 * altura);
    var direita = area.right + (colunas ? altura : 8 * altura);
    var topo = area.top - (colunas ? 6 * altura : altura);
    var base = area.bottom + (colunas ? 6 * altura : altura);
    for (final outra in regioes.where(
      (r) => r.campo != CampoEtiqueta.atacado,
    )) {
      final centro = eixo(area.center);
      final vizinho = eixo(outra.area.center);
      if ((centro - vizinho).abs() < altura) return const CondicaoAtacado();
      final limite = (centro + vizinho) / 2;
      if (colunas && vizinho < centro) esquerda = math.max(esquerda, limite);
      if (colunas && vizinho > centro) direita = math.min(direita, limite);
      if (!colunas && vizinho < centro) topo = math.max(topo, limite);
      if (!colunas && vizinho > centro) base = math.min(base, limite);
    }

    final rodape = leitura.linhas.indexed
        .where((p) => leitura.linhaAuxiliar(p.$1))
        .map((p) => p.$2.limites)
        .nonNulls
        .where((r) => !r.isEmpty && r.top >= tabela.bottom)
        .map((r) => r.top)
        .fold(double.infinity, math.min);
    final regiao = Rect.fromLTRB(
      esquerda,
      topo,
      direita,
      math.min(base, rodape),
    );
    Rect? limites(int i) {
      final caixa = leitura.linhas[i].limites;
      return caixa?.isEmpty == false ? caixa : null;
    }

    bool dentro(Rect caixa) =>
        caixa.bottom <= rodape && regiao.contains(caixa.center);

    final confirmados = <int>{};
    for (final condicao in leitura.condicoesMinimo) {
      final partes = condicao.linhas.map(limites).nonNulls.toList();
      if (partes.length != condicao.linhas.length) continue;
      final faixa = partes.reduce((a, b) => a.expandToInclude(b));
      if (faixa.bottom > rodape) continue;
      final faixaHorizontal =
          colunas &&
          partes.length > 1 &&
          faixa.height <= 2 * altura &&
          faixa.top >= tabela.bottom &&
          partes.any(dentro);
      // Uma condição impressa em uma faixa separada pode valer para a tabela.
      final notaDaTabela =
          partes.length == 1 &&
          faixa.width >= 8 * altura &&
          faixa.top >= tabela.bottom + 2.5 * altura &&
          faixa.top <= tabela.bottom + 12 * altura &&
          (!colunas ||
              regioes.where((r) {
                    final x = r.area.center.dx;
                    return x >= faixa.left && x <= faixa.right;
                  }).length >=
                  2) &&
          !regioes.any((r) => r.area.inflate(2.5 * altura).overlaps(faixa));
      if (partes.every(dentro) || faixaHorizontal || notaDaTabela) {
        confirmados.add(condicao.valor);
      }
    }
    if (confirmados.length == 1) return CondicaoAtacado(minimos: confirmados);

    bool fragmentoNaRegiao(int linha) {
      final caixa = limites(linha);
      return caixa != null && dentro(caixa) && !caixa.overlaps(area);
    }

    final rotulos = leitura.rotulosMinimo.where(fragmentoNaRegiao).toSet();
    final numeros = leitura.numerosMinimo.entries
        .where((p) => fragmentoNaRegiao(p.key))
        .toList();
    final fragmentos = {...rotulos, ...numeros.map((p) => p.key)};
    Rect? recorte;
    if (fragmentos.isNotEmpty) {
      final faixa = fragmentos
          .map((i) => limites(i)!)
          .reduce((a, b) => a.expandToInclude(b));
      recorte = regiao.intersect(faixa.inflate(3 * altura));
    }
    return CondicaoAtacado(
      minimos: confirmados,
      numerosNaRegiao: numeros.map((p) => p.value).toSet(),
      recorte: recorte,
      temRotuloNaRegiao: rotulos.isNotEmpty,
    );
  }
}
