source("volcano.R")

set.seed(1)
n <- 500
n_changed <- 60
log2FC <- c(rnorm(n_changed, mean = rep(c(2.5, -2.5), length.out = n_changed), sd = 0.6), rnorm(n - n_changed, sd = 0.6))
pvalue <- c(10^-runif(n_changed, 2, 12), runif(n - n_changed))
genes <- data.frame(
    gene = sprintf("Gene%03d", seq_len(n)),
    log2FC = log2FC,
    padj = p.adjust(pvalue, method = "BH")
)

volcano_panel <- function(id) {
    sidebarLayout(
        sidebarPanel(volcanoInputsUI(id, genes), width = 5),
        mainPanel(volcanoOutputUI(id), width = 7)
    )
}

ui <- fluidPage(
    shinyjs::useShinyjs(),
    h3("Volcano plot A"),
    volcano_panel("a"),
    h3("Volcano plot B"),
    volcano_panel("b")
)

server <- function(input, output, session) {
    volcanoServer("a", reactive(genes))
    volcanoServer("b", reactive(genes), hide.tabs = "Plotly")
}

shinyApp(ui, server)
