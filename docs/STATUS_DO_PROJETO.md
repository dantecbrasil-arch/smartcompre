# SmartCompre — Status e retomada

Revisão documental: 15/12/2026.

## Fontes oficiais
- [Regras dos agentes](../AGENTS.md).
- [Manual do usuário](MANUAL_DO_USUARIO.md): comportamento disponível e validado.
- [Roadmap](ROADMAP_DO_PROJETO.md): decisões, propostas e implementação.
- Git: histórico técnico e código versionado.
- Google Drive privado: evidências OCR; não publicar imagens ou dados pessoais no Git.

## Estado e divergências
- Branch consultada: `feature/ocr-v2`.
- Na revisão remota anterior, versão 1.0.5+14; relatos de testes com 1.0.6+15 ainda precisam ser reconciliados com o código local.
- Manual remoto descreve multiplicação do peso por embalagem pela quantidade e seleção de preços varejo, atacado e cartão.
- Roadmap registra comparador sequencial e diagnóstico colaborativo; verificar código efetivo antes de atualizar seus estados.
- Acesso à pasta privada de erros OCR confirmado em 15/12/2026: sete arquivos listados, dois posteriores ao último par verificado. Os dois arquivos posteriores foram registrados em [Conhecimento OCR](CONHECIMENTO_OCR.md) como um relato e seu complemento. Validação visual pendente.
- Árvore local e testes Flutter não auditados nesta revisão.

## Próxima retomada
1. Conferir branch, HEAD, status local/remoto, versão e alterações pendentes; preservar trabalho existente.
2. Consultar a pasta privada de erros OCR; agrupar relatos e complementos por `relatoOriginalId`, sem contar correções como erros novos. Informar indisponibilidade de acesso.
3. Reconciliar versão, diagnóstico OCR e documentação com código e testes.
4. Priorizar regressões confirmadas e preservar fluxos funcionais. Converter casos confirmados em testes sem expor dados pessoais.
5. Atualizar manual para comportamento validado, roadmap para decisões e propostas, e este status para pendências e evidências. Registrar hashes somente após existirem.

## Revisão documental do manual
- O pubspec remoto ainda declara 1.0.5+14. Não atualizar a versão nem descrever o envio de diagnósticos como funcionalidade validada desta branch sem reconciliar o código local.
- O manual permanece a fonte única de ajuda ao usuário; o roadmap concentra decisões e propostas, e Conhecimento OCR concentra casos e critérios de regressão. Evitar um histórico paralelo redundante.

## Governança
A autorização documental de 15/12/2026 não abrange mudanças de código, arquitetura, dependências ou dados. Relatar progresso e impedimentos. Antes de sincronizar o computador, conferir divergências; nunca sobrescrever trabalho local.
