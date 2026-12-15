import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PublicidadeSimulada extends StatelessWidget {
  static const double altura = 50;
  static const _rotulo = 'Publicidade simulada';

  final bool premium;
  final Widget child;

  const PublicidadeSimulada({
    super.key,
    required this.premium,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final cores = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!premium)
          AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                (cores.brightness == Brightness.dark
                        ? SystemUiOverlayStyle.light
                        : SystemUiOverlayStyle.dark)
                    .copyWith(statusBarColor: Colors.transparent),
            child: Material(
              color: cores.surfaceContainerHigh,
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: altura,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Semantics(
                        container: true,
                        label: _rotulo,
                        excludeSemantics: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _rotulo,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: cores.onSurface),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          key: const ValueKey('navegacao'),
          // As rotas modais bloqueiam a semântica das rotas atrás delas.
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: MediaQuery(
              data: premium ? media : media.removePadding(removeTop: true),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}
