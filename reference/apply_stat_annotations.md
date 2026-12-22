# Apply statistical annotation shapes and annotations to a plotly figure

Appends the shapes and annotations from
[`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md)
to an existing plotly figure's layout, raising the y-axis top when the
brackets need more room than the requested range gives them.

## Usage

``` r
apply_stat_annotations(fig, stat_result, y.min = NULL, y.max = NULL)
```

## Arguments

- fig:

  A plotly figure object.

- stat_result:

  List with `annotations`, `shapes`, and `y.max` as returned by
  [`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md).

- y.min:

  Numeric or NULL; minimum y-axis value. If NULL (or not finite), the
  existing y-axis bottom is kept, falling back to the data minimum.

- y.max:

  Numeric or NULL; the maximum the caller asked for. The drawn top is
  the larger of this and the height the brackets need. If NULL, the
  figure's existing top is used for that comparison.

## Value

The modified plotly figure.

## Details

The axis is only ever raised, never lowered: a top asked for through
`y.max` (or already on the figure) is kept when it is above the
brackets, so turning statistics on cannot silently undo a y-axis maximum
the user chose. Reserve the room up front with
[`stat_bracket_y_max()`](https://j-andrews7.github.io/VizModules/reference/stat_bracket_y_max.md)
and this becomes a no-op.

When `stat_result` came from `create_stat_annotations(free.y = TRUE)`,
each panel's y-axis is raised to fit its own brackets and keeps its own
bottom, and `y.min`/`y.max` are ignored: a single limit shared by every
panel would undo the free scale.

The range is written straight into the figure's layout. Anything later
queued with `plotly::layout()` that sets the axis range will still
override it when the figure is built.

## Author

Jared Andrews

## Examples

``` r
stats_df <- compute_pairwise_stats(
    df = example_iris,
    x = "Species",
    y = "Sepal.Length",
    test = "wilcox.test"
)
fig <- plotly::plot_ly(
    data = example_iris, x = ~Species, y = ~Sepal.Length, type = "box"
)
stat_result <- create_stat_annotations(
    stats_df = stats_df,
    fig = fig,
    df = example_iris,
    x = "Species",
    y = "Sepal.Length",
    display = "symbol"
)
apply_stat_annotations(fig, stat_result)

{"x":{"visdat":{"1956432b24ac":["function () ","plotlyVisDat"]},"cur_data":"1956432b24ac","attrs":{"1956432b24ac":{"x":{},"y":{},"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"box"}},"layout":{"margin":{"b":40,"l":60,"t":25,"r":10},"shapes":[{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":0.024999999999999911,"x1":0.024999999999999911,"y0":8.0440000000000005,"y1":8.1159999999999997},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":0.024999999999999911,"x1":0.97500000000000009,"y0":8.1159999999999997,"y1":8.1159999999999997},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":0.97500000000000009,"x1":0.97500000000000009,"y0":8.0440000000000005,"y1":8.1159999999999997},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":1.0249999999999999,"x1":1.0249999999999999,"y0":8.0440000000000005,"y1":8.1159999999999997},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":1.0249999999999999,"x1":1.9750000000000001,"y0":8.1159999999999997,"y1":8.1159999999999997},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":1.9750000000000001,"x1":1.9750000000000001,"y0":8.0440000000000005,"y1":8.1159999999999997},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":0.024999999999999911,"x1":0.024999999999999911,"y0":8.2600000000000016,"y1":8.3320000000000007},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":0.024999999999999911,"x1":1.9750000000000001,"y0":8.3320000000000007,"y1":8.3320000000000007},{"type":"line","line":{"color":"#000000","width":1},"xref":"x","yref":"y","x0":1.9750000000000001,"x1":1.9750000000000001,"y0":8.2600000000000016,"y1":8.3320000000000007}],"annotations":[{"text":"****","x":0.5,"y":8.2599999999999998,"xref":"x","yref":"y","showarrow":false,"font":{"size":12,"color":"#000000"}},{"text":"****","x":1.5,"y":8.2599999999999998,"xref":"x","yref":"y","showarrow":false,"font":{"size":12,"color":"#000000"}},{"text":"****","x":1,"y":8.4760000000000009,"xref":"x","yref":"y","showarrow":false,"font":{"size":12,"color":"#000000"}}],"yaxis":{"domain":[0,1],"automargin":true,"range":[4.2121599999999999,8.6920000000000002],"title":"Sepal.Length"},"xaxis":{"domain":[0,1],"automargin":true,"title":"Species","type":"category","categoryorder":"array","categoryarray":["setosa","versicolor","virginica"]},"hovermode":"closest","showlegend":false},"source":"A","config":{"modeBarButtonsToAdd":["hoverclosest","hovercompare"],"showSendToCloud":false},"data":[{"fillcolor":"rgba(31,119,180,0.5)","x":["setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","setosa","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","versicolor","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica","virginica"],"y":[5.0999999999999996,4.9000000000000004,4.7000000000000002,4.5999999999999996,5,5.4000000000000004,4.5999999999999996,5,4.4000000000000004,4.9000000000000004,5.4000000000000004,4.7999999999999998,4.7999999999999998,4.2999999999999998,5.7999999999999998,5.7000000000000002,5.4000000000000004,5.0999999999999996,5.7000000000000002,5.0999999999999996,5.4000000000000004,5.0999999999999996,4.5999999999999996,5.0999999999999996,4.7999999999999998,5,5,5.2000000000000002,5.2000000000000002,4.7000000000000002,4.7999999999999998,5.4000000000000004,5.2000000000000002,5.5,4.9000000000000004,5,5.5,4.9000000000000004,4.4000000000000004,5.0999999999999996,5,4.5,4.4000000000000004,5,5.0999999999999996,4.7999999999999998,5.0999999999999996,4.5999999999999996,5.2999999999999998,5,7,6.4000000000000004,6.9000000000000004,5.5,6.5,5.7000000000000002,6.2999999999999998,4.9000000000000004,6.5999999999999996,5.2000000000000002,5,5.9000000000000004,6,6.0999999999999996,5.5999999999999996,6.7000000000000002,5.5999999999999996,5.7999999999999998,6.2000000000000002,5.5999999999999996,5.9000000000000004,6.0999999999999996,6.2999999999999998,6.0999999999999996,6.4000000000000004,6.5999999999999996,6.7999999999999998,6.7000000000000002,6,5.7000000000000002,5.5,5.5,5.7999999999999998,6,5.4000000000000004,6,6.7000000000000002,6.2999999999999998,5.5999999999999996,5.5,5.5,6.0999999999999996,5.7999999999999998,5,5.5999999999999996,5.7000000000000002,5.7000000000000002,6.2000000000000002,5.0999999999999996,5.7000000000000002,6.2999999999999998,5.7999999999999998,7.0999999999999996,6.2999999999999998,6.5,7.5999999999999996,4.9000000000000004,7.2999999999999998,6.7000000000000002,7.2000000000000002,6.5,6.4000000000000004,6.7999999999999998,5.7000000000000002,5.7999999999999998,6.4000000000000004,6.5,7.7000000000000002,7.7000000000000002,6,6.9000000000000004,5.5999999999999996,7.7000000000000002,6.2999999999999998,6.7000000000000002,7.2000000000000002,6.2000000000000002,6.0999999999999996,6.4000000000000004,7.2000000000000002,7.4000000000000004,7.9000000000000004,6.4000000000000004,6.2999999999999998,6.0999999999999996,7.7000000000000002,6.2999999999999998,6.4000000000000004,6,6.9000000000000004,6.7000000000000002,6.9000000000000004,5.7999999999999998,6.7999999999999998,6.7000000000000002,6.7000000000000002,6.2999999999999998,6.5,6.2000000000000002,5.9000000000000004],"type":"box","marker":{"color":"rgba(31,119,180,1)","line":{"color":"rgba(31,119,180,1)"}},"line":{"color":"rgba(31,119,180,1)"},"xaxis":"x","yaxis":"y","frame":null}],"highlight":{"on":"plotly_click","persistent":false,"dynamic":false,"selectize":false,"opacityDim":0.20000000000000001,"selected":{"opacity":1},"debounce":0},"shinyEvents":["plotly_hover","plotly_click","plotly_selected","plotly_relayout","plotly_brushed","plotly_brushing","plotly_clickannotation","plotly_doubleclick","plotly_deselect","plotly_afterplot","plotly_sunburstclick"],"base_url":"https://plot.ly"},"evals":[],"jsHooks":[]}
```
