# SmartCompre — Roadmap do Projeto

## Finalidade e status

Este documento é o registro interno da visão futura e das propostas de evolução do SmartCompre. Não é exibido no aplicativo e não representa autorização para desenvolver qualquer item. O [Manual do Usuário](./MANUAL_DO_USUARIO.md) documenta somente funcionalidades disponíveis e orientações de uso.

As fases abaixo são uma sugestão de sequência, não um compromisso. Podem ser reorganizadas conforme viabilidade técnica, custos e evolução do negócio.

### Situação atual das propostas

- **Ideias registradas:** possibilidades ainda sem planejamento aprovado.
- **Funcionalidades planejadas:** itens que venham a receber decisão explícita de planejamento; não implica implementação.
- **Em desenvolvimento:** nenhuma das propostas deste roadmap está identificada como em desenvolvimento nesta revisão.
- **Aguardando aprovação:** ampliar a padronização de textos para campos ainda não abrangidos requer definir escopo e regras.
- **Implementadas:** quando uma funcionalidade for confirmada no código e validada, removê-la das propostas e documentá-la como disponível no Manual do Usuário. Não marcar como concluída antes dessa confirmação.

## Visão estratégica

O objetivo de longo prazo do SmartCompre é evoluir de um aplicativo de listas e controle de gastos para uma plataforma colaborativa de informações de produtos, preços e estabelecimentos, capaz de ajudar o consumidor a comparar, economizar, solicitar compras e receber produtos em casa.

## Ideia anterior preservada

- **Padronização de textos:** ampliar, com regras específicas para cada finalidade, a padronização já existente para nomes de listas, estabelecimentos e categorias. Ainda não foi confirmada uma normalização central aplicada a todos os campos.

## Fase 1 — Aprimorar a experiência atual, listas, sugestões e captura por IA

- **A. Criação inteligente de listas**
  - Sugerir produtos já cadastrados no dispositivo conforme o usuário digita.
  - Permitir selecionar uma sugestão ou cadastrar um produto novo.
  - Respeitar categorias e tipos de estabelecimento.
  - Futuramente, integrar com um catálogo central compartilhado.
- **E. Evolução da captura de informações por inteligência artificial**
  - Melhorar o reconhecimento de produtos por imagens, etiquetas, códigos de barras e notas fiscais.
  - Identificar nome, marca, categoria, peso, volume, unidade e preço.
  - Diferenciar preços normais, promocionais, atacadistas e condições especiais.
  - Interpretar corretamente preço por unidade, quilo, litro e embalagem.
  - Reconhecer produtos semelhantes sem confundir marcas e tamanhos.
  - Utilizar nível de confiança da leitura e solicitar confirmação do usuário quando houver dúvida.
  - Aproveitar correções confirmadas para melhorar o reconhecimento.
  - Organizar as informações extraídas para envio futuro ao repositório central.
  - Prever privacidade, consentimento e proteção das imagens e dados enviados.

## Fase 2 — Cadastro inteligente de estabelecimentos, compartilhamento e comparação de preços

- **B. Compartilhamento de listas pelo WhatsApp**
  - Enviar uma lista por link e permitir que outro usuário abra ou importe a lista no SmartCompre.
  - Durante a compra, identificar produtos capturados ou selecionados e dar baixa automaticamente.
  - Mostrar os produtos que ainda faltam.
  - Futuramente, permitir compras simultâneas com sincronização entre usuários.
- **C. Comparação de preços**
  - Montar uma lista e escolher três estabelecimentos.
  - Comparar os preços de cada produto.
  - Calcular o total estimado em cada estabelecimento.
  - Destacar menores preços e economia potencial.
  - Tratar produtos sem preço disponível sem inventar valores.
- **D. Pesquisa e cadastro de estabelecimentos**
  - Oferecer pesquisa de estabelecimentos usando Google Places ou serviço apropriado do Google.
  - Permitir selecionar e confirmar o estabelecimento correto.
  - Preencher nome, endereço, cidade e localização, quando disponíveis.
  - Preservar o cadastro manual atual como alternativa.
  - Prever prevenção de estabelecimentos duplicados.

## Fase 3 — Infraestrutura do provedor e repositório central colaborativo

- **G. Repositório central e coleta colaborativa de dados**
  - Organizar e enviar ao provedor informações coletadas pelos usuários para construir uma base compartilhada e confiável.
  - Prever produtos, códigos de barras, marcas e categorias; preços e unidades de medida; estabelecimentos e localização.
  - Registrar data e horário da coleta.
  - Registrar a origem da informação: OCR, código de barras, digitação, nota fiscal ou atualização do estabelecimento.
  - Identificar a condição promocional.
  - Prever validação, deduplicação, atualização e indicador de confiabilidade.
  - Prever controle de acesso, consentimento e proteção de dados pessoais.
  - Integrar futuramente com comparação de preços, histórico e recomendações.

## Fase 4 — Histórico, confiabilidade, recompensas e participação dos estabelecimentos

- **H. Histórico e evolução dos preços**
  - Manter histórico por produto e estabelecimento.
  - Mostrar variação dos preços ao longo do tempo.
  - Identificar tendências e oportunidades de economia.
- **I. Recompensas por contribuições**
  - Incentivar usuários a enviar informações úteis e atualizadas.
  - Estudar descontos, pontos ou benefícios conforme a qualidade das contribuições.
- **J. Atualização pelos estabelecimentos**
  - Possibilitar que funcionários ou responsáveis atualizem preços.
  - Prever identificação e validação do estabelecimento.
- **K. Economia e logística**
  - Recomendar estabelecimentos considerando o custo total da lista.
  - Planejar compras em uma ou mais lojas.
  - Considerar distância, deslocamento, preço e economia potencial.

## Fase 5 — **F — Compras sob demanda e entrega em casa**: nova ideia estratégica

Estudar uma possível expansão do SmartCompre para uma plataforma que conecte consumidores a compradores e entregadores.

### Fluxo imaginado

1. O consumidor monta sua lista.
2. Informa endereço ou localização de entrega.
3. Escolhe um estabelecimento ou utiliza a comparação de preços.
4. O aplicativo apresenta uma estimativa do valor dos produtos.
5. O consumidor solicita que outra pessoa realize as compras.
6. Um comprador ou entregador disponível recebe a solicitação e pode aceitar o serviço.
7. O profissional vai ao estabelecimento, compra os produtos e registra os itens adquiridos.
8. O aplicativo atualiza a lista, mostrando itens comprados e pendentes.
9. O profissional entrega os produtos no endereço informado.
10. O consumidor acompanha a compra e recebe o pedido.

### Benefícios e modelo de negócio imaginados

- O consumidor economiza tempo, conhece previamente uma estimativa dos gastos e recebe os produtos em casa.
- O comprador/entregador recebe remuneração pela realização das compras e entrega.
- O SmartCompre pode receber comissão ou taxa de intermediação.

### Funcionalidades a estudar

- Cadastro e validação de compradores e entregadores.
- Disponibilidade, localização e distância.
- Distribuição de solicitações e aceitação de serviços.
- Cálculo transparente da taxa de serviço e entrega.
- Estimativa do custo dos produtos.
- Limite de orçamento autorizado pelo consumidor.
- Autorização para substituições de produtos.
- Tratamento de produtos indisponíveis.
- Registro de comprovantes e valores efetivamente pagos.
- Acompanhamento do andamento e entrega.
- Avaliação do serviço.
- Pagamentos seguros e divisão dos valores entre participantes.
- Regras de cancelamento, reembolso, responsabilidade e suporte.

**Estimativa e valor final:** o valor dos produtos antes da compra será uma estimativa. O aplicativo deverá deixar clara a diferença entre estimativa e valor final, considerando disponibilidade, promoções e alterações de preço.

**Condição para qualquer implementação:** este modelo precisa de estudo comercial, operacional, jurídico e financeiro antes de qualquer implementação.

## Fase 6 — Expansão para outros segmentos comerciais

- **L. Expansão para outros segmentos:** adaptar o sistema para controle de estoque e produtos de outros comércios, como vestuário e autopeças.

## Consolidação estratégica complementar — 29/11/2026

Esta seção consolida decisões e possibilidades discutidas em 29/11/2026 sem alterar as propostas anteriores. Os itens abaixo são ideias ou decisões estratégicas, não autorização para implementação.

### 15. Decisões confirmadas de abrangência

- O SmartCompre será tratado como uma plataforma multissetorial de comparação de preços, controle de compras, economia colaborativa e futura gestão financeira.
- Supermercados continuam sendo o ambiente inicial de desenvolvimento e testes, mas não limitam o alcance comercial futuro.
- A criação dinâmica de tipos de estabelecimento, categorias, cadastros e listas deve ser preservada para permitir a expansão.
- A evolução futura deve considerar farmácias, postos de combustível, pet shops, materiais de construção, autopeças, serviços e outros segmentos.
- O modelo estratégico deverá prever unidade, kg, grama, litro, mililitro, metro e serviços como unidades de comercialização distintas.

### 16. Código de barras e identidade comercial

- O GTIN/EAN poderá ser utilizado como identificação complementar quando disponível.
- A leitura não dependerá do acesso a sistemas internos dos estabelecimentos.
- O código de barras identifica o produto, mas não comprova seu preço.
- Deverão ser diferenciados códigos universais, códigos internos e códigos de produtos pesados.
- Sempre que tecnicamente adequado, o código poderá ser reconhecido na mesma imagem recortada utilizada pelo OCR.
- A leitura do código da embalagem será considerada complementar e não obrigatória.
- Códigos serão armazenados como texto para preservar zeros iniciais.
- A identidade comercial do produto deverá ser separada dos registros de preço por estabelecimento e data.
- Deverão ser diferenciadas comparações entre produtos idênticos e produtos equivalentes.

### 17. Comparação por equivalência

- O cálculo estratégico deverá considerar preço equivalente por unidade, kg, litro ou outra medida compatível.
- Poderão ser comparadas embalagens com diferentes quantidades e volumes.
- Exemplos a considerar: caixa com 12 unidades de leite versus unidade avulsa e embalagem de 5 litros versus embalagem de 1 litro.
- Deverão ser diferenciados preço efetivo de venda, conteúdo da embalagem, quantidade adquirida e preço equivalente.
- O preço equivalente não substituirá o preço efetivo de venda.
- Quando aprovado, a comparação direta entre produtos poderá ocorrer antes da inclusão na lista.
- O funcionamento atual das opções de varejo e atacado deverá ser preservado.

### 18. Captura, recorte e descarte de imagens

- O recorte deverá continuar com a finalidade de eliminar informações de embalagens, produtos e etiquetas vizinhas que possam confundir o OCR.
- A câmera será aberta somente mediante solicitação do usuário.
- Na utilização pessoal, as informações temporárias deverão ser extraídas e validadas antes do descarte das imagens temporárias.
- As implementações deverão evitar o acúmulo de fotografias no armazenamento do celular.
- Casos de sucesso, cancelamento e falha deverão ser verificados futuramente para definir o descarte seguro das imagens originais e recortadas.
- Contribuições colaborativas autorizadas poderão prever envio da imagem recortada como evidência do preço.
- Antes de excluir uma cópia temporária destinada ao envio, a aplicação deverá confirmar o recebimento.
- Políticas de retenção, privacidade, segurança e tratamento de falhas continuarão pendentes de definição.
- Não presume-se que o descarte completo já esteja implementado sem verificar o código correspondente.

### 19. Evolução do OCR e inteligência artificial

- Os cenários atualmente funcionais deverão ser preservados.
- Deverá ser avaliado o uso de posição, tamanho e contexto dos textos reconhecidos na etiqueta.
- Preços principais deverão ser distinguidos de informações complementares em letras menores.
- O reconhecimento estratégico deverá considerar preços promocionais, atacadistas, varejistas e condições especiais.
- Poderá ser estudada uma arquitetura híbrida com reconhecimento local e inteligência artificial complementar para casos complexos.
- Nenhum fornecedor de IA, serviço em nuvem ou dependência será definido sem estudo e aprovação.
- Testes com imagens reais e simulações deverão anteceder alterações nas regras existentes.
- Os seguintes exemplos reais foram relatados pelo usuário e permanecem casos de estudo sujeitos a validação:
  - pepino comum em oferta, com preço visual 4,98 e indicação de kg dentro de um círculo;
  - carvão Caximba em embalagem de 8 kg, com preço de venda 49,99 referente ao pacote inteiro;
  - etiqueta amarela de biscoito Panco, com preço principal 8,99 e informação complementar em letras pequenas interpretada incorretamente pelo reconhecimento.

### 20. Diagnóstico colaborativo e melhoria contínua

- Poderão ser disponibilizados futuramente mecanismos de identificação e comunicação de falhas nas versões gratuita e premium.
- Mediante autorização, poderão ser coletados imagem recortada, texto bruto do OCR, interpretação original, correção confirmada e informações técnicas necessárias.
- Caso a imagem original seja necessária para investigar falhas de recorte, será solicitada autorização específica.
- Evitar-se-á armazenamento permanente das imagens no celular.
- Erros poderão ser analisados centralmente.
- Casos reais confirmados poderão ser convertidos em testes automatizados de regressão.
- Correções individuais não alterarão automaticamente as regras de todos os usuários sem validação.

### 21. Comparação geográfica complementar

- Poderão ser realizadas pesquisas em qualquer cidade onde existam informações disponíveis.
- Localização e identificação do estabelecimento poderão associar contribuições.
- Data, atualidade e confiabilidade deverão ser exibidas junto às informações.
- Geolocalização ou identificação do estabelecimento não serão consideradas comprovação isolada do preço.
- Como exemplo futuro, um usuário viajando poderá comparar os três postos de combustível mais próximos em uma cidade desconhecida.
- Combustíveis poderão ser identificados sem depender de código de barras.
- Preço por litro, tipo de combustível, condições de pagamento e distância deverão ser considerados.
- Painéis de preços e outras fontes poderão ser avaliados conforme o segmento.

### 22. Modelo comercial, publicidade e permissões

- A versão gratuita será financiada por publicidade, com banner em área reservada durante a utilização do aplicativo.
- Uma área reservada para banner deverá ser prevista sem sobreposição aos controles essenciais.
- O planejamento das interfaces deverá considerar o espaço publicitário e seu impacto na tela da câmera e no recorte.
- Todas as versões premium serão livres de publicidade, independentemente do módulo contratado.
- Contratações independentes de módulos poderão ser permitidas.
- Poderá haver preços diferentes por módulo e eventual pacote completo.
- Os módulos conceituais poderão incluir Compare, Economize e Gestor Financeiro, além de outros futuros.
- As permissões deverão ser previstas individualmente por módulo, sem depender somente de classificação binária gratuito/premium.
- Preços, pacotes e regras comerciais detalhadas ainda não foram definidos.

### 23. Gestão financeira complementar

- O futuro modelo poderá prever listas ou situações específicas com movimentações de entrada e saída.
- Serão previstas receitas, despesas e saldo.
- Listas convencionais de compras manterão seu comportamento próprio.
- Poderão existir categorias financeiras personalizadas, histórico, gráficos e metas.
- Deverá ser estudada a integração de compras efetivamente realizadas ao controle financeiro.
- Listas planejadas deverão ser diferenciadas de gastos efetivamente realizados.
- Poderão ser estudados indicadores de economia mensal e anual.
- A estrutura definitiva dos dados financeiros depende de planejamento e aprovação.

### 24. Segurança funcional da versão gratuita

Decisões funcionais confirmadas:

- Não será exigido cadastro por e-mail para utilização gratuita.
- Poderá ser disponibilizado acesso livre ou proteção opcional por PIN local.
- Não será oferecida recuperação de PIN por e-mail.
- Não será adotado bloqueio automático por tempo de inatividade.
- O desligamento da tela não bloqueará automaticamente o aplicativo.
- Bloquear e desbloquear o celular não exigirá novamente o PIN durante uma sessão ativa.
- Alternar aplicativos, atender chamadas ou utilizar a câmera não deverá encerrar a sessão.
- Deverá existir ação explícita de bloquear ou encerrar o aplicativo.
- Após bloqueio ou encerramento voluntário, o PIN será solicitado novamente quando a proteção estiver ativada.
- Dados confirmados deverão ser preservados antes do encerramento.

Pontos pendentes de definição e validação:

- quantidade de dígitos do PIN;
- armazenamento seguro e limitação de tentativas;
- possibilidade de biometria;
- procedimento em caso de esquecimento do PIN;
- comportamento após encerramento involuntário pelo Android, encerramento forçado ou reinicialização.

### 25. Segurança e contas premium

- A contratação de módulo premium deverá permitir conta pessoal autenticada por e-mail.
- Deverão ser previstos cadastro, login, verificação de e-mail e recuperação de senha.
- A conta poderá gerenciar todos os módulos contratados.
- Autenticação, autorização, assinatura e proteção local deverão ser separadas.
- Dados gratuitos existentes deverão ser migrados para a conta premium com segurança e sem perda.
- Backup, sincronização, restauração de compras e gerenciamento de sessões deverão ser estudados.
- Encerramento do aplicativo será diferente da saída da conta.
- Informações financeiras exigirão proteção adequada.
- Cancelamento, downgrade, exclusão de conta e acesso aos dados dependerão de regras futuras.

### 26. Reaproveitamento tecnológico

- O SmartCompre poderá originar componentes tecnológicos reutilizáveis.
- Interface, reconhecimento de informações, persistência, cálculos e regras de negócio poderão manter independência quando tecnicamente adequado.
- Não será iniciada reestruturação ampla apenas para antecipar possibilidades futuras.
- Poderão ser estudados aplicativos empresariais independentes para estoque, inventário, almoxarifado e expedição.
- Componentes de câmera, OCR, código de barras, cadastros, listas, categorias e validação poderão ser reaproveitados.
- Dados e permissões entre empresas e usuários deverão ser separados.

### 27. Aplicativos empresariais — ideias futuras

- Cadastro de peças e materiais por código de barras.
- Controle de estoque, entradas, saídas, transferências e devoluções.
- Reconhecimento e contagem de peças por fotografia, com confirmação humana.
- Exemplos incluem porcas, parafusos e componentes industriais.
- As limitações de identificação visual, escala e peças sobrepostas deverão ser consideradas.
- Importação de listas de materiais provenientes de orçamentos ou projetos de clientes.
- Reserva, separação e conferência de materiais pelo almoxarife.
- Conferência por código de barras durante carregamento de caminhões.
- Controle de expedição por cliente, projeto ou ordem de serviço.
- Reserva, separação e saída efetiva deverão ser diferenciadas para evitar baixas duplicadas.
- Movimentações, responsáveis e rastreabilidade deverão possuir histórico.
- A comercialização empresarial será estudada independentemente do SmartCompre.

### 28. Recuperação de ideias históricas

- Duplicação de listas.
- Exibição dos últimos três produtos inseridos.
- Sugestões de produtos e categorias frequentemente utilizados.
- Comparação integral de listas entre estabelecimentos.
- Abertura da localização do estabelecimento em aplicativo de mapas.
- Indicadores de economia mensal e anual.
- Metas financeiras e possível indicador de saúde financeira.
- Suporte futuro a outras moedas.

Estas ideias históricas são possibilidades registradas, não funcionalidades aprovadas para implementação.
