# Adding a New Module

This vignette is for contributors adding a plot module to **VizModules**
itself. To build on an existing module in your own app or package, see
[`vignette("custom-modules", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/custom-modules.md).

A module turns a plotting function into a set of controls, a plot, and
the server code between them. The figure shows the steps it runs and the
helper for each. You write the controls and the call to the plotting
function (steps 1 and 3). Shared helpers do the rest.

![The steps inside a VizModules module, the exported helper behind each,
and the points where a module can be
extended.](../reference/figures/vizmodules-module-anatomy.svg)

**Start from the templates** in
`inst/skills/vizmodules-new-module/templates/`. They are a working UI,
server, app, and test file with placeholders to replace, and they follow
everything described below. Coding agents can use them through the
`vizmodules-new-module` skill, which
[`VizModules::use_vizmodules_skills()`](https://j-andrews7.github.io/VizModules/reference/use_vizmodules_skills.md)
installs. If you change a convention described here, update the skill as
well.

## 1. Name the module and create its files

| Plotting function        | Module name           | Example                |
|--------------------------|-----------------------|------------------------|
| From dittoViz            | `dittoViz_<plotName>` | `dittoViz_scatterPlot` |
| From plotthis            | `plotthis_<PlotName>` | `plotthis_AreaPlot`    |
| Written for this package | the plot’s name       | `linePlot`             |

Each module has three files and four exported functions, with the same
arguments in every module:

[TABLE]

### If the plotting function is new

Write, document, and test the plotting function before building the
module around it.

- Follow the existing functions: data first, `...` last, and the same
  palette arguments.
- Document the data it expects, such as a table that is already
  summarized.
- In
  [`summarise()`](https://dplyr.tidyverse.org/reference/summarise.html)
  and [`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html), a
  data column with the same name as one of your arguments is used in
  place of the argument. Copy what you need into local variables first,
  and test with columns named `x` and `y`.
- plotly sorts its copy of the data by the color column before splitting
  it into traces. A vector passed directly, such as
  `error_y = list(array = ...)`, is not sorted with it, so values end up
  on the wrong points. Sort the data by the color column first, as
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  does with `.group_rows_by_trace()`.

## 2. Build the UI

### Choose what to expose

For each argument of the plotting function, either give it a control or
leave it out and document why. Common reasons to leave one out are that
plotly already lets users edit it (titles, legend position) or that
[`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html) does not
support it.

### Shared tabs

Use these helpers for the standard tabs. Each takes `ns` and `defaults`,
and has a reset function to call when the user clicks **Reset**.

| Helper | Controls | Reset function |
|----|----|----|
| [`uniform_axes_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_axes_inputs_ui.md) | Fonts, borders, gridlines, ticks, and facet titles | [`reset_axes_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_axes_inputs.md) |
| [`uniform_legend_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_legend_inputs_ui.md) | Legend visibility, fonts, and text sizes | [`reset_legend_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_legend_inputs.md) |
| [`uniform_lines_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_lines_inputs_ui.md) | Reference lines | [`reset_lines_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_lines_inputs.md) |
| [`uniform_plotly_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_plotly_inputs_ui.md) | Download format, margins, and drawn shapes | [`reset_plotly_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_plotly_inputs.md) |
| [`uniform_subplot_spacing_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_subplot_spacing_inputs_ui.md) | Space between facet panels, for the Facet tab | [`reset_plotly_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_plotly_inputs.md) |
| [`uniform_stats_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_stats_inputs_ui.md) | Statistical tests and brackets | [`reset_stats_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_stats_inputs.md) |
| [`uniform_annotation_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_annotation_inputs_ui.md) | Highlighting and labelling points | [`reset_annotation_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_annotation_inputs.md) |
| [`uniform_colorscale_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_colorscale_inputs_ui.md) | A continuous color scale | [`reset_colorscale_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_colorscale_inputs.md) |

Some have `include.*` arguments for optional controls, such as
`include.rotate = TRUE` for bar plots.

### Your own inputs

- Read every default with
  `get_default(defaults, key, fallback, validator)`.
- Use
  [`viz_select_input()`](https://j-andrews7.github.io/VizModules/reference/viz_select_input.md)
  and
  [`update_viz_select()`](https://j-andrews7.github.io/VizModules/reference/update_viz_select.md)
  in place of
  [`selectInput()`](https://rdrr.io/pkg/shiny/man/selectInput.html) and
  [`updateSelectInput()`](https://rdrr.io/pkg/shiny/man/updateSelectInput.html).
  They stay fast with thousands of choices. An empty string means no
  selection, and is shown as `(none)`.
- Use `discrete_choices(data, keep = )` for color, shape, and group
  selectors, and `facet_check(data)` for facet selectors. Both leave out
  columns with 50 or more levels, such as IDs. Pass the input’s own
  default as `keep` so that it is always offered.
- Keep labels short and capitalized (`"Group By"`), and close to the
  argument name.
- Explain anything unclear in a tooltip:

``` r

tipify(
    viz_select_input(ns("group.by"), "Group By",
        choices = cat.choices,
        selected = get_default(defaults, "group.by", "", function(x) x %in% cat.choices)
    ),
    "Column used to split each category into side-by-side bars",
    placement = "top", options = list(container = "body")
)
```

If you add CSS or a new kind of input, read “Writing your own input” in
[`vignette("custom-shiny-inputs", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/custom-shiny-inputs.md)
first. A module’s CSS applies to the whole page of any app that uses it.

### Document the inputs

The `*InputsUI()` help page needs three sections. Users rely on them to
find input IDs.

``` r

#' @section Plot parameters not implemented or with altered functionality:
#' The following [plotthis::AreaPlot()] parameters are not available via UI inputs:
#'
#' - `title` - Plot title (plotly allows interactive editing)
#' - `split_by` - Split variable (returns a patchwork object, not supported in plotly)
#'
#' @section Plot parameters and defaults:
#' The following [plotthis::AreaPlot()] parameters can be accessed via UI inputs and/or the `defaults` argument:
#'
#' - `x` - X-axis variable (UI: "X Values", default: 2nd categorical variable)
#' - `alpha` - Area fill transparency (UI: "Alpha", default: 1)
#'
#' @section Parameters controlling additional functionality:
#' The following parameters implementing new functionality or controlling plotly-specific features are also available:
#'
#' - `axis.title.font.size` - Axis title font size (UI: "Axis Title Size", default: 18)
#' - `hline.intercepts` - Y-coordinates for horizontal reference lines (UI: "Y-intercepts", default: "")
```

Every argument of the plotting function belongs in one of the first two.
Where the input ID differs from the argument name, give the ID.

## 3. Build the server

### Draw and style in separate steps

Drawing the plot is slow, and most controls only change its style. Keep
the two apart, so that a new font size does not redraw the plot:

``` r

# First statement in moduleServer(). Supports reactive() entries in `defaults`.
params <- setup_reactive_defaults(defaults, input, session)

# Draws the plot. The result is cached.
draw_myPlot <- function(isolate_fn) {
    p <- MyPlotFn(data(), x = isolate_fn(input$x.data), group_by = isolate_fn(input$group.by))
    list(fig = ggplotly(p), facet.by = NULL)
}
base_myPlot <- cached_structure(
    draw_myPlot, input, session, data, params = params,
    extra = function() list(palette_store())
)

# Styles the cached plot. The render and the source download both use this.
generate_myPlot <- reactive({
    isolate_fn <- setup_auto_update_logic(input, params)
    base <- base_myPlot()
    apply_uniform_styling(base$fig, input, isolate_fn, facet.by = base$facet.by)
})
```

The drawing function has three rules. Breaking one gives an outdated
plot and no error:

1.  **Read every input as `isolate_fn(input$key)`.** The cache finds the
    inputs that matter by looking for this form, and reactive defaults
    depend on it too. It does not recognize
    `isolate_fn(as.numeric(input$size))`, so convert the value
    afterwards.
2.  **List every other reactive it reads in `extra`**: color and axis
    limit stores, the selected points, and debounced text.
3.  **Do not show notifications or set reactive values in it.** They are
    skipped when the cached plot is used. Return them in the list
    instead. `.structure_note()` creates a message to return, and
    `.structure_notifier()` shows it.

Brackets, fit lines, and marginal plots depend on the panels, so add
them in the drawing function.
[`apply_uniform_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_uniform_styling.md)
adds reference lines and all other shared styling.

### Render, and keep manual edits

Users can drag titles, legends, and annotations. Two functions keep
those changes when the plot is redrawn:

``` r

# Near the top of the server. The source must be unique to this module instance.
plot_source <- session$ns("myplot")
edit_store <- setup_manual_edits(input, session, plot_source)

output$myPlot <- renderPlotly({
    req(input$x.data)
    fig <- apply_render_margins(generate_myPlot(), input)
    finalize_manual_edits(fig, plot_source, edit_store, session) # must be last
})
```

[`finalize_manual_edits()`](https://j-andrews7.github.io/VizModules/reference/finalize_manual_edits.md)
must be last. When only the layout has changed, it sends the new layout
to the browser and stops the render there.

Do not wrap
[`renderPlotly()`](https://rdrr.io/pkg/plotly/man/plotly-shiny.html) in
a general [`tryCatch()`](https://rdrr.io/r/base/conditions.html). Shiny
pauses a render by signalling a condition, and catching it leaves a
blank plot. Use [`req()`](https://rdrr.io/pkg/shiny/man/req.html) and
`if` instead.

### Updating inputs from the server

When the server changes one of the module’s own inputs, the new value
goes to the browser and back. Unless you prevent it, the plot is drawn
twice: with the old value, then with the new one. What to do depends on
the input.

**Ordinary inputs: freeze.** Call
[`freezeReactiveValue()`](https://rdrr.io/pkg/shiny/man/freezeReactiveValue.html)
just before the update, so that the plot waits for the new value:

``` r

observeEvent(input$x.data, {
    pairs <- generate_pair_strings(data(), input$x.data)
    if (length(pairs) > 0) {
        freezeReactiveValue(input, "stat.pairs")
        update_viz_select(session, "stat.pairs",
            choices = c("", pairs), selected = default_stat_pairs(defaults, pairs)
        )
    }
}, priority = 998)
```

Freeze only when an update will follow, which means inside the same
`if`. A frozen input that is never updated leaves the plot waiting. The
`priority` makes this run before the plot is drawn. The drawing function
should read a frozen input before it starts drawing. The **Reset**
observer does not need to freeze.

**Color pickers:
[`setup_group_colors()`](https://j-andrews7.github.io/VizModules/reference/setup_group_colors.md).**
The picker is built in
[`renderUI()`](https://rdrr.io/pkg/shiny/man/renderUI.html), where
freezing does not work. This function keeps the colors on the server for
the plot to read:

``` r

palette_store <- setup_group_colors(
    input, "palette.colours", palette_groups,
    default_palette_values, defaults, params
)

# In the picker's renderUI(), store the colors the picker starts with:
initial_colors <- isolate(resolve_palette(
    groups, input$palette.colours, default_palette_values,
    default_group_colors(defaults, "palette.colours")
))
palette_store(initial_colors)

# In the drawing function, read the store and not the input:
palette_values <- isolate_fn(palette_store())
```

**Axis limits: `.setup_fitted_range()`.** It fits the limits to the
data, and refits them when the columns or the data change. Limits given
in `defaults` or typed by the user are kept.

``` r

y_limits <- .setup_fitted_range(
    input, session, data,
    fit = function() {
        .calculate_range(df = data(), data_col_y = req(input$y.data),
                         axis_scale_factor = .y_axis_scale_factor)
    },
    key = function() input$y.data,
    defaults = defaults, params = params
)
y_range_store <- y_limits$store

# In the drawing function: isolate_fn(y_range_store())
# In the Reset observer:   y_limits$reset(default_range, default.y)
```

**Category order:
[`setup_level_order()`](https://j-andrews7.github.io/VizModules/reference/setup_level_order.md).**
A module with a categorical x-axis should offer an `x.order` input. See
“Category order” in
[`vignette("custom-shiny-inputs", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/custom-shiny-inputs.md).

For any other input built in
[`renderUI()`](https://rdrr.io/pkg/shiny/man/renderUI.html), work out
its value on the server, keep it in a
[`reactiveVal()`](https://rdrr.io/pkg/shiny/man/reactiveVal.html), and
have the plot read that.

### Text inputs

[`textInput()`](https://rdrr.io/pkg/shiny/man/textInput.html) reports
every keystroke. Use
[`debounce()`](https://rdrr.io/pkg/shiny/man/debounce.html) so that the
plot is redrawn once, when the user stops typing:

``` r

# Once, in the server body and outside any reactive.
filter_text <- debounce(reactive(input$row_filter), 700)
```

Read `filter_text()` in the drawing function, and list it in `extra`.
Other kinds of input do not need this.

### Expressions typed by users

**Never use `eval(parse())` or `eval(str2expression())` on user input.**
In a public app, that lets anyone run code on your server. Use one of
these:

| Function | Use it to | Returns |
|----|----|----|
| `safe_eval_filter(expr_text, data)` | Filter rows by an expression | A logical vector |
| `validate_expression(expr_text, col_names)` | Check an expression before passing it to a plotting function | The same text |
| `safe_resolve_adj_fxn(fn_name)` | Get a transformation by name, such as `"log10"` | A function |

Each returns `NULL` if the input is empty or not allowed. The first two
accept a single expression made of column names, literal values, and
these operations:

- Comparison and logic: `<`, `>`, `<=`, `>=`, `==`, `!=`, `&`, `&&`,
  `|`, `||`, `!`, [`xor()`](https://rdrr.io/r/base/Logic.html)
- Membership and missing values: `%in%`,
  [`c()`](https://rdrr.io/r/base/c.html),
  [`is.na()`](https://rdrr.io/r/base/NA.html),
  [`is.null()`](https://rdrr.io/r/base/NULL.html)
- Arithmetic: `+`, `-`, `*`, `/`, `:`, `%%`,
  [`abs()`](https://rdrr.io/r/base/MathFun.html),
  [`round()`](https://rdrr.io/r/base/Round.html)
- Text: [`grepl()`](https://rdrr.io/r/base/grep.html),
  [`startsWith()`](https://rdrr.io/r/base/startsWith.html),
  [`endsWith()`](https://rdrr.io/r/base/startsWith.html),
  [`substr()`](https://rdrr.io/r/base/substr.html),
  [`nchar()`](https://rdrr.io/r/base/nchar.html),
  [`toupper()`](https://rdrr.io/r/base/chartr.html),
  [`tolower()`](https://rdrr.io/r/base/chartr.html),
  [`trimws()`](https://rdrr.io/r/base/trimws.html)

[`safe_resolve_adj_fxn()`](https://j-andrews7.github.io/VizModules/reference/safe_resolve_adj_fxn.md)
accepts `log2`, `log`, `log10`, `neg_log10`, `log1p`, `as.factor`,
`abs`, and `sqrt`.

### Values drawn over the plot

Compute anything drawn over a plot (brackets, labels, fit lines, axis
limits) from the values the plot shows, after any transformation.
`as_plotted(df, cols, adjustment, adj.fxn)` returns a data frame with
those values. When calling dittoViz, pass the combined
`adjustment_fn(adjustment, adj.fxn)` as its `*.adj.fxn`, and leave its
`*.adjustment` unset. dittoViz applies the two in the opposite order.

### Small helpers

| Helper | Use |
|----|----|
| `require_data_frame(data)` | Wait for `NULL` data and convert other types. Call it first in the server |
| `nz_value(x)` | Test for a non-empty string. Safe for an input with no value yet |
| `blank_to_null(x)` | Convert `""` and `NA` to `NULL`. Also returns `NULL` for more than one value |
| `na_to_null(x)` | The same, for an empty numeric or text input |
| [`toggle_facet_title_inputs()`](https://j-andrews7.github.io/VizModules/reference/toggle_facet_title_inputs.md) | Swap the main title controls for facet title controls |
| [`reset_group_colors()`](https://j-andrews7.github.io/VizModules/reference/reset_group_colors.md) | Reset a color picker |
| `reset_manual_edits(store)` | Discard dragged positions on **Reset** |
| `with_stable_seed(expr)` | Keep jittered points in place between redraws |

## 4. Add optional features

### Statistical tests

If the plot compares a numeric value between categories, it can have a
Stats tab.

Add `"Stats" = uniform_stats_inputs_ui(ns, defaults)` to the UI.

In the drawing function, when `stats.enabled` is on, call
[`compute_pairwise_stats()`](https://j-andrews7.github.io/VizModules/reference/compute_pairwise_stats.md),
[`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md),
and
[`apply_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/apply_stat_annotations.md),
in that order. Give them the data as plotted.

Return the results table from the drawing function, as in
`list(fig = fig, stats = stats_df)`, and pass
`reactive(base_myPlot()$stats)` to
[`collect_source_data()`](https://j-andrews7.github.io/VizModules/reference/collect_source_data.md).

Update the `stat.pairs` choices when the x or group column changes, as
in the freeze example above.

Pass a `headroom` function to `.setup_fitted_range()`, so that the axis
leaves room for the brackets, and pass the resulting limits to
[`apply_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/apply_stat_annotations.md)
as `y.min` and `y.max`:

``` r

headroom = function() {
    if (!isTRUE(input$stats.enabled)) {
        return(NULL)
    }
    stat_bracket_headroom(
        df = data(), x = input$x.data, y = input$y.data,
        group.by = blank_to_null(input$group.by),
        facet.by = blank_to_null(input$facet.by),
        per.facet = isTRUE(input$stat.per.facet),
        input = input
    )
}
```

Call `reset_stats_inputs(session, defaults, pairs)` on **Reset**.

[`plotthis_BoxPlotServer()`](https://j-andrews7.github.io/VizModules/reference/plotthis_BoxPlotServer.md)
is a complete example.

### Highlighting and labelling points

For plots that draw individual points:

Add
[`uniform_annotation_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_annotation_inputs_ui.md)
to the UI.

Include the chosen column in the plot’s hover text, which is where the
values are read from.

Use
[`parse_highlight_values()`](https://j-andrews7.github.io/VizModules/reference/parse_highlight_values.md)
to read the typed list,
[`apply_highlight_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_highlight_styling.md)
to restyle the points, and
[`create_highlight_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_highlight_annotations.md)
and
[`create_selected_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_selected_annotations.md)
to make the labels. Combine the labels with
[`merge_annotation_sets()`](https://j-andrews7.github.io/VizModules/reference/merge_annotation_sets.md).

Set `require.markers = TRUE` if boxes or violins are drawn from the same
data.

Add the labels to `fig$x$layout$annotations`. Replacing it removes facet
titles and brackets.

### Output that is not plotly

The browser can only save images of plotly figures. For anything else,
put `vector_svg` and `raster_png` functions of `(width, height, res)` on
the list the server returns, and attach `vector_svg` to the returned
reactive as an attribute. The first is used by the source download, and
the second by the Figure Builder.
[`draw_to_svg()`](https://j-andrews7.github.io/VizModules/reference/draw_to_svg.md)
and
[`draw_to_png()`](https://j-andrews7.github.io/VizModules/reference/draw_to_png.md)
create these functions, and
[`ComplexHeatmap_HeatmapServer()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapServer.md)
is an example.

## 5. Add the app and register the module

The app is a wrapper around
[`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md),
which provides the file upload, data table, and dataset selector:

``` r

myPlotApp <- function(data_list = NULL, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    if (is.null(data_list)) {
        example <- .module_example("myplot")
        data_list <- example$data_list
        defaults <- .merge_defaults(example$defaults, defaults)
    }
    createModuleApp(
        inputs_ui_fn = myPlotInputsUI,
        output_ui_fn = myPlotOutputUI,
        server_fn    = myPlotServer,
        data_list    = data_list,
        defaults     = defaults,
        hide.inputs  = hide.inputs,
        hide.tabs    = hide.tabs,
        title        = "Modular myPlots"
    )
}
```

`.module_example("myplot")` reads the module’s entry in
`.module_showcase()` (`R/module_showcase.R`). That entry also adds the
module to the gallery and the Figure Builder:

Add the entry: `label`, `tab_label`, `dataset`, `module`, `group`,
`description`, the three functions, and `defaults`.

Choose `defaults` that switch on the module’s main features, such as
statistics or highlights. If no bundled dataset shows a feature well,
extend one in `data-raw/generate_example_data.R`.

Draw a small picture of the plot for the gallery’s Overview, as a
`<symbol id="vizmodules-glyph-<id>">` in
`inst/src/moduleGalleryGlyphs.svg`. Match the size and colors of the
others.

## 6. Test

Put tests in `tests/testthat/test-<plot>.R`, and set a seed for anything
random.

Test a new plotting function directly, including invalid input.

Test the server with
[`testServer()`](https://rdrr.io/pkg/shiny/man/testServer.html). It
cannot render a plotly output, so check `generate_myPlot()` instead.

`test-showcase.R` checks your showcase entry. Add a test there for
anything your example depends on, such as a comparison being
significant.

For anything drawn over the plot, use the checks in
`tests/testthat/helper-overlays.R`, such as
`expect_brackets_within_axes()`.

Run two copies of the module in one app, and check that they do not
affect each other.

## Before you submit

All four functions are exported and have complete help pages, with the
three sections on `*InputsUI()`.

The **Reset** button resets every input.

External functions are imported with `@importFrom` and called without
`pkg::`.

Lines are at most 120 characters, with 4-space indents, and
[`vapply()`](https://rdrr.io/r/base/lapply.html) or
[`lapply()`](https://rdrr.io/r/base/lapply.html) is used in place of
[`sapply()`](https://rdrr.io/r/base/lapply.html).

The exports are listed in `_pkgdown.yml`, and the module is in
`NEWS.md`.

`devtools::document()`, `devtools::test()`, and `devtools::check()` all
run cleanly. Never edit `NAMESPACE` by hand.
