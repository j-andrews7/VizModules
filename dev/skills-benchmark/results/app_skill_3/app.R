library(shiny)
library(VizModules)

condition_colors <- c(Healthy = "#0072B2", Disease = "#D55E00")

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
    error.bar = TRUE,
    error.bar.type = "sem"
)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    titlePanel("Example RNA-seq"),
    sidebarLayout(
        sidebarPanel(
            tabsetPanel(
                tabPanel("Box plot", uiOutput("box_controls")),
                tabPanel("Line plot", linePlotInputsUI("line", example_rnaseq, defaults = line_defaults))
            )
        ),
        mainPanel(
            selectInput("facet_col", "Facet box plot by", choices = c("gene", "replicate")),
            plotthis_BoxPlotOutputUI("box"),
            linePlotOutputUI("line"),
            dataFilterUI("filter")
        )
    )
)

server <- function(input, output, session) {
    # A reactive default sets the facet column with a single redraw.
    box_app_defaults <- c(box_defaults, list(facet.by = reactive(input$facet_col)))

    output$box_controls <- renderUI({
        plotthis_BoxPlotInputsUI("box", example_rnaseq, defaults = box_app_defaults)
    })

    filtered <- dataFilterServer("filter", reactive(example_rnaseq))

    plotthis_BoxPlotServer("box", data = filtered, defaults = box_app_defaults,
        hide.inputs = c("group.by", "facet.by"), hide.tabs = "Plotly")
    linePlotServer("line", data = filtered, defaults = line_defaults,
        hide.inputs = "group.by", hide.tabs = "Plotly")
}

shinyApp(ui, server)
