import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/item_compra.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';
import 'package:smartcompre/services/etiqueta_parser.dart';
import 'package:smartcompre/widgets/publicidade_simulada.dart';

const _peso = 'Peso por embalagem (kg)';
const _preco = 'Preço/Kg';
final _salvar = find.widgetWithText(ElevatedButton, 'Salvar');
final _subtotal = find.textContaining('Subtotal:');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('G62 com faixa comporta três preços e rodapé sem rolar', (
    tester,
  ) async {
    final resultado = await _abrir(tester, const Size(432, 960));
    final faixa = find.ancestor(
      of: find.text('Publicidade simulada'),
      matching: find.byWidgetPredicate((w) => w is SizedBox && w.height == 50),
    );
    expect(tester.getSize(faixa).height, 50);
    expect(tester.getTopLeft(find.byType(AppBar)).dy, 74);
    for (final descricao in ['ATACADO', 'PASSAI CRED', 'VAREJO']) {
      expect(find.text(descricao).hitTestable(), findsOneWidget);
    }
    expect(find.textContaining('A partir de 3 unidades'), findsOneWidget);
    final atacado = find.widgetWithText(ListTile, 'ATACADO');
    final modalidade = find.descendant(
      of: atacado,
      matching: find.text('ATACADO'),
    );
    final preco = find.descendant(
      of: atacado,
      matching: find.text('R\$ 13,90'),
    );
    final condicao = find.descendant(
      of: atacado,
      matching: find.text('A partir de 3 unidades'),
    );
    expect(tester.widget<Text>(modalidade).style?.fontSize, 16);
    expect(tester.widget<Text>(preco).style?.fontSize, 20);
    expect(tester.widget<Text>(preco).style?.fontWeight, FontWeight.bold);
    expect(tester.widget<Text>(condicao).style?.fontSize, 14);
    expect(
      tester.getTopLeft(condicao).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(preco).dy),
    );
    expect(tester.widget<Text>(_subtotal).style?.fontSize, 20);
    expect(tester.widget<Text>(_subtotal).style?.fontWeight, FontWeight.bold);
    final salvar = tester.widget<ElevatedButton>(_salvar);
    expect(salvar.style?.backgroundColor?.resolve({}), const Color(0xFF176B3A));
    expect(salvar.style?.foregroundColor?.resolve({}), Colors.white);
    expect(
      find.descendant(of: _salvar, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    expect(
      find.textContaining('Somente com cartão Passaí Cred'),
      findsOneWidget,
    );
    expect(_campo(_peso), findsNothing);
    expect(_campo(_preco), findsNothing);
    final rolagem = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(rolagem.position.maxScrollExtent, 0);

    final aumentar = find.byTooltip('Aumentar quantidade');
    expect(
      tester.getCenter(aumentar).dx,
      lessThan(tester.getCenter(_salvar).dx),
    );
    expect(
      tester.getCenter(aumentar).dy,
      closeTo(tester.getCenter(_salvar).dy, 1),
    );
    await _tocar(tester, find.text('VAREJO'));
    await _tocar(tester, aumentar);
    await _tocar(tester, aumentar);
    expect(
      find.text('Atacado disponível para esta quantidade.'),
      findsOneWidget,
    );
    await _tocar(tester, find.text('ATACADO'));
    expect(
      find.widgetWithText(ListTile, 'ATACADO').evaluate().single.widget,
      isA<ListTile>().having((tile) => tile.selected, 'selecionado', true),
    );
    expect(find.text('Subtotal: R\$ 41,70'), findsOneWidget);
    expect(_salvar.hitTestable(), findsOneWidget);
    const nomeLongo =
        'Batata palha extrafina crocante sem tempero edição econômica de quatrocentos gramas';
    expect(tester.widget<TextField>(_campo('Produto')).maxLines, 2);
    await tester.enterText(_campo('Produto'), nomeLongo);
    await tester.pumpAndSettle();
    await _tocar(tester, _salvar);
    final item = (await resultado.future)!;
    expect(item.total, 41.70);
    expect(item.produto, nomeLongo);
  });

  testWidgets(
    'alternância separa os valores e mantém a referência OCR por kg',
    (tester) async {
      final resultado = await _abrir(
        tester,
        const Size(432, 960),
        etiqueta: EtiquetaProduto(
          produto: 'Pimenta',
          peso: 0.316,
          precoKg: 19.99,
          total: 8,
        ),
      );
      expect(find.text('Subtotal: R\$ 6,32'), findsOneWidget);
      await _tocar(tester, find.text('Por unidade'));
      expect(_campo(_peso), findsNothing);
      expect(_campo(_preco), findsNothing);
      expect(_texto(tester, 'Total'), isEmpty);
      await tester.enterText(_campo('Total'), '17,50');
      await tester.pump();
      expect(find.text('Subtotal: R\$ 17,50'), findsOneWidget);

      await _tocar(tester, find.text('Por kg'));
      expect(_texto(tester, _peso), '0.316');
      expect(_texto(tester, _preco), '19.99');
      expect(_texto(tester, 'Total'), '8.0');
      await tester.enterText(_campo(_preco), '20,00');
      await _tocar(tester, _salvar);
      expect(
        find.textContaining('Total original do OCR: R\$ 8,00'),
        findsOneWidget,
      );
      await _tocar(tester, find.text('Corrigir'));
      await _tocar(tester, find.text('Por unidade'));
      expect(_texto(tester, 'Total'), '17,50');
      await _tocar(tester, _salvar);
      final item = (await resultado.future)!;
      expect(item.peso, 0);
      expect(item.precoKg, 17.50);
      expect(item.total, 17.50);
    },
  );

  for (final (tamanho, teclado) in [
    (const Size(320, 568), 248.0),
    (const Size(640, 360), 200.0),
  ]) {
    testWidgets('rodapé permanece acessível com teclado em $tamanho', (
      tester,
    ) async {
      final resultado = await _abrir(tester, tamanho);
      await tester.enterText(_campo('Produto'), 'Batata corrigida');
      tester.view.viewInsets = FakeViewPadding(bottom: teclado);
      tester.view.padding = const FakeViewPadding(top: 24, left: 8, right: 8);
      await tester.pumpAndSettle();

      expect(_salvar.hitTestable(), findsOneWidget);
      expect(_subtotal.hitTestable(), findsOneWidget);
      final rodape = tester.getRect(_salvar);
      expect(rodape.bottom, lessThanOrEqualTo(tamanho.height - teclado));
      await tester.ensureVisible(_campo('Total'));
      await tester.pumpAndSettle();
      await tester.enterText(_campo('Total'), '15,45');
      await tester.pumpAndSettle();
      expect(tester.getRect(_salvar), rodape);
      expect(_salvar.hitTestable(), findsOneWidget);
      expect(find.text('Subtotal: R\$ 15,45'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _tocar(tester, _salvar);
      final item = (await resultado.future)!;
      expect(item.produto, 'Batata corrigida');
      expect(item.total, 15.45);
    });
  }
}

Future<Completer<ItemCompra?>> _abrir(
  WidgetTester tester,
  Size tamanho, {
  EtiquetaProduto? etiqueta,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = tamanho;
  tester.view.padding = const FakeViewPadding(
    top: 24,
    bottom: 16,
    left: 8,
    right: 8,
  );
  tester.view.viewPadding = tester.view.padding;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.view.resetPadding);

  final navegador = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navegador,
      builder: (_, child) => PublicidadeSimulada(premium: false, child: child!),
      home: const Scaffold(),
    ),
  );
  final resultado = Completer<ItemCompra?>();
  unawaited(
    navegador.currentState!
        .push<ItemCompra>(
          MaterialPageRoute(
            builder: (_) => CadastroItemScreen.daEtiqueta(
              etiqueta:
                  etiqueta ??
                  EtiquetaParser.extrair(
                    'Batata Palha Amavita 400g\nATACADO 13,90 PASSAI CRED 13,90 VAREJO 15,45\n'
                    'A PARTIR DE 03 UNIDADES',
                  ),
              tipoEstabelecimento: 'Mercado',
            ),
          ),
        )
        .then(resultado.complete),
  );
  await tester.pumpAndSettle();
  return resultado;
}

Finder _campo(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

String _texto(WidgetTester tester, String label) =>
    tester.widget<TextField>(_campo(label)).controller!.text;

Future<void> _tocar(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
