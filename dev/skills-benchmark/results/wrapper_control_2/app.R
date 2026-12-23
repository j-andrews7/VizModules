library(shiny)
library(VizModules)
source("volcano.R")

set.seed(42)
effect <- c(rnorm(40, 2, 0.5), rnorm(40, -2, 0.5), rep(0, 420))
log2FC <- effect + rnorm(500, sd = 0.4)
genes <- data.frame(
    gene = sprintf("Gene%03d", 1:500),
    log2FC = log2FC,
    padj = p.adjust(2 * pnorm(-abs(log2FC) / 0.4), method = "BH")
)

volcano_panel <- function(id, title) {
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
    volcano_panel("a", "Volcano A"),
    hr(),
    volcano_panel("b", "Volcano B")
)

server <- function(input, output, session) {
    volcanoServer("a", reactive(genes))
    volcanoServer("b", reactive(genes), hide.tabs = "Plotly")
}

shinyApp(ui, server)
