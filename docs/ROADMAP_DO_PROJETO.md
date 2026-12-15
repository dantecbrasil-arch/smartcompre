# SmartCompre — Roadmap do Projeto

## Base de Mercado — 15/12/2026

Implementado o catálogo inicial offline com 421 termos, 14 setores e 13 embalagens. A confirmação pessoal tem prioridade. Próxima validação com etiquetas de produtos de mesmo nome e volumes diferentes, abreviações, itens de balança e termos regionais. Ampliar o conjunto por embalagem confirmada, com origem registrada e verificação de uso antes de incorporar bases de terceiros.

## 15/12/2026 — Etapa 2 do comparador

Implementada a leitura de embalagens múltiplas com ×, medidas por extenso e contagens abreviadas. Sabonetes em barra com gramatura igual usam preço por unidade. A referência automática considera o maior preço equivalente entre as opções comparáveis. Empates totais têm aviso. Próxima validação em Android com duas e três fotos, conferência das condições e inclusão na lista.

## 15/12/2026 — Estabilização do OCR

Implementada a revisão de medidas ambíguas em etiquetas de unidade e balança. Testes automatizados cobrem texto e posição. Conferência com câmera pendente.

## 15/12/2026 — OCR de etiquetas com dados da loja

Implementado no código após o build 18. Ignorar linhas de emissão e identificação da loja, preservar preços iguais da tabela comercial e solicitar conferência quando falta o nome. Validação em campo pendente.

## Finalidade e status

Este documento é o registro interno da visão futura e das propostas de evolução do SmartCompre. Não é exibido no aplicativo e não representa autorização para desenvolver qualquer item. O [Manual do Usuário](./MANUAL_DO_USUARIO.md) documenta somente funcionalidades disponíveis e orientações de uso.

As fases abaixo são uma sugestão de sequência, não um compromisso. Podem ser reorganizadas conforme viabilidade técnica, custos e evolução do negócio.

### Situação atual das propostas

- **Em validação:** separação de nomes em etiquetas repetidas e sugestão de CARVÃO para CARVA0 com medida. Conferir no Android com duas etiquetas de carvão e preservar códigos alfanuméricos.

- **Em validação no Android:** versão 1.0.6 (15) na tela inicial, relato em um toque sem diálogo e complemento sem imagem no salvamento do mesmo cadastro. O campo relatoOriginalId em camposConferidos identifica o relato inicial. Tratar os campos finais como informação do usuário sujeita a conferência.

- **Em validação no Android:** separar o título cortado de sua repetição e recuperar cabeçalhos de atacado com letras trocadas em tabelas com cartão e varejo. Validar o mínimo com nova captura. Preservar a leitura original no diagnóstico.

- **Ideias registradas:** possibilidades ainda sem planejamento aprovado.
- **Comparador Inteligente de Produtos por Captura Sequencial:** fluxo local em validação (seção 17.1).
  - Também têm registro aprovado e implementação pendente de autorização a ampliação da contribuição de preços (Fase 3 e seção 18), as recompensas por contribuições (Fase 4, item I) e o canal de sugestões e diagnóstico de leitura (seção 20).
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
  - **15/12/2026 — primeira etapa implementada no código.** Pesquisa pública por nome e cidade com [Google Maps URLs](https://developers.google.com/maps/documentation/urls/get-started), recebimento de texto pelo Android e colagem com revisão. Preservar o cadastro manual. Sem consulta ao Places, chave de API, resolução automática de links curtos ou permissão de GPS.
  - O link opcional identifica a localização para reabertura. A identificação por Place ID e a validação de coordenadas continuam futuras. Validar o compartilhamento real, os formatos enviados pelo Maps e filiais homônimas antes de distribuir.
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
  - Prever o recebimento das observações de preço do comparador (seção 17.1), inclusive das opções descartadas e das sessões sem compra. Manter essas observações em registros próprios, separados de compras e itens do carrinho. Aplicar as regras de autorização, validação, deduplicação e fila offline da seção 17.1.
  - **Ampliação planejada, com implementação pendente de autorização.** Estender as regras da seção 17.1 a toda captura em listas novas ou existentes, capturas avulsas e no comparador, em todos os estabelecimentos. Solicitar autorização opcional e explícita na primeira abertura, sem repetir a pergunta por lista ou foto. Permitir revogação em **Configurações > Privacidade** para interromper envios futuros e pendentes.
  - Com autorização ativa, registrar cada preço válido como observação antes da escolha da oferta, mesmo sem compra. Executar o OCR localmente e enviar por padrão apenas os dados estruturados mínimos para identificar produto, embalagem, preço, estabelecimento, momento e condições de venda. Sem conexão, usar fila offline e revalidar a autorização antes de enviar. Aplicar à evidência em imagem as regras da seção 18.
  - Deduplicar e validar observações pelo mesmo produto, embalagem, estabelecimento, período e condições de venda. Considerar confirmações independentes, coerência matemática, histórico de preços e erros comuns de OCR. Manter divergências em análise até validação, sem confirmação automática.
  - Integrar futuramente com comparação de preços, histórico e recomendações.

## Fase 4 — Histórico, confiabilidade, recompensas e participação dos estabelecimentos

- **H. Histórico e evolução dos preços**
  - Manter histórico por produto e estabelecimento.
  - Mostrar variação dos preços ao longo do tempo.
  - Identificar tendências e oportunidades de economia.
- **I. Recompensas por contribuições**
  - Incentivar usuários a enviar informações úteis e atualizadas.
  - Estudar descontos, pontos ou benefícios conforme a qualidade das contribuições.
  - **Planejado, com implementação pendente de autorização.** Desbloquear módulos premium de forma progressiva e temporária, com progresso visível e sem cobrança automática. Estudar campanhas e outros benefícios. Quantidades exigidas e prazos de acesso permanecem em definição.
  - Avaliar separadamente o volume de contribuições válidas e sua qualidade, considerando atualidade, diversidade e correções úteis. Usar a validação da Fase 3 para evitar repetição e fraude. O consentimento por si só não gera recompensa, e recusar o envio de fotos não reduz o progresso.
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
- A identidade comercial do produto deverá ser separada do histórico de preços por estabelecimento, data e condição de venda, incluindo modalidade, exigência de cartão e quantidade mínima.
- Códigos internos ou de produtos pesados terão o alcance restrito à loja ou rede que os emitiu, conforme origem verificada. Não deverão funcionar como identidade universal.
- Um dígito verificador válido indica consistência do código. A identidade do produto e da embalagem depende de fonte e correspondência verificadas.
- Deverão ser diferenciadas comparações entre produtos idênticos e produtos equivalentes.

### 17. Comparação por equivalência

- O cálculo estratégico deverá considerar preço equivalente por unidade, kg, litro ou outra medida compatível.
- Poderão ser comparadas embalagens com diferentes quantidades e volumes.
- Exemplos a considerar: caixa com 12 unidades de leite versus unidade avulsa e embalagem de 5 litros versus embalagem de 1 litro.
- Deverão ser diferenciados preço efetivo de venda, conteúdo da embalagem, quantidade adquirida e preço equivalente.
- O preço equivalente não substituirá o preço efetivo de venda.
- A comparação direta antes da inclusão na lista está integrada ao fluxo local descrito na seção 17.1.
- O funcionamento atual das opções de varejo e atacado deverá ser preservado.

#### 17.1 Comparador Inteligente de Produtos por Captura Sequencial

**15/12/2026 — fluxo local integrado.** Disponível na cópia de desenvolvimento, com cenários automatizados. A confirmação em Android e a contribuição opcional em nuvem seguem pendentes.

- Na tela de compras, **Comparar Produtos** abrirá a câmera. Cada foto preencherá automaticamente uma opção na mesma lista temporária. O botão **+** permitirá fotografar mais opções, sem limite fixo de duas. O usuário poderá remover opções individualmente, com recálculo automático, ou sair com o carrinho intacto.
- A captura deverá identificar produto, preço de venda, quantidade contida na embalagem, unidade, metragem, promoções, preços de atacado e varejo e quantidades mínimas aplicáveis. Para dados faltantes ou incertos, o aplicativo tentará consultar o catálogo pelo código de barras, solicitar uma foto complementar ou pedir confirmação apenas do dado incerto. A comparação dispensará digitação, com correção manual opcional.
- A comparação usará uma base comum e compatível por unidade ou rolo, kg, litro, 100 m ou rendimento. Deverá sinalizar a metragem e o tipo de folha, quando aplicáveis. Opções incompatíveis aparecerão sem classificação.
- Comparar após duas ou três fotos exibe o resultado na base compatível. Escolher inclui diretamente no carrinho. Validação física pendente.
- A interface destacará em verde o menor custo equivalente elegível. Deverá mostrar a economia em reais e em percentual, com a opção de referência e as quantidades equivalentes, além do desembolso real e da quantidade mínima para o preço de atacado.
- **Exemplo.** Com a mesma metragem por rolo e o mesmo tipo de folha, um pacote de 36 rolos por R$ 29,00 equivale a três pacotes de 12 rolos a R$ 12,99 cada, que custam R$ 38,97. A exibição arredondada mostra R$ 0,81 por rolo e R$ 1,08 por rolo, respectivamente. A economia é de R$ 9,97 (25,58%) em relação aos três pacotes. A comparação e a economia usarão os valores antes do arredondamento para exibição.
- O usuário poderá escolher qualquer opção e adicioná-la uma única vez pelo preço de venda, com uma quantidade válida para as condições da oferta. O aplicativo reaproveitará os dados capturados, sem exigir nova foto ou digitação.

**Contribuição opcional de preços**

- Com autorização ativa, cada opção válida capturada gerará automaticamente uma observação de preço para o repositório na nuvem antes da escolha ou conclusão da comparação, inclusive se a opção for descartada ou se a sessão terminar sem compra. A observação será independente dos registros de compra e do carrinho.
- Cada observação identificará o produto, o estabelecimento, a data e hora da captura e as condições de venda. As observações serão validadas e deduplicadas. Sem conexão, ficarão em fila offline, com revalidação da autorização antes de qualquer envio.
- Na primeira abertura do aplicativo, apresentar uma escolha explícita, opcional e específica para a contribuição automática de preços, com a opção de aceitar desmarcada. Explicar quais dados serão enviados, para qual finalidade e quem os receberá. Registrar a escolha, a data e a versão do aviso. Uma autorização ativa dispensará novo aceite por foto. Quem recusar poderá comparar localmente.
- Em **Configurações > Privacidade**, a revogação deverá ser fácil e interromper os envios futuros e pendentes. Qualquer mudança de finalidade exigirá nova escolha antes do novo uso.
- A escolha sobre contribuição de preços será separada das permissões de câmera e localização e das autorizações para envio de imagens ou diagnóstico de OCR. A captura, o recorte e o descarte de imagens seguirão a seção 18.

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

**Evidência de preço na coleta colaborativa.** Ampliação planejada na Fase 3, com implementação pendente de autorização.

- Em listas novas ou existentes, capturas avulsas e no comparador, usar OCR local e contribuir por padrão apenas com os dados estruturados mínimos de cada preço válido, com a autorização opcional descrita na Fase 3.
- Enviar imagens apenas como evidência excepcional, mediante autorização específica e revogável, separada da contribuição de preços e do diagnóstico da seção 20. Usar recorte comprimido, envio por Wi-Fi como padrão e avaliar um limite de dados.
- A revogação deverá interromper envios de imagens futuros e pendentes. Descartar com segurança as cópias locais dos envios revogados e as imagens temporárias conforme as regras de confirmação de recebimento e descarte desta seção.

### 19. Evolução do OCR e inteligência artificial

- **Etapa 04A — implementada localmente.** A captura mantém as posições reconhecidas pelo ML Kit para associar títulos e valores. O cadastro apresenta as condições de varejo, atacado e cartão, e encaminha leituras ambíguas para revisão. A validação local cobre geometrias sintéticas, transcrições de nove etiquetas e o fluxo de escolha no cadastro. A validação com as fotos originais em Android permanece pendente.
- **Etapa 04B.1 — ajuste de captura.** Separar o cabeçalho cortado da descrição principal, validar condições de atacado e preservar a modalidade de cartão.
- **Etapa 04B.2 — implementada e validada em testes automatizados locais.** A sugestão de nome usa títulos vizinhos, a condição mínima é associada à região do atacado e um indício espacial pode acionar uma releitura local do recorte. Condições incertas seguem para confirmação no cadastro. Validação com fotos reais em Android pendente.
- **Etapa 04B.3A — implementada localmente.** Faixa superior de publicidade simulada no modo gratuito, com altura de 50 dp reservada fora da navegação. O modo premium é configurável em código e libera todo o espaço da faixa. A validação da prévia real em Android está pendente.
- **Etapa 04B.3B — implementada localmente.** Cadastro após a captura com seleção explícita entre venda por unidade e por kg, opções de preço compactas e rodapé fixo para quantidade, subtotal e salvamento.
- **Etapa 04B.3B.1 — implementada localmente.** Maior destaque para preços e subtotal, condições em linha própria, nome com edição em até duas linhas visíveis e botão Salvar fixo com contraste reforçado.
- **Etapa 04B.3C — implementada localmente.** Cartão compacto compartilhado entre produtos e detalhes da lista, com nome em largura total, peso por pacote quando aplicável, ações e subtotal no rodapé do cartão. Conferência da densidade no Android pendente.
- **Etapa 04C — implementada na cópia de desenvolvimento.** Lê EAN e UPC no recorte já utilizado pelo OCR e mostra um código único no cadastro. Sem código legível, diante de códigos distintos ou de falha no leitor, o OCR segue o fluxo normal. A validação com câmera no Android permanece pendente.
- **Etapa 04D — implementada na cópia de desenvolvimento.** Valida formato e dígito verificador, sinaliza códigos de circulação restrita e permite vincular a descrição do produto com sua embalagem ao catálogo local mediante confirmação. Divergências são exibidas no cadastro. A validação no Android continua adiada.
- **Etapa 04E — estudo documental concluído.** O [estudo de consulta por GTIN](ESTUDO_CATALOGO_GTIN.md) cobre a GS1 Brasil, Open Food Facts e a consulta fiscal. O catálogo local permanece como base. Piloto e integração dependem de decisão posterior, com preço, cobertura e termos de uso a confirmar.
- **Etapa 05 — comparador local integrado na cópia de desenvolvimento.** Capturas sequenciais alimentam uma sessão temporária. A tela permite conferir dados, remover opções, recalcular e enviar uma escolha ao cadastro pelo preço de venda. A conferência de câmera e recorte no Android e a contribuição de preços em nuvem seguem pendentes.
- Os cenários atualmente funcionais deverão ser preservados.
- Deverá ser avaliado o uso de posição, tamanho e contexto dos textos reconhecidos na etiqueta.
- Preços principais deverão ser distinguidos de informações complementares em letras menores.
- O reconhecimento estratégico deverá considerar preços promocionais, atacadistas, varejistas e condições especiais.
- Poderá ser estudada uma arquitetura híbrida com reconhecimento local e inteligência artificial complementar para casos complexos.
- Nenhum fornecedor de IA, serviço em nuvem ou dependência será definido sem estudo e aprovação.
- Testes com imagens reais e simulações deverão anteceder alterações nas regras existentes.
- Validar venda a granel, preço integral de embalagem e preço equivalente em rodapé com casos simulados.




### 20. Diagnóstico colaborativo e melhoria contínua

- **Etapa 04B.5A — implementação local.** Registro voluntário no cadastro após a captura, inclusive se a leitura vier incompleta. O relato privado reúne texto, posições, leitura interpretada, releitura quando houver e campos conferidos. O recorte depende de escolha explícita. Exportação manual em ZIP pelo seletor Android e vínculo opcional revogável com pasta compatível, que recebe um ZIP novo por relato. A conferência com provedores de documentos no aparelho fica pendente.
- **Etapa 04B.5B — implementação local.** Envio voluntário à equipe por HTTPS, com fila privada persistente e ID estável para retentativas. Um relato anterior, com ou sem recorte, só entra na fila após confirmação. A exportação por ZIP e o vínculo de pasta da etapa 04B.5A continuam disponíveis.

- Poderão ser disponibilizados futuramente mecanismos de identificação e comunicação de falhas nas versões gratuita e premium.
- Mediante autorização, poderão ser coletados imagem recortada, texto bruto do OCR, interpretação original, correção confirmada e informações técnicas necessárias.
- Caso a imagem original seja necessária para investigar falhas de recorte, será solicitada autorização específica.
- Evitar-se-á armazenamento permanente das imagens no celular.
- Erros poderão ser analisados centralmente.
- Casos reais confirmados poderão ser convertidos em testes automatizados de regressão.
- Correções individuais não alterarão automaticamente as regras de todos os usuários sem validação.

**Canal de sugestões e diagnóstico por tentativa.** O relato local de OCR faz parte da etapa 04B.5A. O canal geral, a transferência a um serviço de triagem e os recursos abaixo além do relato local permanecem planejados.

**Validação de campo.** Consolidar originais e complementos no ambiente privado. Registrar aqui apenas o comportamento técnico a validar.

- Oferecer um canal para sugestões e problemas, com anexo opcional. Na conferência de qualquer captura, desde a primeira tentativa, disponibilizar **Informar erro de leitura** em um toque, inclusive quando o OCR não encontrar texto ou preço. Destacar o botão após tentativas frustradas. Repetir a captura nunca disparará envio automático.
- Exibir confirmação discreta do registro, sem formulário obrigatório. Enviar em segundo plano ou colocar em fila quando estiver offline, permitindo que a pessoa continue comprando.
- Com autorização específica para diagnóstico, registrar por tentativa o identificador, o texto bruto do OCR, a interpretação original, preços alternativos, peso ou unidade, a versão do aplicativo, dados técnicos mínimos e a sequência de tentativas. O recorte será opcional segundo a seção 18. Associar a correção posterior ao identificador da tentativa correspondente.
- Preservar o recorte de cada tentativa sem sobrescrevê-lo. Avaliar a retenção temporária de até três tentativas recentes e definir o descarte seguro. Usar a imagem original apenas com autorização específica.
- Manter os relatos em base separada da coleta de preços da Fase 3. Prever painel de triagem por recorrência e impacto, com estados **Recebida**, **Em análise**, **Em correção**, **Em testes** e **Resolvida**. Estudar o uso futuro de IA para agrupar relatos e sugerir testes de regressão, com revisão humana.

### 21. Comparação geográfica complementar

**Proposta futura — conferir a filial da lista antes de contribuir com preços**

- Ao entrar no aplicativo com uma lista ativa e ao abrir a captura em qualquer lista, verificar se o `estabelecimentoId` identifica a filial correta, vinculada a um Google Place ID e às coordenadas do estabelecimento.
- Usar a posição e a precisão fornecidas pelo GPS, considerando a atualidade da leitura, a proximidade da filial e as lojas vizinhas. Em caso de ambiguidade ou divergência, pedir confirmação sem trocar a filial automaticamente.
- Permitir o uso local também quando faltarem GPS, sinal ou permissão. Sinalizar a confiabilidade da associação entre preço e filial antes de uma eventual contribuição na nuvem.
- Limitar a consulta aos momentos previstos, sem rastreamento contínuo, e evitar guardar coordenadas pessoais. A implementação e a definição das permissões ficam para uma etapa futura.

- Poderão ser realizadas pesquisas em qualquer cidade onde existam informações disponíveis.
- Localização e identificação do estabelecimento poderão associar contribuições.
- Data, atualidade e confiabilidade deverão ser exibidas junto às informações.
- Geolocalização ou identificação do estabelecimento não serão consideradas comprovação isolada do preço.
- Como exemplo futuro, um usuário viajando poderá comparar os três postos de combustível mais próximos em uma cidade desconhecida.
- Combustíveis poderão ser identificados sem depender de código de barras.
- Preço por litro, tipo de combustível, condições de pagamento e distância deverão ser considerados.
- Painéis de preços e outras fontes poderão ser avaliados conforme o segmento.

### 22. Modelo comercial, publicidade e permissões

- A versão gratuita tem uma faixa de publicidade simulada em área reservada, conforme a etapa 04B.3A. Publicidade real, integração com SDK, controle de acesso e compras permanecem como propostas futuras, pendentes de aprovação.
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
