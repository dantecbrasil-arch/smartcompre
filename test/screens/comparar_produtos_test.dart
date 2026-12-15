import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/core/utils/comparacao_precos.dart';
import 'package:smartcompre/data/listas_repository.dart';
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/item_compra.dart';
import 'package:smartcompre/models/opcao_capturada.dart';
import 'package:smartcompre/models/opcao_preco.dart';
import 'package:smartcompre/screens/camera_screen.dart';
import 'package:smartcompre/screens/comparar_produtos_screen.dart';
import 'package:smartcompre/screens/detalhe_lista_screen.dart';
import 'package:smartcompre/screens/produtos_screen.dart';
import 'package:smartcompre/services/relatos_ocr.dart';

const _doze = 'PAPEL FOLHA DUPLA 30 M 12 ROLOS';
const _trintaSeis = 'PAPEL FOLHA DUPLA 30 M 36 ROLOS';

DiagnosticoOcr _ler(String nome, double preco) => DiagnosticoOcr(
  etiqueta: EtiquetaProduto(produto: nome, total: preco, moeda: 'BRL'),
);

Finder _cartao(String nome) =>
    find.ancestor(of: find.text(nome), matching: find.byType(Card));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => ListasRepository.listasSalvas = []);

  testWidgets('empate por litro não cria economia fictícia', (tester) async {
    final fotos = [_ler('SUCO 500 ML', 3), _ler('SUCO 1 L', 6)];
    await tester.pumpWidget(
      MaterialApp(
        home: CompararProdutosScreen(
          tipoEstabelecimento: 'Mercado',
          capturar: (_) async => fotos.removeAt(0),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tocar(tester, find.text('Adicionar foto'));
    await _tocar(tester, find.text('Comparar'));
    expect(find.text('Empate no preço equivalente.'), findsOneWidget);
    expect(find.textContaining('Economia'), findsNothing);
  });

  for (final (a, b, base, conteudo) in [
    (
      'SABONETES NEUTROS 4 × 90 G',
      'SABONETE NEUTROS 90G',
      BaseComparacao.unidade,
      4,
    ),
    ('SABONETE 4 UNID DE 90G', 'SABONETE 90 GRAMAS', BaseComparacao.unidade, 4),
    ('SABONETE 4 UND', 'SABONETE', BaseComparacao.unidade, 4),
    (
      'SABONETE LÍQUIDO 2 × 500 ML',
      'SABONETE LÍQUIDO 1 L',
      BaseComparacao.litro,
      1000,
    ),
    ('ARROZ 2 × 500 GRAMAS', 'ARROZ 1 QUILO', BaseComparacao.quilo, 1000),
    ('SUCO 4 UN DE 250 MILILITROS', 'SUCO 1 LITRO', BaseComparacao.litro, 1000),
  ]) {
    test('compara $a com $b', () {
      final pacote = OpcaoCapturada(_ler(a, 10));
      final avulso = OpcaoCapturada(_ler(b, 4));
      expect(pacote.base, base);
      expect(pacote.conteudo, conteudo);
      expect(
        ComparacaoPrecos.calcular([pacote.oferta, avulso.oferta]).faixas,
        hasLength(2),
      );
    });
  }
  test('não equipara gramaturas diferentes nem soma embalagens ambíguas', () {
    final ofertas = [
      'SABONETE 4X90G',
      'SABONETE 120G',
    ].map((s) => OpcaoCapturada(_ler(s, 8)).oferta).toList();
    expect(ComparacaoPrecos.calcular(ofertas).faixas, isEmpty);
    for (final s in [
      'KIT SABONETE',
      'SABONETE 4 UN 90G',
      'SUCO 2X500ML 3X100ML',
      'KIT 2 UN 4 UN',
    ]) {
      expect(OpcaoCapturada(_ler(s, 8)).grupo, isNull, reason: s);
    }
  });
  for (final (nome, preco, outro, valor, rotulo, economia) in [
    ('SUCO 5 L', 30.0, 'SUCO 1 L', 8.0, '6,00 por litro', '10,00 (25,00%)'),
    ('ARROZ 1 KG', 8.0, 'ARROZ 500 G', 5.0, '8,00 por kg', '2,00 (20,00%)'),
    (
      'SABONETE 4X90G',
      12.0,
      'SABONETE 90G',
      4.0,
      '3,00 por unidade',
      '4,00 (25,00%)',
    ),
  ]) {
    testWidgets('mostra preço e economia para $nome', (tester) async {
      final fotos = [_ler(nome, preco), _ler(outro, valor)];
      await tester.pumpWidget(
        MaterialApp(
          home: CompararProdutosScreen(
            tipoEstabelecimento: 'Mercado',
            capturar: (_) async => fotos.removeAt(0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tocar(tester, find.text('Adicionar foto'));
      expect(find.textContaining(rotulo), findsNothing);
      await _tocar(tester, find.text('Comparar'));
      expect(find.textContaining(rotulo), findsOneWidget);
      expect(find.textContaining(economia), findsOneWidget);
    });
  }
  testWidgets(
    'três ofertas usam a mais cara como referência mesmo se a intermediária vier antes',
    (tester) async {
      final fotos = [
        _ler('SUCO 2 L', 14),
        _ler('SUCO 5 L', 30),
        _ler('SUCO 1 L', 8),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: CompararProdutosScreen(
            tipoEstabelecimento: 'Mercado',
            capturar: (_) async => fotos.removeAt(0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await _tocar(tester, find.text('Adicionar foto'));
      }
      await _tocar(tester, find.text('Comparar'));
      expect(find.textContaining('10,00 (25,00%)'), findsOneWidget);
      expect(find.text('Referência: SUCO 1 L'), findsOneWidget);
    },
  );

  test('volume por caixa e litro avulso usam a mesma referência', () {
    final caixa = OpcaoCapturada(_ler('LEITE INTEGRAL CAIXA 12x1L', 62.28));
    final unidade = OpcaoCapturada(_ler('LEITE INTEGRAL 1 L', 5.49));

    expect(caixa.base, BaseComparacao.litro);
    expect(caixa.conteudo, 12000);
    expect(unidade.conteudo, 1000);
    expect(caixa.grupo, unidade.grupo);
  });

  test('venda por peso usa o peso medido em vez da gramatura do nome', () {
    final opcao = OpcaoCapturada(
      DiagnosticoOcr(
        etiqueta: EtiquetaProduto(
          produto: 'PIMENTA 500G',
          moeda: 'BRL',
          peso: 0.316,
          precoKg: 19.99,
          total: 6.32,
        ),
      ),
    );
    expect(opcao.base, BaseComparacao.quilo);
    expect(opcao.conteudo, 316);
    expect(opcao.preco?.valor, 6.32);
  });

  test('mostra a metragem total sem alterar o grupo de preço por rolo', () {
    final a = OpcaoCapturada(_ler('PAPEL FOLHA DUPLA 20 M 36 ROLOS', 29));
    final b = OpcaoCapturada(_ler('PAPEL FOLHA DUPLA 30 METROS 24 ROLOS', 25));

    expect(a.metragemPacote?.totalMetros, 720);
    expect(b.metragemPacote?.totalMetros, 720);
    expect(a.grupo, isNot(b.grupo));
    expect(a.oferta.base, BaseComparacao.rolo);
    expect(a.oferta.conteudoPorEmbalagem, 36);
  });

  test('metragem ausente ou ambígua não vira total calculado', () {
    final opcao = OpcaoCapturada(
      _ler('PAPEL FOLHA DUPLA 20 M 36 ROLOS 720 M', 29),
    );
    expect(opcao.metragemPacote, isNull);
  });

  test('rolo sem metragem confirmada fica sem grupo para ranking', () {
    final opcao = OpcaoCapturada(_ler('PAPEL FOLHA DUPLA 12 ROLOS', 12.99));
    expect(opcao.base, BaseComparacao.rolo);
    expect(opcao.conteudo, 12);
    expect(opcao.oferta.grupoConfirmado, isNull);
  });

  test('corrigir o preço do atacado conserva a quantidade mínima', () {
    final opcao =
        OpcaoCapturada(
            DiagnosticoOcr(
              etiqueta: EtiquetaProduto(
                produto: _trintaSeis,
                moeda: 'BRL',
                opcoesPreco: const [
                  OpcaoPreco(descricao: 'ATACADO', valor: 29),
                ],
              ),
            ),
          )
          ..precoCorrigido = 28.50
          ..minimoConfirmado = 3;
    expect(opcao.podeEscolher, isFalse);
    expect(opcao.preco?.valor, 28.50);
    opcao.quantidade = 3;
    expect(opcao.podeEscolher, isTrue);
  });

  testWidgets('três fotos podem ser comparadas, removidas e canceladas', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final capturas = [
      _ler(_trintaSeis, 29),
      _ler(_doze, 12.99),
      _ler('PAPEL FOLHA DUPLA 30 M 15 ROLOS', 14),
    ];
    ItemCompra? recebido;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              recebido = await Navigator.of(context).push<ItemCompra>(
                MaterialPageRoute(
                  builder: (_) => CompararProdutosScreen(
                    tipoEstabelecimento: 'Mercado',
                    capturar: (_) async => capturas.removeAt(0),
                  ),
                ),
              );
            },
            child: const Text('Abrir lista'),
          ),
        ),
      ),
    );

    await _tocar(tester, find.text('Abrir lista'));
    await _tocar(tester, find.text('Adicionar foto'));
    expect(find.textContaining('9,97'), findsNothing);
    await _tocar(tester, find.text('Comparar'));
    expect(find.textContaining('9,97'), findsOneWidget);
    expect(find.text('36 rolos × 30 m = 1.080 m no total'), findsOneWidget);
    expect(find.text('12 rolos × 30 m = 360 m no total'), findsOneWidget);

    await _tocar(tester, find.text('Adicionar foto'));
    expect(capturas, isEmpty);
    await _tocar(tester, find.text('Comparar'));
    expect(
      tester.widget<Card>(_cartao(_trintaSeis)).color,
      const Color(0xFFE0F2E2),
    );
    expect(tester.widget<Card>(_cartao(_doze)).color, const Color(0xFFFBE2E2));
    final intermediario = _cartao('PAPEL FOLHA DUPLA 30 M 15 ROLOS');
    await tester.scrollUntilVisible(intermediario, 150);
    expect(tester.widget<Card>(intermediario).color, const Color(0xFFFFF3CD));
    final remover = find.descendant(
      of: _cartao(_trintaSeis),
      matching: find.byTooltip('Remover opção'),
    );
    await tester.drag(find.byType(ListView), const Offset(0, 560));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(remover), alignment: 0.15);
    await tester.pumpAndSettle();
    expect(remover.hitTestable(), findsOneWidget);
    await _tocar(tester, remover);
    expect(_cartao(_trintaSeis), findsNothing);
    expect(find.textContaining('9,97'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Abrir lista'), findsOneWidget);
    expect(recebido, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compara dois e depois três pacotes por 100 m', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const caro = 'PAPEL FOLHA DUPLA 20 M 36 ROLOS';
    const barato = 'PAPEL FOLHA DUPLA 30 M 24 ROLOS';
    const medio = 'PAPEL FOLHA DUPLA 60 M 12 ROLOS';
    final capturas = [_ler(caro, 29), _ler(barato, 27), _ler(medio, 28)];
    await tester.pumpWidget(
      MaterialApp(
        home: CompararProdutosScreen(
          tipoEstabelecimento: 'Mercado',
          capturar: (_) async => capturas.removeAt(0),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tocar(tester, find.text('Adicionar foto'));
    await _tocar(tester, find.text('Comparar'));
    expect(find.textContaining('3,75 por 100 m'), findsOneWidget);
    expect(find.textContaining('4,03 por 100 m'), findsOneWidget);
    expect(tester.widget<Card>(_cartao(barato)).color, const Color(0xFFE0F2E2));
    expect(tester.widget<Card>(_cartao(caro)).color, const Color(0xFFFBE2E2));
    final metragem = tester.widget<Text>(
      find.text('36 rolos × 20 m = 720 m no total'),
    );
    expect(
      (metragem.textSpan! as TextSpan).children!.single.style!.fontWeight,
      FontWeight.bold,
    );
    await _tocar(tester, find.text('Adicionar foto'));
    await _tocar(tester, find.text('Comparar'));
    expect(find.textContaining('3,89 por 100 m'), findsOneWidget);
    expect(tester.widget<Card>(_cartao(barato)).color, const Color(0xFFE0F2E2));
    expect(tester.widget<Card>(_cartao(medio)).color, const Color(0xFFFFF3CD));
    expect(tester.widget<Card>(_cartao(caro)).color, const Color(0xFFFBE2E2));
  });

  for (final salva in [false, true]) {
    testWidgets('comparador na lista: escolher uma oferta, salva=$salva', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = salva
          ? const Size(360, 640)
          : const Size(640, 360);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final lista = <String, dynamic>{
        'id': 1,
        'nomeLista': 'Compras',
        'nomeLocal': 'Mercado Central',
        'tipo': 'Mercado',
        'produtos': <Map<String, dynamic>>[],
        'total': 0.0,
      };
      ListasRepository.listasSalvas = [lista];
      await tester.pumpWidget(
        MaterialApp(
          home: salva
              ? const ProdutosScreen(
                  listaId: 1,
                  nomeLocal: 'Mercado Central',
                  nomeLista: 'Compras',
                  tipoEstabelecimento: 'Mercado',
                )
              : DetalheListaScreen(lista: lista),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comparar'));
      await _devolverFoto(tester, _ler(_doze, 12.99));
      await tester.tap(find.text('Adicionar foto'));
      await _devolverFoto(tester, _ler(_trintaSeis, 29));
      expect(lista['produtos'], isEmpty);

      if (salva) {
        final escolher = find.descendant(
          of: _cartao(_trintaSeis),
          matching: find.widgetWithText(FilledButton, 'Escolher'),
        );
        await tester.scrollUntilVisible(escolher, 180);
        await Scrollable.ensureVisible(
          tester.element(escolher),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        expect(
          escolher.hitTestable(),
          findsOneWidget,
          reason:
              'alvo: ${tester.getRect(escolher)}, '
              'lista: ${tester.getRect(find.byType(ListView))}',
        );
        await tester.tap(escolher);
        await tester.pumpAndSettle();
        expect(find.text('Salvar'), findsNothing);
        expect(lista['produtos'], hasLength(1));
        expect((lista['produtos'] as List).single['nome'], _trintaSeis);
        expect(lista['total'], 29.0);
        final prefs = await SharedPreferences.getInstance();
        final salvas = jsonDecode(prefs.getString('listas_salvas')!) as List;
        expect(salvas.single['total'], 29.0);
        expect(salvas.single['produtos'], hasLength(1));
      } else {
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(lista['produtos'], isEmpty);
        expect(lista['total'], 0.0);
      }
    });
  }
}

Future<void> _devolverFoto(
  WidgetTester tester,
  DiagnosticoOcr diagnostico,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  final camera = tester.widget<CameraScreen>(find.byType(CameraScreen));
  expect(camera.paraComparacao, isTrue);
  Navigator.of(tester.element(find.byType(CameraScreen))).pop(diagnostico);
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}
