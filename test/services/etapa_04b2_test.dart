import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/leitura_ocr.dart';
import 'package:smartcompre/services/etiqueta_parser.dart';
import 'package:smartcompre/services/ocr_service.dart';

const _nome = 'BATATA PALHA AMAVITA 400g TRAD';
const _nomeRepetido = 'BATATA PALHA AMMAVITA 400g TRAD';

void main() {
  test('melancia: emissão e loja não identificam o produto', () {
    const linhas = [
      LinhaOcr('RS', limites: Rect.fromLTRB(122, 88, 159, 118)),
      LinhaOcr('Preco por. lun', limites: Rect.fromLTRB(118, 132, 208, 148)),
      LinhaOcr('Alacado 16,90', limites: Rect.fromLTRB(117, 144, 206, 159)),
      LinhaOcr('Varejo 16,90', limites: Rect.fromLTRB(116, 160, 205, 178)),
      LinhaOcr('16,90', limites: Rect.fromLTRB(217, 42, 379, 121)),
      LinhaOcr('7897077500013', limites: Rect.fromLTRB(289, 165, 364, 175)),
      LinhaOcr('LJ 174', limites: Rect.fromLTRB(489, 166, 520, 174)),
      LinhaOcr(
        'A DATA DE EMISSAO 14-DEC',
        limites: Rect.fromLTRB(557, -2, 574, 163),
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
      expect(resultado.opcoesPreco.map((opcao) => opcao.valor), [16.90, 16.90]);
    }
  });

  test('preserva o nome impresso próximo da data e da loja', () {
    final resultado = EtiquetaParser.extrairLeitura(
      LeituraOcr(
        'MELANCIA BABY\nDATA DE EMISSÃO 14/12/2026\nLJ 174\nR\$ 16,90',
      ),
    );
    expect(resultado.produto, 'MELANCIA BABY');
    expect(resultado.total, 16.90);
  });

  test('pimenta preserva o total e pede revisão da leitura corrompida', () {
    const texto = 'TOTANL\n/\$/2\n6.32';
    const linhas = [
      LinhaOcr('TOTANL', limites: Rect.fromLTRB(397, 22, 417, 30)),
      LinhaOcr(r'/$/2', limites: Rect.fromLTRB(427, 6, 456, 18)),
      LinhaOcr('6.32', limites: Rect.fromLTRB(410, 27, 460, 57)),
    ];

    for (final leitura in [
      LeituraOcr(texto),
      LeituraOcr(texto, linhas: linhas),
    ]) {
      final resultado = EtiquetaParser.extrairLeitura(leitura);

      expect(resultado.produto, isEmpty);
      expect(resultado.moeda, isNull);
      expect(resultado.total, 6.32);
      expect(resultado.peso, isNull);
      expect(resultado.precoKg, isNull);
      expect(resultado.requerRevisao, isTrue);
    }
  });

  test('moeda incerta pede revisão mesmo com nome reconhecido', () {
    final resultado = EtiquetaParser.extrair('PIMENTA\n/\$/2\n6.32');

    expect(resultado.produto, 'PIMENTA');
    expect(resultado.moeda, isNull);
    expect(resultado.total, 6.32);
    expect(resultado.requerRevisao, isTrue);
  });

  test('símbolo de dólar junto ao preço mantém a moeda reconhecida', () {
    final resultado = EtiquetaParser.extrair('PIMENTA\n\$ 6.32');

    expect(resultado.produto, 'PIMENTA');
    expect(resultado.moeda, 'USD');
    expect(resultado.total, 6.32);
    expect(resultado.requerRevisao, isFalse);
  });

  test('carvão com rodapé corrompido mantém preço incerto em revisão', () {
    const linhas = [
      LinhaOcr(
        r'CHRVAD GAXIFBA KG',
        limites: Rect.fromLTRB(144, 0, 376, 27),
        elementos: [
          ElementoOcr(r'CHRVAD', Rect.fromLTRB(144, 4, 217, 27)),
          ElementoOcr(r'GAXIFBA', Rect.fromLTRB(233, 1, 323, 24)),
          ElementoOcr(r'KG', Rect.fromLTRB(338, 0, 376, 20)),
        ],
      ),
      LinhaOcr(
        r'at26.99',
        limites: Rect.fromLTRB(151, 22, 522, 92),
        elementos: [ElementoOcr(r'at26.99', Rect.fromLTRB(151, 22, 522, 92))],
      ),
      LinhaOcr(
        r'24929oe004',
        limites: Rect.fromLTRB(169, 73, 245, 87),
        elementos: [
          ElementoOcr(r'24929oe004', Rect.fromLTRB(169, 73, 245, 87)),
        ],
      ),
      LinhaOcr(
        r'Erecoguiuserte',
        limites: Rect.fromLTRB(163, 94, 264, 106),
        elementos: [
          ElementoOcr(r'Erecoguiuserte', Rect.fromLTRB(163, 94, 264, 106)),
        ],
      ),
      LinhaOcr(
        r'pOr Tka 31/28/2226',
        limites: Rect.fromLTRB(353, 85, 497, 101),
        elementos: [
          ElementoOcr(r'pOr', Rect.fromLTRB(353, 94, 371, 102)),
          ElementoOcr(r'Tka', Rect.fromLTRB(376, 94, 393, 102)),
          ElementoOcr(r'31/28/2226', Rect.fromLTRB(415, 85, 497, 100)),
        ],
      ),
      LinhaOcr(
        r'CARVA0 CAXIMBA 4KG',
        limites: Rect.fromLTRB(172, 124, 376, 142),
        elementos: [
          ElementoOcr(r'CARVA0', Rect.fromLTRB(172, 126, 237, 142)),
          ElementoOcr(r'CAXIMBA', Rect.fromLTRB(249, 125, 329, 141)),
          ElementoOcr(r'4KG', Rect.fromLTRB(343, 124, 376, 140)),
        ],
      ),
      LinhaOcr(
        r'6.999',
        limites: Rect.fromLTRB(344, 143, 508, 181),
        elementos: [ElementoOcr(r'6.999', Rect.fromLTRB(344, 143, 508, 181))],
      ),
      LinhaOcr(
        r'ae822',
        limites: Rect.fromLTRB(411, 182, 466, 192),
        elementos: [ElementoOcr(r'ae822', Rect.fromLTRB(411, 182, 466, 192))],
      ),
    ];
    final origem = LeituraOcr(
      linhas.map((l) => l.texto).join('\n'),
      linhas: linhas,
    );
    final resultado = EtiquetaParser.extrairLeitura(origem);
    expect(resultado.produto, 'CARVÃO CAXIMBA 4KG');
    expect(resultado.total, isNull);
    expect(resultado.requerRevisao, isTrue);
  });

  test('duas etiquetas do carvão no Xiaomi preservam preço e OCR bruto', () {
    const linhas = [
      LinhaOcr(
        r'CHRVAD 3AXIMBA KG',
        limites: Rect.fromLTRB(128, -2, 364, 30),
        elementos: [
          ElementoOcr(r'CHRVAD', Rect.fromLTRB(128, 5, 204, 29)),
          ElementoOcr(r'3AXIMBA', Rect.fromLTRB(219, 0, 310, 24)),
          ElementoOcr(r'KG', Rect.fromLTRB(326, -1, 364, 20)),
        ],
      ),
      LinhaOcr(
        r'lit 26,99',
        limites: Rect.fromLTRB(148, 15, 513, 92),
        elementos: [
          ElementoOcr(r'lit', Rect.fromLTRB(148, 28, 218, 92)),
          ElementoOcr(r'26,99', Rect.fromLTRB(273, 15, 513, 86)),
        ],
      ),
      LinhaOcr(
        r'R$6',
        limites: Rect.fromLTRB(279, 93, 309, 100),
        elementos: [ElementoOcr(r'R$6', Rect.fromLTRB(279, 93, 309, 100))],
      ),
      LinhaOcr(
        r'CARVA0 CAXIMBA 4KG',
        limites: Rect.fromLTRB(159, 119, 365, 142),
        elementos: [
          ElementoOcr(r'CARVA0', Rect.fromLTRB(159, 124, 224, 142)),
          ElementoOcr(r'CAXIMBA', Rect.fromLTRB(237, 120, 318, 139)),
          ElementoOcr(r'4KG', Rect.fromLTRB(332, 118, 365, 135)),
        ],
      ),
      LinhaOcr(
        r'26',
        limites: Rect.fromLTRB(273, 141, 356, 177),
        elementos: [ElementoOcr(r'26', Rect.fromLTRB(273, 141, 356, 177))],
      ),
      LinhaOcr(
        r'31/28/2026',
        limites: Rect.fromLTRB(403, 78, 485, 94),
        elementos: [
          ElementoOcr(r'31/28/2026', Rect.fromLTRB(403, 78, 485, 94)),
        ],
      ),
      LinhaOcr(
        r'.99',
        limites: Rect.fromLTRB(380, 136, 496, 180),
        elementos: [ElementoOcr(r'.99', Rect.fromLTRB(380, 136, 496, 180))],
      ),
      LinhaOcr(
        r'ae/2a26',
        limites: Rect.fromLTRB(401, 172, 468, 184),
        elementos: [ElementoOcr(r'ae/2a26', Rect.fromLTRB(401, 172, 468, 184))],
      ),
    ];
    for (final ordem in [linhas, linhas.reversed.toList()]) {
      final origem = LeituraOcr(
        ordem.map((l) => l.texto).join('\n'),
        linhas: ordem,
      );
      final resultado = EtiquetaParser.extrairLeitura(origem);
      expect(resultado.produto, 'CARVÃO CAXIMBA 4KG');
      expect(resultado.total, 26.99);
      expect(resultado.precoKg, isNull);
      expect(resultado.requerRevisao, isTrue);
      expect(origem.texto, contains('CARVA0 CAXIMBA 4KG'));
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
      expect(EtiquetaParser.extrair('$nome\n26,99').produto, nome);
    });
  }
  test('mantém duas linhas legítimas do nome', () {
    expect(
      EtiquetaParser.extrair('CARVÃO VEGETAL\nCAXIMBA 4KG\n26,99').produto,
      'CARVÃO VEGETAL CAXIMBA 4KG',
    );
  });

  test('texto parecido com atacado sozinho não cria oferta', () {
    final dados = EtiquetaParser.extrair('ATAGADD RS\n13,90');
    expect(dados.opcoesPreco.where((o) => o.descricao == 'ATACADO'), isEmpty);
  });

  test('recorte superior truncado e atacado deformado no Xiaomi', () async {
    const dados = [
      ('BAIAIA ALHA AMAVIIA 4UU0 IKAD', Rect.fromLTRB(191, -3, 449, 21)),
      ('BATATA PALHA AMAVITA 40Cg TRAD', Rect.fromLTRB(198, 17, 386, 35)),
      ('ATAGADD RS', Rect.fromLTRB(214, 38, 280, 49)),
      ('13.90', Rect.fromLTRB(222, 52, 285, 77)),
      ('03', Rect.fromLTRB(246, 97, 264, 112)),
      ('4170', Rect.fromLTRB(248, 145, 270, 153)),
      ('PASSAI CRED RS', Rect.fromLTRB(305, 40, 392, 52)),
      ('13,90', Rect.fromLTRB(325, 56, 386, 80)),
      ('A UNIDADE', Rect.fromLTRB(321, 99, 385, 110)),
      ('VAREJO AS', Rect.fromLTRB(422, 43, 479, 53)),
      ('15,45', Rect.fromLTRB(424, 58, 486, 80)),
      ('AUNIDADE', Rect.fromLTRB(417, 99, 480, 112)),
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
    'BATATA PALHA AMAVITA 400g SALSA',
    'BATATA PALHA AMAVITA 400g TRADD',
    'BATATA PALHA AMAVITA 400g TRAD 2',
    'BATATA PALHA AMAVITA 200g TRAD',
    'BATATA PALHA AMAVITA 400ml TRAD',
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
      '$_nomeRepetido\n$_nome\nATACADO 13,90\nA PARTIR DE 03 UNIDADES',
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
            _linha('13,90', 112, y, 61),
            _linha('PASSAI CRED', 32, 138, 71),
            _linha('13,90', 112, 138, 61),
            _linha('VAREJO', 32, inverter ? 75 : 201, 71),
            _linha('15,45', 112, inverter ? 75 : 201, 61),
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
    _linha('ATACADO R\$ 13,90', atacado, 70, 102),
    _linha('PASSAI CRED R\$ 13,90', 143, 70, 112),
    _linha('VAREJO R\$ 15,45', varejo, 70, 102),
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
  expect(etiqueta.opcoesPreco.map((o) => o.valor), [13.90, 13.90, 15.45]);
  expect(etiqueta.opcoesPreco[1].exigeCartao, isTrue);
  final atacado = etiqueta.opcoesPreco.first;
  expect(atacado.quantidadeMinima, minimo);
  expect(atacado.disponivelPara(minimo == null ? 100 : minimo - 1), isFalse);
  if (minimo != null) expect(atacado.disponivelPara(minimo), isTrue);
}
