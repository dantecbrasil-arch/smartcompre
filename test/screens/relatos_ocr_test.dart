import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:smartcompre/data/catalogo/catalogo_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/main.dart';
import 'package:smartcompre/models/etiqueta_produto.dart';
import 'package:smartcompre/models/leitura_ocr.dart';
import 'package:smartcompre/models/opcao_preco.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';
import 'package:smartcompre/services/relatos_ocr.dart';

const _canal = MethodChannel('smartcompre/relatos_ocr');

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const scanner = MethodChannel(
    'dev.steenbakker.mobile_scanner/scanner/method',
  );
  const texto = MethodChannel('google_mlkit_text_recognizer');
  const foto = '/teste/recorte-etiqueta.jpg';
  const ean = '0123456789012';

  for (final caso in [
    (nome: 'único', lidos: [ean, ean], esperado: ean, falha: false),
    (nome: 'ausente', lidos: <String>[], esperado: null, falha: false),
    (
      nome: 'ambíguo',
      lidos: [ean, '7891234567895'],
      esperado: null,
      falha: false,
    ),
    (nome: 'falha do leitor', lidos: <String>[], esperado: null, falha: true),
  ]) {
    test('código ${caso.nome} mantém o OCR no mesmo recorte', () async {
      final canais = binding.defaultBinaryMessenger;
      final chamadasScanner = <MethodCall>[];
      canais.setMockMethodCallHandler(scanner, (chamada) async {
        chamadasScanner.add(chamada);
        if (caso.falha) throw PlatformException(code: 'BARCODE_ERROR');
        return {
          'data': [
            for (final lido in caso.lidos) {'format': 32, 'rawValue': lido},
          ],
        };
      });
      canais.setMockMethodCallHandler(texto, (chamada) async {
        if (chamada.method == 'vision#closeTextRecognizer') return null;
        expect(chamada.method, 'vision#startTextRecognizer');
        expect(chamada.arguments['imageData']['path'], foto);
        return {'text': 'PIMENTA\n6,32', 'blocks': <Object>[]};
      });
      addTearDown(() {
        canais.setMockMethodCallHandler(scanner, null);
        canais.setMockMethodCallHandler(texto, null);
      });

      final resultado = await DiagnosticoOcr.capturar(foto);

      expect(chamadasScanner.single.method, 'analyzeImage');
      expect(chamadasScanner.single.arguments['filePath'], foto);
      expect(resultado.codigoBarras, caso.esperado);
      expect(resultado.etiqueta.produto, 'PIMENTA');
      expect(resultado.etiqueta.total, 6.32);
      expect(resultado.falha, isNull);
    });
  }

  testWidgets('cadastro exibe o código lido sem preenchê-lo como produto', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final etiqueta = EtiquetaProduto(produto: 'PIMENTA', total: 6.32);
    await tester.pumpWidget(
      MaterialApp(
        home: CadastroItemScreen.daEtiqueta(
          etiqueta: etiqueta,
          diagnostico: DiagnosticoOcr(etiqueta: etiqueta, codigoBarras: ean),
          tipoEstabelecimento: 'Mercado',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Código de barras lido: $ean'), findsOneWidget);
    expect(find.text('PIMENTA'), findsOneWidget);
  });

  testWidgets('GTIN conhecido sinaliza divergência de embalagem', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await CatalogoRepository.instance.confirmarDescricaoPorGtin(
      '00012345000058',
      'Café 500 g',
    );
    final etiqueta = EtiquetaProduto(produto: 'Café 250 g', total: 10);
    await tester.pumpWidget(
      MaterialApp(
        home: CadastroItemScreen.daEtiqueta(
          etiqueta: etiqueta,
          diagnostico: DiagnosticoOcr(
            etiqueta: etiqueta,
            codigoBarras: '01234558',
            formatoCodigoBarras: BarcodeFormat.upcE,
          ),
          tipoEstabelecimento: 'Mercado',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Café 250 g'), findsOneWidget);
    expect(
      find.text('Confira produto e embalagem. Catálogo local: Café 500 g'),
      findsOneWidget,
    );
    expect(find.byType(CheckboxListTile), findsNothing);
  });

  for (final confirmar in [false, true]) {
    testWidgets('salvar cadastro com confirmação de GTIN: $confirmar', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final etiqueta = EtiquetaProduto(produto: 'Café 500 g', total: 10);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CadastroItemScreen.daEtiqueta(
                    etiqueta: etiqueta,
                    diagnostico: DiagnosticoOcr(
                      etiqueta: etiqueta,
                      codigoBarras: '01234558',
                      formatoCodigoBarras: BarcodeFormat.upcE,
                    ),
                    tipoEstabelecimento: 'Mercado',
                  ),
                ),
              ),
              child: const Text('Abrir cadastro'),
            ),
          ),
        ),
      );
      await _tocar(tester, find.text('Abrir cadastro'));
      final opcao = find.byType(CheckboxListTile);
      expect(tester.widget<CheckboxListTile>(opcao).value, isFalse);
      if (confirmar) await _tocar(tester, opcao);
      await _tocar(tester, find.text('Salvar'));

      expect(find.text('Abrir cadastro'), findsOneWidget);
      expect(
        await CatalogoRepository.instance.buscarDescricaoPorGtin(
          '00012345000058',
        ),
        confirmar ? 'Café 500 g' : isNull,
      );
    });
  }

  late List<MethodCall> chamadas;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    chamadas = [];
  });

  void canalCom(WidgetTester tester, Object? Function(MethodCall) responder) {
    final mensageiro = tester.binding.defaultBinaryMessenger;
    mensageiro.setMockMethodCallHandler(_canal, (chamada) async {
      chamadas.add(chamada);
      return responder(chamada);
    });
    addTearDown(() => mensageiro.setMockMethodCallHandler(_canal, null));
  }

  const remoto = String.fromEnvironment('SC_OCR_ENDPOINT') != '';
  if (remoto) {
    for (final anexar in [true, false]) {
      testWidgets('um toque enfileira uma vez, recorte: $anexar', (
        tester,
      ) async {
        canalCom(
          tester,
          (m) => m.method == 'pendentes'
              ? <String>[]
              : {'id': 'relato-1', 'automatico': 'desligado'},
        );
        final recorte = anexar ? Uint8List.fromList([1, 2, 3]) : null;
        final d = DiagnosticoOcr(
          etiqueta: EtiquetaProduto(produto: '', requerRevisao: true),
          leitura: const LeituraOcr(''),
          recorte: recorte,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CadastroItemScreen.daEtiqueta(
              etiqueta: d.etiqueta,
              diagnostico: d,
              tipoEstabelecimento: 'Mercado',
            ),
          ),
        );
        await tester.pumpAndSettle();
        final botao = find.text('Relatar erro de leitura');
        await _tocar(tester, botao);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.textContaining('Envio pendente'), findsOneWidget);
        expect(find.text('Enviado'), findsNothing);
        await _tocar(tester, botao);
        final args =
            chamadas.where((m) => m.method == 'salvar').single.arguments as Map;
        expect(args['enviarEquipe'], true);
        expect(args.containsKey('recorte'), anexar);
        if (anexar) expect(args['recorte'], recorte);
        await _tocar(tester, find.text('Salvar'));
        expect(chamadas.where((m) => m.method == 'salvar'), hasLength(1));
        await tester.enterText(find.byType(TextField).first, 'Batata 400g');
        await tester.enterText(find.byType(TextField).last, '15,45');
        await tester.pumpAndSettle();
        await _tocar(tester, find.text('Salvar'));
        final registros = chamadas.where((m) => m.method == 'salvar').toList();
        expect(registros, hasLength(2));
        final segundo = registros.last.arguments as Map;
        expect(segundo.containsKey('recorte'), isFalse);
        expect(segundo['enviarEquipe'], isTrue);
        final finalizado = segundo['relato'] as Map;
        final campos = finalizado['camposConferidos'] as Map;
        expect(campos['relatoOriginalId'], 'relato-1');
        expect(campos['nome'], 'Batata 400g');
        expect(campos['subtotal'], 15.45);
        expect((finalizado['resultadoOriginal'] as Map)['nome'], '');
      });
    }
  }
  if (!remoto) {
    testWidgets(
      'relato incompleto sem digitação nem compra, com recorte em um toque',
      (tester) async {
        canalCom(tester, (_) => {'id': 'relato-1', 'automatico': 'falhou'});
        final recorte = Uint8List.fromList([1, 2, 3]);
        final diagnostico = DiagnosticoOcr(
          etiqueta: EtiquetaProduto(produto: '', requerRevisao: true),
          leitura: const LeituraOcr('', linhas: []),
          recorte: recorte,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: CadastroItemScreen.daEtiqueta(
              etiqueta: diagnostico.etiqueta,
              diagnostico: diagnostico,
              tipoEstabelecimento: 'Mercado',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(chamadas, isEmpty);
        await _tocar(tester, find.text('Relatar erro de leitura'));
        expect(find.byType(AlertDialog), findsNothing);
        expect(chamadas.single.method, 'salvar');
        expect(
          (chamadas.single.arguments as Map).containsKey('enviarEquipe'),
          isFalse,
        );
        expect(find.textContaining('Use a exportação manual'), findsOneWidget);
        expect(find.text('Salvar').hitTestable(), findsOneWidget);
        expect((chamadas.last.arguments as Map)['recorte'], recorte);
      },
    );
  }
  test('payload preserva leitura original, posições, releitura e correção', () {
    const pos = Rect.fromLTRB(1, 2, 3, 4);
    final rel = DiagnosticoOcr(
      etiqueta: EtiquetaProduto(
        produto: 'Batata',
        opcoesPreco: [
          const OpcaoPreco(
            descricao: 'ATACADO',
            valor: 13.90,
            minimoSugerido: 3,
          ),
        ],
      ),
      leitura: const LeituraOcr(
        '03',
        linhas: [
          LinhaOcr('03', limites: pos, elementos: [ElementoOcr('03', pos)]),
        ],
      ),
      releitura: const LeituraOcr('03 UNIDADES'),
      regiaoReleitura: pos,
    ).paraRelato({'nome': 'Batata corrigida', 'minimoAtacadoConfirmado': 3});
    expect(rel['regiaoReleitura'], [1, 2, 3, 4]);
    expect(rel['leitura'], {
      'texto': '03',
      'linhas': [
        {
          'texto': '03',
          'posicao': [1, 2, 3, 4],
          'elementos': [
            {
              'texto': '03',
              'posicao': [1, 2, 3, 4],
            },
          ],
        },
      ],
    });
    expect((rel['releitura'] as Map)['texto'], '03 UNIDADES');
    final original = rel['resultadoOriginal'] as Map;
    expect(original['nome'], 'Batata');
    expect((original['opcoes'] as List).single['minimoSugerido'], 3);
    expect((rel['camposConferidos'] as Map)['nome'], 'Batata corrigida');
  });

  testWidgets(
    'início confirma vínculo, desliga e permite cancelar exportação',
    (tester) async {
      var vinculada = false;
      canalCom(
        tester,
        (chamada) => switch (chamada.method) {
          'pendentes' => <String>[],
          'pastaVinculada' => vinculada,
          'vincularPasta' => (vinculada = true) ? 'vinculado' : 'cancelado',
          'desvincularPasta' => !(vinculada = false),
          _ => 'cancelado',
        },
      );
      await tester.pumpWidget(const SmartCompreApp());
      expect(find.text('1.0.6 (15)'), findsOneWidget);
      final pasta = find.widgetWithText(
        TextButton,
        'Pasta automática dos relatos',
      );
      await _tocar(tester, pasta);
      await _tocar(tester, find.text('Cancelar'));
      expect(chamadas.map((c) => c.method), [
        if (remoto) 'pendentes',
        'pastaVinculada',
      ]);
      await _tocar(tester, pasta);
      await _tocar(tester, find.text('Escolher pasta'));
      expect(vinculada, isTrue);
      await _tocar(tester, pasta);
      await _tocar(tester, find.text('Desligar'));
      expect(vinculada, isFalse);
      await _tocar(tester, find.text('Exportar relatos ZIP'));
      expect(chamadas.map((c) => c.method), [
        if (remoto) 'pendentes',
        'pastaVinculada',
        'pastaVinculada',
        'vincularPasta',
        'pastaVinculada',
        'desvincularPasta',
        'exportar',
      ]);
    },
  );
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}
