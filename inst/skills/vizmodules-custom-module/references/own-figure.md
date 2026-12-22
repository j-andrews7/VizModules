# Drawing your own plotly figure

A wrapper that calls a base module's server already has everything here. Use this for a module that draws
its own plot.

```r
customPlotServer <- function(id, data, defaults = NULL) {
    moduleServer(id, function(input, output, session) {
        params <- setup_reactive_defaults(defaults, input, session)   # first
        plot_source <- session$ns("customplot")                       # unique to this instance
        edit_store <- setup_manual_edits(input, session, plot_source)

        # Draws the plot. Cached, and runs again only when something it reads changes.
        draw_plot <- function(isolate_fn) {
            p <- my_plot_function(data(), x = isolate_fn(input$x.by))
            list(fig = plotly::ggplotly(p))
        }
        base_plot <- cached_structure(draw_plot, input, session, data, params = params)

        # Applies titles, fonts, axes, reference lines, and legend settings.
        generate_plot <- reactive({
            isolate_fn <- setup_auto_update_logic(input, params)
            apply_uniform_styling(base_plot()$fig, input, isolate_fn)
        })

        output$plot <- renderPlotly({
            fig <- apply_render_margins(generate_plot(), input)
            finalize_manual_edits(fig, plot_source, edit_store, session)   # last
        })

        observeEvent(input$reset, reset_manual_edits(edit_store))
    })
}
```

## Rules for the drawing function

Breaking one gives an outdated plot and no error.

1. Read every input as exactly `isolate_fn(input$key)`. Convert outside: `as.numeric(isolate_fn(input$size))`.
2. List every other reactive it reads in `extra`, as in `extra = function() list(palette_store())`.
3. Do not show notifications or set reactive values in it. Return what you need in the list.

## Manual edits

`setup_manual_edits()` records what the user drags or retypes (titles, legend, annotations, colorbar), and
`finalize_manual_edits()` restores it after each redraw. It must be the last call in `renderPlotly()`, and its
result must be returned. When only the layout has changed, it sends the new layout and ends the render.

They also work without the caching above: call `finalize_manual_edits()` on any plotly figure.

## Useful additions

- `auto_webgl(fig)`, with `webgl_input(ns)` in the UI, speeds up plots with many points. Use
  `overlays = TRUE` if lines must stay on top.
- `split_color_shape_legend()` gives a ggplotly figure separate color and shape legends.
- `with_stable_seed(expr)` keeps jittered points in place between redraws.
- `require_data_frame(data)`, `blank_to_null(x)`, and `na_to_null(x)` handle missing data and empty inputs.
- The Axes, Legend, Lines, Plotly, and Stats tabs are available as `uniform_*_inputs_ui(ns, defaults)`, each
  with a `reset_*_inputs()` function.
