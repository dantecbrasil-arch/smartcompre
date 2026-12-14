import '../../models/leitura_ocr.dart';
import 'associacao_precos.dart';
import 'leitura_etiqueta.dart';

enum TipoEtiqueta { peso, unidade }

class ClassificacaoEtiqueta {
  static TipoEtiqueta identificar(String texto) =>
      identificarLeitura(AssociacaoPrecos(LeituraEtiqueta(LeituraOcr(texto))));

  static TipoEtiqueta identificarLeitura(AssociacaoPrecos associacao) {
    final leitura = associacao.leitura;
    final campos = associacao.titulos.map(associacao.campo);
    if (campos.contains(CampoEtiqueta.tara)) {
      return TipoEtiqueta.peso;
    }
    if (leitura.temEmbalagem || campos.any((campo) => campo.comercial)) {
      return TipoEtiqueta.unidade;
    }
    final precos = associacao.valoresLivres.where(
      (v) => !v.medida && v.valor! > 0,
    );
    if (campos.contains(CampoEtiqueta.peso) ||
        campos.contains(CampoEtiqueta.precoKg) ||
        (precos.length == 1 &&
            (precos.single.porKg ||
                precos.single.kgAvulso ||
                leitura.linhasKg.isNotEmpty))) {
      return TipoEtiqueta.peso;
    }
    return TipoEtiqueta.unidade;
  }
}
