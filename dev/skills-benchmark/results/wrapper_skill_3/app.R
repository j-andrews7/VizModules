library(shiny)
source("volcano.R")

set.seed(42)
n <- 500
changed <- sample(n, 80)
log2FC <- rnorm(n, sd = 0.5)
log2FC[changed] <- sample(c(-1, 1), length(changed), replace = TRUE) * runif(length(changed), 1, 4)
pvalue <- 2 * pnorm(-abs(log2FC / 0.4 + rnorm(n)))
genes <- data.frame(
    gene = sprintf("Gene%03d", seq_len(n)),
    log2FC = log2FC,
    padj = p.adjust(pvalue, method = "BH")
)

copy <- function(id, title) {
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
    copy("a", "Volcano A"),
    copy("b", "Volcano B")
)

server <- function(input, output, session) {
    volcanoServer("a", reactive(genes))
    volcanoServer("b", reactive(genes), hide.tabs = "Plotly")
}

shinyApp(ui, server)
