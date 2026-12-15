import 'package:mobile_scanner/mobile_scanner.dart';

enum EstadoGtin { invalido, restrito, valido }

class Gtin {
  final EstadoGtin estado;
  final String? chave;

  const Gtin._(this.estado, [this.chave]);

  factory Gtin.ler(String codigo, BarcodeFormat formato) {
    if (!RegExp(r'^[0-9]+$').hasMatch(codigo)) {
      return const Gtin._(EstadoGtin.invalido);
    }

    final expandido = switch (formato) {
      BarcodeFormat.ean8 when codigo.length == 8 => codigo,
      BarcodeFormat.ean13 when codigo.length == 13 => codigo,
      BarcodeFormat.upcA when codigo.length == 12 => codigo,
      BarcodeFormat.upcA when codigo.length == 13 && codigo.startsWith('0') =>
        codigo.substring(1),
      BarcodeFormat.upcE when codigo.length == 8 && codigo.startsWith('0') =>
        _expandirUpcE(codigo),
      _ => null,
    };
    if (expandido == null ||
        expandido.codeUnits.every((digito) => digito == 48) ||
        !_digitoValido(expandido)) {
      return const Gtin._(EstadoGtin.invalido);
    }

    final restrito = expandido.length == 8
        ? RegExp(r'^[02]').hasMatch(expandido)
        : RegExp(
            r'^(?:02|04|2|000[1-7]|0000000|98|99)',
          ).hasMatch(expandido.padLeft(13, '0'));
    return restrito
        ? const Gtin._(EstadoGtin.restrito)
        : Gtin._(EstadoGtin.valido, expandido.padLeft(14, '0'));
  }

  static bool _digitoValido(String codigo) {
    var soma = 0;
    var fator = 3;
    for (var i = codigo.length - 2; i >= 0; i--) {
      soma += (codigo.codeUnitAt(i) - 48) * fator;
      fator = 4 - fator;
    }
    return (10 - soma % 10) % 10 == codigo.codeUnitAt(codigo.length - 1) - 48;
  }

  static String? _expandirUpcE(String codigo) {
    final meio = codigo.substring(1, 6);
    final ultimo = codigo[6];
    final corpo = switch (ultimo) {
      '0' ||
      '1' ||
      '2' => '${meio.substring(0, 2)}${ultimo}0000${meio.substring(2)}',
      '3' when int.parse(meio[2]) >= 3 =>
        '${meio.substring(0, 3)}00000${meio.substring(3)}',
      '4' when meio[3] != '0' => '${meio.substring(0, 4)}00000${meio[4]}',
      '5' ||
      '6' ||
      '7' ||
      '8' ||
      '9' when meio[4] != '0' => '${meio}0000$ultimo',
      _ => null,
    };
    return corpo == null ? null : '0$corpo${codigo[7]}';
  }
}
