# Put box traces back on the positions ggplot2 dodged them to

Rewrites the category positions of every box trace in a
[`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html) figure (its
`x`, or its `y` when the boxes are horizontal, as
[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
draws them) so the boxes sit where `ggplot2` placed them, then switches
`boxmode` to `"overlay"` so plotly.js leaves them alone.

## Usage

``` r
align_box_positions(fig, dodge.width = 1, box.width = 0.8)
```

## Arguments

- fig:

  A plotly figure object containing one or more box traces.

- dodge.width:

  Width the groups at one x position are dodged across. Must match the
  dodge the figure's `ggplot` was built with: 0.9 for
  [`plotthis::BoxPlot()`](https://pwwang.github.io/plotthis/reference/boxviolinplot.html),
  and `vlnplot.width` for `dittoViz` and `dittoSeq`.

- box.width:

  Fraction of its slot each box fills, between 0 and 1.

## Value

The figure with explicit positions and `width` on every box trace and
`boxmode = "overlay"` in the layout.

## Details

`plotly`'s boxplot conversion rebuilds box traces from the layer's
*prestats* data, so they arrive carrying the raw x category index and
none of `ggplot2`'s dodge. Point, violin and errorbar traces keep the
positions `ggplot2` computed. `boxmode = "group"` then dodges the boxes
by plotly.js' own rule – one slot per box trace in the subplot – while
`ggplot2` gave every other layer one slot per group *present at that x
position*. Where a group is missing from some x categories the two
disagree and the boxes no longer line up over their points.

Which x positions each box trace occupies is exactly the presence
information needed to redo the dodge, so no data frame is required.
Traces are ranked in the order
[`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html) emitted
them, which follows factor level order, matching how `ggplot2` assigns
slots. Each facet panel is dodged independently, as `ggplot2` does per
panel, and a panel is identified by its *pair* of axes:
[`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html) gives every
panel its own x axis only when the x scale is free, and otherwise shares
one x axis down a whole facet column, so the x axis alone would merge
the panels stacked in that column.

plotly only accepts one `width` per trace, so boxes are drawn a constant
width everywhere (taken from the most crowded x position) rather than
widening where a group is absent. This keeps the widths plotly.js was
already drawing and matches the jitter cloud, whose width is also
constant.

## See also

[`scale_violin_widths()`](https://j-andrews7.github.io/VizModules/reference/scale_violin_widths.md)

## Author

Jared Andrews

## Examples

``` r
library(ggplot2)
p <- ggplot(mtcars, aes(factor(cyl), mpg, fill = factor(am))) +
    geom_boxplot(position = position_dodge(width = 0.8))
align_box_positions(plotly::ggplotly(p), dodge.width = 0.8)

{"x":{"data":[{"x":[1.8,1.8,1.8,1.8,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,2.7999999999999998,0.80000000000000004,0.80000000000000004,0.80000000000000004],"y":[17.800000000000001,21.399999999999999,18.100000000000001,19.199999999999999,18.699999999999999,17.300000000000001,14.699999999999999,19.199999999999999,14.300000000000001,16.399999999999999,10.4,10.4,15.199999999999999,15.199999999999999,13.300000000000001,15.5,22.800000000000001,21.5,24.399999999999999],"hoverinfo":"y","type":"box","fillcolor":"rgba(248,118,109,1)","marker":{"opacity":null,"outliercolor":"rgba(0,0,0,1)","line":{"width":1.8897637795275593,"color":"rgba(0,0,0,1)"},"size":5.6692913385826778},"line":{"color":"rgba(51,51,51,1)","width":1.8897637795275593},"name":"0","legendgroup":"0","showlegend":true,"xaxis":"x","yaxis":"y","width":0.32000000000000006,"frame":null},{"x":[2.2000000000000002,2.2000000000000002,2.2000000000000002,1.2,1.2,1.2,1.2,1.2,1.2,1.2,1.2,3.2000000000000002,3.2000000000000002],"y":[21,21,19.699999999999999,22.800000000000001,33.899999999999999,30.399999999999999,30.399999999999999,32.399999999999999,26,21.399999999999999,27.300000000000001,15.800000000000001,15],"hoverinfo":"y","type":"box","fillcolor":"rgba(0,191,196,1)","marker":{"opacity":null,"outliercolor":"rgba(0,0,0,1)","line":{"width":1.8897637795275593,"color":"rgba(0,0,0,1)"},"size":5.6692913385826778},"line":{"color":"rgba(51,51,51,1)","width":1.8897637795275593},"name":"1","legendgroup":"1","showlegend":true,"xaxis":"x","yaxis":"y","width":0.32000000000000006,"frame":null}],"layout":{"margin":{"t":23.305936073059364,"r":7.3059360730593621,"b":37.260273972602747,"l":37.260273972602747},"plot_bgcolor":"rgba(235,235,235,1)","paper_bgcolor":"rgba(255,255,255,1)","font":{"color":"rgba(0,0,0,1)","family":"","size":14.611872146118724},"xaxis":{"domain":[0,1],"automargin":true,"type":"linear","autorange":false,"range":[0.40000000000000002,3.6000000000000001],"tickmode":"array","ticktext":["4","6","8"],"tickvals":[1,2,3],"categoryorder":"array","categoryarray":["4","6","8"],"nticks":null,"ticks":"outside","tickcolor":"rgba(51,51,51,1)","ticklen":3.6529680365296811,"tickwidth":0.66417600664176002,"showticklabels":true,"tickfont":{"color":"rgba(77,77,77,1)","family":"","size":11.68949771689498},"tickangle":-0,"showline":false,"linecolor":null,"linewidth":0,"showgrid":true,"gridcolor":"rgba(255,255,255,1)","gridwidth":0.66417600664176002,"zeroline":false,"anchor":"y","title":{"text":"factor(cyl)","font":{"color":"rgba(0,0,0,1)","family":"","size":14.611872146118724}},"hoverformat":".2f"},"yaxis":{"domain":[0,1],"automargin":true,"type":"linear","autorange":false,"range":[9.2249999999999996,35.074999999999996],"tickmode":"array","ticktext":["10","15","20","25","30","35"],"tickvals":[10,15,20,25,30,35],"categoryorder":"array","categoryarray":["10","15","20","25","30","35"],"nticks":null,"ticks":"outside","tickcolor":"rgba(51,51,51,1)","ticklen":3.6529680365296811,"tickwidth":0.66417600664176002,"showticklabels":true,"tickfont":{"color":"rgba(77,77,77,1)","family":"","size":11.68949771689498},"tickangle":-0,"showline":false,"linecolor":null,"linewidth":0,"showgrid":true,"gridcolor":"rgba(255,255,255,1)","gridwidth":0.66417600664176002,"zeroline":false,"anchor":"x","title":{"text":"mpg","font":{"color":"rgba(0,0,0,1)","family":"","size":14.611872146118724}},"hoverformat":".2f"},"shapes":[],"showlegend":true,"legend":{"bgcolor":"rgba(255,255,255,1)","bordercolor":"transparent","borderwidth":1.8897637795275593,"font":{"color":"rgba(0,0,0,1)","family":"","size":11.68949771689498},"title":{"text":"factor(am)","font":{"color":"rgba(0,0,0,1)","family":"","size":14.611872146118724}}},"hovermode":"closest","barmode":"relative","boxmode":"overlay"},"config":{"doubleClick":"reset","modeBarButtonsToAdd":["hoverclosest","hovercompare"],"showSendToCloud":false},"source":"A","attrs":{"19256d2cdeb9":{"x":{},"y":{},"fill":{},"type":"box"}},"cur_data":"19256d2cdeb9","visdat":{"19256d2cdeb9":["function (y) ","x"]},"highlight":{"on":"plotly_click","persistent":false,"dynamic":false,"selectize":false,"opacityDim":0.20000000000000001,"selected":{"opacity":1},"debounce":0},"shinyEvents":["plotly_hover","plotly_click","plotly_selected","plotly_relayout","plotly_brushed","plotly_brushing","plotly_clickannotation","plotly_doubleclick","plotly_deselect","plotly_afterplot","plotly_sunburstclick"],"base_url":"https://plot.ly"},"evals":[],"jsHooks":[]}
```
