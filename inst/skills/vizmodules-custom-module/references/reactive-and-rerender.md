# Preventing double drawing

When the server changes an input, the value goes to the browser and back, so the plot is drawn with the old
value and again with the new one. The fix depends on who changes which input.

| Situation | Use |
|---|---|
| An app or wrapper controls a module's input | A `reactive()` in `defaults` |
| A module updates its own input | `freezeReactiveValue()` |
| A module updates an input built in `renderUI()` | A value kept on the server |
| A module sets its axis limits | `setup_axis_range()` |

## `freezeReactiveValue()`

```r
if (length(pairs) > 0) {
    freezeReactiveValue(input, "stat.pairs")
    update_viz_select(session, "stat.pairs", choices = c("", pairs), selected = "")
}
```

- Freeze only when an update will follow. A frozen input that is never updated leaves the plot waiting.
- Read the frozen input before drawing starts. Otherwise the drawn plot is thrown away.
- Do not put a general `tryCatch()` around `renderPlotly()`. It catches Shiny's pause and leaves a blank plot.
- The Reset observer does not need it.

## Color pickers

A picker built in `renderUI()` cannot be frozen. Keep its colors on the server:

```r
palette_store <- setup_group_colors(
    input, "palette.colours", palette_groups, default_palette_values, defaults, params
)

output$palette.selection <- renderUI({
    groups <- req(palette_groups())
    initial_colors <- isolate(resolve_palette(
        groups, input$palette.colours, default_palette_values,
        default_group_colors(defaults, "palette.colours")
    ))
    palette_store(initial_colors)
    multiColorPicker(session$ns("palette.colours"), groups = groups, colors = initial_colors, compact = TRUE)
})
```

In the plot, read `isolate_fn(palette_store())` and not the input. For any other input built in `renderUI()`,
work out its value on the server, keep it in a `reactiveVal()`, and read that.

## Axis limits

```r
y_range_store <- setup_axis_range(input, session, min_key = "y.min", max_key = "y.max", params = params)

observeEvent(list(input$y.data, data()), {
    values <- data()[[input$y.data]]                   # as plotted, after any transformation
    values <- values[is.finite(values)]
    if (length(values) > 0) {
        y_range <- list(min = min(values), max = max(values) + abs(max(values)) * 0.1)
        y_range_store(y_range)
        updateNumericInput(session, "y.min", value = y_range$min)
        updateNumericInput(session, "y.max", value = y_range$max)
    }
}, priority = 999)                                     # before the plot is drawn
```

In the plot, read `isolate_fn(y_range_store())`. Set the store wherever you update the inputs, including on
Reset.

If the plot has significance brackets, pass a `headroom` function that returns the height they need, from
`stat_bracket_y_max()`. The upper limit is raised to fit. Pass the limits to `apply_stat_annotations()` as
`y.min` and `y.max`.
