# Custom Model Lines in Scatter Plots

The `dittoViz_scatterPlot` module can fit models to the plotted data and
draw them as lines. It supports `lm`, `glm`, and `loess`, and you can
add other modelling packages, such as
[drc](https://cran.r-project.org/package=drc) for dose-response curves.

## Adding a line in the app

1.  Open a scatter plot, for example with
    [`dittoViz_scatterPlotApp()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_scatterPlotApp.md).
2.  On the **Lines** tab, switch on **Custom Model Lines**.
3.  Click **+ Add**, choose a model type, and enter a formula such as
    `revenue ~ poly(units, 2)`.
4.  Choose a color and width.

Each row draws one line, and you can add as many as you like.

### Formula rules

- The left side must be the plotted Y column and nothing else.
  `log(revenue) ~ units` is rejected with a message.
- The right side must include the plotted X column, or be `1` for a flat
  line at the mean.
- Any other column on the right is held at its median, or at its first
  level if it is not numeric.
- Only these operators and functions are allowed: `+`, `-`, `*`, `/`,
  `^`, `:`, [`I()`](https://rdrr.io/r/base/AsIs.html),
  [`log()`](https://rdrr.io/r/base/Log.html),
  [`log2()`](https://rdrr.io/r/base/Log.html),
  [`log10()`](https://rdrr.io/r/base/Log.html),
  [`sqrt()`](https://rdrr.io/r/base/MathFun.html),
  [`exp()`](https://rdrr.io/r/base/Log.html), and
  [`poly()`](https://rdrr.io/r/stats/poly.html). Formulas are checked
  before they are evaluated, so that users of a public app cannot run
  other code.

### Adjusted axes

Models are fitted to the values as plotted. If the **Adjustments** tab
applies `log10` to both axes, `revenue ~ units` fits log10 revenue
against log10 units. To model a transformed Y, set the adjustment there
and leave the formula alone. No line is drawn when an axis is converted
to a factor.

### Legend

Model lines are left out of the legend unless **Model Lines in Legend**
is on (`model.legend.show = TRUE` in `defaults`).

## Setting lines in advance

Pass the rows as the `custom.models` default:

``` r

library(VizModules)

dittoViz_scatterPlotApp(
    data_list = list("sales" = example_sales),
    defaults = list(
        x.by = "units",
        y.by = "revenue",
        custom.model.enable = TRUE,
        custom.models = list(
            models1 = list(
                model_type = "lm",
                formula = "revenue ~ units",
                line_colour = "#1F77B4",
                line_width = 2
            ),
            models2 = list(
                model_type = "loess",
                formula = "revenue ~ units",
                line_colour = "#E63946",
                line_width = 3
            )
        )
    )
)
```

`custom.models` must be a plain list. Other defaults can be a
[`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html), but not
this one.

## Adding a model type

Call
[`register_model_backend()`](https://j-andrews7.github.io/VizModules/reference/register_model_backend.md)
with a name and a list of:

| Element | Description |
|----|----|
| `fit` | `function(formula, data, ...)` that returns a fitted model |
| `predict` | `function(model, newdata)` that returns one numeric Y value per row of `newdata` |
| `validate_classes` | The class or classes the fitted model must have |
| `fields` | Optional. Extra inputs to show when this model type is selected |

This adds dose-response curves, with an input to choose the curve
family:

``` r

library(VizModules)

register_model_backend("drm", list(
    fit = function(formula, data, drc_fct = "LL.4", ...) {
        fct_map <- list(
            "LL.4" = drc::LL.4, "LL.3" = drc::LL.3, "LL.2" = drc::LL.2,
            "W1.4" = drc::W1.4, "W2.4" = drc::W2.4
        )
        fct_fn <- fct_map[[drc_fct]]
        if (is.null(fct_fn)) stop("Unknown drc family: ", drc_fct)
        drc::drm(formula, data = data, fct = fct_fn())
    },
    predict = function(model, newdata) {
        as.numeric(predict(model, newdata = newdata))
    },
    validate_classes = "drc",
    fields = list(
        drc_fct = list(
            type = "select",
            args = list(choices = c("LL.4", "LL.3", "LL.2", "W1.4", "W2.4"),
                        selected = "LL.4")
        )
    )
))

data(ryegrass, package = "drc")
dittoViz_scatterPlotApp(data_list = list("ryegrass" = ryegrass))
```

**drm** is now in the Model Type list, and choosing it shows a **Drc
fct** input. Its value is passed to `fit()` as the argument with the
same name, `drc_fct`. Each entry in `fields` works this way, and is
defined like a
[`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
field (see
[`vignette("custom-shiny-inputs", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/custom-shiny-inputs.md)).

The formula rules apply to every model type, so smooth terms such as
`s()` from mgcv are rejected.

### Where to register it

| Your code is | Call [`register_model_backend()`](https://j-andrews7.github.io/VizModules/reference/register_model_backend.md) |
|----|----|
| A Shiny app | Before [`shinyApp()`](https://rdrr.io/pkg/shiny/man/shinyApp.html), or in `global.R` |
| A package | In [`.onLoad()`](https://j-andrews7.github.io/VizModules/reference/dot-onLoad.md) |
| A change to VizModules | In `.register_builtin_backends()`, in `R/plot_fit_lines.R` |

[`list_model_backends()`](https://j-andrews7.github.io/VizModules/reference/list_model_backends.md)
returns the registered names, and `get_model_backend(name)` returns one
definition.
