# SmartCompre — Manual do Usuário

## Conferir medidas na foto

Se a leitura mostrar uma letra no lugar de um possível zero, como em “4O0G” ou “40Cg”, confira a embalagem. O aplicativo mantém o texto reconhecido e pede revisão. Verifique também o peso, o preço por quilo e o total impressos na etiqueta da balança.

## Conferir o nome na etiqueta

Se o nome não aparecer na foto, confira o produto e preencha o nome antes de salvar. Linhas separadas com a data de emissão ou o número da loja são ignoradas. Quando atacado e varejo têm o mesmo preço, confira a modalidade e a quantidade mínima.

## Sobre o SmartCompre

O SmartCompre ajuda a organizar compras por estabelecimento. É possível manter estabelecimentos e categorias, criar listas, cadastrar produtos manualmente ou ler informações de etiquetas com a câmera e consultar o histórico de listas.

O aplicativo é desenvolvido com Flutter e Dart para Android. Os dados são armazenados localmente no dispositivo usando SharedPreferences. O projeto não oferece conta de usuário nem sincronização em nuvem.

Na revisão deste manual, o ambiente disponível utilizou Flutter 3.44.8 e Dart 3.12.2. A versão declarada do aplicativo em pubspec.yaml é 1.0.5+14.

### Estado deste manual

Este arquivo é a fonte única do conteúdo do manual. O aplicativo carrega e apresenta este mesmo Markdown, sem manter uma segunda cópia do texto.

Os passos abaixo descrevem funcionalidades confirmadas no código. A organização de Minhas Listas por período e tipo está implementada e foi validada manualmente no celular.

## Como começar

1. Na tela inicial, toque em Estabelecimento e escolha um estabelecimento existente. Se ainda não houver um, use a opção de adicionar para cadastrá-lo.
2. Informe um Nome da Lista.
3. Toque em Criar Lista.
4. Na tela da lista, adicione produtos digitando os dados ou use a câmera para capturar uma etiqueta.

O estabelecimento e o nome da lista são necessários para habilitar a criação.

## Funcionalidades disponíveis

### Faixa de publicidade simulada

Na versão gratuita, a faixa **Publicidade simulada** aparece abaixo da barra de status e acima do cabeçalho durante a navegação, inclusive na câmera e no manual. É uma demonstração local sem links, anúncios reais ou conexão de rede.

### Estabelecimentos

O cadastro de estabelecimentos pode ser aberto pelo campo Estabelecimento na tela inicial.

1. Toque no campo Estabelecimento.
2. Use **Buscar nos cadastrados** para filtrar por nome, endereço, cidade ou tipo. A lista aparece em ordem alfabética.
3. Toque em um estabelecimento para selecioná-lo.
4. Para cadastrar um novo, use o botão de adicionar e informe nome, cidade, endereço e tipo.
5. Use os ícones ao lado do nome para editar ou excluir.

#### Pesquisar uma filial na internet

1. Toque em **+**, digite o nome e, se souber, a cidade. Toque em **Pesquisar na internet**. O SmartCompre envia a pesquisa ao Google Maps, que pode abrir no aplicativo ou no navegador. Você também pode preencher o formulário manualmente, sem internet.
2. Confira a filial no mapa. No Android, use **Compartilhar** e escolha **SmartCompre**. Outra opção é voltar ao cadastro, tocar em **Colar dados ou link**, colar o texto e tocar em **Visualizar**.
3. Confira as sugestões. O formato mais simples é uma linha com o nome, outra com rua, número e bairro e a última com cidade e UF, por exemplo, Cidade Exemplo - SP. Um link curto pode vir sem nenhum desses dados.
4. Toque em **Usar dados** ou **Descartar**. Só os campos recebidos são preenchidos. Complete o que faltar, confira o tipo e toque em **Salvar**. Se a filial já tiver o mesmo link ou a mesma combinação de nome, endereço e cidade, confira o cadastro existente.
5. Se guardou um link, use **Ver no mapa** para reabrir a localização. Para desvincular o endereço da internet, edite o estabelecimento, toque em **Remover link** e salve.

O tipo escolhido determina as categorias padrão e personalizadas disponíveis para os produtos daquela lista.

### Tipos de estabelecimento

1. Na tela inicial, toque em Categorias.
2. Na tela Categorias, use o botão de gerenciamento de tipos no canto superior direito.
3. Tipos originais do aplicativo aparecem protegidos. Tipos personalizados podem ser adicionados, renomeados ou excluídos.

Ao renomear um tipo personalizado, o novo nome é aplicado às listas, estabelecimentos e produtos do catálogo vinculados; os demais dados desses registros e as categorias do tipo são preservados.

Não é possível excluir um tipo personalizado que tenha listas vinculadas. A mensagem informa a quantidade de listas. Se não houver listas vinculadas, a exclusão exige confirmação; estabelecimentos e produtos do catálogo associados passam para Outros. As categorias internas não são removidas e voltam a aparecer caso um tipo com o mesmo nome seja cadastrado novamente.

### Criar e preencher uma lista

1. Selecione um estabelecimento na tela inicial.
2. Digite o nome da lista e toque em Criar Lista.
3. Na tela da lista, escolha adicionar produto manualmente ou iniciar a captura pela câmera.
4. Confira os dados do produto antes de confirmar.

As alterações de produtos e o total da lista são salvos no dispositivo.

### Cadastro manual de produtos

1. Abra uma lista e escolha a opção para adicionar produto.
2. Informe o nome e a quantidade. Para venda por kg, digite o peso de uma embalagem e o preço por kg. A quantidade representa embalagens de mesmo peso. Para venda por unidade, deixe o peso em branco ou em zero e informe o preço de venda de uma unidade.
3. Selecione uma categoria disponível para o tipo do estabelecimento.
4. Confirme a inclusão.

Para alterar ou remover um produto, use as ações de edição ou exclusão exibidas junto ao item.

Nas telas de produtos e de detalhes da lista, cada cartão mostra o nome, a categoria, a quantidade e o preço. Produtos vendidos por kg também exibem o peso de cada pacote. O número do item e as ações ficam na parte inferior, junto ao subtotal.

Toque em **Pesquisar**, digite parte do nome do produto e toque em **Concluir**. Use as ações ao lado do resultado desejado para editá-lo ou excluí-lo. O total continua incluindo todos os produtos da lista, inclusive os que a pesquisa ocultou. Toque em **Voltar** junto à pesquisa para exibir todos os produtos novamente.

### Comparar produtos pela etiqueta

1. Abra a lista, toque em **Comparar** e fotografe a primeira etiqueta. Use **Adicionar foto** para incluir a segunda e, se quiser, a terceira.
2. Confira as medidas e as condições de venda. Use **Conferir** quando faltar uma informação ou o produto for diferente. Para rolos com comprimentos diferentes, confirme o tipo de folha e a largura.
3. Toque em **Comparar**. O verde mostra o menor preço equivalente, o vermelho indica o maior e o amarelo identifica uma opção intermediária. Preços equivalentes iguais ficam na mesma faixa. Se todos empatarem, o app informa o empate.
4. Toque em **Escolher** para adicionar a opção diretamente ao carrinho pelo preço de venda. O app usa a categoria salva. Em Mercado, se não houver uma categoria salva, procura o setor pelo nome. Se não reconhecer, usa Outros. Se a leitura precisar de revisão, confira os dados e toque novamente em **Escolher**.

#### Como ler o resultado

- **Líquidos e alimentos.** Compare pelo preço por litro ou por quilo. Uma caixa com 2 × 500 ml contém 1 L.
- **Sabonetes.** Compare o preço de cada barra quando a gramatura for igual. Uma embalagem com 4 × 90 g por R$ 12,00 custa R$ 3,00 por barra. Confira quantidades incertas e gramaturas diferentes antes de decidir. Sabonete líquido com volume indicado usa o preço por litro.
- **Papel.** Confira a metragem em negrito. Por exemplo, **36 rolos × 20 m = 720 m no total**. Para comprimentos diferentes o resultado usa o preço por 100 m.
- **Economia.** O app usa como referência a opção comparável com maior preço equivalente. Para mudar, toque em **Usar como referência**. Por exemplo, 5 L por R$ 30,00 custam R$ 10,00 a menos que cinco embalagens de 1 L a R$ 8,00 cada. A economia é de 25%. Quando as embalagens inteiras deixam sobra, a economia é proporcional. Confira o valor a pagar e o excedente.


### Captura de etiquetas pela câmera

1. Na tela da lista, abra a captura pela câmera.
2. Posicione a etiqueta na área indicada e capture a imagem.
3. Confira o texto e os dados de produto e preço reconhecidos.
4. No cadastro, escolha a opção de preço aplicável ou corrija o valor manualmente. O aplicativo apresenta separadamente varejo, atacado e preço com cartão Passaí Cred, mesmo quando os valores coincidem.
5. Revise e confirme os dados antes de salvar o produto.

#### Sugestões automáticas para Mercado

A lista de produtos e setores vem com o aplicativo e funciona sem internet. Quando você fotografa uma etiqueta de Mercado, o cadastro usa primeiro a categoria que você já salvou para aquele nome. Se não encontrar, tenta reconhecer o setor. Por exemplo, arroz e feijão entram em Mercearia, pimenta fresca em Hortifruti, molho de pimenta em Mercearia e sabonete em Higiene. Um nome desconhecido fica em Outros. Você pode mudar a categoria antes de salvar. Se escolher uma categoria, a edição do nome nessa tela preserva sua escolha.

Se a embalagem tiver um código reconhecido na base e o nome estiver vazio, o cadastro pode preencher o nome. Se houver texto diferente, compare os dados antes de tocar em **Conferir embalagem e usar este nome**. O aplicativo preserva vínculos pessoais já confirmados. A base não contém preços. Confira sempre o valor e a quantidade na etiqueta.

Quando o código passa na verificação e ainda não está no catálogo local, inclua a embalagem na descrição do produto, marque **Confirmo este código, produto e embalagem** e toque em **Salvar** para guardar o vínculo no aparelho. Ao ler esse código novamente, o aplicativo mostra a descrição confirmada para comparação. Se a descrição divergir, confira a etiqueta e ajuste o cadastro. O vínculo anterior é preservado. Códigos inválidos ou de circulação restrita continuam disponíveis para conferência visual.

Se houver um único código EAN ou UPC legível no recorte da etiqueta, o cadastro mostra **Código de barras lido**. Posicione o código dentro da área indicada junto com a etiqueta. Se o código estiver ilegível, fora da área ou houver códigos diferentes no quadro, continue conferindo o produto e o preço pelo OCR.

Toque uma vez em **Relatar erro de leitura** para enviar à equipe SmartCompre uma imagem da área da etiqueta, quando disponível, junto com os textos e suas posições, o resultado da leitura, a releitura e os campos conferidos. Confira antes de tocar se a área da etiqueta contém algo que você prefere não compartilhar. Sem imagem, seguem apenas os dados. Não é preciso fazer login, escolher pasta ou incluir o produto na compra.

Se você tocar em **Salvar** nesse mesmo cadastro após relatar o erro, a equipe também receberá os campos finais do produto vinculados à leitura original, sem repetir a imagem. Sair sem salvar encerra o relato sem esse complemento. Outras compras não são vinculadas.

O relato é salvo primeiro no aparelho. **Envio pendente** indica que o recebimento ainda não foi confirmado. O aplicativo tenta novamente ao detectar conexão ou ao ser reaberto. **Enviado** confirma que a equipe recebeu o relato. Para evitar duplicidade, o botão fica desativado para essa captura. Em versões sem envio à equipe, o toque salva o relato localmente com a imagem disponível. A versão aparece no topo da tela inicial.

Na tela inicial, **Enviar relatos anteriores** pede confirmação antes de colocar na fila os relatos já salvos, inclusive os recortes anexados na época. Relatos que excedem o limite de envio continuam no aparelho e podem ser exportados em ZIP.

Na tela inicial, toque em **Exportar relatos ZIP** e selecione uma pasta pelo seletor do Android. Se o Google Drive estiver disponível no seletor, você pode escolher a pasta **SmartCompre – Erros OCR** lá. Cancelar a exportação preserva os relatos no aparelho.

Em **Pasta automática dos relatos**, você pode autorizar uma pasta compatível para receber um ZIP novo a cada relato. Os relatos permanecem no aparelho e os ZIPs já existentes são preservados. Use a exportação manual se o provedor não oferecer acesso à pasta ou se a cópia falhar. Você pode desligar a exportação automática na tela inicial.

O rodapé mantém os botões de quantidade, o subtotal e **Salvar** acessíveis enquanto você percorre os campos do cadastro.

No cadastro, os preços e o subtotal aparecem em destaque. As condições de atacado e cartão ficam em uma linha separada, e o nome pode ser editado em um campo de até duas linhas visíveis.

O reconhecimento pode falhar se a etiqueta estiver desfocada, parcialmente coberta ou fora da área de captura. Confira sempre nome, categoria, peso, quantidade e preço; corrija os dados antes de confirmar quando necessário.

O preço de atacado fica disponível quando a quantidade atinge o mínimo indicado na etiqueta. O aplicativo sugere a opção para você escolher. Se a quantidade cair abaixo do mínimo, escolha outro preço ou informe o valor correto. Se o enquadramento ou a leitura deixar o preço incerto, confira a etiqueta e preencha os dados antes de salvar. Valores equivalentes por kg, litro ou 100 g, caixa fechada e totais de conjuntos impressos na etiqueta ficam fora das opções de venda.

O mínimo de atacado pode ser lido quando a condição, o número e a palavra “unidades” estão em linhas separadas na região do atacado. Quando há indícios nessa região, o aplicativo pode reler uma vez um recorte ampliado da mesma foto, no dispositivo. Um número isolado na etiqueta mantém o atacado bloqueado.

Se a foto mostrar duas etiquetas, confira se o nome e o preço pertencem ao mesmo produto. O aplicativo pode separar títulos repetidos e sugerir CARVÃO quando ler CARVA0 antes da marca e da medida. Confira a sugestão antes de salvar. Se o preço estiver em branco, digite o valor ou fotografe uma única etiqueta.

Se o nome aparecer duas vezes e a primeira linha estiver cortada no topo, o aplicativo pode sugerir a segunda linha para conferência. Confira a gramatura e as condições da oferta antes de salvar. Se houver letras no lugar dos números, corrija o campo ou fotografe novamente com uma margem acima do nome.

Se aparecer **Mínimo não identificado**, toque em **Conferir mínimo de atacado** e confira a etiqueta. Confirme ou corrija a quantidade sugerida quando houver uma, ou digite o mínimo que consta na etiqueta. Enquanto o mínimo estiver pendente ou a quantidade da compra ficar abaixo dele, o preço de atacado fica indisponível. Se não puder conferir a condição, escolha outro preço aplicável ou informe o valor correto manualmente.

O nome sugerido pode omitir uma linha repetida do OCR quando os títulos vizinhos quase coincidem. Confira o nome, a marca, a variante, a embalagem e a categoria antes de salvar.

Se a leitura trouxer um fragmento de moeda corrompido, o aplicativo pode manter o valor encontrado e pedir revisão. Confira o produto, a moeda na etiqueta e se a venda é por peso ou por unidade antes de salvar.

Para venda por kg, se a diferença entre o total original lido e o valor calculado de uma embalagem passar de R$ 1,00, aparece um alerta. Ele mostra os dois valores, o peso por embalagem e o preço por kg, mesmo se você limpar o campo **Total**. Toque em **Corrigir** para voltar à edição ou em **Usar valor calculado** para salvar este item com o valor calculado por embalagem multiplicado pela quantidade. Fechar o alerta ou voltar à edição mantém o item sem salvar.

Use **Por unidade** para lata, caixa ou pacote com preço próprio e informe o preço de venda no campo **Total**. Use **Por kg** para preencher ou corrigir o peso de uma embalagem e o preço por kg. Cada modo usa seus próprios valores. Ao alternar, os dados preenchidos no outro modo ficam disponíveis para conferência.

Para um produto a granel com preço por kg, informe o peso de uma embalagem se a etiqueta só trouxer o preço por kg.

### Categorias

1. Na tela inicial, toque em Categorias.
2. Escolha um tipo de estabelecimento, original ou personalizado.
3. Consulte as categorias padrão e personalizadas daquele tipo.
4. Use a opção de adicionar para criar uma categoria personalizada.
5. Use as ações disponíveis para editar ou excluir categorias personalizadas.

Categorias padrão são protegidas contra edição e exclusão. As categorias exibidas são ordenadas alfabeticamente sem distinguir acentos. Categorias padrão e personalizadas com nomes equivalentes após normalizar espaços e ignorar maiúsculas/minúsculas aparecem uma única vez na interface; os registros persistidos não são removidos por essa apresentação.

### Minhas Listas

Na tela inicial, toque em Minhas Listas para consultar listas salvas, abrir seus detalhes ou solicitar a exclusão de uma lista.

A tela inicia no período Mês atual. Também é possível escolher diretamente mês e ano, ou selecionar Todas para consultar o histórico completo. Em cada período, as listas são agrupadas em pastas pelo tipo de estabelecimento. Tipos sem identificação válida ficam em Outros. Ao abrir uma pasta, as listas com data válida aparecem da mais recente para a mais antiga; registros sem data aparecem ao final como Data não informada em Todas. A exclusão de uma lista exige confirmação.

## Regras automáticas do aplicativo

- **Nome da lista:** ao salvar, remove espaços no início e no fim, reduz sequências de espaços a um só, converte o texto para minúsculas e deixa maiúscula a primeira letra da frase. Acentos e caracteres especiais são preservados.
- **Nome do produto digitado manualmente:** ao salvar uma inclusão ou edição manual, reduz espaços redundantes e coloca cada palavra em formato de título, preservando acentos. O texto identificado por OCR não recebe essa transformação.
- **Categoria de produto novo incluído manualmente:** ao salvar, usa a normalização existente para deixar a primeira letra maiúscula, as demais minúsculas e preservar acentos. Categorias de produtos já salvos não são migradas automaticamente.
- **Estabelecimentos:** ao salvar, remove espaços nas extremidades e reduz espaços repetidos. Nomes, cidades e endereços têm capitalização própria; “iFood” e abreviações de endereço recebem tratamento específico, e palavras de ligação ficam minúsculas em cidades e endereços, exceto no início.
- **Categorias:** ao criar uma categoria personalizada, remove espaços nas extremidades, reduz espaços repetidos, converte o texto para minúsculas e deixa maiúscula a primeira letra da frase. As opções são separadas por tipo de estabelecimento. A lista apresentada combina categorias padrão e personalizadas, elimina duplicidades equivalentes por espaços e caixa e ordena sem diferenciar acentos. Essa operação de interface não modifica os dados persistidos.
- **Subtotal do produto:** para venda por kg, o aplicativo multiplica o peso de uma embalagem pelo preço por kg, arredonda o valor da embalagem para centavos e multiplica pela quantidade. Por exemplo, 1,5 kg a R$ 20,00/kg custa R$ 30,00 por embalagem e R$ 60,00 para duas embalagens de mesmo peso. Para venda por unidade, multiplica o preço de venda da lata, caixa ou pacote, em centavos, pela quantidade. O conteúdo líquido impresso e o preço equivalente por kg são informações da etiqueta e ficam fora desse cálculo. Abrir uma lista ou editar apenas o nome ou a categoria preserva o subtotal salvo.
- **Total da lista:** é atualizado a partir dos subtotais dos produtos.
- **Datas:** listas criadas recebem a data e hora atuais. Um registro antigo sem data válida não recebe uma data inventada; a tela de detalhes o apresenta como Data não informada.
- **Leitura de etiqueta:** o texto reconhecido é processado para identificar dados de preço e classificar a etiqueta como baseada em peso ou unidade. Para venda por kg, a conferência com a etiqueta compara os valores em centavos por embalagem quando existe um total original válido e positivo. Revise o resultado antes de salvar.

## Telas e navegação

- **Tela inicial:** seleção de estabelecimento, nome da lista, criação de lista, Minhas Listas, Categorias e Ajuda / Manual do Usuário.
- **Estabelecimentos:** aberta pelo campo Estabelecimento na tela inicial; permite pesquisa, seleção, cadastro, edição e exclusão.
- **Produtos da lista:** aberta após criar uma lista ou ao abrir uma lista salva; permite incluir, capturar, editar e excluir produtos.
- **Categorias:** acessada pela tela inicial e organizada primeiro por tipo de estabelecimento.
- **Minhas Listas:** acessada pela tela inicial; permite abrir uma lista salva e solicitar sua exclusão.
- **Ajuda / Manual do Usuário:** acessível pelo botão correspondente na tela inicial; exibe este documento.

## Dados e privacidade

As listas, o catálogo de produtos, os estabelecimentos e as categorias personalizadas são mantidos localmente no dispositivo. A desinstalação do aplicativo ou a limpeza dos dados do app pode remover esses registros, conforme o comportamento do Android e do dispositivo. O SmartCompre não disponibiliza sincronização de conta ou cópia de segurança própria na nuvem.

## Histórico de atualizações

Marcos confirmados no histórico Git do projeto. Os hashes abaixo pertencem a commits existentes; alterações locais ainda não commitadas não recebem hash neste histórico.

- **2026-11-25 — 7ebc0c9cd6750e97fc4480dc18dbe4423839083e:** ordenação alfabética e deduplicação de categorias na apresentação.
- **2026-11-22 — d25089f74ccb98ef3729c0c83aac5779c8d2ce56:** estabilização do cadastro, captura, edição e exclusão de produtos.
- **2026-10-13 — 1789c303f3c9225153b369dd3634f70dd460ff40:** gerenciamento de categorias personalizadas por tipo de estabelecimento.
- **2026-10-13 — f36be46893521b8f4be49e760d1502c9fb8c0231:** persistência de categorias por tipo.
- **2026-09-30 — a562e875baaa63f774a46ac7be996dd41ca8348e:** cadastro, consulta, edição e exclusão de estabelecimentos.
- **2026-08-26 — 6c2ab7a4c2c0c947f3a036ef2318daaeed89c239:** correção do parser de etiquetas por peso para lidar com ruído do OCR.
- **2026-08-26 — 17faa21282e0da1a45dbaf0dca59a2e3343feaaf:** conclusão do OCR V2 com validação financeira.
- **2026-08-26 — 70ef9eb2bf1da6d1b9693a32da41f56bc93256ac:** ordenação de categorias e indicação de duplicidades.
- **2026-08-26 — bc9d95361142b2463eb0853af5692619cbe8f36f:** integração de categorias no cadastro e edição de produtos.
- **2026-08-26 — c35db5f70f95c2afaf1ba6547e9d5ab42dd7b031:** edição e exclusão de categorias.
- **2026-08-23 — 9dbfb0e953865106938c5f8525b95478c1d755ae:** suporte a múltiplos preços reconhecidos em etiquetas.
- **2026-08-17 — 05267fcbeaf3832a82dea72eda54a53d12be0ffa:** estrutura de classificação e parsers do OCR V2.
- **2026-08-05 — 625666a833eec4c01e5a9397d3db0af4c924c781:** integração do OCR às listas existentes.

## Limitações conhecidas

- Registros antigos podem não conter uma data válida. Eles não são alterados para inventar datas; aparecem sem data e não entram em filtros que dependem de mês e ano.
- O reconhecimento de etiquetas não garante leitura correta em todas as condições. Revise os dados antes de confirmar.
- Há telas auxiliares no código que não estão ligadas à navegação visível da tela inicial. Este manual descreve apenas os fluxos acessíveis pelo aplicativo.
- Os dados são locais; não há sincronização em nuvem nem cópia de segurança própria do SmartCompre.
