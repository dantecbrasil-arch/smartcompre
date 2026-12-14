import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ocr_service.dart';
import '../services/etiqueta_parser.dart';
import '../models/item_compra.dart';
import 'cadastro_item_screen.dart';
import 'package:smartcompre/screens/camera_screen.dart';
import 'package:smartcompre/core/tipos_estabelecimento.dart';

class CapturaEtiquetaScreen extends StatefulWidget {
  const CapturaEtiquetaScreen({super.key});

  @override
  State<CapturaEtiquetaScreen> createState() =>
      _CapturaEtiquetaScreenState();
}

class _CapturaEtiquetaScreenState
    extends State<CapturaEtiquetaScreen> {

  XFile? imagem;
  String mensagem = 'Nenhuma imagem';
  String textoOCR = '';

@override
void initState() {
  super.initState();
  debugPrint('CAPTURA INITSTATE');
}


@override
void dispose() {
  debugPrint('CAPTURA DISPOSE');
  super.dispose();
}

  bool _lendoImagem = false;

  Future<void> tirarFoto() async {
    if (_lendoImagem) return;
    setState(() => _lendoImagem = true);

    try {
      final foto = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (!mounted || foto == null) return;
      setState(() {
        imagem = foto;
        textoOCR = '';
        mensagem = 'Lendo etiqueta';
      });

      final leitura = await OCRService.extrairLeitura(foto.path);
      final etiqueta = EtiquetaParser.extrairLeitura(leitura);
      if (!mounted) return;
      setState(() {
        textoOCR = leitura.texto;
        mensagem = 'OCR concluído';
      });

      final item = await Navigator.push<ItemCompra>(
        context,
        MaterialPageRoute(
          builder: (_) => CadastroItemScreen.daEtiqueta(
            etiqueta: etiqueta,
            tipoEstabelecimento: TiposEstabelecimento.outros,
          ),
        ),
      );
      if (mounted && item != null) Navigator.pop(context, item);
    } catch (erro) {
      if (!mounted) return;
      setState(() => mensagem = 'Erro na leitura da etiqueta');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ERRO OCR: $erro')),
      );
    } finally {
      if (mounted) setState(() => _lendoImagem = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capturar Etiqueta'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton.icon(
  onPressed: _lendoImagem ? null : () async {
    final item = await Navigator.push<ItemCompra>(
      context,
      MaterialPageRoute(
        builder: (_) => const CameraScreen(
          tipoEstabelecimento:
              TiposEstabelecimento.outros,
        ),
      ),
    );
    if (context.mounted && item != null) Navigator.pop(context, item);
  },
  icon: const Icon(Icons.camera_alt),
  label: const Text('Tirar Foto'),
),
            ElevatedButton.icon(
              onPressed: _lendoImagem ? null : tirarFoto,
              icon: const Icon(Icons.photo_library),
              label: const Text('Escolher da galeria'),
            ),

            const SizedBox(height: 20),

            Text(
              mensagem,
              textAlign: TextAlign.center,
            ),

const SizedBox(height: 20),

SelectableText(
  textoOCR,
),

            const SizedBox(height: 20),

            if (imagem != null)
              Image.file(
                File(imagem!.path),
                height: 300,
                fit: BoxFit.contain,
              ),
          ],
        ),
      ),
    );
  }
}
