import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/data/listas_repository.dart';
import 'package:smartcompre/screens/produtos_screen.dart';
import 'package:smartcompre/widgets/cartao_produto_lista.dart';

final _formatoMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$ ');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ListasRepository.listasSalvas = [
      {'id': 1, 'produtos': [], 'total': 0.0},
    ];
  });

  tearDown(() {
    ListasRepository.listasSalvas = [];
  });

  testWidgets('edita o segundo Café após pesquisar', (tester) async {
    await _abrirPesquisaDeCafe(tester);

    await tester.tap(_acaoDoCafe(18, Icons.edit));
    await tester.pumpAndSettle();
    expect(find.text('Editar Produto'), findsOneWidget);
    expect(
      tester.widget<TextField>(_campo('Preço Unitário')).controller!.text,
      '18,00',
    );
    await tester.enterText(_campo('Preço Unitário'), '20,00');
    await tester.tap(find.text('Salvar Alterações'));
    await tester.pumpAndSettle();

    expect(_cafeComPreco(12), findsOneWidget);
    expect(_cafeComPreco(18), findsNothing);
    expect(_cafeComPreco(20), findsOneWidget);
    expect(_totalExibido(94), findsOneWidget);
    await _conferirListaPersistida([
      ('Arroz', 10.0, 10.0),
      ('Café', 12.0, 24.0),
      ('Café', 20.0, 60.0),
    ], 94);
  });

  testWidgets('exclui o primeiro Café após pesquisar', (tester) async {
    await _abrirPesquisaDeCafe(tester);

    await tester.tap(_acaoDoCafe(12, Icons.delete));
    await tester.pumpAndSettle();
    expect(find.text('Deseja excluir Café?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(_cafeComPreco(12), findsNothing);
    expect(_cafeComPreco(18), findsOneWidget);
    expect(_totalExibido(64), findsOneWidget);
    await _conferirListaPersistida([
      ('Arroz', 10.0, 10.0),
      ('Café', 18.0, 54.0),
    ], 64);
  });
}

Finder _campo(String rotulo) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == rotulo,
);

Finder _cafeComPreco(double preco) => find.ancestor(
  of: find.textContaining(' × ${_formatoMoeda.format(preco)}'),
  matching: find.byWidgetPredicate(
    (widget) => widget is CartaoProdutoLista && widget.nome == 'Café',
  ),
);

Finder _acaoDoCafe(double preco, IconData icone) =>
    find.descendant(of: _cafeComPreco(preco), matching: find.byIcon(icone));

Finder _totalExibido(double total) =>
    find.text('💰 Total: ${_formatoMoeda.format(total)}');

Future<void> _abrirPesquisaDeCafe(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    const MaterialApp(
      home: ProdutosScreen(
        listaId: 1,
        nomeLocal: 'Mercado Central',
        nomeLista: 'Compras',
        tipoEstabelecimento: 'Mercado',
      ),
    ),
  );

  await _adicionarProduto(tester, 'Arroz', '1', '10,00');
  await _adicionarProduto(tester, 'Café', '2', '12,00');
  await _adicionarProduto(tester, 'Café', '3', '18,00');
  expect(find.text('Arroz'), findsOneWidget);

  await tester.tap(find.text('Pesquisar'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'Café');
  await tester.tap(find.text('Concluir'));
  await tester.pumpAndSettle();

  expect(find.text('Arroz'), findsNothing);
  expect(_cafeComPreco(12), findsOneWidget);
  expect(_cafeComPreco(18), findsOneWidget);
  expect(
    find.descendant(of: _cafeComPreco(12), matching: find.text('1')),
    findsOneWidget,
  );
  expect(
    find.descendant(of: _cafeComPreco(18), matching: find.text('2')),
    findsOneWidget,
  );
  expect(_totalExibido(88), findsOneWidget);
}

Future<void> _adicionarProduto(
  WidgetTester tester,
  String nome,
  String quantidade,
  String preco,
) async {
  await tester.tap(find.text('Digitar'));
  await tester.pumpAndSettle();
  await tester.enterText(_campo('Nome do Produto'), nome);
  await tester.enterText(_campo('Quantidade'), quantidade);
  await tester.enterText(_campo('Preço Unitário'), preco);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Adicionar'));
  await tester.pumpAndSettle();
}

Future<void> _conferirListaPersistida(
  List<(String, double, double)> produtosEsperados,
  double totalEsperado,
) async {
  ListasRepository.listasSalvas = [];
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  await ListasRepository.carregarListas();

  final lista = ListasRepository.listasSalvas.single;
  final produtos = (lista['produtos'] as List).cast<Map<String, dynamic>>();
  expect(
    produtos.map(
      (produto) => (produto['nome'], produto['preco'], produto['subtotal']),
    ),
    orderedEquals(produtosEsperados),
  );
  expect(lista['total'], totalEsperado);
}
