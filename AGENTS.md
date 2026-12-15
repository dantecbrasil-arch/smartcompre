# SmartCompre - Instruções do Projeto

## Fluxo de trabalho

O responsável conversa no Work e aprova as etapas aqui. O coordenador assume a execução, confere a entrega e responde em português, com mensagens curtas. Mantenha a tela 1 livre. Use a cópia ativa indicada em docs/STATUS_DO_PROJETO.md e confirme no disco onde está trabalhando.

1. Ao retomar, leia estas regras, o status, o manual e o roadmap. Verifique o diretório, a presença de pubspec.yaml, lib e test, a funcionalidade mais recente e, se houver Git, branch, HEAD e alterações locais. Uma pasta com o mesmo nome pode estar vazia. Preserve o trabalho pendente.
2. Consulte a pasta de OCR indicada na ficha privada de retomada. Informe novos casos ou falha de acesso. Relacione original.diagnostico.camposConferidos.relatoOriginalId ao original.id do primeiro relato. Conte a captura uma vez. Proteja fotos e dados de campo.
3. Para cada etapa autorizada, envie ao agente Codex disponível na conversa a pasta exata, objetivo, limites e critério de aceite. Peça retorno com arquivos, comandos, resultados e pendências. Exemplo de verificação inicial em leitura: peça a regra 6, a versão do APK e a localização da última mudança. Confira o retorno contra os arquivos. Quando a delegação estiver indisponível, execute diretamente o que a sessão permitir.
4. Aproveite o OK já recebido para a etapa e suas verificações. Peça nova decisão para ampliar o escopo, publicar, fazer commit ou push, alterar versões sem autorização ou executar ação destrutiva. Evite repassar comandos ao usuário. Diante de bloqueio, registre a falha, tente alternativas permitidas e solicite só a intervenção indispensável.
5. Use o agente do Work e os comandos locais disponíveis. Uma conversa independente no VS Code ou no aplicativo exige um canal de integração comprovado. Mantenha os ambientes e as credenciais de outros projetos separados.
Ao entregar, registre no status o caminho, versão declarada e efetiva, testes, APK, limitações, evidência de instalação e próximo passo. Atualize a ficha de retomada na Biblioteca. Diferencie execução automatizada, observação no aparelho e relato do usuário. Forneça links diretos para os arquivos.

## Privacidade antes de publicar

Revise o conteúdo completo dos arquivos que serão publicados, inclusive testes e documentação. Mantenha na ficha privada os caminhos locais, identificadores de aparelhos, links de diagnóstico e de distribuição. Use dados fictícios nos testes. Registre no Git apenas as regras de interpretação e os resultados técnicos. Não envie relatos, imagens, transcrições de compras, credenciais nem históricos locais que contenham esses dados. Confira a versão remota antes e depois da publicação.

## Objetivo
Desenvolver e aprimorar o aplicativo SmartCompre para Android.

## Tecnologia
- Flutter
- Dart
- VS Code

## Regras obrigatórias
1. Preservar todas as funcionalidades existentes.
2. Não modificar arquivos sem antes analisar o projeto.
3. Não atualizar dependências ou versões sem autorização.
4. Não apagar códigos ou arquivos existentes sem autorização.
5. Não alterar a arquitetura do projeto sem autorização.
6. Fazer uma melhoria por vez.
7. Sempre identificar a causa do problema antes de propor uma correção.
8. Analisar o código relacionado e suas dependências antes de modificar qualquer arquivo.
9. Informar previamente quais arquivos serão alterados e o motivo.
10. Modificar somente os arquivos necessários para a tarefa autorizada.
11. Nunca descartar, restaurar ou sobrescrever alterações anteriores sem autorização.
12. Não fazer refatorações, melhorias extras ou mudanças de interface fora do escopo autorizado.
13. Preservar cálculos, regras de negócio, navegação, persistência e compatibilidade dos dados.
14. Explicar quais arquivos serão modificados antes de qualquer alteração.
15. Após cada alteração, executar a análise Flutter autorizada. No Windows usar `./tool/analisar.ps1`. No Work com cópia preparada e gravável do SDK, usar `./tool/analisar.ps1 -SdkRoot (Resolve-Path ../flutter-test-sdk).Path` a partir da raiz se essa pasta existir. O script usa o caminho curto quando necessário e executa a análise sem atualizar dependências. Conferir a saída e o código de retorno. Não substituir a análise Flutter pela análise Dart.
16. Apresentar o diff completo dos arquivos modificados.
17. Informar riscos de regressão e sugerir testes funcionais.
18. Não executar flutter pub get, builds ou atualizações de dependências sem necessidade justificada e autorização.
19. Em caso de dúvida sobre o comportamento esperado, interromper e perguntar antes de modificar o código.
20. Após cada alteração, verificar possíveis erros.
21. Priorizar compatibilidade com Android.
22. Solicitar autorização antes de implementar mudanças.

## Segurança
O projeto possui uma cópia de backup.
Preservar o projeto original e trabalhar com alterações pequenas e verificáveis.

## Documentação do produto
- Manter a documentação pública e a documentação interna separadas: `docs/MANUAL_DO_USUARIO.md` é o manual público e a fonte única do conteúdo exibido no aplicativo; `docs/ROADMAP_DO_PROJETO.md` é o planejamento interno.
- O manual deve conter somente funcionalidades disponíveis, instruções de uso, regras observáveis pelo usuário, limitações conhecidas e histórico verificável. Não incluir nele ideias, planejamento ou detalhes estratégicos futuros.
- A tela do aplicativo deve carregar exclusivamente `docs/MANUAL_DO_USUARIO.md`. Nunca incluir o roadmap como asset nem apresentá-lo na interface do usuário.
- Antes de alterar uma funcionalidade, consultar o manual para entender e preservar o comportamento documentado e consultar o roadmap quando a mudança se relacionar a uma proposta futura.
- Ao criar, modificar ou remover uma funcionalidade, atualizar o manual na mesma etapa, incluindo o que mudou e as regras automáticas relevantes.
- Atualizar o roadmap conforme o andamento. Manter as propostas futuras no documento interno; só movê-las para o manual depois de confirmar a implementação e validação.
- No roadmap, identificar claramente ideias registradas, funcionalidades planejadas, itens em desenvolvimento, itens aguardando aprovação e itens implementados. Uma ideia ou fase proposta não é autorização para desenvolver.
- Nunca marcar uma funcionalidade como concluída sem verificar o código e executar as validações pertinentes.
- Registrar no histórico somente commits que já existam, com a data, a descrição e o hash real. Não antecipar nem inventar hashes para alterações sem commit.
