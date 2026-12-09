# Returns to Schooling via Instrumental Variables (Python)

Guia prático e rotina computacional em Python para estimação do retorno causal da educação sobre rendimentos via Variáveis Instrumentais (IV / 2SLS), baseado na estratégia seminal de Quarter of Birth de [[04_Literatura_e_Fichamentos/Trabalho/FICHAMENTO_Retorno_Educacao_Variaveis_Instrumentais.md|Angrist & Krueger (1991)]] e Angrist & Pischke (2015, *Mostly Harmless Econometrics*, Cap. 6.3).

## Estratégia de Identificação
- **Instrumento ($Z$):** Trimestre de nascimento (*quarter of birth*, $Q_1, \dots, Q_4$). Em virtude de leis de escolaridade obrigatória e datas de corte para matrícula infantil, indivíduos nascidos nos primeiros meses do ano atingem a idade mínima de evasão legal com menor tempo de estudo acumulado.
- **Tratamento Endógeno ($D$):** Anos completos de escolaridade formal (*education*), potencialmente correlacionado com habilidade não-observada (*ability*).
- **Variável de Resultado ($Y$):** Logaritmo natural dos rendimentos do trabalho (*log earnings*).
- **Parâmetro Causal Estimado:** Efeito Médio Local de Tratamento (LATE), capturando o retorno salarial dos cumpridores (*compliers* induzidos pela regra de idade escolar, $\approx 7\text{--}8\%$ por ano adicional de estudo).

## Stack e Dependências
- `linearmodels.iv.IV2SLS`: Estimação de Mínimos Quadrados em Dois Estágios com erros-padrão robustos.
- `statsmodels.formula.api`: Benchmark via OLS tradicional.
- `pandas` e `numpy`: Manipulação de dados e geração de matrizes de covariáveis.

## Arquivos Locais
- `quarter_of_birth_iv.py`: Script executável em Python comparando o estimador OLS enviesado por habilidade com o estimador consistente 2SLS / IV.

## Conexões no Vault
- [[05_Projetos_Ativos/Aplicacoes/Retorno à Educação|Aplicação Empírica: Retorno à Educação]]
- [[02_Desenhos_de_Pesquisa/IV/Instrumental Variables|Desenho de Pesquisa: Instrumental Variables]]
- [[04_Literatura_e_Fichamentos/IV/FICHAMENTO_Imbens_Angrist_1994_Identification_Estimation_Local_Average_Treatment_Effects|Fichamento Imbens & Angrist (1994, LATE)]]
