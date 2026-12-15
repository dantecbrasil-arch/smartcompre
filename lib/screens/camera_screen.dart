import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'dart:io';
import 'package:image/image.dart' as img;

import 'package:smartcompre/services/relatos_ocr.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';
import 'package:smartcompre/models/item_compra.dart';

class CameraScreen extends StatefulWidget {

  final String tipoEstabelecimento;
  final bool paraComparacao;

  const CameraScreen({
    super.key,
    required this.tipoEstabelecimento,
    this.paraComparacao = false,
  });

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  bool _cameraIndisponivel = false;

final GlobalKey _frameKey = GlobalKey();

  String _produto = '';
  double? _precoKg;
  double? _total;

  @override
  void initState() {
    super.initState();
    iniciarCamera();
  }
  
  Future<void> iniciarCamera() async {
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() => _cameraIndisponivel = true);
        return;
      }

      debugPrint('CAMERAS ENCONTRADAS: ${cameras.length}');

      final camera = cameras.first;

      _controller = CameraController(
        camera,
        ResolutionPreset.high,
      );

      await _controller!.initialize();

      debugPrint('CAMERA INICIALIZADA');

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) setState(() => _cameraIndisponivel = true);
      debugPrint('ERRO CAMERA: $e');
    }
  }

Future<({String caminho, Uint8List? recorte})> recortarCentro(
  String caminho,
  Directory pasta,
) async {

  final arquivo =
      File(caminho);

  final bytes =
      await arquivo.readAsBytes();

  final imagem =
      img.decodeImage(bytes);

  if (imagem == null) {
    return (caminho: caminho, recorte: null);
  }

  final larguraRecorte = 640;
  final alturaRecorte = 240;

  final x = 26;

  final y = 560;

  final recorte = img.copyCrop(
    imagem,
    x: x,
    y: y,
    width: larguraRecorte,
    height: alturaRecorte,
  );

  final novoArquivo = File(
    '${pasta.path}/ocr_crop.jpg',
  );

  final orientado = img.bakeOrientation(recorte)..exif = img.ExifData();
  final jpeg = img.encodeJpg(orientado);
  await novoArquivo.writeAsBytes(jpeg);

  final cortado = recorte.width < imagem.width || recorte.height < imagem.height;
  return (caminho: novoArquivo.path, recorte: cortado ? jpeg : null);
}

  Future<DiagnosticoOcr> _lerEtiqueta(String foto) async {
    Directory? pasta;
    try {
      pasta = await Directory.systemTemp.createTemp('smartcompre_etiqueta_');
      final captura = await recortarCentro(foto, pasta);
      return await DiagnosticoOcr.capturar(
        captura.caminho,
        recorte: widget.paraComparacao ? null : captura.recorte,
      );
    } catch (_) {
      return DiagnosticoOcr.incompleto('recorte');
    } finally {
      try {
        await pasta?.delete(recursive: true);
      } on FileSystemException catch (erro) {
        if (kDebugMode) debugPrint('ERRO AO LIMPAR RECORTE: ${erro.runtimeType}');
      }
    }
  }

  bool _capturando = false;

  Future<void> _capturar() async {
    if (_capturando) return;
    setState(() => _capturando = true);

    try {
      final foto = await _controller!.takePicture();
      final DiagnosticoOcr diagnostico;
      try {
        diagnostico = await _lerEtiqueta(foto.path);
      } finally {
        if (widget.paraComparacao) {
          try {
            await File(foto.path).delete();
          } on FileSystemException catch (erro) {
            if (kDebugMode) {
              debugPrint('ERRO AO LIMPAR FOTO: ${erro.runtimeType}');
            }
          }
        }
      }
      if (!mounted) return;
      if (widget.paraComparacao) {
        Navigator.pop(context, diagnostico);
        return;
      }
      final etiqueta = diagnostico.etiqueta;

      setState(() {
        _produto = etiqueta.produto;
        _precoKg = etiqueta.precoKg;
        _total = etiqueta.total;
      });

      final item = await Navigator.push<ItemCompra>(
        context,
        MaterialPageRoute(
          builder: (_) => CadastroItemScreen.daEtiqueta(
            etiqueta: etiqueta,
            diagnostico: diagnostico,
            tipoEstabelecimento: widget.tipoEstabelecimento,
          ),
        ),
      );
      if (mounted && item != null) Navigator.pop(context, item);
    } catch (erro) {
      if (kDebugMode) debugPrint('ERRO FOTO: ${erro.runtimeType}');
    } finally {
      if (mounted) setState(() => _capturando = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraIndisponivel) {
      return Scaffold(
        appBar: AppBar(title: const Text('SmartCompre')),
        body: const Center(child: Text('Câmera indisponível.')),
      );
    }
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final paisagem = MediaQuery.orientationOf(context) == Orientation.landscape;
    return Scaffold(
      appBar: AppBar(title: const Text('SmartCompre')),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, limites) => Column(
            children: [
              Expanded(
                child: Flex(
                  direction: paisagem ? Axis.horizontal : Axis.vertical,
                  children: [
                    Expanded(
                      child: Center(
                        child: CameraPreview(
                          _controller!,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 380,
                                  maxHeight: 150,
                                ),
                                child: AspectRatio(
                                  aspectRatio: 380 / 150,
                                  child: DecoratedBox(
                                    key: _frameKey,
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.green,
                                        width: 4,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: SizedBox(
                        width: paisagem ? 64 : 200,
                        height: paisagem ? 64 : 72,
                        child: FloatingActionButton(
                          tooltip: 'Capturar etiqueta',
                          backgroundColor: Colors.green,
                          elevation: 8,
                          onPressed: _capturando ? null : _capturar,
                          child: const Icon(Icons.camera_alt, size: 36),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_produto.isNotEmpty)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: limites.maxHeight * .28,
                  ),
                  child: Container(
                    width: double.infinity,
                    color: Colors.black87,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Produto: $_produto\n'
                        'Preço/Kg: ${_precoKg ?? "-"}\n'
                        'Total: ${_total ?? "-"}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
