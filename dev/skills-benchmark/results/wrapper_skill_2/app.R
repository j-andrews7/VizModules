source("volcano.R")

set.seed(1)
n <- 500
# 10% of genes up, 10% down, the rest unchanged.
effect <- c(rnorm(50, 2.5, 0.7), rnorm(50, -2.5, 0.7), rep(0, n - 100))
log2FC <- effect + rnorm(n, 0, 0.5)
genes <- data.frame(
    gene = sprintf("Gene%03d", seq_len(n)),
    log2FC = log2FC,
    padj = p.adjust(2 * pnorm(-abs(log2FC / 0.5)), method = "BH")
)

copy_ui <- function(id, title) {
    tagList(
        h3(title),
        fluidRow(
            column(5, volcanoInputsUI(id, genes)),
            column(7, volcanoOutputUI(id))
        )
    )
}

ui <- fluidPage(
    shinyjs::useShinyjs(),
    copy_ui("a", "Volcano plot A"),
    hr(),
    copy_ui("b", "Volcano plot B")
)

server <- function(input, output, session) {
    volcanoServer("a", reactive(genes))
    volcanoServer("b", reactive(genes), hide.tabs = "Plotly")
}

shinyApp(ui, server)
