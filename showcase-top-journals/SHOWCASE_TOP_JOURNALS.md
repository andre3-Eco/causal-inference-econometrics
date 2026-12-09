---
tags: [showcase, demonstracao, iv, did, rdd, aer-style, top-journals, replicacao]
type: laboratorio-demonstrativo
---

# 🧪 Showcase Empírico: Simulando Artigos Top Journals (AER / QJE Style)
### Galeria de Testes Práticos: Tabelas Booktabs e Figuras Minimalistas em R e Python

> Este documento reúne simulações realistas e estimações causais completas para demonstrar na prática como tabelas e figuras devem ser apresentadas em um artigo científico de fronteira, seguindo o padrão visual do *American Economic Review*.

---

## 🎯 1. Showcase de Variáveis Instrumentais (IV / 2SLS)
*Aplicação Fictícia: O Retorno Salarial da Educação (inspirado em Card 1995 e Angrist & Krueger 1991)*

### A. Tabela Canônica de Resultados (Tabela 3 do Artigo)

| Especificação | (1) OLS Simples | (2) OLS Controlado | (3) 1º Estágio | (4) Forma Reduzida | (5) 2SLS (LATE) |
|---|---|---|---|---|---|
| **Anos de Escolaridade** | 0.119*** | 0.103*** | | | |
| *(Erro-Padrão)* | (0.005) | (0.003) | | | |
| **Anos de Escolaridade (2SLS)** | | | | | **0.081\*\*\*** |
| *(Erro-Padrão)* | | | | | **(0.004)** |
| **Instrumento Z (Proximidade/Sorteio)** | | | 1.138*** | 0.092*** | |
| *(Erro-Padrão)* | | | (0.010) | (0.005) | |
| **Controles Demográficos (Idade)** | Não | Sim | Sim | Sim | Sim |
| **Efeitos Fixos de Município** | Não | Sim | Sim | Sim | Sim |
| **Primeiro Estágio F-Statistic** | -- | -- | **12,431.35** | -- | **12,431.35** |
| **Média da Variável Dependente** | 9.31 | 9.31 | 14.12 | 9.31 | 9.31 |
| **Observações (N)** | 4,000 | 4,000 | 4,000 | 4,000 | 4,000 |
| **R²** | 0.151 | 0.296 | 0.765 | 0.237 | 0.237 |

> **Leitura Econométrica:**
> - O OLS ingênuo (1) estima um retorno de 11.9% por ano de estudo. Ao controlar por idade e município (2), o coeficiente cai para 10.3%, mas continua contaminado pela habilidade inobservada ($U$).
> - O 1º estágio (3) comprova que o instrumento $Z$ prevê com força extraordinária a escolaridade ($F = 12,431 \gg 23.1$, superando com folga o corte de Montiel Olea & Pflueger 2013).
> - O estimador 2SLS (5) recupera exatamente o verdadeiro efeito causal de **8.1%** ($\beta = 0.081$), demonstrando formalmente a razão de Wald: $\frac{\text{Forma Reduzida (0.092)}}{\text{Primeiro Estágio (1.138)}} \approx 0.081$.

---

### B. Figuras Canônicas de IV (Estilo Minimalista AER)

#### Figura 1: Binscatter do Primeiro Estágio ($Z \to D$)
![[fig_iv_first_stage.png]]

#### Figura 2: Binscatter da Forma Reduzida ($Z \to Y$)
![[fig_iv_reduced_form.png]]

---

## 📈 2. Showcase de Difference-in-Differences & Estudo de Eventos
*Aplicação Fictícia: Impacto Dinâmico de Aumento Salarial Mínimo com Adoção Escalonada (Staggered DiD)*

### A. Tabela Dinâmica de Coeficientes

| Período Relativo ($\tau$) | Estimativa de Efeito | Erro-Padrão Robust | Intervalo de Confiança 95% | Diagnóstico |
|---|---|---|---|---|
| **t = -6** | +0.018 | (0.046) | [-0.072, +0.108] | Pré-tendência nula |
| **t = -5** | -0.003 | (0.048) | [-0.097, +0.091] | Pré-tendência nula |
| **t = -4** | +0.085 | (0.048) | [-0.009, +0.179] | Pré-tendência nula |
| **t = -3** | +0.055 | (0.032) | [-0.007, +0.117] | Pré-tendência nula |
| **t = -2** | +0.029 | (0.031) | [-0.031, +0.089] | Pré-tendência nula |
| **t = -1 (Referência)** | **0.000** | **(Omitido)** | **[0.000, 0.000]** | **Baseline Normalizado** |
| **t = 0 (Choque)** | **+0.389\*\*\*** | **(0.033)** | **[+0.324, +0.454]** | **Início do Tratamento** |
| **t = +1** | **+0.470\*\*\*** | **(0.031)** | **[+0.409, +0.531]** | Efeito Crescente |
| **t = +2** | **+0.550\*\*\*** | **(0.028)** | **[+0.495, +0.605]** | Efeito Consolidado |
| **t = +3** | **+0.593\*\*\*** | **(0.045)** | **[+0.504, +0.682]** | Longo Prazo |
| **t = +4** | **+0.664\*\*\*** | **(0.045)** | **[+0.575, +0.753]** | Longo Prazo |

---

### B. O Gráfico Canônico de Estudo de Eventos (Event Study Plot)
![[fig_did_event_study.png]]

> **Leitura Econométrica:**
> - Todos os coeficientes pré-tratamento ($\tau = -6$ a $-2$) oscilam indistinguíveis de zero, validando a premissa de **Tendências Paralelas**.
> - O período $\tau = -1$ está rigorosamente normalizado em zero, sem barra de erro.
> - A partir de $\tau = 0$, há um salto imediato e contínuo no efeito causal, demonstrando a dinâmica de adaptação temporal.

---

## 📐 3. Showcase de Regressão Descontínua (Sharp RDD)
*Aplicação Fictícia: Efeito da Aprovação por Nota de Corte sobre Renda Futura (Cattaneo rdrobust)*

### A. Tabela de Inferência Robusta CCT (Calonico, Cattaneo & Titiunik)

| Método de Estimação RDD | Coeficiente Local ($\tau_{RD}$) | Erro-Padrão | Intervalo de Confiança 95% |
|---|---|---|---|
| **Convencional** | **+3.356\*\*\*** | (0.355) | [+2.660, +4.052] |
| **Correção de Viés (Bias-Corrected)** | **+3.345\*\*\*** | (0.355) | [+2.649, +4.041] |
| **Inferência Robusta CCT** | **+3.345\*\*\*** | **(0.427)** | **[+2.508, +4.182]** |

> **Diagnósticos Metodológicos:**
> - **Cutoff:** $c = 60.0$ pontos.
> - **Bandwidth Ótimo MSE ($h^*$):** $8.07$ pontos em torno do corte.
> - **Amostra Efetiva:** 1,255 observações à esquerda e 1,281 à direita ($N_{efetivo} = 2,536$).
> - **Polinômio Local:** Linear ($p = 1$) com kernel triangular (MSE-ótimo).

---

### B. O Gráfico Canônico de RDD (RD Plot)
![[fig_rdd_canonical.png]]

> **Leitura Econométrica:**
> - A nuvem de pontos representa as médias amostrais agrupadas em *bins* ótimos (`rdplot`).
> - As curvas contínuas representam os ajustes polinomiais locais independentes à esquerda e à direita de $c = 60$.
> - O degrau vertical límpido de **+3.345 pontos** comprova o efeito causal estritamente no limiar institucional, livre de viés de seleção.

---

## 🛠️ Código Reprodutível
Todo o código R utilizado para gerar este laboratório está disponível em:
[`06_Laboratorio_de_Replicacao/Showcase_Top_Journals/generate_showcase.R`](file:///c:/Users/André%20Elias/Documents/Inferência%20causal/06_Laboratorio_de_Replicacao/Showcase_Top_Journals/generate_showcase.R)

---

## 🔗 Conexões no Vault de Inferência Causal
- **MOC Geral:** [[Inferência Causal]] · [[08_Sintese_Metodologica/README|Manual Metodológico]]
- **Manuais de Redação e Padrão Visual:**
  - [[08_Sintese_Metodologica/07_MANUAL_DO_AUTOR_DE_ECONOMETRIA_APLICADA|Manual do Autor de Econometria Aplicada]]
  - [[03_Toolbox_e_Codigos/Guia_de_Construcao_de_Artigos/01_PADRAO_VISUAL_GRAFICOS_TOP_JOURNALS|Padrão Visual AER]]
  - [[03_Toolbox_e_Codigos/Guia_de_Construcao_de_Artigos/02_PADRAO_TABELAS_ECONOMETRICAS|Padrão de Tabelas Booktabs]]


### 📊 Tabelas Demonstrativas do Showcase
- [[06_Laboratorio_de_Replicacao/Showcase_Top_Journals/tabela_iv_showcase|Tabela Demonstrativa: IV Showcase]]
- [[06_Laboratorio_de_Replicacao/Showcase_Top_Journals/tabela_did_showcase|Tabela Demonstrativa: DiD Showcase]]
- [[06_Laboratorio_de_Replicacao/Showcase_Top_Journals/tabela_rdd_showcase|Tabela Demonstrativa: RDD Showcase]]
