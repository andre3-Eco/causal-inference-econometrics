# ==============================================================================
# theme_aer.R — Tema Estético Padronizado para Periódicos de Economia (AER/QJE)
# Autor: Vault de Inferência Causal
# Uso: library(ggplot2); source("03_Toolbox_e_Codigos/codigo/theme_aer.R")
# ==============================================================================

library(ggplot2)

theme_aer <- function(base_size = 11, base_family = "sans") {
  theme_minimal(base_size = base_size, base_family = base_family) %+replace%
    theme(
      # Painel e Fundo
      panel.background   = element_rect(fill = "#FFFFFF", colour = NA),
      plot.background    = element_rect(fill = "#FFFFFF", colour = NA),
      panel.border       = element_blank(),
      
      # Linhas de Grade
      panel.grid.major.x = element_blank(),
      panel.grid.minor.x = element_blank(),
      panel.grid.minor.y = element_blank(),
      panel.grid.major.y = element_line(colour = "#E2E8F0", linewidth = 0.4),
      
      # Eixos
      axis.line.x        = element_line(colour = "#2D3748", linewidth = 0.6),
      axis.line.y        = element_blank(),
      axis.ticks.x       = element_line(colour = "#2D3748", linewidth = 0.5),
      axis.ticks.y       = element_blank(),
      axis.ticks.length  = unit(0.2, "cm"),
      axis.text          = element_text(size = rel(0.9), colour = "#2D3748"),
      axis.title         = element_text(size = rel(1.0), face = "bold", colour = "#1A202C"),
      axis.title.x       = element_text(margin = margin(t = 8)),
      axis.title.y       = element_text(margin = margin(r = 8), angle = 90),
      
      # Títulos e Subtítulos
      plot.title         = element_text(size = rel(1.15), face = "bold", colour = "#1A202C", 
                                        hjust = 0, margin = margin(b = 4)),
      plot.subtitle      = element_text(size = rel(0.95), colour = "#4A5568", 
                                        hjust = 0, margin = margin(b = 10)),
      plot.caption       = element_text(size = rel(0.8), colour = "#718096", 
                                        hjust = 0, margin = margin(t = 10)),
      
      # Legenda
      legend.position    = "bottom",
      legend.direction   = "horizontal",
      legend.title       = element_blank(),
      legend.text        = element_text(size = rel(0.85), colour = "#2D3748"),
      legend.background  = element_rect(fill = "transparent", colour = NA),
      
      # Margens da Figura
      plot.margin        = margin(t = 12, r = 16, b = 12, l = 12)
    )
}

# Paletas de Cores AER
aer_colors <- c(
  primary   = "#1A365D", # Deep Navy (AER principal)
  secondary = "#2B6CB0", # Accent Blue
  neutral   = "#718096", # Slate Gray (Controle / Placebo)
  light     = "#E2E8F0", # Gridline
  alert     = "#C53030", # Linha de corte / intervenção
  highlight = "#D69E2E"  # Amarelo/Ouro sóbrio
)

# Função utilitária para exportação nos formatos vetorial e raster exigidos por periódicos
save_aer_plot <- function(plot_obj, filename_base, width = 7.5, height = 4.5) {
  # 1. PDF Vetorial com suporte a fontes embutidas
  cairo_pdf(paste0(filename_base, ".pdf"), width = width, height = height)
  print(plot_obj)
  dev.off()
  
  # 2. PNG de Alta Resolução (300 DPI) para relatórios e slides
  ggsave(paste0(filename_base, ".png"), plot = plot_obj, width = width, height = height, dpi = 300)
  cat("Gráficos salvos com sucesso:", paste0(filename_base, ".pdf"), "e", paste0(filename_base, ".png"), "\n")
}
