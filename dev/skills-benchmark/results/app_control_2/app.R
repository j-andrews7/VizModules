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
    stat.hide.ns = FALSE,
    stat.display = "symbol",
    axis.tickangle.x = -45
)

line_defaults <- list(
    x.value = "cell_type",
    y.value = "log2_cpm",
    group.by = "condition",
    error.bar = TRUE,
    error.bar.type = "sem",
    palette.colours = condition_colors
)

ui <- fluidPage(
    title = "RNA-seq expression",
    shinyjs::useShinyjs(),
    selectInput("facet_col", "Box plot facet column", choices = c("gene", "replicate")),
    fluidRow(
        column(4, plotthis_BoxPlotInputsUI("box", example_rnaseq, defaults = box_defaults, title = h4("Box plot"))),
        column(8, plotthis_BoxPlotOutputUI("box"))
    ),
    hr(),
    fluidRow(
        column(4, linePlotInputsUI("line", example_rnaseq, defaults = line_defaults, title = h4("Line plot"))),
        column(8, linePlotOutputUI("line"))
    ),
    hr(),
    h4("Data"),
    dataFilterUI("filter")
)

server <- function(input, output, session) {
    filtered <- dataFilterServer("filter", reactive(example_rnaseq))

    # A reactive default sets the facet column without a second draw.
    box_server_defaults <- box_defaults
    box_server_defaults$facet.by <- reactive(input$facet_col)

    plotthis_BoxPlotServer(
        "box",
        data = filtered,
        defaults = box_server_defaults,
        hide.inputs = c("group.by", "facet.by"),
        hide.tabs = "Plotly"
    )

    linePlotServer(
        "line",
        data = filtered,
        defaults = line_defaults,
        hide.inputs = "group.by",
        hide.tabs = "Plotly"
    )
}

shinyApp(ui, server)
