# Generate uniform Plotly input UI

Creates a standardized tagList of Plotly-specific inputs used across all
plot modules. Includes interactive download controls, plot margin
adjustments, and user-drawn shape styling for Plotly's drawing tools.
(Subplot spacing controls live in each module's "Facet" tab via
[`uniform_subplot_spacing_inputs_ui()`](https://j-andrews7.github.io/VizModules/dev/reference/uniform_subplot_spacing_inputs_ui.md).)

## Usage

``` r
uniform_plotly_inputs_ui(ns, defaults = NULL, include.shapes = TRUE)
```

## Arguments

- ns:

  A namespace function, typically created by `NS(id)`.

- defaults:

  A named list of default values for the inputs.

- include.shapes:

  Logical; whether to include the controls styling shapes drawn with
  plotly's drawing tools. Pass `FALSE` for plots without cartesian axes
  (pie, radar, parallel coordinates), where those tools do not work.
  Default is `TRUE`.

## Value

A `tagList` containing the Plotly input UI elements.

## Details

The margins (40 pixels at the top, 30 on the other sides, by default)
are minimums:
[`apply_render_margins()`](https://j-andrews7.github.io/VizModules/dev/reference/apply_render_margins.md)
widens one that is too narrow to show what is drawn beyond the plot area
there, such as the plot title, an axis title beside its tick labels, or
a size legend.

## Author

Jared Andrews

## Examples

``` r
if (FALSE) { # interactive()
ns <- shiny::NS("plot")
uniform_plotly_inputs_ui(ns)
}
```
