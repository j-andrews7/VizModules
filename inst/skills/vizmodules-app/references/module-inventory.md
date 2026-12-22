# VizModules module inventory

Function names follow `<Module>InputsUI` / `<Module>OutputUI` / `<Module>Server` /
`<Module>App` for every row. Note the capitalisation: the dittoViz modules are
`dittoViz_scatterPlot*` and `dittoViz_yPlot*` (lowercase plot name), the plotthis ones
are `plotthis_BoxPlot*` etc. (capitalised).

## Column-mapping keys and colour keys

These are the `defaults` / `hide.inputs` keys you will actually use. **They are not
uniform across modules** — check the row before writing a key.

| Module | Wraps | Mapping keys | Colour key | Stats tab |
|---|---|---|---|---|
| `dittoViz_scatterPlot` | `dittoViz::scatterPlot` | `x.by` `y.by` `color.by` `shape.by` `size.by` `split.by` | `color.panel` | — |
| `dittoViz_yPlot` | `dittoViz::yPlot` | `var` `group.by` `color.by` `shape.by` `split.by` `plots` `y.min` `y.max` | `palette.colours` | **yes** |
| `plotthis_AreaPlot` | `plotthis::AreaPlot` | `x.data` `y.data` `group.by` `facet.by` | `palette.colours` | — |
| `plotthis_BarPlot` | `plotthis::BarPlot` | `x.data` `y.data` `group.by` `fill.by` `facet.by` `y.min` `y.max` | `palette.colours` | — |
| `plotthis_BoxPlot` | `plotthis::BoxPlot` | `x.data` `y.data` `group.by` `facet.by` `y.min` `y.max` | `palette.colours` | **yes** |
| `plotthis_DensityPlot` | `plotthis::DensityPlot` | `x.data` `group.by` `facet.by` | `palette.colours` | — |
| `plotthis_DotPlot` | `plotthis::DotPlot` | `x.data` `y.data` `fill.by` `size.by` `facet.by` | `palette.name` (continuous) | — |
| `plotthis_Histogram` | `plotthis::Histogram` | `x.data` `group.by` `facet.by` | `palette.colours` | — |
| `plotthis_SplitBarPlot` | `plotthis::SplitBarPlot` | `x.data` `y.data` `fill.by` `facet.by` `x.min` `x.max` | `palette.colours` | — |
| `linePlot` | native (`linePlot()`) | `x.value` `y.value` `group.by` `facet.by` | `palette.colours` | — |
| `dumbbellPlot` | native (`dumbbellPlot()`) | `x.value` `y.value` `colour.by` `facet.by` | `palette.colours` | — |
| `piePlot` | native (`piePlot()`) | `labels` `values` | `slice.colors` | — |
| `radarPlot` | native (`radarPlot()`) | `r` `theta` `group` | `trace.colors` | — |
| `parallelCoordinatesPlot` | native | `dimensions` `color.by` | `palette.colours` | — |
| `ComplexHeatmap_Heatmap` | `ComplexHeatmap::Heatmap` | `matrix.cols` `rowname.col` `row_filter` `column_filter` `row_annotations` `column_annotations` `column_key` `row_split_by` `row_split_cols` `column_split_by` `column_split_cols` | `low_color`/`mid_color`/`high_color` | — |
| `dittoViz_freqPlot` | `dittoViz::freqPlot` | `var` `sample.by` `group.by` `color.by` `vars.use` `plots` `scale` `max.normalize` `y.min` `y.max` | `palette.colours` | **yes** |

**Category order.** `plotthis_BarPlot`, `plotthis_BoxPlot`, `dittoViz_yPlot` and
`dittoViz_freqPlot` also take `x.order`: a character vector of the x-axis categories (the
levels of `x.data`, or of `group.by` on the dittoViz two) in the order to draw them. Levels it
leaves out follow in their default order, and levels the column lacks are ignored. The user
reorders them by dragging in the Data tab's **X Order** / **Group Order** control, which is
not shown for a column with more than 20 levels. On `plotthis_BoxPlot` a **Sort X By**
(`sort_x`) key such as `"median(salary)"` takes precedence over `x.order`; it orders a
faceted plot too, with one order shared by every panel.

`ComplexHeatmap_Heatmap` is the odd one out: its output is **not** plotly. It renders
through `InteractiveComplexHeatmap`, so plotly-specific advice does not apply to it — or
through `ComplexHeatmap_HeatmapStaticOutputUI()`, a plain `plotOutput()` of the same heatmap
with none of the widget's border/control-strip/fixed-width chrome, which is what the Figure
Builder uses. It's
also the odd one out on colour — `low_color`/`mid_color`/`high_color` are plain scalar
colour inputs for the value scale, not a `defaults` group-colour key like every other row's
"Colour key" column means. `row_annotations`/`column_annotations` are `multiDynamicInput()`
row lists (`column` + `side` per row), not simple vectors, and each row's own colour
widget(s) are keyed dynamically off its row name rather than one stable `defaults` key.

`ComplexHeatmap_Heatmap` is also the only module with a built-in row/column filter, on its
**Filter** tab. `row_filter` is an expression over the matrix data frame's columns;
`column_filter` is an expression over one row per matrix column, carrying a synthetic
`column` field (the column name) plus every `column_annotations` field joined via
`column_key` — so `column %in% c("S1", "S2")` works with no metadata table and
`condition == "Disease"` works once one is supplied. Both go through `safe_eval_filter()`,
which permits comparisons, `&`/`|`/`!`, `%in%`, `is.na()`, arithmetic, and the string
helpers `grepl`/`startsWith`/`endsWith`/`substr`/`nchar`/`toupper`/`tolower`/`trimws`.
Filtering runs before everything else, so `scale`, the annotation tracks, the splits, and
the source download all describe the filtered matrix.

Its `*_split_by` inputs take a fourth method, `"Annotation"`, which groups rows/columns by
the values of `row_split_cols`/`column_split_cols` rather than by a derived clustering.
Several columns give nested slices. This is also the cheap path: with `cluster_rows = FALSE`
it groups without computing a distance matrix at all.

Any split titles each slice with its group name (the annotation value, or a cluster number
for K-means and Hierarchical). A blank `row_title`/`column_title` does **not** remove them —
`Heatmap()` reads blank as "use the group names", so `defaults = list(column_title = "")`
changes nothing. Set `show_row_slice_titles = FALSE` / `show_column_slice_titles = FALSE`
(both default `TRUE`) to drop the titles and the space they take. A non-blank title
replaces them: one string spans every slice, and a `%s` in it is filled in with each
slice's name.

`dittoViz_freqPlot` is the other odd one out: it does **not** plot columns of the incoming
data. It tabulates how often each level of `var` occurs within each `sample.by` value and
plots those per-sample frequencies, one facet per level. So `y.min`/`y.max`, the statistics,
the point annotations (points are *samples*), and the source download all describe that
summarised frequency table, not the input rows. `scale` picks percent vs count.

`linePlot` draws an interval around a single Y as error bars (`error.bar`, TRUE), as a
shaded ribbon in each line's colour (`error.ribbon`, FALSE; `error.ribbon.opacity`, 0.25),
or both. Several of its `defaults` keys are **not** the `linePlot()` argument names:
`error.bar.type` (`"sd"` by default, or `"sem"`, `"ci95"`, `"columns"`; `error.type` in the
function), `error.bar.ci.method` (`"normal"` by default, or `"t"`; `error.ci.method`),
`error.bar.colour` and `error.bar.width`. `"sd"`/`"sem"`/`"ci95"` need a categorical X
(or a numeric one with `x.adjustment = "as.factor"`): the interval is the group mean plus or
minus the chosen amount, worked out from that group's y-values as plotted (after any Y adjustment), where a group is an x category within each
`group.by`/`facet.by` level; a group with fewer than two values gets none. `"ci95"` uses
1.96 unless the method is `"t"`, which is wider for small groups. `"columns"` works with any
X: the interval runs between the numeric columns named by `error.lower` and `error.upper`
(same keys in the function; either order; Y's adjustment applies to them, and a categorical
X averages them per group). Use it for precomputed CIs or ranges. The method input only
shows while the type is `"ci95"`, and the bound selects only while it is `"columns"`. To fix
the statistic for users: `defaults = list(error.bar.type = "sem")` with
`hide.inputs = c("error.bar.type", "error.bar.ci.method")`.

`dittoViz_scatterPlot` can draw the distribution of X above the plot (`marginal.x`) and of Y
to its right (`marginal.y`). Each takes a character vector of any of `"density"`,
`"histogram"` and `"rug"`, and the default (empty) draws none. There is one distribution per
`color.by` group, in its colour, or one in `single.point.color` when the plot has no groups.
They are drawn from the plotted values, after any X/Y adjustment. A density and a histogram
share a strip, with the histogram scaled to a density. The rug gets its own strip next to the
plot, with one lane per group. The other keys:
- `marginal.x.size` and `marginal.y.size` (0.15): share of the plot each side takes.
- `marginal.opacity` (0.5).
- `marginal.bins` (30), or `marginal.binwidth` (NA), which overrides it.
- `marginal.density.adjust` (1): bandwidth multiplier.
- `marginal.rug.height` (0.3): the rug's share of a side it shares with a density or histogram.
- `marginal.rug.width` (1): line width of the rug ticks, in pixels.
- `marginal.axes` (FALSE): show the density or count axis of each density and histogram strip.

Each control shows only while a side draws what it adjusts. No marginals are drawn on a
`split.by` plot or along an axis an `as.factor` adjustment makes categorical. Example:
`defaults = list(marginal.x = c("density", "rug"), marginal.y = "density")`.

Point size in `dittoViz_scatterPlot`: `size` (1) applies while `size.by` is unset. Once a
numeric `size.by` column is set, `size.min` (1) and `size.max` (6) are the point sizes it maps
onto, and `size.scale.min` / `size.scale.max` (NA = the column's own range) are the column
values drawn at those two sizes, so the size legend can run over round numbers such as 0 to 100;
values beyond a limit are drawn at that end's size. `plotthis_DotPlot` has the same
`size.scale.min` / `size.scale.max` keys alongside `size.by`, `size.min` and `size.max`. Both
draw their own circle size legend, since plotly drops it, placed by its top left corner in paper
coordinates: `size.legend.x` (1.02, in line with the color legend) and `size.legend.y` (0.35 in
`dittoViz_scatterPlot`; 0.5, beneath the colorbar, in `plotthis_DotPlot`).

Trajectories in `dittoViz_scatterPlot` (Trajectory tab): `trajectory.group.by` names the
column whose groups a path visits, and `add.trajectory.by.groups` lists the paths as a **list
of character vectors**, each the groups it visits in order, e.g.
`defaults = list(trajectory.group.by = "cluster", add.trajectory.by.groups = list(c("A", "B", "C")))`.
The paths apply while `trajectory.group.by` is its default column. The old bracketed text
`"[A,B,C]"` is still accepted. `trajectory.arrow.size` (0.1) is the arrowhead length in inches.
Each path runs through its groups' medians as plotted, after any adjustment.

The colour key takes a **named character vector** mapping group level to colour, e.g.
`defaults = list(palette.colours = c(Healthy = "#0072B2", Disease = "red"))`. Unnamed
groups fall back to the stock palette; the user can still edit every colour.

## Tab names for `hide.tabs`

| Module | Tabs |
|---|---|
| `dittoViz_scatterPlot` | Data, Adjustments, Points, Colors, Facet, Annotations, Legend, Trajectory, Marginals, Lines, Axes, Plotly, Extras |
| `dittoViz_yPlot` | Data, Adjustments, Jitter, Box, Violin, Ridge, Stats, Facet, Annotations, Legend, Axes, Lines, Plotly |
| `plotthis_BoxPlot` | Data, Adjustments, Highlight, Facet, Stats, Legend, Axes, Lines, Plotly |
| `plotthis_AreaPlot`, `plotthis_DotPlot`, `linePlot`, `dumbbellPlot` | Data, Facet, Aesthetics, Legend, Axes, Lines, Plotly |
| `plotthis_DensityPlot`, `plotthis_Histogram` | Data, Facet, Aesthetics, Rug, Legend, Axes, Lines, Plotly |
| `plotthis_BarPlot`, `plotthis_SplitBarPlot` | Data, Facet, Aesthetics, Adjustments, Legend, Axes, Lines, Plotly |
| `piePlot` | Data, Aesthetics, Labels, Plotly |
| `parallelCoordinatesPlot` | Data, Aesthetics, Labels, Title, Plotly |
| `radarPlot` | Data, Aesthetics, Axes, Plotly (plus per-trace styling tabs) |
| `dittoViz_freqPlot` | Data, Scale, Jitter, Box, Violin, Ridge, Stats, Facet, Annotations, Legend, Plotly, Axes, Lines |
| `ComplexHeatmap_Heatmap` | Matrix, Filter, Colors, Clustering, Labels, Annotations |

## Shared tab input keys

Inputs on the Axes / Legend / Lines / Plotly tabs come from shared helpers, so they use
the same keys in every module. Full lists are on their help pages —
`?uniform_axes_inputs_ui`, `?uniform_legend_inputs_ui`, `?uniform_lines_inputs_ui`,
`?uniform_plotly_inputs_ui`. The ones you will reach for most:

- Axes: `axis.title.font.size` (18), `title.font.size` (26), `axis.showline` (TRUE), `show.grid.x` / `show.grid.y` (TRUE), `axis.tickfont.size.x` / `axis.tickfont.size.y` (12), `axis.tickfont.color.x` / `axis.tickfont.color.y` ("black"), `axis.tickangle.x` (0). `axis.tickfont.size` or `axis.tickfont.color` in `defaults` sets both axes
- Axes, padding and notation: `axis.padding.x` / `axis.padding.y` (NA = the plot's own padding; `0` makes the data fill the plot area), offered only for an axis without its own limit inputs (so x only on BarPlot, BoxPlot, freqPlot, and yPlot, y only on SplitBarPlot); `axis.scientific` (FALSE): tick labels in scientific notation
- Legend: `legend.show` (TRUE), `legend.font.family` ("Arial"), `legend.font.color` ("#000000"), `legend.title.size` (14), `legend.text.size` (12). Legend entries are packed with no gap between them
- Lines: `hline.intercepts`, `vline.intercepts`, `abline.slopes` — comma-separated strings, with matching `*.colors` / `*.widths` / `*.linetypes` / `*.opacities`
- Plotly: `download.format`, `margin.t` (40), `margin.b` / `margin.l` / `margin.r` (30), `subplot.margin.x`, `subplot.margin.y`. The margins are minimums, widened to fit the titles, tick labels, and legends drawn beyond the plot area

## Bundled example datasets

`example_bar`, `example_composition`, `example_demographics`,
`example_heatmap_column_data`, `example_heatmap_matrix`, `example_iris`, `example_markers`,
`example_mtcars`, `example_population`, `example_rnaseq`, `example_sales`,
`example_school_earnings`, `example_skills`.

`example_rnaseq` (288 x 7) is the richest for grouped comparisons:
`cell_type` (factor: CD4 T, CD8 T, B Cell, NK Cell, Monocyte, pDC), `gene` (factor),
`condition` (factor: Healthy, Disease), `replicate` (factor: Rep1-3), `log2_cpm`
(numeric), `avg_expression` (numeric), `neg_log10_pval` (numeric).

`example_heatmap_matrix` (30 x 15) is genes (rows) x samples (columns), shaped for
`ComplexHeatmap_Heatmap`: `gene` (id), `pathway` (factor row annotation), `mean_expression`
(numeric row annotation), plus 12 sample columns (`Healthy_1..6`, `Disease_1..6`).
`example_heatmap_column_data` (12 x 4) is its companion sample-metadata table
(`sample`, `condition`, `batch`, `library_size`) for demonstrating column annotations —
pass both together as `data = list(matrix = example_heatmap_matrix, column_annotations =
example_heatmap_column_data)`.

`example_composition` (1800 x 7) is the dataset shaped for `dittoViz_freqPlot`:
`cell_id`, `sample` (factor: twelve donors `P01`-`P12`, 150 cells each), `condition`
(factor: Healthy/Disease, six donors each), `batch` (factor: B1/B2, crossed with
`condition` so it works as `color.by` without confounding), `cell_type` (factor, the
frequency variable), `n_genes`, `percent_mito`. The nesting of samples inside groups is
what `freqPlot()` needs — on a table without it every group collapses to a single point
and the underlying function warns.

`example_demographics` (500 x 11) is built for grouped comparisons: salary rises
steeply with `job_level` (factor: Entry, Mid, Senior, Lead) and varies by `department`;
`work_mode` (factor: Office, Remote) shifts `satisfaction` in every department;
`employee_id` (`E001`-`E500`) is a unique key for highlighting. `example_sales` (720 x 8)
has `revenue` proportional to `units` with one slope per `product_line`, per-product
trends over `year`, a `profit` column, and a unique `sale_id`.

Each `*App()` opens, when given no `data_list`, on the same showcase example as its tab
in `moduleGalleryApp()`: a bundled dataset plus `defaults` that switch on the module's
main features (e.g. the box plot opens on salary by job level with significance brackets
and highlighted points). Any `defaults` passed alongside are layered over those; pass
your own `data_list` and it opens on columns chosen from that, with no showcase
defaults. The showcase entries live in `.module_showcase()` (`R/module_showcase.R`) and
are a good source of working `defaults` lists for each module.

## Not yet wrapped

`dittoViz::barPlot` and `dittoViz::scatterHexPlot` have no module. If a user asks for one, say so rather than inventing a function name.
