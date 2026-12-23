library(shiny)
library(VizModules)

condition_colors <- c(Healthy = "#0072B2", Disease = "#D55E00")
facet_choices <- c("gene", "replicate")

box_defaults <- list(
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
    plot.mode = "lines+markers",
    error.bar = TRUE,
    error.bar.type = "sem"
)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    titlePanel("RNA-seq expression by cell type"),
    selectInput("facet_col", "Facet box plot by", choices = facet_choices),
    fluidRow(
        column(3, plotthis_BoxPlotInputsUI(
            "box", example_rnaseq,
            defaults = c(box_defaults, list(facet.by = facet_choices[1])),
            title = "Box plot", columns = 1
        )),
        column(9, plotthis_BoxPlotOutputUI("box"))
    ),
    fluidRow(
        column(3, linePlotInputsUI(
            "line", example_rnaseq,
            defaults = line_defaults,
            title = "Line plot (mean and SEM)", columns = 1
        )),
        column(9, linePlotOutputUI("line"))
    ),
    dataFilterUI("filter")
)

server <- function(input, output, session) {
    filtered <- dataFilterServer("filter", reactive(example_rnaseq))

    plotthis_BoxPlotServer(
        "box",
        data = filtered,
        # A reactive default changes the facet with one redraw; updateSelectInput() would cause two.
        defaults = c(box_defaults, list(facet.by = reactive(input$facet_col))),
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
