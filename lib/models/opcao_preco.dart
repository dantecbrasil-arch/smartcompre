class OpcaoPreco {
  final String descricao;
  final double valor;
  final int? quantidadeMinima;
  final int? minimoSugerido;
  final bool exigeCartao;

  const OpcaoPreco({
    required this.descricao,
    required this.valor,
    this.quantidadeMinima,
    this.minimoSugerido,
    this.exigeCartao = false,
  });

  bool get atacado => descricao == 'ATACADO';

  bool disponivelPara(int quantidade) {
    final minimo = quantidadeMinima;
    return !atacado || (minimo != null && quantidade >= minimo);
  }

  String? get condicao {
    if (exigeCartao) return 'Somente com cartão Passaí Cred';
    if (atacado) {
      final minimo = quantidadeMinima;
      return minimo == null
          ? 'Mínimo não identificado'
          : 'A partir de $minimo unidades';
    }
    return null;
  }
}
