import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;

const _limiteCorpo = 3000000;
const _limiteRelato = 180000;
const _limiteBase64 = 2700000;
final _idHex = RegExp(r'^[0-9a-f]{64}$');

/// Mantém o JSON arquivado íntegro. Apenas a cópia JPEG pode ser reduzida.
Uint8List montarEnvioOcr(Map<String, Object?> pendente) {
  final id = pendente['id'];
  if (id is! String || !_idHex.hasMatch(id)) {
    throw const FormatException('ID de envio inválido.');
  }
  final original = jsonDecode(pendente['original'] as String);
  if (original is! Map<String, dynamic>) {
    throw const FormatException('Relato original inválido.');
  }
  final diagnostico = original['diagnostico'];
  final leitura = diagnostico is Map ? diagnostico['leitura'] : null;
  final texto = leitura is Map ? leitura['texto'] : null;
  final relato = {'texto': texto is String ? texto : '', 'original': original};
  if (jsonEncode(relato).length > _limiteRelato) {
    throw const FormatException('Relato acima do limite de envio.');
  }
  final pacote = <String, Object?>{
    'versao': 'SC04B5B',
    'id': id,
    'relato': relato,
  };
  final base = utf8.encode(jsonEncode(pacote));
  final recorte = pendente['recorte'];
  if (recorte is Uint8List) {
    final orcamento = math.min(_limiteBase64, _limiteCorpo - base.length - 12);
    final jpeg = _ajustarJpeg(recorte, orcamento ~/ 4 * 3);
    if (jpeg != null) pacote['jpeg'] = base64Encode(jpeg);
  }
  final resultado = Uint8List.fromList(utf8.encode(jsonEncode(pacote)));
  if (resultado.length > _limiteCorpo) {
    throw const FormatException('Corpo acima do limite de envio.');
  }
  return resultado;
}

Uint8List? _ajustarJpeg(Uint8List bytes, int limite) {
  if (limite <= 0 || !img.JpegDecoder().isValidFile(bytes)) return null;
  if (bytes.length <= limite) return bytes;
  final decodificada = img.decodeJpg(bytes);
  if (decodificada == null) return null;
  var imagem = decodificada;
  for (var tentativa = 0; tentativa < 9; tentativa++) {
    imagem.exif = img.ExifData();
    final jpeg = img.encodeJpg(imagem, quality: 78);
    if (jpeg.length <= limite) return jpeg;
    if (imagem.width == 1 && imagem.height == 1) break;
    imagem = img.copyResize(
      imagem,
      width: math.max(1, (imagem.width * .7).floor()),
      height: math.max(1, (imagem.height * .7).floor()),
    );
  }
  return null;
}

typedef RespostaOcr = ({int status, String? destino, String corpo});
typedef TransporteOcr =
    Future<RespostaOcr> Function(Uri uri, String metodo, Uint8List? corpo);

bool _origemSegura(Uri uri, String host) =>
    uri.scheme == 'https' &&
    uri.host == host &&
    uri.port == 443 &&
    uri.userInfo.isEmpty;

Future<bool> enviarRelatoOcr(
  Uri endpoint,
  String id,
  Uint8List corpo, {
  required TransporteOcr transportar,
}) async {
  if (!_origemSegura(endpoint, 'script.google.com') || !_idHex.hasMatch(id)) {
    return false;
  }
  var resposta = await transportar(endpoint, 'POST', corpo);
  for (var salto = 0; salto < 3; salto++) {
    if (resposta.status != 302 && resposta.status != 303) break;
    final destino = Uri.tryParse(resposta.destino ?? '');
    if (destino == null ||
        !_origemSegura(destino, 'script.googleusercontent.com')) {
      return false;
    }
    resposta = await transportar(destino, 'GET', null);
  }
  if (resposta.status < 200 || resposta.status >= 300) return false;
  try {
    final dados = jsonDecode(resposta.corpo);
    return dados is Map && dados['ok'] == true && dados['id'] == id;
  } on FormatException {
    return false;
  }
}

class EnvioRelatosOcr with WidgetsBindingObserver {
  static final instancia = EnvioRelatosOcr._();
  static const _canal = MethodChannel('smartcompre/relatos_ocr');
  final _endpoint = Uri.tryParse(
    const String.fromEnvironment('SC_OCR_ENDPOINT'),
  );
  final _enviados = StreamController<String>.broadcast();
  Timer? _retentativa;
  bool _iniciado = false;
  bool _processando = false;
  bool _repetir = false;

  EnvioRelatosOcr._();

  bool get disponivel =>
      _endpoint != null && _origemSegura(_endpoint, 'script.google.com');
  Stream<String> get enviados => _enviados.stream;

  void iniciar() {
    if (_iniciado || !disponivel) return;
    _iniciado = true;
    WidgetsBinding.instance.addObserver(this);
    _canal.setMethodCallHandler((chamada) async {
      if (chamada.method == 'redeDisponivel') despertar();
    });
    despertar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) despertar();
  }

  Future<int> enfileirarAnteriores() async {
    if (!disponivel) return 0;
    final total = await _canal.invokeMethod<int>('enfileirarAnteriores') ?? 0;
    despertar();
    return total;
  }

  void despertar() {
    if (!disponivel) return;
    _retentativa?.cancel();
    if (_processando) {
      _repetir = true;
      return;
    }
    _processando = true;
    unawaited(_processar());
  }

  Future<void> _processar() async {
    var falhou = false;
    try {
      final ids = await _canal.invokeListMethod<String>('pendentes') ?? [];
      for (final idLocal in ids) {
        try {
          final dados = await _canal.invokeMapMethod<String, Object?>(
            'lerPendente',
            {'idLocal': idLocal},
          );
          if (dados == null) continue;
          final corpo = await compute(montarEnvioOcr, dados);
          final id = dados['id'] as String;
          final confirmado = await enviarRelatoOcr(
            _endpoint!,
            id,
            corpo,
            transportar: _http,
          );
          if (!confirmado) {
            falhou = true;
            continue;
          }
          final persistido = await _canal.invokeMethod<bool>('confirmarEnvio', {
            'idLocal': idLocal,
            'id': id,
          });
          if (persistido == true) {
            _enviados.add(idLocal);
          } else {
            falhou = true;
          }
        } catch (_) {
          falhou = true;
        }
      }
    } catch (_) {
      falhou = true;
    } finally {
      _processando = false;
      if (_repetir) {
        _repetir = false;
        despertar();
      } else if (falhou) {
        _retentativa = Timer(const Duration(seconds: 30), despertar);
      }
    }
  }
}

Future<RespostaOcr> _http(Uri uri, String metodo, Uint8List? corpo) async {
  const limiteTempo = Duration(seconds: 15);
  final cliente = HttpClient()..connectionTimeout = limiteTempo;
  try {
    final requisicao = await cliente.openUrl(metodo, uri).timeout(limiteTempo);
    requisicao.followRedirects = false;
    if (corpo != null) {
      requisicao.headers.contentType = ContentType.json;
      requisicao.contentLength = corpo.length;
      requisicao.add(corpo);
    }
    final resposta = await requisicao.close().timeout(limiteTempo);
    final destino = resposta.headers.value(HttpHeaders.locationHeader);
    final bytes = await resposta
        .fold(BytesBuilder(copy: false), (buffer, parte) {
          if (buffer.length + parte.length > 65536) {
            throw const FormatException(
              'Resposta do servidor acima do limite.',
            );
          }
          return buffer..add(parte);
        })
        .timeout(limiteTempo);
    return (
      status: resposta.statusCode,
      destino: destino,
      corpo: utf8.decode(bytes.takeBytes(), allowMalformed: true),
    );
  } finally {
    cliente.close(force: true);
  }
}
