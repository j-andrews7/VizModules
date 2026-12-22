---
name: vizmodules-new-module
description: Add a new plot module to the source of the R package VizModules - wrapping a dittoViz, plotthis, or new plotting function as InputsUI/OutputUI/Server/App functions, with its documentation, gallery entry, and tests. Use when contributing a module to VizModules or changing how one of its modules is built under R/. For a wrapper in your own app or package use vizmodules-custom-module, and to use existing modules in an app use vizmodules-app.
license: MIT
---

# Adding a module to VizModules

Copy the files in `templates/`, replace the placeholders listed at the top of each, and delete the comments
marked `[T]`. They run as they are and follow every rule below, so there is no need to read an existing
module to learn the pattern.

| Template | Copy to |
|---|---|
| `module_ui.R` | `R/<module>_module_ui.R` |
| `module_server.R` | `R/<module>_module_server.R` |
| `module_app.R` | `R/<module>_module_app.R` |
| `test-module.R` | `tests/testthat/test-<plot>.R` |

Name the module `dittoViz_<plotName>`, `plotthis_<PlotName>`, or the plot's own name if the plotting function
is new. Function names and arguments are the same in every module, and are set in the templates.

## Before you start: look at the plotting function

1. **Does it plot columns, or a summary it calculates?** `dittoViz::freqPlot` plots calculated frequencies.
   If yours does this, the axis limits, statistics, labels, and download must use the summary (often
   available through a `data.only` or `data.out` argument).
2. **Does it always facet or group?** Leave out controls that would have no effect.
3. **Does an example dataset suit it?** If not, add one: `data-raw/generate_example_data.R`, `R/data.R`,
   `R/globals.R`, and `_pkgdown.yml`.
4. **Is it new?** Write, document, and test it before the module.

## Rules for the server

1. `params <- setup_reactive_defaults(defaults, input, session)` comes first in `moduleServer()`.
2. The drawing function, passed to `cached_structure()`, contains everything that changes what is drawn.
   Styling goes in `generate_<OUTPUTID>` through `apply_uniform_styling()`. In the drawing function:
   - Read every input as exactly `isolate_fn(input$key)`. `isolate_fn(as.numeric(input$key))` is not
     recognized, so convert outside the call.
   - List every other reactive it reads in `extra`.
   - Do not show notifications or set reactive values. Return what you need in the list.

   Breaking one of these gives an outdated plot and no error.
3. `finalize_manual_edits()` is the last call in `renderPlotly()`.
4. When the server updates one of the module's inputs, prevent a second draw:
   - ordinary input: `freezeReactiveValue()` just before the update, inside the same `if`, in an observer
     with `priority = 998`
   - color picker: `setup_group_colors()`
   - axis limits: `.setup_fitted_range()`
   - category order: `setup_level_order()`
5. Debounce text inputs that the plot reads: `debounce(reactive(input$key), 700)`, created once in the server
   body and listed in `extra`.
6. Never use `eval(parse())` on user input. Use `safe_eval_filter()`, `validate_expression()`, or
   `safe_resolve_adj_fxn()`.
7. Do not put a general `tryCatch()` around `renderPlotly()`. It leaves a blank plot when Shiny pauses.
8. Compute anything drawn over the plot from the plotted values (`as_plotted()`), not from `data()`.

## References

| Task | Read |
|---|---|
| Find a helper for a control, a server task, or a plot change | `references/helpers.md` |
| Write the three required sections on the `InputsUI` help page | `references/roxygen-sections.md` |
| Add a Stats tab | `references/stats-integration.md` |
| Add CSS | `references/css.md` |
| Check everything at the end | `references/checklist.md` |

## Problems you may meet

- **Values on the wrong points.** plotly sorts its copy of the data by the color column, but not a vector you
  pass directly, such as `error_y = list(array = ...)`. Sort the data first, as `linePlot()` does with
  `.group_rows_by_trace()`.
- **A column used in place of an argument.** In `summarise()` and `mutate()`, a data column named `x` or `y`
  hides an argument with that name. Copy arguments to local variables first.
- **All facets drawn when several are selected.** `blank_to_null()` returns `NULL` for more than one value.
- **Grey ridge plots.** dittoViz fills them by an internal column, so remove the names from the palette.
- **Layout changes that disappear.** `plotly::layout()` is applied last, and a copied axis overwrites direct
  edits to `fig$x$layout`. Pass it only the properties you are changing.
- **Warnings about `boxgap` and `boxgroupgap`.** Existing box modules give the same ones. Ignore them.

## Finish

1. Add an entry to `.module_showcase()` in `R/module_showcase.R`. This puts the module in the gallery and the
   Figure Builder, and gives its app an example. Its `defaults` should switch on the main features. Add a
   `vizmodules-glyph-<id>` symbol to `inst/src/moduleGalleryGlyphs.svg`.
2. Add the functions to `_pkgdown.yml`, and the module to `NEWS.md`.
3. Run `devtools::document()`, then the module's tests, `test-showcase.R`, and `test-two-tier.R`, then
   `devtools::check()`. Without pandoc, use `vignettes = FALSE`, and say that the vignettes were not built.

`shiny::testServer()` cannot render a plotly output. Test `generate_<OUTPUTID>()`, as the template does.

## Style

- `viz_select_input()` and `update_viz_select()`, not `selectInput()` and `updateSelectInput()`.
- Read every default with `get_default(defaults, key, fallback, validator)`.
- `@importFrom pkg fun`, then `fun()`. Use `pkg::fun()` only in examples and vignettes.
- Short, capitalized labels. Put explanations in
  `tipify(..., placement = "top", options = list(container = "body"))`.
- 4-space indent, 120 characters per line, and `vapply()` or `lapply()` in place of `sapply()`.
- Never edit `NAMESPACE` by hand.
