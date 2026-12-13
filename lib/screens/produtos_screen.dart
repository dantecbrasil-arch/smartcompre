import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/listas_repository.dart';
import 'package:smartcompre/screens/camera_screen.dart';
import 'package:smartcompre/models/item_compra.dart';
import 'listas_screen.dart';
import '../core/constants/categorias_por_tipo.dart';
import '../core/utils/calculo_subtotal.dart';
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
            return AlertDialog(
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
            return AlertDialog(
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

  @override
  Widget build(BuildContext context) {
    final produtosFiltrados = produtos.asMap().entries.where((entrada) {
      return entrada.value['nome'].toLowerCase().contains(filtroBusca);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('🛒 Cadastro de Produtos')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.nomeLista,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                '📍 ${widget.nomeLocal}',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),

              const SizedBox(height: 20),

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

              const SizedBox(height: 10),

              Expanded(
                child: produtosFiltrados.isEmpty
                    ? const Center(child: Text('Nenhum produto adicionado.'))
                    : ListView.builder(
                        itemCount: produtosFiltrados.length,
                        itemBuilder: (context, index) {
                          final entrada = produtosFiltrados[index];
                          final produto = entrada.value;

                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text('${index + 1}'),
                              ),
                              title: Text(
                                '${produto['nome']} | '
                                '🏷️ ${produto['categoria']} | '
                                '⚖️ ${produto['peso'] ?? '-'} kg | '
                                '${produto['quantidade']} x '
                                '${formatoMoeda.format(produto['preco'])}',
                              ),
                              subtitle: Text(
                                'Subtotal: ${formatoMoeda.format(produto['subtotal'])}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      editarProduto(entrada.key);
                                    },
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      excluirProduto(entrada.key);
                                    },
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 10),

              Text(
                '💰 Total: ${formatoMoeda.format(total)}',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final item = await Navigator.push<ItemCompra>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CameraScreen(
                              tipoEstabelecimento: widget.tipoEstabelecimento,
                            ),
                          ),
                        );

                        if (!mounted) return;

                        if (item == null) {
                          return;
                        }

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

                        final indiceLista = ListasRepository.listasSalvas
                            .indexWhere(
                              (lista) => lista['id'] == widget.listaId,
                            );

                        if (indiceLista != -1) {
                          ListasRepository
                                  .listasSalvas[indiceLista]['produtos'] =
                              List<Map<String, dynamic>>.from(produtos);

                          ListasRepository.listasSalvas[indiceLista]['total'] =
                              total;

                          await ListasRepository.salvarListas();
                        }
                      },
                      icon: const Icon(Icons.photo_camera, size: 28),
                      label: const Text(
                        'Capturar',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(60),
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
                        minimumSize: const Size.fromHeight(60),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 60,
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

      bottomNavigationBar: Container(
        height: 120,
        color: Colors.grey.shade200,
        child: const Center(child: Text('Espaço para Banner')),
      ),
    );
  }
}
