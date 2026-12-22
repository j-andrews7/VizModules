# Color pickers, repeating rows, and category order

These inputs work in any Shiny app.

## `multiColorPicker()`

One color per group, with a palette menu.

```r
multiColorPicker(inputId, label = NULL, groups, palette_options = NULL, selected_palette = NULL,
                 colors = NULL, width = NULL, show_text = TRUE, compact = FALSE, panel = TRUE)
updateMultiColorPicker(session, inputId, colors = NULL, palette = NULL, reset = FALSE)

input$cols
#> c(Engineering = "#E69F00", Finance = "#56B4E9")
```

- The update changes only the groups named in `colors`.
- `default_palettes()` returns the standard palettes.
- If the groups change, build the picker in `renderUI()` with `setup_group_colors()`. See
  `reactive-and-rerender.md`.

## `multiDynamicInput()`

Rows of inputs that the user can add and remove.

```r
multiDynamicInput("models", label = "Models",
    row_spec = list(
        model_type = list(type = "select", args = list(choices = c("lm", "glm"))),
        formula    = list(type = "text", args = list(placeholder = "y ~ x")),
        since      = list(fn = shiny::dateInput, args = list(value = Sys.Date()))
    ),
    elements = list(models1 = list(model_type = "lm", formula = "revenue ~ units"))   # starting rows
)
updateMultiDynamicInput(session, "models", elements = NULL, clear = FALSE)

input$models
#> list(models1 = list(model_type = "lm", formula = "revenue ~ units", since = ...))
```

- `type` is `"select"`, `"text"`, `"numeric"`, `"slider"`, `"checkbox"`, or `"colour"`. Use `fn` for any other
  input function.
- `args` are the function's arguments, without `inputId`.
- Rows are named with the label in lower case and a number.
- A `"select"` with `multiple = TRUE` returns items in the order they were picked.

## `level_order_input()`

A list of categories that the user drags into order. `plotthis_BoxPlot`, `plotthis_BarPlot`,
`dittoViz_yPlot`, and `dittoViz_freqPlot` already have one. Set it with the `x.order` default.

To add it to your own module:

```r
# UI
level_order_input(ns("x.order"), "X Order", items = level_order_choices(data, x.default))

# Server
x_order <- setup_level_order(input, session, data, reactive(input$x.data), defaults)
df <- apply_level_order(data(), isolate_fn(input$x.data), isolate_fn(x_order()))   # in the drawing function
```

- Read `x_order()` and not `input$x.order`, or the plot is drawn twice.
- Give `df` to the plot, the statistics, and the brackets, so that they agree.
- It is hidden for a numeric column, or one with more than 20 levels.

## Writing your own input

A stylesheet applies to the whole page of the app that uses it. Start every selector with a class you
created:

```css
.selectize-dropdown .option { }      /* wrong: changes every dropdown on the page */
.mc-palette-dropdown .option { }     /* right */
```

- Look at the leftmost class. `.well`, `.btn`, `.nav-tabs`, `.option`, and `.selectize-dropdown` belong to
  other libraries.
- A dropdown attached to `<body>` is outside your input, so give it a class of its own, such as selectize's
  `dropdownClass: "selectize-dropdown my-dropdown"`.
- Put layout in the stylesheet and not in `style` attributes. Use `gap`, and set `min-width: 0` on flex
  children.
- Load the files with an `htmlDependency()`, attached with `htmltools::attachDependencies()`.
