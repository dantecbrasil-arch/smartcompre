import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show SemanticsAction;

import 'package:camera/camera.dart';
// A implementação falsa usa a interface do plugin de câmera já instalado.
// ignore: depend_on_referenced_packages
import 'package:camera_platform_interface/camera_platform_interface.dart'
    as plataforma;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/data/listas_repository.dart';
import 'package:smartcompre/main.dart';
import 'package:smartcompre/screens/camera_screen.dart';
import 'package:smartcompre/screens/manual_usuario_screen.dart';
import 'package:smartcompre/screens/produtos_screen.dart';
import 'package:smartcompre/widgets/publicidade_simulada.dart';

final _faixa = find.text('Publicidade simulada');

void main() {
  setUp(() {
    ListasRepository.listasSalvas = [];
    SharedPreferences.setMockInitialValues({
      'estabelecimentos': jsonEncode([
        {
          'id': 'mercado-1',
          'nome': 'Mercado Central',
          'endereco': 'Rua Um, 10',
          'cidade': 'São Paulo',
          'tipo': 'Mercado',
        },
      ]),
    });
  });

  tearDown(() => ListasRepository.listasSalvas = []);

  testWidgets('faixa única após navegação real para o manual e de volta', (
    tester,
  ) async {
    _tela(tester, const Size(432, 960), escala: 2.5);
    _carregarManual(tester);
    await tester.pumpWidget(const SmartCompreApp());
    final navegador = tester.state<NavigatorState>(find.byType(Navigator));
    final elementoFaixa = tester.element(_faixa);
    await tester.enterText(_campo('Nome da Lista'), 'rascunho');
    await _tocar(tester, find.text('Ajuda / Manual do Usuário'));

    expect(find.byType(ManualUsuarioScreen), findsOneWidget);
    expect(find.text('SmartCompre — Manual do Usuário'), findsOneWidget);
    _conferirFaixa(tester);
    expect(tester.element(_faixa), same(elementoFaixa));
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)),
      same(navegador),
    );

    await _tocar(tester, find.byType(BackButton));
    expect(tester.element(_faixa), same(elementoFaixa));
    expect(
      tester.widget<TextField>(_campo('Nome da Lista')).controller!.text,
      'rascunho',
    );
    _conferirFaixa(tester);
  });

  testWidgets('reserva 50 dp depois da área segura e expõe texto sem ação', (
    tester,
  ) async {
    _tela(tester, const Size(320, 568), esquerda: 32);
    await tester.pumpWidget(const SmartCompreApp());

    _conferirFaixa(tester);
    final tela = tester.element(find.byType(HomePage));
    expect(
      MediaQuery.paddingOf(tela),
      const EdgeInsets.only(left: 32, bottom: 16),
    );
    expect(MediaQuery.viewPaddingOf(tela).top, 0);
    expect(tester.getCenter(_faixa).dx, 176);
    final rotulo = find.bySemanticsLabel('Publicidade simulada');
    expect(rotulo, findsOneWidget);
    expect(
      tester
          .getSemantics(rotulo)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    _conferirFaixa(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('premium libera os 50 dp e preserva a rota que está aberta', (
    tester,
  ) async {
    _tela(tester, const Size(432, 960), escala: 2.5);
    _carregarManual(tester);
    await tester.pumpWidget(const SmartCompreApp());
    await _tocar(tester, find.text('Ajuda / Manual do Usuário'));
    final navegador = tester.state<NavigatorState>(find.byType(Navigator));
    final manual = tester.element(find.byType(ManualUsuarioScreen));
    final appBarGratuito = tester.getBottomLeft(find.byType(AppBar)).dy;

    await tester.pumpWidget(const SmartCompreApp(premium: true));
    await tester.pumpAndSettle();
    expect(_faixa, findsNothing);
    expect(tester.element(find.byType(ManualUsuarioScreen)), same(manual));
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)),
      same(navegador),
    );
    expect(tester.getBottomLeft(find.byType(AppBar)).dy, appBarGratuito - 50);
    expect(MediaQuery.paddingOf(manual).top, 24);

    await _tocar(tester, find.byType(BackButton));
    expect(find.byType(HomePage), findsOneWidget);
    expect(_faixa, findsNothing);
  });

  testWidgets('teclado na tela pequena preserva faixa e acesso aos campos', (
    tester,
  ) async {
    _tela(tester, const Size(320, 568));
    await tester.pumpWidget(const SmartCompreApp());
    await tester.enterText(_campo('Nome da Lista'), 'lista no teclado');
    tester.view.viewInsets = const FakeViewPadding(bottom: 235);
    tester.view.padding = const FakeViewPadding(top: 24);
    await tester.pumpAndSettle();
    await tester.ensureVisible(_campo('Nome da Lista'));
    await tester.pumpAndSettle();

    _conferirFaixa(tester);
    final campo = tester.element(_campo('Nome da Lista'));
    expect(MediaQuery.viewInsetsOf(campo).bottom, 0);
    expect(
      MediaQuery.viewInsetsOf(tester.element(find.byType(HomePage))).bottom,
      235,
    );
    expect(
      tester.getBottomLeft(_campo('Nome da Lista')).dy,
      lessThanOrEqualTo(568 - 235),
    );
    expect(
      tester.widget<TextField>(_campo('Nome da Lista')).controller!.text,
      'lista no teclado',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('abre produtos e a câmera simulada sem cobrir o quadro', (
    tester,
  ) async {
    _tela(tester, const Size(432, 960), escala: 2.5);
    final anterior = plataforma.CameraPlatform.instance;
    final camera = _CameraFalsa();
    plataforma.CameraPlatform.instance = camera;
    addTearDown(() async {
      plataforma.CameraPlatform.instance = anterior;
      await camera.orientacao.close();
    });

    await tester.pumpWidget(const SmartCompreApp());
    final faixa = tester.element(_faixa);
    await _tocar(tester, _campo('Estabelecimento'));
    await _tocar(tester, find.text('Mercado Central'));
    await tester.enterText(_campo('Nome da Lista'), 'lista da câmera');
    await tester.pump();
    await _tocar(tester, find.text('🛒 Criar Lista'));
    expect(find.byType(ProdutosScreen), findsOneWidget);
    expect(find.text('Espaço para Banner'), findsNothing);
    await _tocar(tester, find.text('Capturar'));
    expect(find.byType(CameraScreen), findsOneWidget);
    _conferirCamera(tester, proporcao: 9 / 16);

    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.padding = const FakeViewPadding(top: 60, left: 65, bottom: 40);
    tester.view.viewPadding = tester.view.padding;
    camera.orientacao.add(
      const plataforma.DeviceOrientationChangedEvent(
        DeviceOrientation.landscapeLeft,
      ),
    );
    await tester.pumpAndSettle();
    _conferirCamera(tester, proporcao: 16 / 9);

    tester.view.physicalSize = const Size(1420, 800);
    await tester.pumpAndSettle();
    _conferirCamera(tester, proporcao: 16 / 9);
    expect(tester.element(_faixa), same(faixa));
    expect(camera.inicializacoes, 1);

    await _tocar(tester, find.byType(BackButton));
    expect(find.byType(ProdutosScreen), findsOneWidget);
    expect(tester.element(_faixa), same(faixa));
    await _tocar(tester, find.text('Digitar'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(AlertDialog)).dy,
      greaterThanOrEqualTo(74),
    );
    expect(_faixa, findsOneWidget);
    await tester.ensureVisible(_campo('Nome do Produto'));
    await tester.enterText(_campo('Nome do Produto'), 'Produto em paisagem');
    await tester.pumpAndSettle();
    expect(find.text('Produto em paisagem'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _tela(
  WidgetTester tester,
  Size tamanho, {
  double escala = 1,
  double esquerda = 0,
}) {
  tester.view.devicePixelRatio = escala;
  tester.view.physicalSize = tamanho * escala;
  tester.view.padding = FakeViewPadding(
    top: 24 * escala,
    bottom: 16 * escala,
    left: esquerda * escala,
  );
  tester.view.viewPadding = tester.view.padding;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.view.resetViewInsets);
}

void _carregarManual(WidgetTester tester) {
  const caminho = 'docs/MANUAL_DO_USUARIO.md';
  final conteudo = ByteData.sublistView(File(caminho).readAsBytesSync());
  final mensageiro = tester.binding.defaultBinaryMessenger;
  rootBundle.evict(caminho);
  mensageiro.setMockMessageHandler('flutter/assets', (mensagem) async {
    final asset = const StringCodec().decodeMessage(mensagem);
    return asset == caminho ? conteudo : null;
  });
  addTearDown(() => rootBundle.evict(caminho));
}

Finder _campo(String rotulo) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == rotulo,
);

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void _conferirFaixa(WidgetTester tester) {
  expect(_faixa, findsOneWidget);
  final area = find.ancestor(
    of: _faixa,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is SizedBox && widget.height == PublicidadeSimulada.altura,
    ),
  );
  expect(tester.getTopLeft(area).dy, 24);
  expect(tester.getSize(area).height, 50);
  expect(tester.getTopLeft(find.byType(AppBar)).dy, 74);
}

void _conferirCamera(WidgetTester tester, {required double proporcao}) {
  _conferirFaixa(tester);
  final previa = tester.getRect(find.byType(CameraPreview));
  final quadro = tester.getRect(
    find.descendant(
      of: find.byType(CameraPreview),
      matching: find.byWidgetPredicate(
        (widget) => widget is DecoratedBox && widget.key is GlobalKey,
      ),
    ),
  );
  final botao = tester.getRect(find.byType(FloatingActionButton));
  expect(
    previa.top,
    greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy),
  );
  expect(previa.width / previa.height, closeTo(proporcao, .001));
  expect(
    previa.contains(quadro.topLeft) && previa.contains(quadro.bottomRight),
    isTrue,
  );
  expect(quadro.width, greaterThan(0));
  expect(previa.overlaps(botao), isFalse);
  expect(tester.takeException(), isNull);
}

class _CameraFalsa extends plataforma.CameraPlatform {
  final orientacao =
      StreamController<plataforma.DeviceOrientationChangedEvent>.broadcast();
  int inicializacoes = 0;

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'teste',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription camera,
    plataforma.MediaSettings? mediaSettings,
  ) async => 1;

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    inicializacoes++;
  }

  @override
  Stream<plataforma.CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(
        plataforma.CameraInitializedEvent(
          cameraId,
          1920,
          1080,
          ExposureMode.auto,
          true,
          FocusMode.auto,
          true,
        ),
      );

  @override
  Stream<plataforma.CameraErrorEvent> onCameraError(int cameraId) =>
      Stream.multi((_) {});

  @override
  Stream<plataforma.DeviceOrientationChangedEvent>
  onDeviceOrientationChanged() => orientacao.stream;

  @override
  Widget buildPreview(int cameraId) => const ColoredBox(color: Colors.black);

  @override
  Future<void> dispose(int cameraId) async {}
}
