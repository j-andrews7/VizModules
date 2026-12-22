# Filtering Data with the dataFilter Module

The `dataFilter` module shows a table with a filter above each column,
and returns the rows that pass the filters as a reactive. Give that
reactive to a plot module, and the plot shows only those rows.

[`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
and the `*App()` functions already include this table. Use the module
directly to arrange the page yourself, or to filter several plots with
one table.

## Filter one plot

``` r

library(VizModules)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    plotthis_BarPlotOutputUI("bar"),
    dataFilterUI("filter"),
    plotthis_BarPlotInputsUI("bar", example_bar)
)

server <- function(input, output, session) {
    filtered <- dataFilterServer("filter", reactive(example_bar))
    plotthis_BarPlotServer("bar", data = filtered)
}

if (interactive()) shinyApp(ui, server)
```

[`dataFilterUI()`](https://j-andrews7.github.io/VizModules/reference/dataFilterUI.md)
and
[`dataFilterServer()`](https://j-andrews7.github.io/VizModules/reference/dataFilterServer.md)
share one `id` (`"filter"`), and the three bar plot functions share
another (`"bar"`).

## Filter several plots with one table

Give the same reactive to each plot’s server:

``` r

library(VizModules)

ui <- fluidPage(
    shinyjs::useShinyjs(),
    fluidRow(
        column(6, plotthis_BarPlotOutputUI("bar")),
        column(6, plotthis_BoxPlotOutputUI("box"))
    ),
    dataFilterUI("filter"),
    fluidRow(
        column(6, plotthis_BarPlotInputsUI("bar", example_bar)),
        column(6, plotthis_BoxPlotInputsUI("box", example_bar))
    )
)

server <- function(input, output, session) {
    filtered <- dataFilterServer("filter", reactive(example_bar))

    plotthis_BarPlotServer("bar", data = filtered)
    plotthis_BoxPlotServer("box", data = filtered)
}

if (interactive()) shinyApp(ui, server)
```

## Hide columns

Use `hide.columns` to leave columns, and their filters, out of the
table:

``` r

server <- function(input, output, session) {
    filtered <- dataFilterServer("filter", reactive(example_sales),
        hide.columns = c("sale_id", "profit"),
        col.visibility = TRUE
    )
}
```

Hidden columns are still in the returned data, so a plot can use them.
`col.visibility = TRUE` adds a **Columns** button that lets users show
or hide any column, including the ones you hid.

## Arguments

| Argument | Default | Purpose |
|----|----|----|
| `id` |  | Module id, the same as in [`dataFilterUI()`](https://j-andrews7.github.io/VizModules/reference/dataFilterUI.md) |
| `data` |  | A reactive that returns the data frame to filter |
| `factor.char.cols` | `TRUE` | Convert character columns to factors, which gives them a drop-down filter instead of a search box |
| `page.length` | `10` | Rows per page |
| `col.visibility` | `FALSE` | Add the **Columns** button |
| `hide.columns` | `NULL` | Names or positions of columns to hide at first |
| `filter.max.options` | `50` | Most choices listed at once in a drop-down filter; typing searches the rest |

Factor levels with no remaining rows are dropped from the returned data,
so they do not appear in legends or on axes.

## Column positions in your own tables

DataTables options refer to columns by position, starting from zero.
[`resolve_column_targets()`](https://j-andrews7.github.io/VizModules/reference/resolve_column_targets.md)
converts column names to those positions for use in any
[DT](https://rstudio.github.io/DT/) table:

``` r

DT::datatable(
    example_sales,
    rownames = FALSE,
    options = list(
        columnDefs = list(list(
            visible = FALSE,
            targets = resolve_column_targets(example_sales, c("sale_id", "profit"))
        ))
    )
)
```

If your table shows row names, pass `rownames = TRUE`, which shifts each
position by one.
