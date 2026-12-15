import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/core/constants/categorias_por_tipo.dart';
import 'package:smartcompre/data/catalogo/base_mercado.dart';
import 'package:smartcompre/data/catalogo/catalogo_repository.dart';
import 'package:smartcompre/data/catalogo/produto_catalogo.dart';
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/gtin.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';
import 'package:smartcompre/services/relatos_ocr.dart';

Future<void> abrir(WidgetTester tester, String nome, {String? codigo}) async {
  final etiqueta = EtiquetaProduto(produto: nome, total: 7.50, moeda: 'BRL');
  await tester.pumpWidget(
    MaterialApp(
      home: CadastroItemScreen.daEtiqueta(
        etiqueta: etiqueta,
        tipoEstabelecimento: 'Mercado',
        diagnostico: DiagnosticoOcr(
          etiqueta: etiqueta,
          codigoBarras: codigo,
          formatoCodigoBarras: codigo == null ? null : BarcodeFormat.ean13,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String? selecionada(WidgetTester tester) => tester
    .widget<DropdownButton<String>>(find.byType(DropdownButton<String>).first)
    .value;

void main() {
  testWidgets('código conhecido sugere o setor para texto incompleto', (
    t,
  ) async {
    await abrir(t, 'REFR XYZ', codigo: '7894900011517');
    expect(selecionada(t), 'Bebidas');
    expect(find.text('REFR XYZ'), findsOneWidget);
  });
  testWidgets('dígito inválido não preenche dados', (t) async {
    await abrir(t, '', codigo: '7894900011518');
    expect(selecionada(t), 'Outros');
    expect(find.textContaining('Base do SmartCompre'), findsNothing);
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CatalogoRepository.instance.carregarCatalogo();
  });
  test('todas as embalagens passam no dígito e correspondem ao setor', () {
    for (final item in BaseMercado.embalagens.entries) {
      expect(
        Gtin.ler(item.key.substring(1), BarcodeFormat.ean13).chave,
        item.key,
        reason: item.value.nome,
      );
      expect(
        BaseMercado.categoria(item.value.nome, 'Mercado'),
        item.value.categoria,
        reason: item.value.nome,
      );
    }
  });
  test('todos os termos usam categorias de Mercado e funcionam isolados', () {
    for (final setor in BaseMercado.termos.entries) {
      expect(CategoriasPorTipo.obter('Mercado'), contains(setor.key));
      for (final nome in setor.value) {
        expect(BaseMercado.categoria(nome, 'Mercado'), setor.key, reason: nome);
      }
    }
  });
  for (final entry in <String, String?>{
    'ARROZ TIPO 1 5KG': 'Mercearia',
    'FEIJAO CARIOCA': 'Mercearia',
    'ACUCAR CRISTAL': 'Mercearia',
    'PIMENTA DEDO-DE-MOÇA KG': 'Hortifruti',
    'PIMENTA-DO-REINO': 'Mercearia',
    'MOLHO DE PIMENTA': 'Mercearia',
    'SABONETE 4X90G': 'Higiene',
    'SABAO EM PO': 'Limpeza',
    'COCA-COLA SEM AÇÚCAR 2 L': 'Bebidas',
    'LEITE DE COCO': 'Mercearia',
    'LEITE INTEGRAL': 'Laticínios',
    'BATATA PALHA': 'Mercearia',
    'SALSICHA': 'Frios',
    'MANGASPORT': null,
    'SEM ACUCAR': null,
    'ZZZ 500G': null,
  }.entries) {
    test('setor de ${entry.key}', () {
      expect(BaseMercado.categoria(entry.key, 'Mercado'), entry.value);
      expect(BaseMercado.categoria(entry.key, 'Farmacia'), isNull);
    });
  }
  testWidgets('GTIN completa nome ausente sem alterar preço', (t) async {
    await abrir(t, '', codigo: '7894900011517');
    expect(find.text('Coca-Cola Original PET 2 L'), findsOneWidget);
    expect(selecionada(t), 'Bebidas');
    expect(find.text('7.5'), findsOneWidget);
  });
  testWidgets('conflito mantém OCR até escolher a embalagem', (t) async {
    await abrir(t, 'Arroz 1 kg', codigo: '7894900011517');
    expect(selecionada(t), 'Mercearia');
    expect(find.text('Arroz 1 kg'), findsOneWidget);
    final botao = find.text('Conferir embalagem e usar este nome');
    await t.ensureVisible(botao);
    await t.tap(botao);
    await t.pumpAndSettle();
    expect(selecionada(t), 'Bebidas');
  });
  testWidgets('descrição confirmada e categoria pessoal prevalecem', (t) async {
    await CatalogoRepository.instance.confirmarDescricaoPorGtin(
      '07894900011517',
      'Minha bebida',
    );
    await CatalogoRepository.instance.salvarProduto(
      ProdutoCatalogo(
        nome: 'Coca-Cola 2 L',
        categoria: 'Festa',
        tipoEstabelecimento: 'Mercado',
      ),
    );
    await abrir(t, 'Coca-Cola 2 L', codigo: '7894900011517');
    expect(find.textContaining('Minha bebida'), findsOneWidget);
    expect(find.textContaining('Base do SmartCompre'), findsNothing);
    expect(selecionada(t), 'Festa');
  });
  testWidgets('edição do nome corrige o setor até uma escolha manual', (
    t,
  ) async {
    await abrir(t, 'Pimenta');
    expect(selecionada(t), 'Hortifruti');
    await t.enterText(find.byType(TextField).first, 'Sabonete');
    await t.pumpAndSettle();
    expect(selecionada(t), 'Higiene');
    await t.tap(find.byType(DropdownButton<String>).first);
    await t.pumpAndSettle();
    await t.tap(find.text('Hortifruti').last);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Arroz');
    await t.pumpAndSettle();
    expect(selecionada(t), 'Hortifruti');
  });
}
