import '../models/etiqueta_produto.dart';
import '../models/leitura_ocr.dart';
import 'parsers/associacao_precos.dart';
import 'parsers/classificacao_etiqueta.dart';
import 'parsers/etiqueta_peso_parser.dart';
import 'parsers/etiqueta_unidade_parser.dart';
import 'parsers/leitura_etiqueta.dart';

class EtiquetaParser {
  static EtiquetaProduto extrair(String texto) =>
      extrairLeitura(LeituraOcr(texto));

  static EtiquetaProduto extrairLeitura(LeituraOcr leitura) {
    final associacao = AssociacaoPrecos(LeituraEtiqueta(leitura));
    return switch (ClassificacaoEtiqueta.identificarLeitura(associacao)) {
      TipoEtiqueta.peso => EtiquetaPesoParser.extrairLeitura(associacao),
      TipoEtiqueta.unidade => EtiquetaUnidadeParser.extrairLeitura(associacao),
    };
  }
}
