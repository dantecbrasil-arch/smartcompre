import 'package:flutter/services.dart';

import '../core/utils/ordenacao_alfabetica.dart';
import '../models/estabelecimento.dart';

class PesquisaEstabelecimento {
  const PesquisaEstabelecimento({
    this.nome = '',
    this.endereco = '',
    this.cidade = '',
    this.link,
  });
  final String nome, endereco, cidade;
  final String? link;

  static const canal = MethodChannel('smartcompre/estabelecimentos');
  static void Function(String)? receberNaPagina;

  static Uri pesquisa(String nome, String cidade) =>
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': [
          nome.trim(),
          cidade.trim(),
        ].where((s) => s.isNotEmpty).join(', '),
      });

  static bool linkValido(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        url.length > 4096) {
      return false;
    }
    return switch (uri.host) {
      'maps.app.goo.gl' => uri.path.length > 1,
      'goo.gl' => uri.path.startsWith('/maps/'),
      'maps.google.com' || 'maps.google.com.br' =>
        uri.path == '/' || uri.path.isEmpty || uri.path.startsWith('/maps'),
      'google.com' ||
      'www.google.com' ||
      'google.com.br' ||
      'www.google.com.br' =>
        uri.path == '/maps' || uri.path.startsWith('/maps/'),
      _ => false,
    };
  }

  static Future<bool> abrir(String link) async {
    if (!linkValido(link)) return false;
    try {
      return await canal.invokeMethod<bool>('abrir', link) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static final _rua = RegExp(
    r'(?:^|,\s*|\s+[-–]\s+)(?=(?:r\.|rua|av\.?|avenida|rod\.?|rodovia|travessa|alameda|praça|estrada|al\.|tv\.?)\s)',
    caseSensitive: false,
  );
  static final _cidade = RegExp(
    r'(?:^|,\s*|\n)([^,\n]+?)\s*[-/]\s*(AC|AL|AP|AM|BA|CE|DF|ES|GO|MA|MT|MS|MG|PA|PB|PR|PE|PI|RJ|RN|RS|RO|RR|SC|SP|SE|TO)(?:\s*,.*)?$',
    caseSensitive: false,
  );

  static PesquisaEstabelecimento? interpretar(String texto) {
    if (texto.length > 8192) return null;
    final urls = RegExp(
      r'https?://\S+',
      caseSensitive: false,
    ).allMatches(texto).toList();
    if (urls.length > 1) return null;
    final link = urls.isEmpty ? null : urls.first.group(0);
    if (link != null && !linkValido(link)) return null;
    var bruto = (link == null ? texto : texto.replaceFirst(link, '')).trim();
    if (bruto.isEmpty && link != null) {
      try {
        final uri = Uri.parse(link);
        final partes = uri.pathSegments;
        if (partes.length >= 3 && partes[0] == 'maps' && partes[1] == 'place') {
          bruto = partes[2].replaceAll('+', ' ');
        } else if (uri.path.startsWith('/maps/search')) {
          bruto = uri.queryParameters['query'] ?? '';
        }
      } on FormatException {
        return null;
      }
    }
    if (bruto.isEmpty) {
      return link == null ? null : PesquisaEstabelecimento(link: link);
    }
    var linhas = bruto
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    String nome = '', endereco = '', cidade = '';
    final livres = <String>[];
    for (final l in linhas) {
      final rotulo = RegExp(
        r'^(nome|endere[cç]o|cidade)\s*:\s*(.+)$',
        caseSensitive: false,
      ).firstMatch(l);
      if (rotulo == null) {
        livres.add(l);
        continue;
      }
      switch (rotulo[1]!.toLowerCase()) {
        case 'nome':
          nome = rotulo[2]!;
        case 'cidade':
          cidade = rotulo[2]!;
        default:
          endereco = rotulo[2]!;
      }
    }
    if (livres.isNotEmpty && nome.isEmpty) {
      final primeira = livres.first;
      final inicio = _rua.firstMatch(primeira);
      if (inicio == null) {
        nome = livres.removeAt(0);
      } else if (inicio.start > 0) {
        nome = primeira.substring(0, inicio.start);
        livres[0] = primeira.substring(inicio.end);
      }
    }
    if (endereco.isEmpty) endereco = livres.join(', ');
    final local = _cidade.firstMatch(endereco);
    if (cidade.isEmpty && local != null && !RegExp(r'\d').hasMatch(local[1]!)) {
      cidade = '${local[1]!.trim()} - ${local[2]!.toUpperCase()}';
      endereco = endereco.substring(0, local.start).trim();
    }
    return PesquisaEstabelecimento(
      nome: nome.trim(),
      cidade: cidade,
      endereco: endereco,
      link: link,
    );
  }

  bool coincide(Estabelecimento outro) {
    if (link != null && link == outro.linkMapa) return true;
    String chave(String s) =>
        semAcentosMinusculo(s).replaceAll(RegExp(r'[^a-z0-9]'), '');
    return chave(nome).isNotEmpty &&
        chave(endereco).isNotEmpty &&
        chave(cidade).isNotEmpty &&
        chave(nome) == chave(outro.nome) &&
        chave(endereco) == chave(outro.endereco) &&
        chave(cidade) == chave(outro.cidade);
  }
}
