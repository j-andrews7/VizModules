library(shiny)
source("volcano.R")

set.seed(42)
n <- 500
log2FC <- c(rnorm(440, 0, 0.6), rnorm(30, 2.5, 0.6), rnorm(30, -2.5, 0.6))
pvalue <- 2 * pnorm(-abs(2 * log2FC + rnorm(n)))
genes <- data.frame(
    gene = sprintf("Gene%03d", seq_len(n)),
    log2FC = log2FC,
    padj = p.adjust(pvalue, method = "BH")
)

panel <- function(id, title) {
    tagList(
        h3(title),
        sidebarLayout(
            sidebarPanel(volcanoInputsUI(id, genes)),
            mainPanel(volcanoOutputUI(id))
        )
    )
}

ui <- fluidPage(
    shinyjs::useShinyjs(),
    panel("a", "Volcano A"),
    hr(),
    panel("b", "Volcano B")
)

server <- function(input, output, session) {
    volcanoServer("a", reactive(genes))
    volcanoServer("b", reactive(genes), hide.tabs = "Plotly")
}

shinyApp(ui, server)
