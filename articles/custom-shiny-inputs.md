# VizModules Custom Shiny Inputs

VizModules includes three inputs that work in any Shiny app:

- [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)
  assigns a color to each group of a variable.
- [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
  lets users add and remove rows of inputs.
- [`level_order_input()`](https://j-andrews7.github.io/VizModules/reference/level_order_input.md)
  lets users drag categories into order.

## multiColorPicker

The user can apply a palette to every group at once, then change single
groups with a color picker or a hex code. The value is a named character
vector of hex colors, with one entry per group.

### Example

``` r

library(shiny)
library(VizModules)

ui <- fluidPage(
    br(),
    splitLayout(
        multiColorPicker(
            "dept_cols",
            label = "Plot colors",
            groups = c("Engineering", "Finance", "HR",
                       "Marketing", "Operations", "Sales"),
            selected_palette = "dittoColors"
        ),
        verbatimTextOutput("value")
    )
)

server <- function(input, output, session) {
    output$value <- renderPrint(input$dept_cols)
}

shinyApp(ui, server)
```

![](../reference/figures/multiColorPicker.png)

### Arguments

| Argument | Description |
|----|----|
| `groups` | Group names. Each unique value gets a row. |
| `colors` | Starting colors, as a vector named by group. |
| `palette_options` | Named list of palettes. Defaults to [`default_palettes()`](https://j-andrews7.github.io/VizModules/reference/default_palettes.md). |
| `selected_palette` | Name of the palette selected at first. |
| `show_text` | Show the hex codes (default `TRUE`). |
| `compact` | Use smaller controls. |
| `panel` | Set to `FALSE` to remove the border and background. |

### Value

``` r

# With groups = c("Engineering", "Finance", "HR", ...)
input$dept_cols
#> c(
#>   Engineering = "#E69F00",
#>   Finance     = "#56B4E9",
#>   HR          = "#009E73",
#>   Marketing   = "#F0E442",
#>   Operations  = "#0072B2",
#>   Sales       = "#D55E00"
#> )
```

### Updating from the server

``` r

# Set specific group colors (only named groups change)
updateMultiColorPicker(session, "dept_cols",
    colors = c(Engineering = "#1B9E77", Finance = "#D95F02"))

# Apply a named palette to all groups
updateMultiColorPicker(session, "dept_cols", palette = "ggplot2")

# Reset colors and palette back to the initial state
updateMultiColorPicker(session, "dept_cols", reset = TRUE)
```

Use one of `colors`, `palette`, or `reset` in each call.

To use the picker inside a module, see
[`setup_group_colors()`](https://j-andrews7.github.io/VizModules/reference/setup_group_colors.md),
which keeps the plot from being drawn twice when the groups change.

## multiDynamicInput

This input starts with an **+ Add** button. Each click adds a row with
the fields you define, and each row has a button to delete it. The value
is a named list of rows.

### Example

``` r

library(shiny)
library(VizModules)

ui <- fluidPage(
    br(),
    splitLayout(
        multiDynamicInput(
            "layers",
            label = "Layers",
            row_spec = list(
                colour = list(
                    type = "colour",
                    args = list(value = "#000000")
                ),
                size   = list(
                    type = "numeric",
                    args = list(value = 2, min = 0.5, max = 10)
                ),
                style  = list(type = "select",
                args = list(choices = c("solid", "dashed", "dotted")))
            )
        ),
        verbatimTextOutput("value")
    )
)

server <- function(input, output, session) {
    output$value <- renderPrint(input$layers)
}

shinyApp(ui, server)
```

![](../reference/figures/multiDynamicInput.png)

### Arguments

| Argument | Description |
|----|----|
| `label` | Text next to the **+ Add** button. In lower case, it also names the rows. |
| `row_spec` | Named list that defines the fields of a row. |
| `elements` | Rows to show at first. |
| `max_per_row` | Fields per line before wrapping (default 4). |
| `panel` | Set to `FALSE` to remove the border and background. |

### Defining fields

Each entry of `row_spec` is a list with:

- `type`: `"select"`, `"text"`, `"numeric"`, `"slider"`, `"checkbox"`,
  or `"colour"`.
- `fn`: any other input function, such as
  [`shiny::dateInput`](https://rdrr.io/pkg/shiny/man/dateInput.html).
  Use it in place of `type`.
- `args`: arguments for the input function, without `inputId`.

``` r

# With type
row_spec = list(
    name = list(type = "text", args = list(placeholder = "Enter name")),
    age  = list(type = "numeric", args = list(value = 25, min = 0, max = 120))
)

# With fn
row_spec = list(
    date = list(fn = shiny::dateInput, args = list(label = "Date", value = Sys.Date()))
)
```

A `"select"` field with `multiple = TRUE` returns its items in the order
they were picked. The scatter plot’s **Trajectories** list uses this to
record the order in which a path visits groups:

``` r

row_spec = list(
    groups = list(type = "select", args = list(
        label = "Groups, in order", choices = c("setosa", "versicolor", "virginica"), multiple = TRUE
    ))
)
# elements = list(trajectories1 = list(groups = c("virginica", "setosa")))
```

### Starting rows

``` r

multiDynamicInput(
    "models",
    label = "Models",
    row_spec = list(
        model_type = list(type = "select", args = list(choices = c("lm", "glm"))),
        formula    = list(type = "text", args = list(placeholder = "y ~ x"))
    ),
    elements = list(
        models1 = list(model_type = "lm", formula = "revenue ~ units"),
        models2 = list(model_type = "glm", formula = "revenue ~ poly(units, 2)")
    )
)
```

The names inside each row must match the fields in `row_spec`. The names
of the rows themselves are replaced.

### Value

``` r

# With label = "Models" and two rows filled in:
input$models
#> list(
#>   models1 = list(model_type = "lm", formula = "revenue ~ units"),
#>   models2 = list(model_type = "glm", formula = "revenue ~ poly(units, 2)")
#> )
```

Rows are named with the label in lower case and a number.

### Updating from the server

``` r

# Replace all rows
updateMultiDynamicInput(session, "models", elements = list(
    models1 = list(model_type = "lm", formula = "y ~ x")
))

# Clear all rows
updateMultiDynamicInput(session, "models", clear = TRUE)
```

The scatter plot’s **Custom Model Lines** use this input. To add fields
to it for your own model type, see
[`vignette("custom-model-lines", package = "VizModules")`](https://j-andrews7.github.io/VizModules/articles/custom-model-lines.md).

## Category order

[`level_order_input()`](https://j-andrews7.github.io/VizModules/reference/level_order_input.md)
is a list of a column’s levels that the user drags into order. The
`BarPlot`, `BoxPlot`, `freqPlot`, and `yPlot` modules use it for their
x-axis. Three functions connect it to a plot:

- [`level_order_choices()`](https://j-andrews7.github.io/VizModules/reference/level_order_choices.md)
  returns the levels to show. It returns `NULL` for a numeric column, or
  one with more than 20 levels, which hides the control.
- [`setup_level_order()`](https://j-andrews7.github.io/VizModules/reference/setup_level_order.md)
  updates the control when the column or data changes, and returns the
  order to draw as a reactive.
- [`apply_level_order()`](https://j-andrews7.github.io/VizModules/reference/apply_level_order.md)
  applies that order to the data.

``` r

ui <- fluidPage(
    selectInput("x", "X", c("department", "job_level")),
    level_order_input("x.order", "X Order",
        items = level_order_choices(example_demographics, "department")
    ),
    plotOutput("plot")
)

server <- function(input, output, session) {
    data <- reactive(example_demographics)
    x.order <- setup_level_order(input, session, data, reactive(input$x))

    output$plot <- renderPlot({
        df <- apply_level_order(data(), input$x, x.order())
        boxplot(df$salary ~ df[[input$x]], xlab = input$x)
    })
}

shinyApp(ui, server)
```

In your plot, read the reactive from
[`setup_level_order()`](https://j-andrews7.github.io/VizModules/reference/setup_level_order.md)
and not `input$x.order`. Give the reordered data to everything that
depends on the order, including statistics and their brackets.

## Writing your own input

An input needs an R function, a JavaScript binding, and a stylesheet. In
this package the last two go in `inst/src/`. Attach them to the input
with an `htmlDependency()` and
[`htmltools::attachDependencies()`](https://rstudio.github.io/htmltools/reference/htmlDependencies.html),
so that they are loaded wherever the input is used, including through
[`insertUI()`](https://rdrr.io/pkg/shiny/man/insertUI.html).

### Keep your CSS to your own classes

A stylesheet applies to the whole page, so your rules can change parts
of the app that have nothing to do with your input. Start every selector
with a class you created:

``` css
/* Changes every dropdown on the page, including those of selectInput() and DT */
.selectize-dropdown .selectize-dropdown-content {
  display: flex;
}

/* Changes only this input's dropdown */
.mc-palette-dropdown .selectize-dropdown-content {
  display: flex;
}
```

Look at the leftmost class. Classes such as `.selectize-dropdown`,
`.option`, `.well`, `.btn`, and `.nav-tabs` belong to Bootstrap, Shiny,
or selectize. `.well .btn`, for example, matches the buttons in every
[`sidebarPanel()`](https://rdrr.io/pkg/shiny/man/sidebarLayout.html).

Some elements, such as dropdowns, are attached to `<body>` so that they
are not cut off by their container. A rule that starts with your input’s
class does not reach them, so give them a class of their own:

``` js
$(select).selectize({
  dropdownParent: "body",
  // This replaces the default class, so include both.
  dropdownClass: "selectize-dropdown mc-palette-dropdown",
});
```

### Layout

- Put layout in the stylesheet. Inline `style` attributes can only be
  overridden with `!important`. Pass values that vary as CSS custom
  properties, such as `style = "--my-columns: 3;"`.
- Use `gap` for spacing. Negative margins overflow if the container has
  little padding.
- Set `min-width: 0` on flex children, and let rows wrap, so that the
  input fits a narrow sidebar.

### Check it

`tests/testthat/test-ui_utils.R` fails if a selector in this package
does not start with one of its own classes. Add your prefix to the list
there.

Also open your input next to a
[`selectInput()`](https://rdrr.io/pkg/shiny/man/selectInput.html), a
[`sidebarPanel()`](https://rdrr.io/pkg/shiny/man/sidebarLayout.html),
and a [`DT::datatable()`](https://rdrr.io/pkg/DT/man/datatable.html),
and turn your stylesheet off in the browser console:

``` js
document.querySelectorAll('link[rel=stylesheet]').forEach(function (l) {
  if (l.href.indexOf('yourFile.css') !== -1) { l.disabled = true; }
});
```

Only your input should change. If it does not, your selectors do not
match anything.
