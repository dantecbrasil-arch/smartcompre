import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/pesquisa_estabelecimento.dart';
import 'screens/produtos_screen.dart';
import 'screens/categorias_screen.dart';
import 'screens/listas_screen.dart';
import 'data/listas_repository.dart';
import 'data/catalogo/catalogo_repository.dart';
import 'data/catalogo/categorias_repository.dart';
import 'pages/estabelecimentos_page.dart';
import 'models/estabelecimento.dart';
import 'repositorios/estabelecimentos_repository.dart';
import 'screens/manual_usuario_screen.dart';
import 'services/relatos_ocr.dart';
import 'services/envio_relatos_ocr.dart';
import 'widgets/publicidade_simulada.dart';

const _modoPremiumPadrao = false;

String _normalizarNomeLista(String valor) {
  final texto = valor.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  if (texto.isEmpty) {
    return '';
  }

  final resultado = StringBuffer();
  var primeiraLetraCapitalizada = false;

  for (final rune in texto.runes) {
    final caractere = String.fromCharCode(rune);
    final ehLetra = caractere.toLowerCase() != caractere.toUpperCase();

    if (!primeiraLetraCapitalizada && ehLetra) {
      resultado.write(caractere.toUpperCase());
      primeiraLetraCapitalizada = true;
    } else {
      resultado.write(caractere);
    }
  }

  return resultado.toString();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await ListasRepository.carregarListas();

  await CatalogoRepository.instance.carregarCatalogo();

  await CategoriasRepository.carregar();

  runApp(const SmartCompreApp());
}

class SmartCompreApp extends StatelessWidget {
  final bool premium;

  const SmartCompreApp({super.key, this.premium = _modoPremiumPadrao});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartCompre',
      theme: ThemeData(primarySwatch: Colors.green),
      builder: (context, child) =>
          PublicidadeSimulada(premium: premium, child: child!),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController localController = TextEditingController();

  final TextEditingController listaController = TextEditingController();
  Estabelecimento? estabelecimentoSelecionado;
  bool _operandoRelatos = false;
  String? _estadoRelatos;

  @override
  void initState() {
    super.initState();
    EnvioRelatosOcr.instancia.iniciar();
    PesquisaEstabelecimento.canal.setMethodCallHandler((call) async {
      if (call.method == 'recebido') await _receberLocal();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _receberLocal());
  }

  Future<void> _receberLocal() async {
    if (!mounted) return;
    try {
      final texto = await PesquisaEstabelecimento.canal.invokeMethod<String>(
        'consumir',
      );
      if (!mounted || texto == null || texto.trim().isEmpty) return;
      final receber = PesquisaEstabelecimento.receberNaPagina;
      if (receber != null) {
        receber(texto);
      } else {
        await Navigator.of(context).push<Estabelecimento>(
          MaterialPageRoute(
            builder: (_) => EstabelecimentosPage(compartilhado: texto),
          ),
        );
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cole os dados no cadastro de estabelecimento.'),
          ),
        );
      }
    }
  }

  Future<String?> _enviarRelatosAnteriores() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar relatos anteriores'),
        content: const Text(
          'A equipe SmartCompre receberá os relatos já salvos que ainda '
          'não foram enviados, incluindo os recortes anexados anteriormente. '
          'Os arquivos continuarão no aparelho.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar envio'),
          ),
        ],
      ),
    );
    if (!mounted || confirmar != true) return null;
    final novos = await EnvioRelatosOcr.instancia.enfileirarAnteriores();
    return novos == 0
        ? 'Nenhum relato novo na fila. Envios pendentes serão retomados.'
        : 'Relatos adicionados à fila de envio.';
  }

  Future<void> _operarRelatos(Future<String?> Function() acao) async {
    if (_operandoRelatos) return;
    setState(() {
      _operandoRelatos = true;
      _estadoRelatos = null;
    });
    String? mensagem;
    try {
      mensagem = await acao();
    } catch (_) {
      mensagem =
          'Não foi possível concluir. Os relatos locais continuam disponíveis.';
    } finally {
      if (mounted) {
        setState(() {
          _operandoRelatos = false;
          _estadoRelatos = mensagem;
        });
      }
    }
  }

  Future<String?> _exportarRelatos() async {
    return switch (await RelatosOcr.exportar()) {
      'exportado' => 'ZIP de relatos exportado.',
      'vazio' => 'Nenhum relato salvo para exportar.',
      _ => null,
    };
  }

  Future<String?> _configurarPastaDeRelatos() async {
    final vinculada = await RelatosOcr.pastaVinculada();
    if (!mounted) return null;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pasta automática dos relatos'),
        content: Text(
          vinculada
              ? 'Desligar interrompe a criação de novos ZIPs na pasta vinculada. Os relatos locais e os ZIPs já criados serão mantidos.'
              : 'Se você autorizar uma pasta, cada novo relato também criará um ZIP nela. '
                    'Se escolher uma pasta em nuvem, o provedor poderá sincronizar esses arquivos. '
                    'Você pode desligar essa opção a qualquer momento.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(vinculada ? 'Desligar' : 'Escolher pasta'),
          ),
        ],
      ),
    );
    if (!mounted || confirmar != true) return null;
    if (vinculada) {
      await RelatosOcr.desvincularPasta();
      return 'Exportação automática desligada.';
    }
    return await RelatosOcr.vincularPasta() ? 'Pasta vinculada.' : null;
  }

  void _limparFormularioLista() {
    setState(() {
      localController.clear();
      listaController.clear();
      estabelecimentoSelecionado = null;
    });
  }

  @override
  void dispose() {
    PesquisaEstabelecimento.canal.setMethodCallHandler(null);
    localController.dispose();
    listaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final habilitarCriacao =
        localController.text.trim().isNotEmpty &&
        listaController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('SmartCompre'),
              SizedBox(width: 10),
              Text('1.0.6 (15)', style: TextStyle(fontSize: 15)),
            ],
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Icon(Icons.shopping_cart, size: 130, color: Colors.green),

                const SizedBox(height: 20),

                const Text(
                  'Bem-vindo ao SmartCompre',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 30),

                TextField(
                  controller: localController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Estabelecimento',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.store),
                    suffixIcon: Icon(Icons.arrow_drop_down),
                  ),
                  onTap: () async {
                    final estabelecimento =
                        await Navigator.push<Estabelecimento>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EstabelecimentosPage(),
                          ),
                        );

                    if (estabelecimento != null) {
                      setState(() {
                        estabelecimentoSelecionado = estabelecimento;

                        localController.text = estabelecimento.nome;
                      });
                    }
                  },
                ),

                if (estabelecimentoSelecionado != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 12, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '📍 ${estabelecimentoSelecionado!.endereco}\n'
                        '🏷 ${estabelecimentoSelecionado!.tipo}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),

                const SizedBox(height: 15),

                TextField(
                  controller: listaController,
                  decoration: const InputDecoration(
                    labelText: 'Nome da Lista',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.list_alt),
                  ),
                  onChanged: (_) {
                    setState(() {});
                  },
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: 250,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: habilitarCriacao
                        ? () async {
                            final estabelecimentoEscolhido =
                                estabelecimentoSelecionado;
                            Estabelecimento? estabelecimentoAtualizado;

                            if (estabelecimentoEscolhido != null) {
                              final estabelecimentos =
                                  await EstabelecimentosRepository().carregar();

                              if (!context.mounted) return;

                              for (final estabelecimento in estabelecimentos) {
                                if (estabelecimento.id ==
                                    estabelecimentoEscolhido.id) {
                                  estabelecimentoAtualizado = estabelecimento;
                                  break;
                                }
                              }

                              if (estabelecimentoAtualizado == null) {
                                setState(() {
                                  estabelecimentoSelecionado = null;
                                  localController.clear();
                                });

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Estabelecimento não encontrado. '
                                      'Selecione-o novamente.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setState(() {
                                estabelecimentoSelecionado =
                                    estabelecimentoAtualizado;
                                localController.text =
                                    estabelecimentoAtualizado!.nome;
                              });
                            }

                            final nomeLocal =
                                estabelecimentoAtualizado?.nome ??
                                localController.text.trim();
                            final endereco =
                                estabelecimentoAtualizado?.endereco ?? '';
                            final tipoLista =
                                estabelecimentoAtualizado?.tipo ?? '';
                            final tipoProdutos =
                                estabelecimentoAtualizado?.tipo ?? 'Outros';
                            final nomeLista = _normalizarNomeLista(
                              listaController.text,
                            );

                            final listaId =
                                DateTime.now().millisecondsSinceEpoch;

                            ListasRepository.listasSalvas.add({
                              'id': listaId,

                              'nomeLocal': nomeLocal,

                              'endereco': endereco,

                              'tipo': tipoLista,

                              'nomeLista': nomeLista,

                              'data': DateTime.now().toIso8601String(),

                              'total': 0.0,

                              'produtos': [],
                            });

                            await ListasRepository.salvarListas();

                            if (!context.mounted) return;

                            await Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProdutosScreen(
                                  listaId: listaId,
                                  nomeLocal: nomeLocal,
                                  nomeLista: nomeLista,
                                  tipoEstabelecimento: tipoProdutos,
                                ),
                              ),
                            );

                            if (!mounted) return;

                            _limparFormularioLista();
                          }
                        : null,
                    child: const Text(
                      '🛒 Criar Lista',
                      style: TextStyle(fontSize: 22),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: 250,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: () async {
                      await Navigator.push<void>(
                        context,
                        MaterialPageRoute(builder: (_) => const ListasScreen()),
                      );

                      if (!mounted) return;

                      _limparFormularioLista();
                    },
                    child: const Text(
                      '📋 Minhas Listas',
                      style: TextStyle(fontSize: 22),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: 250,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CategoriasScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      '⚙ Categorias',
                      style: TextStyle(fontSize: 22),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: 250,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ManualUsuarioScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      'Ajuda / Manual do Usuário',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _operandoRelatos
                      ? null
                      : () => _operarRelatos(_exportarRelatos),
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Exportar relatos ZIP'),
                ),
                if (EnvioRelatosOcr.instancia.disponivel)
                  TextButton.icon(
                    onPressed: _operandoRelatos
                        ? null
                        : () => _operarRelatos(_enviarRelatosAnteriores),
                    icon: const Icon(Icons.upload_outlined),
                    label: const Text('Enviar relatos anteriores'),
                  ),
                TextButton(
                  onPressed: _operandoRelatos
                      ? null
                      : () => _operarRelatos(_configurarPastaDeRelatos),
                  child: const Text('Pasta automática dos relatos'),
                ),
                if (_estadoRelatos case final estado?)
                  Semantics(
                    liveRegion: true,
                    child: Text(estado, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
