
# Carregando os pacotes ---------------------------------------------------

library(targets)
library(tarchetypes)


# Carregando as funções do R/ ---------------------------------------------

source("R/funcoes.R")

# Declarando os pacotes que as funções usam
tar_option_set(
  packages = c("readr", "dplyr", "tidyr", "purrr")
)

list(
  # Alvos de arquivos
  tar_target(arq_cadastro, "dados/cadastro.csv", format = "file"),
  tar_target(arq_2023, "dados/internacoes_2023.csv", format = "file"),
  tar_target(arq_2024, "dados/internacoes_2024.csv", format = "file"),
  tar_target(arq_2025, "dados/internacoes_2025.csv", format = "file"),
  
  # Leitura do cadastro e empilhamento único dos arquivos anuais
  tar_target(cadastro, ler_cadastro(arq_cadastro)),
  tar_target(
    internacoes_empilhadas,
    empilhar_internacoes(arq_2023, arq_2024, arq_2025)
  ),
  
  # Tabela completa (longa, com tratamento de NAs, junção e medida relativa)
  tar_target(
    tabela_completa, 
    processar_internacoes(internacoes_empilhadas, cadastro)
    ),
  
  # Unidade sem medição e dados auxiliares do relatório
  tar_target(
    unidade_sem_medicao,
    identificar_unidade_sem_medicao(cadastro, tabela_completa)
  ),
  tar_target(
    dados_sazonalidade,
    gerar_dados_sazonalidade(tabela_completa)
  ),
  tar_target(
    resumo_sazonalidade,
    gerar_resumo_sazonalidade(tabela_completa)
  ),
  tar_target(
    dados_2023,
    gerar_resumo_ano_categoria(tabela_completa, 2023)
  ),
  tar_target(
    dados_2025,
    gerar_resumo_ano_categoria(tabela_completa, 2025)
  ),
  tar_target(
    variacao_media_relativa,
    calcular_variacao_media_relativa(tabela_completa, 2023, 2025)
  ),
  tar_target(
    extremos_categoria,
    gerar_extremos_categoria(resumo_categoria)
  ),
  
  # Comparando com o LEIAME.txt
  tar_target(conferencia, gerar_conferencia(internacoes_empilhadas)),
  
  # Resumos e tabelas de análise
  tar_target(resumo_unidade, gerar_resumo_unidade(tabela_completa)),
  tar_target(resumo_categoria, gerar_resumo_categoria(resumo_unidade)),
  tar_target(tabela_apresentacao, gerar_tabela_apresentacao(tabela_completa)),
  
  # Renderização
  tar_quarto(relatorio, "relatorio.qmd")
)

