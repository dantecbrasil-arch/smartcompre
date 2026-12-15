import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CartaoProdutoLista extends StatelessWidget {
  static final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$ ');

  final String nome;
  final String categoria;
  final num? peso;
  final num quantidade;
  final num preco;
  final num subtotal;
  final int numero;
  final VoidCallback editar;
  final VoidCallback excluir;

  const CartaoProdutoLista({
    super.key,
    required this.nome,
    required this.categoria,
    required this.peso,
    required this.quantidade,
    required this.preco,
    required this.subtotal,
    required this.numero,
    required this.editar,
    required this.excluir,
  });

  CartaoProdutoLista.daLista({
    Key? key,
    required Map<String, dynamic> produto,
    required int numero,
    required VoidCallback editar,
    required VoidCallback excluir,
  }) : this(
         key: key,
         nome: produto['nome'] as String,
         categoria: produto['categoria'] as String? ?? '',
         peso: produto['peso'] as num?,
         quantidade: produto['quantidade'] as num,
         preco: produto['preco'] as num,
         subtotal: produto['subtotal'] as num,
         numero: numero,
         editar: editar,
         excluir: excluir,
       );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final pesoPacote = peso;
    final pesado = pesoPacote != null && pesoPacote > 0;
    final valor = _moeda.format(preco);
    final total = _moeda.format(subtotal);
    final valores = pesado
        ? '$quantidade ${quantidade == 1 ? 'pacote' : 'pacotes'} × $valor/kg'
        : '$quantidade × $valor';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              nome,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: [
                if (categoria.isNotEmpty)
                  Text(
                    categoria,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: cores.onSurfaceVariant,
                    ),
                  ),
                Text(valores, style: tema.textTheme.bodySmall),
                if (pesado)
                  Text(
                    '${pesoPacote.toString().replaceAll('.', ',')} kg por pacote',
                    style: tema.textTheme.bodySmall,
                  ),
              ],
            ),
            Row(
              children: [
                Text(
                  '$numero',
                  semanticsLabel: 'Item $numero',
                  style: tema.textTheme.labelSmall?.copyWith(
                    color: cores.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Editar $nome',
                  onPressed: editar,
                  icon: Icon(Icons.edit, size: 20, color: cores.primary),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  visualDensity: VisualDensity.standard,
                ),
                IconButton(
                  tooltip: 'Excluir $nome',
                  onPressed: excluir,
                  icon: Icon(Icons.delete, size: 20, color: cores.error),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  visualDensity: VisualDensity.standard,
                ),
                Expanded(
                  child: Text(
                    total,
                    textAlign: TextAlign.end,
                    semanticsLabel: 'Subtotal $total',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
