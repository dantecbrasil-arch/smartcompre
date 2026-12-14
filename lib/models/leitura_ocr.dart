import 'dart:ui';

class LeituraOcr {
  final String texto;
  final List<LinhaOcr> linhas;

  const LeituraOcr(this.texto, {this.linhas = const []});
}

class LinhaOcr {
  final String texto;
  final Rect? limites;
  final List<ElementoOcr> elementos;

  const LinhaOcr(this.texto, {this.limites, this.elementos = const []});
}

class ElementoOcr {
  final String texto;
  final Rect limites;

  const ElementoOcr(this.texto, this.limites);
}
