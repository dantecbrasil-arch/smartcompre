import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smartcompre/services/envio_relatos_ocr.dart';

final _id = List.filled(64, 'a').join();
final _url = Uri.parse('https://script.google.com/macros/s/sintetico/exec');

void main() {
  test('serializa contrato UTF-8 sem alterar o JSON completo do relato', () {
    final original = {
      'id': 'local',
      'diagnostico': {
        'leitura': {'texto': 'Rótulo sintético'},
        'camposConferidos': {'nome': 'Batata'},
      },
      'versaoApp': '1.0.5',
    };
    final jpeg = img.encodeJpg(img.Image(width: 8, height: 8));
    final corpo = montarEnvioOcr({
      'id': _id,
      'original': jsonEncode(original),
      'recorte': jpeg,
    });
    expect(jsonDecode(utf8.decode(corpo)), {
      'versao': 'SC04B5B',
      'id': _id,
      'relato': {'texto': 'Rótulo sintético', 'original': original},
      'jpeg': base64Encode(jpeg),
    });
  });

  test('mantém incompleto sem JPEG e recusa relato que excede o limite', () {
    expect(
      jsonDecode(
        utf8.decode(
          montarEnvioOcr({
            'id': _id,
            'original': '{"diagnostico":{"leitura":null}}',
          }),
        ),
      ),
      {
        'versao': 'SC04B5B',
        'id': _id,
        'relato': {
          'texto': '',
          'original': {
            'diagnostico': {'leitura': null},
          },
        },
      },
    );
    expect(
      () => montarEnvioOcr({
        'id': _id,
        'original': jsonEncode({'conteudo': List.filled(180001, 'x').join()}),
      }),
      throwsFormatException,
    );
  });

  test('reduz a cópia JPEG grande para respeitar os dois limites', () {
    final aleatorio = Random(23);
    final imagem = img.Image(width: 1600, height: 1600);
    for (final pixel in imagem) {
      pixel.setRgb(
        aleatorio.nextInt(256),
        aleatorio.nextInt(256),
        aleatorio.nextInt(256),
      );
    }
    final jpeg = img.encodeJpg(imagem, quality: 100);
    expect(base64Encode(jpeg).length, greaterThan(2700000));
    final corpo = montarEnvioOcr({
      'id': _id,
      'original': '{"id":"local","diagnostico":{"leitura":null}}',
      'recorte': jpeg,
    });
    final enviado = (jsonDecode(utf8.decode(corpo)) as Map)['jpeg'] as String;
    expect(enviado.length, lessThanOrEqualTo(2700000));
    expect(corpo.length, lessThanOrEqualTo(3000000));
    expect(img.decodeJpg(base64Decode(enviado)), isNotNull);
  });

  test('segue 302 e 303 por GET apenas no host HTTPS autorizado', () async {
    final chamadas = <String>[];
    final corpo = Uint8List.fromList([1, 2]);
    final confirmado = await enviarRelatoOcr(
      _url,
      _id,
      corpo,
      transportar: (uri, metodo, bytes) async {
        chamadas.add(metodo);
        if (chamadas.length == 1) {
          expect(uri, _url);
          expect(bytes, corpo);
          return (
            status: 302,
            destino: 'https://script.googleusercontent.com/um',
            corpo: '',
          );
        }
        expect(bytes, isNull);
        expect(uri.host, 'script.googleusercontent.com');
        if (chamadas.length == 2) {
          return (
            status: 303,
            destino: 'https://script.googleusercontent.com/dois',
            corpo: '',
          );
        }
        return (
          status: 200,
          destino: null,
          corpo: jsonEncode({'ok': true, 'id': _id}),
        );
      },
    );
    expect(confirmado, isTrue);
    expect(chamadas, ['POST', 'GET', 'GET']);
  });

  test('bloqueia outros destinos e respostas sem confirmação exata', () async {
    for (final destino in [
      'http://script.googleusercontent.com/exec',
      'https://script.googleusercontent.com.exemplo.test/exec',
      'https://exemplo.test/exec',
    ]) {
      var chamadas = 0;
      expect(
        await enviarRelatoOcr(
          _url,
          _id,
          Uint8List(0),
          transportar: (_, _, _) async {
            chamadas++;
            return (status: 302, destino: destino, corpo: '');
          },
        ),
        isFalse,
      );
      expect(chamadas, 1);
    }
    for (final resposta in [
      '{"ok":true,"id":"outro"}',
      '{"ok":"true","id":"$_id"}',
      '{"ok":false,"id":"$_id"}',
      '<html>OK</html>',
    ]) {
      expect(
        await enviarRelatoOcr(
          _url,
          _id,
          Uint8List(0),
          transportar: (_, _, _) async =>
              (status: 200, destino: null, corpo: resposta),
        ),
        isFalse,
      );
    }
  });
}
