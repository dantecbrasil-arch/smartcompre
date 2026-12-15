import '../../models/opcao_preco.dart';

enum BaseComparacao {
  unidade(1),
  rolo(1),
  quilo(1000), // Conteúdo informado em gramas.
  litro(1000), // Conteúdo informado em mililitros.
  cemMetros(10000); // Conteúdo informado em centímetros.

  const BaseComparacao(this.escala);

  final int escala;
}

enum FaixaPreco { menor, intermediario, maior }

enum EstadoComparacao {
  comparavel,
  identidadeIncerta,
  incompativel,
  dadosInvalidos,
  ofertaIndisponivel,
}

class OfertaComparacao {
  const OfertaComparacao({
    required this.nome,
    required this.grupoConfirmado,
    required this.base,
    required this.conteudoPorEmbalagem,
    required this.preco,
    this.quantidade = 1,
    this.temCartao = false,
    this.moeda = 'BRL',
  });

  final String nome;

  /// Agrupa apenas variantes confirmadas para a base escolhida.
  /// Para preço por rolo, inclui tipo de folha e metragem por rolo.
  final String? grupoConfirmado;
  final BaseComparacao base;
  final int conteudoPorEmbalagem;
  final OpcaoPreco preco;
  final int quantidade;
  final bool temCartao;
  final String? moeda;

  bool get _condicoesAtendidas =>
      preco.disponivelPara(quantidade) && (!preco.exigeCartao || temCartao);

  BigInt? get _precoCentavos {
    final valor = preco.valor;
    final centavos = valor * 100;
    if (!centavos.isFinite || centavos < 0.5) return null;
    return BigInt.from(centavos.roundToDouble());
  }
}

class OpcaoComparada {
  const OpcaoComparada._(this.oferta, this.estado, this._centavosPorEmbalagem);

  final OfertaComparacao oferta;
  final EstadoComparacao estado;
  final BigInt? _centavosPorEmbalagem;

  BigInt? get desembolsoCentavos =>
      _centavosPorEmbalagem == null ||
          oferta.quantidade <= 0 ||
          !oferta._condicoesAtendidas
      ? null
      : _centavosPorEmbalagem * BigInt.from(oferta.quantidade);

  BigInt? get equivalenteCentavos => estado != EstadoComparacao.comparavel
      ? null
      : _arredondar(
          _centavosPorEmbalagem! * BigInt.from(oferta.base.escala),
          BigInt.from(oferta.conteudoPorEmbalagem),
        );
}

class EconomiaComparacao {
  const EconomiaComparacao._({
    required this.economiaProporcionalCentavos,
    required this.percentualEmCentesimos,
    required this.embalagensNaReferencia,
    required this.custoRealReferenciaCentavos,
    required this.excedenteNaReferencia,
    required this.economiaRealCentavos,
  });

  final BigInt economiaProporcionalCentavos;
  final BigInt percentualEmCentesimos;
  final BigInt embalagensNaReferencia;
  final BigInt custoRealReferenciaCentavos;

  /// Conteúdo a mais nas embalagens inteiras da referência.
  final BigInt excedenteNaReferencia;

  /// Economia real somente quando os dois desembolsos compram o mesmo conteúdo.
  final BigInt? economiaRealCentavos;
}

class ComparacaoPrecos {
  const ComparacaoPrecos._({
    required this.opcoes,
    required this.melhores,
    required this.faixas,
    required this.economia,
  });

  final List<OpcaoComparada> opcoes;
  final List<OpcaoComparada> melhores;
  final Map<OpcaoComparada, FaixaPreco> faixas;
  final EconomiaComparacao? economia;

  factory ComparacaoPrecos.calcular(
    List<OfertaComparacao> ofertas, {
    int indiceReferencia = 0,
  }) {
    if (ofertas.isEmpty) {
      return const ComparacaoPrecos._(
        opcoes: [],
        melhores: [],
        faixas: {},
        economia: null,
      );
    }

    final referencia = ofertas[indiceReferencia];
    final opcoes = [
      for (final oferta in ofertas)
        OpcaoComparada._(
          oferta,
          _estado(oferta, referencia),
          oferta._precoCentavos,
        ),
    ];
    final candidatas =
        opcoes
            .where((opcao) => opcao.estado == EstadoComparacao.comparavel)
            .toList()
          ..sort(_comparar);
    final melhores = candidatas.length < 2
        ? <OpcaoComparada>[]
        : candidatas.where((opcao) => _comparar(opcao, candidatas.first) == 0);
    final base = opcoes[indiceReferencia];
    final economia =
        candidatas.isNotEmpty &&
            base.estado == EstadoComparacao.comparavel &&
            _comparar(candidatas.first, base) < 0
        ? _calcularEconomia(candidatas.first, base)
        : null;
    final faixas = {
      if (candidatas.length >= 2)
        for (final opcao in candidatas)
          opcao: _comparar(opcao, candidatas.first) == 0
              ? FaixaPreco.menor
              : _comparar(opcao, candidatas.last) == 0
              ? FaixaPreco.maior
              : FaixaPreco.intermediario,
    };
    return ComparacaoPrecos._(
      opcoes: List.unmodifiable(opcoes),
      melhores: List.unmodifiable(melhores),
      faixas: Map.unmodifiable(faixas),
      economia: economia,
    );
  }

  static EstadoComparacao _estado(
    OfertaComparacao oferta,
    OfertaComparacao referencia,
  ) {
    final grupo = oferta.grupoConfirmado?.trim();
    final grupoReferencia = referencia.grupoConfirmado?.trim();
    if (grupo == null ||
        grupo.isEmpty ||
        grupoReferencia == null ||
        grupoReferencia.isEmpty) {
      return EstadoComparacao.identidadeIncerta;
    }
    if (oferta.conteudoPorEmbalagem <= 0 ||
        oferta.quantidade <= 0 ||
        oferta._precoCentavos == null ||
        oferta.moeda == null ||
        oferta.moeda!.isEmpty) {
      return EstadoComparacao.dadosInvalidos;
    }
    if (grupo != grupoReferencia ||
        oferta.base != referencia.base ||
        oferta.moeda != referencia.moeda) {
      return EstadoComparacao.incompativel;
    }
    if (!oferta._condicoesAtendidas) {
      return EstadoComparacao.ofertaIndisponivel;
    }
    return EstadoComparacao.comparavel;
  }

  static int _comparar(OpcaoComparada a, OpcaoComparada b) =>
      (a._centavosPorEmbalagem! * BigInt.from(b.oferta.conteudoPorEmbalagem))
          .compareTo(
            b._centavosPorEmbalagem! *
                BigInt.from(a.oferta.conteudoPorEmbalagem),
          );

  static EconomiaComparacao _calcularEconomia(
    OpcaoComparada melhor,
    OpcaoComparada referencia,
  ) {
    final conteudo =
        BigInt.from(melhor.oferta.conteudoPorEmbalagem) *
        BigInt.from(melhor.oferta.quantidade);
    final conteudoRef = BigInt.from(referencia.oferta.conteudoPorEmbalagem);
    final precoRef = referencia._centavosPorEmbalagem!;
    final custoMelhor = melhor.desembolsoCentavos!;
    final custoProporcionalNumerador = conteudo * precoRef;
    final economiaNumerador =
        custoProporcionalNumerador - custoMelhor * conteudoRef;

    var embalagens = (conteudo + conteudoRef - BigInt.one) ~/ conteudoRef;
    if (referencia.oferta.preco.atacado) {
      final minimo = BigInt.from(referencia.oferta.preco.quantidadeMinima!);
      if (embalagens < minimo) embalagens = minimo;
    }
    final excedente = embalagens * conteudoRef - conteudo;
    final custoRealReferencia = embalagens * precoRef;
    return EconomiaComparacao._(
      economiaProporcionalCentavos: _arredondar(economiaNumerador, conteudoRef),
      percentualEmCentesimos: _arredondar(
        economiaNumerador * BigInt.from(10000),
        custoProporcionalNumerador,
      ),
      embalagensNaReferencia: embalagens,
      custoRealReferenciaCentavos: custoRealReferencia,
      excedenteNaReferencia: excedente,
      economiaRealCentavos: excedente == BigInt.zero
          ? custoRealReferencia - custoMelhor
          : null,
    );
  }
}

BigInt _arredondar(BigInt numerador, BigInt denominador) =>
    (numerador * BigInt.two + denominador) ~/ (denominador * BigInt.two);
