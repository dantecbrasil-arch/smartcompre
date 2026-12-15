import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/leitura_ocr.dart';
import 'package:smartcompre/services/etiqueta_parser.dart';

void main() {
  group('transcrições das nove etiquetas', () {
    test('pepino a granel mantém o preço por kg e o peso em branco', () {
      final etiqueta = EtiquetaParser.extrair('Oferta Pepino COMUM\n4,98\nKG');
      expect(etiqueta.produto, 'Pepino COMUM');
      expect(etiqueta.precoKg, 4.98);
      expect(etiqueta.peso, isNull);
      expect(etiqueta.total, isNull);
    });

    for (final (nome, preco, texto) in [
      (
        'CARVAO CAXIMBA 4KG',
        26.99,
        'OFERTA\nCARVAO CAXIMBA 4KG\nR\$ 26 , 99\n6,75/kg',
      ),
      (
        'BISC RECH NEGRESCO MORANGO 90G',
        2.79,
        'BISC RECH NEGRESCO MORANGO 90G\n2,79\nPreço por kg 31,00',
      ),
      (
        'CREME AVELA NUTELLA 350G',
        36.99,
        'CREME AVELA NUTELLA 350G\n105,69/kg\n36,99\nVALIDADE 13/12/2026',
      ),
      (
        'CHANTILLY AMELIA CHANT 200ML',
        6.89,
        'OFERTA CHANTILLY AMELIA CHANT 200ML\n10,00%\n6,89\n34,45/L\n7890123456789',
      ),
    ]) {
      test(nome, () {
        final etiqueta = EtiquetaParser.extrair(texto);
        expect(etiqueta.produto, nome);
        expect(etiqueta.total, preco);
        expect(etiqueta.precoKg, isNull);
        expect(etiqueta.peso, isNull);
        expect(etiqueta.opcoesPreco, isEmpty);
        expect(etiqueta.requerRevisao, isFalse);
      });
    }

    test('pimenta de balança separa tara, peso líquido, preço e total', () {
      final etiqueta = EtiquetaParser.extrair(
        'LEG PIMENTA DEDO DE MOCA TARA 0,010 PESO 0,316kg R\$/kg 19,99 TOTAL 6,32',
      );
      expect(etiqueta.produto, 'LEG PIMENTA DEDO DE MOCA');
      expect(etiqueta.peso, 0.316);
      expect(etiqueta.precoKg, 19.99);
      expect(etiqueta.total, 6.32);
      expect(etiqueta.requerRevisao, isFalse);
    });

    test('San Tomé lê cabeçalhos agrupados seguidos dos valores alinhados', () {
      _conferirOpcoes(
        EtiquetaParser.extrair(
          'OFERTA VINHO NAC SAN TOME 1L BORDO SUAVE\n'
          'ATACADO      PASSAI CRED    VAREJO\n'
          'A PARTIR DE 02 UNIDADES\n'
          '21,90        21,90          23,90\n'
          'CX12 262,80 AM2 43,80\nPreço por 1L Atacado 21,90 Varejo 23,90',
        ),
        nome: 'VINHO NAC SAN TOME 1L BORDO SUAVE',
        atacado: 21.90,
        varejo: 23.90,
        minimo: 2,
      );
    });

    test('Quinta Morgado lê cabeçalhos e valores em linhas separadas', () {
      _conferirOpcoes(
        EtiquetaParser.extrair(
          'VINHO NAC QUINTA MORGADO 750ml TTO SV\n'
          'ATACADO\nA PARTIR DE 02 UNIDADES\n16,90\nPASSAI CRED 16,90\n'
          'VAREJO\n18,90\nCX12\n202,80\nAM2\n33,80\n'
          'Preço por 1L\nAtacado\n22,53\nVarejo\n25,20',
        ),
        nome: 'VINHO NAC QUINTA MORGADO 750ml TTO SV',
        atacado: 16.90,
        varejo: 18.90,
        minimo: 2,
      );
    });

    test('batata lê condição de 3 e descarta valores por 100 g', () {
      _conferirOpcoes(
        EtiquetaParser.extrair(
          'BATATA PALHA AMAVITA 400g TRAD\n'
          'VAREJO 15,45 PASSAI CRED 13,90 ATACADO 13,90\n'
          'A PARTIR DE 03 UNIDADES\nCX15 AM3\n208,50 41,70\n'
          'Preço por 100g Atacado 3475,00 Varejo 3862,50',
        ),
        nome: 'BATATA PALHA AMAVITA 400g TRAD',
        atacado: 13.90,
        varejo: 15.45,
        minimo: 3,
      );
    });
  });

  group('associação espacial', () {
    for (final lado in ['abaixo', 'acima', 'direita', 'esquerda']) {
      for (final inverter in [false, true]) {
        test('preços $lado, posições invertidas: $inverter, OCR permutado', () {
          const nome = 'Vinho Quinta Morgado 750ml TTO SV';
          final linhas = [_linha(nome, 30, 5, largura: 270)];
          var titulos = [
            ('ATACADO', '16,90'),
            ('PASSAI CRED', '16,90'),
            ('VAREJO', '18,90'),
          ];
          if (inverter) titulos = titulos.reversed.toList();
          for (final (i, (titulo, valor)) in titulos.indexed) {
            final x = (20 + i * 115).toDouble();
            final y = (65 + i * 55).toDouble();
            switch (lado) {
              case 'abaixo':
                linhas.addAll([
                  _linha(titulo, x, 65),
                  _linha(valor, x + 10, 104),
                ]);
              case 'acima':
                linhas.addAll([
                  _linha(valor, x + 10, 55),
                  _linha(titulo, x, 94),
                ]);
              case 'direita':
                linhas.addAll([_linha(titulo, 20, y), _linha(valor, 145, y)]);
              case 'esquerda':
                linhas.addAll([_linha(valor, 20, y), _linha(titulo, 145, y)]);
            }
          }
          linhas.addAll([
            _linha('A PARTIR DE 02 UNIDADES', 20, 237, largura: 215),
            _linha('CX12 202,80', 22, 267),
            _linha('AM2 33,80', 135, 267),
            _linha(
              'Preço por 1L Atacado 22,53 Varejo 25,20',
              20,
              305,
              largura: 290,
            ),
            _linha('CONSULTE A VALIDADE E AS CONDIÇÕES', 20, 330, largura: 360),
          ]);
          for (var semente = 0; semente < 4; semente++) {
            linhas.shuffle(Random(semente));
            _conferirOpcoes(
              EtiquetaParser.extrairLeitura(_leitura(linhas)),
              nome: nome,
              atacado: 16.90,
              varejo: 18.90,
              minimo: 2,
            );
          }
        });
      }
    }

    test('uma linha agrupada preserva a posição real de cada elemento', () {
      const nome = 'Vinho San Tome 1L';
      final etiqueta = EtiquetaParser.extrairLeitura(
        _leitura([
          _linha(nome, 25, 5, largura: 170),
          const LinhaOcr(
            'VAREJO ATACADO PASSAI CRED',
            limites: Rect.fromLTWH(20, 50, 330, 16),
            elementos: [
              ElementoOcr('VAREJO', Rect.fromLTWH(245, 50, 80, 16)),
              ElementoOcr('ATACADO', Rect.fromLTWH(20, 50, 80, 16)),
              ElementoOcr('PASSAI', Rect.fromLTWH(130, 50, 52, 16)),
              ElementoOcr('CRED', Rect.fromLTWH(185, 50, 36, 16)),
            ],
          ),
          const LinhaOcr(
            '21,90 23,90 21,90',
            limites: Rect.fromLTWH(20, 84, 330, 16),
            elementos: [
              ElementoOcr('21,90', Rect.fromLTWH(140, 84, 72, 16)),
              ElementoOcr('23,90', Rect.fromLTWH(249, 84, 72, 16)),
              ElementoOcr('21,90', Rect.fromLTWH(24, 84, 72, 16)),
            ],
          ),
          _linha('A PARTIR DE 02 UNIDADES', 20, 130),
        ]),
      );
      _conferirOpcoes(
        etiqueta,
        nome: nome,
        atacado: 21.90,
        varejo: 23.90,
        minimo: 2,
      );
    });

    test('dois valores equidistantes do título exigem revisão', () {
      final etiqueta = EtiquetaParser.extrairLeitura(
        _leitura([
          _linha('Vinho 750ml', 20, 5),
          _linha('VAREJO', 108, 50),
          _linha('18,90', 20, 50),
          _linha('16,90', 196, 50),
        ]),
      );
      expect(etiqueta.requerRevisao, isTrue);
      expect(etiqueta.opcoesPreco, isEmpty);
      expect(etiqueta.total, isNull);
    });

    test('mais de um preço sem contexto não escolhe o menor', () {
      final etiqueta = EtiquetaParser.extrair('Vinho 1L\n18,90\n16,90');
      expect(etiqueta.requerRevisao, isTrue);
      expect(etiqueta.total, isNull);
    });

    test('rodapé separado associa os próprios preços e não os de venda', () {
      const nome = 'Vinho Quinta Morgado 750ml TTO SV';
      final linhas = [
        _linha(nome, 20, 5, largura: 300),
        _linha('ATACADO', 20, 60),
        _linha('PASSAI CRED', 135, 60),
        _linha('VAREJO', 250, 60),
        _linha('16,90', 20, 99),
        _linha('16,90', 135, 99),
        _linha('18,90', 250, 99),
        _linha('A PARTIR DE', 20, 135),
        _linha('02 UNIDADES', 20, 158),
        _linha('Preço por 1L', 20, 211),
        _linha('Atacado', 20, 242),
        _linha('Varejo', 250, 242),
        _linha('22,53', 20, 270),
        _linha('25,20', 250, 270),
      ]..shuffle(Random(14));
      _conferirOpcoes(
        EtiquetaParser.extrairLeitura(_leitura(linhas)),
        nome: nome,
        atacado: 16.90,
        varejo: 18.90,
        minimo: 2,
      );
    });

    test('balança associa peso, total e preço/kg em posições variadas', () {
      final linhas = [
        _linha('LEG PIMENTA DEDO DE MOCA', 30, 5, largura: 240),
        _linha('TARA', 24, 130),
        _linha('0,010', 115, 130),
        _linha('PESO', 115, 180),
        _linha('0,316kg', 24, 180),
        _linha('R\$/kg', 270, 130),
        _linha('19,99', 270, 90),
        _linha('TOTAL', 270, 180),
        _linha('6,32', 270, 213),
      ]..shuffle(Random(21));
      final etiqueta = EtiquetaParser.extrairLeitura(_leitura(linhas));
      expect(etiqueta.produto, 'LEG PIMENTA DEDO DE MOCA');
      expect(etiqueta.peso, 0.316);
      expect(etiqueta.precoKg, 19.99);
      expect(etiqueta.total, 6.32);
      expect(etiqueta.requerRevisao, isFalse);
    });
  });

  test('peso líquido e rodapé separado não mudam venda por embalagem', () {
    final etiqueta = EtiquetaParser.extrair(
      'Creme Avelã\nPeso líquido 350 g\n36,99\nPreço por kg\n105,69',
    );
    expect(etiqueta.produto, 'Creme Avelã');
    expect(etiqueta.peso, isNull);
    expect(etiqueta.precoKg, isNull);
    expect(etiqueta.total, 36.99);
    expect(etiqueta.requerRevisao, isFalse);
  });

  test('mínimo de atacado separado no texto continua obrigatório', () {
    final etiqueta = EtiquetaParser.extrair(
      'Vinho 750ml\nATACADO 16,90\nVAREJO 18,90\nA PARTIR DE\n02 UNIDADES',
    );
    final atacado = etiqueta.opcoesPreco.first;
    expect(atacado.quantidadeMinima, 2);
    expect(atacado.disponivelPara(1), isFalse);
    expect(atacado.disponivelPara(2), isTrue);
  });

  group('04B.1 — Batata Palha Amavita', () {
    const nome = 'BATATA PALHA AMAVITA 400g TRAD';

    List<LinhaOcr> etiquetaCom(List<LinhaOcr> condicao) => [
      _linha(nome, 22, 5, largura: 274),
      _linha(nome, 22, 25, largura: 274),
      _linha('ATACADO R\$ 13,90', 20, 72, largura: 104),
      _linha('PASSAI CRED R\$ 13,90', 140, 72, largura: 128),
      _linha('VAREJO R\$ 15,45', 288, 72, largura: 110),
      _linha('A UNIDADE', 142, 93),
      _linha('À UNIDADE', 300, 93),
      const LinhaOcr(
        'CX15 208,50 AM3 41,70',
        limites: Rect.fromLTWH(22, 225, 206, 16),
        elementos: [
          ElementoOcr('CX15', Rect.fromLTWH(22, 225, 36, 16)),
          ElementoOcr('208,50', Rect.fromLTWH(64, 225, 50, 16)),
          ElementoOcr('AM3', Rect.fromLTWH(135, 225, 30, 16)),
          ElementoOcr('41,70', Rect.fromLTWH(171, 225, 45, 16)),
        ],
      ),
      _linha(
        'Preço por 100g Atacado 3475,00 Varejo 3862,50',
        23,
        255,
        largura: 350,
      ),
      ...condicao,
    ];

    for (final (direcao, condicao) in [
      (
        'descendente',
        [
          _linha('A PARTIR DE', 20, 106, largura: 91),
          _linha('03', 51, 128, largura: 23),
          _linha('UNIDADES', 23, 150, largura: 86),
        ],
      ),
      (
        'ascendente, com O3',
        [
          _linha('A PARTIR DE', 20, 167, largura: 91),
          _linha('O3', 51, 145, largura: 23),
          _linha('UNIDADES', 23, 123, largura: 86),
        ],
      ),
      (
        'da direita para a esquerda',
        [
          _linha('A PARTIR DE', 176, 129, largura: 91),
          _linha('O3', 140, 127, largura: 23),
          _linha('UNIDADES', 43, 130, largura: 86),
        ],
      ),
    ]) {
      test(
        'prioriza a descrição e lê a condição $direcao com ordem permutada',
        () {
          for (var semente = 0; semente < 5; semente++) {
            final linhas = etiquetaCom(condicao)..shuffle(Random(semente));
            final leitura = EtiquetaParser.extrairLeitura(_leitura(linhas));
            expect(leitura.opcoesPreco.first.quantidadeMinima, 3);
            _conferirOpcoes(
              leitura,
              nome: nome,
              atacado: 13.90,
              varejo: 15.45,
              minimo: 3,
            );
            final atacado = leitura.opcoesPreco.first;
            expect(atacado.disponivelPara(2), isFalse);
            expect(atacado.disponivelPara(3), isTrue);
          }
        },
      );
    }

    test(
      'dois mínimos espacialmente plausíveis mantêm o atacado bloqueado',
      () {
        final leitura = EtiquetaParser.extrairLeitura(
          _leitura(
            etiquetaCom([
              _linha('A PARTIR DE', 20, 106, largura: 91),
              _linha('03', 50, 128, largura: 23),
              _linha('02', 54, 145, largura: 23),
              _linha('UNIDADES', 23, 167, largura: 86),
            ])..shuffle(Random(24)),
          ),
        );
        expect(leitura.produto, nome);
        expect(leitura.requerRevisao, isTrue);
        final atacado = leitura.opcoesPreco.first;
        expect(atacado.quantidadeMinima, isNull);
        expect(atacado.disponivelPara(100), isFalse);
        expect(leitura.opcoesPreco.last.valor, 15.45);
      },
    );

    test('O3 distante da unidade não é aceito como mínimo', () {
      final leitura = EtiquetaParser.extrairLeitura(
        _leitura(
          etiquetaCom([
            _linha('A PARTIR DE', 20, 106, largura: 91),
            _linha('O3', 50, 128, largura: 23),
            _linha('UNIDADES', 292, 182, largura: 86),
          ]),
        ),
      );
      expect(leitura.produto, nome);
      expect(leitura.requerRevisao, isTrue);
      expect(leitura.opcoesPreco.first.quantidadeMinima, isNull);
    });

    test('o fallback textual usa o trio completo e descarta A UNIDADE', () {
      final leitura = EtiquetaParser.extrair(
        'A UNIDADE\n$nome\n$nome\nATACADO R\$ 13,90\nA PARTIR DE\nO3\n'
        'UNIDADES\nPASSAI CRED R\$ 13,90\nA UNIDADE\nVAREJO R\$ 15,45\nA UNIDADE',
      );
      _conferirOpcoes(
        leitura,
        nome: nome,
        atacado: 13.90,
        varejo: 15.45,
        minimo: 3,
      );
    });
  });

  test('condição sem título legível não vira preço de varejo', () {
    final etiqueta = EtiquetaParser.extrair(
      'Vinho 750ml\n13,90\nA PARTIR DE 03 UNIDADES',
    );
    expect(etiqueta.total, isNull);
    expect(etiqueta.requerRevisao, isTrue);
  });

  test(
    'mantém a leitura textual de balança quando o OCR troca vírgula por espaço',
    () {
      final etiqueta = EtiquetaParser.extrair(
        'Pimenta\nTARA 0 010\n0 316kg\n19 99\n6 32',
      );
      expect(etiqueta.peso, 0.316);
      expect(etiqueta.precoKg, 19.99);
      expect(etiqueta.total, 6.32);
    },
  );
}

LinhaOcr _linha(String texto, double x, double y, {double largura = 80}) =>
    LinhaOcr(texto, limites: Rect.fromLTWH(x, y, largura, 16));

LeituraOcr _leitura(List<LinhaOcr> linhas) =>
    LeituraOcr(linhas.map((l) => l.texto).join('\n'), linhas: linhas);

void _conferirOpcoes(
  EtiquetaProduto etiqueta, {
  required String nome,
  required double atacado,
  required double varejo,
  required int minimo,
}) {
  expect(etiqueta.produto, nome);
  expect(etiqueta.requerRevisao, isFalse);
  expect(etiqueta.total, isNull);
  expect(etiqueta.opcoesPreco.map((o) => o.descricao), [
    'ATACADO',
    'PASSAI CRED',
    'VAREJO',
  ]);
  expect(etiqueta.opcoesPreco.map((o) => o.valor), [atacado, atacado, varejo]);
  expect(etiqueta.opcoesPreco.first.quantidadeMinima, minimo);
  expect(etiqueta.opcoesPreco[1].exigeCartao, isTrue);
  expect(etiqueta.opcoesPreco.last.exigeCartao, isFalse);
}
