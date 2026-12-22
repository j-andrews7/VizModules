# Module inventory

Input IDs for `defaults` and `hide.inputs`, and tab names for `hide.tabs`. Function names are
`<module>InputsUI()`, `<module>OutputUI()`, `<module>Server()`, and `<module>App()`. Capitalization
matters: `dittoViz_scatterPlot`, but `plotthis_BoxPlot`.

## Columns to plot

| Module | Input IDs | Color key |
|---|---|---|
| `dittoViz_scatterPlot` | `x.by` `y.by` `color.by` `shape.by` `size.by` `split.by` | `color.panel` |
| `dittoViz_yPlot` | `var` `group.by` `color.by` `shape.by` `split.by` `plots` `y.min` `y.max` `x.order` | `palette.colours` |
| `dittoViz_freqPlot` | `var` `sample.by` `group.by` `color.by` `vars.use` `plots` `scale` `max.normalize` `y.min` `y.max` `x.order` | `palette.colours` |
| `plotthis_BoxPlot` | `x.data` `y.data` `group.by` `facet.by` `add.points` `y.min` `y.max` `x.order` `sort_x` | `palette.colours` |
| `plotthis_BarPlot` | `x.data` `y.data` `group.by` `fill.by` `facet.by` `y.min` `y.max` `x.order` | `palette.colours` |
| `plotthis_SplitBarPlot` | `x.data` `y.data` `fill.by` `facet.by` `x.min` `x.max` | `palette.colours` |
| `plotthis_AreaPlot` | `x.data` `y.data` `group.by` `facet.by` | `palette.colours` |
| `plotthis_DensityPlot`, `plotthis_Histogram` | `x.data` `group.by` `facet.by` | `palette.colours` |
| `plotthis_DotPlot` | `x.data` `y.data` `fill.by` `size.by` `facet.by` | `palette.name` (one palette name) |
| `linePlot` | `x.value` `y.value` `group.by` `facet.by` | `palette.colours` |
| `dumbbellPlot` | `x.value` `y.value` `colour.by` `facet.by` | `palette.colours` |
| `piePlot` | `labels` `values` | `slice.colors` |
| `radarPlot` | `r` `theta` `group` | `trace.colors` |
| `parallelCoordinatesPlot` | `dimensions` `color.by` | `palette.colours` |
| `ComplexHeatmap_Heatmap` | `matrix.cols` `rowname.col` (see `module-notes.md`) | `low_color` `mid_color` `high_color` (one color each) |

Unless noted, the color key takes a vector named by group, such as `c(Healthy = "#0072B2")`.

## Tabs

| Module | Tabs |
|---|---|
| `dittoViz_scatterPlot` | Data, Adjustments, Points, Colors, Facet, Annotations, Legend, Trajectory, Marginals, Plotly, Extras, Lines, Axes |
| `dittoViz_yPlot` | Data, Adjustments, Jitter, Box, Violin, Ridge, Stats, Facet, Annotations, Legend, Plotly, Axes, Lines |
| `dittoViz_freqPlot` | Data, Scale, Jitter, Box, Violin, Ridge, Stats, Facet, Annotations, Legend, Plotly, Axes, Lines |
| `plotthis_BoxPlot` | Data, Adjustments, Highlight, Facet, Stats, Legend, Plotly, Axes, Lines |
| `plotthis_BarPlot`, `plotthis_SplitBarPlot` | Data, Facet, Aesthetics, Adjustments, Legend, Plotly, Axes, Lines |
| `plotthis_DensityPlot`, `plotthis_Histogram` | Data, Facet, Aesthetics, Rug, Legend, Plotly, Axes, Lines |
| `plotthis_AreaPlot`, `plotthis_DotPlot`, `linePlot`, `dumbbellPlot` | Data, Facet, Aesthetics, Legend, Plotly, Axes, Lines |
| `piePlot` | Data, Aesthetics, Labels, Title & Legend, Plotly |
| `radarPlot` | Data, Aesthetics, Axes, Title & Legend, Plotly |
| `parallelCoordinatesPlot` | Data, Aesthetics, Labels, Title, Plotly |
| `ComplexHeatmap_Heatmap` | Matrix, Filter, Colors, Clustering, Labels, Annotations |

## Shared inputs

These are the same in every module with the tab. Defaults are in parentheses.

- **Axes**: `axis.title.font.size` (18), `title.font.size` (26), `axis.showline` (TRUE), `show.grid.x` and
  `show.grid.y` (TRUE), `axis.tickfont.size.x` and `.y` (12), `axis.tickangle.x` and `.y` (0),
  `axis.scientific` (FALSE). `axis.padding.x` and `.y` (NA) set the space around the data, for an axis
  with no limit inputs. All are in `?uniform_axes_inputs_ui`.
- **Legend**: `legend.show` (TRUE), `legend.title.size` (14), `legend.text.size` (12), `legend.font.family`,
  `legend.font.color`. Not in `piePlot` or `radarPlot`, which use `show.legend` and `legend.font.size`.
- **Lines**: `hline.intercepts`, `vline.intercepts`, `abline.slopes`, `abline.intercepts`. Each is a string
  with commas between values, as are `hline.colors`, `hline.widths`, `hline.linetypes`, and
  `hline.opacities` (and the same for `vline` and `abline`).
- **Plotly**: `download.format`, `margin.t` (40), `margin.b`, `margin.l`, and `margin.r` (30). Margins are
  minimums, and grow to fit labels.
- **Stats**: see `stats-tab.md`.

## Example datasets

| Dataset | Columns | Suits |
|---|---|---|
| `example_rnaseq` | `cell_type` `gene` `condition` `replicate`; `log2_cpm` `avg_expression` `neg_log10_pval` | Grouped comparisons |
| `example_demographics` | `department` `job_level` `gender` `work_mode` `employee_id`; `age` `salary` `satisfaction` `performance` `tenure_years` `weekly_hours` | Box plots, highlights |
| `example_sales` | `region` `year` `month` `product_line` `sale_id`; `revenue` `units` `profit` | Scatter, fit lines |
| `example_composition` | `cell_id` `sample` `condition` `batch` `cell_type`; `n_genes` `percent_mito` | `dittoViz_freqPlot` |
| `example_heatmap_matrix`, `example_heatmap_column_data` | Genes by samples, and sample details | `ComplexHeatmap_Heatmap` |
| `example_markers` | `cell_type` `gene`; `avg_expression` `pct_expressed` | Dot plot |
| `example_population` | `year` `age_group` `record_id`; `count` | Area plot |
| `example_bar` | `Group` `Type`; `Values` `Numbers` `Score` | Bar plot |
| `example_skills` | `category` `player`; `value` | Radar plot |
| `example_school_earnings` | `School` `Group`; `Women` `Men` | Dumbbell plot |
| `example_iris`, `example_mtcars` | As in `iris` and `mtcars` | Anything |

`dittoViz::barPlot` and `dittoViz::scatterHexPlot` have no module.
