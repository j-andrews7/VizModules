library(shiny)
library(VizModules)

condition_colors <- c(Healthy = "#0072B2", Disease = "#D55E00")

line_defaults <- list(
    x.value = "cell_type",
    y.value = "log2_cpm",
    group.by = "condition",
    error.bar = TRUE,
    error.bar.type = "sem",
    palette.colours = condition_colors
)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    selectInput("facet_col", "Box plot facet column", choices = c("gene", "replicate")),
    sidebarLayout(
        sidebarPanel(uiOutput("box_controls")),
        mainPanel(plotthis_BoxPlotOutputUI("box"))
    ),
    sidebarLayout(
        sidebarPanel(linePlotInputsUI("line", example_rnaseq, defaults = line_defaults)),
        mainPanel(linePlotOutputUI("line"))
    ),
    dataFilterUI("filter")
)

server <- function(input, output, session) {
    # A reactive default changes the facet column with a single redraw.
    box_defaults <- list(
        x.data = "cell_type",
        y.data = "log2_cpm",
        group.by = "condition",
        facet.by = reactive(input$facet_col),
        stats.enabled = TRUE,
        stat.test = "wilcox.test",
        stat.p.adjust = "BH",
        stat.hide.ns = FALSE,
        palette.colours = condition_colors,
        axis.tickangle.x = -45
    )

    filtered <- dataFilterServer("filter", reactive(example_rnaseq))

    output$box_controls <- renderUI({
        plotthis_BoxPlotInputsUI("box", example_rnaseq, defaults = box_defaults)
    })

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
