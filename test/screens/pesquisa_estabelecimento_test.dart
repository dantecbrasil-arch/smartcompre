import 'package:flutter/material.dart';
import 'package:smartcompre/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartcompre/models/estabelecimento.dart';
import 'package:smartcompre/pages/estabelecimentos_page.dart';
import 'package:smartcompre/repositorios/estabelecimentos_repository.dart';
import 'package:smartcompre/services/pesquisa_estabelecimento.dart';

const link = 'https://maps.app.goo.gl/Exemplo';
const dados =
    'Mercado Modelo\nRua Azul, 100 - Centro, Cidade Exemplo - SP, 00000-000\n$link';
final repo = EstabelecimentosRepository();

Future<void> tocar(WidgetTester t, String label) async {
  final b = find.text(label).last;
  await t.ensureVisible(b);
  await t.pumpAndSettle();
  await t.tap(b);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('abertura por compartilhamento exibe uma única revisão', (
    t,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var consumos = 0;
    messenger.setMockMethodCallHandler(PesquisaEstabelecimento.canal, (
      call,
    ) async {
      expect(call.method, 'consumir');
      consumos++;
      return dados;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        PesquisaEstabelecimento.canal,
        null,
      ),
    );
    await t.pumpWidget(const SmartCompreApp());
    await t.pumpAndSettle();
    expect(consumos, 1);
    expect(find.text('Usar dados'), findsOneWidget);
    expect(await repo.carregar(), isEmpty);
    await tocar(t, 'Descartar');
    await tocar(t, 'Cancelar');
    expect(await repo.carregar(), isEmpty);
  });

  testWidgets('colar endereço não substitui o nome digitado', (t) async {
    await t.pumpWidget(const MaterialApp(home: EstabelecimentosPage()));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), 'Loja Verde');
    await tocar(t, 'Colar dados ou link');
    await t.enterText(
      find.byType(TextField).last,
      'Rua Azul, 120 - Centro, Cidade Exemplo - SP',
    );
    await tocar(t, 'Visualizar');
    await tocar(t, 'Usar dados');
    await tocar(t, 'Salvar');
    final item = (await repo.carregar()).single;
    expect(item.nome, 'Loja Verde');
    expect(item.endereco, contains('120'));
    expect(item.cidade, contains('Cidade Exemplo'));
    expect(item.linkMapa, isNull);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('pesquisa preserva acentos e caracteres especiais', () {
    final uri = PesquisaEstabelecimento.pesquisa(' Açúcar & Cia ', 'Cidade A');
    expect(uri.host, 'www.google.com');
    expect(uri.queryParameters, {
      'api': '1',
      'query': 'Açúcar & Cia, Cidade A',
    });
  });
  test('texto compartilhado separa bairro e filial da cidade', () {
    final s = PesquisaEstabelecimento.interpretar(dados)!;
    expect(s.nome, 'Mercado Modelo');
    expect(s.endereco, 'Rua Azul, 100 - Centro');
    expect(s.cidade, 'Cidade Exemplo - SP');
    expect(s.link, link);
  });
  test('uma linha com nome e rua', () {
    final s = PesquisaEstabelecimento.interpretar(
      'Loja Azul, Av. Brasil, 10, Cidade - MG',
    )!;
    expect(s.nome, 'Loja Azul');
    expect(s.endereco, 'Av. Brasil, 10');
    expect(s.cidade, 'Cidade - MG');
  });
  test('nome em URL de lugar e link curto sem informação', () {
    expect(
      PesquisaEstabelecimento.interpretar(
        'https://www.google.com/maps/place/Loja+Azul/@0,0',
      )!.nome,
      'Loja Azul',
    );
    final s = PesquisaEstabelecimento.interpretar(link)!;
    expect(s.link, link);
    expect(s.nome, isEmpty);
    expect(s.endereco, isEmpty);
    expect(s.cidade, isEmpty);
  });
  test('rejeita links estranhos, múltiplos e entradas grandes', () {
    for (final texto in [
      'https://google.com.fake/maps/',
      'https://www.google.com/url?x',
      'http://maps.app.goo.gl/abc',
      'https://fake@maps.google.com/',
      '$link $link',
      'a' * 8193,
      ' ',
    ]) {
      expect(PesquisaEstabelecimento.interpretar(texto), isNull);
    }
  });
  test(
    'cadastros antigos e preservação de localização em mudança de tipo',
    () async {
      final antigo = Estabelecimento.fromMap({
        'id': 'a',
        'tipo': 'A',
        'nome': 'Loja',
        'cidade': 'X',
        'endereco': 'Centro',
      });
      expect(antigo.linkMapa, isNull);
      final filial = Estabelecimento.fromMap({
        ...antigo.toMap(),
        'linkMapa': link,
        'latitude': -21.0,
        'longitude': -50.0,
        'placeId': 'abc',
      });
      await repo.salvar([filial]);
      await EstabelecimentosRepository.atualizarTipo('A', 'B');
      expect((await repo.carregar()).single.toMap(), {
        ...filial.toMap(),
        'tipo': 'B',
      });
    },
  );
  test('mesma rede em outra rua é outra filial', () {
    final e = Estabelecimento(
      id: 'a',
      nome: 'LOJA',
      endereco: 'R. Azul, 1',
      cidade: 'Cidade',
      tipo: 'Mercado',
    );
    expect(
      const PesquisaEstabelecimento(
        nome: 'Loja',
        endereco: 'R Azul 1',
        cidade: 'cidade',
      ).coincide(e),
      isTrue,
    );
    expect(
      const PesquisaEstabelecimento(
        nome: 'Loja',
        endereco: 'R Azul 2',
        cidade: 'cidade',
      ).coincide(e),
      isFalse,
    );
  });
  testWidgets('receber abre revisão e exige confirmação antes de gravar', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(home: EstabelecimentosPage(compartilhado: dados)),
    );
    await t.pumpAndSettle();
    expect(await repo.carregar(), isEmpty);
    await tocar(t, 'Usar dados');
    expect(await repo.carregar(), isEmpty);
    await tocar(t, 'Salvar');
    final e = (await repo.carregar()).single;
    expect(e.nome, 'Mercado Modelo');
    expect(e.linkMapa, link);
    PesquisaEstabelecimento.receberNaPagina!(dados);
    await t.pumpAndSettle();
    await tocar(t, 'Usar dados');
    await tocar(t, 'Salvar');
    expect(find.textContaining('já está cadastrada'), findsOneWidget);
    expect(await repo.carregar(), hasLength(1));
  });
  testWidgets('pesquisa externa mantém o rascunho ao receber só o link', (
    t,
  ) async {
    String? aberta;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(PesquisaEstabelecimento.canal, (
      c,
    ) async {
      aberta = c.arguments as String;
      return true;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        PesquisaEstabelecimento.canal,
        null,
      ),
    );
    await t.pumpWidget(const MaterialApp(home: EstabelecimentosPage()));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), 'Minha Loja');
    await tocar(t, 'Pesquisar na internet');
    expect(Uri.parse(aberta!).queryParameters['query'], 'Minha Loja');
    PesquisaEstabelecimento.receberNaPagina!(link);
    await t.pumpAndSettle();
    await tocar(t, 'Usar dados');
    expect(find.text('Minha Loja'), findsOneWidget);
    await tocar(t, 'Cancelar');
    expect(await repo.carregar(), isEmpty);
  });
  testWidgets('cadastro manual sem Maps continua disponível', (t) async {
    await t.pumpWidget(const MaterialApp(home: EstabelecimentosPage()));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), 'loja teste');
    await tocar(t, 'Salvar');
    expect((await repo.carregar()).single.nome, 'Loja Teste');
  });
}
