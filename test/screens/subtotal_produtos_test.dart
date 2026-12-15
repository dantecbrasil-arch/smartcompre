import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/data/listas_repository.dart';
import 'package:smartcompre/models/item_compra.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';
import 'package:smartcompre/screens/camera_screen.dart';
import 'package:smartcompre/screens/detalhe_lista_screen.dart';
import 'package:smartcompre/screens/produtos_screen.dart';

const _peso = 'Peso por embalagem (kg)';

void main() {
  late Map<String, dynamic> lista;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    lista = {
      'id': 1,
      'nomeLista': 'Compras',
      'nomeLocal': 'Mercado Central',
      'tipo': 'Mercado',
      'produtos': <Map<String, dynamic>>[],
      'total': 0.0,
    };
    ListasRepository.listasSalvas = [lista];
  });

  tearDown(() => ListasRepository.listasSalvas = []);

  for (final detalhe in [false, true]) {
    testWidgets(
      '${detalhe ? 'DetalheLista' : 'Produtos'} inclui, edita e persiste o subtotal',
      (tester) async {
        await _abrir(
          tester,
          detalhe
              ? DetalheListaScreen(lista: lista)
              : const ProdutosScreen(
                  listaId: 1,
                  nomeLocal: 'Mercado Central',
                  nomeLista: 'Compras',
                  tipoEstabelecimento: 'Mercado',
                ),
        );
        final salvarInclusao = detalhe ? 'Salvar' : 'Adicionar';
        final salvarEdicao = detalhe ? 'Salvar' : 'Salvar Alterações';

        await _tocar(tester, find.text('Digitar'));
        await tester.enterText(
          _campo(detalhe ? 'Nome' : 'Nome do Produto'),
          'Queijo',
        );
        await tester.enterText(_campo(_peso), '1,5');
        await tester.enterText(_campo('Quantidade'), '1');
        await tester.enterText(
          _campo(detalhe ? 'Preço' : 'Preço Unitário'),
          '20,00',
        );
        await _tocar(tester, find.text(salvarInclusao));
        expect(lista['total'], 30);

        // Simula um registro que já veio salvo com o cálculo antigo.
        final produto =
            (lista['produtos'] as List).single as Map<String, dynamic>;
        produto['quantidade'] = 2;
        await _tocar(tester, find.byIcon(Icons.edit).first);
        await tester.enterText(
          _campo(detalhe ? 'Nome' : 'Nome do Produto'),
          'Queijo Minas',
        );
        await _tocar(tester, find.text(salvarEdicao));
        final historico = await _listaPersistida();
        expect((historico['produtos'] as List).single['nome'], 'Queijo Minas');
        expect((historico['produtos'] as List).single['subtotal'], 30);

        await _tocar(tester, find.byIcon(Icons.edit).first);
        await tester.enterText(_campo('Quantidade'), '3');
        await _tocar(tester, find.text(salvarEdicao));
        var salvo = await _listaPersistida();
        expect(salvo['total'], 90);

        await _tocar(tester, find.byIcon(Icons.edit).first);
        await tester.enterText(_campo('Quantidade'), '2');
        await _tocar(tester, find.text(salvarEdicao));
        salvo = await _listaPersistida();
        expect((salvo['produtos'] as List).single['subtotal'], 60);
        expect(salvo['total'], 60);
      },
    );
  }

  testWidgets('abrir uma lista antiga preserva os dados e o subtotal', (
    tester,
  ) async {
    lista['produtos'] = [
      {
        'nome': 'Queijo',
        'categoria': 'Outros',
        'peso': 1.5,
        'quantidade': 2,
        'preco': 20.0,
        'subtotal': 30.0,
      },
    ];
    lista['total'] = 30.0;
    await ListasRepository.salvarListas();
    final prefs = await SharedPreferences.getInstance();
    final original = prefs.getString('listas_salvas');

    ListasRepository.listasSalvas = [];
    await ListasRepository.carregarListas();
    final salva = ListasRepository.listasSalvas.single;
    await _abrir(tester, DetalheListaScreen(lista: salva));

    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$ ');
    expect(find.text(moeda.format(30)), findsOneWidget);
    expect(prefs.getString('listas_salvas'), original);
  });

  testWidgets('câmera mantém validação por embalagem e persiste o subtotal', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    await _abrir(tester, DetalheListaScreen(lista: lista), nav: nav);
    await tester.tap(find.text('Capturar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CameraScreen), findsOneWidget);

    // Entrega o resultado do OCR à tela de confirmação sem usar a câmera física.
    nav.currentState!
        .push<ItemCompra>(
          MaterialPageRoute(
            builder: (_) => const CadastroItemScreen(
              produto: 'Farinha',
              tipoEstabelecimento: 'Mercado',
              peso: 1.5,
              precoKg: 20,
              total: 30,
            ),
          ),
        )
        .then((item) => nav.currentState!.pop(item));
    await tester.pumpAndSettle();
    expect(find.text('Subtotal: R\$ 30,00'), findsOneWidget);
    await _tocar(tester, find.byIcon(Icons.add));
    expect(find.text('Subtotal: R\$ 60,00'), findsOneWidget);

    await tester.enterText(_campo(_peso), '1,51');
    await tester.pump();
    expect(find.text('Subtotal: R\$ 60,40'), findsOneWidget);
    await tester.enterText(_campo('Preço/Kg'), '20,10');
    await tester.pump();
    expect(find.text('Subtotal: R\$ 60,70'), findsOneWidget);

    await _tocar(tester, find.text('Salvar'));
    final salva = await _listaPersistida();
    final produto = (salva['produtos'] as List).single;
    expect(produto['peso'], 1.51);
    expect(produto['quantidade'], 2);
    expect(produto['preco'], 20.10);
    expect(produto['subtotal'], 60.70);
    expect(salva['total'], 60.70);
  });

  testWidgets('câmera permite corrigir OCR para venda por pacote', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    await _abrir(tester, const Scaffold(), nav: nav);
    final resultado = nav.currentState!.push<ItemCompra>(
      MaterialPageRoute(
        builder: (_) => const CadastroItemScreen(
          produto: 'Pacote fechado 1,5 kg',
          tipoEstabelecimento: 'Mercado',
          peso: 1.5,
          precoKg: 20,
          total: 17.9,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tocar(tester, find.byIcon(Icons.add));
    await _tocar(tester, find.text('Salvar'));
    expect(find.textContaining('Possível erro de leitura'), findsOneWidget);
    await _tocar(tester, find.text('Corrigir'));

    await _tocar(tester, find.text('Por unidade'));
    expect(_campo(_peso), findsNothing);
    expect(_campo('Preço/Kg'), findsNothing);
    await tester.enterText(_campo('Total'), '18,50');
    await tester.pump();
    expect(find.text('Subtotal: R\$ 37,00'), findsOneWidget);

    await _tocar(tester, find.text('Salvar'));
    final item = (await resultado)!;
    expect(item.produto, 'Pacote fechado 1,5 kg');
    expect(item.peso, 0);
    expect(item.precoKg, 18.50);
    expect(item.total, 37);
  });
}

Finder _campo(String rotulo) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == rotulo,
);

Future<void> _abrir(
  WidgetTester tester,
  Widget tela, {
  GlobalKey<NavigatorState>? nav,
}) async {
  tester.view.physicalSize = const Size(800, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: tela, navigatorKey: nav));
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<Map<String, dynamic>> _listaPersistida() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final listas = jsonDecode(prefs.getString('listas_salvas')!) as List;
  return listas.single as Map<String, dynamic>;
}
