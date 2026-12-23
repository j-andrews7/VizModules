library(shiny)
source("volcano.R")

set.seed(1)
n_genes <- 500
changed <- seq_len(60)
log2fc <- rnorm(n_genes, sd = 0.6)
log2fc[changed] <- sample(c(-1, 1), length(changed), replace = TRUE) * runif(length(changed), 1.2, 4)
pvalue <- runif(n_genes)
pvalue[changed] <- 10^-runif(length(changed), 3, 10)

genes <- data.frame(
    gene = sprintf("Gene%03d", seq_len(n_genes)),
    log2FC = log2fc,
    padj = p.adjust(pvalue, method = "BH")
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
