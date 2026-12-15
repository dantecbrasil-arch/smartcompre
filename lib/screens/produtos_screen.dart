import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/listas_repository.dart';
import 'package:smartcompre/screens/camera_screen.dart';
import 'comparar_produtos_screen.dart';
import 'package:smartcompre/models/item_compra.dart';
import 'listas_screen.dart';
import '../core/constants/categorias_por_tipo.dart';
import '../core/utils/calculo_subtotal.dart';
import '../widgets/cartao_produto_lista.dart';
import '../core/utils/categoria_normalizer.dart';
import '../core/utils/nome_produto_manual_normalizer.dart';
import '../core/utils/ordenacao_alfabetica.dart';
import '../data/catalogo/categorias_por_tipo_repository.dart';

class ProdutosScreen extends StatefulWidget {
  final int listaId;

  final String nomeLocal;
  final String nomeLista;

  final String tipoEstabelecimento;

  const ProdutosScreen({
    super.key,
    required this.listaId,
    required this.nomeLocal,
    required this.nomeLista,
    required this.tipoEstabelecimento,
  });

  @override
  State<ProdutosScreen> createState() => _ProdutosScreenState();
}

class _ProdutosScreenState extends State<ProdutosScreen> {
  final List<Map<String, dynamic>> produtos = [];

  String filtroBusca = '';

  List<String> get categorias =>
      CategoriasPorTipo.obter(widget.tipoEstabelecimento);

  Future<ResultadoCategoriasOrdenadas> _carregarCategoriasDisponiveis({
    String? categoriaSelecionada,
  }) async {
    final categoriasPersonalizadas =
        await CategoriasPorTipoRepository.obterCategorias(
          widget.tipoEstabelecimento,
        );

    return combinarCategoriasOrdenadas(
      categorias,
      categoriasPersonalizadas,
      categoriaSelecionada: categoriaSelecionada,
    );
  }

  double total = 0.0;

  final formatoMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$ ');

  void recalcularTotal() {
    total = 0;

    for (var produto in produtos) {
      total += produto['subtotal'];
    }
  }

  Future<void> adicionarProduto() async {
    final categoriaInicial = categorias.isNotEmpty
        ? categorias.first
        : 'Outros';
    final resultadoCategorias = await _carregarCategoriasDisponiveis(
      categoriaSelecionada: categoriaInicial,
    );

    if (!mounted) return;

    final categoriasDropdown = resultadoCategorias.categorias;
    String categoriaSelecionada = resultadoCategorias.categoriaSelecionada!;

    final nomeController = TextEditingController();

    final pesoController = TextEditingController(text: '0');

    final quantidadeController = TextEditingController(text: '1');

    final precoController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return _DialogProduto(
              title: const Text('Adicionar Produto'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nomeController,
                    decoration: const InputDecoration(
                      labelText: 'Nome do Produto',
                    ),
                  ),
                  TextField(
                    controller: pesoController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Peso por embalagem (kg)',
                      helperText: 'Somente para venda por kg',
                    ),
                  ),
                  TextField(
                    controller: quantidadeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantidade'),
                  ),
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: categoriaSelecionada,
                        isExpanded: true,
                        items: categoriasDropdown.map((categoria) {
                          return DropdownMenuItem(
                            value: categoria,
                            child: Text(categoria),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            categoriaSelecionada = value;
                          });
                        },
                      ),
                    ),
                  ),
                  TextField(
                    controller: precoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Preço Unitário',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nome = normalizarNomeProdutoManual(
                      nomeController.text,
                    );

                    final quantidade =
                        int.tryParse(quantidadeController.text) ?? 1;

                    final textoPreco = precoController.text
                        .replaceAll('.', '')
                        .replaceAll(',', '.');

                    final preco = double.tryParse(textoPreco) ?? 0.0;

                    final peso =
                        double.tryParse(
                          pesoController.text.replaceAll(',', '.'),
                        ) ??
                        0;

                    final subtotal = calcularSubtotal(
                      peso: peso,
                      preco: preco,
                      quantidade: quantidade,
                    );

                    setState(() {
                      produtos.add({
                        'nome': nome,
                        'categoria': normalizarCategoria(categoriaSelecionada),
                        'peso': peso,
                        'quantidade': quantidade,
                        'preco': preco,
                        'subtotal': subtotal,
                      });

                      recalcularTotal();
                    });

                    final indiceLista = ListasRepository.listasSalvas
                        .indexWhere((lista) => lista['id'] == widget.listaId);

                    if (indiceLista != -1) {
                      ListasRepository.listasSalvas[indiceLista]['produtos'] =
                          produtos;

                      ListasRepository.listasSalvas[indiceLista]['total'] =
                          total;

                      await ListasRepository.salvarListas();
                    }

                    if (!context.mounted) return;

                    Navigator.pop(context);
                  },
                  child: const Text('Adicionar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> editarProduto(int index) async {
    final produto = produtos[index];

    final categoriaInicial = produto['categoria'] ?? 'Mercearia';

    final resultadoCategorias = await _carregarCategoriasDisponiveis(
      categoriaSelecionada: categoriaInicial,
    );

    if (!mounted) return;

    final indiceProduto = produtos.indexOf(produto);
    if (indiceProduto == -1) return;

    final categoriasDropdown = resultadoCategorias.categorias;
    String categoriaSelecionada = resultadoCategorias.categoriaSelecionada!;

    final nomeController = TextEditingController(text: produto['nome']);

    final quantidadeController = TextEditingController(
      text: produto['quantidade'].toString(),
    );

    final precoInicial = produto['preco'] as num;
    final textoPrecoInicial =
        precoInicial.toStringAsFixed(2).replaceAll('.', ',');
    final precoController = TextEditingController(text: textoPrecoInicial);

    final pesoController = TextEditingController(
      text: (produto['peso'] ?? 0).toString(),
    );

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return _DialogProduto(
              title: const Text('Editar Produto'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: pesoController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Peso por embalagem (kg)',
                      helperText: 'Somente para venda por kg',
                    ),
                  ),

                  TextField(
                    controller: nomeController,
                    decoration: const InputDecoration(
                      labelText: 'Nome do Produto',
                    ),
                  ),

                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: categoriaSelecionada,
                        isExpanded: true,
                        items: categoriasDropdown.map((categoria) {
                          return DropdownMenuItem(
                            value: categoria,
                            child: Text(categoria),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            categoriaSelecionada = value;
                          });
                        },
                      ),
                    ),
                  ),

                  TextField(
                    controller: quantidadeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantidade'),
                  ),
                  TextField(
                    controller: precoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Preço Unitário',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nome = normalizarNomeProdutoManual(
                      nomeController.text,
                    );

                    final quantidade =
                        int.tryParse(quantidadeController.text) ?? 1;

                    final textoPreco = precoController.text
                        .replaceAll('.', '')
                        .replaceAll(',', '.');

                    final preco = precoController.text == textoPrecoInicial
                        ? precoInicial
                        : double.tryParse(textoPreco) ?? 0.0;

                    final peso =
                        double.tryParse(
                          pesoController.text.replaceAll(',', '.'),
                        ) ??
                        0;
                    final alterouValores =
                        peso != (produto['peso'] ?? 0) ||
                        quantidade != produto['quantidade'] ||
                        preco != precoInicial;

                    setState(() {
                      produtos[indiceProduto] = {
                        ...produto,
                        'nome': nome,
                        'categoria': categoriaSelecionada,
                        if (alterouValores) ...{
                          'peso': peso,
                          'quantidade': quantidade,
                          'preco': preco,
                          'subtotal': calcularSubtotal(
                            peso: peso,
                            preco: preco,
                            quantidade: quantidade,
                          ),
                        },
                      };
                      recalcularTotal();
                    });

                    final indiceLista = ListasRepository.listasSalvas
                        .indexWhere((lista) => lista['id'] == widget.listaId);

                    if (indiceLista != -1) {
                      ListasRepository.listasSalvas[indiceLista]['produtos'] =
                          List<Map<String, dynamic>>.from(produtos);

                      ListasRepository.listasSalvas[indiceLista]['total'] =
                          total;

                      await ListasRepository.salvarListas();
                    }

                    if (!context.mounted) return;

                    Navigator.pop(context);
                  },
                  child: const Text('Salvar Alterações'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void excluirProduto(int index) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Excluir Produto'),
          content: Text('Deseja excluir ${produtos[index]['nome']}?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                setState(() {
                  produtos.removeAt(index);

                  recalcularTotal();
                });

                final indiceLista = ListasRepository.listasSalvas.indexWhere(
                  (lista) => lista['id'] == widget.listaId,
                );

                if (indiceLista != -1) {
                  ListasRepository.listasSalvas[indiceLista]['produtos'] =
                      List<Map<String, dynamic>>.from(produtos);

                  ListasRepository.listasSalvas[indiceLista]['total'] = total;

                  await ListasRepository.salvarListas();
                }

                if (!context.mounted) return;

                Navigator.pop(context);
              },
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _abrirCaptura(Widget tela) async {
    final item = await Navigator.of(
      context,
    ).push<ItemCompra>(MaterialPageRoute(builder: (_) => tela));
    if (!mounted || item == null) return;

    setState(() {
      produtos.insert(0, {
        'nome': item.produto,
        'peso': item.peso,
        'categoria': item.categoria,
        'quantidade': item.quantidade,
        'preco': item.precoKg ?? item.total ?? 0.0,
        'subtotal': item.total ?? 0.0,
      });
      recalcularTotal();
    });
    final indice = ListasRepository.listasSalvas.indexWhere(
      (lista) => lista['id'] == widget.listaId,
    );
    if (indice != -1) {
      final lista = ListasRepository.listasSalvas[indice];
      lista['produtos'] = List<Map<String, dynamic>>.from(produtos);
      lista['total'] = total;
      await ListasRepository.salvarListas();
    }
  }

  @override
  Widget build(BuildContext context) {
    final produtosFiltrados = produtos.asMap().entries.where((entrada) {
      return entrada.value['nome'].toLowerCase().contains(filtroBusca);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nomeLista),
        actions: [
          TextButton.icon(
            onPressed: () => _abrirCaptura(
              CompararProdutosScreen(
                tipoEstabelecimento: widget.tipoEstabelecimento,
              ),
            ),
            icon: const Icon(Icons.compare_arrows),
            label: const Text('Comparar'),
          ),
        ],
      ),
      body: SafeArea(
        child: _AreaProdutos(
          construir: (compacta) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '📍 ${widget.nomeLocal}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Produtos Adicionados',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (filtroBusca.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          filtroBusca = '';
                        });
                      },
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Voltar'),
                    ),

                  TextButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('Buscar Produto'),
                            content: TextField(
                              autofocus: true,
                              decoration: const InputDecoration(
                                hintText: 'Digite o nome...',
                              ),
                              onChanged: (value) {
                                setState(() {
                                  filtroBusca = value.toLowerCase();
                                });
                              },
                            ),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                child: const Text('Concluir'),
                              ),
                            ],
                          );
                        },
                      );
                    },
                    icon: const Icon(Icons.search),
                    label: const Text('Pesquisar'),
                  ),
                ],
              ),

              const SizedBox(height: 4),

              _dimensionarListaProdutos(
                compacta: compacta,
                child: produtosFiltrados.isEmpty
                    ? const Center(child: Text('Nenhum produto adicionado.'))
                    : ListView.builder(
                        key: PageStorageKey(widget.listaId),
                        itemCount: produtosFiltrados.length,
                        itemBuilder: (context, index) {
                          final entrada = produtosFiltrados[index];
                          final produto = entrada.value;

                          return CartaoProdutoLista.daLista(
                            produto: produto,
                            numero: index + 1,
                            editar: () => editarProduto(entrada.key),
                            excluir: () => excluirProduto(entrada.key),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 4),

              Text(
                '💰 Total: ${formatoMoeda.format(total)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _abrirCaptura(
                        CameraScreen(
                          tipoEstabelecimento: widget.tipoEstabelecimento,
                        ),
                      ),
                      icon: const Icon(Icons.photo_camera, size: 28),
                      label: const Text(
                        'Capturar',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: adicionarProduto,
                      icon: const Icon(Icons.edit, size: 28),
                      label: const Text(
                        'Digitar',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ListasScreen()),
                    );
                  },
                  icon: const Icon(Icons.list_alt),
                  label: const Text('Minhas Listas'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AreaProdutos extends StatelessWidget {
  final Widget Function(bool compacta) construir;

  const _AreaProdutos({required this.construir});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: LayoutBuilder(
        builder: (context, limites) {
          final compacta = limites.maxHeight < 420;
          return SingleChildScrollView(
            primary: false,
            child: SizedBox(
              height: compacta ? null : limites.maxHeight,
              child: construir(compacta),
            ),
          );
        },
      ),
    );
  }
}

Widget _dimensionarListaProdutos({
  required bool compacta,
  required Widget child,
}) {
  return compacta ? SizedBox(height: 144, child: child) : Expanded(child: child);
}

class _DialogProduto extends StatelessWidget {
  final Widget title;
  final Widget content;
  final List<Widget> actions;

  const _DialogProduto({
    required this.title,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: title,
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          content,
          const SizedBox(height: 16),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: 8,
            children: actions,
          ),
        ],
      ),
    );
  }
}
