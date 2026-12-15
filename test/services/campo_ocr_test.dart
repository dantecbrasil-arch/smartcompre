import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartcompre/models/leitura_ocr.dart';
import 'package:smartcompre/services/etiqueta_parser.dart';

void main() {
  test('preço por kg e peso explícitos sobrevivem à dúvida no nome', () {
    final d = EtiquetaParser.extrair(
      'PRODUTO 4O0G\nPESO 0,500 KG\nR\$/KG 20,00\nTOTAL R\$ 10,00',
    );
    expect(d.peso, 0.5);
    expect(d.precoKg, 20);
    expect(d.total, 10);
    expect(d.requerRevisao, isTrue);
  });
  for (final medida in ['40Cg', '4O0G', '50OML', '1O KG']) {
    test('medida ambígua $medida exige conferência mesmo com preço claro', () {
      final nome = 'PRODUTO $medida TRAD';
      final d = EtiquetaParser.extrair('$nome\nR\$ 14,65');
      expect(d.produto, nome);
      expect(d.total, 14.65);
      expect(d.peso, isNull);
      expect(d.precoKg, isNull);
      expect(d.requerRevisao, isTrue);
    });
  }
  for (final medida in ['400g', '500ML', '10 KG', '1,5 L']) {
    test('embalagem legível $medida não exige conferência adicional', () {
      final nome = 'PRODUTO $medida TRAD';
      final d = EtiquetaParser.extrair('$nome\nR\$ 14,65');
      expect(d.produto, nome);
      expect(d.total, 14.65);
      expect(d.requerRevisao, isFalse);
    });
  }
  test('fruta com posições das palavras', () {
    const linhas = [
      LinhaOcr(
        r'RS',
        limites: Rect.fromLTRB(244, 176, 318, 236),
        elementos: [ElementoOcr(r'RS', Rect.fromLTRB(244, 176, 318, 236))],
      ),
      LinhaOcr(
        r'Preco por. lun',
        limites: Rect.fromLTRB(236, 264, 416, 296),
        elementos: [
          ElementoOcr(r'Preco', Rect.fromLTRB(236, 264, 302, 292)),
          ElementoOcr(r'por.', Rect.fromLTRB(310, 266, 354, 294)),
          ElementoOcr(r'lun', Rect.fromLTRB(378, 270, 416, 296)),
        ],
      ),
      LinhaOcr(
        r'Alacado 12,80',
        limites: Rect.fromLTRB(234, 288, 412, 318),
        elementos: [
          ElementoOcr(r'Alacado', Rect.fromLTRB(234, 288, 324, 316)),
          ElementoOcr(r'12,80', Rect.fromLTRB(352, 292, 412, 316)),
        ],
      ),
      LinhaOcr(
        r'Varejo 12,80',
        limites: Rect.fromLTRB(232, 320, 410, 356),
        elementos: [
          ElementoOcr(r'Varejo', Rect.fromLTRB(232, 320, 304, 352)),
          ElementoOcr(r'12,80', Rect.fromLTRB(354, 326, 412, 350)),
        ],
      ),
      LinhaOcr(
        r'12,80',
        limites: Rect.fromLTRB(434, 84, 758, 242),
        elementos: [ElementoOcr(r'12,80', Rect.fromLTRB(434, 84, 758, 242))],
      ),
      LinhaOcr(
        r'0000000000000',
        limites: Rect.fromLTRB(578, 330, 728, 350),
        elementos: [
          ElementoOcr(r'0000000000000', Rect.fromLTRB(578, 330, 728, 350)),
        ],
      ),
      LinhaOcr(
        r'LJ 000',
        limites: Rect.fromLTRB(978, 332, 1040, 348),
        elementos: [
          ElementoOcr(r'LJ', Rect.fromLTRB(978, 332, 998, 348)),
          ElementoOcr(r'000', Rect.fromLTRB(1010, 332, 1040, 348)),
        ],
      ),
      LinhaOcr(
        r'A DATA DE EMISSAO 01-JAN',
        limites: Rect.fromLTRB(1114, -4, 1148, 326),
        elementos: [
          ElementoOcr(r'A', Rect.fromLTRB(1116, 318, 1140, 324)),
          ElementoOcr(r'DATA', Rect.fromLTRB(1116, 194, 1142, 244)),
          ElementoOcr(r'DE', Rect.fromLTRB(1118, 170, 1144, 186)),
          ElementoOcr(r'EMISSAO', Rect.fromLTRB(1118, 76, 1146, 156)),
          ElementoOcr(r'01-JAN', Rect.fromLTRB(1122, -4, 1146, 68)),
        ],
      ),
    ];
    final leitura = LeituraOcr(
      linhas.map((l) => l.texto).join('\n'),
      linhas: linhas,
    );
    final d = EtiquetaParser.extrairLeitura(leitura);
    expect(d.requerRevisao, isTrue);
    expect(d.produto, isEmpty);
    expect(d.total, isNull);
    expect(d.opcoesPreco.map((o) => o.descricao), ['ATACADO', 'VAREJO']);
    expect(d.opcoesPreco.map((o) => o.valor), [12.80, 12.80]);
    expect(d.opcoesPreco.first.quantidadeMinima, isNull);
  });
  test('legume com posições das palavras', () {
    const linhas = [
      LinhaOcr(
        r'TOTANL',
        limites: Rect.fromLTRB(794, 44, 834, 60),
        elementos: [ElementoOcr(r'TOTANL', Rect.fromLTRB(794, 44, 834, 60))],
      ),
      LinhaOcr(
        r'/$/2',
        limites: Rect.fromLTRB(854, 12, 912, 36),
        elementos: [ElementoOcr(r'/$/2', Rect.fromLTRB(854, 12, 912, 36))],
      ),
      LinhaOcr(
        r'7.42',
        limites: Rect.fromLTRB(820, 54, 920, 114),
        elementos: [ElementoOcr(r'7.42', Rect.fromLTRB(820, 54, 920, 114))],
      ),
    ];
    final leitura = LeituraOcr(
      linhas.map((l) => l.texto).join('\n'),
      linhas: linhas,
    );
    final d = EtiquetaParser.extrairLeitura(leitura);
    expect(d.requerRevisao, isTrue);
    expect(d.produto, isEmpty);
    expect(d.total, 7.42);
    expect(d.precoKg, isNull);
  });
  test('carvão com preço com posições das palavras', () {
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
    final leitura = LeituraOcr(
      linhas.map((l) => l.texto).join('\n'),
      linhas: linhas,
    );
    final d = EtiquetaParser.extrairLeitura(leitura);
    expect(d.requerRevisao, isTrue);
    expect(d.produto, 'CARVÃO EXEMPLO 4KG');
    expect(d.total, 28.99);
    expect(d.precoKg, isNull);
  });
  test('carvão com preço ambíguo com posições das palavras', () {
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
    final leitura = LeituraOcr(
      linhas.map((l) => l.texto).join('\n'),
      linhas: linhas,
    );
    final d = EtiquetaParser.extrairLeitura(leitura);
    expect(d.requerRevisao, isTrue);
    expect(d.produto, 'CARVÃO EXEMPLO 4KG');
    expect(d.total, isNull);
    expect(d.precoKg, isNull);
  });
  test('batata palha com posições das palavras', () {
    const linhas = [
      LinhaOcr(
        r'BAIAIA ALHA MODELLX 4UU0 IKAD',
        limites: Rect.fromLTRB(382, -6, 898, 42),
        elementos: [
          ElementoOcr(r'BAIAIA', Rect.fromLTRB(382, -4, 494, 36)),
          ElementoOcr(r'ALHA', Rect.fromLTRB(502, -2, 598, 38)),
          ElementoOcr(r'MODELLX', Rect.fromLTRB(608, -2, 734, 38)),
          ElementoOcr(r'4UU0', Rect.fromLTRB(744, 0, 812, 38)),
          ElementoOcr(r'IKAD', Rect.fromLTRB(826, 2, 898, 38)),
        ],
      ),
      LinhaOcr(
        r'BATATA PALHA MODELOX 40Cg TRAD',
        limites: Rect.fromLTRB(396, 34, 772, 70),
        elementos: [
          ElementoOcr(r'BATATA', Rect.fromLTRB(396, 34, 474, 62)),
          ElementoOcr(r'PALHA', Rect.fromLTRB(480, 36, 552, 64)),
          ElementoOcr(r'MODELOX', Rect.fromLTRB(562, 38, 656, 68)),
          ElementoOcr(r'40Cg', Rect.fromLTRB(660, 42, 706, 68)),
          ElementoOcr(r'TRAD', Rect.fromLTRB(716, 42, 772, 70)),
        ],
      ),
      LinhaOcr(
        r'ATAGADD RS',
        limites: Rect.fromLTRB(428, 76, 560, 98),
        elementos: [
          ElementoOcr(r'ATAGADD', Rect.fromLTRB(428, 76, 526, 96)),
          ElementoOcr(r'RS', Rect.fromLTRB(534, 78, 560, 98)),
        ],
      ),
      LinhaOcr(
        r'11.80',
        limites: Rect.fromLTRB(444, 104, 570, 154),
        elementos: [ElementoOcr(r'11.80', Rect.fromLTRB(444, 104, 570, 154))],
      ),
      LinhaOcr(
        r'03',
        limites: Rect.fromLTRB(492, 194, 528, 224),
        elementos: [ElementoOcr(r'03', Rect.fromLTRB(492, 194, 528, 224))],
      ),
      LinhaOcr(
        r'0000',
        limites: Rect.fromLTRB(496, 290, 540, 306),
        elementos: [ElementoOcr(r'0000', Rect.fromLTRB(496, 290, 540, 306))],
      ),
      LinhaOcr(
        r'PASSAI CRED RS',
        limites: Rect.fromLTRB(610, 80, 784, 104),
        elementos: [
          ElementoOcr(r'PASSAI', Rect.fromLTRB(610, 80, 690, 102)),
          ElementoOcr(r'CRED', Rect.fromLTRB(694, 82, 750, 104)),
          ElementoOcr(r'RS', Rect.fromLTRB(758, 84, 784, 104)),
        ],
      ),
      LinhaOcr(
        r'11,80',
        limites: Rect.fromLTRB(650, 112, 772, 160),
        elementos: [ElementoOcr(r'11,80', Rect.fromLTRB(650, 112, 772, 160))],
      ),
      LinhaOcr(
        r'A UNIDADE',
        limites: Rect.fromLTRB(642, 198, 770, 220),
        elementos: [
          ElementoOcr(r'A', Rect.fromLTRB(642, 198, 658, 220)),
          ElementoOcr(r'UNIDADE', Rect.fromLTRB(666, 198, 770, 220)),
        ],
      ),
      LinhaOcr(
        r'VAREJO AS',
        limites: Rect.fromLTRB(844, 86, 958, 106),
        elementos: [
          ElementoOcr(r'VAREJO', Rect.fromLTRB(844, 86, 924, 106)),
          ElementoOcr(r'AS', Rect.fromLTRB(930, 86, 958, 106)),
        ],
      ),
      LinhaOcr(
        r'14,65',
        limites: Rect.fromLTRB(848, 116, 972, 160),
        elementos: [ElementoOcr(r'14,65', Rect.fromLTRB(848, 116, 972, 160))],
      ),
      LinhaOcr(
        r'AUNIDADE',
        limites: Rect.fromLTRB(834, 198, 960, 224),
        elementos: [
          ElementoOcr(r'AUNIDADE', Rect.fromLTRB(834, 198, 960, 224)),
        ],
      ),
    ];
    final leitura = LeituraOcr(
      linhas.map((l) => l.texto).join('\n'),
      linhas: linhas,
    );
    final d = EtiquetaParser.extrairLeitura(leitura);
    expect(d.requerRevisao, isTrue);
    expect(d.produto, 'BATATA PALHA MODELOX 40Cg TRAD');
    expect(d.total, isNull);
    expect(d.opcoesPreco.map((o) => o.descricao), [
      'ATACADO',
      'PASSAI CRED',
      'VAREJO',
    ]);
    expect(d.opcoesPreco.map((o) => o.valor), [11.80, 11.80, 14.65]);
    expect(d.opcoesPreco.first.quantidadeMinima, isNull);
  });
}
