source("volcano.R")

set.seed(1)
n <- 500
# 40 up, 40 down, and 420 unchanged genes.
effect <- c(rnorm(40, 2.5, 0.6), rnorm(40, -2.5, 0.6), rnorm(n - 80, 0, 0.5))
z <- effect / 0.6 + rnorm(n)
genes <- data.frame(
    gene = sprintf("Gene%03d", seq_len(n)),
    log2FC = round(effect, 3),
    padj = signif(p.adjust(2 * pnorm(-abs(z)), "BH"), 3)
)

volcano_panel <- function(id, title) {
    tagList(
        h3(title),
        sidebarLayout(
            sidebarPanel(volcanoInputsUI(id, genes), width = 4),
            mainPanel(volcanoOutputUI(id), width = 8)
        )
    )
}

ui <- fluidPage(
    shinyjs::useShinyjs(),
    volcano_panel("a", "Volcano plot A"),
    volcano_panel("b", "Volcano plot B")
)

server <- function(input, output, session) {
    volcanoServer("a", reactive(genes))
    volcanoServer("b", reactive(genes), hide.tabs = "Plotly")
}

shinyApp(ui, server)
