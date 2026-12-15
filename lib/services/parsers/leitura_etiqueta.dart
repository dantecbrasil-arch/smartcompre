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
const _unidades = r'UN(?:IDADES?|ID)?';
final _minimo = _expressao(
  r'\bA\s*PARTIR\s*(?:DE\s*)?(\d{1,3}|O\d)\b(?!\s*[,.]\s*\d)'
  '(?:\\s*($_unidades)\\b)?',
);
final _inicioMinimo = _expressao(r'\bA\s*PARTIR\s*(?:DE)?\s*[:.-]?\s*$');
final _quantidadeMinima = _expressao(
  r'^\s*(\d{1,3}|O\d)'
  '(?:\\s*($_unidades)\\.?)?\\s*\$',
);
final _unidadesSoltas = _expressao('^\\s*$_unidades\\.?\\s*\$');
final _rodape = _expressao(
  r'^\s*(?:[*•]|\b(?:VALID(?:ADE|[OA]S?)|PROMO[CÇ][AÃ]O\s+V[AÁ]LIDA|'
  r'CONSULTE|EXCLUSIV[OA]|LIMITAD[OA]|ESTOQUE|ENQUANTO|SUJEITO|'
  r'DATA|FABRICA[CÇ][AÃ]O|C[OÓ]D(?:IGO)?|EAN|GTIN|LOJA|CNPJ|IMPRESS[AÃ]O|RODAP[EÉ])\b)',
);
// Não tratar o sufixo de "4O0G" como uma embalagem de 0 g.
final _embalagem = _expressao(
  r'(?<!\d)(?<!\d[OC])\d+(?:[,.]\d+)?\s*(KG|G|ML|L)\b',
);
// O OCR pode confundir zero com O ou C. Não deduzir o valor da medida.
final _medidaIncerta = _expressao(r'\b\d+[OC]\d*\s*(?:KG|G|ML|L)\b');
final _conteudoLiquido = _expressao(
  r'\bPES[O0]\s+L[IÍ]Q(?:UIDO)?\s*:?\s*\d+(?:[,.]\d+)?\s*(?:G|L|ML)\b',
);
final _rotuloSemProduto = _expressao(
  r'^(?:(?:(?:A|À|POR)\s+)?(?:UN(?:ID(?:ADES?)?)?|K\s*G|G|L|ML)\.?|'
  r'PRE[CÇ]O|VALOR|TOTANL|AT[EÉ]|BRL|EUR|USD|ESPECIAL|IMPERD[IÍ]VEL|CART[AÃ]O|CR[EÉ]D(?:ITO)?)$',
);
final _unidadeKg = _expressao(r'^K\s*G$');
final _atacadoDeformado = _expressao(r'^\s*ATA[CG]AD[D0O]\s+R[S5\$]\s*$');

RegExp _expressao(String fonte) => RegExp(fonte, caseSensitive: false);

class LeituraEtiqueta {
  final List<LinhaOcr> linhas;
  final List<TrechoEtiqueta> titulos = [];
  final List<TrechoEtiqueta> valores = [];
  final List<({int valor, List<int> linhas})> condicoesMinimo = [];
  final Map<int, int> numerosMinimo = {};
  final Set<int> rotulosMinimo = {};
  final Set<int> linhasKg = {};
  final Map<int, String> _nomes = {};
  final String? moeda;
  final bool _formatoBalanca;
  bool nomeIncerto = false;

  LeituraEtiqueta(LeituraOcr leitura, {bool permitirMinimoSemUnidade = true})
    : linhas = leitura.linhas.isEmpty
          ? leitura.texto.split('\n').map(LinhaOcr.new).toList()
          : leitura.linhas,
      moeda = _moeda(leitura.texto),
      _formatoBalanca = _marcaBalanca.hasMatch(leitura.texto) {
    for (final (indice, linha) in linhas.indexed) {
      _lerLinha(indice, linha);
    }
    _lerMinimos(permitirMinimoSemUnidade);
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
      condicoesMinimo.isNotEmpty ||
      linhas.any(
        (linha) =>
            _inicioMinimo.hasMatch(linha.texto) ||
            _expressao(r'\bCART[AÃ]O\b').hasMatch(linha.texto),
      );

  bool linhaAuxiliar(int indice) =>
      _rodape.hasMatch(linhas[indice].texto) ||
      titulos.any((t) => t.linha == indice && t.campo!.auxiliar);

  void _lerMinimos(bool permitirMinimoSemUnidade) {
    final unidades = [
      for (final (i, linha) in linhas.indexed)
        if (_unidadesSoltas.hasMatch(linha.texto)) i,
    ];
    final quantidades = [
      for (final (i, linha) in linhas.indexed)
        if (_quantidadeMinima.firstMatch(linha.texto) case final match?)
          (
            linha: i,
            numero: match.group(1)!,
            temUnidade: match.group(2) != null,
          ),
    ];

    int quantidade(String numero) =>
        int.parse(numero.toUpperCase().replaceFirst('O', '0'));

    void adicionar(String numero, List<int> partes) {
      final valor = quantidade(numero);
      if (valor > 0) condicoesMinimo.add((valor: valor, linhas: partes));
    }

    rotulosMinimo.addAll(unidades);
    for (final candidato in quantidades) {
      final valor = quantidade(candidato.numero);
      if (valor > 0) numerosMinimo[candidato.linha] = valor;
      if (candidato.temUnidade) rotulosMinimo.add(candidato.linha);
    }
    for (final (indice, linha) in linhas.indexed) {
      if (linhaAuxiliar(indice)) continue;
      for (final match in _minimo.allMatches(linha.texto)) {
        final numero = match.group(1)!;
        if (match.group(2) != null) {
          adicionar(numero, [indice]);
        } else {
          rotulosMinimo.add(indice);
          if (quantidade(numero) > 0) {
            numerosMinimo[indice] = quantidade(numero);
          }
          for (final unidade in unidades) {
            if (_linhasProximas(indice, unidade)) {
              adicionar(numero, [indice, unidade]);
            }
          }
          // Preserva a condição textual explícita em etiquetas sem coordenadas.
          if (permitirMinimoSemUnidade &&
              !espacial &&
              int.tryParse(numero) != null) {
            adicionar(numero, [indice]);
          }
        }
      }
      if (!_inicioMinimo.hasMatch(linha.texto)) continue;
      rotulosMinimo.add(indice);
      for (final candidato in quantidades) {
        if (!_linhasProximas(indice, candidato.linha)) continue;
        if (candidato.temUnidade) {
          adicionar(candidato.numero, [indice, candidato.linha]);
        } else {
          for (final unidade in unidades) {
            if (_formaSequencia(indice, candidato.linha, unidade)) {
              adicionar(candidato.numero, [indice, candidato.linha, unidade]);
            }
          }
        }
      }
    }
  }

  bool _linhasProximas(int primeira, int segunda) {
    final a = linhas[primeira].limites;
    final b = linhas[segunda].limites;
    if (a == null || b == null) return !espacial && segunda == primeira + 1;
    return !a.isEmpty && !b.isEmpty && _linhasVizinhas(a, b);
  }

  bool _formaSequencia(int inicio, int valor, int unidade) {
    if (!_linhasProximas(valor, unidade)) return false;
    if (!espacial) return true;
    final a = linhas[inicio].limites!;
    final b = linhas[valor].limites!;
    final c = linhas[unidade].limites!;
    final altura = math.max(a.height, math.max(b.height, c.height));
    final vertical =
        (b.center.dy - a.center.dy) * (c.center.dy - b.center.dy) > 0 &&
        _sobreposicao(a.left, a.right, b.left, b.right, c.left, c.right) >=
            -altura;
    final horizontal =
        (b.center.dx - a.center.dx) * (c.center.dx - b.center.dx) > 0 &&
        _sobreposicao(a.top, a.bottom, b.top, b.bottom, c.top, c.bottom) >=
            -altura;
    return vertical || horizontal;
  }

  static final _metadadosLoja = _expressao(
    r'^\s*(?:(?:A\s+)?DATA\s+DE\s+EMISS[AÃ]O\b.*|(?:LJ|LOJA)\.?\s*[:#-]?\s*\d+)\s*$',
  );

  void _lerLinha(int indice, LinhaOcr linha) {
    final texto = linha.texto;
    if (_metadadosLoja.hasMatch(texto)) return;
    if (_rodape.hasMatch(texto) || _quantidadeMinima.hasMatch(texto)) return;
    if (_unidadeKg.hasMatch(texto.trim())) linhasKg.add(indice);

    final limites = _LimitesLinha(linha);
    final marcadores = <TrechoEtiqueta>[];
    // Uma leitura aproximada só vale como cabeçalho numa tabela comercial.
    if (_atacadoDeformado.hasMatch(texto) &&
        !_campos[CampoEtiqueta.atacado]!.hasMatch(texto) &&
        linha.limites?.isEmpty == false &&
        linhas.any((l) => _campos[CampoEtiqueta.varejo]!.hasMatch(l.texto)) &&
        linhas.any((l) => _campos[CampoEtiqueta.cartao]!.hasMatch(l.texto))) {
      nomeIncerto = true;
      marcadores.add(
        TrechoEtiqueta(
          linha: indice,
          inicio: 0,
          fim: texto.length,
          campo: CampoEtiqueta.atacado,
          limites: linha.limites,
        ),
      );
    }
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
      ..._minimo.allMatches(texto).map((t) => t.start),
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
        !_rotuloSemProduto.hasMatch(nome)) {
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
    int? anteriorNaFoto;
    for (final indice in indices) {
      final vizinho = anteriorNaFoto;
      anteriorNaFoto = indice;
      if (vizinho == null || !_mesmoNome(vizinho, indice)) {
        grupos.add([indice]);
        continue;
      }
      final grupo = grupos.last;
      final anterior = _nomes[grupo.last]!;
      final atual = _nomes[indice]!;
      if (anterior.toUpperCase() == atual.toUpperCase()) continue;
      // Não juntar o rodapé da primeira etiqueta ao título da segunda.
      if (espacial &&
          _embalagem.hasMatch(atual) &&
          RegExp(r'[A-Za-zÀ-ÿ]{2,}').allMatches(atual).length >= 2 &&
          (valores.any((v) => v.linha == vizinho) ||
              _repeteTituloAcima(indice))) {
        nomeIncerto = true;
        grupos.add([indice]);
      } else if (_tituloCortado(grupo.last, indice)) {
        nomeIncerto = true;
        grupo[grupo.length - 1] = indice;
      } else if (_repeticaoDeLetra(grupo.last, indice)) {
        nomeIncerto = true;
        if (atual.length < anterior.length) grupo[grupo.length - 1] = indice;
      } else if (_titulosAlternativos(anterior, atual)) {
        nomeIncerto = true;
        grupos.add([indice]);
      } else {
        grupo.add(indice);
      }
    }
    int evidencias(List<int> grupo) {
      final nome = grupo.map((i) => _nomes[i]!).join(' ');
      final palavras = RegExp(r'[A-Za-zÀ-ÿ]{2,}').allMatches(nome).length;
      return (_embalagem.hasMatch(nome) ? 2 : 0) + (palavras > 1 ? 1 : 0);
    }

    final pontos = precos.map((p) => p.limites?.center).nonNulls.toList();
    double distancia(List<int> grupo) => grupo
        .map((i) => linhas[i].limites?.center)
        .nonNulls
        .expand((centro) => pontos.map((p) => (centro - p).distance))
        .fold(double.infinity, math.min);

    final melhor = grupos.reduce((a, b) {
      final comparacao = evidencias(a).compareTo(evidencias(b));
      if (comparacao != 0) return comparacao > 0 ? a : b;
      return espacial && distancia(b) < distancia(a) ? b : a;
    });
    final vistos = <String>{};
    final nome = melhor
        .map((indice) => _nomes[indice]!)
        .where((nome) => vistos.add(nome.toUpperCase()))
        .join(' ');
    // Corrigir apenas a palavra inteira, sem alterar modelos nem medidas.
    if (_medidaIncerta.hasMatch(nome)) nomeIncerto = true;
    if (_embalagem.hasMatch(nome)) {
      final corrigido = nome.replaceFirst(
        RegExp(r'^CARV[AÃ]0(?=\s)'),
        'CARVÃO',
      );
      if (corrigido != nome) nomeIncerto = true;
      return corrigido;
    }
    return nome;
  }

  bool _repeteTituloAcima(int indice) {
    final caixa = linhas[indice].limites;
    if (caixa == null || caixa.isEmpty) return false;
    final atual = _nomes[indice]!.toUpperCase();
    final unidade = _embalagem.firstMatch(atual)!.group(1);
    final palavras = atual.split(' ').where((p) => p.length >= 6);
    for (final outro in _nomes.keys) {
      final acima = linhas[outro].limites;
      if (acima == null ||
          acima.bottom + caixa.height >= caixa.top ||
          (acima.left - caixa.left).abs() > caixa.height * 2) {
        continue;
      }
      final titulo = _nomes[outro]!.toUpperCase();
      if (!titulo.endsWith(unidade!)) continue;
      for (final p in palavras) {
        for (final q in titulo.split(' ')) {
          if (p.length != q.length) continue;
          var erros = 0;
          for (var i = 0; i < p.length; i++) {
            if (p[i] != q[i]) erros++;
          }
          if (erros <= 2) return true;
        }
      }
    }
    return false;
  }

  bool _tituloCortado(int a, int b) {
    final topo = linhas[a].limites;
    final proximo = linhas[b].limites;
    if (topo == null ||
        proximo == null ||
        topo.top > 0 ||
        proximo.top <= 0 ||
        topo.bottom < proximo.top ||
        _embalagem.hasMatch(_nomes[a]!)) {
      return false;
    }
    final x = _nomes[a]!.toUpperCase().split(' ');
    final y = _nomes[b]!.toUpperCase().split(' ');
    if (x.length < 4 || x.length != y.length) return false;
    // Compara letras alinhadas, sem substituir caracteres da gramatura.
    var iguais = 0;
    var total = 0;
    for (var i = 0; i < x.length; i++) {
      final u = x[i], v = y[i];
      if ((u.length - v.length).abs() > 1) return false;
      total += math.max(u.length, v.length);
      for (var j = 1; j <= math.min(u.length, v.length); j++) {
        if (u[u.length - j] == v[v.length - j]) iguais++;
      }
    }
    return iguais * 100 >= total * 60;
  }

  bool _repeticaoDeLetra(int a, int b) {
    if (linhas[a].limites?.isEmpty != false ||
        linhas[b].limites?.isEmpty != false) {
      return false;
    }
    final primeiro = _nomes[a]!.toUpperCase();
    final segundo = _nomes[b]!.toUpperCase();
    if (!_embalagem.hasMatch(primeiro) || !_embalagem.hasMatch(segundo)) {
      return false;
    }
    final curto = primeiro.length < segundo.length ? primeiro : segundo;
    final longo = primeiro.length < segundo.length ? segundo : primeiro;
    if (longo.length != curto.length + 1) return false;
    final palavras = longo.split(' ');
    if (palavras.length < 4) return false;
    final embalagem = _embalagem.firstMatch(longo)!;
    final diferencas = RegExp(r'([A-ZÀ-ÖØ-Þ])\1').allMatches(longo);
    return diferencas.any((m) {
      final anteriores = longo.substring(0, m.start).split(' ');
      final palavra =
          anteriores.last + longo.substring(m.start).split(' ').first;
      // A descrição inicial e a embalagem/variante final precisam coincidir.
      return anteriores.length >= 3 &&
          m.start < embalagem.start &&
          RegExp(r'^[A-ZÀ-ÖØ-Þ]{6,}$').hasMatch(palavra) &&
          longo.replaceRange(m.start, m.start + 1, '') == curto;
    });
  }

  bool _titulosAlternativos(String a, String b) {
    if (_embalagem.hasMatch(a) && _embalagem.hasMatch(b)) return true;
    final primeiro = a.toUpperCase().split(' ');
    final segundo = b.toUpperCase().split(' ');
    return primeiro.length >= 2 &&
        segundo.length >= 2 &&
        primeiro.first == segundo.first;
  }

  bool _mesmoNome(int a, int b) {
    final anterior = linhas[a].limites;
    final atual = linhas[b].limites;
    if (anterior == null || atual == null) return b == a + 1;
    final altura = math.max(anterior.height, atual.height);
    return (anterior.left - atual.left).abs() <= altura * 1.5 &&
        (atual.top - anterior.bottom).abs() <= altura;
  }

  static String? _moeda(String texto) {
    if (_expressao(r'R[\$S5]').hasMatch(texto)) return 'BRL';
    if (texto.contains('€')) return 'EUR';
    final semCifraoCorrompido = texto.replaceAll(
      RegExp(r'/[ \t]*\$[ \t]*/'),
      '',
    );
    if (semCifraoCorrompido.contains(r'$')) return 'USD';
    if (semCifraoCorrompido != texto) return null;
    return 'BRL';
  }
}

double _sobreposicao(
  double a1,
  double a2,
  double b1,
  double b2,
  double c1,
  double c2,
) => math.min(a2, math.min(b2, c2)) - math.max(a1, math.max(b1, c1));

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
