# Etapa 04E — Consulta de produtos por GTIN

## 15/12/2026 — Base inicial de Mercado

A base em `lib/data/catalogo/base_mercado.dart` contém regras de classificação e uma amostra de embalagens com identificadores públicos. A descrição é editorial. A chave interna tem 14 posições, com preenchimento à esquerda. A validação do dígito não confirma a identidade. Conferir cada nova variante com a embalagem e registrar a fonte. Não cadastrar códigos internos de lojas, preços ou relatos pessoais. Os estudos de provedor abaixo são independentes desta base.

A organização dos setores foi adaptada do [Carrefour](https://mercado.carrefour.com.br/categoria/mercearia/alimentos-basicos), do [Pão de Açúcar](https://www.paodeacucar.com/produto/34715/pimenta-dedo-de-moca-vermelha-qualita-150g) e do [Mundial](https://www.supermercadosmundial.com.br/departamentos/categoria/higiene-e-beleza?page=1). A sugestão prioriza a primeira expressão reconhecida e, na mesma posição, a mais específica. Setores variam por rede. Os termos são referências de classificação, não uma lista de marcas ou uma garantia de acerto.

### Fontes das embalagens

- [Arroz](https://www.sedes.df.gov.br/wp-conteudo/uploads/2020/08/documento-41954784-processo-22.pdf#page=15)
- [Feijão](https://promocaoboa.com.br/arquivos/produtos-participantes-1.pdf#page=34)
- [Açúcar](https://nobrehortifruti.com.br/produto/acucar-refinado-uniao-1kg)
- [Sabonete](https://www.multicanalatacado.com.br/sabonete-dove-original-90g-431004)
- [Garrafa de 2 L](https://iomat.mt.gov.br/portal/edicoes/download/17343#page=24)
- [Lata de 350 ml](https://www.sefaz.go.gov.br/legislacao/arquivos/Superintendencia/SIF/IN/IN_012_2025.PDF#page=27)
- [Lata sem açúcar](https://iomat.mt.gov.br/portal/edicoes/download/17964#page=22)
- [Demais embalagens de refrigerante](https://appasp.economia.go.gov.br/Legislacao/arquivos/Superintendencia/SIF/IN/IN_012_2025.PDF#page=27)

A descrição pessoal prevalece. Um código de outra embalagem não deve substituir automaticamente o texto existente. Não há consulta a serviço externo durante o cadastro.

15/12/2026 · Estudo para o SmartCompre

## Decisão proposta

Manter o catálogo local confirmado pelo usuário como referência do cadastro. Se houver interesse em integrar um provedor, avaliar primeiro a API contratual da GS1 Brasil em um piloto de cobertura e custo. O comparador pode avançar com a identidade e o conteúdo da embalagem informados ou confirmados localmente, enquanto as condições de uma fonte externa são avaliadas.

## Fontes avaliadas

| Fonte | O que entrega | Acesso e uso no SmartCompre |
|---|---|---|
| Verified by GS1, consulta pública | Titular do GTIN e, quando disponível, descrição, marca, conteúdo líquido, unidade e país de venda. Um retorno só com dados do titular é insuficiente para identificar a embalagem. | Até 30 consultas em 24 horas. Termos da consulta pública reservam os resultados para uso interno. Aplicável à conferência pontual, com os limites do serviço. [Campos disponíveis](https://support.gs1.org/support/solutions/articles/43000734119-what-information-is-available-in-verified-by-gs1-) · [Limite](https://support.gs1.org/support/solutions/articles/43000734075/) · [Termos](https://asset.gs1.org/services/verified-by-gs1) |
| GS1 Brasil, API Provider | Consulta contratual por GTIN e outras chaves. Disponibilidade de campos e exemplos de retorno precisam ser confirmados para o plano. | Exige plano e liberação prévia. O portal indica reinício diário da franquia à meia-noite UTC. Preço, franquia por plano, autorização para exibir dados no app e direitos de armazenamento ainda precisam de confirmação comercial. [Portal oficial](https://portalapi.gs1br.org/pageApiProvider) |
| Open Food Facts | Base comunitária de alimentos embalados consultável por código. A descrição e o conteúdo dependem do cadastro. Cobertura útil para as etiquetas brasileiras do SmartCompre ainda precisa ser medida. | A API exige identificação do aplicativo no User-Agent. A documentação consultada informa 15 consultas de produto por minuto por IP. A base tem licença ODbL com atribuição e compartilhamento pela mesma licença nas condições aplicáveis. Antes de qualquer piloto, verificar permissões de uso e implicações da combinação com outras bases. [API e limites](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/) · [Condições da API](https://support.openfoodfacts.org/help/en-gb/12-api-data-reuse/94-are-there-conditions-to-use-the-api) |
| CCG da NF-e e NFC-e | Consulta reduzida do Cadastro Centralizado de GTIN, para o contexto fiscal. | O web service usa autenticação mútua com certificado de contribuinte emissor de NF-e ou NFC-e. Para o fluxo de compras do consumidor, a API contratual da GS1 é a opção a avaliar. [Nota Técnica 2022.001, seção 04](https://www.nfe.fazenda.gov.br/portal/exibirArquivo.aspx?AspxAutoDetectCookieSupport=1&conteudo=WpIPyTpmMsM%3D#page=7) |

## Comportamento proposto

1. Capturar o código e aplicar as regras locais da 04D. Somente um GTIN estruturalmente válido e fora das faixas restritas é candidato à consulta externa.
2. Mostrar imediatamente a etiqueta e o que estiver no catálogo local. Permitir ao usuário consultar a descrição externa quando precisar. Em um piloto contratado, enviar somente o GTIN por meio de um serviço do SmartCompre. Credenciais ficam no servidor. Foto, texto OCR, preço, lista e localização ficam fora dessa consulta.
3. Mostrar a fonte e a descrição devolvida. Tratar marca, variante, quantidade líquida, unidade e quantidade de unidades na embalagem como campos distintos. Quando a quantidade ou a unidade faltarem, pedir conferência. O preço continua vindo da etiqueta ou da edição do usuário.
4. Se o tamanho, a variante ou o produto divergirem, manter a leitura atual e a confirmação local, mostrar a diferença e pedir revisão. Registrar cada origem de dados separadamente no piloto e só armazenar as respostas externas se a licença ou o contrato permitir.
5. Sem internet, com código fora de escopo, sem correspondência, com limite atingido ou com erro do serviço, manter a compra e o vínculo local disponíveis. O status do provedor deve permitir distinguir falta de cadastro de falha de conexão.

## Piloto proposto

Usar inicialmente 30 GTINs legíveis de compras no Brasil, de embalagens pequenas e grandes, pacotes múltiplos, marcas próprias e importados. Os grupos abaixo definem o resultado esperado para os casos simulados. A amostra real deve ser medida apenas com acesso autorizado ao provedor escolhido.

| Cenário | Resultado esperado |
|---|---|
| Mesmo produto em 250 g e 500 g, com códigos diferentes | Dois registros comerciais. O comparador pode calcular preço por kg depois da confirmação dos conteúdos. |
| Caixa com 12 unidades e embalagem unitária | Usar conteúdo total ou quantidade de unidades conforme a base comparada. Se o número de unidades faltar, pedir confirmação. |
| Mesmo GTIN em EAN e UPC equivalentes | Uma chave normalizada para a consulta e para o vínculo local. |
| Provedor reconhece o titular, sem descrição de produto | Mostrar que a identificação do produto e da embalagem continua pendente. |
| Retorno externo com descrição diferente do catálogo local | Mostrar a diferença e manter o vínculo confirmado. |
| Etiqueta de balança com código interno, internet indisponível ou GTIN desconhecido | Continuar com OCR e preenchimento manual. Códigos internos ficam fora das requisições externas. |

Medir taxa de correspondência exata de produto e embalagem, taxa de conteúdo utilizável para comparação, descrições incompletas, divergências, tempo de resposta e custo por identificação útil. Separar o custo por consulta do custo por resultado aproveitável. Antes de contratar, confirmar por escrito franquia, preço, excedente, ambiente de teste, cobertura para produtos vendidos no Brasil, exibição a usuários, retenção e uso de cache.

## Situação

Pesquisa documental concluída em 15/12/2026. Cobertura real da amostra, preço e condições contratuais da API Brasil ainda estão abertos. Nenhum provedor foi integrado. O aplicativo, as dependências, a versão e o APK ficaram fora do escopo desta etapa.
