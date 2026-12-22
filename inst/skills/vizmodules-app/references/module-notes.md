# Notes on single modules

Read only the section for the module you are using.

## `ComplexHeatmap_Heatmap`

**Setup.** It needs the Bioconductor packages ComplexHeatmap, InteractiveComplexHeatmap, and circlize, and
gives an error with install instructions without them. If your app must run without them, check with
`requireNamespace()`. The output is not plotly, so there is no Plotly tab and annotations cannot be
dragged.

**Data** is a data frame, or a list when you have details about the matrix columns:

```r
ComplexHeatmap_HeatmapServer("h", data = reactive(list(
    matrix             = example_heatmap_matrix,       # numeric columns, plus row names and annotations
    column_annotations = example_heatmap_column_data   # one row per matrix column
)))
```

**Output functions**

- `ComplexHeatmap_HeatmapOutputUI()`: the whole interactive widget.
- `ComplexHeatmap_HeatmapMainOutputUI()`, `...SubOutputUI()`, and `...InfoOutputUI()`: its three parts, to
  place separately.
- `ComplexHeatmap_HeatmapStaticOutputUI()`: a plain image that fills its container, with no hover or
  selection. Use it to avoid the widget's border, buttons, and fixed width.

**Inputs**

- `row_annotations` and `column_annotations` are lists of rows with `column` and `side`.
- `column_key` names the column of the annotation table that matches the matrix column names.
- `row_filter` and `column_filter` are expressions. `row_filter` uses the matrix data frame's columns.
  `column_filter` uses `column` (the matrix column name) and the annotation columns, as in
  `condition == "Disease"`. Filtering happens before scaling and clustering.
- `row_split_by = "Annotation"` with `row_split_cols` splits rows by annotation values, and the same for
  `column_`. Splits show their group names as titles. To remove them, set
  `show_row_slice_titles = FALSE`. An empty `row_title` does not.

## `dittoViz_freqPlot`

It counts how often each level of `var` occurs within each `sample.by` value, and draws one facet panel
per level with one point per sample. The axis limits, statistics, labels, and download all describe
those frequencies. `scale` chooses percent or count.

Each sample must belong to one group. Without repeated samples per group, each group is a single point.
`example_composition` has the right structure.

## `linePlot`

Shows an interval around each point as error bars (`error.bar`, TRUE), a ribbon (`error.ribbon`, FALSE), or
both.

| Input ID | Values |
|---|---|
| `error.bar.type` | `"sd"` (default), `"sem"`, `"ci95"`, `"columns"` |
| `error.bar.ci.method` | `"normal"` (default), `"t"` |
| `error.lower`, `error.upper` | Columns with the bounds, for `"columns"` |
| `error.bar.colour`, `error.bar.width`, `error.ribbon.opacity` | Appearance |

`"sd"`, `"sem"`, and `"ci95"` summarize the Y values in each x category, so X must be categorical, or
numeric with `x.adjustment = "as.factor"`. Use `"columns"` for bounds you have already computed. It works
with any X.

## `dittoViz_scatterPlot`

**Point size.** `size` applies when `size.by` is not set. With `size.by`, points range from `size.min` (1) to
`size.max` (6). `size.scale.min` and `size.scale.max` set the values drawn at those sizes.
`plotthis_DotPlot` has the same inputs. `size.legend.x` and `size.legend.y` place the size legend.

**Marginal plots.** `marginal.x` (above) and `marginal.y` (right) take any of `"density"`, `"histogram"`, and
`"rug"`. There is one distribution per color group. They are not drawn with `split.by` or on a
categorical axis. Related inputs: `marginal.x.size` and `marginal.y.size` (0.15), `marginal.opacity` (0.5),
`marginal.bins` (30), `marginal.binwidth`, `marginal.density.adjust` (1), `marginal.rug.height` (0.3),
`marginal.rug.width` (1), and `marginal.axes` (FALSE).

**Trajectories.** Paths through the median of each group, in the order given:

```r
defaults = list(trajectory.group.by = "cluster", add.trajectory.by.groups = list(c("A", "B", "C")))
```

**Fitted lines.** `best.fit = TRUE` draws a line of best fit. For other models:

```r
defaults = list(
    custom.model.enable = TRUE,
    custom.models = list(models1 = list(
        model_type = "lm", formula = "revenue ~ units", line_colour = "#1F77B4", line_width = 2
    ))
)
```

The formula's left side must be the plotted Y column alone. Models are fitted to the values as plotted. To
add model types, see `vizmodules-custom-module`.
