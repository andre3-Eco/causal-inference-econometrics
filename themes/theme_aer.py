# ==============================================================================
# theme_aer.py — Tema Estético Padronizado para Periódicos de Economia (AER/QJE)
# Autor: Vault de Inferência Causal
# Uso: from theme_aer import set_aer_style, save_aer_plot, AER_COLORS
# ==============================================================================

import matplotlib.pyplot as plt

AER_COLORS = {
    'primary':   '#1A365D',  # Deep Navy (AER principal)
    'secondary': '#2B6CB0',  # Accent Blue
    'neutral':   '#718096',  # Slate Gray (Controle / Placebo)
    'light':     '#E2E8F0',  # Gridline
    'alert':     '#C53030',  # Linha de corte / intervenção
    'highlight': '#D69E2E'   # Amarelo/Ouro sóbrio
}

def set_aer_style(base_size=11):
    """Aplica globalmente o estilo AER/QJE no Matplotlib/Seaborn."""
    plt.rcParams.update({
        # Fontes e Compatibilidade com LaTeX
        'font.family': 'sans-serif',
        'font.size': base_size,
        'pdf.fonttype': 42,      # TrueType / Type 42 (obrigatório para submissão)
        'ps.fonttype': 42,
        
        # Cores e Linhas de Painel
        'axes.facecolor': '#FFFFFF',
        'figure.facecolor': '#FFFFFF',
        'axes.edgecolor': '#2D3748',
        'axes.linewidth': 0.8,
        
        # Remoção de Bordas Superiores e Direitas (Estilo Tufte)
        'axes.spines.top': False,
        'axes.spines.right': False,
        'axes.spines.left': False,   # Mantém apenas eixo X para visual leve
        'axes.spines.bottom': True,
        
        # Grades Horizontais Discretas
        'axes.grid': True,
        'axes.grid.axis': 'y',
        'grid.color': '#E2E8F0',
        'grid.linewidth': 0.5,
        'grid.linestyle': '-',
        
        # Legenda Limpa
        'legend.frameon': False,
        'legend.fontsize': base_size - 1,
        
        # Resolução e Margens Automáticas
        'figure.autolayout': True,
        'savefig.dpi': 300,
        'savefig.bbox': 'tight'
    })

def save_aer_plot(fig, filename_base, width=7.5, height=4.5):
    """Salva a figura nos formatos vetorial (PDF) e raster de alta resolução (PNG)."""
    fig.set_size_inches(width, height)
    fig.savefig(f"{filename_base}.pdf", format='pdf')
    fig.savefig(f"{filename_base}.png", format='png', dpi=300)
    print(f"Gráficos salvos com sucesso: {filename_base}.pdf e {filename_base}.png")
