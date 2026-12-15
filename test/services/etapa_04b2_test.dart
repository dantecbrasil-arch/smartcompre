import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/leitura_ocr.dart';
import 'package:smartcompre/services/etiqueta_parser.dart';
import 'package:smartcompre/services/ocr_service.dart';

const _nome = 'BATATA PALHA MODELOX 400g TRAD';
const _nomeRepetido = 'BATATA PALHA MODDELOX 400g TRAD';

void main() {
  test('fruta: emissão e loja não identificam o produto', () {
    const linhas = [
      LinhaOcr('RS', limites: Rect.fromLTRB(244, 176, 318, 236)),
      LinhaOcr('Preco por. lun', limites: Rect.fromLTRB(236, 264, 416, 296)),
      LinhaOcr('Alacado 12,80', limites: Rect.fromLTRB(234, 288, 412, 318)),
      LinhaOcr('Varejo 12,80', limites: Rect.fromLTRB(232, 320, 410, 356)),
      LinhaOcr('12,80', limites: Rect.fromLTRB(434, 84, 758, 242)),
      LinhaOcr('0000000000000', limites: Rect.fromLTRB(578, 330, 728, 350)),
      LinhaOcr('LJ 000', limites: Rect.fromLTRB(978, 332, 1040, 348)),
      LinhaOcr(
        'A DATA DE EMISSAO 01-JAN',
        limites: Rect.fromLTRB(1114, -4, 1148, 326),
      ),
    ];
    final texto = linhas.map((linha) => linha.texto).join('\n');
    for (final leitura in [
      LeituraOcr(texto),
      LeituraOcr(texto, linhas: linhas),
    ]) {
      final resultado = EtiquetaParser.extrairLeitura(leitura);
      expect(resultado.produto, isEmpty);
      expect(resultado.requerRevisao, isTrue);
      expect(resultado.opcoesPreco.map((opcao) => opcao.valor), [12.80, 12.80]);
    }
  });

  test('preserva o nome impresso próximo da data e da loja', () {
    final resultado = EtiquetaParser.extrairLeitura(
      LeituraOcr('FRUTA FRESCA\nDATA DE EMISSÃO 01/01/2000\nLJ 000\nR\$ 12,80'),
    );
    expect(resultado.produto, 'FRUTA FRESCA');
    expect(resultado.total, 12.80);
  });

  test('legume preserva o total e pede revisão da leitura corrompida', () {
    const texto = 'TOTANL\n/\$/2\n7.42';
    const linhas = [
      LinhaOcr('TOTANL', limites: Rect.fromLTRB(794, 44, 834, 60)),
      LinhaOcr(r'/$/2', limites: Rect.fromLTRB(854, 12, 912, 36)),
      LinhaOcr('7.42', limites: Rect.fromLTRB(820, 54, 920, 114)),
    ];

    for (final leitura in [
      LeituraOcr(texto),
      LeituraOcr(texto, linhas: linhas),
    ]) {
      final resultado = EtiquetaParser.extrairLeitura(leitura);

      expect(resultado.produto, isEmpty);
      expect(resultado.moeda, isNull);
      expect(resultado.total, 7.42);
      expect(resultado.peso, isNull);
      expect(resultado.precoKg, isNull);
      expect(resultado.requerRevisao, isTrue);
    }
  });

  test('moeda incerta pede revisão mesmo com nome reconhecido', () {
    final resultado = EtiquetaParser.extrair('LEGUME\n/\$/2\n7.42');

    expect(resultado.produto, 'LEGUME');
    expect(resultado.moeda, isNull);
    expect(resultado.total, 7.42);
    expect(resultado.requerRevisao, isTrue);
  });

  test('símbolo de dólar junto ao preço mantém a moeda reconhecida', () {
    final resultado = EtiquetaParser.extrair('LEGUME\n\$ 7.42');

    expect(resultado.produto, 'LEGUME');
    expect(resultado.moeda, 'USD');
    expect(resultado.total, 7.42);
    expect(resultado.requerRevisao, isFalse);
  });

  test('carvão com rodapé corrompido mantém preço incerto em revisão', () {
    const linhas = [
      LinhaOcr(
        r'CHRVAD EXENPLA KG',
        limites: Rect.fromLTRB(288, 0, 752, 54),
        elementos: [
          ElementoOcr(r'CHRVAD', Rect.fromLTRB(288, 8, 434, 54)),
          ElementoOcr(r'EXENPLA', Rect.fromLTRB(466, 2, 646, 48)),
          ElementoOcr(r'KG', Rect.fromLTRB(676, 0, 752, 40)),
        ],
      ),
      LinhaOcr(
        r'at28.99',
        limites: Rect.fromLTRB(302, 44, 1044, 184),
        elementos: [ElementoOcr(r'at28.99', Rect.fromLTRB(302, 44, 1044, 184))],
      ),
      LinhaOcr(
        r'12345xx123',
        limites: Rect.fromLTRB(338, 146, 490, 174),
        elementos: [
          ElementoOcr(r'12345xx123', Rect.fromLTRB(338, 146, 490, 174)),
        ],
      ),
      LinhaOcr(
        r'Precxquivxlent',
        limites: Rect.fromLTRB(326, 188, 528, 212),
        elementos: [
          ElementoOcr(r'Precxquivxlent', Rect.fromLTRB(326, 188, 528, 212)),
        ],
      ),
      LinhaOcr(
        r'pOr Tka 99/99/2001',
        limites: Rect.fromLTRB(706, 170, 994, 202),
        elementos: [
          ElementoOcr(r'pOr', Rect.fromLTRB(706, 188, 742, 204)),
          ElementoOcr(r'Tka', Rect.fromLTRB(752, 188, 786, 204)),
          ElementoOcr(r'99/99/2001', Rect.fromLTRB(830, 170, 994, 200)),
        ],
      ),
      LinhaOcr(
        r'CARVA0 EXEMPLO 4KG',
        limites: Rect.fromLTRB(344, 248, 752, 284),
        elementos: [
          ElementoOcr(r'CARVA0', Rect.fromLTRB(344, 252, 474, 284)),
          ElementoOcr(r'EXEMPLO', Rect.fromLTRB(498, 250, 658, 282)),
          ElementoOcr(r'4KG', Rect.fromLTRB(686, 248, 752, 280)),
        ],
      ),
      LinhaOcr(
        r'5.888',
        limites: Rect.fromLTRB(688, 286, 1016, 362),
        elementos: [ElementoOcr(r'5.888', Rect.fromLTRB(688, 286, 1016, 362))],
      ),
      LinhaOcr(
        r'zz000',
        limites: Rect.fromLTRB(822, 364, 932, 384),
        elementos: [ElementoOcr(r'zz000', Rect.fromLTRB(822, 364, 932, 384))],
      ),
    ];
    final origem = LeituraOcr(
      linhas.map((l) => l.texto).join('\n'),
      linhas: linhas,
    );
    final resultado = EtiquetaParser.extrairLeitura(origem);
    expect(resultado.produto, 'CARVÃO EXEMPLO 4KG');
    expect(resultado.total, isNull);
    expect(resultado.requerRevisao, isTrue);
  });

  test('duas etiquetas do carvão no Android preservam preço e OCR bruto', () {
    const linhas = [
      LinhaOcr(
        r'CHRVAD 3XEMPLO KG',
        limites: Rect.fromLTRB(256, -4, 728, 60),
        elementos: [
          ElementoOcr(r'CHRVAD', Rect.fromLTRB(256, 10, 408, 58)),
          ElementoOcr(r'3XEMPLO', Rect.fromLTRB(438, 0, 620, 48)),
          ElementoOcr(r'KG', Rect.fromLTRB(652, -2, 728, 40)),
        ],
      ),
      LinhaOcr(
        r'lit 28,99',
        limites: Rect.fromLTRB(296, 30, 1026, 184),
        elementos: [
          ElementoOcr(r'lit', Rect.fromLTRB(296, 56, 436, 184)),
          ElementoOcr(r'28,99', Rect.fromLTRB(546, 30, 1026, 172)),
        ],
      ),
      LinhaOcr(
        r'R$6',
        limites: Rect.fromLTRB(558, 186, 618, 200),
        elementos: [ElementoOcr(r'R$6', Rect.fromLTRB(558, 186, 618, 200))],
      ),
      LinhaOcr(
        r'CARVA0 EXEMPLO 4KG',
        limites: Rect.fromLTRB(318, 238, 730, 284),
        elementos: [
          ElementoOcr(r'CARVA0', Rect.fromLTRB(318, 248, 448, 284)),
          ElementoOcr(r'EXEMPLO', Rect.fromLTRB(474, 240, 636, 278)),
          ElementoOcr(r'4KG', Rect.fromLTRB(664, 236, 730, 270)),
        ],
      ),
      LinhaOcr(
        r'28',
        limites: Rect.fromLTRB(546, 282, 712, 354),
        elementos: [ElementoOcr(r'28', Rect.fromLTRB(546, 282, 712, 354))],
      ),
      LinhaOcr(
        r'99/99/2000',
        limites: Rect.fromLTRB(806, 156, 970, 188),
        elementos: [
          ElementoOcr(r'99/99/2000', Rect.fromLTRB(806, 156, 970, 188)),
        ],
      ),
      LinhaOcr(
        r'.99',
        limites: Rect.fromLTRB(760, 272, 992, 360),
        elementos: [ElementoOcr(r'.99', Rect.fromLTRB(760, 272, 992, 360))],
      ),
      LinhaOcr(
        r'xx/0x00',
        limites: Rect.fromLTRB(802, 344, 936, 368),
        elementos: [ElementoOcr(r'xx/0x00', Rect.fromLTRB(802, 344, 936, 368))],
      ),
    ];
    for (final ordem in [linhas, linhas.reversed.toList()]) {
      final origem = LeituraOcr(
        ordem.map((l) => l.texto).join('\n'),
        linhas: ordem,
      );
      final resultado = EtiquetaParser.extrairLeitura(origem);
      expect(resultado.produto, 'CARVÃO EXEMPLO 4KG');
      expect(resultado.total, 28.99);
      expect(resultado.precoKg, isNull);
      expect(resultado.requerRevisao, isTrue);
      expect(origem.texto, contains('CARVA0 EXEMPLO 4KG'));
    }
  });
  for (final nome in [
    'MODELO X100 4KG',
    'CERVEJA 0 ZERO 350ML',
    'CAFÉ A0 500G',
    'CARVA01 4KG',
    'CARVA0-XL 4KG',
  ]) {
    test('preserva identificação $nome', () {
      expect(EtiquetaParser.extrair('$nome\n28,99').produto, nome);
    });
  }
  test('mantém duas linhas legítimas do nome', () {
    expect(
      EtiquetaParser.extrair('CARVÃO VEGETAL\nEXEMPLO 4KG\n28,99').produto,
      'CARVÃO VEGETAL EXEMPLO 4KG',
    );
  });

  test('texto parecido com atacado sozinho não cria oferta', () {
    final dados = EtiquetaParser.extrair('ATAGADD RS\n11,80');
    expect(dados.opcoesPreco.where((o) => o.descricao == 'ATACADO'), isEmpty);
  });

  test('recorte superior truncado e atacado deformado no Android', () async {
    const dados = [
      ('BAIAIA ALHA MODELLX 4UU0 IKAD', Rect.fromLTRB(382, -6, 898, 42)),
      ('BATATA PALHA MODELOX 40Cg TRAD', Rect.fromLTRB(396, 34, 772, 70)),
      ('ATAGADD RS', Rect.fromLTRB(428, 76, 560, 98)),
      ('11.80', Rect.fromLTRB(444, 104, 570, 154)),
      ('03', Rect.fromLTRB(492, 194, 528, 224)),
      ('0000', Rect.fromLTRB(496, 290, 540, 306)),
      ('PASSAI CRED RS', Rect.fromLTRB(610, 80, 784, 104)),
      ('11,80', Rect.fromLTRB(650, 112, 772, 160)),
      ('A UNIDADE', Rect.fromLTRB(642, 198, 770, 220)),
      ('VAREJO AS', Rect.fromLTRB(844, 86, 958, 106)),
      ('14,65', Rect.fromLTRB(848, 116, 972, 160)),
      ('AUNIDADE', Rect.fromLTRB(834, 198, 960, 224)),
    ];
    final origem = LeituraOcr(
      dados.map((d) => d.$1).join('\n'),
      linhas: [for (final d in dados) LinhaOcr(d.$1, limites: d.$2)],
    );
    final inicial = EtiquetaParser.extrairLeitura(origem);
    expect(inicial.produto, dados[1].$1);
    expect(inicial.requerRevisao, isTrue);
    _conferirTabela(inicial, null);
    expect(inicial.opcoesPreco.first.minimoSugerido, isNull);
    final revisto = await EtiquetaParser.extrairComReleitura(
      origem,
      reler: (area) async {
        expect(area.contains(dados[4].$2.center), isTrue);
        return const LeituraOcr('A PARTIR DE 03 UNIDADES');
      },
    );
    _conferirTabela(revisto, 3);
    expect(origem.texto, contains('ATAGADD RS'));
    expect(revisto.produto, dados[1].$1);
  });

  test('sugere só o título vizinho sem a letra duplicada', () {
    final origem = _tabela([], primeiroNome: _nomeRepetido);
    final dados = EtiquetaParser.extrairLeitura(origem);
    expect(dados.produto, _nome);
    expect(dados.requerRevisao, isTrue);
    expect(origem.texto, contains(_nomeRepetido));
    expect(origem.linhas.take(2).map((l) => l.texto), [_nomeRepetido, _nome]);
  });

  for (final variante in [
    'BATATA PALHA AMARITA 400g TRAD',
    'BATATA PALHA MODELOX 400g SALSA',
    'BATATA PALHA MODELOX 400g TRADD',
    'BATATA PALHA MODELOX 400g TRAD 2',
    'BATATA PALHA MODELOX 200g TRAD',
    'BATATA PALHA MODELOX 400ml TRAD',
  ]) {
    test('mantém títulos distintos para revisão: $variante', () {
      final dados = EtiquetaParser.extrairLeitura(
        _tabela([], primeiroNome: variante, minimoCompleto: true),
      );
      expect([variante, _nome], contains(dados.produto));
      expect(dados.requerRevisao, isTrue);
    });
  }

  test('sem vizinhança espacial não corrige a grafia', () {
    final dados = EtiquetaParser.extrair(
      '$_nomeRepetido\n$_nome\nATACADO 11,80\nA PARTIR DE 03 UNIDADES',
    );
    expect(dados.produto, _nomeRepetido);
    expect(dados.requerRevisao, isTrue);
  });

  for (final inverter in [false, true]) {
    test('busca a coluna do atacado com ordem invertida: $inverter', () async {
      final x = inverter ? 268.0 : 28.0;
      final origem = _tabela(
        [
          _linha('03', x + 34, 130, 24),
          _linha('A PARTIR DE 12 UNIDADES', 143, 112, 102),
        ],
        inverter: inverter,
        primeiroNome: _nomeRepetido,
      );
      var chamadas = 0;
      final resultado = await EtiquetaParser.extrairComReleitura(
        origem,
        reler: (r) async {
          chamadas++;
          expect(r.contains(Offset(x + 45, 138)), isTrue);
          expect(r.contains(const Offset(188, 128)), isFalse);
          return _leitura([
            _linha('UNIDADES', 21, 73, 90),
            _linha('03', 49, 46, 22),
            _linha('A PARTIR DE', 18, 18, 94),
            _linha('88,88', 21, 99, 54),
          ]);
        },
      );
      expect(chamadas, 1);
      expect(resultado.produto, _nome);
      _conferirTabela(resultado, 3);
      expect(resultado.requerRevisao, isTrue);
      expect(origem.texto, contains('A PARTIR DE 12 UNIDADES'));
    });

    test(
      'associa a condição à linha do atacado invertida: $inverter',
      () async {
        final y = inverter ? 201.0 : 75.0;
        final origem = _leitura(
          [
            _linha(_nome, 10, 3, 280),
            _linha('ATACADO', 32, y, 71),
            _linha('11,80', 112, y, 61),
            _linha('PASSAI CRED', 32, 138, 71),
            _linha('11,80', 112, 138, 61),
            _linha('VAREJO', 32, inverter ? 75 : 201, 71),
            _linha('14,65', 112, inverter ? 75 : 201, 61),
            _linha('A PARTIR DE', 229, y, 75),
            _linha('03', 203, y, 20),
            _linha('UNIDADES', 125, y + 18, 70),
            _linha('A PARTIR DE 08 UNIDADES', 191, 138, 115),
          ].reversed.toList(),
        );
        final resultado = EtiquetaParser.extrairLeitura(origem);
        _conferirTabela(resultado, 3);
      },
    );
  }

  test(
    'falha da segunda leitura preserva dados e mantém atacado bloqueado',
    () async {
      var chamadas = 0;
      final resultado = await EtiquetaParser.extrairComReleitura(
        _tabela([_linha('03', 61, 130, 24)]),
        reler: (_) async {
          chamadas++;
          throw StateError('falha simulada');
        },
      );
      expect(chamadas, 1);
      expect(resultado.produto, _nome);
      _conferirTabela(resultado, null);
      expect(resultado.opcoesPreco.first.minimoSugerido, isNull);
      expect(resultado.requerRevisao, isTrue);
    },
  );

  test('divergência da releitura só sugere o mínimo para confirmar', () async {
    final resultado = await EtiquetaParser.extrairComReleitura(
      _tabela([_linha('03', 61, 130, 24)]),
      reler: (_) async => const LeituraOcr('A PARTIR DE 04 UNIDADES'),
    );
    _conferirTabela(resultado, null);
    expect(resultado.opcoesPreco.first.minimoSugerido, 4);
    expect(resultado.requerRevisao, isTrue);
  });

  test('releitura sem a condição completa não libera desconto', () async {
    for (final texto in [
      '03',
      'A PARTIR DE 03',
      'CX03 AM03',
      'VALIDADE A PARTIR DE 03 UNIDADES',
    ]) {
      final resultado = await EtiquetaParser.extrairComReleitura(
        _tabela([_linha('03', 61, 130, 24)]),
        reler: (_) async => LeituraOcr(texto),
      );
      _conferirTabela(resultado, null);
      expect(resultado.opcoesPreco.first.minimoSugerido, isNull);
    }
  });

  test('ignora números de outras modalidades, caixas e rodapé', () async {
    var chamadas = 0;
    final resultado = await EtiquetaParser.extrairComReleitura(
      _tabela([
        _linha('03', 188, 122, 20),
        _linha('CX15 AM3', 31, 140, 55),
        _linha('VALIDADE A PARTIR DE 03 UNIDADES', 25, 180, 190),
        _linha('03', 65, 201, 20),
      ]),
      reler: (_) async {
        chamadas++;
        return null;
      },
    );
    expect(chamadas, 0);
    _conferirTabela(resultado, null);
    expect(resultado.opcoesPreco.first.minimoSugerido, isNull);
  });

  test('condição completa na região dispensa a segunda leitura', () async {
    var chamadas = 0;
    final resultado = await EtiquetaParser.extrairComReleitura(
      _tabela([], minimoCompleto: true),
      reler: (_) async {
        chamadas++;
        return null;
      },
    );
    expect(chamadas, 0);
    _conferirTabela(resultado, 3);
  });

  test('condição distante e larga só do cartão não vale para atacado', () {
    final dados = EtiquetaParser.extrairLeitura(
      _tabela([_linha('A PARTIR DE 05 UNIDADES', 132, 145, 132)]),
    );
    _conferirTabela(dados, null);
  });

  test(
    'recorte respeita EXIF, amplia, preserva a origem e limpa em falha',
    () async {
      final pasta = await Directory.systemTemp.createTemp('smartcompre_teste_');
      addTearDown(() => pasta.delete(recursive: true));
      final fonte = File('${pasta.path}/original.jpg');
      final imagem = img.Image(width: 32, height: 52);
      imagem.exif.imageIfd.orientation = 6;
      for (final p in imagem) {
        final cor = p.y < 26 ? 80 : 160;
        p.setRgb(cor, cor, cor);
      }
      final original = img.encodeJpg(imagem, quality: 100);
      await fonte.writeAsBytes(original);

      String? temporario;
      await expectLater(
        OCRService.relerRecorte(
          fonte.path,
          const Rect.fromLTWH(18, 4, 42, 16),
          reconhecer: (caminho) async {
            temporario = caminho;
            final recorte = img.decodeJpg(await File(caminho).readAsBytes())!;
            expect((recorte.width, recorte.height), (68, 32));
            expect(
              recorte.getPixel(6, 10).r - recorte.getPixel(60, 10).r,
              greaterThan(80),
            );
            throw StateError('falha simulada do ML Kit');
          },
        ),
        throwsStateError,
      );
      expect(temporario, isNotNull);
      expect(await File(temporario!).parent.exists(), isFalse);
      expect(await fonte.readAsBytes(), orderedEquals(original));
    },
  );
}

LinhaOcr _linha(String texto, double x, double y, double largura) =>
    LinhaOcr(texto, limites: Rect.fromLTWH(x, y, largura, 16));

LeituraOcr _leitura(List<LinhaOcr> linhas) =>
    LeituraOcr(linhas.map((l) => l.texto).join('\n'), linhas: linhas);

LeituraOcr _tabela(
  List<LinhaOcr> extras, {
  bool inverter = false,
  bool minimoCompleto = false,
  String primeiroNome = _nome,
}) {
  final atacado = inverter ? 268.0 : 28.0;
  final varejo = inverter ? 28.0 : 268.0;
  return _leitura([
    _linha(primeiroNome, 22, 3, 280),
    _linha(_nome, 23, 23, 277),
    _linha('ATACADO R\$ 11,80', atacado, 70, 102),
    _linha('PASSAI CRED R\$ 11,80', 143, 70, 112),
    _linha('VAREJO R\$ 14,65', varejo, 70, 102),
    if (minimoCompleto) _linha('A PARTIR DE 03 UNIDADES', atacado, 110, 101),
    ...extras,
  ]);
}

void _conferirTabela(EtiquetaProduto etiqueta, int? minimo) {
  expect(etiqueta.opcoesPreco.map((o) => o.descricao), [
    'ATACADO',
    'PASSAI CRED',
    'VAREJO',
  ]);
  expect(etiqueta.opcoesPreco.map((o) => o.valor), [11.80, 11.80, 14.65]);
  expect(etiqueta.opcoesPreco[1].exigeCartao, isTrue);
  final atacado = etiqueta.opcoesPreco.first;
  expect(atacado.quantidadeMinima, minimo);
  expect(atacado.disponivelPara(minimo == null ? 100 : minimo - 1), isFalse);
  if (minimo != null) expect(atacado.disponivelPara(minimo), isTrue);
}
