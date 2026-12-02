# ---------------------------------------------------------------------------- #
# Script: 00_plot_setup.R
# Initialise plot settings for consistent figures (ggplot2, pheatmap)
# ---------------------------------------------------------------------------- #
# Notes:
# - Font: Latin Modern Roman  
# - Text size: 12
# - Colours: genotype (colour), infection (shape / grey shade), DE status
# - Packages: showtext, tidyverse (ggplot2)
# - Usage: sourced at the start of each analysis script, from the project root:
#   source("scripts/00_plot_setup.R")
# ---------------------------------------------------------------------------- #

library(showtext)
library(tidyverse) # ggplot2 specifically

# Font #### 
lm_file = function(style) {
  list.files(c("/usr/share/fonts", "/usr/share/texmf", "/usr/share/texlive"),
             pattern = paste0("^lmroman10-", style, ".otf$"), recursive = T, full.names = T)[1]
}
lm_files = c(regular = lm_file("regular"), bold = lm_file("bold"),
             italic = lm_file("italic"), bolditalic = lm_file("bolditalic"))
font_add(family = "LM", regular = lm_files["regular"], bold = lm_files["bold"],
         italic = lm_files["italic"], bolditalic = lm_files["bolditalic"])

# Reproducibility: install font 
if(anyNA(lm_files)) stop("Latin Modern not found. Install via: sudo apt install fonts-lmodern")

showtext_auto()
PLOT_FONT = "LM" # for calling when plotting 

# Set global theme #### 
theme_set(
  theme_minimal(base_size = 12, base_family = PLOT_FONT) +
    theme(
      panel.border = element_rect(color = "black", fill = NA, linewidth = .5),
      axis.title = element_text(size = 12),
      axis.text = element_text(size = 12),
      legend.title = element_text(size = 12),
      legend.text = element_text(size = 12),
      legend.position = "bottom"
    )
)

## Colours and labels for experimental factors ####
# Genotype: colour; infection: shape / grey shade 
colours_genotype = c("WT" = "#7CAE00", "DKO" = "#C77CFF")
labels_infection = c("Control" = "uninfected", "Case" = "infected")
shapes_infection = c("Control" = 16, "Case" = 17)
colours_infection = c("uninfected" = "grey85", "infected" = "grey35")

## Colours for DE status ####
colours_de = c("up" = "#F8766D", "down" = "#00BFC4", "n.s." = "grey75")