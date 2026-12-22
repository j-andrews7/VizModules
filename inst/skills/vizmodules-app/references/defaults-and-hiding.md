# Defaults and hiding

`createModuleApp()` and the `*App()` functions accept `defaults`, `hide.inputs`, and `hide.tabs`, and pass
them on. With no `data_list`, an `*App()` opens on a bundled example, and your `defaults` are added to
that example's own.

## Colors

Pass a vector named by group, under the module's color key (see `module-inventory.md`):

```r
defaults = list(palette.colours = c(Healthy = "#0072B2", Disease = "red"))
```

- Groups you leave out get a color from the default palette.
- Users can still change every color. Reset restores yours.
- There is no `manual.colors` argument.
- Plots with no groups use a single color: `single.point.color` (scatter), or `single.fill.color` (area,
  density, histogram).

## Category order

`plotthis_BarPlot`, `plotthis_BoxPlot`, `dittoViz_yPlot`, and `dittoViz_freqPlot` take `x.order`:

```r
defaults = list(x.data = "department", y.data = "salary", x.order = c("Sales", "HR"))
```

- Name only the categories to move to the front. The rest follow in their usual order.
- Use this in place of reordering factor levels, as the brackets follow it too.
- It has no effect on a numeric column, or one with more than 20 levels.
- In `plotthis_BoxPlot`, `sort_x` (such as `"median(salary)"`) takes priority over it.

## Following app state

```r
server <- function(input, output, session) {
    plot_defaults <- list(x.by = "wt", y.by = "mpg", color.by = reactive(input$colour_col))

    output$controls <- renderUI({
        dittoViz_scatterPlotInputsUI("p", mtcars, defaults = plot_defaults)
    })
    dittoViz_scatterPlotServer("p", data = reactive(mtcars), defaults = plot_defaults)
}
```

- The plot is drawn once per change, and the user can still change the control.
- A change in the reactive replaces the user's choice. Reset restores the reactive's current value.
- Only `reactive()` and `reactiveVal()` work. A plain function is treated as a value.
- The scatter plot's `custom.models` does not support it.
- It works for hidden inputs too, which ties a setting to app state with no control shown.

## Titles

No module has an input for the main title, so `defaults = list(main = ...)` does nothing. Users can type a
title onto the plot, and it is kept when the plot is redrawn. `piePlot`, `radarPlot`, and
`parallelCoordinatesPlot` also accept a starting title as the `title.text` default.

## Hiding at runtime

In a wrapper module's server, use `hide_input(session, ids)` and `show_input(session, ids)`.
`shinyjs::hide()` leaves an empty space. Show only `setdiff(ids, hide.inputs)`, so that inputs the app
hid stay hidden.
