# SmartCompre — Status e retomada

Validação de 15/12/2026 após o ajuste de OCR — 164 testes Flutter passaram e `dart analyze --fatal-infos` terminou sem apontamentos. Sem nova instalação.

## Retomada após o build 18 — 15/12/2026

A cópia de desenvolvimento agora é `C:\Users\Usuário\Documents\Codex\2026-12-15\new-chat-3\SmartCompre-Git`. A cópia sem Git abaixo é histórica. O repositório original continua preservado. A base local partiu de 8653a6a. A integração GitHub parte de 21806c2 e preserva o histórico remoto. Antes de sincronizar, comparar as árvores e os commits de feature/ocr-v2. Não forçar o envio do histórico local.

O código inclui a correção da melancia. O APK 1.0.6 build 18 ainda não contém essa correção. O pubspec permanece em 1.0.6+15. Próximo teste no aparelho com nova compilação autorizada — repetir a etiqueta com e sem o nome, conferir os dois preços e verificar a lista salva.

Revisão de 15/12/2026.

## Ponto de retomada vigente em 15/12/2026 — build 18

- Cópia de trabalho com o comparador atualizado em `C:\Users\Usuário\Documents\Codex\2026-12-15\new-chat-3\smartcompre-comparacao-metragem`. A pasta contém AGENTS.md, pubspec.yaml, lib e test. Sem .git próprio. O original `C:\smartcompre` e a cópia em new-chat-2 estão em etapas anteriores. O diretório Documents\ChatGPT\SmartCompre foi encontrado vazio. Antes de integrar, comparar as diferenças e preservar as alterações locais. Nenhum commit ou push desta etapa.
- O pubspec declara 1.0.6+15. O APK efetivo é 1.0.6 build 18, pacote com.daniel.smartcompre, depuração ARM64 para o Moto G62. [SmartCompre-1.0.6-18-Completo.apk](https://chatgpt.com/library?file_id=libfile_733ae27a7b30819187db81d25f70ad43&account_id=45cbf59c-f38d-4d19-8363-5eada5f0bce0). SHA-256 CED4B6E695ACAB156A93CC9C64CD0681B3199E5CBA9D7143CC8149321B2F00F7.
- A segunda foto libera Comparar. É possível incluir a terceira antes de comparar. As cores refletem o preço equivalente. Para rolos com comprimentos diferentes, conferir folha e largura. Escolher envia uma opção diretamente à lista pelo preço de venda. Categoria do catálogo ou Outros. Dados incertos podem exigir conferência.
- 162 testes passaram e dart analyze --fatal-infos terminou sem apontamentos. O Android confirmou a instalação e abertura do build 18 no Moto G62. Daniel informou sucesso. O APK foi enviado para teste em campo. Aguardar retorno sobre atualização e preservação da lista no outro aparelho.
- Drive em 15/12 às 17h08, horário de Brasília, último arquivo conhecido OCR-569446. Nove ZIPs. Os dois mais recentes formam um caso do build 15. OCR-c8e761 leu a data de emissão como nome. OCR-569446 aponta para a mesma captura, corrigida para melancia, varejo R$ 16,90. Próxima investigação sugerida junto dos erros de descrição de papel. Aguardar autorização para mudar código.

## Compilação e comunicação verificadas

O agente do Work respondeu diretamente à consulta sobre a regra 6, o código e os metadados do APK. Os dez testes do comparador também foram executados por delegação. A sessão local separada do Codex recebeu de Daniel a instrução do build 17. O build 18 foi executado diretamente pelo Work. Essas experiências têm canais diferentes.

Para uma compilação completa autorizada, usar a raiz da cópia vigente e flutter build apk --debug --build-number=N com o número aprovado. A cópia tem android.overridePathCheck=true pelo acento no caminho. O build 17 completo serviu de base para o 18. Neste último, o Gradle recompilou Flutter e Kotlin com cache gravável e plugins locais, reaproveitou classes Java e dispensou a etapa CMake vazia do Flutter. Essa via incremental exige saídas compatíveis. Se houver alteração nativa ou de dependências, validar com compilação completa. Não limpar os caches por rotina.

Verificar o pacote, versionCode, assinatura e bibliotecas do APK gerado. Conferir o aparelho conectado antes de instalar. No Moto G62 de teste, serial 0080039771, a instalação por USB usou o servidor ADB já ativo. Verificar a versão instalada e a abertura. Preservar dados e interromper se houver conflito de assinatura. Nunca desinstalar ou limpar os dados para forçar atualização.

## Histórico anterior ao build 18

As próximas etapas citadas abaixo são históricas. Para retomar, use o ponto vigente acima.

## Estado da integração

- GitHub em feature/ocr-v2, referência consultada 21806c2, versão 1.0.5+14. Os quatro commits posteriores a 8653a6a são documentais.
- Checkout original em C:/smartcompre, HEAD 8653a6a, versão 1.0.5+14. As alterações rastreadas e os arquivos novos continuam no original.
- Cópia integrada em smartcompre-1.0.6-15-integrado. A base é 8653a6a. Ela contém as alterações locais do original e as diferenças selecionadas da ocr5c, com pubspec 1.0.6+15 e o mesmo pubspec.lock. O roadmap foi conciliado com o GitHub. A configuração local do Codex ficou fora da cópia.
- Validação da cópia integrada: 129 testes Flutter aprovados, dart analyze sem apontamentos e git diff --check aprovado. Esta etapa não gerou APK nem publicou código.

## Próxima etapa

- A correção da pimenta foi aplicada à cópia integrada e passou em 132 testes Flutter. Validar em Android com um APK de teste após autorizar a geração. O relato e o resultado da regressão estão em [Conhecimento OCR](CONHECIMENTO_OCR.md).
- Consultar a pasta privada de erros OCR ao retomar. Havia sete arquivos na última consulta. Agrupar originais e complementos por relatoOriginalId.
- Consultar [AGENTS.md](../AGENTS.md), [Manual do Usuário](MANUAL_DO_USUARIO.md) e [Roadmap](ROADMAP_DO_PROJETO.md). Usar o manual para o comportamento disponível, o roadmap para o planejamento e o Drive privado para evidências.

## Etapa 04C

A cópia de desenvolvimento lê EAN-8, EAN-13, UPC-A e UPC-E no mesmo recorte usado pelo OCR. O cadastro exibe um único valor detectado, preservando os zeros iniciais. Ausência, conflito entre códigos ou falha do leitor não bloqueiam o OCR. A etapa usa a dependência mobile_scanner já instalada e não consulta o catálogo. A conferência com câmera no Android ficou adiada durante os testes de campo.

## Etapa 04D

Validação local de formato e dígito de EAN/UPC, normalização de GTIN, identificação de códigos de circulação restrita e vínculo explícito com a descrição do produto e sua embalagem. A divergência aparece no cadastro e preserva o vínculo existente. O código não confirma o preço ou a autenticidade do produto. Foram aprovados 144 testes Flutter, com dart analyze sem apontamentos. A validação com câmera continua adiada.

## Etapa 04E

Estudo documental concluído em [Consulta de produtos por GTIN](ESTUDO_CATALOGO_GTIN.md). O catálogo local continua como base. A GS1 Brasil é candidata a um piloto contratado, com preço, cobertura do mix e condições para exibição e armazenamento ainda a confirmar. Sem alteração de código ou geração de APK.

## Etapa 05 — simulações do comparador

O cálculo em lib/core/utils/comparacao_precos.dart considera base, produto e variante confirmados, moeda, preço de venda, quantidade comprada e condições de varejo, atacado ou cartão. O ranking compara as razões exatas e arredonda só para exibição. O cálculo apresenta o custo de embalagens inteiras e a sobra de conteúdo quando houver. As opções de preço continuam usando as condições do modelo OpcaoPreco.

| Simulação | Resultado |
|---|---|
| 36 rolos por R$ 29,00 contra 12 por R$ 12,99, com metragem e folha iguais | R$ 0,81 contra R$ 1,08 por rolo. Economia de R$ 9,97 ou 25,58% para 36 rolos. |
| 15 rolos por R$ 14,00 contra 12 por R$ 12,99 | Economia proporcional de R$ 2,24. Duas embalagens de referência custam R$ 25,98 e somam 24 rolos, nove além da quantidade comparada. |
| 5 L por R$ 34,90 contra 1 L por R$ 8,49 | R$ 6,98 contra R$ 8,49 por litro. Economia de R$ 7,55 para 5 L. |
| 12 leites de 1 L por R$ 62,28 contra unidade de 1 L por R$ 5,49 | R$ 5,19 contra R$ 5,49 por unidade. Economia de R$ 3,60 para 12 unidades. |

A primeira rodada validou o cálculo isolado com dados simulados. A integração posterior está registrada abaixo. A contribuição de preços em nuvem permanece planejada.

## Etapa 05 — tela e captura sequencial

O comparador está disponível em Produtos e nos detalhes da lista. Reutiliza a câmera para receber os resultados do OCR em uma sessão temporária, mostra equivalência e desembolso lado a lado e permite remover, conferir ou escolher uma opção. A inclusão usa o cadastro existente e ocorre uma única vez ao salvar. O caminho de comparação descarta a foto temporária após a leitura. O formato de venda e as condições de preço seguem disponíveis para conferência.

Moto G62 disponível para a futura checagem física. Conferir enquadramento do recorte, leitura repetida ao reabrir a câmera, ações em retrato e paisagem e inclusão final. O fluxo atual foi validado com capturas simuladas. O envio colaborativo de preços permanece pendente.

Validação concluída com 159 testes Flutter e dart analyze --fatal-infos sem apontamentos. Os testes de interface simularam capturas, retrato, paisagem, cancelamento e gravação de um único item na lista pelo preço de venda.

## APK para o Moto G62

O Flutter de depuração foi compilado a partir da cópia local e reempacotado sobre a base Android de teste 1.0.6 build 15, com assinatura e conteúdo verificados. O APK foi copiado para Download no Moto G62 via transferência USB, com confirmação de nome e tamanho. A instalação e os ensaios de câmera e tela permanecem pendentes porque o ADB do Windows falhou no perfil desta sessão.

## Retorno do teste no Moto G62

Daniel confirmou pelo chat que o comparador funcionou com as etiquetas artificiais. Na cópia de desenvolvimento, os cartões ganharam fundos claros conforme a faixa de preço equivalente. A comparação automática por rolo mantém separadas as metragens por rolo diferentes. Para comparar por 100 m, use Conferir nas duas opções, informe a metragem total em centímetros e confirme a equivalência dos papéis.

Os cartões passaram a mostrar a quantidade de rolos multiplicada pelo comprimento unitário, com o total em metros quando os dois dados são identificados sem ambiguidade. 36 rolos de 20 m e 24 rolos de 30 m aparecem com 720 m por pacote. A base de comparação e o preço da embalagem são mantidos. Sem geração de APK nesta etapa.

## APK de teste com metragem total e cores

Flutter run foi tentado no Moto G62 e parou na inicialização do ADB, bloqueada no perfil desta sessão. A parte Flutter foi compilada e empacotada sobre a base Android de teste, com assinatura verificada. SmartCompre-1.0.6-15-Metragem-MotoG62.apk foi copiado por USB e confirmado em Download no Moto. A instalação e a captura física desta revisão ainda estão pendentes. As etiquetas de teste de 36 × 20 m (R$ 29,00) e de 24 × 30 m (R$ 27,00) devem mostrar 720 m nas duas opções.
