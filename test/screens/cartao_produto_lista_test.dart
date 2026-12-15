import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/data/listas_repository.dart';
import 'package:smartcompre/screens/detalhe_lista_screen.dart';
import 'package:smartcompre/widgets/cartao_produto_lista.dart';
import 'package:smartcompre/widgets/publicidade_simulada.dart';

void main() {
  testWidgets('cartão usa a largura disponível e diferencia pacotes por kg', (
    tester,
  ) async {
    const longo =
        'Queijo artesanal maturado de produção familiar em embalagem de tamanho especial';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              CartaoProdutoLista(
                nome: longo,
                categoria: 'Frios',
                peso: 1.5,
                quantidade: 2,
                preco: 20,
                subtotal: 60,
                numero: 2,
                editar: () {},
                excluir: () {},
              ),
              CartaoProdutoLista(
                nome: 'Arroz',
                categoria: 'Mercearia',
                peso: 0,
                quantidade: 1,
                preco: 10,
                subtotal: 10,
                numero: 1,
                editar: () {},
                excluir: () {},
              ),
            ],
          ),
        ),
      ),
    );
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
    final titulo = find.text(longo);
    final editar = find.byTooltip('Editar $longo');
    final excluir = find.byTooltip('Excluir $longo');
    expect(tester.widget<Text>(titulo).style?.fontWeight, FontWeight.bold);
    expect(tester.widget<Text>(titulo).maxLines, isNull);
    expect(tester.getSize(titulo).width, greaterThan(290));
    expect(
      tester.getSize(titulo).height,
      greaterThan(tester.getSize(find.text('Arroz')).height),
    );
    expect(
      tester.getTopLeft(editar).dy,
      greaterThan(tester.getBottomLeft(titulo).dy),
    );
    for (final acao in [editar, excluir]) {
      expect(tester.getSize(acao).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(acao).height, greaterThanOrEqualTo(48));
    }
    expect(find.textContaining('2 pacotes ×'), findsOneWidget);
    expect(find.text('1,5 kg por pacote'), findsOneWidget);
    expect(find.textContaining('kg por pacote'), findsOneWidget);
    expect(find.textContaining('1 ×'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detalhe compacto mantém ordem, sequência e exclusão', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(432, 960);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final lista = <String, dynamic>{
      'nomeLista': 'Compras da semana',
      'nomeLocal': 'Mercado Central',
      'endereco': 'Rua Um',
      'tipo': 'Mercado',
      'data': '2026-12-14',
      'total': 60.0,
      'produtos': [
        for (var i = 6; i > 0; i--)
          <String, dynamic>{
            'nome': 'Produto $i',
            'categoria': 'Mercearia',
            'peso': 0.0,
            'quantidade': 1,
            'preco': 10.0,
            'subtotal': 10.0,
          },
      ],
    };
    ListasRepository.listasSalvas = [lista];
    addTearDown(() => ListasRepository.listasSalvas = []);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) =>
            PublicidadeSimulada(premium: false, child: child!),
        home: DetalheListaScreen(lista: lista),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Publicidade simulada'), findsOneWidget);
    expect(find.text('Compras da semana'), findsOneWidget);
    expect(find.textContaining('Mercado Central'), findsOneWidget);
    expect(find.textContaining('Rua Um'), findsOneWidget);
    expect(find.textContaining('14/12/2026'), findsOneWidget);
    final viewport = tester.getRect(find.byType(ListView));
    final visiveis = find.byType(CartaoProdutoLista).evaluate().where((
      elemento,
    ) {
      final render = elemento.renderObject! as RenderBox;
      final inicio = render.localToGlobal(Offset.zero);
      return inicio.dy >= viewport.top &&
          inicio.dy + render.size.height <= viewport.bottom;
    });
    expect(visiveis.length, greaterThanOrEqualTo(4));
    final cartoes = tester
        .widgetList<CartaoProdutoLista>(find.byType(CartaoProdutoLista))
        .toList();
    expect(cartoes.first.nome, 'Produto 6');
    expect(cartoes.first.numero, 6);
    expect(cartoes[1].nome, 'Produto 5');
    expect(cartoes[1].numero, 5);

    await tester.tap(find.byTooltip('Excluir Produto 5'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect((lista['produtos'] as List).map((item) => item['nome']), [
      'Produto 6',
      'Produto 4',
      'Produto 3',
      'Produto 2',
      'Produto 1',
    ]);
    expect(lista['total'], 50);
    expect(tester.takeException(), isNull);
  });
}
