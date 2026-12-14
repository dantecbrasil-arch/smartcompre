import 'dart:math' as math;
import 'dart:ui';

import '../../models/leitura_ocr.dart';

enum CampoEtiqueta {
  atacado,
  cartao,
  varejo,
  precoKg,
  total,
  peso,
  tara,
  caixa,
  multiplo,
  equivalente;

  bool get comercial => this == atacado || this == cartao || this == varejo;
  bool get auxiliar => this == caixa || this == multiplo || this == equivalente;
}

class TrechoEtiqueta {
  final int linha;
  final int inicio;
  final int fim;
  final Rect? limites;
  final CampoEtiqueta? campo;
  final double? valor;
  final bool medida;
  final bool porKg;
  final bool kgAvulso;

  const TrechoEtiqueta({
    required this.linha,
    required this.inicio,
    required this.fim,
    this.limites,
    this.campo,
    this.valor,
    this.medida = false,
    this.porKg = false,
    this.kgAvulso = false,
  });
}

final _campos = <CampoEtiqueta, RegExp>{
  CampoEtiqueta.equivalente: _expressao(
    r'\b(?:(?:PRE[CÇ]O|VALOR)\s+(?:POR|EQUIVALENTE)|EQUIV(?:ALENTE)?\.?)'
    r'(?:\s+(?:\d+\s*)?(?:KG|L|G|ML|UN(?:IDADE)?))?\b'
    r'|\bR[\$S5]\s*/\s*(?:L|100\s*G)\b',
  ),
  CampoEtiqueta.precoKg: _expressao(
    r'\b(?:PRE[CÇ]O\s*(?:/\s*K\s*G|K\s*G)|R[\$S5]\s*/\s*K\s*G)\b',
  ),
  CampoEtiqueta.atacado: _expressao(r'\b(?:ATA\s*CAD[O0]|ALA\s*CAD[O0])\b'),
  CampoEtiqueta.cartao: _expressao(
    r'\b(?:CART[AÃ]O\s+)?(?:PASSA[IÍ]|PAGSAI|PASGAI|PABSAI)(?:\s+CR[EÉ]D(?:ITO)?)?\b',
  ),
  CampoEtiqueta.varejo: _expressao(r'\bVAREJ[O0A]\b'),
  CampoEtiqueta.total: _expressao(r'\b(?:VALOR\s+)?TOTAL\b'),
  CampoEtiqueta.peso: _expressao(r'\bPES[O0](?:\s+L[IÍ]Q(?:UIDO)?)?\b'),
  CampoEtiqueta.tara: _expressao(r'\bTARA\b'),
  CampoEtiqueta.caixa: _expressao(
    r'\b(?:CX|CAIXA)\s*(?:C\s*/\s*)?\d{1,3}\b|^\s*CX\s*$',
  ),
  CampoEtiqueta.multiplo: _expressao(r'\bAM\s*\d{1,3}\b|^\s*AM\s*$'),
};

final _numero = RegExp(
  r'(?<![\w.,/])((?:\d{1,3}(?:\.\d{3})+|\d+)\s*[,.]\s*\d{2,3})(?!\d|[.,]\d)',
);
final _numeroBalancaSemSeparador = _expressao(
  r'^\s*(?:(?:R[\$S5](?:\s*/\s*KG)?|TARA|PES[O0]|TOTAL)\s*:?\s*)?'
  r'(\d+[ \t]+\d{2,3})(?=\s*(?:KG)?\s*$)',
);
final _marcaBalanca = _expressao(r'\b(?:TARA|PES[O0]|R[\$S5]\s*/\s*KG)\b');
final _minimo = _expressao(r'\bA\s*PARTIR\s*(?:DE\s*)?(\d{1,3})\b');
final _inicioMinimo = _expressao(r'\bA\s*PARTIR\s*(?:DE)?\s*[:.-]?\s*$');
final _quantidadeMinima = _expressao(
  r'^\s*(\d{1,3})\s*UN(?:ID|IDADE|IDADES)?\.?\s*$',
);
final _rodape = _expressao(
  r'^\s*(?:[*•]|\b(?:VALID(?:ADE|[OA]S?)|PROMO[CÇ][AÃ]O\s+V[AÁ]LIDA|'
  r'CONSULTE|EXCLUSIV[OA]|LIMITAD[OA]|ESTOQUE|ENQUANTO|SUJEITO|'
  r'DATA|FABRICA[CÇ][AÃ]O|C[OÓ]D(?:IGO)?|EAN|GTIN|LOJA|CNPJ|IMPRESS[AÃ]O|RODAP[EÉ])\b)',
);
final _embalagem = _expressao(r'\d+(?:[,.]\d+)?\s*(?:KG|G|ML|L)\b');
final _conteudoLiquido = _expressao(
  r'\bPES[O0]\s+L[IÍ]Q(?:UIDO)?\s*:?\s*\d+(?:[,.]\d+)?\s*(?:G|L|ML)\b',
);
final _unidadeSozinha = _expressao(r'^(?:K\s*G|G|L|ML|UN(?:ID(?:ADE)?)?\.?)$');
final _unidadeKg = _expressao(r'^K\s*G$');

RegExp _expressao(String fonte) => RegExp(fonte, caseSensitive: false);

class LeituraEtiqueta {
  final List<LinhaOcr> linhas;
  final List<TrechoEtiqueta> titulos = [];
  final List<TrechoEtiqueta> valores = [];
  final Set<int> minimos = {};
  final Set<int> linhasKg = {};
  final Map<int, String> _nomes = {};
  final String moeda;
  final bool _formatoBalanca;

  LeituraEtiqueta(LeituraOcr leitura)
    : linhas = leitura.linhas.isEmpty
          ? leitura.texto.split('\n').map(LinhaOcr.new).toList()
          : leitura.linhas,
      moeda = _moeda(leitura.texto),
      _formatoBalanca = _marcaBalanca.hasMatch(leitura.texto) {
    for (final (indice, linha) in linhas.indexed) {
      _lerLinha(indice, linha);
    }
    _lerMinimosEmMaisDeUmaLinha();
  }

  bool get espacial => linhas.any(
    (linha) =>
        linha.limites?.isEmpty == false ||
        linha.elementos.any((elemento) => !elemento.limites.isEmpty),
  );

  bool get temEmbalagem =>
      _nomes.values.any(_embalagem.hasMatch) ||
      linhas.any((linha) => _conteudoLiquido.hasMatch(linha.texto));

  bool get temCondicaoDeVenda =>
      minimos.isNotEmpty ||
      linhas.any(
        (linha) =>
            _inicioMinimo.hasMatch(linha.texto) ||
            _expressao(r'\bCART[AÃ]O\b').hasMatch(linha.texto),
      );

  void _lerMinimosEmMaisDeUmaLinha() {
    for (final (indice, linha) in linhas.indexed) {
      if (!_inicioMinimo.hasMatch(linha.texto)) continue;
      for (final (outroIndice, outraLinha) in linhas.indexed) {
        final match = _quantidadeMinima.firstMatch(outraLinha.texto);
        if (match == null) continue;
        final a = linha.limites;
        final b = outraLinha.limites;
        final perto = a == null || b == null
            ? outroIndice == indice + 1
            : _linhasVizinhas(a, b);
        final quantidade = int.parse(match.group(1)!);
        if (perto && quantidade > 0) minimos.add(quantidade);
      }
    }
  }

  void _lerLinha(int indice, LinhaOcr linha) {
    final texto = linha.texto;
    if (_rodape.hasMatch(texto) || _quantidadeMinima.hasMatch(texto)) return;
    if (_unidadeKg.hasMatch(texto.trim())) linhasKg.add(indice);

    final limites = _LimitesLinha(linha);
    final marcadores = <TrechoEtiqueta>[];
    final conteudo = _conteudoLiquido.firstMatch(texto);
    for (final entrada in _campos.entries) {
      for (final match in entrada.value.allMatches(texto)) {
        if (entrada.key == CampoEtiqueta.peso &&
            conteudo?.start == match.start) {
          continue;
        }
        if (marcadores.any(
          (t) => match.start < t.fim && match.end > t.inicio,
        )) {
          continue;
        }
        marcadores.add(
          TrechoEtiqueta(
            linha: indice,
            inicio: match.start,
            fim: match.end,
            limites: limites.dosCaracteres(match.start, match.end),
            campo: entrada.key,
          ),
        );
      }
    }
    marcadores.sort((a, b) => a.inicio.compareTo(b.inicio));
    titulos.addAll(marcadores);

    final minimosNaLinha = _minimo.allMatches(texto).toList();
    for (final match in minimosNaLinha) {
      final quantidade = int.parse(match.group(1)!);
      if (quantidade > 0) minimos.add(quantidade);
    }

    final numeros = <TrechoEtiqueta>[];
    final candidatos = [
      ..._numero.allMatches(texto),
      if (_formatoBalanca) ..._numeroBalancaSemSeparador.allMatches(texto),
    ];
    for (final match in candidatos) {
      final trecho = match.group(1)!;
      final inicio = match.end - trecho.length;
      if (marcadores.any((t) => inicio < t.fim && match.end > t.inicio)) {
        continue;
      }
      final depois = texto.substring(match.end);
      if (_expressao(r'^\s*(?:%|[/]\s*\d{2,4}(?:[/]|\b))').hasMatch(depois)) {
        continue;
      }
      final espacos = RegExp(r'\s+');
      final bruto = trecho.contains(',') || trecho.contains('.')
          ? trecho.replaceAll(espacos, '')
          : trecho.replaceFirst(espacos, '.');
      final virgula = bruto.contains(',');
      final valor = double.tryParse(
        virgula ? bruto.replaceAll('.', '').replaceAll(',', '.') : bruto,
      );
      if (valor == null || !valor.isFinite) continue;

      final fracao = bruto.length - bruto.lastIndexOf(virgula ? ',' : '.') - 1;
      final kg = _expressao(r'^\s*KG\b').hasMatch(depois);
      final medida =
          fracao == 3 || (kg && _expressao(r'^KG\b').hasMatch(depois));
      final porKg = _expressao(r'^\s*/\s*KG\b').hasMatch(depois);
      if (_expressao(r'^\s*(?:/\s*(?:L|100\s*G)|ML|G|L)\b').hasMatch(depois)) {
        continue;
      }
      numeros.add(
        TrechoEtiqueta(
          linha: indice,
          inicio: inicio,
          fim: match.end,
          limites: limites.dosCaracteres(inicio, match.end),
          valor: valor,
          medida: medida,
          kgAvulso: kg && !medida,
          porKg: porKg,
        ),
      );
    }
    valores.addAll(numeros);

    final cortes = [
      texto.length,
      ...marcadores.map((t) => t.inicio),
      ...numeros.map((t) => t.inicio),
      ...minimosNaLinha.map((t) => t.start),
      if (_inicioMinimo.firstMatch(texto) case final trecho?) trecho.start,
      if (conteudo != null) conteudo.start,
    ];
    final nome = texto
        .substring(0, cortes.reduce(math.min))
        .replaceAll(_expressao(r'\bOFERTAS?\b'), '')
        .replaceAll(_expressao(r'(?:R[\$S5]|[€$])\s*$'), '')
        .replaceAll(RegExp(r'^\s*[-:|*]+\s*|[\s:|*-]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (RegExp(r'[A-Za-zÀ-ÿ]{2}').hasMatch(nome) &&
        !_unidadeSozinha.hasMatch(nome) &&
        !_expressao(
          r'^(?:UNIDADES?|PRE[CÇ]O|VALOR|AT[EÉ]|BRL|EUR|USD|ESPECIAL|IMPERD[IÍ]VEL)$',
        ).hasMatch(nome)) {
      _nomes[indice] = nome;
    }
  }

  String nome(Iterable<TrechoEtiqueta> precos) {
    if (_nomes.isEmpty) return '';
    final indices = _nomes.keys.toList();
    if (espacial && indices.every((i) => linhas[i].limites != null)) {
      indices.sort((a, b) {
        final primeira = linhas[a].limites!;
        final segunda = linhas[b].limites!;
        final delta = primeira.center.dy - segunda.center.dy;
        return delta.abs() <= math.min(primeira.height, segunda.height) / 2
            ? primeira.left.compareTo(segunda.left)
            : delta.compareTo(0);
      });
    }
    final grupos = <List<int>>[];
    for (final indice in indices) {
      if (grupos.isEmpty || !_mesmoNome(grupos.last.last, indice)) {
        grupos.add([indice]);
      } else {
        grupos.last.add(indice);
      }
    }
    if (espacial && grupos.length > 1) {
      final pontos = precos.map((p) => p.limites?.center).nonNulls;
      double distancia(List<int> grupo) {
        return grupo
            .expand(
              (i) => pontos.map(
                (p) => linhas[i].limites == null
                    ? double.infinity
                    : (linhas[i].limites!.center - p).distance,
              ),
            )
            .fold(double.infinity, math.min);
      }

      grupos.sort((a, b) => distancia(a).compareTo(distancia(b)));
    }
    return grupos.first.map((indice) => _nomes[indice]!).join(' ');
  }

  bool _mesmoNome(int a, int b) {
    final anterior = linhas[a].limites;
    final atual = linhas[b].limites;
    if (anterior == null || atual == null) return b == a + 1;
    final altura = math.max(anterior.height, atual.height);
    return (anterior.left - atual.left).abs() <= altura * 1.5 &&
        (atual.top - anterior.bottom).abs() <= altura;
  }

  static String _moeda(String texto) {
    if (_expressao(r'R[\$S5]').hasMatch(texto)) return 'BRL';
    if (texto.contains('€')) return 'EUR';
    if (texto.contains(r'$')) return 'USD';
    return 'BRL';
  }
}

bool _linhasVizinhas(Rect a, Rect b) {
  final altura = math.max(a.height, b.height);
  final dx = math.max(a.left, b.left) - math.min(a.right, b.right);
  final dy = math.max(a.top, b.top) - math.min(a.bottom, b.bottom);
  return (dx <= altura && dy <= 3 * altura) ||
      (dy <= altura && dx <= 3 * altura);
}

class _LimitesLinha {
  final Rect? linha;
  final List<({int inicio, int fim, Rect limites})> _elementos = [];

  _LimitesLinha(LinhaOcr origem) : linha = origem.limites {
    var cursor = 0;
    for (final elemento in origem.elementos) {
      final inicio = origem.texto.indexOf(elemento.texto, cursor);
      if (inicio < 0) continue;
      cursor = inicio + elemento.texto.length;
      if (!elemento.limites.isEmpty) {
        _elementos.add((
          inicio: inicio,
          fim: cursor,
          limites: elemento.limites,
        ));
      }
    }
  }

  Rect? dosCaracteres(int inicio, int fim) {
    Rect? limites;
    for (final elemento in _elementos) {
      if (inicio >= elemento.fim || fim <= elemento.inicio) continue;
      limites = limites?.expandToInclude(elemento.limites) ?? elemento.limites;
    }
    return limites ?? linha;
  }
}
