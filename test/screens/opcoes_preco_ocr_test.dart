import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/item_compra.dart';
import 'package:smartcompre/models/opcao_preco.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';
import 'package:smartcompre/services/etiqueta_parser.dart';

const _etiqueta =
    'Batata Palha Amavita 400g Trad\n'
    'ATACADO 13,90 PASSAI CRED 13,90 VAREJO 15,45\n'
    'A PARTIR DE 03 UNIDADES\nCX15 208,50 AM3 41,70';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'sugere atacado no mínimo e retira o preço ao reduzir a quantidade',
    (tester) async {
      final resultado = await _abrir(tester, _etiqueta);
      expect(find.textContaining('A partir de 3 unidades'), findsOneWidget);
      expect(
        find.textContaining('Somente com cartão Passaí Cred'),
        findsOneWidget,
      );
      expect(_opcao(tester, 'ATACADO').enabled, isFalse);
      expect(_total(tester), isEmpty);

      await _tocar(tester, find.text('VAREJO'));
      await _tocar(tester, find.byIcon(Icons.add));
      expect(_opcao(tester, 'ATACADO').enabled, isFalse);
      await _tocar(tester, find.byIcon(Icons.add));
      expect(
        find.text('Atacado disponível para esta quantidade.'),
        findsOneWidget,
      );
      expect(_total(tester), '15.45');
      expect(find.text('Subtotal: R\$ 46,35'), findsOneWidget);

      await _tocar(tester, find.text('ATACADO'));
      expect(find.text('Subtotal: R\$ 41,70'), findsOneWidget);
      await _tocar(tester, find.byIcon(Icons.remove));
      expect(_total(tester), isEmpty);
      expect(_opcao(tester, 'ATACADO').enabled, isFalse);
      await _tocar(tester, find.text('Salvar'));
      expect(resultado.isCompleted, isFalse);

      await _tocar(tester, find.text('VAREJO'));
      await _tocar(tester, find.text('Salvar'));
      expect(resultado.isCompleted, isTrue);
      final item = (await resultado.future)!;
      expect(item.quantidade, 2);
      expect(item.precoKg, 15.45);
      expect(item.total, 30.90);
    },
  );

  testWidgets('cartão exige escolha e o valor continua editável', (
    tester,
  ) async {
    final resultado = await _abrir(tester, _etiqueta);
    await _tocar(tester, find.text('Salvar'));
    expect(resultado.isCompleted, isFalse);

    await _tocar(tester, find.text('PASSAI CRED'));
    expect(_opcao(tester, 'PASSAI CRED').selected, isTrue);
    expect(find.text('Subtotal: R\$ 13,90'), findsOneWidget);
    await tester.enterText(_campo('Total'), '14,45');
    await tester.pump();
    expect(_opcao(tester, 'PASSAI CRED').selected, isFalse);
    await _tocar(tester, find.text('Salvar'));
    expect(resultado.isCompleted, isTrue);
    expect((await resultado.future)!.total, 14.45);
  });

  for (final sugestao in [null, 3]) {
    testWidgets('exige confirmação para atacado com sugestão $sugestao', (
      tester,
    ) async {
      final resultado = await _abrirEtiqueta(
        tester,
        EtiquetaProduto(
          produto: 'Batata 400g',
          requerRevisao: true,
          opcoesPreco: [
            OpcaoPreco(
              descricao: 'ATACADO',
              valor: 13.90,
              minimoSugerido: sugestao,
            ),
            const OpcaoPreco(descricao: 'VAREJO', valor: 15.45),
          ],
        ),
      );
      await _tocar(tester, find.byIcon(Icons.add));
      await _tocar(tester, find.byIcon(Icons.add));
      expect(_opcao(tester, 'ATACADO').enabled, isFalse);
      await _tocar(tester, find.text('Conferir mínimo de atacado'));
      final campo = find.widgetWithText(TextFormField, 'Mínimo na etiqueta');
      expect(
        tester.widget<TextFormField>(campo).initialValue,
        sugestao?.toString() ?? '',
      );
      await _tocar(tester, find.text('Cancelar'));
      expect(_opcao(tester, 'ATACADO').enabled, isFalse);

      await _tocar(tester, find.text('Conferir mínimo de atacado'));
      if (sugestao == null) {
        await _tocar(tester, find.text('Confirmar mínimo'));
        expect(
          find.text('Informe uma quantidade inteira positiva.'),
          findsOneWidget,
        );
        await tester.enterText(campo, '3');
      }
      await _tocar(tester, find.text('Confirmar mínimo'));
      expect(_opcao(tester, 'ATACADO').enabled, isTrue);
      expect(_total(tester), isEmpty);
      await _tocar(tester, find.text('ATACADO'));
      expect(find.text('Subtotal: R\$ 41,70'), findsOneWidget);
      await _tocar(tester, find.byIcon(Icons.remove));
      expect(_opcao(tester, 'ATACADO').enabled, isFalse);
      expect(_total(tester), isEmpty);
      await _tocar(tester, find.text('Salvar'));
      expect(resultado.isCompleted, isFalse);
      await _tocar(tester, find.text('VAREJO'));
      await _tocar(tester, find.text('Salvar'));
      expect((await resultado.future)!.total, 30.90);
    });
  }

  testWidgets('preço ambíguo exige revisão e pode ser preenchido manualmente', (
    tester,
  ) async {
    final resultado = await _abrir(tester, 'Produto 400g\n13,90\n15,45');
    expect(
      find.text('Confira a leitura e complete os dados antes de salvar.'),
      findsOneWidget,
    );
    expect(_total(tester), isEmpty);
    await _tocar(tester, find.text('Salvar'));
    expect(resultado.isCompleted, isFalse);
    await tester.enterText(_campo('Total'), '15,45');
    await _tocar(tester, find.text('Salvar'));
    expect(resultado.isCompleted, isTrue);
    expect((await resultado.future)!.total, 15.45);
  });

  testWidgets('granel exige peso manual e usa o preço por kg lido', (
    tester,
  ) async {
    final resultado = await _abrir(tester, 'OFERTA PEPINO COMUM\n4,98 KG');
    expect(_total(tester), isEmpty);
    await _tocar(tester, find.text('Salvar'));
    expect(find.text('Peso obrigatório'), findsOneWidget);
    expect(resultado.isCompleted, isFalse);
    await tester.enterText(_campo('Peso por embalagem (kg)'), '1,50');
    await _tocar(tester, find.text('Salvar'));
    expect(resultado.isCompleted, isTrue);
    final item = (await resultado.future)!;
    expect(item.precoKg, 4.98);
    expect(item.total, 7.47);
  });
}

Future<Completer<ItemCompra?>> _abrir(WidgetTester tester, String texto) =>
    _abrirEtiqueta(tester, EtiquetaParser.extrair(texto));

Future<Completer<ItemCompra?>> _abrirEtiqueta(
  WidgetTester tester,
  EtiquetaProduto etiqueta,
) async {
  tester.view.physicalSize = const Size(800, 1080);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final navegador = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(navigatorKey: navegador, home: const Scaffold()),
  );
  final resultado = Completer<ItemCompra?>();
  unawaited(
    navegador.currentState!
        .push<ItemCompra>(
          MaterialPageRoute(
            builder: (_) => CadastroItemScreen.daEtiqueta(
              etiqueta: etiqueta,
              tipoEstabelecimento: 'Mercado',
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

String _total(WidgetTester tester) =>
    tester.widget<TextField>(_campo('Total')).controller!.text;

ListTile _opcao(WidgetTester tester, String titulo) =>
    tester.widget<ListTile>(find.widgetWithText(ListTile, titulo));

Future<void> _tocar(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
