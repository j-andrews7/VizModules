# Building Custom Modules

A custom module, or wrapper, adds your own controls and data processing
to an existing VizModules module and keeps everything the original does.
This vignette builds one on top of the scatter plot, then covers the
other ways to extend a module.

In the figure below, the left side shows the steps every module runs,
and the right side shows where a wrapper can change them.

![The steps inside a VizModules module, the exported helper behind each,
and the points where a module can be
extended.](../reference/figures/vizmodules-module-anatomy.svg)

If you use a coding agent, the `vizmodules-custom-module` skill covers
the same material. Install it with
[`VizModules::use_vizmodules_skills()`](https://j-andrews7.github.io/VizModules/reference/use_vizmodules_skills.md);
see
[`vignette("quick-start", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/quick-start.md).

## A minimal wrapper

This module adds a checkbox that filters the data before it reaches the
scatter plot.

### The UI

``` r

library(VizModules)

minimalModuleUI <- function(id) {
    ns <- NS(id)
    tagList(
        checkboxInput(ns("filter_setosa"), "Setosa only", value = FALSE), # your input: ns()
        hr(),
        dittoViz_scatterPlotInputsUI(id, iris) # base module: plain id
    )
}

minimalModuleOutput <- function(id) {
    dittoViz_scatterPlotOutputUI(id)
}
```

### The server

``` r

minimalModuleServer <- function(id, data_reactive) {
    # Inside moduleServer(), where your own inputs are available.
    filtered_data <- moduleServer(id, function(input, output, session) {
        reactive({
            df <- req(data_reactive())
            if (isTRUE(input$filter_setosa)) {
                df <- df[df$Species == "setosa", ]
            }
            df
        })
    })

    # Outside moduleServer().
    dittoViz_scatterPlotServer(id, filtered_data)
}
```

### The app

``` r

ui <- fluidPage(
    shinyjs::useShinyjs(),
    sidebarLayout(
        sidebarPanel(minimalModuleUI("demo")),
        mainPanel(minimalModuleOutput("demo"))
    )
)

server <- function(input, output, session) {
    minimalModuleServer("demo", reactive(iris))
}

shinyApp(ui, server)
```

### Namespacing

Your wrapper and the base module use the same `id`, so each piece has to
be namespaced once:

| Piece | Where it goes |
|----|----|
| Your inputs, in the UI | `ns("name")` |
| The base module’s `*InputsUI()` and `*OutputUI()` | plain `id` |
| Your server code | inside `moduleServer(id, ...)` |
| The base module’s `*Server()` | outside [`moduleServer()`](https://rdrr.io/pkg/shiny/man/moduleServer.html), plain `id` |

If the base server is called inside
[`moduleServer()`](https://rdrr.io/pkg/shiny/man/moduleServer.html), it
looks for inputs named `demo-demo-x.by` when the UI made `demo-x.by`.
There is no error, and the controls do nothing. If your controls have no
effect, check this first.

## Presetting and hiding base controls

Take `defaults`, `hide.inputs`, and `hide.tabs` as arguments of your
wrapper and pass them on, so that apps using it can still set them. Use
[`union()`](https://rdrr.io/r/base/sets.html) to add to what the app
hides:

``` r

focusedModuleServer <- function(id, data_reactive, defaults = NULL,
                                hide.inputs = NULL, hide.tabs = NULL) {
    dittoViz_scatterPlotServer(
        id, data_reactive,
        defaults    = defaults,
        hide.inputs = union(hide.inputs, c("shape.by", "color.by")),
        hide.tabs   = hide.tabs
    )
}
```

`hide.inputs` and `hide.tabs` belong to the server function. The UI
function does not accept them.

## Setting base controls from your wrapper

To have a base control follow your wrapper’s state, pass a
[`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html) in
`defaults`:

``` r

colouredModuleUI <- function(id) {
    ns <- NS(id)
    tagList(
        checkboxInput(ns("by_species"), "Color by species", value = TRUE),
        # The value the reactive starts with.
        dittoViz_scatterPlotInputsUI(id, iris, defaults = list(color.by = "Species"))
    )
}

colouredModuleServer <- function(id, data_reactive) {
    colour_col <- moduleServer(id, function(input, output, session) {
        reactive(if (isTRUE(input$by_species)) "Species" else "")
    })

    dittoViz_scatterPlotServer(
        id, data_reactive,
        defaults = list(color.by = colour_col)
    )
}
```

The UI cannot use the reactive, which exists only in the server, so give
it the same starting value. Otherwise the first draw fails and is
repeated.

The plot is drawn once per change, and the user can still change the
control. Calling `update*Input()` on the base module’s inputs draws the
plot twice.

The name must be one of the module’s input IDs, or it is ignored without
a message. No module has an input called `main`, for example. The pie,
radar, and parallel coordinates modules take a title as `title.text`,
and in the others the user types a title onto the plot.
[`vignette("defaults-and-hiding", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/defaults-and-hiding.md)
has the details.

## Adding layers to the scatter plot

To draw something extra, such as a threshold label or the loading arrows
of a PCA, pass
[`dittoViz_scatterPlotServer()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_scatterPlotServer.md)
a `fig.fn`. This function receives the plotly figure and returns it with
your changes:

``` r

cutoffScatterInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    tagList(
        numericInput(ns("cutoff"), "Y Cutoff", value = NA),
        dittoViz_scatterPlotInputsUI(id, data, defaults = defaults)
    )
}

cutoffScatterServer <- function(id, data_reactive, defaults = NULL) {
    dittoViz_scatterPlotServer(
        id, data_reactive,
        defaults = defaults,
        fig.fn = function(fig, input, isolate_fn) {
            # Your inputs are on `input` too, as the wrapper shares the module's id.
            # isolate_fn() respects the module's Auto Update switch.
            cutoff <- isolate_fn(input$cutoff)
            if (is.null(cutoff) || is.na(cutoff)) {
                return(fig)
            }
            fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
                text = paste("Cutoff:", cutoff), showarrow = FALSE,
                xref = "paper", x = 1, xanchor = "right",
                yref = "y", y = cutoff, yanchor = "bottom"
            )))
            fig$x$layout$yaxis$title$text <- paste0(isolate_fn(input$y.by), " (cutoff ", cutoff, ")")
            fig
        }
    )
}
```

- Your additions appear in the plot and in the source download, and
  users can drag them.
- Add to `annotations` and `shapes` as above. Replacing them removes
  facet titles and line labels.
- Edit `fig$x$layout` directly. `plotly::layout()` can overwrite the
  module’s own settings.
- Use the coordinates of the plot as drawn. On a log10 axis, a cutoff is
  in log10 units.
  [`as_plotted()`](https://j-andrews7.github.io/VizModules/reference/as_plotted.md)
  converts data columns to the values drawn.

## Drawing your own plotly figure

The rest of this vignette is for modules that draw their own plot
instead of calling a base module’s server.

### Keeping manual edits

Users can drag titles, legends, and annotations, and the built-in
modules keep those changes when the plot is redrawn. Two functions add
this to your own plot:

``` r

customPlotServer <- function(id, data_reactive) {
    moduleServer(id, function(input, output, session) {
        plot_source <- session$ns("customplot")
        edit_store <- setup_manual_edits(input, session, plot_source)

        output$plot <- renderPlotly({
            fig <- build_my_plotly_figure(data_reactive(), input)
            finalize_manual_edits(fig, plot_source, edit_store, session) # must be last
        })
    })
}
```

[`finalize_manual_edits()`](https://j-andrews7.github.io/VizModules/reference/finalize_manual_edits.md)
must be the last call. When only the layout has changed, it sends the
new layout to the browser and stops the render there.

### Restyling without redrawing

Drawing a plot is slow compared with changing its fonts or gridlines.
The built-in modules separate the two:
[`cached_structure()`](https://j-andrews7.github.io/VizModules/reference/cached_structure.md)
draws the plot and caches it, and
[`apply_uniform_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_uniform_styling.md)
styles the cached copy.

``` r

customPlotServer <- function(id, data_reactive, defaults = NULL) {
    moduleServer(id, function(input, output, session) {
        params <- setup_reactive_defaults(defaults, input, session)
        plot_source <- session$ns("customplot")
        edit_store <- setup_manual_edits(input, session, plot_source)

        # Runs when the data, or an input it reads, changes.
        draw_plot <- function(isolate_fn) {
            p <- my_plot_function(data_reactive(), x = isolate_fn(input$x.by))
            list(fig = plotly::ggplotly(p))
        }
        base_plot <- cached_structure(draw_plot, input, session, data_reactive, params = params)

        # Runs when a styling input changes.
        generate_plot <- reactive({
            isolate_fn <- setup_auto_update_logic(input, params)
            apply_uniform_styling(base_plot()$fig, input, isolate_fn)
        })

        output$plot <- renderPlotly({
            fig <- apply_render_margins(generate_plot(), input)
            finalize_manual_edits(fig, plot_source, edit_store, session)
        })
    })
}
```

The drawing function must follow three rules. Breaking one gives an
outdated plot and no error:

1.  **Read every input as `isolate_fn(input$key)`.** This is how the
    cache knows which inputs matter. It does not recognize
    `isolate_fn(as.numeric(input$size))` or a plain `input$size`, so
    convert the value afterwards.
2.  **List any other reactive it reads in the `extra` argument**, such
    as a color store or debounced text. Reactives computed only from the
    data are already covered.
3.  **Do not show notifications or set reactive values in it.** They are
    skipped when the cached plot is used. Return what you need in the
    list instead.

### Shared helpers

The helpers used by the built-in modules are exported, so your package
can call them too:

``` r

extendedServer <- function(id, data, defaults = NULL, hide.inputs = NULL) {
    moduleServer(id, function(input, output, session) {
        # Waits for NULL data, and converts other types to a data frame.
        data <- require_data_frame(data)

        # Shows the facet title controls in place of the main title's when faceted.
        observe({
            toggle_facet_title_inputs(session, nz_value(input$facet.by), hidden = hide.inputs)
        })

        output$plot <- renderPlotly({
            # "", NA, and NULL all become NULL.
            facet.by <- blank_to_null(input$facet.by)
            # Keeps jittered points in place between redraws.
            with_stable_seed(build_my_plotly_figure(data(), facet.by = facet.by))
        })

        observeEvent(input$reset, {
            reset_group_colors(session, "palette.colours", defaults, groups(), default_palette_values)
            reset_plotly_inputs(session, defaults)
        })
    })
}
```

[`vignette("adding-a-new-module", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/adding-a-new-module.md)
lists them all, including the ready-made Axes, Legend, Lines, Plotly,
and Stats tabs.

## Updating your own inputs

**Text inputs.**
[`textInput()`](https://rdrr.io/pkg/shiny/man/textInput.html) reports
every keystroke, so the plot is redrawn for each character. Wrap it in
[`debounce()`](https://rdrr.io/pkg/shiny/man/debounce.html) to wait
until the user stops typing:

``` r

myModuleServer <- function(id, data) {
    filtered <- moduleServer(id, function(input, output, session) {
        # Create this once, outside any reactive.
        query <- debounce(reactive(input$query), 700)

        reactive({
            keep <- safe_eval_filter(query(), data())
            if (is.null(keep)) data() else data()[keep, , drop = FALSE]
        })
    })

    dittoViz_scatterPlotServer(id, filtered)
}
```

[`safe_eval_filter()`](https://j-andrews7.github.io/VizModules/reference/safe_eval_filter.md)
evaluates a filter typed by the user, and allows only a fixed set of
harmless operations. Never use `eval(parse())` on user input.

**Inputs you update from the server.** Call
`freezeReactiveValue(input, "name")` just before `update*Input()`, so
that the plot waits for the new value. This does not work for inputs
built in [`renderUI()`](https://rdrr.io/pkg/shiny/man/renderUI.html).
For those, see “Updating inputs from the server” in
[`vignette("adding-a-new-module", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/adding-a-new-module.md).

## Before you share a wrapper

- Document the columns or data structure it needs.
- Accept data as a
  [`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html).
- Put two copies in one app with different `id`s, and check that they do
  not affect each other.
