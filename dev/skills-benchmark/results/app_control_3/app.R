library(shiny)
library(shinyjs)
library(VizModules)

data(example_rnaseq, package = "VizModules")

condition_colors <- c(Healthy = "#0072B2", Disease = "#D55E00")
facet_choices <- c("gene", "replicate")

box_defaults <- list(
  x.data = "cell_type",
  y.data = "log2_cpm",
  group.by = "condition",
  facet.by = facet_choices[1],
  stats.enabled = TRUE,
  stat.test = "wilcox.test",
  stat.p.adjust = "BH",
  stat.hide.ns = FALSE,
  axis.tickangle.x = -45,
  palette.colours = condition_colors
)

line_defaults <- list(
  x.value = "cell_type",
  y.value = "log2_cpm",
  group.by = "condition",
  plot.mode = "lines+markers",
  error.bar = TRUE,
  error.bar.type = "sem",
  palette.colours = condition_colors
)

ui <- fluidPage(
  useShinyjs(),
  tags$head(tags$style("#box-BoxPlot { min-height: 700px; }")),
  titlePanel("Example RNA-seq"),
  selectInput("facet_col", "Box plot facet column", choices = facet_choices),
  h3("Expression by cell type and condition"),
  fluidRow(
    column(4, plotthis_BoxPlotInputsUI("box", example_rnaseq, defaults = box_defaults)),
    column(8, plotthis_BoxPlotOutputUI("box"))
  ),
  h3("Mean expression by cell type (error bars: SEM)"),
  fluidRow(
    column(4, linePlotInputsUI("line", example_rnaseq, defaults = line_defaults)),
    column(8, linePlotOutputUI("line"))
  ),
  h3("Data"),
  p("Column filters apply to both plots."),
  dataFilterUI("filter")
)

server <- function(input, output, session) {
  filtered <- dataFilterServer("filter", reactive(example_rnaseq))

  # A reactive default updates the module's facet input without a second redraw.
  plotthis_BoxPlotServer(
    "box",
    filtered,
    hide.inputs = c("group.by", "facet.by"),
    hide.tabs = "Plotly",
    defaults = modifyList(box_defaults, list(facet.by = reactive(input$facet_col)))
  )

  linePlotServer(
    "line",
    filtered,
    hide.inputs = "group.by",
    hide.tabs = "Plotly",
    defaults = line_defaults
  )
}

shinyApp(ui, server)
