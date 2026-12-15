# SmartCompre — Critérios de validação do OCR

## Identificação do produto

- Ignorar linhas isoladas de identificação da loja e data de emissão. Se faltar o nome, solicitar revisão.
- Separar descrições vizinhas. Um título cortado no topo só pode ser descartado quando houver evidência da repetição seguinte.
- Preservar códigos de modelo e não adivinhar uma medida quando um caractere puder representar uma letra ou um algarismo.

## Preços e quantidades

- Preservar valores explícitos de peso, preço por quilo e total da balança. Uma medida ambígua no nome não determina o tipo de venda.
- Não multiplicar o preço de um pacote pelo peso impresso. Separar preço equivalente e preço de venda.
- Manter as modalidades de atacado, cartão e varejo separadas mesmo quando têm valores iguais. Solicitar confirmação se faltar a quantidade mínima.
- Se o símbolo monetário estiver corrompido, não inferir a moeda. Conservar o valor legível para conferência.

## Validação e privacidade

Os testes usam entradas simuladas com texto e posições. Verificar também medidas legíveis, títulos incompletos, preços ambíguos e a necessidade de revisão. Testes de interpretação não substituem a validação com câmera.

Agrupar cada complemento pelo campo relatoOriginalId e contar cada captura original uma única vez. Conservar evidências de campo apenas no ambiente privado.