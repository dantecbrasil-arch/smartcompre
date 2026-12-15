import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/data/catalogo/catalogo_repository.dart';
import 'package:smartcompre/models/gtin.dart';

void main() {
  test('EAN e UPC equivalentes preservam os zeros', () {
    const chave = '00012345000058';
    expect(Gtin.ler('012345000058', BarcodeFormat.upcA).chave, chave);
    expect(Gtin.ler('0012345000058', BarcodeFormat.ean13).chave, chave);
    expect(Gtin.ler('01234558', BarcodeFormat.upcE).chave, chave);
    expect(Gtin.ler('96385074', BarcodeFormat.ean8).chave, '00000096385074');
  });

  test('recusa formato e dígito inválidos', () {
    for (final leitura in [
      Gtin.ler('96385075', BarcodeFormat.ean8),
      Gtin.ler('96385074', BarcodeFormat.ean13),
      Gtin.ler('01234557', BarcodeFormat.upcE),
      Gtin.ler('00000000', BarcodeFormat.ean8),
    ]) {
      expect(leitura.estado, EstadoGtin.invalido);
      expect(leitura.chave, isNull);
    }
  });

  test('códigos restritos não geram chave de catálogo', () {
    for (final leitura in [
      Gtin.ler('2000000000008', BarcodeFormat.ean13),
      Gtin.ler('20000004', BarcodeFormat.ean8),
      Gtin.ler('01234565', BarcodeFormat.ean8),
    ]) {
      expect(leitura.estado, EstadoGtin.restrito);
      expect(leitura.chave, isNull);
    }
  });

  test('vínculo local mantém a descrição confirmada da embalagem', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = CatalogoRepository.instance;
    const chave = '00012345000058';

    expect(await repo.buscarDescricaoPorGtin(chave), isNull);
    expect(await repo.confirmarDescricaoPorGtin(chave, 'Café 500 g'), isTrue);
    expect(await repo.confirmarDescricaoPorGtin(chave, 'Café 250 g'), isFalse);
    expect(await repo.buscarDescricaoPorGtin(chave), 'Café 500 g');
  });
}
