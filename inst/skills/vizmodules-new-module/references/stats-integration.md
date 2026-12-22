# Adding a Stats tab

For modules that compare a numeric Y between categories on X. `plotthis_BoxPlotServer()` is a complete
example.

## UI

```r
"Stats" = uniform_stats_inputs_ui(ns, defaults),
```

## Drawing function

Run the tests, draw the brackets, and return the table with the figure:

```r
stats_df <- NULL
if (isTRUE(isolate_fn(input$stats.enabled))) {
    groups <- unique(as.character(df[[group.by %||% x.col]]))
    stats_df <- compute_pairwise_stats(
        df = df, x = x.col, y = y.col,
        pairs = parse_pair_strings(isolate_fn(input$stat.pairs), levels = groups),
        test = isolate_fn(input$stat.test),
        p.adjust.method = isolate_fn(input$stat.p.adjust),
        paired = isolate_fn(input$stat.paired),
        group.by = group.by, facet.by = facet.by,
        per.facet = isolate_fn(input$stat.per.facet),
        sig.threshold = isolate_fn(input$stat.sig.threshold)
    )
    stat_result <- create_stat_annotations(
        stats_df, fig, df, x.col, y.col,
        display = isolate_fn(input$stat.display),
        hide.ns = isolate_fn(input$stat.hide.ns),
        sig.threshold = isolate_fn(input$stat.sig.threshold),
        line.color = isolate_fn(input$stat.line.color),
        line.width = isolate_fn(input$stat.line.width),
        bracket.style = isolate_fn(input$stat.bracket.style),
        step.increase = isolate_fn(input$stat.step.increase),
        text.bump = isolate_fn(input$stat.text.bump),
        bracket.inset = isolate_fn(input$stat.bracket.inset),
        group.by = group.by, facet.by = facet.by,
        free.y = isTRUE(isolate_fn(input$facet.scale) %in% c("free", "free_y"))
    )
    fig <- apply_stat_annotations(fig, stat_result, y.min = y.limits$min, y.max = y.limits$max)
}
list(fig = fig, facet.by = facet.by, stats = stats_df)
```

Do not store the table in a `reactiveVal()`. That is skipped when the cached plot is used.

**Give every function the same `df`, holding the values as plotted.** If the plot transforms or summarizes a
column, do the same to `df` first with `as_plotted()`. If the categories are reordered, reorder them in `df`
with `apply_level_order()`, not with an argument of the plotting function. Otherwise the brackets are drawn
at the wrong height or over the wrong groups.

## Rest of the server

Source download:

```r
collect_source_data(
    plot_reactive   = generate_<OUTPUTID>,
    stats_reactive  = reactive(base_<OUTPUTID>()$stats),
    inputs_reactive = AllInputs()
)
```

Comparison choices:

```r
observeEvent(list(input$x.data, input$group.by, data()), {
    pairs <- generate_pair_strings(data(), req(input$x.data), group.by = blank_to_null(input$group.by))
    if (length(pairs) > 0) {
        freezeReactiveValue(input, "stat.pairs")
        update_viz_select(session, "stat.pairs",
            choices = c("", pairs), selected = default_stat_pairs(defaults, pairs))
    }
}, priority = 998)
```

Room for the brackets, as an argument to `.setup_fitted_range()`:

```r
headroom = function() {
    if (!isTRUE(input$stats.enabled)) return(NULL)
    stat_bracket_headroom(
        df = data(), x = input$x.data, y = input$y.data,      # the values as plotted
        group.by = blank_to_null(input$group.by), facet.by = blank_to_null(input$facet.by),
        per.facet = isTRUE(input$stat.per.facet), input = input
    )
}
```

Reset: `reset_stats_inputs(session, defaults, pairs)`.

## Special cases

- **Values along the x-axis**, as in a rotated plot: run the tests and return the table, but draw no
  brackets. Tell the user with a note (`.brackets_skipped_note()`).
- **Separate y scales for each facet**: use `free.y = TRUE` as above, return `NULL` from `headroom`, and do not
  give the plot one set of limits for all panels.

## Test

`expect_brackets_within_axes()` in `tests/testthat/helper-overlays.R` checks a built figure. Test with
facets, groups, reordered categories, and a transformed Y if the module supports them.
