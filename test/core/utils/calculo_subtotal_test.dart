import 'package:flutter_test/flutter_test.dart';
import 'package:smartcompre/core/utils/calculo_subtotal.dart';

void main() {
  test('multiplica o valor de uma embalagem pela quantidade', () {
    expect(calcularSubtotal(peso: 1.5, preco: 20, quantidade: 1), 30);
    expect(calcularSubtotal(peso: 1.5, preco: 20, quantidade: 2), 60);
  });

  test('usa o preço de venda por unidade com peso ausente ou zero', () {
    expect(calcularSubtotal(preco: 17.9, quantidade: 2), 35.8);
    expect(calcularSubtotal(peso: 0, preco: 17.9, quantidade: 2), 35.8);
  });

  test('arredonda cada embalagem para centavos antes de multiplicar', () {
    expect(calcularSubtotal(peso: 1.125, preco: 9, quantidade: 1), 10.13);
    expect(calcularSubtotal(peso: 1.125, preco: 9, quantidade: 2), 20.26);
    expect(calcularSubtotal(preco: 10.125, quantidade: 2), 20.26);
  });
}
