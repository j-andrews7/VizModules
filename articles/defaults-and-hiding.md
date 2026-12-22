# Defaults and Hiding Controls

Three arguments control what a module starts with and what its users can
change:

| Argument | Pass it to | Effect |
|----|----|----|
| `defaults` | `*InputsUI()` and `*Server()` | Sets the starting value of each control |
| `hide.inputs` | `*Server()` | Hides single controls |
| `hide.tabs` | `*Server()` | Hides whole tabs of controls |

[`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
and the `*App()` functions take all three and pass them on.

## Setting defaults

`defaults` is a named list. Each name is an input ID, and each value is
what that control starts at.

``` r

library(VizModules)

scatter_defaults <- list(
    x.by     = "wt",
    y.by     = "mpg",
    color.by = "cyl",
    size     = 3,
    best.fit = TRUE
)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    sidebarLayout(
        sidebarPanel(
            dittoViz_scatterPlotInputsUI("p", mtcars, defaults = scatter_defaults)
        ),
        mainPanel(dittoViz_scatterPlotOutputUI("p"))
    )
)

server <- function(input, output, session) {
    dittoViz_scatterPlotServer("p", data = reactive(mtcars), defaults = scatter_defaults)
}

shinyApp(ui, server)
```

Pass the same list to both functions. The UI function uses it for the
starting values, and the server function uses it when the user clicks
**Reset**. A fixed value given only to the server does not appear until
then.

### Finding input IDs

The **Plot parameters and defaults** section of each `*InputsUI()` help
page, such as
[`?dittoViz_scatterPlotInputsUI`](https://j-andrews7.github.io/VizModules/reference/dittoViz_scatterPlotInputsUI.md),
lists every input with its label and default. The controls on the Axes,
Legend, Lines, and Plotly tabs are the same in most modules, and are
described in
[`?uniform_axes_inputs_ui`](https://j-andrews7.github.io/VizModules/reference/uniform_axes_inputs_ui.md),
[`?uniform_legend_inputs_ui`](https://j-andrews7.github.io/VizModules/reference/uniform_legend_inputs_ui.md),
[`?uniform_lines_inputs_ui`](https://j-andrews7.github.io/VizModules/reference/uniform_lines_inputs_ui.md),
and
[`?uniform_plotly_inputs_ui`](https://j-andrews7.github.io/VizModules/reference/uniform_plotly_inputs_ui.md).

A misspelled ID, or a value of the wrong type, is ignored without a
message and the module uses its own default. If a default has no effect,
check the ID first.

### Category order

`BarPlot`, `BoxPlot`, `freqPlot`, and `yPlot` take an `x.order` default,
which lists the x-axis categories in the order to draw them:

``` r

plotthis_BoxPlotApp(
    data_list = list("demographics" = example_demographics),
    defaults = list(x.data = "department", y.data = "salary", x.order = c("Sales", "HR"))
)
```

Categories you leave out follow in their usual order. Users can drag
them into a different order in the **X Order** (or **Group Order**)
control, and **Reset** restores yours.

### Defaults in the example apps

With no `data_list`, an `*App()` opens on the example shown in the
gallery, and your `defaults` are added to the example’s own. This opens
the gallery’s box plot without its significance brackets:

``` r

plotthis_BoxPlotApp(defaults = list(stats.enabled = FALSE))
```

With a `data_list`, only your `defaults` are used:

``` r

plotthis_BoxPlotApp(
    data_list = list("iris" = example_iris),
    defaults = list(
        x.data     = "Species",
        y.data     = "Sepal.Length",
        add.points = TRUE,
        pt.size    = 2
    )
)
```

## Reactive defaults

To make a control follow another part of your app, give its default as a
[`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html) or
[`reactiveVal()`](https://rdrr.io/pkg/shiny/man/reactiveVal.html). Here
the plot’s color column follows a selector outside the module:

``` r

library(VizModules)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    selectInput("colour_col", "Color by", choices = c("cyl", "gear", "carb")),
    sidebarLayout(
        sidebarPanel(uiOutput("controls")),
        mainPanel(dittoViz_scatterPlotOutputUI("p"))
    )
)

server <- function(input, output, session) {
    plot_defaults <- list(
        x.by = "wt",
        y.by = "mpg",
        color.by = reactive(input$colour_col)
    )

    output$controls <- renderUI({
        dittoViz_scatterPlotInputsUI("p", mtcars, defaults = plot_defaults)
    })

    dittoViz_scatterPlotServer("p", data = reactive(mtcars), defaults = plot_defaults)
}

shinyApp(ui, server)
```

The controls are built in
[`renderUI()`](https://rdrr.io/pkg/shiny/man/renderUI.html) because the
reactive exists only inside the server. They are not rebuilt when it
changes.

How it behaves:

- The plot is drawn once for each change.
- The user can still change the control. The next change to your
  reactive replaces their choice.
- **Reset** restores the reactive’s current value.
- A plain function is treated as a value and is not called. Use
  [`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html) or
  [`reactiveVal()`](https://rdrr.io/pkg/shiny/man/reactiveVal.html).
- The scatter plot’s `custom.models` input does not support reactive
  defaults.

Avoid calling `updateSelectInput(session, "p-color.by", ...)` from your
app instead. The new value has to travel to the browser and back, so the
plot is drawn twice: first with the old value, then with the new one.

## Hiding controls

List the input IDs to hide in `hide.inputs`, and the tab names in
`hide.tabs`:

``` r

server <- function(input, output, session) {
    dittoViz_scatterPlotServer(
        "p",
        data        = reactive(mtcars),
        defaults    = scatter_defaults,
        hide.inputs = c("shape.by", "plot.order", "opacity"),
        hide.tabs   = c("Plotly", "Trajectory")
    )
}
```

Hidden controls keep their values and still affect the plot. The
remaining controls move up to fill the gap.

**Your UI must include
[`shinyjs::useShinyjs()`](https://rdrr.io/pkg/shinyjs/man/useShinyjs.html)**,
as in the examples above. Without it nothing is hidden, and there is no
error.
[`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
and the `*App()` functions include it for you.

### Fixing a value

To fix a setting so that users cannot change it, give it a default and
hide its control. In this app the boxes are always split by condition:

``` r

box_defaults <- list(
    x.data   = "cell_type",
    y.data   = "log2_cpm",
    group.by = "condition"
)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    sidebarLayout(
        sidebarPanel(plotthis_BoxPlotInputsUI("b", example_rnaseq, defaults = box_defaults)),
        mainPanel(plotthis_BoxPlotOutputUI("b"))
    )
)

server <- function(input, output, session) {
    plotthis_BoxPlotServer(
        "b",
        data        = reactive(example_rnaseq),
        defaults    = box_defaults,
        hide.inputs = "group.by",
        hide.tabs   = c("Plotly", "Lines")
    )
}

shinyApp(ui, server)
```

This also works with a reactive default, which ties the setting to your
app with no control for the user to change.

### Tab names

Use the names shown on the module’s tabs. These appear in most modules:

| Tab        | Contents                                            |
|------------|-----------------------------------------------------|
| `"Data"`   | Columns to plot, color by, and group by             |
| `"Facet"`  | Facet column, rows and columns, scales, and spacing |
| `"Legend"` | Legend visibility, fonts, and text sizes            |
| `"Axes"`   | Titles, fonts, gridlines, and ticks                 |
| `"Lines"`  | Horizontal, vertical, and diagonal reference lines  |
| `"Plotly"` | Image download format, margins, and drawn shapes    |

## Hiding controls while the app runs

In a module that wraps another one (see
[`vignette("custom-modules", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/custom-modules.md)),
use
[`hide_input()`](https://j-andrews7.github.io/VizModules/reference/hide_input.md)
and
[`show_input()`](https://j-andrews7.github.io/VizModules/reference/show_input.md)
to change what is visible as other inputs change. This shows the facet
row and column inputs only while a facet column is chosen:

``` r

myModuleServer <- function(id, data_reactive, hide.inputs = NULL) {
    moduleServer(id, function(input, output, session) {
        observe({
            facet_inputs <- c("split.nrow", "split.ncol")
            if (nz_value(input$split.by)) {
                # Leave hidden anything the app asked to hide.
                show_input(session, setdiff(facet_inputs, hide.inputs))
            } else {
                hide_input(session, facet_inputs)
            }
        })
    })

    dittoViz_scatterPlotServer(id, data_reactive, hide.inputs = hide.inputs)
}
```

[`nz_value()`](https://j-andrews7.github.io/VizModules/reference/nz_value.md)
returns `TRUE` for a non-empty string, and is safe to use on an input
that has no value yet.
[`shinyjs::hide()`](https://rdrr.io/pkg/shinyjs/man/visibilityFuncs.html)
also hides an input, but leaves an empty space in the layout.
