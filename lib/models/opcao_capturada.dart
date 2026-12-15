import '../core/utils/calculo_subtotal.dart';
import '../core/utils/comparacao_precos.dart';
import '../services/relatos_ocr.dart';
import 'opcao_preco.dart';

class OpcaoCapturada {
  OpcaoCapturada(this.diagnostico) {
    final etiqueta = diagnostico.etiqueta;
    nome = etiqueta.produto.trim();
    moeda = etiqueta.moeda;
    revisar = etiqueta.requerRevisao || diagnostico.falha != null;
    final peso = etiqueta.peso;
    final precoKg = etiqueta.precoKg;
    if (peso != null &&
        peso.isFinite &&
        peso > 0 &&
        precoKg != null &&
        precoKg.isFinite &&
        precoKg > 0) {
      pesoVenda = peso;
      precoPorKg = precoKg;
    }
    final precoEmbalagem = pesoVenda == null
        ? etiqueta.total
        : calcularSubtotal(peso: pesoVenda, preco: precoPorKg!, quantidade: 1);
    final totalLido = etiqueta.total;
    if (pesoVenda != null &&
        totalLido != null &&
        (totalLido - precoEmbalagem!).abs() > 0.01) {
      revisar = true;
    }
    precos = etiqueta.opcoesPreco.isNotEmpty
        ? etiqueta.opcoesPreco
        : [
            if (precoEmbalagem != null &&
                precoEmbalagem.isFinite &&
                precoEmbalagem > 0)
              OpcaoPreco(descricao: 'Preço de venda', valor: precoEmbalagem),
          ];
    for (final (indice, opcao) in precos.indexed) {
      if (!opcao.atacado && !opcao.exigeCartao) {
        indicePreco = indice;
        break;
      }
    }
    _lerConteudo();
  }

  final DiagnosticoOcr diagnostico;
  late String nome;
  late String? moeda;
  late bool revisar;
  late final List<OpcaoPreco> precos;
  double? pesoVenda;
  double? precoPorKg;
  double? precoCorrigido;
  int? minimoConfirmado;
  int indicePreco = 0;
  int quantidade = 1;
  bool temCartao = false;
  BaseComparacao base = BaseComparacao.unidade;
  int? conteudo;
  String? grupo;

  ({int rolos, double metrosPorRolo, double totalMetros})? get metragemPacote {
    if (base != BaseComparacao.rolo && base != BaseComparacao.cemMetros) {
      return null;
    }
    final contagens = _rolos.allMatches(nome).toList();
    final comprimentos = _metragem.allMatches(nome).toList();
    if (contagens.length != 1 || comprimentos.length != 1) return null;

    final rolos = base == BaseComparacao.rolo
        ? conteudo
        : int.tryParse(contagens.single.group(1)!);
    final metros = double.tryParse(
      comprimentos.single.group(1)!.replaceAll(',', '.'),
    );
    if (rolos == null || rolos <= 0 || metros == null || metros <= 0) {
      return null;
    }
    final total = rolos * metros;
    if (!total.isFinite || total > 10000000) return null;
    if (base == BaseComparacao.cemMetros && conteudo != (total * 100).round()) {
      return null;
    }
    return (rolos: rolos, metrosPorRolo: metros, totalMetros: total);
  }

  OpcaoPreco? get preco {
    final lido = precos.isEmpty ? null : precos[indicePreco];
    final corrigido = precoCorrigido;
    if (corrigido == null && minimoConfirmado == null) return lido;
    return OpcaoPreco(
      descricao: lido?.descricao ?? 'Preço conferido',
      valor: corrigido ?? lido!.valor,
      quantidadeMinima: minimoConfirmado ?? lido?.quantidadeMinima,
      minimoSugerido: lido?.minimoSugerido,
      exigeCartao: lido?.exigeCartao ?? false,
    );
  }

  bool get podeEscolher {
    final valor = preco;
    if (valor == null || !valor.valor.isFinite || valor.valor <= 0) {
      return false;
    }
    return valor.disponivelPara(quantidade) &&
        (!valor.exigeCartao || temCartao);
  }

  OfertaComparacao get oferta => OfertaComparacao(
    nome: nome,
    grupoConfirmado: revisar ? null : grupo,
    base: base,
    conteudoPorEmbalagem: conteudo ?? 0,
    preco: preco ?? const OpcaoPreco(descricao: 'Sem preço', valor: 0),
    quantidade: quantidade,
    temCartao: temCartao,
    moeda: moeda,
  );

  void _lerConteudo() {
    if (pesoVenda case final peso?) {
      base = BaseComparacao.quilo;
      if (peso * 1000 <= 1000000000) {
        conteudo = (peso * 1000).round();
        grupo = _normalizar(nome);
      }
      return;
    }

    final rolos = _rolos.firstMatch(nome);
    if (rolos != null) {
      base = BaseComparacao.rolo;
      conteudo = int.tryParse(rolos.group(1)!);
      if (_metragem.hasMatch(nome) && _folha.hasMatch(nome)) {
        grupo = _normalizar(nome.replaceRange(rolos.start, rolos.end, ''));
      }
      return;
    }

    final multiplos = _multiplo.allMatches(nome).toList();
    final contagens = _unidades.allMatches(nome).toList();
    if (multiplos.length > 1 || contagens.length > 1) return;
    final multiplo = multiplos.isEmpty ? null : multiplos.single;
    if (multiplo != null &&
        contagens.isNotEmpty &&
        contagens.single.start != multiplo.start) {
      return;
    }
    final medidas = _medida
        .allMatches(nome)
        .where(
          (medida) =>
              multiplo == null ||
              medida.start < multiplo.start ||
              medida.end > multiplo.end,
        )
        .toList();
    if (medidas.length > 1 || (multiplo != null && medidas.isNotEmpty)) return;
    final medida = multiplo ?? (medidas.isEmpty ? null : medidas.single);
    if (medida != null) {
      final unidades = multiplo == null
          ? 1
          : int.tryParse(multiplo.group(1)!) ?? 0;
      if (multiplo == null && _unidades.hasMatch(nome)) return;
      final unidade = medida.group(multiplo == null ? 2 : 3)!.toUpperCase();
      base =
          unidade.endsWith('L') ||
              unidade.startsWith('LITRO') ||
              unidade.startsWith('MILILITRO')
          ? BaseComparacao.litro
          : BaseComparacao.quilo;
      final valor = double.tryParse(
        medida.group(multiplo == null ? 1 : 2)!.replaceAll(',', '.'),
      );
      final escala =
          unidade == 'G' ||
              unidade == 'ML' ||
              unidade.startsWith('GRAMA') ||
              unidade.startsWith('MILILITRO')
          ? 1
          : 1000;
      if (_sabonete.hasMatch(nome) &&
          base == BaseComparacao.quilo &&
          valor != null &&
          valor > 0 &&
          valor * escala <= 1000000000 &&
          unidades > 0) {
        final descricao = nome.replaceRange(medida.start, medida.end, '');
        if (multiplo == null && _pacote.hasMatch(descricao)) return;
        final gramas = valor * escala;
        base = BaseComparacao.unidade;
        conteudo = unidades;
        grupo = _normalizar('$descricao $gramas G');
        return;
      }
      final quantidade = (valor ?? 0) * escala * unidades;
      if (quantidade.isFinite && quantidade > 0 && quantidade <= 1000000000) {
        conteudo = quantidade.round();
        grupo = _normalizar(nome.replaceRange(medida.start, medida.end, ''));
      }
      return;
    }

    final unidades = _unidades.firstMatch(nome);
    if (unidades != null && medidas.isEmpty) {
      conteudo = int.tryParse(unidades.group(1)!);
      grupo = _normalizar(nome.replaceRange(unidades.start, unidades.end, ''));
    } else if (_sabonete.hasMatch(nome) &&
        !RegExp(r'\d').hasMatch(nome) &&
        !_pacote.hasMatch(nome)) {
      conteudo = 1;
      grupo = _normalizar(nome);
    }
  }

  static String? _normalizar(String nome) {
    final valor = nome
        .toUpperCase()
        .replaceAll(RegExp(r'\bSABONETES\b'), 'SABONETE')
        .replaceAll(RegExp(r'\b(?:CAIXA|PACOTE)\s*(?:COM|DE)?\b'), '')
        .replaceAllMapped(
          RegExp(r'(\d)[ \t]+(?=M\b)'),
          (medida) => medida.group(1)!,
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return valor.isEmpty ? null : valor;
  }

  static final _rolos = RegExp(r'\b(\d+)\s*ROLOS?\b', caseSensitive: false);
  static final _metragem = RegExp(
    r'\b(\d+(?:[,.]\d+)?)\s*(?:METROS?|M)\b',
    caseSensitive: false,
  );
  static final _folha = RegExp(
    r'\bFOLHA\s+(?:SIMPLES|DUPLA|TRIPLA)\b',
    caseSensitive: false,
  );
  static final _sabonete = RegExp(r'\bSABONETES?\b', caseSensitive: false);
  static final _pacote = RegExp(
    r'\b(?:KIT|PACOTE|CAIXA|PACK|COMBO|SABONETES)\b',
    caseSensitive: false,
  );
  static const _pesoVolume =
      r'(\d+(?:[,.]\d+)?)\s*(KG|G|ML|L|LITROS?|MILILITROS?|GRAMAS?|QUILOS?|QUILOGRAMAS?)\b';
  static final _medida = RegExp(r'\b' + _pesoVolume, caseSensitive: false);
  static final _multiplo = RegExp(
    r'\b(\d+)\s*(?:[X×]|(?:UN(?:ID(?:ADES?)?)?|UND|UNS)\.?\s+DE)\s*' +
        _pesoVolume,
    caseSensitive: false,
  );
  static final _unidades = RegExp(
    r'\b(\d+)\s*(?:UN(?:ID(?:ADES?)?)?|UND|UNS)\b\.?',
    caseSensitive: false,
  );
}
