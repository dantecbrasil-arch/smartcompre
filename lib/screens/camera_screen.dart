import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'dart:io';
import 'package:image/image.dart' as img;

import 'package:smartcompre/services/ocr_service.dart';
import 'package:smartcompre/services/etiqueta_parser.dart';
import 'package:smartcompre/screens/cadastro_item_screen.dart';
import 'package:smartcompre/models/item_compra.dart';

class CameraScreen extends StatefulWidget {

  final String tipoEstabelecimento;

  const CameraScreen({
    super.key,
    required this.tipoEstabelecimento,
  });

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;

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
      debugPrint('ERRO CAMERA: $e');
    }
  }

Future<String> recortarCentro(String caminho) async {

  final arquivo =
      File(caminho);

  final bytes =
      await arquivo.readAsBytes();

  final imagem =
      img.decodeImage(bytes);

  if (imagem == null) {
    return caminho;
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
    '${arquivo.parent.path}/ocr_crop.jpg',
  );

  await novoArquivo.writeAsBytes(
    img.encodeJpg(recorte),
  );


  return novoArquivo.path;
}

  bool _capturando = false;

  Future<void> _capturar() async {
    if (_capturando) return;
    setState(() => _capturando = true);

    try {
      final foto = await _controller!.takePicture();
      final caminho = await recortarCentro(foto.path);
      final leitura = await OCRService.extrairLeitura(caminho);
      final etiqueta = EtiquetaParser.extrairLeitura(leitura);
      if (!mounted) return;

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
            tipoEstabelecimento: widget.tipoEstabelecimento,
          ),
        ),
      );
      if (mounted && item != null) Navigator.pop(context, item);
    } catch (erro) {
      debugPrint('ERRO FOTO: $erro');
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
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
  appBar: AppBar(
    title: const Text('SmartCompre'),
  ),
  body: Stack(
    children: [
      CameraPreview(_controller!),

      Center(
  child: Container(
    key: _frameKey,
    width: 380,
    height: 150,
    decoration: BoxDecoration(
      border: Border.all(
        color: Colors.green,
        width: 4,
      ),
      borderRadius: BorderRadius.circular(12),
      color: Colors.transparent,
    ),
    
  ),
),

      if (_produto.isNotEmpty)
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            color: Colors.black87,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Produto: $_produto',
                  style: const TextStyle(
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Preço/Kg: ${_precoKg ?? "-"}',
                  style: const TextStyle(
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Total: ${_total ?? "-"}',
                  style: const TextStyle(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  ),
      floatingActionButtonLocation:
    FloatingActionButtonLocation.centerFloat,

floatingActionButton:
    Padding(
      padding: const EdgeInsets.only(
        bottom: 140,
      ),
      child: SizedBox(
      width: 200,
      height: 90,
      child: FloatingActionButton(
        backgroundColor: Colors.green,
        elevation: 8,
        onPressed: _capturando ? null : _capturar,
        child: const Icon(
          Icons.camera_alt,
           size: 50,
        ),
      ),
    ),
  ),
);
}

}
