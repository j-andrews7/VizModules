---
name: vizmodules-app
description: Build or modify a Shiny app that uses plot modules from the R package VizModules (dittoViz_scatterPlot, dittoViz_yPlot, dittoViz_freqPlot, plotthis_BoxPlot/BarPlot/AreaPlot/DensityPlot/DotPlot/Histogram/SplitBarPlot, linePlot, piePlot, radarPlot, dumbbellPlot, parallelCoordinatesPlot, ComplexHeatmap_Heatmap). Use when adding a plot module to an app, setting defaults, hiding inputs or tabs, turning on the Stats tab, adding the dataFilter table or figure builder, using createModuleApp(), or exporting plot source data. To build a wrapper around a module use vizmodules-custom-module, and to add a module to the VizModules source use vizmodules-new-module.
license: MIT
---

# Using VizModules in a Shiny app

## The three functions

Every module has these functions, which share one `id`:

```r
<module>InputsUI(id, data, defaults = NULL, title = NULL, columns = 2)            # data: a data frame
<module>OutputUI(id, resizable = TRUE)
<module>Server(id, data, hide.inputs = NULL, hide.tabs = NULL, defaults = NULL)   # data: a reactive()
```

A complete app:

```r
library(shiny)
library(VizModules)

box_defaults <- list(x.data = "cell_type", y.data = "log2_cpm", group.by = "condition")

ui <- fluidPage(
    shinyjs::useShinyjs(),                                                         # required for hide.*
    sidebarLayout(
        sidebarPanel(plotthis_BoxPlotInputsUI("b", example_rnaseq, defaults = box_defaults)),
        mainPanel(plotthis_BoxPlotOutputUI("b"))
    )
)
server <- function(input, output, session) {
    plotthis_BoxPlotServer("b", data = reactive(example_rnaseq), defaults = box_defaults,
        hide.inputs = "group.by", hide.tabs = "Plotly")
}
shinyApp(ui, server)
```

For one module with file upload, a filterable table, and a dataset selector, use
`createModuleApp(inputs_ui_fn, output_ui_fn, server_fn, data_list, defaults, hide.inputs, hide.tabs, title)`.
It returns a whole app and includes `useShinyjs()`. Each `<module>App()` wraps it.

## Mistakes that give no error

1. **Wrong input ID.** The names in `defaults`, `hide.inputs`, and `hide.tabs` differ between modules
   (`x.data`, `x.by`, `x.value`, `var`), and unknown names are ignored. Look them up in
   `references/module-inventory.md` before writing any. For the rest, read the **Plot parameters and
   defaults** section of `?<module>InputsUI`.
2. **No `shinyjs::useShinyjs()` in the UI.** `hide.inputs` and `hide.tabs` then do nothing.
3. **`defaults` passed to only one function.** `InputsUI` sets the starting values, and `Server` uses
   them for Reset. Pass the same list to both.
4. **`stats.enabled = TRUE` with no brackets.** Non-significant results are hidden unless
   `stat.hide.ns = FALSE`.
5. **`main` in `defaults`.** No module has a title input. See `references/defaults-and-hiding.md`.

## `defaults`, `hide.inputs`, and `hide.tabs`

- Hidden controls keep their values and still affect the plot. To fix a setting, give it a default and
  hide its input.
- To have a control follow app state, use a `reactive()` as its default and build `InputsUI` in
  `renderUI()`. Do not call `update*Input()` on a module's inputs, which draws the plot twice.
- To set group colors, pass a named vector under the module's color key, such as
  `palette.colours = c(Healthy = "#0072B2", Disease = "red")`.

`references/defaults-and-hiding.md` has examples, category order (`x.order`), and hiding at runtime.

## Other pieces

- **Filter table**: `dataFilterUI(id)` and `filtered <- dataFilterServer(id, data)`. Pass `filtered` as the
  `data` of one or more modules. `hide.columns` removes columns from the table but not from the data.
- **Statistics**: `dittoViz_yPlot`, `plotthis_BoxPlot`, and `dittoViz_freqPlot` only. See
  `references/stats-tab.md`.
- **Downloads**: every module already has a Source Download button (HTML, SVG, PNG, and CSVs). For a
  separate button, or several plots in one file, see `references/source-data-export.md`. Do not write
  your own with `write.csv()` and `zip()`.
- **Figure builder**: `figureBuilderUI(id)` and `figureBuilderServer(id, data_list)`, or
  `figureBuilderApp()`.

## Two modules that differ

- **`ComplexHeatmap_Heatmap`** is not plotly, needs Bioconductor packages, and accepts a list of data
  frames.
- **`dittoViz_freqPlot`** plots how often each level of `var` occurs in each sample, not columns of the
  data.

Read their sections in `references/module-notes.md` before using either. That file also covers `linePlot`
error bars, and scatter plot marginals, point sizes, and trajectories.

## How modules behave

The facts below and the reference files cover most apps, so there is no need to read the source of a
module, which can be over 1,000 lines long.

- A reactive default changes the plot once, even when its control is hidden.
- Source Download is below the tabs, with Auto Update, Update, and Reset. `hide.tabs` does not affect it.
- Data can be filtered down to no rows. The plot then shows a message.
- `linePlot` summarizes for you: with error bars on, it draws the mean of Y for each x category and group.
- Colors set by name apply to those groups in every plot, whatever the order of the data.

## Checking your work

`scripts/check_app.R`, in this skill's directory, opens the app in headless Chrome. It reports each plot's
panels, traces, colors, and annotations, any errors, and what is hidden. Each `--set` changes an input,
then reports how many times each plot was drawn. It needs the chromote package and takes about 30
seconds:

```bash
Rscript <skill directory>/scripts/check_app.R app.R --set=facet_col=replicate --shot=app.png
```

Run it once the app is written, with every `--set` you need in one call. Do not write your own browser test
for what it already reports. Without chromote, source the file to confirm that it builds.
`shiny::testServer()` cannot render a plotly output, so a module's plot stops there without an error.

If a module does not offer something the user asked for, say so. Do not invent an argument.
