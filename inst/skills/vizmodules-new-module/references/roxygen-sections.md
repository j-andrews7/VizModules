# Documenting the inputs

The `*InputsUI()` help page needs three sections. Users look there for input IDs. Go through the plotting
function's arguments and put each one in the first section or the second.

```r
#' @section Plot parameters not implemented or with altered functionality:
#' The following [plotthis::AreaPlot()] parameters are not available via UI inputs:
#'
#' - `xlab`, `ylab`, `title` - Labels (plotly allows interactive editing)
#' - `subtitle` - Plot subtitle (not supported in plotly)
#' - `legend.position` - Legend positioning (plotly allows interactive repositioning)
#' - `split_by` - Split variable (returns a patchwork object, not supported in plotly), use `facet_by` instead
#' - `palette` - Managed internally via the palette selection UI
#'
#' @section Plot parameters and defaults:
#' The following [plotthis::AreaPlot()] parameters can be accessed via UI inputs and/or the `defaults` argument:
#'
#' - `x.data` - X-axis variable, `x` in the function (UI: "X Values", default: 2nd categorical variable)
#' - `alpha` - Area fill transparency (UI: "Alpha", default: 1)
#'
#' @section Parameters controlling additional functionality:
#' The following parameters implementing new functionality or controlling plotly-specific features are also available:
#'
#' - `axis.title.font.size` - Axis title font size (UI: "Axis Title Size", default: 18)
#' - `hline.intercepts` - Y-coordinates for horizontal reference lines (UI: "Y-intercepts", default: "")
#' - `palette.colours` - Named character vector mapping group levels to colors (UI: "Plot colors")
```

- Give the input ID where it differs from the argument name.
- In the first section, include anything `ggplotly()` changes or drops.
- For the third, copy the entries for the standard tabs from a module that has the same ones.

Every exported function also needs a title, `@param` for each argument, `@return`, `@author`, `@export`,
`@seealso`, and runnable `@examples` with a bundled dataset.
