# Adding a model type

`dittoViz_scatterPlot` can fit `lm`, `glm`, and `loess` lines. `register_model_backend()` adds others. Call it
before the app starts: before `shinyApp()`, in `global.R`, or in your package's `.onLoad()`.

```r
register_model_backend("drm", list(
    fit = function(formula, data, drc_fct = "LL.4", ...) {
        fct_map <- list("LL.4" = drc::LL.4, "LL.3" = drc::LL.3, "W1.4" = drc::W1.4)
        fct_fn <- fct_map[[drc_fct]]
        if (is.null(fct_fn)) stop("Unknown drc family: ", drc_fct)
        drc::drm(formula, data = data, fct = fct_fn())
    },
    predict = function(model, newdata) as.numeric(predict(model, newdata = newdata)),
    validate_classes = "drc",
    fields = list(
        drc_fct = list(type = "select",
                       args = list(choices = c("LL.4", "LL.3", "W1.4"), selected = "LL.4"))
    )
))
```

| Element | Description |
|---|---|
| `fit` | `function(formula, data, ...)` that returns a model |
| `predict` | `function(model, newdata)` that returns one numeric Y value per row |
| `validate_classes` | Class or classes the model must have |
| `fields` | Optional extra inputs, shown when this type is selected. Each value is passed to `fit` by name |

To start an app with a line already drawn:

```r
defaults = list(
    x.by = "conc", y.by = "rootl", custom.model.enable = TRUE,
    custom.models = list(models1 = list(
        model_type = "drm", formula = "rootl ~ conc", drc_fct = "LL.3",
        line_colour = "#E63946", line_width = 2
    ))
)
```

`custom.models` cannot be a `reactive()`.

## Limits

- The formula's left side must be the plotted Y column alone. The right side must include the plotted X
  column, or be `1`.
- Only `+ - * / ^ :`, `I()`, `log()`, `log2()`, `log10()`, `sqrt()`, `exp()`, and `poly()` are allowed in
  formulas, for every model type. Smooth terms such as `s()` are rejected.
- `data` holds the values as plotted, under their original names. With a log10 axis they are already log10,
  so do not transform them again in `fit`.

`list_model_backends()` and `get_model_backend(name)` show what is registered.
