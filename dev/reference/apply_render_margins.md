# Apply standard render-time margin layout to a plotly figure

The `renderPlotly` block in every plot module server applies the same
user-configurable margins. This helper extracts that block into one
call.

## Usage

``` r
apply_render_margins(fig, input)
```

## Arguments

- fig:

  A plotly figure object.

- input:

  Shiny input object. Expected to contain `margin.t`, `margin.b`,
  `margin.l`, and `margin.r`.

## Value

The built plotly figure with margins applied.

## Details

The inputs are minimums: a side is widened to the room what is drawn
beyond the plot area there needs, when the input leaves less. That room
is recorded by
[`axis_titles_as_annotations()`](https://j-andrews7.github.io/VizModules/dev/reference/axis_titles_as_annotations.md)
(axis titles and the main title),
[`add_size_legend()`](https://j-andrews7.github.io/VizModules/dev/reference/add_size_legend.md)
(on the right), and
[`piePlot()`](https://j-andrews7.github.io/VizModules/dev/reference/piePlot.md),
[`radarPlot()`](https://j-andrews7.github.io/VizModules/dev/reference/radarPlot.md),
and
[`parallelCoordinatesPlot()`](https://j-andrews7.github.io/VizModules/dev/reference/parallelCoordinatesPlot.md)
(their titles and outer labels). A main title typed into the plot
arrives after the margins are set, so
[`finalize_manual_edits()`](https://j-andrews7.github.io/VizModules/dev/reference/finalize_manual_edits.md)
widens the top margin for that one.

The margins are written into the built figure, rather than queued with
`plotly::layout()`, because building a parallel coordinates plot drops a
queued top margin.

## Author

Jacob Martin

## Examples

``` r
fig <- plotly::plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
input <- list(margin.t = 40, margin.b = 40, margin.l = 40, margin.r = 40)
apply_render_margins(fig, input)

{"x":{"visdat":{"1a544840d861":["function () ","plotlyVisDat"]},"cur_data":"1a544840d861","attrs":{"1a544840d861":{"x":{},"y":{},"mode":"markers","alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"scatter"}},"layout":{"margin":{"b":40,"l":40,"t":40,"r":40,"autoexpand":true},"xaxis":{"domain":[0,1],"automargin":true,"title":"wt"},"yaxis":{"domain":[0,1],"automargin":true,"title":"mpg"},"hovermode":"closest","showlegend":false},"source":"A","config":{"modeBarButtonsToAdd":["hoverclosest","hovercompare"],"showSendToCloud":false},"data":[{"x":[2.6200000000000001,2.875,2.3199999999999998,3.2149999999999999,3.4399999999999999,3.46,3.5699999999999998,3.1899999999999999,3.1499999999999999,3.4399999999999999,3.4399999999999999,4.0700000000000003,3.73,3.7799999999999998,5.25,5.4240000000000004,5.3449999999999998,2.2000000000000002,1.615,1.835,2.4649999999999999,3.52,3.4350000000000001,3.8399999999999999,3.8450000000000002,1.9350000000000001,2.1400000000000001,1.5129999999999999,3.1699999999999999,2.77,3.5699999999999998,2.7799999999999998],"y":[21,21,22.800000000000001,21.399999999999999,18.699999999999999,18.100000000000001,14.300000000000001,24.399999999999999,22.800000000000001,19.199999999999999,17.800000000000001,16.399999999999999,17.300000000000001,15.199999999999999,10.4,10.4,14.699999999999999,32.399999999999999,30.399999999999999,33.899999999999999,21.5,15.5,15.199999999999999,13.300000000000001,19.199999999999999,27.300000000000001,26,30.399999999999999,15.800000000000001,19.699999999999999,15,21.399999999999999],"mode":"markers","type":"scatter","marker":{"color":"rgba(31,119,180,1)","line":{"color":"rgba(31,119,180,1)"}},"error_y":{"color":"rgba(31,119,180,1)"},"error_x":{"color":"rgba(31,119,180,1)"},"line":{"color":"rgba(31,119,180,1)"},"xaxis":"x","yaxis":"y","frame":null}],"highlight":{"on":"plotly_click","persistent":false,"dynamic":false,"selectize":false,"opacityDim":0.20000000000000001,"selected":{"opacity":1},"debounce":0},"shinyEvents":["plotly_hover","plotly_click","plotly_selected","plotly_relayout","plotly_brushed","plotly_brushing","plotly_clickannotation","plotly_doubleclick","plotly_deselect","plotly_afterplot","plotly_sunburstclick"],"base_url":"https://plot.ly",".vizmodules_built":true},"evals":[],"jsHooks":[]}
# Axis titles placed beside their tick labels widen a margin too narrow for them.
fig <- plotly::layout(fig, xaxis = list(title = "Weight"), yaxis = list(title = "MPG"))
fig <- axis_titles_as_annotations(fig)
apply_render_margins(fig, list(margin.l = 10, margin.b = 10))$x$layout$margin
#> $b
#> [1] 47
#> 
#> $l
#> [1] 45
#> 
#> $t
#> [1] 25
#> 
#> $r
#> [1] 10
#> 
#> $autoexpand
#> [1] TRUE
#> 
```
