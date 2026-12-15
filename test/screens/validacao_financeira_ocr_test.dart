import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/data/catalogo/catalogo_repository.dart';
import 'package:smartcompre/models/item_compra.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';

const _peso = 'Peso por embalagem (kg)';
const _preco = 'Preço/Kg';
const _tituloAlerta = '⚠️ Possível erro de leitura';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CatalogoRepository.instance.limparCatalogo();
  });

  testWidgets('Corrigir volta à edição e o alerta mostra o OCR original', (
    tester,
  ) async {
    final resultado = await _abrirCadastro(tester, totalOcr: 8);
    await tester.enterText(_campo('Total'), '99,99');
    await _tocar(tester, find.text('Salvar'));

    expect(find.textContaining('Peso por embalagem: 0,316 kg'), findsOneWidget);
    expect(find.textContaining('Preço/kg: R\$ 19,99'), findsOneWidget);
    expect(
      find.textContaining('Total original do OCR: R\$ 8,00'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Valor calculado por embalagem: R\$ 6,32'),
      findsOneWidget,
    );
    await _tocar(tester, find.text('Corrigir'));
    expect(resultado.isCompleted, isFalse);
    expect(CatalogoRepository.instance.listarProdutos(), isEmpty);

    await tester.enterText(_campo(_preco), '25,00');
    await _tocar(tester, find.text('Salvar'));

    expect(find.text(_tituloAlerta), findsNothing);
    expect(resultado.isCompleted, isTrue);
    expect((await resultado.future)!.total, 7.90);
  });

  testWidgets(
    'confirma o valor por embalagem e salva uma vez pela quantidade',
    (tester) async {
      final resultado = await _abrirCadastro(tester, totalOcr: 8);
      await _tocar(tester, find.byIcon(Icons.add));
      await _tocar(tester, find.byIcon(Icons.add));
      expect(find.text('Subtotal: R\$ 18,96'), findsOneWidget);

      await _tocar(tester, find.text('Salvar'));
      expect(
        find.textContaining('Valor calculado por embalagem: R\$ 6,32'),
        findsOneWidget,
      );
      expect(resultado.isCompleted, isFalse);
      expect(CatalogoRepository.instance.listarProdutos(), isEmpty);
    final confirmar = tester.getCenter(find.text('Usar valor calculado'));
    await tester.tapAt(confirmar);
    await tester.tapAt(confirmar);
    await tester.pumpAndSettle();

      expect(find.text('Lista de compras'), findsOneWidget);
      expect(resultado.isCompleted, isTrue);
      final item = (await resultado.future)!;
      expect(item.quantidade, 3);
      expect(item.precoKg, 19.99);
      expect(item.peso, 0.316);
      expect(item.total, 18.96);
      expect(CatalogoRepository.instance.listarProdutos(), hasLength(1));
    },
  );

  testWidgets('Voltar cancela o alerta e o cadastro sem gravar', (
    tester,
  ) async {
    final resultado = await _abrirCadastro(tester, totalOcr: 8);
    await _tocar(tester, find.text('Salvar'));
    expect(find.text(_tituloAlerta), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_tituloAlerta), findsNothing);
    expect(resultado.isCompleted, isFalse);
    expect(CatalogoRepository.instance.listarProdutos(), isEmpty);

    await _tocar(tester, find.text('Salvar'));
    expect(find.text(_tituloAlerta), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(resultado.isCompleted, isTrue);
    expect(await resultado.future, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('catalogo_produtos'), isFalse);
  });

  testWidgets('diferença de R\$ 1,00 por embalagem salva sem alerta', (
    tester,
  ) async {
    final resultado = await _abrirCadastro(tester, totalOcr: 7.32);
    await _tocar(tester, find.byIcon(Icons.add));
    await _tocar(tester, find.text('Salvar'));

    expect(find.text(_tituloAlerta), findsNothing);
    expect(resultado.isCompleted, isTrue);
    expect((await resultado.future)!.total, 12.64);
  });

  testWidgets('diferença de R\$ 1,01 mantém alerta com Total apagado', (
    tester,
  ) async {
    final resultado = await _abrirCadastro(tester, totalOcr: 7.33);
    await tester.enterText(_campo('Total'), '');
    await _tocar(tester, find.text('Salvar'));

    expect(find.text(_tituloAlerta), findsOneWidget);
    expect(
      find.textContaining('Total original do OCR: R\$ 7,33'),
      findsOneWidget,
    );
    expect(resultado.isCompleted, isFalse);
    await _tocar(tester, find.text('Usar valor calculado'));
    expect(resultado.isCompleted, isTrue);
    expect((await resultado.future)!.total, 6.32);
  });

  for (final totalOcr in [null, 0.0, -1.0, double.nan, double.infinity]) {
    testWidgets('OCR original ausente ou inválido ($totalOcr) permite salvar', (
      tester,
    ) async {
      final resultado = await _abrirCadastro(tester, totalOcr: totalOcr);
      await tester.enterText(_campo('Total'), '99,99');
      await _tocar(tester, find.text('Salvar'));

      expect(find.text(_tituloAlerta), findsNothing);
      expect(resultado.isCompleted, isTrue);
      expect((await resultado.future)!.total, 6.32);
    });
  }

  testWidgets('valida peso e preço/kg e permite corrigir para pacote', (
    tester,
  ) async {
    final resultado = await _abrirCadastro(tester, totalOcr: 8);
    await _tocar(tester, find.text('Salvar'));
    await _tocar(tester, find.text('Corrigir'));

    await tester.enterText(_campo(_peso), '');
    await _tocar(tester, find.text('Salvar'));
    expect(find.text('Peso obrigatório'), findsOneWidget);
    expect(find.text(_tituloAlerta), findsNothing);
    expect(resultado.isCompleted, isFalse);

    await tester.enterText(_campo(_peso), '0,316');
    await tester.enterText(_campo(_preco), '');
    await _tocar(tester, find.text('Salvar'));
    expect(find.text('Preço/Kg obrigatório'), findsOneWidget);
    expect(find.text(_tituloAlerta), findsNothing);
    expect(resultado.isCompleted, isFalse);

    await _tocar(tester, find.text('Por unidade'));
    expect(_campo(_peso), findsNothing);
    expect(_campo(_preco), findsNothing);
    await tester.enterText(_campo('Total'), '8,50');
    await _tocar(tester, find.byIcon(Icons.add));
    await _tocar(tester, find.text('Salvar'));
    expect(resultado.isCompleted, isTrue);
    final item = (await resultado.future)!;
    expect(item.peso, 0);
    expect(item.precoKg, 8.50);
    expect(item.total, 17);
  });
}

Future<Completer<ItemCompra?>> _abrirCadastro(
  WidgetTester tester, {
  required double? totalOcr,
}) async {
  tester.view.physicalSize = const Size(800, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final navegador = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navegador,
      home: const Scaffold(body: Text('Lista de compras')),
    ),
  );
  final resultado = Completer<ItemCompra?>();
  unawaited(
    navegador.currentState!
        .push<ItemCompra>(
          MaterialPageRoute(
            builder: (_) => CadastroItemScreen(
              produto: 'Pimenta',
              tipoEstabelecimento: 'Mercado',
              peso: 0.316,
              precoKg: 19.99,
              total: totalOcr,
            ),
          ),
        )
        .then(resultado.complete),
  );
  await tester.pumpAndSettle();
  return resultado;
}

Finder _campo(String rotulo) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == rotulo,
);

Future<void> _tocar(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
