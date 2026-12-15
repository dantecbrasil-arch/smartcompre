import 'dart:math' as math;
import 'dart:ui';

import 'leitura_etiqueta.dart';

class AssociacaoPrecos {
  final LeituraEtiqueta leitura;
  final Map<TrechoEtiqueta, TrechoEtiqueta> pares = {};
  final Set<TrechoEtiqueta> _rotulosComplementares = {};
  final Set<TrechoEtiqueta> _descartados = {};
  final Set<TrechoEtiqueta> _incertos = {};

  AssociacaoPrecos(this.leitura) {
    _separarRodape();
    final titulos = leitura.titulos
        .where((t) => !_descartados.contains(t))
        .toList();
    final valores = leitura.valores
        .where((t) => !_descartados.contains(t))
        .toList();
    if (leitura.espacial) {
      _associarPorPosicao(titulos, valores);
      _associarPeloTexto(
        titulos.where((t) => t.limites == null).toList(),
        valores.where((v) => v.limites == null).toList(),
      );
    } else {
      _associarPeloTexto(titulos, valores);
    }
  }

  CampoEtiqueta campo(TrechoEtiqueta t) =>
      _rotulosComplementares.contains(t) ? CampoEtiqueta.equivalente : t.campo!;

  Iterable<TrechoEtiqueta> get titulos => leitura.titulos.where(
    (t) => !_descartados.contains(t) && !campo(t).auxiliar,
  );

  Iterable<TrechoEtiqueta> get valoresLivres => leitura.valores.where(
    (v) =>
        !_descartados.contains(v) &&
        !_incertos.contains(v) &&
        !pares.containsValue(v),
  );

  Iterable<TrechoEtiqueta> get precosPrincipais => [
    ...pares.entries
        .where((p) => !campo(p.key).auxiliar && !p.value.medida)
        .map((p) => p.value),
    ...valoresLivres.where((v) => !v.medida && !v.porKg),
  ];

  bool get ambiguo =>
      _incertos.isNotEmpty ||
      titulos.any((t) => campo(t).comercial && !pares.containsKey(t));

  bool get auxiliarSemValor => leitura.titulos.any(
    (t) =>
        campo(t).auxiliar && !_descartados.contains(t) && !pares.containsKey(t),
  );

  void _separarRodape() {
    final equivalencias = leitura.titulos
        .where((t) => t.campo == CampoEtiqueta.equivalente)
        .toList();
    final trechos = [...leitura.titulos, ...leitura.valores];
    for (final referencia in equivalencias) {
      final titulo = leitura.linhas[referencia.linha].texto
          .substring(referencia.inicio, referencia.fim)
          .toUpperCase();
      // "Preço por 1 un" também pode ser o cabeçalho da tabela de venda.
      if (RegExp(
            r'^\s*PRE[CÇ]O\s+POR\.?\s*[1IL]\s*UN\.?\s*$',
            caseSensitive: false,
          ).hasMatch(leitura.linhas[referencia.linha].texto) &&
          [CampoEtiqueta.atacado, CampoEtiqueta.varejo].every(
            (tipo) => leitura.titulos.any(
              (t) =>
                  t.campo == tipo &&
                  t.linha > referencia.linha &&
                  leitura.valores.any(
                    (v) => v.linha == t.linha && v.inicio >= t.fim,
                  ),
            ),
          )) {
        _descartados.add(referencia);
        continue;
      }
      final rodapeTextual =
          !leitura.espacial &&
          (titulo.startsWith('PRE') || titulo.startsWith('VALOR')) &&
          leitura.valores.any((v) => v.linha >= referencia.linha);
      for (final trecho in trechos) {
        if (trecho.linha == referencia.linha &&
            trecho.inicio >= referencia.fim) {
          _descartados.add(trecho);
        }
        if (rodapeTextual && trecho.linha > referencia.linha) {
          _descartados.add(trecho);
        }
      }
      if (rodapeTextual ||
          _descartados.any(
            (t) => t.linha == referencia.linha && t.valor != null,
          )) {
        _descartados.add(referencia);
      }
      if (referencia.limites == null) continue;
      final vizinhos = <TrechoEtiqueta>[];
      final outrosRotulos = <List<TrechoEtiqueta>>[];
      for (final tipo in [
        CampoEtiqueta.atacado,
        CampoEtiqueta.cartao,
        CampoEtiqueta.varejo,
      ]) {
        final repetidos = leitura.titulos
            .where(
              (t) =>
                  t.campo == tipo &&
                  t.limites != null &&
                  !_descartados.contains(t),
            )
            .toList();
        if (repetidos.length < 2) continue;
        double distancia(TrechoEtiqueta t) =>
            _distancia(referencia.limites!, t.limites!);
        repetidos.sort((a, b) => distancia(a).compareTo(distancia(b)));
        final vizinho = repetidos.first;
        if (distancia(vizinho) < 7 &&
            distancia(repetidos[1]) - distancia(vizinho) > 1) {
          vizinhos.add(vizinho);
        } else {
          outrosRotulos.add(repetidos);
        }
      }
      _rotulosComplementares.addAll(vizinhos);
      for (final repetidos in outrosRotulos) {
        for (final vizinho in vizinhos) {
          final a = referencia.limites!;
          final b = vizinho.limites!;
          final deslocamento = b.center - a.center;
          final usarLinha = deslocamento.dy.abs() > deslocamento.dx.abs();
          final altura = math.max(1.0, b.height);
          double desvio(TrechoEtiqueta t) {
            final d = t.limites!.center - b.center;
            return (usarLinha ? d.dy : d.dx).abs() / altura;
          }

          repetidos.sort((a, b) => desvio(a).compareTo(desvio(b)));
          if (desvio(repetidos.first) <= 1 &&
              desvio(repetidos[1]) - desvio(repetidos.first) > 1) {
            _rotulosComplementares.add(repetidos.first);
            break;
          }
        }
      }
    }
    for (final t in equivalencias) {
      // Cabeçalhos repetidos já delimitam as colunas da tabela equivalente.
      if (_rotulosComplementares.any(
        (r) => t.limites != null && _distancia(t.limites!, r.limites!) < 7,
      )) {
        _descartados.add(t);
      }
    }
  }

  bool _compativel(TrechoEtiqueta titulo, TrechoEtiqueta valor) {
    final tipo = campo(titulo);
    if (tipo == CampoEtiqueta.peso || tipo == CampoEtiqueta.tara) {
      return !valor.porKg;
    }
    return !valor.medida &&
        (valor.valor! > 0) &&
        (!valor.porKg ||
            tipo == CampoEtiqueta.precoKg ||
            tipo == CampoEtiqueta.equivalente);
  }

  void _associarPeloTexto(
    List<TrechoEtiqueta> titulos,
    List<TrechoEtiqueta> valores,
  ) {
    void juntar(List<TrechoEtiqueta> ts, List<TrechoEtiqueta> vs) {
      if (ts.isEmpty || ts.length != vs.length) return;
      for (final (indice, titulo) in ts.indexed) {
        if (!_compativel(titulo, vs[indice])) return;
      }
      for (final (indice, titulo) in ts.indexed) {
        pares[titulo] = vs[indice];
      }
    }

    for (final linha in titulos.map((t) => t.linha).toSet()) {
      juntar(
        titulos.where((t) => t.linha == linha).toList(),
        valores.where((v) => v.linha == linha).toList(),
      );
    }
    final restantes =
        [
          ...titulos.where((t) => !pares.containsKey(t)),
          ...valores.where((v) => !pares.containsValue(v)),
        ]..sort(
          (a, b) => a.linha == b.linha
              ? a.inicio.compareTo(b.inicio)
              : a.linha.compareTo(b.linha),
        );
    final grupos = <List<TrechoEtiqueta>>[];
    for (final trecho in restantes) {
      if (grupos.isEmpty ||
          (grupos.last.first.campo == null) != (trecho.campo == null)) {
        grupos.add([]);
      }
      grupos.last.add(trecho);
    }
    for (final (indice, grupo) in grupos.indexed) {
      if (grupo.first.campo != null || pares.containsValue(grupo.first)) {
        continue;
      }
      final anterior = indice > 0
          ? grupos[indice - 1]
          : const <TrechoEtiqueta>[];
      final seguinte = indice + 1 < grupos.length
          ? grupos[indice + 1]
          : const <TrechoEtiqueta>[];
      if (anterior.every((t) => !pares.containsKey(t))) juntar(anterior, grupo);
      if (!pares.containsValue(grupo.first) &&
          seguinte.every((t) => !pares.containsKey(t))) {
        juntar(seguinte, grupo);
      }
    }
  }

  void _associarPorPosicao(
    List<TrechoEtiqueta> titulos,
    List<TrechoEtiqueta> valores,
  ) {
    final ts = titulos.where((t) => t.limites != null).toList();
    final vs = valores.where((v) => v.limites != null).toList();
    if (ts.isEmpty || vs.isEmpty) return;
    // Sem caixas por palavra, preços idênticos podem empatar na geometria.
    if (ts.length == 2 &&
        ts.every((t) => campo(t).comercial) &&
        ts.first.linha != ts.last.linha &&
        vs.map((v) => v.valor).toSet().length == 1 &&
        ts.every(
          (t) =>
              vs.where((v) => v.linha == t.linha).length == 1 &&
              vs.any(
                (v) =>
                    v.linha == t.linha &&
                    v.inicio >= t.fim &&
                    _compativel(t, v),
              ),
        )) {
      for (final t in ts) {
        pares[t] = vs.singleWhere((v) => v.linha == t.linha);
      }
      return;
    }
    // Etiquetas ruidosas demais seguem para revisão em vez de forçar combinações.
    if (ts.length > 12 || vs.length > 14) {
      _incertos.addAll(vs);
      return;
    }

    final custos = [
      for (final titulo in ts)
        [
          for (final valor in vs)
            _compativel(titulo, valor)
                ? _custo(titulo.limites!, valor.limites!)
                : double.infinity,
        ],
    ];
    final melhor = _melhorAssociacao(custos);
    for (final (linha, coluna) in melhor.indices.indexed) {
      if (coluna < 0) continue;
      final custo = custos[linha][coluna];
      custos[linha][coluna] = double.infinity;
      final alternativa = _melhorAssociacao(custos);
      custos[linha][coluna] = custo;

      if (alternativa.custo - melhor.custo < 0.65) {
        _incertos.add(vs[coluna]);
        final colunaAlternativa = alternativa.indices[linha];
        if (colunaAlternativa >= 0) _incertos.add(vs[colunaAlternativa]);
      } else {
        pares[ts[linha]] = vs[coluna];
      }
    }
  }
}

double _distancia(Rect a, Rect b) {
  final altura = math.max(1.0, math.min(a.height, b.height));
  return (a.center - b.center).distance / altura;
}

double _custo(Rect a, Rect b) {
  final altura = math.max(1.0, math.min(a.height, b.height));
  final separacaoX = math.max(
    0.0,
    math.max(a.left, b.left) - math.min(a.right, b.right),
  );
  final separacaoY = math.max(
    0.0,
    math.max(a.top, b.top) - math.min(a.bottom, b.bottom),
  );
  final desvioX = (a.center.dx - b.center.dx).abs();
  final desvioY = (a.center.dy - b.center.dy).abs();

  final vertical = separacaoX <= altura
      ? separacaoY / altura +
            3 * desvioX / (math.min(a.width, b.width) + altura)
      : double.infinity;
  final horizontal = separacaoY <= altura
      ? separacaoX / altura +
            3 * desvioY / (altura + math.max(a.height, b.height))
      : double.infinity;
  return math.min(vertical, horizontal);
}

({double custo, List<int> indices}) _melhorAssociacao(
  List<List<double>> custos,
) {
  const semPar = 10.0;
  final memo = <(int, int), ({double custo, List<int> indices})>{};

  ({double custo, List<int> indices}) resolver(int linha, int usados) {
    if (linha == custos.length) return (custo: 0, indices: const []);
    return memo.putIfAbsent((linha, usados), () {
      final pular = resolver(linha + 1, usados);
      var melhor = (
        custo: pular.custo + semPar,
        indices: [-1, ...pular.indices],
      );
      for (final (i, custo) in custos[linha].indexed) {
        final bit = 1 << i;
        if (usados & bit != 0 || custo >= semPar) continue;
        final restante = resolver(linha + 1, usados | bit);
        if (custo + restante.custo < melhor.custo) {
          melhor = (
            custo: custo + restante.custo,
            indices: [i, ...restante.indices],
          );
        }
      }
      return melhor;
    });
  }

  return resolver(0, 0);
}
