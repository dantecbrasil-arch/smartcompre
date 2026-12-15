import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/utils/comparacao_precos.dart';
import '../data/catalogo/catalogo_repository.dart';
import '../data/catalogo/base_mercado.dart';
import '../models/item_compra.dart';
import '../models/opcao_capturada.dart';
import '../services/relatos_ocr.dart';
import '../core/utils/calculo_subtotal.dart';
import 'camera_screen.dart';

class CompararProdutosScreen extends StatefulWidget {
  const CompararProdutosScreen({
    super.key,
    required this.tipoEstabelecimento,
    this.capturar,
  });

  final String tipoEstabelecimento;
  final Future<DiagnosticoOcr?> Function(BuildContext)? capturar;

  @override
  State<CompararProdutosScreen> createState() => _CompararProdutosScreenState();
}

class _CompararProdutosScreenState extends State<CompararProdutosScreen> {
  final _opcoes = <OpcaoCapturada>[];
  OpcaoCapturada? _referencia;
  bool _emCaptura = false;
  bool _mostrarResultado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fotografar();
    });
  }

  Future<void> _fotografar() async {
    if (_emCaptura) return;
    setState(() => _emCaptura = true);
    try {
      final capturar = widget.capturar;
      final diagnostico = capturar == null
          ? await Navigator.of(context).push<DiagnosticoOcr>(
              MaterialPageRoute(
                builder: (_) => CameraScreen(
                  tipoEstabelecimento: widget.tipoEstabelecimento,
                  paraComparacao: true,
                ),
              ),
            )
          : await capturar(context);
      if (!mounted || diagnostico == null) return;
      setState(() {
        _opcoes.add(OpcaoCapturada(diagnostico));
        _mostrarResultado = false;
      });
    } finally {
      if (mounted) setState(() => _emCaptura = false);
    }
  }

  void _escolher(OpcaoCapturada opcao) {
    final preco = opcao.preco;
    if (!opcao.podeEscolher ||
        preco == null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    if (opcao.nome.trim().isEmpty || opcao.revisar || opcao.moeda == null) {
      _conferir(opcao, _referencia);
      return;
    }
    final peso = opcao.pesoVenda;
    final categoria = CatalogoRepository.instance
        .buscarProduto(opcao.nome, widget.tipoEstabelecimento)
        ?.categoria;
    Navigator.pop(
      context,
      ItemCompra(
        produto: opcao.nome,
        categoria: categoria ??
            BaseMercado.categoria(opcao.nome, widget.tipoEstabelecimento) ??
            'Outros',
        moeda: opcao.moeda,
        quantidade: opcao.quantidade,
        peso: peso,
        precoKg: peso == null ? preco.valor : preco.valor / peso,
        total: calcularSubtotal(
          preco: preco.valor,
          quantidade: opcao.quantidade,
        ),
      ),
    );
  }

  Future<void> _conferir(
    OpcaoCapturada opcao,
    OpcaoCapturada? referencia,
  ) async {
    final formulario = GlobalKey<FormState>();
    final outro = identical(opcao, referencia) ? null : referencia;
    var nome = opcao.nome;
    var base = opcao.base;
    var moeda = opcao.moeda ?? 'BRL';
    var conteudo = opcao.conteudo?.toString() ?? '';
    var preco =
        opcao.preco?.valor.toStringAsFixed(2).replaceAll('.', ',') ?? '';
    var quantidade = opcao.quantidade.toString();
    final ofertaAtual = opcao.preco;
    final confirmarMinimo =
        ofertaAtual?.atacado == true && ofertaAtual?.quantidadeMinima == null;
    var minimo = ofertaAtual?.minimoSugerido?.toString() ?? '';
    var mesmoProduto = outro?.grupo != null && outro!.grupo == opcao.grupo;

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, atualizar) => AlertDialog(
          title: const Text('Conferir opção'),
          scrollable: true,
          content: Form(
            key: formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: nome,
                  decoration: const InputDecoration(labelText: 'Produto'),
                  onChanged: (valor) => nome = valor.trim(),
                  validator: (valor) =>
                      valor!.trim().isEmpty ? 'Informe o produto.' : null,
                ),
                DropdownButtonFormField<BaseComparacao>(
                  initialValue: base,
                  decoration: const InputDecoration(labelText: 'Comparar por'),
                  items: [
                    for (final unidade in BaseComparacao.values)
                      DropdownMenuItem(
                        value: unidade,
                        child: Text(_base(unidade)),
                      ),
                  ],
                  onChanged: (valor) {
                    if (valor == null || valor == base) return;
                    atualizar(() {
                      base = valor;
                      conteudo = '';
                      mesmoProduto = false;
                    });
                  },
                ),
                TextFormField(
                  key: ValueKey(base),
                  initialValue: conteudo,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Conteúdo por embalagem (${_medida(base)})',
                  ),
                  onChanged: (valor) => conteudo = valor,
                  validator: _inteiroPositivo,
                ),
                DropdownButtonFormField<String>(
                  initialValue: moeda,
                  decoration: const InputDecoration(labelText: 'Moeda'),
                  items: [
                    for (final codigo in {'BRL', 'EUR', 'USD', moeda})
                      DropdownMenuItem(value: codigo, child: Text(codigo)),
                  ],
                  onChanged: (valor) => moeda = valor ?? moeda,
                ),
                TextFormField(
                  initialValue: preco,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Preço por embalagem',
                  ),
                  onChanged: (valor) => preco = valor,
                  validator: (valor) {
                    final numero = _decimal(valor ?? '');
                    return numero == null || !numero.isFinite || numero <= 0
                        ? 'Informe um preço válido.'
                        : null;
                  },
                ),
                TextFormField(
                  initialValue: quantidade,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Embalagens a comprar',
                  ),
                  onChanged: (valor) => quantidade = valor,
                  validator: _inteiroPositivo,
                ),
                if (confirmarMinimo)
                  TextFormField(
                    initialValue: minimo,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Mínimo de atacado',
                    ),
                    onChanged: (valor) => minimo = valor,
                    validator: _inteiroPositivo,
                  ),
                if (outro?.grupo != null && outro!.base == base)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      base == BaseComparacao.rolo
                          ? 'Mesma folha e metragem por rolo da referência'
                          : 'Confirmo que é comparável à referência',
                    ),
                    value: mesmoProduto,
                    onChanged: (valor) =>
                        atualizar(() => mesmoProduto = valor ?? false),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formulario.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmado != true) return;
    setState(() {
      final precoConferido = _decimal(preco)!;
      if (opcao.preco?.valor != precoConferido) {
        opcao.precoCorrigido = precoConferido;
      }
      final grupoAtual = opcao.grupo;
      if (mesmoProduto && outro?.base == base) {
        opcao.grupo = outro?.grupo;
      } else if (outro?.grupo != null && grupoAtual == outro?.grupo) {
        opcao.grupo = null;
      } else if (grupoAtual == null ||
          opcao.base != base ||
          opcao.nome != nome) {
        opcao.grupo = nome.toUpperCase();
      }
      opcao.nome = nome;
      opcao.base = base;
      opcao.moeda = moeda;
      opcao.conteudo = int.parse(conteudo.trim());
      opcao.quantidade = int.parse(quantidade.trim());
      if (confirmarMinimo) opcao.minimoConfirmado = int.parse(minimo.trim());
      opcao.revisar = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pacotesComMetragem = _opcoes
        .where(
          (opcao) =>
              !opcao.revisar &&
              opcao.podeEscolher &&
              opcao.metragemPacote != null,
        )
        .toList();
    final podeCompararPorMetragem =
        pacotesComMetragem.length >= 2 &&
        pacotesComMetragem.any((opcao) => opcao.base == BaseComparacao.rolo) &&
        (pacotesComMetragem.any(
              (opcao) => opcao.base == BaseComparacao.cemMetros,
            ) ||
            pacotesComMetragem
                    .map((opcao) => opcao.metragemPacote!.metrosPorRolo)
                    .toSet()
                    .length >
                1);
    final indicRef = _referencia;
    final indiceFixo = indicRef == null ? -1 : _opcoes.indexOf(indicRef);
    final primeiroPronto = _opcoes.indexWhere(
      (opcao) => opcao.grupo != null && !opcao.revisar && opcao.podeEscolher,
    );
    final indice = indiceFixo >= 0
        ? indiceFixo
        : primeiroPronto >= 0
        ? primeiroPronto
        : 0;
    var referencia = _opcoes.isEmpty ? null : _opcoes[indice];
    final ofertas = _opcoes.map((opcao) => opcao.oferta).toList();
    var resultado = ComparacaoPrecos.calcular(
      ofertas,
      indiceReferencia: indice,
    );
    if (_referencia == null && resultado.melhores.isNotEmpty) {
      final alternativa = resultado.opcoes.indexWhere(
        (opcao) => resultado.faixas[opcao] == FaixaPreco.maior,
      );
      if (alternativa >= 0 && alternativa != indice) {
        referencia = _opcoes[alternativa];
        resultado = ComparacaoPrecos.calcular(
          ofertas,
          indiceReferencia: alternativa,
        );
      }
    }
    final economia = resultado.economia;
    return Scaffold(
      appBar: AppBar(title: const Text('Comparar produtos')),
      body: SafeArea(
        child: _opcoes.isEmpty
            ? Center(
                child: FilledButton.icon(
                  onPressed: _emCaptura ? null : _fotografar,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Fotografar opção'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                children: [
                  if (_mostrarResultado && economia != null)
                    _resumo(economia, referencia!)
                  else if (_mostrarResultado &&
                      resultado.melhores.isNotEmpty &&
                      resultado.melhores.length == resultado.faixas.length)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Empate no preço equivalente.'),
                      ),
                    ),
                  for (final (i, opcao) in _opcoes.indexed)
                    _cartao(opcao, resultado.opcoes[i], resultado, referencia),
                ],
              ),
      ),
      bottomNavigationBar: _opcoes.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_opcoes.length >= 2 && !_mostrarResultado) ...[
                    if (podeCompararPorMetragem)
                      const Text(
                        'Ao comparar, confirme que os rolos têm o mesmo tipo de folha e a mesma largura.',
                      ),
                    FilledButton(
                      onPressed: _emCaptura
                          ? null
                          : () {
                              setState(() {
                                if (podeCompararPorMetragem) {
                                  _compararPorMetragem(pacotesComMetragem);
                                }
                                _mostrarResultado = true;
                              });
                            },
                      child: const Text('Comparar'),
                    ),
                  ],
                  OutlinedButton.icon(
                    onPressed: _emCaptura ? null : _fotografar,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: const Text('Adicionar foto'),
                  ),
                ],
              ),
            ),
    );
  }

  void _compararPorMetragem(List<OpcaoCapturada> pacotes) {
    _referencia = null;
    for (final opcao in pacotes) {
      final totalMetros = opcao.metragemPacote!.totalMetros;
      opcao.base = BaseComparacao.cemMetros;
      opcao.conteudo = (totalMetros * 100).round();
      opcao.grupo = 'Pacotes de rolos confirmados para comparação por 100 m';
    }
  }

  Widget _resumo(EconomiaComparacao economia, OpcaoCapturada referencia) {
    final dinheiro = economia.economiaRealCentavos;
    final percentual = (economia.percentualEmCentesimos.toDouble() / 100)
        .toStringAsFixed(2)
        .replaceAll('.', ',');
    final valor = _dinheiro(
      (dinheiro ?? economia.economiaProporcionalCentavos).toDouble() / 100,
      referencia.moeda,
    );
    final comparada = referencia.nome;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${dinheiro == null ? 'Economia proporcional' : 'Economia'}: '
              '$valor ($percentual%)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text('Referência: $comparada'),
            if (dinheiro == null)
              Text(
                'Na referência: ${economia.embalagensNaReferencia} embalagem(ns) '
                'por ${_dinheiro(economia.custoRealReferenciaCentavos.toDouble() / 100, referencia.moeda)}, '
                'com ${economia.excedenteNaReferencia} ${_medida(referencia.base)} a mais.',
              ),
          ],
        ),
      ),
    );
  }

  Widget _cartao(
    OpcaoCapturada opcao,
    OpcaoComparada comparada,
    ComparacaoPrecos resultado,
    OpcaoCapturada? referencia,
  ) {
    final preco = opcao.preco;
    final faixa = _mostrarResultado ? resultado.faixas[comparada] : null;
    final visual = switch (faixa) {
      FaixaPreco.menor => (
        fundo: const Color(0xFFE0F2E2),
        texto: const Color(0xFF215532),
        rotulo: 'Menor preço equivalente',
      ),
      FaixaPreco.intermediario => (
        fundo: const Color(0xFFFFF3CD),
        texto: const Color(0xFF624800),
        rotulo: 'Preço intermediário',
      ),
      FaixaPreco.maior => (
        fundo: const Color(0xFFFBE2E2),
        texto: const Color(0xFF852B32),
        rotulo: 'Maior preço equivalente',
      ),
      null => null,
    };
    final moeda = opcao.moeda;
    final tema = Theme.of(context);
    final texto = visual?.texto;
    final equivalente = comparada.equivalenteCentavos;
    final desembolso = comparada.desembolsoCentavos;
    final metragem = opcao.metragemPacote;
    final estado = switch (comparada.estado) {
      EstadoComparacao.comparavel => null,
      EstadoComparacao.identidadeIncerta =>
        opcao.conteudo == null
            ? 'Confira o conteúdo da embalagem.'
            : 'Confira se é comparável à referência.',
      EstadoComparacao.incompativel => 'Opção incompatível com a referência.',
      EstadoComparacao.dadosInvalidos => 'Confira conteúdo, preço ou moeda.',
      EstadoComparacao.ofertaIndisponivel => 'Confira as condições da oferta.',
    };
    final cartao = Card(
      color: visual?.fundo,
      surfaceTintColor: visual == null ? null : Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    opcao.nome.isEmpty ? 'Produto a conferir' : opcao.nome,
                    style: tema.textTheme.titleMedium?.copyWith(color: texto),
                  ),
                ),
                IconButton(
                  tooltip: 'Remover opção',
                  onPressed: () => setState(() {
                    _opcoes.remove(opcao);
                    if (_opcoes.length < 2) _mostrarResultado = false;
                    if (identical(_referencia, opcao)) _referencia = null;
                  }),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (metragem != null)
              Text.rich(
                TextSpan(
                  text:
                      '${metragem.rolos} ${metragem.rolos == 1 ? 'rolo' : 'rolos'}'
                      ' × ${_formatarMetros(metragem.metrosPorRolo)} m = ',
                  children: [
                    TextSpan(
                      text:
                          '${_formatarMetros(metragem.totalMetros)} m no total',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              )
            else if (opcao.conteudo case final conteudo?)
              Text(
                opcao.base == BaseComparacao.cemMetros
                    ? '${_formatarMetros(conteudo / 100)} m no total'
                    : '${_conteudoLegivel(conteudo, opcao.base)} por embalagem',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            if (preco != null)
              Text('${_dinheiro(preco.valor, moeda)} por embalagem'),
            if (opcao.precos.length > 1)
              DropdownButton<int>(
                isExpanded: true,
                value: opcao.indicePreco,
                items: [
                  for (final (i, oferta) in opcao.precos.indexed)
                    DropdownMenuItem(value: i, child: Text(oferta.descricao)),
                ],
                onChanged: (valor) {
                  if (valor == null) return;
                  setState(() {
                    opcao.indicePreco = valor;
                    opcao.precoCorrigido = null;
                    opcao.minimoConfirmado = null;
                  });
                },
              ),
            if (preco?.condicao case final condicao?) Text(condicao),
            if (preco?.exigeCartao == true)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tenho o cartão'),
                value: opcao.temCartao,
                onChanged: (valor) =>
                    setState(() => opcao.temCartao = valor ?? false),
              ),
            if (_mostrarResultado && equivalente != null)
              Text(
                '${_dinheiro(equivalente.toDouble() / 100, moeda)} por ${_base(opcao.base)}',
                style: tema.textTheme.titleMedium?.copyWith(color: texto),
              ),
            if (visual != null)
              Text(
                visual.rotulo,
                style: TextStyle(color: texto, fontWeight: FontWeight.w600),
              ),
            if (desembolso != null)
              Text(
                '${opcao.quantidade} embalagem(ns): ${_dinheiro(desembolso.toDouble() / 100, moeda)}',
              ),
            if (_mostrarResultado && estado != null) Text(estado),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => _conferir(opcao, referencia),
                  child: const Text('Conferir'),
                ),
                if (_mostrarResultado &&
                    !identical(referencia, opcao) &&
                    opcao.grupo != null &&
                    !opcao.revisar)
                  TextButton(
                    onPressed: () => setState(() => _referencia = opcao),
                    child: const Text('Usar como referência'),
                  ),
                FilledButton.tonal(
                  onPressed: opcao.podeEscolher ? () => _escolher(opcao) : null,
                  child: const Text('Escolher'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (visual == null) return cartao;
    return Theme(
      data: tema.copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: visual.texto),
        textTheme: tema.textTheme.apply(
          bodyColor: visual.texto,
          displayColor: visual.texto,
        ),
      ),
      child: cartao,
    );
  }
}

String _conteudoLegivel(int valor, BaseComparacao base) {
  if (valor >= 1000 &&
      (base == BaseComparacao.litro || base == BaseComparacao.quilo)) {
    final unidade = base == BaseComparacao.litro ? 'L' : 'kg';
    return '${_formatarMetros(valor / 1000)} $unidade';
  }
  if (valor == 1 && base == BaseComparacao.unidade) return '1 unidade';
  return '$valor ${_medida(base)}';
}

String _formatarMetros(double metros) =>
    NumberFormat('#,##0.###', 'pt_BR').format(metros);

String _base(BaseComparacao base) => switch (base) {
  BaseComparacao.unidade => 'unidade',
  BaseComparacao.rolo => 'rolo',
  BaseComparacao.quilo => 'kg',
  BaseComparacao.litro => 'litro',
  BaseComparacao.cemMetros => '100 m',
};

String _medida(BaseComparacao base) => switch (base) {
  BaseComparacao.quilo => 'g',
  BaseComparacao.litro => 'ml',
  BaseComparacao.cemMetros => 'cm',
  BaseComparacao.rolo => 'rolos',
  BaseComparacao.unidade => 'unidades',
};

String _dinheiro(double valor, String? moeda) => moeda == null
    ? '${valor.toStringAsFixed(2).replaceAll('.', ',')} (moeda a conferir)'
    : NumberFormat.simpleCurrency(locale: 'pt_BR', name: moeda).format(valor);

String? _inteiroPositivo(String? texto) {
  final valor = int.tryParse(texto?.trim() ?? '');
  return valor == null || valor <= 0 ? 'Informe um inteiro positivo.' : null;
}

double? _decimal(String texto) =>
    double.tryParse(texto.trim().replaceAll(',', '.'));
