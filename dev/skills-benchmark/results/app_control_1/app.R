library(shiny)
library(VizModules)

data("example_rnaseq", package = "VizModules")

condition_colors <- c(Healthy = "#0072B2", Disease = "#D55E00")

box_defaults <- list(
    x.data = "cell_type",
    y.data = "log2_cpm",
    group.by = "condition",
    facet.by = "gene",
    palette.colours = condition_colors,
    stats.enabled = TRUE,
    stat.test = "wilcox.test",
    stat.p.adjust = "BH",
    stat.hide.ns = FALSE
)

line_defaults <- list(
    x.value = "cell_type",
    y.value = "log2_cpm",
    group.by = "condition",
    palette.colours = condition_colors,
    error.bar = TRUE,
    error.bar.type = "sem"
)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    titlePanel("Example RNA-seq"),
    selectInput("facet_col", "Facet box plot by", choices = c("gene", "replicate")),
    fluidRow(
        column(4, plotthis_BoxPlotInputsUI("box", example_rnaseq,
            defaults = box_defaults, title = h4("Box plot settings")
        )),
        column(8, plotthis_BoxPlotOutputUI("box"))
    ),
    hr(),
    fluidRow(
        column(4, linePlotInputsUI("line", example_rnaseq,
            defaults = line_defaults, title = h4("Line plot settings")
        )),
        column(8, linePlotOutputUI("line"))
    ),
    hr(),
    dataFilterUI("table")
)

server <- function(input, output, session) {
    filtered <- dataFilterServer("table", reactive(example_rnaseq))

    # A reactive default updates the module's facet.by with a single redraw.
    box_server_defaults <- box_defaults
    box_server_defaults$facet.by <- reactive(input$facet_col)

    plotthis_BoxPlotServer("box", filtered,
        defaults = box_server_defaults,
        hide.inputs = c("group.by", "facet.by"),
        hide.tabs = "Plotly"
    )
    linePlotServer("line", filtered,
        defaults = line_defaults,
        hide.inputs = "group.by",
        hide.tabs = "Plotly"
    )
}

shinyApp(ui, server)
