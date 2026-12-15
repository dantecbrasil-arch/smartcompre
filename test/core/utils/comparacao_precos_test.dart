import 'package:flutter_test/flutter_test.dart';
import 'package:smartcompre/core/utils/comparacao_precos.dart';
import 'package:smartcompre/models/opcao_preco.dart';

OfertaComparacao oferta(
  String nome,
  int conteudo,
  double preco, {
  String? grupo = 'papel folha dupla 30 m por rolo',
  BaseComparacao base = BaseComparacao.rolo,
  int quantidade = 1,
  int? minimo,
  bool atacado = false,
  bool exigeCartao = false,
  bool temCartao = false,
  String? moeda = 'BRL',
}) => OfertaComparacao(
  nome: nome,
  grupoConfirmado: grupo,
  base: base,
  conteudoPorEmbalagem: conteudo,
  quantidade: quantidade,
  temCartao: temCartao,
  moeda: moeda,
  preco: OpcaoPreco(
    descricao: atacado ? 'ATACADO' : 'VAREJO',
    valor: preco,
    quantidadeMinima: minimo,
    exigeCartao: exigeCartao,
  ),
);

void main() {
  test('36 rolos contra três pacotes de 12, com economia de R\$ 9,97', () {
    final resultado = ComparacaoPrecos.calcular([
      oferta('12 rolos', 12, 12.99),
      oferta('36 rolos', 36, 29),
    ]);

    expect(resultado.melhores.single.oferta.nome, '36 rolos');
    expect(resultado.opcoes.first.equivalenteCentavos, BigInt.from(108));
    expect(resultado.opcoes.last.equivalenteCentavos, BigInt.from(81));
    expect(resultado.melhores.single.desembolsoCentavos, BigInt.from(2900));
    final economia = resultado.economia!;
    expect(economia.embalagensNaReferencia, BigInt.from(3));
    expect(economia.custoRealReferenciaCentavos, BigInt.from(3897));
    expect(economia.economiaRealCentavos, BigInt.from(997));
    expect(economia.percentualEmCentesimos, BigInt.from(2558));
    expect(economia.excedenteNaReferencia, BigInt.zero);
  });

  test('15 rolos entram na comparação sem fingir equivalência das compras', () {
    final resultado = ComparacaoPrecos.calcular([
      oferta('12 rolos', 12, 12.99),
      oferta('36 rolos', 36, 44),
      oferta('15 rolos', 15, 14),
    ]);

    expect(resultado.melhores.single.oferta.nome, '15 rolos');
    final economia = resultado.economia!;
    expect(economia.economiaProporcionalCentavos, BigInt.from(224));
    expect(economia.embalagensNaReferencia, BigInt.from(2));
    expect(economia.custoRealReferenciaCentavos, BigInt.from(2598));
    expect(economia.excedenteNaReferencia, BigInt.from(9));
    expect(economia.economiaRealCentavos, isNull);
  });

  test('compara 5 L e 1 L sem alterar o desembolso do galão', () {
    final resultado = ComparacaoPrecos.calcular([
      oferta(
        '1 L',
        1000,
        8.49,
        grupo: 'detergente',
        base: BaseComparacao.litro,
      ),
      oferta(
        '5 L',
        5000,
        34.90,
        grupo: 'detergente',
        base: BaseComparacao.litro,
      ),
    ]);

    expect(resultado.melhores.single.equivalenteCentavos, BigInt.from(698));
    expect(resultado.melhores.single.desembolsoCentavos, BigInt.from(3490));
    expect(resultado.economia!.economiaRealCentavos, BigInt.from(755));
  });

  test('compara caixa de 12 leites com a unidade avulsa', () {
    final resultado = ComparacaoPrecos.calcular([
      oferta(
        'Leite avulso',
        1,
        5.49,
        grupo: 'leite integral 1 L',
        base: BaseComparacao.unidade,
      ),
      oferta(
        'Caixa com 12',
        12,
        62.28,
        grupo: 'leite integral 1 L',
        base: BaseComparacao.unidade,
      ),
    ]);

    expect(resultado.melhores.single.equivalenteCentavos, BigInt.from(519));
    expect(resultado.economia!.economiaRealCentavos, BigInt.from(360));
  });

  test(
    'não classifica dados incompletos, incompatíveis ou oferta inelegível',
    () {
      final resultado = ComparacaoPrecos.calcular([
        oferta('Referência', 12, 12),
        oferta('Sem identidade', 12, 5, grupo: null),
        oferta('Outra folha', 12, 5, grupo: 'folha simples'),
        oferta('Outra moeda', 12, 5, moeda: 'USD'),
        oferta('Sem conteúdo', 0, 5),
        oferta('Preço ausente', 12, double.nan),
        oferta('Atacado', 12, 5, atacado: true, minimo: 3),
        oferta('Atacado sem mínimo', 12, 5, atacado: true),
        oferta('Sem cartão', 12, 5, exigeCartao: true),
      ]);

      expect(resultado.opcoes.map((opcao) => opcao.estado), [
        EstadoComparacao.comparavel,
        EstadoComparacao.identidadeIncerta,
        EstadoComparacao.incompativel,
        EstadoComparacao.incompativel,
        EstadoComparacao.dadosInvalidos,
        EstadoComparacao.dadosInvalidos,
        EstadoComparacao.ofertaIndisponivel,
        EstadoComparacao.ofertaIndisponivel,
        EstadoComparacao.ofertaIndisponivel,
      ]);
      expect(resultado.opcoes.last.desembolsoCentavos, isNull);
      expect(resultado.melhores, isEmpty);
      expect(resultado.economia, isNull);
    },
  );

  test('atacado elegível respeita compra mínima na referência', () {
    final resultado = ComparacaoPrecos.calcular([
      oferta('Atacado', 12, 12, quantidade: 3, atacado: true, minimo: 3),
      oferta('12 rolos', 12, 10),
    ]);

    expect(resultado.economia!.economiaProporcionalCentavos, BigInt.from(200));
    expect(resultado.economia!.embalagensNaReferencia, BigInt.from(3));
    expect(resultado.economia!.excedenteNaReferencia, BigInt.from(24));
    expect(resultado.economia!.economiaRealCentavos, isNull);
  });

  test(
    'exibição arredondada igual não transforma valores distintos em empate',
    () {
      final resultado = ComparacaoPrecos.calcular([
        oferta('100 rolos', 100, 30),
        oferta('101 rolos', 101, 30, exigeCartao: true, temCartao: true),
      ]);

      expect(resultado.opcoes.map((opcao) => opcao.equivalenteCentavos), [
        BigInt.from(30),
        BigInt.from(30),
      ]);
      expect(resultado.melhores.single.oferta.nome, '101 rolos');
    },
  );

  test('mantém empate exato e recalcula ao remover ou trocar a referência', () {
    final inicial = [
      oferta('12 rolos', 12, 12),
      oferta('24 rolos', 24, 24),
      oferta('36 rolos', 36, 40),
    ];
    expect(ComparacaoPrecos.calcular(inicial).melhores, hasLength(2));
    final posterior = ComparacaoPrecos.calcular([
      inicial[1],
      inicial[2],
    ], indiceReferencia: 1);
    expect(posterior.melhores.single.oferta.nome, '24 rolos');
    expect(posterior.economia!.economiaProporcionalCentavos, BigInt.from(267));
    expect(posterior.economia!.economiaRealCentavos, isNull);
  });
}
