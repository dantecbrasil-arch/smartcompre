import 'dart:async';

import 'package:flutter/material.dart';
import '../models/etiqueta_produto.dart';
import '../models/gtin.dart';
import '../models/item_compra.dart';
import '../models/opcao_preco.dart';
import '../services/relatos_ocr.dart';
import '../services/envio_relatos_ocr.dart';
import '../data/catalogo/catalogo_repository.dart';
import '../data/catalogo/base_mercado.dart';
import '../core/tipos_estabelecimento.dart';
import '../data/catalogo/produto_catalogo.dart';
import '../core/constants/categorias_por_tipo.dart';
import '../core/utils/calculo_subtotal.dart';
import '../core/utils/ordenacao_alfabetica.dart';
import '../data/catalogo/categorias_por_tipo_repository.dart';

class CadastroItemScreen extends StatefulWidget {
  final String produto;
  final double? precoKg;
  final double? total;
  final String? moeda;
  final double? peso;
  final String tipoEstabelecimento;
  final List<OpcaoPreco> opcoesPreco;
  final bool revisarLeitura;
  final DiagnosticoOcr? diagnostico;
  final int quantidadeInicial;
  final OpcaoPreco? opcaoInicial;

  const CadastroItemScreen({
    super.key,
    required this.produto,
    required this.tipoEstabelecimento,
    this.peso,
    this.precoKg,
    this.total,
    this.moeda,
    this.opcoesPreco = const [],
    this.revisarLeitura = false,
    this.diagnostico,
    this.quantidadeInicial = 1,
    this.opcaoInicial,
    
  });

  CadastroItemScreen.daEtiqueta({
    Key? key,
    required EtiquetaProduto etiqueta,
    required String tipoEstabelecimento,
    DiagnosticoOcr? diagnostico,
    int quantidadeInicial = 1,
    OpcaoPreco? opcaoInicial,
  }) : this(
    key: key,
    tipoEstabelecimento: tipoEstabelecimento,
    produto: etiqueta.produto,
    peso: etiqueta.peso,
    precoKg: etiqueta.precoKg,
    total: etiqueta.total,
    moeda: etiqueta.moeda,
    opcoesPreco: etiqueta.opcoesPreco,
    revisarLeitura: etiqueta.requerRevisao,
    diagnostico: diagnostico,
    quantidadeInicial: quantidadeInicial,
    opcaoInicial: opcaoInicial,
  );

  @override
  State<CadastroItemScreen> createState() =>
      _CadastroItemScreenState();
}

class _CadastroItemScreenState
    extends State<CadastroItemScreen> {

  final _catalogo = CatalogoRepository.instance;
  Gtin? _gtin;
  String? _descricaoGtin;
  String? _nomeDaBase;
  bool _categoriaManual = false;
  bool _editouProduto = false;

  void _sugerirCategoria() {
    if (_categoriaManual ||
        widget.tipoEstabelecimento != TiposEstabelecimento.mercado) {
      return;
    }
    final nome = produtoController.text;
    final tipo = widget.tipoEstabelecimento;
    final base = !_editouProduto && _nomeDaBase != null
        ? BaseMercado.embalagens[_gtin?.chave]
        : null;
    categoriaSelecionada = _catalogo.buscarProduto(nome, tipo)?.categoria ??
        BaseMercado.categoria(nome, tipo) ?? base?.categoria ?? 'Outros';
  }
  bool _consultaGtinConcluida = false;
  bool _confirmarGtin = false;
  bool _salvandoGtin = false;


  late TextEditingController produtoController;
  late TextEditingController pesoController;
  late TextEditingController precoController;
  late TextEditingController totalController;
  late final TextEditingController _totalPorKgController;

  late final double? _totalOcrOriginal;
  late final bool _leituraPorKg;
  late bool _porKg;
  OpcaoPreco? _opcaoSelecionada;
  OpcaoPreco? _atacadoConfirmado;
  final _chaveAviso = GlobalKey();
  String? _aviso;
  bool _relatando = false;
  String? _estadoRelato;
  String? _idRelatoAcompanhado;
  StreamSubscription<String>? _confirmacoesRelato;

  Iterable<OpcaoPreco> get _opcoesPreco => widget.opcoesPreco.map(
    (opcao) => opcao.atacado ? _atacadoConfirmado ?? opcao : opcao,
  );

      bool erroPeso = false;
      bool erroPreco = false;

      String categoriaSelecionada = 'Hortifruti';
      List<String> categoriasDisponiveis = [];
      int quantidade = 1;

 
@override
void initState() {
  super.initState();


  produtoController =
      TextEditingController(
    text: widget.produto,
  );

  pesoController =
    TextEditingController(
  text: widget.peso?.toString() ?? '',
);

precoController =
    TextEditingController(
  text: widget.precoKg?.toString() ?? '',
);

  _leituraPorKg = (widget.peso ?? 0) > 0 || (widget.precoKg ?? 0) > 0;
  _porKg = _leituraPorKg;
  quantidade = widget.quantidadeInicial > 0 ? widget.quantidadeInicial : 1;
  final opcao = widget.opcaoInicial;
  if (!_porKg && opcao != null && widget.opcoesPreco.contains(opcao) &&
      opcao.disponivelPara(quantidade)) {
    _opcaoSelecionada = opcao;
  }
  _totalOcrOriginal = widget.total;
  final totalLido = (_opcaoSelecionada?.valor ?? _totalOcrOriginal)?.toString() ?? '';
  totalController = TextEditingController(text: _porKg ? '' : totalLido);
  _totalPorKgController = TextEditingController(text: _porKg ? totalLido : '');

  final produtoExistente =
      _catalogo.buscarProduto(
    widget.produto,
    widget.tipoEstabelecimento,
  );

  if (produtoExistente != null) {
    categoriaSelecionada =
        produtoExistente.categoria;

    debugPrint(
      'CATEGORIA RECUPERADA: '
      '${produtoExistente.categoria}',
    );
  }
  _sugerirCategoria();
  _carregarCategorias();
  _consultarGtin();

  debugPrint(
    'CATEGORIA INICIAL: $categoriaSelecionada',
  );
}

Future<void> _carregarCategorias() async {
  final categoriasPadrao =
      CategoriasPorTipo.obter(
    widget.tipoEstabelecimento,
  );

  final categoriasUsuario =
      await CategoriasPorTipoRepository
          .obterCategorias(
    widget.tipoEstabelecimento,
  );

  final resultado = combinarCategoriasOrdenadas(
    categoriasPadrao,
    categoriasUsuario,
    categoriaSelecionada: categoriaSelecionada,
  );

  if (!mounted) return;

  setState(() {
    categoriasDisponiveis = resultado.categorias;
    categoriaSelecionada =
        resultado.categoriaSelecionada!;
  });
}

  Future<void> _consultarGtin() async {
    final diagnostico = widget.diagnostico;
    final codigo = diagnostico?.codigoBarras;
    final formato = diagnostico?.formatoCodigoBarras;
    if (codigo == null || formato == null) return;

    _gtin = Gtin.ler(codigo, formato);
    final chave = _gtin?.chave;
    if (chave == null) return;
    try {
      final descricao = await _catalogo.buscarDescricaoPorGtin(chave);
      if (!mounted) return;
      setState(() {
        _descricaoGtin = descricao;
        if (descricao == null && widget.tipoEstabelecimento == TiposEstabelecimento.mercado) {
          _nomeDaBase = BaseMercado.embalagens[chave]?.nome;
          if (!_editouProduto && _nomeDaBase != null) {
            if (produtoController.text.trim().isEmpty) {
              produtoController.text = _nomeDaBase!;
            }
            _sugerirCategoria();
          }
        }
        _consultaGtinConcluida = true;
      });
    } catch (erro) {
      debugPrint('Falha na consulta do catálogo GTIN: ${erro.runtimeType}');
    }
  }

  String _descricaoNormalizada(String descricao) =>
      descricao.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();

  Widget _informacaoGtin(String codigo) {
    final descricao = _descricaoGtin;
    final estado = _gtin?.estado;
    final mensagem = switch (estado) {
      EstadoGtin.invalido => 'Código inválido. Confira a etiqueta.',
      EstadoGtin.restrito => 'Código de circulação restrita. Confira a etiqueta.',
      _ when descricao != null =>
        _descricaoNormalizada(descricao) ==
                _descricaoNormalizada(produtoController.text)
            ? 'Catálogo local: $descricao'
            : 'Confira produto e embalagem. Catálogo local: $descricao',
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Código de barras lido: $codigo'),
        if (mensagem != null) Text(mensagem),
        if (_nomeDaBase case final nome?) ...[
          Text('Base do SmartCompre: $nome'),
          if (_descricaoNormalizada(nome) != _descricaoNormalizada(produtoController.text))
            TextButton(
              onPressed: _salvandoGtin ? null : () => setState(() {
                produtoController.text = nome;
                _confirmarGtin = false;
                _sugerirCategoria();
              }),
              child: const Text('Conferir embalagem e usar este nome'),
            ),
        ],
        if (_consultaGtinConcluida && descricao == null)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Confirmo este código, produto e embalagem'),
            value: _confirmarGtin,
            onChanged: _salvandoGtin
                ? null
                : (valor) => setState(() => _confirmarGtin = valor == true),
          ),
      ],
    );
  }

  Future<bool> _salvarVinculoGtin() async {
    final chave = _gtin?.chave;
    if (!_confirmarGtin || chave == null) return true;
    final descricao = produtoController.text.trim();
    if (descricao.isEmpty) {
      _avisar('INFORME O PRODUTO E A EMBALAGEM PARA CONFIRMAR O CÓDIGO.');
      return false;
    }

    setState(() => _salvandoGtin = true);
    try {
      if (await _catalogo.confirmarDescricaoPorGtin(chave, descricao)) {
        return true;
      }
      if (mounted) {
        _avisar('CÓDIGO JÁ VINCULADO OU INDISPONÍVEL. CONFIRA O CATÁLOGO.');
      }
    } catch (erro) {
      if (mounted) _avisar('NÃO FOI POSSÍVEL CONFIRMAR O CÓDIGO.');
    } finally {
      if (mounted) setState(() => _salvandoGtin = false);
    }
    return false;
  }

  double _lerValor(TextEditingController controller) =>
      double.tryParse(controller.text.replaceAll(',', '.')) ?? 0;

  double _calcularSubtotal(int quantidade) {
    if (!_porKg) {
      return calcularSubtotal(
        preco: _lerValor(totalController),
        quantidade: quantidade,
      );
    }
    final peso = _lerValor(pesoController);
    final preco = _lerValor(precoController);
    if (!peso.isFinite || !preco.isFinite || peso <= 0 || preco <= 0) return 0;
    return calcularSubtotal(peso: peso, preco: preco, quantidade: quantidade);
  }

  void atualizarTotal() {
    if (_lerValor(pesoController) > 0 && _lerValor(precoController) > 0) {
      _totalPorKgController.text = _calcularSubtotal(1).toStringAsFixed(2);
    }
    setState(() {
      _aviso = null;
      erroPeso = false;
      erroPreco = false;
    });
  }

  void _alternarVenda(bool porKg) {
    if (_porKg == porKg) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _porKg = porKg;
      _aviso = null;
      erroPeso = false;
      erroPreco = false;
    });
  }

  void _alterarQuantidade(int variacao) {
    if (quantidade + variacao < 1) return;
    setState(() {
      quantidade += variacao;
      if (_opcaoSelecionada?.disponivelPara(quantidade) == false) {
        _opcaoSelecionada = null;
        totalController.clear();
      }
    });
  }

  void _escolherOpcao(OpcaoPreco opcao) {
    if (!opcao.disponivelPara(quantidade)) return;
    setState(() {
      _opcaoSelecionada = opcao;
      _aviso = null;
      totalController.text = opcao.valor.toStringAsFixed(2);
    });
  }

  Future<void> _confirmarMinimo(OpcaoPreco opcao) async {
    final formulario = GlobalKey<FormState>();
    int? quantidadeConfirmada;
    final minimo = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Conferir mínimo de atacado'),
        content: Form(
          key: formulario,
          child: TextFormField(
            initialValue: opcao.minimoSugerido?.toString(),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Mínimo na etiqueta'),
            validator: (texto) {
              final valor = int.tryParse(texto?.trim() ?? '');
              return valor == null || valor <= 0
                  ? 'Informe uma quantidade inteira positiva.'
                  : null;
            },
            onSaved: (texto) => quantidadeConfirmada = int.parse(texto!.trim()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final estado = formulario.currentState!;
              if (!estado.validate()) return;
              estado.save();
              Navigator.pop(context, quantidadeConfirmada);
            },
            child: const Text('Confirmar mínimo'),
          ),
        ],
      ),
    );
    if (!mounted || minimo == null) return;
    setState(() {
      _atacadoConfirmado = OpcaoPreco(
        descricao: opcao.descricao,
        valor: opcao.valor,
        quantidadeMinima: minimo,
        exigeCartao: opcao.exigeCartao,
      );
    });
  }

  Widget _mostrarOpcao(OpcaoPreco opcao) {
    final disponivel = opcao.disponivelPara(quantidade);
    final condicao = opcao.condicao;
    return ListTile(
      dense: true,
      minTileHeight: 46,
      minVerticalPadding: 4,
      title: Wrap(
        spacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(opcao.descricao, style: const TextStyle(fontSize: 16)),
          Text(
            _formatarReais(opcao.valor),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      subtitle: condicao == null
          ? null
          : Text(condicao, style: const TextStyle(fontSize: 14)),
      contentPadding: EdgeInsets.zero,
      trailing: _opcaoSelecionada == opcao ? const Icon(Icons.check) : null,
      selected: _opcaoSelecionada == opcao,
      selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
      enabled: disponivel,
      onTap: disponivel ? () => _escolherOpcao(opcao) : null,
    );
  }

  String _formatarReais(double valor) =>
      'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';

  void _avisar(String mensagem, {bool peso = false, bool preco = false}) {
    setState(() {
      _aviso = mensagem;
      erroPeso = peso;
      erroPreco = preco;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _aviso != mensagem) return;
      final aviso = _chaveAviso.currentContext;
      if (aviso != null) Scrollable.ensureVisible(aviso);
    });
  }

  Map<String, Object?> _camposDoRelato() => {
    'nome': produtoController.text,
    'vendaPorKg': _porKg,
    if (_porKg) 'peso': pesoController.text,
    if (_porKg) 'precoKg': precoController.text,
    'total': (_porKg ? _totalPorKgController : totalController).text,
    'quantidade': quantidade,
    if (!_porKg && _opcaoSelecionada != null)
      'opcaoSelecionada': _opcaoSelecionada!.descricao,
    if (_atacadoConfirmado case final atacado?)
      'minimoAtacadoConfirmado': atacado.quantidadeMinima,
  };

  // Apenas o cadastro que originou o relato pode gerar o complemento.
  static Future<void> _complementarRelato(
    DiagnosticoOcr diagnostico,
    Map<String, Object?> campos,
  ) async {
    try {
      await RelatosOcr.salvar(
        diagnostico,
        campos,
        incluirRecorte: false,
        enviarEquipe: true,
      );
      EnvioRelatosOcr.instancia.despertar();
    } catch (erro) {
      debugPrint('Falha ao gravar complemento OCR: ${erro.runtimeType}');
    }
  }

  Future<void> _relatar(DiagnosticoOcr diagnostico) async {
    if (_relatando || _idRelatoAcompanhado != null) return;
    setState(() {
      _relatando = true;
      _estadoRelato = null;
    });
    String? estado;
    final envio = EnvioRelatosOcr.instancia;
    final enviarEquipe = envio.disponivel;
    try {
      final salvo = await RelatosOcr.salvar(
        diagnostico,
        _camposDoRelato(),
        incluirRecorte: diagnostico.recorte != null,
        enviarEquipe: enviarEquipe,
      );
      if (enviarEquipe) {
        estado = 'Envio pendente.';
        if (mounted) {
          _idRelatoAcompanhado = salvo.id;
          _confirmacoesRelato ??= envio.enviados.listen((id) {
            if (mounted && id == _idRelatoAcompanhado) {
              setState(() => _estadoRelato = 'Enviado');
            }
          });
        }
        envio.despertar();
      } else {
        estado = switch (salvo.automatico) {
        'exportado' => 'Relato salvo no aparelho e na pasta vinculada.',
        'falhou' => 'Relato salvo no aparelho. Use a exportação manual.',
        _ => 'Relato salvo no aparelho.',
        };
      }
    } catch (_) {
      estado = 'Não foi possível salvar o relato.';
    } finally {
      if (mounted) {
        setState(() {
          _relatando = false;
          _estadoRelato = estado;
        });
      }
    }
  }

  Future<void> _salvar() async {
    if (_salvandoGtin || ModalRoute.of(context)?.isCurrent != true) return;

    final peso = _porKg ? _lerValor(pesoController) : 0.0;
    final preco = _porKg ? _lerValor(precoController) : 0.0;

    if (_porKg && (!peso.isFinite || peso <= 0)) {
      _avisar('INSIRA O PESO PARA SALVAR.', peso: true);
      return;
    }

    if (_porKg && (!preco.isFinite || preco <= 0)) {
      _avisar('INSIRA O PREÇO/KG PARA SALVAR.', preco: true);
      return;
    }

    if (widget.revisarLeitura || widget.opcoesPreco.isNotEmpty || _porKg != _leituraPorKg) {
      final subtotal = _calcularSubtotal(quantidade);
      if (produtoController.text.trim().isEmpty ||
          !subtotal.isFinite ||
          subtotal <= 0 ||
          (!_porKg && _opcaoSelecionada?.disponivelPara(quantidade) == false)) {
        _avisar('CONFIRA O PRODUTO E INFORME UM PREÇO VÁLIDO.');
        return;
      }
    }

    setState(() {
      _aviso = null;
      erroPeso = false;
      erroPreco = false;
    });

    final totalOcr = _totalOcrOriginal;
    if (_porKg && _leituraPorKg && totalOcr != null && totalOcr > 0) {
      final valorPorEmbalagem = _calcularSubtotal(1);
      final ocrEmCentavos = double.parse(totalOcr.toStringAsFixed(2)) * 100;
      final calculadoEmCentavos = valorPorEmbalagem * 100;
      if (ocrEmCentavos.isFinite &&
          calculadoEmCentavos.isFinite &&
          (ocrEmCentavos.round() - calculadoEmCentavos.round()).abs() > 100) {
        final usarCalculado = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('⚠️ Possível erro de leitura'),
            content: Text(
              'Peso por embalagem: ${peso.toString().replaceAll('.', ',')} kg\n'
              'Preço/kg: ${_formatarReais(preco)}\n'
              'Total original do OCR: ${_formatarReais(totalOcr)}\n'
              'Valor calculado por embalagem: ${_formatarReais(valorPorEmbalagem)}',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  if (ModalRoute.of(context)?.isCurrent == true) {
                    Navigator.pop(context);
                  }
                },
                child: const Text('Corrigir'),
              ),
              TextButton(
                onPressed: () {
                  if (ModalRoute.of(context)?.isCurrent == true) {
                    Navigator.pop(context, true);
                  }
                },
                child: const Text('Usar valor calculado'),
              ),
            ],
          ),
        );
        if (!mounted ||
            usarCalculado != true ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
      }
    }

    if (_confirmarGtin) {
      final confirmado = await _salvarVinculoGtin();
      if (!mounted || !confirmado || ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
    }

    final item = ItemCompra(
      produto: produtoController.text,
      categoria: categoriaSelecionada,
      moeda: widget.moeda,
      peso: peso,
      quantidade: quantidade,
      precoKg: _porKg ? preco : _lerValor(totalController),
      total: _calcularSubtotal(quantidade),
    );

    debugPrint('SALVANDO CATEGORIA: $categoriaSelecionada');
    debugPrint(
      'ITEM FINAL => '
      '${item.produto} | ${item.peso} | ${item.precoKg} | ${item.total}',
    );

    _catalogo.salvarProduto(
      ProdutoCatalogo(
        nome: produtoController.text,
        categoria: categoriaSelecionada,
        tipoEstabelecimento: widget.tipoEstabelecimento,
      ),
    );

    debugPrint('PRODUTO ADICIONADO AO CATALOGO');
    final id = _idRelatoAcompanhado;
    final diagnostico = widget.diagnostico;
    if (id != null && diagnostico != null) {
      final campos = {
        ..._camposDoRelato(),
        'relatoOriginalId': id,
        'etapa': 'cadastro_salvo',
        'subtotal': item.total,
        'moeda': widget.moeda,
      };
      _idRelatoAcompanhado = null;
      unawaited(_complementarRelato(diagnostico, campos));
    }
    Navigator.pop(context, item);
  }


  @override
  void dispose() {
    _confirmacoesRelato?.cancel();
    produtoController.dispose();
    pesoController.dispose();
    precoController.dispose();
    totalController.dispose();
    _totalPorKgController.dispose();
    super.dispose();
  }

  Widget _campoDecimal(
    TextEditingController controller,
    String label, {
    String? erro,
    String? ajuda,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        isDense: true,
        labelText: label,
        errorText: erro,
        helperText: ajuda,
      ),
      onChanged: onChanged,
    );
  }

  Widget _rodape() {
    final subtotal = Text(
      'Subtotal: ${_formatarReais(_calcularSubtotal(quantidade))}',
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    );
    final quantidadeBotoes = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Diminuir quantidade',
          onPressed: quantidade > 1 ? () => _alterarQuantidade(-1) : null,
          icon: const Icon(Icons.remove),
        ),
        Semantics(
          label: 'Quantidade',
          child: Text(quantidade.toString()),
        ),
        IconButton(
          tooltip: 'Aumentar quantidade',
          onPressed: () => _alterarQuantidade(1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
    final salvar = ElevatedButton.icon(
      onPressed: _relatando || _salvandoGtin ? null : _salvar,
      icon: const Icon(Icons.check),
      label: const Text('Salvar', style: TextStyle(fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF176B3A),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
      ),
    );

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: LayoutBuilder(
            builder: (context, limites) {
              final escala = MediaQuery.textScalerOf(context).scale(16) / 16;
              final linhaUnica = limites.maxWidth >= 465 * escala;
              if (linhaUnica) {
                return Row(
                  children: [
                    quantidadeBotoes,
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: subtotal,
                      ),
                    ),
                    salvar,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  subtotal,
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      quantidadeBotoes,
                      salvar,
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categorias = combinarCategoriasOrdenadas(
      categoriasDisponiveis,
      const [],
      categoriaSelecionada: categoriaSelecionada,
    );

    return LayoutBuilder(
      builder: (context, limites) {
        final altura = limites.maxHeight - MediaQuery.viewInsetsOf(context).bottom;
        return Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: altura < 160
              ? null
              : AppBar(
                  toolbarHeight: altura < 300 ? 44 : 56,
                  title: const Text('Cadastrar Produto'),
                ),
          body: Column(
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_aviso case final aviso?)
                          Semantics(
                            key: _chaveAviso,
                            liveRegion: true,
                            child: Text(
                              aviso,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        TextField(
                          controller: produtoController,
                          readOnly: _salvandoGtin,
                          minLines: 1,
                          maxLines: 2,
                          onChanged: (_) {
                            setState(() {
                              _editouProduto = true;
                              _aviso = null;
                              _confirmarGtin = false;
                              _sugerirCategoria();
                            });
                          },
                          decoration: const InputDecoration(
                            labelText: 'Produto',
                            isDense: true,
                          ),
                        ),
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Categoria',
                            isDense: true,
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: categorias.categoriaSelecionada,
                              isExpanded: true,
                              isDense: true,
                              items: [
                                for (final categoria in categorias.categorias)
                                  DropdownMenuItem(
                                    value: categoria,
                                    child: Text(categoria, overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: (categoria) {
                                if (categoria == null) return;
                                setState(() {
                                  _categoriaManual = true;
                                  categoriaSelecionada = categoria;
                                });
                                debugPrint('CATEGORIA SELECIONADA: $categoria');
                              },
                            ),
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Por unidade'),
                              selected: !_porKg,
                              onSelected: (_) => _alternarVenda(false),
                            ),
                            ChoiceChip(
                              label: const Text('Por kg'),
                              selected: _porKg,
                              onSelected: (_) => _alternarVenda(true),
                            ),
                          ],
                        ),
                        if (widget.diagnostico?.codigoBarras
                            case final String codigo)
                          _informacaoGtin(codigo),
                        if (widget.revisarLeitura)
                          const Text('Confira a leitura e complete os dados antes de salvar.'),
                        if (widget.diagnostico case final diagnostico?)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFAE3800),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _relatando || _idRelatoAcompanhado != null
                                  ? null
                                  : () => _relatar(diagnostico),
                              icon: const Icon(Icons.flag_outlined),
                              label: const Text('Relatar erro de leitura'),
                            ),
                          ),
                        if (_estadoRelato case final estado?)
                          Semantics(liveRegion: true, child: Text(estado)),
                        if (_porKg) ...[
                          _campoDecimal(
                            pesoController,
                            'Peso por embalagem (kg)',
                            erro: erroPeso ? 'Peso obrigatório' : null,
                            onChanged: (_) => atualizarTotal(),
                          ),
                          _campoDecimal(
                            precoController,
                            'Preço/Kg',
                            erro: erroPreco ? 'Preço/Kg obrigatório' : null,
                            onChanged: (_) => atualizarTotal(),
                          ),
                          _campoDecimal(_totalPorKgController, 'Total'),
                        ] else ...[
                          if (widget.opcoesPreco.isNotEmpty) ...[
                            const Text('Escolha um preço ou informe o valor no campo Total.'),
                            for (final opcao in _opcoesPreco) ...[
                              _mostrarOpcao(opcao),
                              if (opcao.atacado && opcao.quantidadeMinima == null)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    onPressed: () => _confirmarMinimo(opcao),
                                    child: const Text('Conferir mínimo de atacado'),
                                  ),
                                ),
                            ],
                            if (_opcaoSelecionada?.atacado != true &&
                                _opcoesPreco.any((opcao) => opcao.atacado && opcao.disponivelPara(quantidade)))
                              const Text('Atacado disponível para esta quantidade.'),
                          ],
                          _campoDecimal(
                            totalController,
                            'Total',
                            ajuda: 'Preço de uma unidade ou pacote',
                            onChanged: (_) => setState(() {
                              _opcaoSelecionada = null;
                              _aviso = null;
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              _rodape(),
            ],
          ),
        );
      },
    );
  }
}
