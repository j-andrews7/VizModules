library(shiny)
library(VizModules)

condition_colors <- c(Healthy = "#0072B2", Disease = "#D55E00")

box_base_defaults <- list(
    x.data = "cell_type",
    y.data = "log2_cpm",
    group.by = "condition",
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
    selectInput("facet_col", "Facet box plot by", choices = c("gene", "replicate")),
    fluidRow(
        column(4, uiOutput("box_controls")),
        column(8, plotthis_BoxPlotOutputUI("box"))
    ),
    fluidRow(
        column(4, linePlotInputsUI("line", example_rnaseq, defaults = line_defaults, title = "Line plot")),
        column(8, linePlotOutputUI("line"))
    ),
    dataFilterUI("filter")
)

server <- function(input, output, session) {
    # A reactive default changes the facet with a single redraw.
    box_defaults <- c(box_base_defaults, list(facet.by = reactive(input$facet_col)))

    output$box_controls <- renderUI({
        plotthis_BoxPlotInputsUI("box", example_rnaseq, defaults = box_defaults, title = "Box plot")
    })

    filtered <- dataFilterServer("filter", data = reactive(example_rnaseq))

    plotthis_BoxPlotServer("box",
        data = filtered, defaults = box_defaults,
        hide.inputs = c("group.by", "facet.by"), hide.tabs = "Plotly"
    )
    linePlotServer("line",
        data = filtered, defaults = line_defaults,
        hide.inputs = "group.by", hide.tabs = "Plotly"
    )
}

shinyApp(ui, server)
