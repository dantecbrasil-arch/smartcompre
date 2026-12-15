# SmartCompre — Conhecimento OCR

## 15/12/2026 — Melancia

Um relato e seu complemento representam uma captura. O texto trazia a loja e a data de emissão, sem o nome. A correção humana identifica a fruta. Não deduzir o produto pelo preço. O cabeçalho “Preco por. lun” antecede duas linhas de venda. Testar com texto e com coordenadas. Manter atacado e varejo de R$ 16,90 separados, pedir revisão e preservar o nome quando impresso.

Registro interno. Evidências originais permanecem no Drive privado. Não incluir imagens nem identificadores de dispositivos no Git.

## Casos históricos (roadmap, seção 19)
- Pepino comum: preço visual R$ 4,98 e indicação kg; confirmar base de venda.
- Carvão Caximba 8 kg: R$ 49,99 pelo pacote, equivalente aproximado R$ 6,25/kg; não multiplicar o preço do pacote pelo peso.
- Biscoito Panco: preço principal R$ 8,99; informação complementar em fonte pequena confundiu a leitura. Separar preço de venda e equivalente.

## Triagem de 15/12/2026
Dois ZIPs recebidos às 11h15 e 11h16 (Brasília), examinados pelo relato.json, correspondem a um único caso: o segundo contém relatoOriginalId igual ao ID do primeiro. Versão 1.0.6+15.
- Texto reconhecido: TOTANL, /$/2, 6.32.
- Resultado original: nome TOTANL, total 6,32, moeda USD, sem peso, sem revisão exigida.
- Complemento de cadastro salvo: nome corrigido para pimenta dedo de moça, quantidade 1, total e moeda mantidos, vendaPorKg false.
- O primeiro ZIP contém recorte; o complemento não. O recorte foi conferido visualmente e mostra as pimentas e o total 6,32. A indicação de moeda parece R$. Peso e preço por kg precisam de evidência mais legível.
- Estado: em análise. Investigar nome inválido, inferência de moeda e ausência de revisão diante de texto insuficiente. Não assumir que a moeda ou a base de venda corrigidas sejam conhecidas.

## Critérios de regressão propostos
- Preservar leitura correta de unidade, peso, varejo, atacado e cartão.
- Separar preço equivalente de preço efetivo de venda.
- Tratar texto insuficiente ou ambíguo como candidato à revisão, sem inventar nome, moeda ou peso.
- Agrupar complementos pelo relatoOriginalId; contabilizar tentativas originais separadamente.
- Confirmar imagem, interpretação esperada e versão do código antes de criar testes definitivos. A integração 1.0.6+15 passou em 129 testes Flutter. Uma execução isolada com o texto bruto do relato reproduziu nome TOTANL, moeda USD, total 6,32 e ausência de revisão. Na cópia corrigida, o parser preserva 6,32, deixa nome e moeda indefinidos para a leitura do relato e sinaliza revisão. O teste cobre o texto bruto e as posições registradas. A suíte completa passou com 132 testes. A captura ao vivo no Android segue pendente.
