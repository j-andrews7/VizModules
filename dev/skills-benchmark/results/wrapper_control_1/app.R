library(shiny)
source("volcano.R")

set.seed(42)
n_changed <- 30
true_fc <- c(rep(2.5, n_changed), rep(-2.5, n_changed), rep(0, 500 - 2 * n_changed))
se <- runif(500, 0.3, 0.7)
log2FC <- rnorm(500, true_fc, se)
genes <- data.frame(
    gene = sprintf("GENE%03d", 1:500),
    log2FC = log2FC,
    padj = p.adjust(2 * pnorm(-abs(log2FC / se)), method = "BH")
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
    volcano_panel("b", "Volcano B")
)

server <- function(input, output, session) {
    volcanoServer("a", reactive(genes))
    volcanoServer("b", reactive(genes), hide.tabs = "Plotly")
}

shinyApp(ui, server)
