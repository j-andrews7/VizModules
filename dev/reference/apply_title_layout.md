# Apply plot title styling to a plotly figure

Applies title font settings from the Shiny input object to an existing
plotly figure. The title is centered horizontally on `title_x` and, by
default, sits 10 pixels above the top of the plot area whatever the
figure's height;
[`axis_titles_as_annotations()`](https://j-andrews7.github.io/VizModules/dev/reference/axis_titles_as_annotations.md)
raises it further above any facet strip titles.
[`finalize_manual_edits()`](https://j-andrews7.github.io/VizModules/dev/reference/finalize_manual_edits.md)
widens the top margin to fit a title typed into the plot.

## Usage

``` r
apply_title_layout(plot, input, isolate_fn, title_y = NULL, title_x = 0.5)
```

## Arguments

- plot:

  A plotly figure object.

- input:

  Shiny input object containing title font fields.

- isolate_fn:

  Function to isolate reactive values.

- title_y:

  `NULL` (the default) to place the title just above the plot area, or a
  number to place its top at that fraction of the figure's height
  instead, which puts it closer to or further from the plot as the
  figure is drawn shorter or taller.

- title_x:

  Numeric position for the title in the plotly layout.

## Value

The modified plotly figure with updated title styling.

## Author

Jacob Martin

## Examples

``` r
if (FALSE) { # \dontrun{
p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
input <- list(
    title.font.size = 16, title.font.family = "Arial", title.font.color = "black"
)
apply_title_layout(p, input, isolate_fn = identity)
} # }
```
