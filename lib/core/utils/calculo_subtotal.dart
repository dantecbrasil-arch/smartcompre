double calcularSubtotal({
  num? peso,
  required num preco,
  required int quantidade,
}) {
  final valorPorEmbalagem = peso != null && peso > 0 ? peso * preco : preco;
  final valorArredondado = double.parse(valorPorEmbalagem.toStringAsFixed(2));
  return double.parse((valorArredondado * quantidade).toStringAsFixed(2));
}
