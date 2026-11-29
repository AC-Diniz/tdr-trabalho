
# Função 1: Leitura do cadastro -------------------------------------------

ler_cadastro <- function(caminho) {
  read_csv2(
    file = caminho,
    locale = locale(encoding = "ISO-8859-1"),
    col_types = cols(
      codigo = col_character(),
      nome = col_character(),
      natureza = col_character(),
      leitors = col_double()
    ),
    na = c("", "NA", "N/A")
  )
}


# Função 2: Leitura de uma arquivo anual de internações -------------------

ler_internacao <- function(caminho) {
  read_csv2(
    file = caminho,
    locale = locale(decimal_mark = "."),
    col_types = cols(
      codigo = col_character(),
      .default = col_double()
    ),
    na = c("", "NA", "-", "NAO_INFORMADO", "NAO-INFORMADO")
  )
}


# Função 3: Leitura e empilhamento único dos arquivos anuais --------

empilhar_internacoes <- function(arq_23, arq_24, arq_25) {
  caminhos <- c(arq_23, arq_24, arq_25)
  names(caminhos) <- caminhos
  
  caminhos |>
    map(~ ler_internacao(.x)) |>
    list_rbind(names_to = "origem") |>
    mutate(ano = parse_number(origem)) |>
    select(-origem)
}
  

# Função 4: Transformação longa, tratamento de NAs e junção ---------------

processar_internacoes <- function(dados_internacoes, cadastro){
  meses_nivel <- c(
    "jan", "fev", "mar", "abr", "mai", "jun", "jul",
    "ago", "set", "out", "nov", "dez"
    )
  
  dados_internacoes |>
    pivot_longer(
      cols = jan:dez,
      names_to = "mes",
      values_to = "internacoes"
    ) |>
    mutate(
      mes = factor(mes, levels = meses_nivel),
      teve_registro = !is.na(internacoes),
      internacoes = replace_na(internacoes, 0)
    ) |>
    left_join(cadastro, by = "codigo", relationship = "many-to-one") |>
    mutate(medida_relativa = internacoes / leitos)
}


# Função 5: Conferência das linhas, NA e soma por ano ---------------------

gerar_conferencia <- function(dados_internacoes) {
  dados_internacoes |>
    pivot_longer(
      cols = jan:dez,
      names_to = "mes",
      values_to = "internacoes"
    ) |>
    group_by(ano) |>
    summarise(
      n_linhas = n(),
      meses_sem_registro = sum(is.na(internacoes)),
      soma_internacoes = sum(internacoes, na.rm = TRUE),
      .groups = "drop"
    )
}


# Função 6: Resumo por unidade --------------------------------------------

gerar_resumo_unidade <- function(tabela_completa) {
  tabela_completa |>
    group_by(codigo, nome, natureza) |>
    summarise(
      meses_registro = sum(teve_registro),
      total_ano = sum(internacoes),
      media_relativa = mean(medida_relativa),
      .groups = "drop"
    ) |>
    arrange(desc(media_relativa))
}


# Função 7: Resumo por categoria ------------------------------------------

gerar_resumo_categoria <- function(resumo_unidade) {
  resumo_unidade |>
    group_by(natureza) |>
    summarise(
      n_unidades = n(),
      total_ano = sum(total_ano),
      media_relativa = mean(media_relativa),
      .groups = "drop"
    )
}


# Função 8: Tabela de apresentação por categoria e ano --------------------

gerar_tabela_apresentacao <- function(tabela_completa) {
  tabela_completa |>
    group_by(natureza, ano) |>
    summarise(total_anual = sum(internacoes), .groups = "drop") |>
    pivot_wider(
      names_from = ano,
      values_from = total_anual
    )
}

# Função 9: Unidade sem medição no cadastro -------------------------------

identificar_unidade_sem_medicao <- function(cadastro, tabela_completa) {
  anti_join(cadastro, tabela_completa, by = "codigo")
}

# Função 10: Média mensal por ano para sazonalidade -----------------------

gerar_dados_sazonalidade <- function(tabela_completa) {
  tabela_completa |>
    group_by(ano, mes) |>
    summarise(
      media_mensal = mean(medida_relativa, na.rm = TRUE),
      .groups = "drop"
    )
}

# Função 11: Mês maior e menor média global -------------------------------

gerar_resumo_sazonalidade <- function(tabela_completa) {
  nomes_meses <- c(
    jan = "janeiro", fev = "fevereiro", mar = "março", abr = "abril",
    mai = "maio", jun = "junho", jul = "julho", ago = "agosto",
    set = "setembro", out = "outubro", nov = "novembro", dez = "dezembro"
  )
  
  resumo_mes <- tabela_completa |>
    group_by(mes) |>
    summarise(
      media = mean(medida_relativa, na.rm = TRUE),
      .groups = "drop"
    )
  
  mes_maior_cod <- resumo_mes |>
    filter(media == max(media)) |>
    pull(mes) |>
    as.character()
  
  mes_menor_cod <- resumo_mes |>
    filter(media == min(media)) |>
    pull(mes) |>
    as.character()
  
  list(
    mes_maior = unname(nomes_meses[mes_maior_cod]),
    mes_menor = unname(nomes_meses[mes_menor_cod])
  )
}

# Função 12: Resumo anual por categoria (para um ano específico) ----------

gerar_resumo_ano_categoria <- function(tabela_completa, ano_alvo) {
  tabela_completa |>
    filter(ano == ano_alvo) |>
    group_by(natureza) |>
    summarise(
      unidades = n_distinct(codigo),
      total_internacoes = sum(internacoes, na.rm = TRUE),
      media_relativa = mean(medida_relativa, na.rm = TRUE),
      .groups = "drop"
    )
}

# Função 13: Variação percentual da média relativa entre dois anos --------

calcular_variacao_media_relativa <- function(tabela_completa, ano_inicial, ano_final) {
  media_inicial <- tabela_completa |>
    filter(ano == ano_inicial) |>
    summarise(m = mean(medida_relativa, na.rm = TRUE)) |>
    pull(m)
  
  media_final <- tabela_completa |>
    filter(ano == ano_final) |>
    summarise(m = mean(medida_relativa, na.rm = TRUE)) |>
    pull(m)
  
  ((media_final - media_inicial) / media_inicial) * 100
}

# Função 14: Categorias com maior e menor média relativa ------------------

gerar_extremos_categoria <- function(resumo_categoria) {
  cat_maior <- resumo_categoria |>
    filter(media_relativa == max(media_relativa)) |>
    pull(natureza)
  
  cat_menor <- resumo_categoria |>
    filter(media_relativa == min(media_relativa)) |>
    pull(natureza)
  
  list(
    cat_maior = cat_maior,
    cat_menor = cat_menor
  )
}
