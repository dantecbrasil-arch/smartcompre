import 'package:flutter/material.dart';
import '../models/etiqueta_produto.dart';
import '../models/item_compra.dart';
import '../models/opcao_preco.dart';
import '../data/catalogo/catalogo_repository.dart';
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
    
  });

  CadastroItemScreen.daEtiqueta({
    Key? key,
    required EtiquetaProduto etiqueta,
    required String tipoEstabelecimento,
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
  );

  @override
  State<CadastroItemScreen> createState() =>
      _CadastroItemScreenState();
}

class _CadastroItemScreenState
    extends State<CadastroItemScreen> {

  final _catalogo = CatalogoRepository.instance;


  late TextEditingController produtoController;
  late TextEditingController pesoController;
  late TextEditingController precoController;
  late TextEditingController totalController;

  late final double? _totalOcrOriginal;
  OpcaoPreco? _opcaoSelecionada;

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

totalController =
    TextEditingController(
  text: widget.total?.toString() ?? '',
);

  _totalOcrOriginal = widget.total;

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
  _carregarCategorias();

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

  double _lerValor(TextEditingController controller) =>
      double.tryParse(controller.text.replaceAll(',', '.')) ?? 0;

  double _calcularSubtotal(int quantidade) {
    final peso = _lerValor(pesoController);
    final preco = _lerValor(precoController);
    if (peso > 0 && preco > 0) {
      return calcularSubtotal(peso: peso, preco: preco, quantidade: quantidade);
    }
    return calcularSubtotal(
      preco: _lerValor(totalController),
      quantidade: quantidade,
    );
  }

  void atualizarTotal() {
    if (_lerValor(pesoController) > 0 && _lerValor(precoController) > 0) {
      totalController.text = _calcularSubtotal(1).toStringAsFixed(2);
      _opcaoSelecionada = null;
    }
    setState(() {});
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
      totalController.text = opcao.valor.toStringAsFixed(2);
    });
  }

  Widget _mostrarOpcao(OpcaoPreco opcao) {
    final disponivel = opcao.disponivelPara(quantidade);
    final condicao = opcao.condicao;
    return ListTile(
      title: Text(opcao.descricao),
      subtitle: Text([
        _formatarReais(opcao.valor),
        ?condicao,
      ].join(' · ')),
      contentPadding: EdgeInsets.zero,
      trailing: _opcaoSelecionada == opcao ? const Icon(Icons.check) : null,
      selected: _opcaoSelecionada == opcao,
      enabled: disponivel,
      onTap: disponivel ? () => _escolherOpcao(opcao) : null,
    );
  }

  String _formatarReais(double valor) =>
      'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';

  Future<void> _salvar() async {
    if (ModalRoute.of(context)?.isCurrent != true) return;

    final peso = _lerValor(pesoController);
    final preco = _lerValor(precoController);
    final total = _lerValor(totalController);

    if (preco > 0 && peso <= 0) {
      setState(() {
        erroPeso = true;
        erroPreco = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('INSIRA O PESO PARA SALVAR.')),
      );
      return;
    }

    if (peso > 0 && preco <= 0) {
      setState(() {
        erroPreco = true;
        erroPeso = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('INSIRA O PREÇO/KG PARA SALVAR.')),
      );
      return;
    }

    if (widget.revisarLeitura || widget.opcoesPreco.isNotEmpty) {
      final subtotal = _calcularSubtotal(quantidade);
      if (produtoController.text.trim().isEmpty ||
          !subtotal.isFinite ||
          subtotal <= 0 ||
          _opcaoSelecionada?.disponivelPara(quantidade) == false) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CONFIRA O PRODUTO E INFORME UM PREÇO VÁLIDO.')),
        );
        return;
      }
    }

    setState(() {
      erroPeso = false;
      erroPreco = false;
    });

    final totalOcr = _totalOcrOriginal;
    if (peso > 0 && preco > 0 && totalOcr != null && totalOcr > 0) {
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

    final ehProdutoUnidade = peso <= 0 && preco <= 0 && total > 0;
    final item = ItemCompra(
      produto: produtoController.text,
      categoria: categoriaSelecionada,
      moeda: widget.moeda,
      peso: peso,
      quantidade: quantidade,
      precoKg: ehProdutoUnidade ? total : preco,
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
    Navigator.pop(context, item);
  }


  @override
  Widget build(BuildContext context) {

    final resultadoDropdown = combinarCategoriasOrdenadas(
      categoriasDisponiveis,
      const [],
      categoriaSelecionada: categoriaSelecionada,
    );
    final categoriasDropdown = resultadoDropdown.categorias;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Cadastrar Produto'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
  controller: produtoController,
  decoration: const InputDecoration(
    labelText: 'Produto',
  ),
),

TextField(
  controller: pesoController,
  onChanged: (_) => atualizarTotal(),
  keyboardType: const TextInputType.numberWithOptions(decimal: true),
  decoration: InputDecoration(
    labelText: 'Peso por embalagem (kg)',
    helperText: 'Somente para venda por kg',
    labelStyle: TextStyle(
      color: erroPeso ? Colors.red : null,
    ),
    errorText: erroPeso
        ? 'Peso obrigatório'
        : null,
  ),
),

const SizedBox(height: 16),



InputDecorator(
  decoration: const InputDecoration(
    labelText: 'Categoria',
  ),
  child: DropdownButtonHideUnderline(
    child: DropdownButton<String>(
      value: resultadoDropdown.categoriaSelecionada,
      isExpanded: true,
      items: categoriasDropdown
          .map(
            (categoria) => DropdownMenuItem(
              value: categoria,
              child: Text(categoria),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value == null) return;

        setState(() {
          categoriaSelecionada = value;
        });

        debugPrint(
          'CATEGORIA SELECIONADA: '
          '$categoriaSelecionada',
        );
      },
    ),
  ),
),

const SizedBox(height: 16),

TextField(
  controller: precoController,
  onChanged: (_) => atualizarTotal(),

  keyboardType: const TextInputType.numberWithOptions(
    decimal: true,
  ),
  decoration: InputDecoration(
    labelText: 'Preço/Kg',
    labelStyle: TextStyle(
      color: erroPreco ? Colors.red : null,
    ),
    errorText: erroPreco
        ? 'Preço/Kg obrigatório'
        : null,
  ),
),

const SizedBox(height: 16),

if (widget.revisarLeitura)
  const Text('Confira a leitura e complete os dados antes de salvar.'),
if (widget.opcoesPreco.isNotEmpty) ...[
  const Text('Escolha um preço ou informe o valor no campo Total.'),
  ...widget.opcoesPreco.map(_mostrarOpcao),
  if (_opcaoSelecionada?.atacado != true &&
      widget.opcoesPreco.any((opcao) => opcao.atacado && opcao.disponivelPara(quantidade)))
    const Text('Atacado disponível para esta quantidade.'),
],

TextField(
  controller: totalController,
  onChanged: (_) => setState(() => _opcaoSelecionada = null),
  keyboardType: const TextInputType.numberWithOptions(
    decimal: true,
  ),
  decoration: const InputDecoration(
    labelText: 'Total',
    helperText: 'Para venda por unidade, informe o preço do pacote',
  ),
),

const SizedBox(height: 16),

const Text(
  'Quantidade',
  style: TextStyle(
    fontWeight: FontWeight.bold,
  ),
),

const SizedBox(height: 8),

Row(
  mainAxisAlignment:
      MainAxisAlignment.center,
  children: [
    IconButton(
      onPressed: () => _alterarQuantidade(-1),
      icon: const Icon(Icons.remove),
    ),

    Text(
      quantidade.toString(),
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),

    IconButton(
      onPressed: () => _alterarQuantidade(1),
      icon: const Icon(Icons.add),
    ),
  ],
),

const SizedBox(height: 16),

Text(
  'Subtotal: ${_formatarReais(_calcularSubtotal(quantidade))}',
  style: const TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
  ),
),

            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: _salvar,
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
