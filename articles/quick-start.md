# Quick Start with VizModules

## See the modules

The [hosted
gallery](https://j-andrews7-VizModules.share.connect.posit.cloud/) shows
every module on an example dataset with its main features switched on.
To run it locally:

``` r

library(VizModules)
moduleGalleryApp()
```

The **Overview** tab lists the modules, and the **Figure Builder** tab
combines several plots into one multi-panel figure. Each module also has
its own app, such as
[`plotthis_BoxPlotApp()`](https://j-andrews7.github.io/VizModules/reference/plotthis_BoxPlotApp.md),
which opens on the same example as its gallery tab.

## Add a module to your app

Every module has three functions that share an `id`:

- `*InputsUI()` draws the controls. It takes a data frame.
- `*OutputUI()` draws the plot.
- `*Server()` connects them. It takes a
  [`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html) that
  returns a data frame.

``` r

library(VizModules)

cars_defaults <- list(x.by = "wt", y.by = "mpg", color.by = "cyl")

ui <- fluidPage(
    shinyjs::useShinyjs(),
    sidebarLayout(
        sidebarPanel(
            dittoViz_scatterPlotInputsUI("cars", mtcars, defaults = cars_defaults)
        ),
        mainPanel(dittoViz_scatterPlotOutputUI("cars"))
    )
)

server <- function(input, output, session) {
    dittoViz_scatterPlotServer("cars", data = reactive(mtcars), defaults = cars_defaults)
}

shinyApp(ui, server)
```

Two details are easy to miss, and neither gives an error:

- **Include
  [`shinyjs::useShinyjs()`](https://rdrr.io/pkg/shinyjs/man/useShinyjs.html)
  in the UI.** The modules use it to show and hide controls. Without it,
  `hide.inputs` and `hide.tabs` have no effect.
- **Pass the same `defaults` to both functions.** `*InputsUI()` sets the
  starting values, and `*Server()` uses them when the user clicks
  **Reset**.

## Set defaults and hide controls

`defaults` is a named list of input IDs and starting values.
`hide.inputs` and `hide.tabs` are arguments of the server function, and
remove single controls or whole tabs:

``` r

server <- function(input, output, session) {
    dittoViz_scatterPlotServer(
        "cars",
        data = reactive(mtcars),
        defaults = cars_defaults,
        hide.inputs = c("split.by", "shape.by"),
        hide.tabs = "Plotly"
    )
}
```

A hidden control keeps its value and still affects the plot.

A default can also be a
[`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html), so that a
control follows another part of your app. See
[`vignette("defaults-and-hiding", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/defaults-and-hiding.md).

## Find the available inputs

The help page of each `*InputsUI()` function, such as
[`?dittoViz_scatterPlotInputsUI`](https://j-andrews7.github.io/VizModules/reference/dittoViz_scatterPlotInputsUI.md),
lists:

- the arguments of the plotting function that have a control, with their
  labels and defaults,
- the arguments that do not, and why, and
- the controls the module adds, such as axis styling and reference
  lines.

Input IDs differ between modules. The x-axis column is `x.by` for the
scatter plot, `x.data` for the box plot, and `x.value` for the line
plot. An ID that a module does not recognize is ignored without a
message, so check the help page if a default has no effect.

## Build an app around one module

[`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
returns a complete app for any module, with file upload, a filterable
data table, and a dataset selector:

``` r

library(VizModules)

app <- createModuleApp(
    inputs_ui_fn = plotthis_BarPlotInputsUI,
    output_ui_fn = plotthis_BarPlotOutputUI,
    server_fn    = plotthis_BarPlotServer,
    data_list    = list("cars" = example_mtcars),
    title        = "My Bar Plot"
)
if (interactive()) runApp(app)
```

The `*App()` functions are short wrappers around
[`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md).
It also accepts modules you write yourself, which makes it a quick way
to test them.

## Download a plot and its data

Every module has a **Source Download** button. It saves a `.zip` with
the interactive plot as HTML, an SVG and a PNG of the plot as it appears
on screen, and CSVs of the plotted data, the statistics, and the input
values.

Each module’s server also returns this information as a reactive, so you
can add a download button elsewhere in your app or combine several plots
in one archive.

To offer the same download for a plotly figure you made yourself, use
[`collect_source_data()`](https://j-andrews7.github.io/VizModules/reference/collect_source_data.md)
and
[`create_source_download_handler()`](https://j-andrews7.github.io/VizModules/reference/create_source_download_handler.md):

``` r

library(shiny)
library(plotly)
library(VizModules)

ui <- fluidPage(
    plotlyOutput("plot"),
    downloadButton("download_summary", "Download Summary")
)

server <- function(input, output, session) {
    plot_reactive <- reactive({
        plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
    })
    # Optional: a table of statistics to include.
    stats_reactive <- reactive({
        data.frame(
            metric = c("mean_mpg", "sd_mpg"),
            value  = c(mean(mtcars$mpg), sd(mtcars$mpg))
        )
    })

    output$plot <- renderPlotly(plot_reactive())

    output$download_summary <- create_source_download_handler(
        data_list = reactive(collect_source_data(
            plot_reactive   = plot_reactive,
            stats_reactive  = stats_reactive,
            inputs_reactive = reactive(reactiveValuesToList(input))
        )),
        filename_base = "my_plot_summary"
    )
}

shinyApp(ui, server)
```

This archive has the HTML and CSV files but no images, which are
captured only for plots inside a module. See
[`?create_source_download_handler`](https://j-andrews7.github.io/VizModules/reference/create_source_download_handler.md)
for how to supply your own. The HTML file requires
[pandoc](https://pandoc.org), which RStudio includes.

## Work with an AI coding agent

VizModules includes three [Agent Skills](https://agentskills.io), which
are instruction files that coding agents such as Claude Code, GitHub
Copilot, and OpenAI Codex read when a task calls for them. Install them
into your project with one of:

``` r

VizModules::use_vizmodules_skills(".")                      # .agents/skills/ (Codex, Copilot)
VizModules::use_vizmodules_skills(".", client = "copilot")  # .github/skills/ (Copilot)
VizModules::use_vizmodules_skills(".", client = "claude")   # .claude/skills/ (Claude Code)
```

| Skill | Task | Matching vignette |
|----|----|----|
| `vizmodules-app` | Use modules in an app | This one, and `defaults-and-hiding` |
| `vizmodules-custom-module` | Build a module on top of an existing one | `custom-modules` |
| `vizmodules-new-module` | Add a module to this package | `adding-a-new-module` |

Restart the agent after installing them.
