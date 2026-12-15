# SmartCompre — Status e retomada

## 15/12/2026 — Pesquisa pública de estabelecimentos

O formulário abre o Google Maps com o nome e a cidade fornecidos. No Android, o SmartCompre recebe texto compartilhado. Também aceita colagem manual e só grava após confirmação. Um link curto pode fornecer apenas uma referência ao mapa. A versão atual não descobre as coordenadas nem consulta o GPS.

Os 226 testes Flutter passaram, incluindo 12 novos. Análise Flutter sem apontamentos. A atividade Kotlin compilou isoladamente e o manifesto contém o filtro de texto. Não foi gerado APK nem executado teste em aparelho. Ainda falta validar a busca real, o retorno do Maps com o formulário aberto e a abertura pelo menu Compartilhar em Android.

## 15/12/2026 — Análise Flutter restabelecida

As falhas de inicialização descritas abaixo são históricas. O Flutter 3.44.8 instalado usava o comprimento em caracteres no cabeçalho da mensagem enviada ao servidor. Um caminho com acento ocupa mais bytes em UTF-8. O script [analisar.ps1](../tool/analisar.ps1) passa a raiz explicitamente, usando os nomes curtos disponíveis no Windows e conferindo se o caminho aponta para a mesma pasta. Não requer mover o projeto nem alterar o SDK instalado.

No ambiente de trabalho, usar a opção `-SdkRoot` com uma cópia preparada e gravável do SDK. Ela executa o analisador Flutter com cache isolado durante o comando. O fluxo exige dependências já resolvidas, mantém avisos e informações como falhas e devolve o código de saída. Se o Windows não tiver nomes curtos disponíveis, o script avisa e tenta o caminho original.

Validação de controle com erro temporário de tipo detectado em teste. Após a remoção, a análise Flutter passou sem apontamentos, inclusive em sessão nova. A suíte Flutter passou nos 214 testes. Nenhum APK gerado.

## 15/12/2026 — Catálogo offline de Mercado

O cadastro sugere setor por nome e reconhece 13 embalagens pelo GTIN. O comparador usa o setor pelo nome quando não há cadastro pessoal. A base inclui 421 termos em 14 setores, além da opção Outros. [Critérios e fontes](ESTUDO_CATALOGO_GTIN.md).

214 testes Flutter aprovados, incluindo 24 novos. A análise Dart não encontrou apontamentos. Flutter analyze não concluiu devido à falha de inicialização do servidor de análise. Sem nova compilação Android, instalação ou teste por câmera.

## 15/12/2026 — Etapa 2 validada em testes automatizados

Comparador por unidade, litro, quilo e metragem. Conteúdo em destaque, empate explícito e economia em relação à oferta comparável mais cara por medida, com possibilidade de referência manual. Contagens conflitantes exigem conferência. O preço de venda continua sendo enviado à lista.

Passaram os 190 testes Flutter, incluindo 12 novos. A análise estática do Dart terminou sem apontamentos. O comando flutter analyze encontrou uma falha de protocolo na inicialização do servidor de análise. Ainda falta validar com câmera em uma nova compilação. O build 18 não inclui as etapas 1 e 2.

## 15/12/2026 — Estabilização do OCR e revisão de privacidade

- O reconhecimento sinaliza medidas ambíguas sem converter letras em números. O peso explícito da balança continua disponível.
- Validação com dados simulados. Os 178 testes Flutter passaram. A análise Dart com avisos informativos tratados como falhas terminou sem apontamentos. A análise via Flutter não concluiu por falha de comunicação com o servidor de análise.
- A versão declarada é 1.0.6+15. O último APK de testes é o build 18, anterior aos ajustes recentes do OCR. Ainda falta validar a captura por câmera em nova compilação.
- Antes da retomada, consulte [as instruções](../AGENTS.md), o [manual](MANUAL_DO_USUARIO.md) e o [roadmap](ROADMAP_DO_PROJETO.md). Mantenha informações específicas do ambiente na ficha privada.
- Para uma atualização, confira pacote, assinatura, versão, arquitetura e aparelho de destino. Preserve os dados e a instalação anterior se houver incompatibilidade.

## Histórico técnico

A integração de catálogo e comparador foi seguida pelo tratamento de nomes ausentes e preços iguais. A tela oferece comparação de duas ou três opções, com destaque por preço equivalente. A escolha envia o preço de venda à lista. A validação anterior do build 18 incluiu instalação e abertura em Android.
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

Conferir em Android o enquadramento, a reabertura da câmera, a orientação da tela e a inclusão final na lista.

Validação concluída com 159 testes Flutter e dart analyze --fatal-infos sem apontamentos. Os testes de interface simularam capturas, retrato, paisagem, cancelamento e gravação de um único item na lista pelo preço de venda.

Os cartões passaram a mostrar a quantidade de rolos multiplicada pelo comprimento unitário, com o total em metros quando os dois dados são identificados sem ambiguidade. 36 rolos de 20 m e 24 rolos de 30 m aparecem com 720 m por pacote. A base de comparação e o preço da embalagem são mantidos. Sem geração de APK nesta etapa.
