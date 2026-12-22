---
name: vizmodules-custom-module
description: Build a custom Shiny module on top of a plot module from the R package VizModules, in your own app or package. Use when wrapping, extending, or combining VizModules modules - adding your own inputs, filtering or transforming data before it is plotted, controlling a base module's inputs, adding layers to its figure, adding a model type with register_model_backend(), using multiColorPicker(), multiDynamicInput(), or level_order_input(), or keeping users' manual edits on your own plotly figure. To add a module to the VizModules source use vizmodules-new-module, and to use existing modules in an app use vizmodules-app.
license: MIT
---

# Building on a VizModules module

## The pattern

```r
myModuleUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    tagList(
        checkboxInput(ns("filter_setosa"), "Setosa only"),                # your input: ns()
        dittoViz_scatterPlotInputsUI(id, data, defaults = defaults)       # base module: plain id
    )
}

myModuleOutput <- function(id) dittoViz_scatterPlotOutputUI(id)           # plain id

myModuleServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    # Your code goes inside moduleServer(), where your inputs are available.
    filtered <- moduleServer(id, function(input, output, session) {
        reactive({
            df <- req(data())
            if (isTRUE(input$filter_setosa)) df <- df[df$Species == "setosa", ]
            df
        })
    })

    # The base server goes outside moduleServer().
    dittoViz_scatterPlotServer(id, filtered, defaults = defaults,
        hide.inputs = hide.inputs, hide.tabs = union(hide.tabs, "Plotly"))
}
```

If the base server is called inside `moduleServer()`, it looks for `id-id-x.by` when the UI made `id-x.by`.
There is no error, and the controls do nothing. When inputs have no effect, check this first.

- `hide.inputs` and `hide.tabs` are arguments of the server. Passing them to the UI is an error.
- Use `union()` to add to what the app hides, as above.
- The app's UI needs `shinyjs::useShinyjs()`, or nothing is hidden.
- The base server returns its source data as a reactive. Return it from your server if apps need it for
  downloads.

## Common tasks

**Control a base input from your wrapper.** Pass a `reactive()` in `defaults`. The plot is drawn once per
change and the user can still edit the control. `update*Input()` draws it twice.

```r
# UI: give the base module the value the reactive starts with
dittoViz_scatterPlotInputsUI(id, data, defaults = list(color.by = "Species"))

# Server
colour_col <- moduleServer(id, function(input, output, session) {
    reactive(if (isTRUE(input$by_species)) "Species" else "")
})
dittoViz_scatterPlotServer(id, data, defaults = list(color.by = colour_col))
```

The name must be one of the module's input IDs, or it is ignored without a message. They differ between
modules, so look them up in the `vizmodules-app` skill's `references/module-inventory.md`, or in
`?<module>InputsUI`. No module has an input called `main`.

**Add layers to the scatter plot.** Pass `fig.fn = function(fig, input, isolate_fn) fig` to
`dittoViz_scatterPlotServer()`. It receives the built figure, and what it adds also appears in downloads.

- Read your inputs as `isolate_fn(input$key)`. They are on `input` because the wrapper shares the `id`.
- Add to `fig$x$layout$annotations` and `fig$x$layout$shapes`. Replacing them removes facet titles and
  line labels.
- Edit `fig$x$layout` directly, not with `plotly::layout()`.
- Use the units of the plotted axis, which are log10 units on a log10 axis.
- To span the plot, use `xref = "x domain"`. `"paper"` also covers the marginal plots.

**Filter with typed text.** Use `safe_eval_filter(text, data)`, which returns a logical vector, or `NULL` if
the text is empty or not allowed. Never use `eval(parse())`. `textInput()` reports every keystroke, so
debounce it, once, outside any reactive:

```r
query <- debounce(reactive(input$query), 700)
```

**Update your own input from the server.** Call `freezeReactiveValue(input, "key")` just before
`update*Input()`, and only when the update will happen. For inputs built in `renderUI()`, read
`references/reactive-and-rerender.md`.

**Show or hide inputs as others change.** Use `hide_input(session, ids)` and
`show_input(session, setdiff(ids, hide.inputs))`.

**Use a test for "is this input set?"** `nz_value(input$key)` is safe when the input has no value yet.
`nzchar(NULL)` is not.

## Other references

| Task | Read |
|---|---|
| Draw your own plotly figure, and keep it fast and editable | `references/own-figure.md` |
| Color pickers, repeating rows, category order, or a new input | `references/custom-inputs.md` |
| Add a model type to the scatter plot's fitted lines | `references/model-backends.md` |
| A plot that is drawn twice | `references/reactive-and-rerender.md` |

## How base modules behave

There is no need to read a base module's source for most wrappers. These are the usual questions:

- `safe_eval_filter()` allows column names, literal values, comparisons, `&`, `|`, `!`, `%in%`, arithmetic,
  `abs()`, `round()`, `is.na()`, and text functions such as `grepl()` and `startsWith()`. Anything else gives a
  warning and `NULL`.
- A column can have any name, including `-log10(padj)`, and its name becomes the axis title.
- Group colors are set by name, as in `defaults = list(color.panel = c(Up = "red"))`, and users can still
  change them. The colors apply when the groups change, too.
- To set some defaults and accept the app's as well, use `utils::modifyList(my_defaults, defaults)` when
  `defaults` is not `NULL`, and give the same list to the UI and the server.
- A label added in `fig.fn` moves when the value it is drawn from changes.

## Checking your work

The `vizmodules-app` skill has `scripts/check_app.R`, which opens an app in headless Chrome. It reports each
plot's traces, colors, and annotations, any errors, and what is hidden. Each `--set` changes an input, then
reports how many times each plot was drawn. It needs the chromote package.

```bash
Rscript <vizmodules-app directory>/scripts/check_app.R app.R --set=a-cutoff=2
```

Put two copies of the module in the app with different `id`s, and use `--set` to check that changing one does
not affect the other. Do not write your own browser test for what this already reports.

For your own logic, `shiny::testServer()` is faster, but it cannot render a plotly output. The base module's
plot stops there without an error, for unmodified modules too.

Document the columns or data structure your wrapper needs.
