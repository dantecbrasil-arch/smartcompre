import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/listas_repository.dart';
import 'camera_screen.dart';
import 'comparar_produtos_screen.dart';
import '../models/item_compra.dart';
import '../core/constants/categorias_por_tipo.dart';
import '../core/utils/calculo_subtotal.dart';
import '../widgets/cartao_produto_lista.dart';
import '../core/utils/categoria_normalizer.dart';
import '../core/utils/nome_produto_manual_normalizer.dart';
import '../core/utils/ordenacao_alfabetica.dart';
import '../data/catalogo/categorias_por_tipo_repository.dart';

class DetalheListaScreen extends StatefulWidget {
  final Map<String, dynamic> lista;

  const DetalheListaScreen({super.key, required this.lista});

  @override
  State<DetalheListaScreen> createState() => _DetalheListaScreenState();
}

class _DetalheListaScreenState extends State<DetalheListaScreen> {
  late List<Map<String, dynamic>> produtos;

  double get totalAtual {
    return produtos.fold(
      0.0,
      (total, produto) => total + (produto['subtotal'] as num).toDouble(),
    );
  }

  String get _tipoEstabelecimento {
    final tipo = widget.lista['tipo'];

    if (tipo is! String || tipo.trim().isEmpty) {
      return 'Outros';
    }

    return tipo;
  }

  Future<ResultadoCategoriasOrdenadas> _carregarCategoriasDoTipo({
    String? categoriaSelecionada,
  }) async {
    final categoriasPadrao = CategoriasPorTipo.obter(_tipoEstabelecimento);
    final categoriasPersonalizadas =
        await CategoriasPorTipoRepository.obterCategorias(_tipoEstabelecimento);

    return combinarCategoriasOrdenadas(
      categoriasPadrao,
      categoriasPersonalizadas,
      categoriaSelecionada: categoriaSelecionada,
    );
  }

  @override
  void initState() {
    super.initState();

    produtos = List<Map<String, dynamic>>.from(widget.lista['produtos'] ?? []);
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
      widget.lista['produtos'] = produtos;
      widget.lista['total'] = totalAtual;
    });
    await ListasRepository.salvarListas();
  }

  @override
  Widget build(BuildContext context) {
    final formatoMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$ ');

    final formatoData = DateFormat('dd/MM/yyyy');
    final valorData = widget.lista['data'];
    final dataCriacao = valorData is DateTime
        ? valorData
        : valorData is String
        ? DateTime.tryParse(valorData.trim())
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lista['nomeLista']),
        actions: [
          TextButton.icon(
            onPressed: () => _abrirCaptura(
              CompararProdutosScreen(tipoEstabelecimento: _tipoEstabelecimento),
            ),
            icon: const Icon(Icons.compare_arrows),
            label: const Text('Comparar'),
          ),
        ],
      ),
      body: SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: [
                Text('📍 ${widget.lista['nomeLocal'] ?? 'Local não informado'}'),
                Text('🏠 ${widget.lista['endereco'] ?? '-'}'),
                Text('🏷 ${widget.lista['tipo'] ?? '-'}'),
                Text(
                  '📅 ${dataCriacao == null ? 'Data não informada' : formatoData.format(dataCriacao)}',
                ),
              ],
            ),
            const SizedBox(height: 4),

            Expanded(
              child: ListView.builder(
                itemCount: produtos.length,
                itemBuilder: (context, index) {
                  final produto = produtos[index];

                  return CartaoProdutoLista.daLista(
                    produto: produto,
                    numero: produtos.length - index,
                    editar: () async {
                      final nomeController = TextEditingController(
                        text: produto['nome'],
                      );

                      final pesoController = TextEditingController(
                        text: (produto['peso'] ?? '').toString(),
                      );

                      final categoriaController = TextEditingController(
                        text: produto['categoria'],
                      );

                      final quantidadeController =
                          TextEditingController(
                            text: produto['quantidade'].toString(),
                          );

                      final precoController = TextEditingController(
                        text: produto['preco'].toString(),
                      );

                      final resultadoCategorias =
                          await _carregarCategoriasDoTipo(
                            categoriaSelecionada:
                                categoriaController.text,
                          );

                      if (!context.mounted) return;

                      categoriaController.text =
                          resultadoCategorias.categoriaSelecionada!;

                      await showDialog(
                        context: context,
                        builder: (context) {
                          return StatefulBuilder(
                            builder: (context, setDialogState) {
                              final categoriasDropdown =
                                  resultadoCategorias.categorias;

                              return AlertDialog(
                                title: const Text('Editar Produto'),
                                content: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: nomeController,
                                        decoration:
                                            const InputDecoration(
                                              labelText: 'Nome',
                                            ),
                                      ),

                                      const SizedBox(height: 4),
                                      InputDecorator(
                                        decoration:
                                            const InputDecoration(
                                              labelText: 'Categoria',
                                            ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: categoriaController
                                                .text,
                                            isExpanded: true,
                                            items: categoriasDropdown
                                                .map(
                                                  (categoria) =>
                                                      DropdownMenuItem(
                                                        value:
                                                            categoria,
                                                        child: Text(
                                                          categoria,
                                                        ),
                                                      ),
                                                )
                                                .toList(),
                                            onChanged: (valor) {
                                              categoriaController.text =
                                                  valor ?? 'Outros';
                                              setDialogState(() {});
                                            },
                                          ),
                                        ),
                                      ),

                                      const SizedBox(height: 4),

                                      TextField(
                                        controller: pesoController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration:
                                            const InputDecoration(
                                              labelText:
                                                  'Peso por embalagem (kg)',
                                              helperText:
                                                  'Somente para venda por kg',
                                            ),
                                      ),
                                      TextField(
                                        controller:
                                            quantidadeController,
                                        keyboardType:
                                            TextInputType.number,
                                        decoration:
                                            const InputDecoration(
                                              labelText: 'Quantidade',
                                            ),
                                      ),

                                      const SizedBox(height: 4),

                                      TextField(
                                        controller: precoController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration:
                                            const InputDecoration(
                                              labelText: 'Preço',
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                    },
                                    child: const Text('Cancelar'),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      final quantidade =
                                          int.tryParse(
                                            quantidadeController.text,
                                          ) ??
                                          0;

                                      final preco =
                                          double.tryParse(
                                            precoController.text
                                                .replaceAll(',', '.'),
                                          ) ??
                                          0;

                                      final peso =
                                          double.tryParse(
                                            pesoController.text
                                                .replaceAll(',', '.'),
                                          ) ??
                                          0;
                                      final nome =
                                          normalizarNomeProdutoManual(
                                            nomeController.text,
                                          );

                                      final alterouValores =
                                          peso != (produto['peso'] ?? 0) ||
                                          quantidade != produto['quantidade'] ||
                                          preco != produto['preco'];

                                      setState(() {
                                        produto['nome'] = nome;

                                        produto['categoria'] =
                                            categoriaController.text;

                                        if (alterouValores) {
                                          produto['peso'] = peso;
                                          produto['quantidade'] =
                                              quantidade;
                                          produto['preco'] = preco;
                                          produto['subtotal'] =
                                              calcularSubtotal(
                                                peso: peso,
                                                preco: preco,
                                                quantidade: quantidade,
                                              );
                                        }

                                        widget.lista['produtos'] =
                                            produtos;

                                        widget.lista['total'] = produtos
                                            .fold(
                                              0.0,
                                              (total, produto) =>
                                                  total +
                                                  (produto['subtotal']
                                                          as num)
                                                      .toDouble(),
                                            );
                                      });

                                      await ListasRepository.salvarListas();

                                      if (!context.mounted) return;

                                      Navigator.pop(context);

                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Produto atualizado!',
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text('Salvar'),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      );
                    },
                    excluir: () async {
                      final messenger = ScaffoldMessenger.of(context);

                      final confirmar = await showDialog<bool>(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('Excluir produto'),
                            content: const Text(
                              'Deseja realmente excluir este produto?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context, false);
                                },
                                child: const Text('Cancelar'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context, true);
                                },
                                child: const Text('Excluir'),
                              ),
                            ],
                          );
                        },
                      );

                      if (!mounted) return;

                      if (confirmar == true) {
                        setState(() {
                          produtos.removeAt(index);

                          widget.lista['produtos'] = produtos;

                          widget.lista['total'] = totalAtual;
                        });

                        await ListasRepository.salvarListas();

                        if (!mounted) return;

                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Produto removido com sucesso!',
                            ),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 4),

            const Center(
              child: Text(
                'Adicionar Produto',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 5),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _abrirCaptura(
                      CameraScreen(tipoEstabelecimento: _tipoEstabelecimento),
                    ),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text(
                      'Capturar',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final categoriasSemSelecao =
                          await _carregarCategoriasDoTipo();

                      if (!context.mounted) return;

                      final categoriaInicial =
                          categoriasSemSelecao.categorias.contains('Outros')
                          ? 'Outros'
                          : CategoriasPorTipo.obter(_tipoEstabelecimento).first;
                      final resultadoCategorias = combinarCategoriasOrdenadas(
                        categoriasSemSelecao.categorias,
                        const [],
                        categoriaSelecionada: categoriaInicial,
                      );
                      final categoriasDropdown = resultadoCategorias.categorias;

                      final nomeController = TextEditingController();

                      final categoriaController = TextEditingController(
                        text: resultadoCategorias.categoriaSelecionada!,
                      );

                      final pesoController = TextEditingController();

                      final quantidadeController = TextEditingController(
                        text: '1',
                      );

                      final precoController = TextEditingController();

                      showDialog(
                        context: context,
                        builder: (context) {
                          return StatefulBuilder(
                            builder: (context, setDialogState) {
                              return AlertDialog(
                                title: const Text('Adicionar Produto'),
                                content: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: nomeController,
                                        decoration: const InputDecoration(
                                          labelText: 'Nome',
                                        ),
                                      ),

                                      InputDecorator(
                                        decoration: const InputDecoration(
                                          labelText: 'Categoria',
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: categoriaController.text,
                                            isExpanded: true,
                                            items: categoriasDropdown
                                                .map(
                                                  (categoria) =>
                                                      DropdownMenuItem<String>(
                                                        value: categoria,
                                                        child: Text(categoria),
                                                      ),
                                                )
                                                .toList(),
                                            onChanged: (valor) {
                                              categoriaController.text =
                                                  valor ?? 'Outros';
                                              setDialogState(() {});
                                            },
                                          ),
                                        ),
                                      ),

                                      TextField(
                                        controller: pesoController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'Peso por embalagem (kg)',
                                          helperText:
                                              'Somente para venda por kg',
                                        ),
                                      ),

                                      TextField(
                                        controller: quantidadeController,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Quantidade',
                                        ),
                                      ),

                                      TextField(
                                        controller: precoController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'Preço',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                    },
                                    child: const Text('Cancelar'),
                                  ),

                                  ElevatedButton(
                                    onPressed: () async {
                                      final quantidade =
                                          int.tryParse(
                                            quantidadeController.text,
                                          ) ??
                                          1;

                                      final preco =
                                          double.tryParse(
                                            precoController.text.replaceAll(
                                              ',',
                                              '.',
                                            ),
                                          ) ??
                                          0;

                                      final peso =
                                          double.tryParse(
                                            pesoController.text.replaceAll(
                                              ',',
                                              '.',
                                            ),
                                          ) ??
                                          0;

                                      final subtotal = calcularSubtotal(
                                        peso: peso,
                                        preco: preco,
                                        quantidade: quantidade,
                                      );
                                      final nome = normalizarNomeProdutoManual(
                                        nomeController.text,
                                      );
                                      final categoria = normalizarCategoria(
                                        categoriaController.text,
                                      );

                                      setState(() {
                                        produtos.insert(0, {
                                          'nome': nome,
                                          'categoria': categoria,
                                          'peso': peso,
                                          'quantidade': quantidade,
                                          'preco': preco,
                                          'subtotal': subtotal,
                                        });

                                        widget.lista['produtos'] = produtos;

                                        widget.lista['total'] = totalAtual;
                                      });

                                      await ListasRepository.salvarListas();

                                      if (!context.mounted) return;

                                      Navigator.pop(context);
                                    },
                                    child: const Text('Salvar'),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      );
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text(
                      'Digitar',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Text(
              'Total: ${formatoMoeda.format(totalAtual)}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
