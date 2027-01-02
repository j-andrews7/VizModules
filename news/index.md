# Changelog

## VizModules 0.7.0

Don’t tread on my margins, bro (now with 30% fewer overlaps). Axis
titles and legends should no longer float all over the place when the
plot is resized. Generally better spacing and less manual repositioning
of text elements needed.

Also includes a big swath of fixes for esoteric edge cases and silent
bugs courtesy of deep AI testing and inspection.

### Improved/New Functionality

#### Tests

Better data sharing and setup to reduce testing time. Assertions that
could not fail now compare exact values, and the expression sandbox
tests cover hostile calls nested inside allowed ones.

#### All modules

- Plot margins smaller by default (30 pixels sides and bottom, 40 on
  top), leaving more of the figure to the plot. All four **Margin**
  inputs are now minimums - a side widens to fit what is drawn beyond
  the plot area there (titles, tick labels, a size legend, or the outer
  labels of a pie, radar, or parallel coordinates plot), so nothing is
  cut off at the smaller defaults. A title typed into the plot widens
  the top margin to fit it, and is now kept when the plot is redrawn.
- Legend entries sit closer together, so a long legend fits beside the
  plot with less or no scrolling. plotly put a 10 pixel gap between each
  entry of a ggplotly legend for no real reason that I can tell. In a
  legend with sections, such as a scatter plot’s colour and shape
  sections, the gap removed is the one between sections.
- The Axes tab sets the tick label size and color of each axis
  separately (**X Tick Label Size**, **Y Tick Label Size**, **X Tick
  Label Color**, **Y Tick Label Color**).

#### Module gallery and Figure Builder

- The gallery opens on an **Overview** in place of the About tab, with a
  card for each module that shows a small drawing of the plot, says what
  it is for, and opens its tab. Module tabs are grouped into menus under
  the same headings, and each links to its reference page.
- The gallery opens faster, as each module now starts the first time its
  tab is opened.

#### `DotPlot` and `scatterPlot`

- The size legend now keeps its spacing at any plot size. Its title,
  markers, and labels sit a fixed number of pixels apart, with the
  labels in one column, where before the gaps between entries grew and
  shrank with the plot’s height which annoyed the hell outta me.
  Dragging any part of it moves the whole legend with the pointer. It
  now lines up with the color legend (**Size Legend X Position** 1.02),
  and the right margin will auto-adjust to hold it.
  - In `DotPlot`, the colorbar now hangs from the top of the plot and
    the size legend sits beneath it (**Size Legend Y Position** 0.5),
    where before the two overlapped.

#### `parallelCoordinatesPlot`, `piePlot`, and `radarPlot`

- The title now sits a fixed distance above the plot at any plot size.
  Before, it was placed at a fraction of the figure’s height and could
  overlap other plot elements. In general, there should be no instances
  where title elements extend beyond the plot area now.
- **Margin Top** now applies to parallel coordinates plots, which plotly
  always drew with a 100 pixel top margin previously.

#### Helpers and exported functions

- [`apply_render_margins()`](https://j-andrews7.github.io/VizModules/reference/apply_render_margins.md)
  widens any margin that leaves less than the room required by
  [`axis_titles_as_annotations()`](https://j-andrews7.github.io/VizModules/reference/axis_titles_as_annotations.md),
  [`add_size_legend()`](https://j-andrews7.github.io/VizModules/reference/add_size_legend.md),
  [`piePlot()`](https://j-andrews7.github.io/VizModules/reference/piePlot.md),
  [`radarPlot()`](https://j-andrews7.github.io/VizModules/reference/radarPlot.md),
  or
  [`parallelCoordinatesPlot()`](https://j-andrews7.github.io/VizModules/reference/parallelCoordinatesPlot.md),
  and returns the built figure.
- [`add_size_legend()`](https://j-andrews7.github.io/VizModules/reference/add_size_legend.md)
  places its parts a fixed number of pixels from one anchor,
  `(start.x, start.y)`, which is now the legend’s top left corner. `gap`
  is now in pixels (default 6), and the parts share
  `annotationGroup = "size legend"`, which
  [`finalize_manual_edits()`](https://j-andrews7.github.io/VizModules/reference/finalize_manual_edits.md)
  uses to drag them as one.
- [`apply_legend_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_legend_styling.md)
  gains `item.gap`, the gap between legend groups (plotly’s
  `legend.tracegroupgap`), which
  [`apply_legend_inputs()`](https://j-andrews7.github.io/VizModules/reference/apply_legend_inputs.md)
  sets to 0.
- [`create_axis_styles()`](https://j-andrews7.github.io/VizModules/reference/create_axis_styles.md)
  reads each axis’s tick label size and color from
  `axis.tickfont.size.x`, `axis.tickfont.color.y`, and so on, falling
  back on `axis.tickfont.size` and `axis.tickfont.color` if not defined
  for each axis separately.
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  and
  [`dumbbellPlot()`](https://j-andrews7.github.io/VizModules/reference/dumbbellPlot.md)
  take the same per-axis arguments, defaulting to the shared ones.
- [`adjust_column_values()`](https://j-andrews7.github.io/VizModules/reference/adjust_column_values.md)
  accepts functions as well as function names
  ([\#431](https://github.com/j-andrews7/VizModules/issues/431)).
- [`align_box_positions()`](https://j-andrews7.github.io/VizModules/reference/align_box_positions.md)
  is exported, and
  [`scale_violin_widths()`](https://j-andrews7.github.io/VizModules/reference/scale_violin_widths.md)
  is new. After
  [`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html), they put
  dodged boxes and violins where `ggplot2` drew them, at the width it
  gave them.
- [`setup_reactive_defaults()`](https://j-andrews7.github.io/VizModules/reference/setup_reactive_defaults.md)
  always returns its store, where it used to return `NULL` when no
  default was reactive. Its `get(key)` returns `input[[key]]` for an
  input the store does not back, so a custom module can read any input
  through it.

### Deprecations and Removals

#### `freqPlot` and `yPlot`

- Removed the Rasterize Jitter and Raster DPI inputs (`do.raster`,
  `raster.dpi`). plotly draws the points as ordinary markers either way,
  and the switch turned off highlights and labels and needed the
  `ggrastr` package
  ([\#459](https://github.com/j-andrews7/VizModules/issues/459)).

#### `scatterPlot`

- Removed the Multivar Split Dir input (`multivar.split.dir`), which had
  no effect as Color By takes one column
  ([\#460](https://github.com/j-andrews7/VizModules/issues/460)).

### Bug Fixes

#### All modules

- A plot whose data has no rows says “There are no rows to plot.”, where
  most modules showed an internal R error or nothing at all
  ([\#433](https://github.com/j-andrews7/VizModules/issues/433)).
- A missing value in a numeric axis’s column no longer moves the axis
  title outward and widens the margin
  ([\#395](https://github.com/j-andrews7/VizModules/issues/395)).
- Clearing a significance bracket control (Bracket Spacing, Text Offset,
  Bracket Inset, Line Width, or the significance threshold) in
  `BoxPlot`, `freqPlot`, or `yPlot` uses its default rather than
  replacing the plot with an error
  ([\#447](https://github.com/j-andrews7/VizModules/issues/447)).
- The R console no longer prints plotly’s “event … is not registered”
  warnings at startup, as modules now wait for their first render before
  reading plot events
  ([\#463](https://github.com/j-andrews7/VizModules/issues/463)).
- Source Download archives no longer carry a `_plot_files/` folder of
  unused libraries, an empty inputs CSV, or a half-written plot when
  pandoc is missing
  ([\#408](https://github.com/j-andrews7/VizModules/issues/408)).
- **Reset** restores **Axis Title Size** in every module that has it,
  and the custom model rows given in `defaults`, which it used to clear
  ([\#411](https://github.com/j-andrews7/VizModules/issues/411)).
- A reactive `palette.colours` default that changes to R color names
  draws those colors, where every group used to turn black
  ([\#413](https://github.com/j-andrews7/VizModules/issues/413)).
- A reactive default for the color or group column draws the plot once
  with the right palette. It used to be drawn first with the previous
  column’s groups, which could log an error such as “Insufficient values
  in manual scale”.
- `*App(defaults = )` replaces a list-valued default of the example
  (annotation rows, model rows) with yours, where it used to keep the
  example’s other rows
  ([\#420](https://github.com/j-andrews7/VizModules/issues/420)).
- The first `*App()` of a session opens a few seconds faster, as it no
  longer loads ComplexHeatmap and its dependencies to open another
  module ([\#419](https://github.com/j-andrews7/VizModules/issues/419)).
- **Scientific Notation Ticks** and **X Axis Padding** treat groups
  named 1 to n (cluster IDs, for example) as categories, so their labels
  are left alone and the outer boxes and bars are no longer cut off.
  [`apply_tick_notation()`](https://j-andrews7.github.io/VizModules/reference/apply_tick_notation.md)
  and
  [`apply_axis_padding()`](https://j-andrews7.github.io/VizModules/reference/apply_axis_padding.md)
  now go by the type of the plotted variable
  ([\#396](https://github.com/j-andrews7/VizModules/issues/396)).
- An annotation, such as a facet title, dragged or edited again after
  its text was edited keeps that change when the plot is redrawn
  ([\#399](https://github.com/j-andrews7/VizModules/issues/399)).
- A group with a single observation keeps its hover text once the points
  switch to WebGL
  ([\#397](https://github.com/j-andrews7/VizModules/issues/397)).
- Diagonal reference lines work with a categorical X (`linePlot`), where
  they were an error, and span the whole of a plotly log axis or an
  unbuilt figure. In
  [`add_ablines()`](https://j-andrews7.github.io/VizModules/reference/add_ablines.md),
  slopes and intercepts are in data units, so a line on a log axis is
  drawn as a curve
  ([\#388](https://github.com/j-andrews7/VizModules/issues/388)).
- The **Facet Title** font inputs style the row strips of a plot split
  by two variables as well as the column strips, and the right margin
  makes room for them
  ([\#398](https://github.com/j-andrews7/VizModules/issues/398)).

#### Module gallery and Figure Builder

- The Figure Builder’s canvas is a white page with light gridlines, as
  intended, where it used to be plain grey.
- The Figure Builder accepts uploaded files with blank or repeated
  column headers, naming them as
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html) would
  ([\#409](https://github.com/j-andrews7/VizModules/issues/409)).
- A `module_registry` entry can use wrapper-module functions that take
  no `defaults` or `resizable` argument, or name their data argument
  differently, and can leave out `dataset`. The signatures are now
  documented
  ([\#412](https://github.com/j-andrews7/VizModules/issues/412)).
- Panel labels depend only on where the cards are, not on the order they
  were added
  ([\#416](https://github.com/j-andrews7/VizModules/issues/416)).

#### `AreaPlot`, `BarPlot`, and `SplitBarPlot`

- With no grouping column, the color picker sets the colors drawn:
  `BarPlot` colors its bars by X, `SplitBarPlot` by direction
  (`positive` and `negative`), and `AreaPlot` has a single Fill color
  input (`single.fill.color`)
  ([\#442](https://github.com/j-andrews7/VizModules/issues/442)).

#### `AreaPlot`, `BarPlot`, `BoxPlot`, `DensityPlot`, `DotPlot`, `Histogram`, and `SplitBarPlot`

- Facet By accepts a column whose name has spaces or other special
  characters, instead of failing with a parse error
  ([\#440](https://github.com/j-andrews7/VizModules/issues/440)).
- Drawing no longer warns “Aspect ratios aren’t yet implemented”
  ([\#448](https://github.com/j-andrews7/VizModules/issues/448)).

#### `BarPlot`, `BoxPlot`, `DotPlot`, and `SplitBarPlot`

- Clearing Lower or Upper Quantile, Bar Height, or Jitter Width uses its
  default rather than replacing the plot with an error
  ([\#447](https://github.com/j-andrews7/VizModules/issues/447)).

#### `BarPlot`, `BoxPlot`, `freqPlot`, and `yPlot`

- The value axis is refitted when the data change under the same
  columns, rather than keeping the old limits and clipping the new
  values. A limit typed by the user and limits given in `defaults` stay
  as they are
  ([\#441](https://github.com/j-andrews7/VizModules/issues/441)).

#### `BarPlot`, `BoxPlot`, `freqPlot`, `SplitBarPlot`, and `yPlot`

- Reset brings back axis limits given in `defaults` after the plotted
  columns have changed
  ([\#455](https://github.com/j-andrews7/VizModules/issues/455)).

#### `BarPlot`, `DotPlot`, and `SplitBarPlot`

- Color scale and label position controls named in `hide.inputs` stay
  hidden when the fill column or a switch changes
  ([\#445](https://github.com/j-andrews7/VizModules/issues/445)).

#### `BoxPlot`

- **Rotate (swap X/Y)** no longer changes the values the boxes are drawn
  from, and grouped boxes sit side by side
  ([\#437](https://github.com/j-andrews7/VizModules/issues/437)).
- Show Outliers draws the outlier points, and the whiskers then stop at
  1.5 times the interquartile range; previously they were never drawn
  ([\#438](https://github.com/j-andrews7/VizModules/issues/438)).
- Max Value of Y Axis can be set below the data’s maximum
  ([\#443](https://github.com/j-andrews7/VizModules/issues/443)).

#### `BoxPlot`, `freqPlot`, and `yPlot`

- Significance brackets are drawn over the groups they compare when the
  x-axis column is a character column, a factor with unused levels, or
  has its own categories in each facet panel. Previously, the p-values
  were right but the brackets could sit over other groups
  ([\#380](https://github.com/j-andrews7/VizModules/issues/380)).
- A missing value in a grouping column no longer breaks the statistics
  or shifts which observations a paired test pairs, which gave a wrong
  p-value. Rows with no group take no part in the tests
  ([\#381](https://github.com/j-andrews7/VizModules/issues/381),
  [\#383](https://github.com/j-andrews7/VizModules/issues/383)).
- A result above **Significance Threshold** is always labelled `ns`,
  where it could be starred if the threshold was below one of the star
  cut-offs
  ([\#384](https://github.com/j-andrews7/VizModules/issues/384)).
- Groups named `all`, or with `vs` in their name, are now compared and
  labelled like any other
  ([\#385](https://github.com/j-andrews7/VizModules/issues/385)).
- With statistics on, the figure is drawn once at startup and once for a
  new column or scale, with room for the brackets, rather than twice
  ([\#461](https://github.com/j-andrews7/VizModules/issues/461),
  [\#462](https://github.com/j-andrews7/VizModules/issues/462)).
- Violins of different **Color By** groups no longer lie over each other
  in `freqPlot` and `yPlot`, and they follow **Boxplot Position Dodge**
  as the boxes do.

#### `ComplexHeatmap`

- A heatmap that cannot be drawn no longer ends the session. A cleared
  **Heatmap Name** or numeric input means its default, a hierarchical
  split is ignored while clustering is off, and anything else gives a
  message
  ([\#422](https://github.com/j-andrews7/VizModules/issues/422)).
- Messages, such as a **Row Filter** matching nothing, are now shown
  above the interactive heatmap, which keeps the last one drawn
  ([\#421](https://github.com/j-andrews7/VizModules/issues/421)).
- The Source Download’s data CSV has the row labels, in a `row` column
  ([\#410](https://github.com/j-andrews7/VizModules/issues/410)).

#### `ComplexHeatmap`, `dumbbellPlot`, and `piePlot`

- **Reset** now restores the starting heatmap border, dumbbell X
  columns, and pie slice labels, while still honoring supplied defaults
  ([\#425](https://github.com/j-andrews7/VizModules/issues/425)).

#### `dataFilter`

- A table filter matching no rows now sends no rows to the plot, where
  it sent all of them
  ([\#417](https://github.com/j-andrews7/VizModules/issues/417)).

#### `DensityPlot` and `Histogram`

- An ungrouped plot opens in the color its Fill color input shows,
  rather than changing to it when that input’s tab is first opened
  ([\#442](https://github.com/j-andrews7/VizModules/issues/442)).

#### `DotPlot` and `scatterPlot`

- The size legend shows a single entry when the size column holds one
  value, and never repeats a label
  ([\#391](https://github.com/j-andrews7/VizModules/issues/391)).
- A custom model line is smooth on a log X axis set by a wrapper module,
  where its first segment could cover most of the axis.

#### `DotPlot`, `linePlot`, and `scatterPlot`

- The modules draw when a wrapper leaves out the Fill Cutoff, Group By,
  Order By, or Legend Breaks input, where they gave an error
  ([\#405](https://github.com/j-andrews7/VizModules/issues/405)).

#### `dumbbellPlot`

- An X adjustment leaves the legend entries and a named palette’s colors
  alone, and is named in the X axis title. Coloring by Y no longer
  reorders the Y axis
  ([\#430](https://github.com/j-andrews7/VizModules/issues/430)).
- The `order.by` entry in `defaults` is honored
  ([\#432](https://github.com/j-andrews7/VizModules/issues/432)).
- Drawing the plot no longer warns about mixing discrete and
  non-discrete data, nor adds an empty trace that shifted curve numbers
  by one ([\#429](https://github.com/j-andrews7/VizModules/issues/429)).

#### `dumbbellPlot` and `linePlot`

- **Flip X Axis** and **Flip Y Axis** reverse the axis again. Since
  0.6.0 they did nothing until something else redrew the plot, as plotly
  ignored the change when it was sent only the new layout.
- A faceted legend lists every group, including those missing from the
  first panel, and an unnamed palette gives a group one color in every
  panel ([\#424](https://github.com/j-andrews7/VizModules/issues/424)).
- Facet panels follow factor level order, or sorted order for other
  columns, and rows with no facet value get an “NA” panel rather than an
  error or being dropped
  ([\#427](https://github.com/j-andrews7/VizModules/issues/427)).
- The source download of a faceted plot, or of a line plot with several
  X or Y columns, holds the plotted rows, where it was empty
  ([\#407](https://github.com/j-andrews7/VizModules/issues/407)).
- [`dumbbellPlot()`](https://j-andrews7.github.io/VizModules/reference/dumbbellPlot.md)
  and
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  accept functions as adjustments, and
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  a formula as `colour.group.by`, as documented
  ([\#431](https://github.com/j-andrews7/VizModules/issues/431)).

#### `freqPlot`

- `y.min` and `y.max` given in `defaults` are kept at startup, as in
  `yPlot`
  ([\#456](https://github.com/j-andrews7/VizModules/issues/456)).
- Group By and Color By offer every categorical column except the
  current Frequency Of one after it changes. A selection that has become
  the frequency variable moves to the first group
  ([\#453](https://github.com/j-andrews7/VizModules/issues/453)).
- An `NA` in the Group By, Color By, or Sample column shows a message
  naming the column rather than a blank plot
  ([\#454](https://github.com/j-andrews7/VizModules/issues/454)).

#### `freqPlot`, `scatterPlot`, and `yPlot`

- Points selected with the lasso or box are cleared when the data, or an
  input that regroups the points, change. Their labels used to move to
  other points
  ([\#457](https://github.com/j-andrews7/VizModules/issues/457)).

- A cleared **Axis Line Width** means its default, 0.5, where it stopped
  the plot. This applies to the `plotthis` modules too.

#### `linePlot`

- The requested number of facet columns is used even when it does not
  divide the number of panels
  ([\#403](https://github.com/j-andrews7/VizModules/issues/403)).
- An X made categorical with the `as.factor` adjustment is summarized
  like any categorical X, `as.factor` on Y no longer errors, and Order
  by Y works with a Y adjustment
  ([\#428](https://github.com/j-andrews7/VizModules/issues/428)).
- With several Y or X columns, an adjustment no longer renames the
  legend entries to “.adj”, and a named palette is matched by name
  ([\#430](https://github.com/j-andrews7/VizModules/issues/430)).
- [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  shows no legend for a single series, where it listed “trace 0”
  ([\#434](https://github.com/j-andrews7/VizModules/issues/434)).

#### `linePlot`, `piePlot`, and `radarPlot`

- Columns whose names are not valid R names, such as `Cell Type`, can be
  plotted
  ([\#423](https://github.com/j-andrews7/VizModules/issues/423)).

#### `parallelCoordinatesPlot`

- A dragged colorbar keeps its place when the plot redraws
  ([\#436](https://github.com/j-andrews7/VizModules/issues/436)).
- A reactive `dimensions` default seeds the Dimensions input
  ([\#418](https://github.com/j-andrews7/VizModules/issues/418)).

#### `parallelCoordinatesPlot`, `piePlot`, and `radarPlot`

- A title set with `defaults = list(title.text = )` is now drawn, as is
  a legend position set with `legend.x` and `legend.y` in `piePlot` and
  `radarPlot`. Previously, the modules documented these but never read
  them.

#### `piePlot` and `radarPlot`

- **Title Size** now starts at 26, as documented and as in the other
  modules, where it was 28 in `piePlot` and 18 in `radarPlot`.

#### `radarPlot`

- Every polygon visits the categories in the same order, whatever the
  order of its rows, and rows with no group no longer break the polygons
  ([\#426](https://github.com/j-andrews7/VizModules/issues/426)).

#### `radarPlot` and `scatterPlot`

- **Download Summary** exports the plotted rows, where it exported the
  fit line’s points for a scatter plot with one, and only the last group
  of a radar plot
  ([\#407](https://github.com/j-andrews7/VizModules/issues/407)).

#### `scatterPlot`

- **Reset** no longer ends the session when `defaults` gives several
  **Hover Data** or **Split By** columns
  ([\#449](https://github.com/j-andrews7/VizModules/issues/449)).
- A custom model formula must have the plotted Y column alone on its
  left and use the plotted X column on its right. Others, such as
  `log(mpg) ~ wt`, used to be drawn in the wrong units and are now
  rejected with a note
  ([\#392](https://github.com/j-andrews7/VizModules/issues/392)).
- A numeric Color By made categorical with the `as.factor` adjustment
  function is drawn, with a color, legend entry, and fit line for each
  group, rather than giving an error
  ([\#451](https://github.com/j-andrews7/VizModules/issues/451)).
- Plot Order “increasing” and “decreasing” no longer give an error
  without a Color By, and “randomize” keeps the same order between
  redraws
  ([\#452](https://github.com/j-andrews7/VizModules/issues/452)).

#### `scatterPlot` and `yPlot`

- **Highlight Points** and point labels read the right hover field when
  the **Annotate By** name is part of another field’s name or value, and
  keep values containing `": "` whole
  ([\#389](https://github.com/j-andrews7/VizModules/issues/389)).

#### `SplitBarPlot`

- Alpha By works with any Fill By and Facet By, where most combinations
  failed with an error
  ([\#439](https://github.com/j-andrews7/VizModules/issues/439)).
- Axis Scale Factor takes effect on Update when Auto Update is off
  ([\#444](https://github.com/j-andrews7/VizModules/issues/444)).
- Reset restores an Alpha By default instead of clearing it
  ([\#446](https://github.com/j-andrews7/VizModules/issues/446)).

#### `yPlot`

- Reset returns Group By to the column it started on, rather than to one
  it does not offer, which gave an error
  ([\#450](https://github.com/j-andrews7/VizModules/issues/450)).
- No room for significance brackets is added in multi-variable layouts
  where no tests are run
  ([\#458](https://github.com/j-andrews7/VizModules/issues/458)).

#### Helpers and exported functions

- [`compute_pairwise_stats()`](https://j-andrews7.github.io/VizModules/reference/compute_pairwise_stats.md)
  accepts a tibble, which gave `NA` for every pairwise p-value
  ([\#382](https://github.com/j-andrews7/VizModules/issues/382)).
- [`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md)
  reads the category positions from the figure, so brackets are no
  longer one category to the right on a
  [`plot_ly()`](https://rdrr.io/pkg/plotly/man/plot_ly.html) figure
  ([\#387](https://github.com/j-andrews7/VizModules/issues/387)), and it
  rejects an unknown `display` or `bracket.style`
  ([\#386](https://github.com/j-andrews7/VizModules/issues/386)).
- [`parse_pair_strings()`](https://j-andrews7.github.io/VizModules/reference/parse_pair_strings.md)
  gains `levels`, for group names that contain `vs`
  ([\#385](https://github.com/j-andrews7/VizModules/issues/385)).
- [`axis_titles_as_annotations()`](https://j-andrews7.github.io/VizModules/reference/axis_titles_as_annotations.md)
  now places every axis title beside its tick labels, faceted figures’
  shared titles included, and records the room each side of the figure
  needs.
  [`apply_title_layout()`](https://j-andrews7.github.io/VizModules/reference/apply_title_layout.md)
  and
  [`apply_uniform_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_uniform_styling.md)
  take `title_y = NULL` by default, putting the main title just above
  the plot area.
- [`safe_eval_filter()`](https://j-andrews7.github.io/VizModules/reference/safe_eval_filter.md)
  returns one logical value per row, or `NULL` with a warning for an
  expression that gives anything else, and it,
  [`validate_expression()`](https://j-andrews7.github.io/VizModules/reference/validate_expression.md),
  and
  [`safe_resolve_adj_fxn()`](https://j-andrews7.github.io/VizModules/reference/safe_resolve_adj_fxn.md)
  no longer error on more than one string
  ([\#393](https://github.com/j-andrews7/VizModules/issues/393)).
- In
  [`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
  and the `*App()` functions, loading a file no longer resets the
  controls and table filter of the dataset on screen, a file with no
  rows is rejected, and replacing a dataset of the same name shows a
  warning
  ([\#414](https://github.com/j-andrews7/VizModules/issues/414)).
- [`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
  also passes `defaults`, `hide.inputs`, and `hide.tabs` to a server
  function that takes them through `...`
  ([\#412](https://github.com/j-andrews7/VizModules/issues/412)).
- [`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
  and the Figure Builder keep a server function’s own default for
  `hide.inputs`, `hide.tabs`, or `defaults` when the app is not given
  one, where they replaced it with `NULL`.
- A
  [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
  row that leaves out a field with no default shows it blank, where a
  text field used to read “\[object Object\]”
  ([\#415](https://github.com/j-andrews7/VizModules/issues/415)).
- [`setup_axis_range()`](https://j-andrews7.github.io/VizModules/reference/setup_axis_range.md)
  no longer returns to a control’s previous limits when the headroom
  changes before the browser has reported the new ones
  ([\#461](https://github.com/j-andrews7/VizModules/issues/461)).
- [`apply_uniform_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_uniform_styling.md),
  [`apply_title_layout()`](https://j-andrews7.github.io/VizModules/reference/apply_title_layout.md),
  and
  [`apply_subplot_axis_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_subplot_axis_styling.md)
  keep the main and axis titles of a native
  [`plotly::plot_ly()`](https://rdrr.io/pkg/plotly/man/plot_ly.html)
  figure, which they dropped when the titles were plain strings
  ([\#394](https://github.com/j-andrews7/VizModules/issues/394)).
- [`apply_axis_padding()`](https://j-andrews7.github.io/VizModules/reference/apply_axis_padding.md)
  fits bars and areas that plotly stacks itself to the height of the
  stacks rather than cutting them off
  ([\#402](https://github.com/j-andrews7/VizModules/issues/402)).
- [`apply_facet_subplot_spacing()`](https://j-andrews7.github.io/VizModules/reference/apply_facet_subplot_spacing.md)
  keeps the height of ggplotly’s strip backgrounds and moves them with
  their panels
  ([\#400](https://github.com/j-andrews7/VizModules/issues/400)).
- [`apply_highlight_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_highlight_styling.md)
  keeps the other points visible on a trace with no marker size
  ([\#390](https://github.com/j-andrews7/VizModules/issues/390)).
- [`create_axis_styles()`](https://j-andrews7.github.io/VizModules/reference/create_axis_styles.md),
  [`create_ggplot_axis_style()`](https://j-andrews7.github.io/VizModules/reference/create_ggplot_axis_style.md),
  and
  [`resolve_facet_sharing()`](https://j-andrews7.github.io/VizModules/reference/resolve_facet_sharing.md)
  accept missing (`NULL`) inputs,
  [`adjustment_fn()`](https://j-andrews7.github.io/VizModules/reference/adjustment_fn.md)
  accepts a function,
  [`empty_plot()`](https://j-andrews7.github.io/VizModules/reference/empty_plot.md)
  can be drawn without text, and
  [`organize_inputs()`](https://j-andrews7.github.io/VizModules/reference/organize_inputs.md)
  accepts an empty tag list
  ([\#401](https://github.com/j-andrews7/VizModules/issues/401),
  [\#404](https://github.com/j-andrews7/VizModules/issues/404),
  [\#405](https://github.com/j-andrews7/VizModules/issues/405),
  [\#406](https://github.com/j-andrews7/VizModules/issues/406)).
- [`add_reference_lines()`](https://j-andrews7.github.io/VizModules/reference/add_reference_lines.md)
  keeps shapes queued with `plotly::layout()` on a figure that is not
  built yet, instead of losing its own lines to them
  ([\#388](https://github.com/j-andrews7/VizModules/issues/388)).

### Documentation

- The `scatterPlot` documentation gives the right default columns and no
  longer lists a `rows.use` input
  ([\#460](https://github.com/j-andrews7/VizModules/issues/460)).
- The first
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  example colors its lines by a categorical column, and the `piePlot`
  documentation names its `sort.slices` defaults key
  ([\#432](https://github.com/j-andrews7/VizModules/issues/432),
  [\#435](https://github.com/j-andrews7/VizModules/issues/435)).
- Fixed the
  [`setup_reactive_defaults()`](https://j-andrews7.github.io/VizModules/reference/setup_reactive_defaults.md)
  example, and restored the
  [`register_model_backend()`](https://j-andrews7.github.io/VizModules/reference/register_model_backend.md)
  example, which had been commented out and so ran nothing.
- New figure of the steps inside a module, the exported helper behind
  each, and the points where a module can be extended, in the README,
  the paper, and the custom-modules and adding-a-new-module vignettes.
  The package overview figure is redrawn to match it, and adds the agent
  skills.
- The vignettes and agent skills are rewritten to match the current code
  and are about 40% and 50% shorter. Examples that did not work as shown
  are fixed: `hide.inputs` and `hide.tabs` need
  [`shinyjs::useShinyjs()`](https://rdrr.io/pkg/shinyjs/man/useShinyjs.html)
  in the UI, and `defaults` go to both the UI and the server.
- The `vizmodules-app` skill includes `scripts/check_app.R`, which opens
  an app in headless Chrome and reports its plots, errors, and hidden
  controls, so an agent can check its work without writing a browser
  test.
- In a benchmark with four runs per condition, a coding agent built the
  same app for 41% less with VizModules than without it, and for 80%
  less with the `vizmodules-app` skill as well. The
  `vizmodules-custom-module` skill cut the cost of a wrapper module by
  41%. Every run produced a working result. The README and the paper
  have the details and a figure, and `dev/skills-benchmark` has the
  prompts, scripts, and results.

## VizModules 0.6.0

CRAN release: 2026-11-10

The one where we fix all the wonkiness with extending modules
(i.e. building `sciVizModules`).

### Improved/New Functionality

#### All modules

- Plots respond much faster. Changing an input that only styles the plot
  (titles, fonts, ticks, gridlines, reference lines, the legend’s fonts,
  the download format) now restyles it without redrawing it, which takes
  a 20,000-point scatter plot from about 4.4 s to 0.4 s, and going back
  to settings already drawn, such as toggling an option back or pressing
  **Reset**, re-uses the plot drawn for them. A plot is drawn once at
  startup, where some modules drew it up to 12 times, and once when a
  column changes rather than twice. Settings panels build in about a
  third of the time.

  - Plots now update in place wherever possible instead of being
    redrawn. Changing what is plotted still resets the view. This
    results in much snappier performance for styling changes.
  - Under the hood, each module draws its plot in a cached step keyed on
    the data and the inputs it reads, and applies the styling inputs to
    it in a second step; the adding-a-new-module vignette describes this
    pattern.

- The Axes tab has new **X Axis Padding** and **Y Axis Padding** inputs
  that set the space between the data and the edges of the plot area, as
  a fraction of the data’s extent at each end, so `0` makes an area or
  line plot fill it
  ([\#377](https://github.com/j-andrews7/VizModules/issues/377)). Blank
  keeps each plot’s own padding, and an axis with its own limit inputs
  (the value axis of `BarPlot`, `BoxPlot`, `freqPlot`, `yPlot`, and
  `SplitBarPlot`) gets none. Changing it restyles the plot without
  redrawing it.

- Tick labels no longer switch to scientific notation (`1e+05`)
  depending on which breaks an axis gets, and a new **Scientific
  Notation Ticks** switch in the Axes tab writes them as powers of ten
  when wanted
  ([\#379](https://github.com/j-andrews7/VizModules/issues/379)).

- Colour, shape, group, and fill selectors no longer offer categorical
  columns with 50 or more levels (the
  [`facet_check()`](https://j-andrews7.github.io/VizModules/reference/facet_check.md)
  cap), such as IDs or gene names, which asked for one colour, shape, or
  group per row and would generally just break things
  (sciVizModules#16). Numeric columns stay where a selector draws them
  as a gradient, logical columns stay, and a column named in `defaults`
  is always offered. This covers the scatter plot’s Color By, Shape By
  and Trajectory Group By; the yPlot’s Group, Color and Shape By;
  `linePlot` and the `plotthis` Area, Bar, Box, Density and Histogram
  Group By; the Bar and SplitBar Fill By; `parallelCoordinatesPlot`
  Color By; and `radarPlot` Group. The new
  [`discrete_choices()`](https://j-andrews7.github.io/VizModules/reference/discrete_choices.md)
  builds these choices.

#### `BarPlot`, `BoxPlot`, `freqPlot`, and `yPlot`

- New drag-and-drop **X Order** (**Group Order** for `freqPlot` and
  `yPlot`) input in the Data tab sets the order of the x-axis
  categories, with significance brackets following it. Set it in
  `defaults` as `x.order`, a character vector of levels; any left out
  follow in their default order. It is not shown for a column with more
  than 20 levels, and in `BoxPlot` a **Sort X By** key takes precedence
  over it.

#### `BoxPlot`, `DotPlot`, `freqPlot`, and `yPlot`

- New **Plot with WebGL** toggle, on by default, draws the points with
  WebGL once a plot has 5,000 or more of them
  (`options(VizModules.webgl.threshold = )`), so tens of thousands of
  jitter points draw several times faster. Boxes, violins, and lines
  stay SVG. WebGL points are an embedded image in SVG downloads, so turn
  it off for a fully vector file.

#### `dataFilter`

- Sorting the data table no longer reorders or redraws the plots fed by
  it:
  [`dataFilterServer()`](https://j-andrews7.github.io/VizModules/reference/dataFilterServer.md)
  only passes on a change to which rows are shown, and keeps them in
  their original order. A table’s first report of its rows no longer
  redraws them either.

#### `DotPlot` and `scatterPlot`

- New **Size Scale Min** and **Size Scale Max** inputs set the **Size
  By** values drawn at the smallest and largest sizes, so the size
  legend can run over round numbers such as 0 to 100 rather than the
  data’s own range
  ([\#359](https://github.com/j-andrews7/VizModules/issues/359),
  [\#364](https://github.com/j-andrews7/VizModules/issues/364)). Blank
  keeps the data’s range, values beyond a limit are drawn at that end’s
  size, and both show only while **Size By** is set.

#### `linePlot`

- Error intervals can now be drawn as a shaded band
  ([\#371](https://github.com/j-andrews7/VizModules/issues/371)). The
  new **Error Ribbon** switch (`error.ribbon` in
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md))
  draws the interval behind each line, in that line’s colour, on its own
  or alongside the error bars. **Ribbon Opacity** sets its fill, and a
  point without an interval leaves a gap in the band. The module
  gallery’s line plot now opens on 95% CI ribbons.
  - **Error Bar Type**, now **Error Type**, gained **From columns**,
    which reads each point’s interval from the **Lower Bound** and
    **Upper Bound** columns (`error.type = "columns"`, `error.lower`,
    `error.upper`). It suits intervals worked out beforehand, such as a
    model’s confidence interval, a forecast range or a min/max range.
    Unlike SD, SEM and CI, it works with a numeric X, and its bars can
    be asymmetric.

#### `scatterPlot`

- New **Marginals** tab draws the distribution of X above the plot and
  of Y to its right
  ([\#113](https://github.com/j-andrews7/VizModules/issues/113)). Each
  side can show any of a density, a histogram, and a rug plot, with one
  per **Color By** group.
  - Marginals are drawn from the plotted values, after any adjustment.
  - Marginals are not drawn on a split plot because that’d be a mess.
  - **Show Marginal Axes** (off by default) shows the density or count
    axis of the density and histogram marginals
    ([\#378](https://github.com/j-andrews7/VizModules/issues/378)).
- New **Min Point Size** and **Max Point Size** inputs set the size
  range a **Size By** column maps onto
  ([\#364](https://github.com/j-andrews7/VizModules/issues/364)). They
  replace **Point Size**, which a size column overrides, while one is
  set.
- Trajectories are now picked rather than typed
  ([\#231](https://github.com/j-andrews7/VizModules/issues/231)). The
  Trajectory tab’s **Trajectories** list takes one row per trajectory,
  each choosing, in order, the **Trajectory Group By** groups its path
  visits. In `defaults`, `add.trajectory.by.groups` takes a list of
  character vectors as dittoViz does, e.g. `list(c("A", "B"))`, and the
  old `"[A,B]"` text still works. **Trajectory Arrow Size** now defaults
  to 0.1.
- New **Model Lines in Legend** switch in the Lines tab lists the linear
  model, best fit, and custom model lines in the legend. It is off by
  default. While it is off, a line drawn for a **Color By** group hides
  and shows with that group’s legend entry on click.
- [`dittoViz_scatterPlotServer()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_scatterPlotServer.md)
  takes an optional `fig.fn`, a `function(fig, input, isolate_fn)` that
  a wrapper module uses to add layers or annotations to the scatter
  figure, or to set axis title text, before the figure is finalised.
  What it adds reaches the rendered plot, manual-edit persistence, and
  the source download (e.g. sciVizModules’ PCA biplot draws its loading
  arrows and % variance axis titles this way).

#### Helpers and exported functions

- New
  [`uniform_colorscale_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_colorscale_inputs_ui.md),
  [`reset_colorscale_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_colorscale_inputs.md),
  and
  [`resolve_colorscale()`](https://j-andrews7.github.io/VizModules/reference/resolve_colorscale.md)
  give a figure with a colorbar, such as a plotly heatmap, the same
  controls everywhere: five colour stops with continuous presets,
  reverse, limits and a midpoint, and the colorbar title. A scale set on
  `layout.coloraxis` changes without redrawing the plot.

- New
  [`mark_overlay_axes()`](https://j-andrews7.github.io/VizModules/reference/mark_overlay_axes.md)
  exempts the axes of panels drawn beside a plot (annotation strips,
  gene tracks) from the shared styling, so a custom figure with hand-set
  domains can use
  [`apply_uniform_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_uniform_styling.md).

- New
  [`apply_uniform_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_uniform_styling.md)
  applies the uniform styling inputs (titles, axes, reference lines, the
  modebar, shape drawing, and the legend) to a module’s figure in one
  call, the second of the modules’ two steps. A wrapper’s `fig.fn` can
  run in it. Its `ggplot.axis.styling` and `legend.position` arguments
  suit a figure not built from ggplot, and
  [`apply_legend_inputs()`](https://j-andrews7.github.io/VizModules/reference/apply_legend_inputs.md)
  takes a `position`.

- New
  [`cached_structure()`](https://j-andrews7.github.io/VizModules/reference/cached_structure.md)
  caches a module’s plot step, keyed on the data and the inputs it
  reads, so a custom module can split drawing from styling as the
  built-in modules do.

- New
  [`auto_webgl()`](https://j-andrews7.github.io/VizModules/reference/auto_webgl.md)
  and its
  [`webgl_input()`](https://j-andrews7.github.io/VizModules/reference/webgl_input.md)
  toggle draw a plot’s points with WebGL once there are enough of them.
  With `overlays = TRUE`, unfilled line traces switch too, so lines
  drawn over the points stay on top.

- New
  [`split_color_shape_legend()`](https://j-andrews7.github.io/VizModules/reference/split_color_shape_legend.md)
  gives a ggplot’s colour and shape their own legend sections.

- [`setup_auto_update_logic()`](https://j-andrews7.github.io/VizModules/reference/setup_auto_update_logic.md)
  takes a `track` function, called with the id of every input read
  through the wrapper it returns. The modules’ cached plot step keys its
  cache on those ids.

- [`finalize_manual_edits()`](https://j-andrews7.github.io/VizModules/reference/finalize_manual_edits.md)
  sends the browser only the new layout when nothing else about the
  figure, including its `layout.uirevision`, changed since the last
  render, and cancels the render, so it must be the last call in
  [`renderPlotly()`](https://rdrr.io/pkg/plotly/man/plotly-shiny.html).
  `options(VizModules.layout.updates = FALSE)` always sends the whole
  figure.

- [`get_documentation()`](https://j-andrews7.github.io/VizModules/reference/get_documentation.md)
  reads each package’s help pages once per session from the Rd database,
  rather than re-parsing them through roxygen2 for every parameter,
  which took most of the time a module’s settings panel took to build.
  Rd markup becomes plain text, and co-documented parameters (`y_min`
  and `y_max`, say) now get their description. The roclang dependency is
  gone.

- [`dittoViz_scatterPlotServer()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_scatterPlotServer.md)’s
  `fig.fn` now runs in the figure’s styling step, still after the legend
  is styled and before the axis titles become annotations. The plot
  under it is cached but this step is not, so `fig.fn` can read any of a
  wrapper’s reactives.

- [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
  select fields can take `multiple = TRUE`, and report a character
  vector of their items in the order they were picked. The scatter
  module’s **Trajectories** list uses one per row
  ([\#231](https://github.com/j-andrews7/VizModules/issues/231)).

- Exported many helpers for custom module use
  ([\#369](https://github.com/j-andrews7/VizModules/issues/369)):

  - Facet titles and spacing:
    [`toggle_facet_title_inputs()`](https://j-andrews7.github.io/VizModules/reference/toggle_facet_title_inputs.md)
    (with `main_title_input_ids`) swaps the main-title inputs for the
    `facet.title.*` inputs while a plot is faceted, and
    [`uniform_subplot_spacing_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_subplot_spacing_inputs_ui.md)
    (with
    [`subplot_spacing_defaults()`](https://j-andrews7.github.io/VizModules/reference/subplot_spacing_defaults.md))
    provides the subplot spacing controls that
    [`reset_plotly_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_plotly_inputs.md)
    and
    [`apply_facet_subplot_spacing()`](https://j-andrews7.github.io/VizModules/reference/apply_facet_subplot_spacing.md)
    already expect.
  - Group ordering:
    [`level_order_input()`](https://j-andrews7.github.io/VizModules/reference/level_order_input.md),
    [`level_order_choices()`](https://j-andrews7.github.io/VizModules/reference/level_order_choices.md),
    [`apply_level_order()`](https://j-andrews7.github.io/VizModules/reference/apply_level_order.md)
    and
    [`setup_level_order()`](https://j-andrews7.github.io/VizModules/reference/setup_level_order.md)
    add the same drag-and-drop category ordering to a custom module.
  - Group colours:
    [`default_group_colors()`](https://j-andrews7.github.io/VizModules/reference/default_group_colors.md)
    validates and hex-normalises a colour mapping in `defaults`, and
    [`reset_group_colors()`](https://j-andrews7.github.io/VizModules/reference/reset_group_colors.md)
    restores a group colour picker to it on Reset.
  - Stats tab:
    [`uniform_stats_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_stats_inputs_ui.md),
    [`reset_stats_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_stats_inputs.md),
    [`default_stat_pairs()`](https://j-andrews7.github.io/VizModules/reference/default_stat_pairs.md),
    [`stat_bracket_headroom()`](https://j-andrews7.github.io/VizModules/reference/stat_bracket_headroom.md),
    and
    [`note_brackets_skipped()`](https://j-andrews7.github.io/VizModules/reference/note_brackets_skipped.md).
  - Module server boilerplate:
    [`require_data_frame()`](https://j-andrews7.github.io/VizModules/reference/require_data_frame.md),
    [`nz_value()`](https://j-andrews7.github.io/VizModules/reference/nz_value.md),
    [`blank_to_null()`](https://j-andrews7.github.io/VizModules/reference/blank_to_null.md),
    [`na_to_null()`](https://j-andrews7.github.io/VizModules/reference/na_to_null.md),
    [`facet_check()`](https://j-andrews7.github.io/VizModules/reference/facet_check.md),
    [`flatten_palette_options()`](https://j-andrews7.github.io/VizModules/reference/flatten_palette_options.md),
    [`reset_manual_edits()`](https://j-andrews7.github.io/VizModules/reference/reset_manual_edits.md)
    and
    [`with_stable_seed()`](https://j-andrews7.github.io/VizModules/reference/with_stable_seed.md),
    which keeps jitter from jumping on every rebuild.
  - Drawn values:
    [`as_plotted()`](https://j-andrews7.github.io/VizModules/reference/as_plotted.md),
    [`adjusted_values()`](https://j-andrews7.github.io/VizModules/reference/adjusted_values.md),
    and
    [`adjustment_fn()`](https://j-andrews7.github.io/VizModules/reference/adjustment_fn.md),
    for anything drawn over an adjusted plot.
  - Point highlighting and labelling:
    [`apply_highlight_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_highlight_styling.md),
    [`create_highlight_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_highlight_annotations.md),
    [`create_selected_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_selected_annotations.md),
    [`merge_annotation_sets()`](https://j-andrews7.github.io/VizModules/reference/merge_annotation_sets.md)
    and
    [`parse_highlight_values()`](https://j-andrews7.github.io/VizModules/reference/parse_highlight_values.md).
  - Error intervals:
    [`error_bar_halfwidth()`](https://j-andrews7.github.io/VizModules/reference/error_bar_halfwidth.md)
    works out the SD, SEM or 95% CI half-width
    [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
    draws around a group’s mean, so a module that summarises its own
    groups (over a numeric x, which linePlot’s own summaries do not
    cover) can hand
    [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
    matching bounds through `error.type = "columns"` (sciVizModules’
    pkConcentrationTime uses it;
    [\#371](https://github.com/j-andrews7/VizModules/issues/371)).
  - Size legend:
    [`add_size_legend()`](https://j-andrews7.github.io/VizModules/reference/add_size_legend.md)
    draws the circle size legend the DotPlot and scatter modules show in
    place of the one plotly drops (sciVizModules’ dittoDotPlot uses it).
    It takes a `title` and rounds its labels to `digits`. Given the size
    scale’s `limits` and `size.range`, its breaks span those limits and
    each circle is drawn at the size the scale gives it; otherwise the
    circles are read from the figure’s markers. `breaks` picks the
    values to draw a circle for, such as round numbers, or leaves out
    the lower limit of a scale starting at size 0, whose circle would be
    empty. Its title sits just above the first circle, so a title of
    several lines no longer runs into a small one.

- New
  [`add_marginal_plots()`](https://j-andrews7.github.io/VizModules/reference/add_marginal_plots.md)
  adds density, histogram and rug marginals to a single-panel plotly
  figure, given the plotted X and Y values and their groups, and with
  `show.axes = TRUE` shows their density or count axes. The scatter
  module’s **Marginals** tab uses it
  ([\#113](https://github.com/j-andrews7/VizModules/issues/113)).

- New
  [`apply_axis_padding()`](https://j-andrews7.github.io/VizModules/reference/apply_axis_padding.md)
  sets each axis’ range to the extent of the data its traces draw,
  widened by a fraction at each end, and
  [`apply_tick_notation()`](https://j-andrews7.github.io/VizModules/reference/apply_tick_notation.md)
  sets whether numeric tick labels, including those ggplotly writes as
  fixed text, use scientific notation
  ([\#377](https://github.com/j-andrews7/VizModules/issues/377),
  [\#379](https://github.com/j-andrews7/VizModules/issues/379)).
  [`apply_uniform_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_uniform_styling.md)
  applies both from the Axes tab, with `padding.axes` (and
  `include.padding` in
  [`uniform_axes_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_axes_inputs_ui.md))
  leaving out an axis that has its own limits.

- [`facet_check()`](https://j-andrews7.github.io/VizModules/reference/facet_check.md)
  takes `max.levels` (default 50), so the cap on how many distinct
  values a facet or grouping column may have can be moved. The new
  [`discrete_choices()`](https://j-andrews7.github.io/VizModules/reference/discrete_choices.md)
  applies the same cap to a colour, shape, group or fill selector,
  adding logical columns and any column a caller names in `keep` (such
  as its `defaults` entry), as the built-in modules do.

- [`collect_source_data()`](https://j-andrews7.github.io/VizModules/reference/collect_source_data.md)
  accepts a named list of statistics tables, and the source download
  writes each to its own `<name>_stats_<table>.csv`, for a plot with
  more than one table (sciVizModules’ survival curve exports its
  per-group summary and its pairwise comparisons this way). A single
  table is still written to `<name>_stats_data.csv`.

### Bug Fixes

#### All modules

- **Reset** now redraws the plot for a multi-select it changes, such as
  **Split By**, **Hover Data** or the scatter plot’s marginals. The
  control showed the reset value, but
  [`viz_select_input()`](https://j-andrews7.github.io/VizModules/reference/viz_select_input.md)
  multi-selects only report when their dropdown closes, so the plot kept
  the old selection.
- A plot whose annotation text is a factor (for instance a label column
  factored by the data filter) no longer stops with “‘nzchar()’ requires
  a character vector” when it is zoomed or resized (sciVizModules#17).

#### `AreaPlot`

- **Facet By** keeps its
  [`facet_check()`](https://j-andrews7.github.io/VizModules/reference/facet_check.md)
  limit when X changes.

#### `BarPlot` and `SplitBarPlot`

- The value axis now fits the bars as drawn on load and when the columns
  change, rather than leaving a lot of empty space due to improve
  pre-grouping addition & range-finding
  ([\#375](https://github.com/j-andrews7/VizModules/issues/375)).

#### `BoxPlot`

- **Sort X By** now works on a faceted plot, ordering every panel by one
  order computed over all the data, where faceting used to clear it
  ([\#372](https://github.com/j-andrews7/VizModules/issues/372)).
  Significance brackets are now drawn over the sorted order rather than
  the data’s level order, which put them over the wrong boxes.

#### `ComplexHeatmap`

- **Security:** A **Row Title** or **Column Title** containing `{...}`
  or `@{...}` is now drawn as typed. On a split axis,
  [`ComplexHeatmap::Heatmap()`](https://rdrr.io/pkg/ComplexHeatmap/man/Heatmap.html)
  ran it as R code on the server.
- The heatmap opens faster, and no longer slows down the longer an app
  runs. Each heatmap kept a reference to the whole Shiny session, which
  was pretty stupid in hindsight. It also drew the heatmap 4 to 6 times
  on opening, as each input and colour picker reported the value already
  in use.
- The
  [`ComplexHeatmap_HeatmapApp()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapApp.md)
  example no longer fails where `ComplexHeatmap`,
  `InteractiveComplexHeatmap`, or `circlize` is not installed, as on
  CRAN’s r-oldrel macOS check machines.

#### `dumbbellPlot` and `linePlot`

- The plotly toolbar now has the shape drawing tools. Both modules
  already had the **Shape** styling inputs, but no way to draw a shape
  for them to style
  ([\#316](https://github.com/j-andrews7/VizModules/issues/316)).

#### `linePlot`

- A line with no **Group By** now takes its colour from the **Plot
  colors** picker, as do its error bars. It was always drawn in plotly’s
  default blue, because plotly applies a palette only to a mapped
  colour.

#### `scatterPlot`

- Trajectories now end in an arrowhead, which ggplotly dropped, and no
  longer stop the plot with an error while an axis adjustment is set
  ([\#231](https://github.com/j-andrews7/VizModules/issues/231)). The
  module now draws them itself, through the group medians of the plotted
  values, after any adjustment. On a split plot, each panel’s path runs
  through that panel’s own medians rather than repeating the whole
  data’s.
- With a **Size By** column, the colour and shape legend entries are now
  all one size, rather than each drawn at the size of its group’s first
  point ([\#378](https://github.com/j-andrews7/VizModules/issues/378)).
- Groups are coloured by name, so a factor level with no points (left by
  filtering the data table, or one a wrapper keeps for its colour
  picker) no longer shifts the colours of the levels after it.

#### `scatterPlot` and `yPlot`

- With both a colour and a **Shape By** column, the legend now has a
  section for each, as ggplot2 draws it, instead of ggplotly’s one entry
  per combination (“(Gadgets,North)”, …). Clicking an entry hides every
  point of that level, and double-clicking one shows only its level. The
  legend’s title inputs style the section titles too.

#### `SplitBarPlot`

- The **Category Label Position** slider now runs in round steps of at
  most three decimals, rather than showing values with many decimals
  that make it look like nonsense.

#### Helpers and exported functions

- [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)
  no longer fails to set a colour for a group name containing an
  apostrophe.
- [`updateMultiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/updateMultiDynamicInput.md)
  now sets rows given as a named list, the shape
  [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
  itself reports. It sent them as a JSON object the browser could not
  read, which emptied the input and left the server on its old value.
  This is what **Reset** does for the scatter plot’s default
  trajectories and for a `ComplexHeatmap` `row_annotations` default.
- [`apply_highlight_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_highlight_styling.md),
  [`create_highlight_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_highlight_annotations.md),
  and
  [`create_selected_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_selected_annotations.md)
  now find their points in a `ggplotly(tooltip = "text")` figure, whose
  hover text breaks its lines with `<br />` and can be one string for a
  whole trace.

### Documentation

- “Building Custom Modules” shows the newly exported helpers in use and
  adds the scatter module’s `fig.fn` hook, “Adding a New Module” lists
  the helpers, and “Custom Shiny Inputs” covers `multiple = TRUE` select
  fields and the category order control.
- “Custom Model Lines” no longer suggests editing package internals to
  allow GAM smooth terms, which the formula allowlist does not include.
- Examples for the functions that return UI (`*InputsUI()`,
  `*OutputUI()`, the `uniform_*_inputs_ui()` tabs,
  [`organize_inputs()`](https://j-andrews7.github.io/VizModules/reference/organize_inputs.md),
  and the custom inputs) are shown but no longer run, since the website
  rendered their output as unstyled HTML.
- The bundled agent skills cover the new inputs (marginals, size scales,
  trajectories, `linePlot` intervals, category order and `x.order`) and
  exported helpers. The new-module template builds its Group By choices
  with
  [`discrete_choices()`](https://j-andrews7.github.io/VizModules/reference/discrete_choices.md),
  and its test template now gives
  [`testServer()`](https://rdrr.io/pkg/shiny/man/testServer.html) the
  full set of inputs a figure needs, without which its figure test
  failed.

## VizModules 0.5.0

CRAN release: 2026-09-29

The one where we make the heatmap module not suck and stop accidentally
butchering app CSS.

### Improved/New Functionality

#### All modules

- **Source Download** now also saves a `<name>_plot.svg` and a
  `<name>_plot.png` of each plot
  ([\#353](https://github.com/j-andrews7/VizModules/issues/353)). The
  Figure Builder saves one pair per panel, named after the panel’s
  label.
  - The images are captured in the browser from the graph as displayed,
    so they include everything applied after the figure was built. The
    button pauses briefly while capturing; if capture fails, the archive
    still downloads without them.
  - A WebGL plot (the scatter plot’s WebGL toggle) can only be captured
    as a raster, embedded in an otherwise editable SVG. Turn WebGL off
    for a fully editable file.
  - A module whose output isn’t a plotly graph can draw itself instead,
    via `vector_svg` and/or `raster_png` functions of
    `(width, height, res)` on its summary list or on the reactive its
    server returns.
    [`ComplexHeatmap_HeatmapServer()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapServer.md)
    provides both.
- Without pandoc, which
  [`htmlwidgets::saveWidget()`](https://rdrr.io/pkg/htmlwidgets/man/saveWidget.html)
  needs, the source download now warns and leaves out the self-contained
  HTML instead of writing an empty `.htm`, so the data and images still
  download.
- The shared **Legend** tab gained **Show Legend**, **Legend Font** and
  **Legend Font Color**
  ([\#360](https://github.com/j-andrews7/VizModules/issues/360),
  [\#362](https://github.com/j-andrews7/VizModules/issues/362)). The
  legend can now be hidden in `yPlot`, `freqPlot`, `linePlot`,
  `dumbbellPlot` and the `plotthis` modules too, and hiding it also
  hides colorbars and the scatter/`DotPlot` size legend.
- Each module’s app now opens on defaults that show more of what it can
  do, with more interesting example datasets to match.

#### Module gallery and Figure Builder

- The module gallery is now a function,
  [`moduleGalleryApp()`](https://j-andrews7.github.io/VizModules/reference/moduleGalleryApp.md),
  with a tab per module plus the **Figure Builder**. The bundled
  `inst/apps/module-gallery` app is a thin deployment wrapper around it.
- The `ComplexHeatmap` module can now be added to the **Figure Builder**
  ([\#352](https://github.com/j-andrews7/VizModules/issues/352)).
  - The figure export read an SVG out of each panel’s plotly graph, so
    any other kind of panel contributed only its label. A module can now
    attach a `vector_svg` attribute (a `function(width, height, res)`
    returning an `<svg>`) to the reactive its server returns, and the
    export uses that instead.
- [`figureBuilderServer()`](https://j-andrews7.github.io/VizModules/reference/figureBuilderServer.md),
  [`figureBuilderApp()`](https://j-andrews7.github.io/VizModules/reference/figureBuilderApp.md)
  and
  [`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
  accept a `data_list` entry that is a *list* of data frames, as the
  `ComplexHeatmap` module needs.
  [`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
  filters and displays only the primary table (`primary.table`, default
  the first) and passes the others through untouched. It also gained
  `sidebar.width`.

#### `BoxPlot`, `freqPlot` and `yPlot`

- `stat.pairs` can be set from `defaults`, as `"A vs B"` strings in
  either order.

#### `ComplexHeatmap`

- Added
  [`ComplexHeatmap_HeatmapStaticOutputUI()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapStaticOutputUI.md),
  a plain
  [`plotOutput()`](https://rdrr.io/pkg/shiny/man/plotOutput.html) of the
  same heatmap. It gives up cell hover/click, the sub-heatmap and the
  brush info panel, and with them all of the widget’s own chrome. The
  gallery and
  [`ComplexHeatmap_HeatmapApp()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapApp.md)
  keep the interactive widget.
- Row and column splits gained an **“Annotation”** method
  ([\#349](https://github.com/j-andrews7/VizModules/issues/349)),
  slicing by one or more annotation columns (several give nested
  slices). With clustering off it is also the fast path, since no
  distance matrix is needed.
- New **Filter** tab with expression-based row and column filters
  ([\#346](https://github.com/j-andrews7/VizModules/issues/346)), so a
  subset can be plotted without the `dataFilter` module. Row filters see
  the matrix data frame; column filters see a `column` field plus any
  per-sample metadata joined via `column_key`. Filtering runs first, so
  scaling, annotations, splits and the source download all describe the
  filtered matrix.
  - Both filters are debounced by 700ms, so typing doesn’t redraw the
    heatmap on every keystroke. The “Adding a New Module” and “Building
    Custom Modules” vignettes document the pattern for free-text inputs.
- New **Show Row Slice Titles** and **Show Column Slice Titles**
  checkboxes
  ([\#366](https://github.com/j-andrews7/VizModules/issues/366)).
  Clearing the title box never removed the group names a split titles
  its slices with (annotation values, or cluster numbers for k-means and
  hierarchical splits), because
  [`Heatmap()`](https://pwwang.github.io/plotthis/reference/Heatmap.html)
  reads a blank title as “use the group names”. Unticking one drops the
  titles and the space they take. A typed title still replaces them, and
  a `%s` in it is filled in with each group’s name.
- Each annotation track gained **Label Side**, **Label Size** and **Show
  Legend** controls. Set the last from `defaults` with a `show_legend`
  field on a `row_annotations`/`column_annotations` row.
- The output UI functions gained `fit.width` (default `TRUE`), fitting
  the widget’s panels to their container on load
  ([\#350](https://github.com/j-andrews7/VizModules/issues/350)) instead
  of `InteractiveComplexHeatmap`’s fixed pixel widths.
  [`heatmap_fit_width()`](https://j-andrews7.github.io/VizModules/reference/heatmap_fit_width.md)
  does the same for apps calling
  [`InteractiveComplexHeatmap::InteractiveComplexHeatmapOutput()`](https://rdrr.io/pkg/InteractiveComplexHeatmap/man/InteractiveComplexHeatmapOutput.html)
  directly.
- [`ComplexHeatmap_HeatmapApp()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapApp.md)’s
  default data now exercises the column annotation, split and filter
  features.

#### `dumbbellPlot`

- New **Point Size** input (`point.size` in
  [`dumbbellPlot()`](https://j-andrews7.github.io/VizModules/reference/dumbbellPlot.md),
  default 12)
  ([\#361](https://github.com/j-andrews7/VizModules/issues/361)).

#### `linePlot`

- **Error Bars** can now show the standard deviation (still the
  default), the standard error of the mean, or a 95% confidence interval
  ([\#368](https://github.com/j-andrews7/VizModules/issues/368)),
  through the new **Error Bar Type** input (`error.type` in
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)).
  A confidence interval uses the normal approximation unless the
  **Confidence Interval Method** input (`error.ci.method`, shown only
  while a CI is selected) switches it to the t distribution, which is
  wider for small groups. A group with fewer than two observations is
  drawn without a bar. The tooltips say what the bars show (the plotted
  group mean plus or minus that amount).

#### `parallelCoordinatesPlot`, `piePlot` and `radarPlot`

- The shape-drawing controls are gone, since plotly’s drawing tools need
  cartesian axes and they did nothing here. The pie and radar modebars
  no longer offer the drawing buttons either.
  [`uniform_plotly_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_plotly_inputs_ui.md)
  gained `include.shapes` for this.

#### `scatterPlot` and `yPlot`

- The **Adjustment Function** now runs before the
  z-score/relative-to-max **Adjustment** (log10, then z-score), and axis
  titles read accordingly (`z-score(log10(salary))`). dittoViz does the
  reverse, which took the log of every below-average value, so those
  points vanished. The rescaling also skips non-finite values, so a
  `log(0)` drops that one point instead of making the whole column
  `NaN`.

#### `SplitBarPlot`

- **Facet Scale** now defaults to `"fixed"` rather than `"free_y"`.

#### Helpers and exported functions

- Exported
  [`draw_to_svg()`](https://j-andrews7.github.io/VizModules/reference/draw_to_svg.md)
  (previously the internal `.draw_to_svg()`) and added
  [`draw_to_png()`](https://j-andrews7.github.io/VizModules/reference/draw_to_png.md).
  They render any grid or base drawing, for the
  `vector_svg`/`raster_png` hooks above.
- [`safe_eval_filter()`](https://j-andrews7.github.io/VizModules/reference/safe_eval_filter.md)
  and
  [`validate_expression()`](https://j-andrews7.github.io/VizModules/reference/validate_expression.md)
  now share one allowlist and AST walker (each had its own copy), with a
  wider but still pure vocabulary: `grepl`, `startsWith`, `endsWith`,
  `substr`, `nchar`, `toupper`, `tolower`, `trimws`, `abs`, `round` and
  `xor`.
- [`adjust_column_values()`](https://j-andrews7.github.io/VizModules/reference/adjust_column_values.md)
  gained `x.adjustment`, `y.adjustment` and `color.adjustment`
  (`"z-score"`, `"relative.to.max"`), reproducing exactly what the
  modules plot. Use it to compute anything drawn over such a plot.
- [`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md)
  gained `free.y`, stacking each facet panel’s brackets above that
  panel’s own data, and
  [`apply_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/apply_stat_annotations.md)
  then raises each panel’s axis separately.
- [`apply_legend_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_legend_styling.md)
  gained `show`, `font.family` and `font.color`, and the new
  [`apply_legend_inputs()`](https://j-andrews7.github.io/VizModules/reference/apply_legend_inputs.md)
  applies the whole **Legend** tab from a module’s inputs.
- [`collect_source_data()`](https://j-andrews7.github.io/VizModules/reference/collect_source_data.md)
  accepts `inputs_reactive` as a reactive, as documented, as well as a
  plain list.

### Deprecations and Removals

#### Module gallery and Figure Builder

- The Figure Builder no longer accepts `.rds` uploads.
- Removed the bundled `inst/apps/figure-builder` app, since the builder
  is part of the gallery now.

#### `BarPlot` and `SplitBarPlot`

- Removed the **Split By** input. It returns a patchwork object, which
  [`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html) can’t
  convert, so it never did anything.

#### `scatterPlot`

- Removed the built-in `nls` backend for custom model lines. An nls
  formula names its parameters, which the formula safety check rejects,
  so it could never fit.

#### `ViolinPlot`

- Removed the `plotthis_ViolinPlot` module (`plotthis_ViolinPlotApp()`,
  `plotthis_ViolinPlotInputsUI()`, `plotthis_ViolinPlotOutputUI()`,
  `plotthis_ViolinPlotServer()`)
  ([\#358](https://github.com/j-andrews7/VizModules/issues/358)).
  `plotthis` 0.14.0 draws violins with a geom of its own that
  [`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html) can’t
  convert, and `yPlot` covers the same ground. Use `dittoViz_yPlot` with
  `defaults = list(plots = "vlnplot")`, adding `"boxplot"`/`"jitter"`
  for the inner box and points.

### Bug Fixes

#### All modules

- **Reset** now discards manually dragged legends, annotations, axis
  titles and colorbars. It also returns every control to the value it
  started at; several fallbacks disagreed with the UI (`stat.hide.ns`,
  the top and right margins, subplot spacing, and a few module-specific
  ones).
- Stopped the package’s stylesheets leaking into host apps
  ([\#355](https://github.com/j-andrews7/VizModules/issues/355)). CSS
  still sucks.
  - `multiColorPicker`’s dropdown, which is parented to `<body>`, was
    styled through selectize’s generic class names. That restyled every
    [`selectInput()`](https://rdrr.io/pkg/shiny/man/selectInput.html)
    and DT column filter on the page, most visibly rendering long
    dropdowns as an empty panel. Every plot module has a colour picker,
    so this affected any app using any module. The rules are now scoped
    to the picker’s own `.mc-palette-dropdown`.
  - The Figure Builder styled `.well`, so embedding it respaced every
    [`sidebarPanel()`](https://rdrr.io/pkg/shiny/man/sidebarLayout.html)
    on the page. Its rules are now scoped to `.pb-app`.
  - [`organize_inputs()`](https://j-andrews7.github.io/VizModules/reference/organize_inputs.md)
    used inline negative margins that assume a padded parent, so in a
    narrow sidebar the grid overhung and scrolled sideways, and undoing
    that took `!important`. It now uses a stylesheet and a column gap;
    only the column count is still inline, as `--viz-input-columns`.
- Faceted plots no longer offer an editable main title, whose empty
  placeholder sat over the facet panel titles and caught the clicks
  meant for them. The **Title** inputs are hidden and the facet title
  inputs shown while a plot is faceted, without re-showing anything
  hidden via `hide.inputs`. `yPlot` now also counts several Y variables
  split into panels as faceted.
- Multi-selects no longer drop a deselection made from a value tag’s x
  (or the clear-all x).
  [`viz_select_input()`](https://j-andrews7.github.io/VizModules/reference/viz_select_input.md)
  reports a multi-select when its dropdown closes, and removing a tag
  never opens it.
- An input that has not reported yet (`NULL`) no longer throws “argument
  is of length zero” while a module initializes.
- The source download no longer writes the captured plot images (up to
  tens of MB) into `*_ui_inputs.csv`.
- The **Lines** tab’s line-type tooltips list the names actually
  accepted.

#### Module gallery and Figure Builder

- The module gallery passes its `defaults` to the module servers too, so
  Reset matches the initial state.

#### `AreaPlot`

- **Group By** and **Facet By** no longer leave out the dataset’s first
  categorical column when it isn’t the X column, which silently dropped
  a `group.by`/`facet.by` default naming it.

#### `BarPlot`, `BoxPlot`, `SplitBarPlot` and `yPlot`

- Axis limits given in `defaults` (`y.min`/`y.max`, or `x.min`/`x.max`
  in `SplitBarPlot`) are no longer replaced by the data’s range at
  startup; they stand until the plotted columns change. `yPlot`’s keys
  are now `y.min`/`y.max` too, matching its inputs and Reset (its UI
  read `min`/`max`).
- **Reset** restores the `BoxPlot` and `BarPlot` y limits for the column
  it resets `y.data` to. It measured the first numeric column, which
  clipped a plot whose default `y.data` was another one.

#### `BoxPlot`

- **Security:** **Sort X By** was passed straight to
  [`plotthis::BoxPlot()`](https://pwwang.github.io/plotthis/reference/boxviolinplot.html),
  which evaluates it, so R code typed there ran on the server. It now
  goes through the same expression check as every other user-typed
  expression, allowing summary functions (`mean`, `median`, `sd`, …) and
  ignoring anything else with a notification.

#### `BoxPlot`, `freqPlot` and `yPlot`

- Boxes, points and significance brackets now line up when a `color.by`
  group is missing from some `group.by` categories
  ([\#356](https://github.com/j-andrews7/VizModules/issues/356)). The
  new `.align_box_positions()` puts the boxes back on ggplot’s
  coordinates under plotly’s `boxmode = "overlay"`, replacing the old
  faceting workaround.
  - Brackets now use the same dodge as the boxes rather than a formula
    of their own, and a comparison against a group with no data in that
    category (an NA p-value) is no longer drawn as “NA” at an invented
    position.
  - A panel is now identified by its *pair* of axes, which mattered for
    any facet grid more than one row deep (so most `freqPlot`s). Box
    width comes from the most crowded x position in the whole figure, so
    boxes no longer change size between facets.
  - `boxmode = "overlay"` is only set once every box has an explicit
    position, where it could leave boxes stacked on a categorical tick.
    The `boxgap`/`boxgroupgap` attributes plotly’s schema rejects are no
    longer set, which silences a pile of rebuild warnings.
- Overlays are now computed from the values drawn, after any Y
  adjustment, rather than from the raw columns
  ([\#319](https://github.com/j-andrews7/VizModules/issues/319),
  [\#365](https://github.com/j-andrews7/VizModules/issues/365)).
  - `yPlot` brackets were drawn at raw heights under a Y adjustment
    (log10, z-score, …), far above the axis, and tested on the raw
    values. Tests, brackets and the **Y Axis Min/Max** now all use the
    adjusted values; the limits used to be ignored whenever an
    adjustment was on.
  - `yPlot` and `freqPlot` brackets could be clipped even without an
    adjustment.
    [`apply_subplot_axis_styling()`](https://j-andrews7.github.io/VizModules/reference/apply_subplot_axis_styling.md)
    queued a copy of each whole axis, which reverted the raised range at
    build time; it now queues only the styling.
  - Under a free y facet scale, each panel now keeps its own range and
    its brackets sit above its own data. `yPlot` and `freqPlot` pinned
    every panel to the **Y Axis Min/Max**, and all three drew brackets
    at the tallest panel’s height (and, after the first panel, on the
    first panel’s axis).
  - A rotated `BoxPlot`, or a `yPlot`/`freqPlot` that includes a ridge
    plot, puts the values on the x-axis, where brackets were drawn
    across the category axis. They are now skipped with a notification,
    and the test results still go in the source download.
- The source download no longer ships a stale statistics CSV after stats
  are turned off.
- Significance labels for a p-value below 0.0001 read “\< 0.0001” rather
  than rounding to “0”.

#### `ComplexHeatmap`

- Every module-hosted heatmap silently never drew.
  `InteractiveComplexHeatmap` registers heatmaps under
  `validate_heatmap_id()`, which turns each non-word character into `_`,
  but the module looked up the raw namespaced id
  (`mymod-heatmap-Heatmap`), found nothing, and returned before
  `makeInteractiveComplexHeatmap()` could run. A module id always
  contains a `-`, so every instance rendered an empty shell with no
  error.
- Default annotations now render their colour pickers and tracks on
  load.
  [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
  reports its initial rows to Shiny before deferred DOM binding, omitted
  fields backfill from `row_spec`, and the server resolves palettes
  immediately.
- The `compact = TRUE` widget (and any `output_ui_float = TRUE`) no
  longer adds a ~10,000px horizontal scrollbar to the host app.
- With **Auto Update** off, the matrix columns, row names, filters and
  column key no longer redraw the heatmap before **Update**.

#### `dataFilter`

- [`dataFilterServer()`](https://j-andrews7.github.io/VizModules/reference/dataFilterServer.md)
  no longer applies the previous table’s row indices to newly supplied
  data while DT redraws.

#### `dumbbellPlot`

- **Colour By** “Y variables” now matches the colour picker, keeps each
  category’s colour across facets, and gives every category a legend
  entry (only the first had one).
  [`dumbbellPlot()`](https://j-andrews7.github.io/VizModules/reference/dumbbellPlot.md)
  matches a named `palette.selection` by name.
- A faceted plot now draws a border around every panel rather than only
  the first, which was the only one with a y axis to draw its edges.

#### `dumbbellPlot` and `linePlot`

- **Axis Title Size/Color/Font** and **Facet Title Size/Color/Font** now
  work ([\#326](https://github.com/j-andrews7/VizModules/issues/326)),
  as do **Show X/Y Gridlines** and **Gridline Color** (`dumbbellPlot`
  ignored all three, `linePlot` the colour).
  [`dumbbellPlot()`](https://j-andrews7.github.io/VizModules/reference/dumbbellPlot.md)
  and
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  gained the matching `axis.title.font.*`, `facet.title.font.*`,
  `show.grid.*` and `grid.color` arguments, and
  [`build_facet_annotations()`](https://j-andrews7.github.io/VizModules/reference/build_facet_annotations.md)
  gained `axis.title.font` and `facet.title.font`.
- Facet titles now sit directly above their own panel under shared
  (fixed) axes.
  [`build_facet_annotations()`](https://j-andrews7.github.io/VizModules/reference/build_facet_annotations.md)
  fell back to an even grid that ignored the panel gaps, which put lower
  rows’ titles up against the row above.
- No more plotly default zero line, which couldn’t be turned off. Add
  one from the **Lines** tab instead
  ([\#363](https://github.com/j-andrews7/VizModules/issues/363)).

#### `freqPlot`, `scatterPlot` and `yPlot`

- Values containing spaces (e.g. `"CD4 T"`) can now be highlighted when
  separated by commas or new lines. They were split on the space and so
  never matched.
- Highlight and selection labels are no longer drawn for points an
  adjustment leaves undrawable (`NaN`), which plotly placed at an
  arbitrary spot
  ([\#319](https://github.com/j-andrews7/VizModules/issues/319),
  [\#365](https://github.com/j-andrews7/VizModules/issues/365)). Dumbest
  thing.

#### `linePlot`

- A faceted plot no longer repeats every series in the legend once per
  facet, and one legend click now toggles that series in every panel
  ([\#357](https://github.com/j-andrews7/VizModules/issues/357)).
- Multi-axis plots no longer draw an empty placeholder trace that took
  up a nameless legend entry in every facet, and `show.legend = FALSE`
  now hides the legend box instead of leaving an empty one.
- Logical and Date columns no longer break the plot;
  [`is_pure_type()`](https://j-andrews7.github.io/VizModules/reference/is_pure_type.md)
  errored on them.
- **Error Bars** sat on the wrong points whenever **Group By** was set,
  so each series drew other series’ bars (the gallery’s default line
  plot included). plotly re-sorts the data by the colour column but not
  an error bar array handed to it, so
  [`linePlot()`](https://j-andrews7.github.io/VizModules/reference/linePlot.md)
  now sorts the same way first. Bars also silently vanished when the
  data had a column named `y`, which shadowed the argument inside
  [`summarise()`](https://dplyr.tidyverse.org/reference/summarise.html).

#### `parallelCoordinatesPlot`

- [`parallelCoordinatesPlot()`](https://j-andrews7.github.io/VizModules/reference/parallelCoordinatesPlot.md)
  tolerates a blank line width.

#### `scatterPlot`

- Linear, best-fit and custom model lines are now fit to the plotted
  values ([\#319](https://github.com/j-andrews7/VizModules/issues/319),
  [\#365](https://github.com/j-andrews7/VizModules/issues/365)). They
  were fit to the raw columns, so on adjusted axes they were drawn off
  in their own space. A formula like `mpg ~ hp` models what is shown
  (don’t repeat the adjustment in it), no lines are drawn when
  `as.factor` makes an axis categorical, and a numeric **Color By**
  gives one line instead of one per distinct value.
- Fit lines no longer land in the wrong facet panel. Character facets
  are laid out alphabetically, and multi-row or two-column `split.by`
  layouts share axes by row and column; lines are now matched to panels
  by their strip labels.
- A custom model formula calling a function through a namespace
  (`y ~ base::log(x)`) crashed the render with “the condition has length
  \> 1” instead of reporting a disallowed term, while `y ~ log()(x)` was
  accepted. `.safe_build_model()` had its own copy of the AST walker and
  now shares the one in `R/parse_utils.R`. It also returns `NULL` rather
  than an error for an empty formula.
- With **Auto Update** off, the fit-line controls no longer redraw the
  plot before **Update**.

#### `SplitBarPlot`

- The axis no longer clips a long negative bar beside short positive
  ones, or inverts when every value is negative.
- **Category Label Position** can be negative again, moving the labels
  further out from their bars
  ([\#367](https://github.com/j-andrews7/VizModules/issues/367)).

#### Helpers and exported functions

- [`validate_expression()`](https://j-andrews7.github.io/VizModules/reference/validate_expression.md)
  and
  [`safe_eval_filter()`](https://j-andrews7.github.io/VizModules/reference/safe_eval_filter.md)
  checked only the first statement of their input.
  [`validate_expression()`](https://j-andrews7.github.io/VizModules/reference/validate_expression.md)
  returned the whole string for its caller to evaluate, so anything
  after a `;` or a newline went unexamined, and
  [`safe_eval_filter()`](https://j-andrews7.github.io/VizModules/reference/safe_eval_filter.md)
  evaluated only the first clause, returning a row mask nobody asked
  for. Both now reject multi-statement input.
- [`draw_to_svg()`](https://j-andrews7.github.io/VizModules/reference/draw_to_svg.md)
  returns `NULL` instead of erroring when the build has neither
  `svglite` nor a working cairo, matching
  [`draw_to_png()`](https://j-andrews7.github.io/VizModules/reference/draw_to_png.md).
  That includes macOS without XQuartz, where `capabilities("cairo")` is
  `TRUE` but the device can’t load.
- [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)
  applies unnamed `colors` in order instead of ignoring them.
- [`apply_axis_title_to_annotations()`](https://j-andrews7.github.io/VizModules/reference/apply_axis_title_to_annotations.md)
  tolerates annotations without an `xanchor`, and
  `safe_resolve_adj_fxn("neg_log10")` works from outside the package.

### Documentation

- Added the `ComplexHeatmap_Heatmap` and `dittoViz_freqPlot` modules to
  the README, and refreshed the skills for the 0.4.0 changes they had
  missed ([\#348](https://github.com/j-andrews7/VizModules/issues/348)).
- The `quick-start`, `custom-modules` and `adding-a-new-module`
  vignettes now point at the bundled agent skill that covers their
  material, and at
  [`use_vizmodules_skills()`](https://j-andrews7.github.io/VizModules/reference/use_vizmodules_skills.md)
  ([\#347](https://github.com/j-andrews7/VizModules/issues/347)). The
  skills were previously documented only in the README.
- Fixed out of date vignette examples.
- The bundled skills and the `defaults-and-hiding` and
  `adding-a-new-module` vignettes now cover the `linePlot` error bar
  `defaults` keys, the heatmap slice title toggles, `hide.inputs`
  outranking a module’s own show/hide, and two plotting traps behind the
  [\#368](https://github.com/j-andrews7/VizModules/issues/368) fixes
  (plotly re-sorting by the colour column, and dplyr masking an
  argument).

## VizModules 0.4.0

CRAN release: 2026-08-28

### New Modules

- Added a `freqPlot` module
  ([`dittoViz_freqPlotInputsUI()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_freqPlotInputsUI.md),
  [`dittoViz_freqPlotOutputUI()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_freqPlotOutputUI.md),
  [`dittoViz_freqPlotServer()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_freqPlotServer.md),
  [`dittoViz_freqPlotApp()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_freqPlotApp.md))
  wrapping \[dittoViz::freqPlot()\], for comparing the per-sample
  composition of a categorical variable across groups. Unlike the other
  modules it does not plot columns of the incoming data, it tabulates
  how often each level of the chosen variable occurs within each sample
  and plots those frequencies, one facet per level. The axis limits,
  statistics, point annotations and source download therefore all
  describe that summarised frequency table rather than the input rows.
  - Comes with a new `example_composition` demo dataset containing 1800
    simulated single-cell records over twelve donors nested inside two
    conditions (and crossed with two batches).
- Added a `ComplexHeatmap` module
  ([`ComplexHeatmap_HeatmapInputsUI()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapInputsUI.md),
  [`ComplexHeatmap_HeatmapOutputUI()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapOutputUI.md),
  [`ComplexHeatmap_HeatmapServer()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapServer.md),
  [`ComplexHeatmap_HeatmapApp()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapApp.md))
  wrapping \[ComplexHeatmap::Heatmap()\]. Unlike the other plotly-based
  modules, its interactive output is delivered via the
  `InteractiveComplexHeatmap` package (sub-heatmap zoom, cell
  hover/click/select). The incoming data frame is converted to a numeric
  matrix (user-selected columns, with an optional row-name column), and
  a curated subset of
  [`Heatmap()`](https://pwwang.github.io/plotthis/reference/Heatmap.html)
  parameters is exposed via UI inputs.
  - Row and column annotation tracks can be added on the “Annotations”
    tab dynamically. Row annotations come from extra columns in the
    input data frame; column annotations need a companion per-sample
    metadata table, supplied via
    `data = list(matrix = <data.frame>, column_annotations = <data.frame>)`
    instead of a plain data frame.
  - The interactive output can be split into independently-placed pieces
    —
    [`ComplexHeatmap_HeatmapMainOutputUI()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapMainOutputUI.md),
    [`ComplexHeatmap_HeatmapSubOutputUI()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapSubOutputUI.md),
    [`ComplexHeatmap_HeatmapInfoOutputUI()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapInfoOutputUI.md)
    — for apps that want the main heatmap, sub-heatmap, and click/brush
    info panel in separate layout locations.
    [`ComplexHeatmap_HeatmapOutputUI()`](https://j-andrews7.github.io/VizModules/reference/ComplexHeatmap_HeatmapOutputUI.md)
    also has a `...` passthrough for
    `InteractiveComplexHeatmapOutput()`’s `layout`, `compact` (a
    smaller-footprint mode that drops the sub-heatmap panel and floats
    the click/brush info near the cursor), and other arguments.
  - Comes with a new `example_heatmap_matrix` (30 genes x 12 samples,
    with row-annotation columns) and `example_heatmap_column_data`
    (companion per-sample metadata, for column annotations) demo
    datasets.

### Improved/New Functionality

- The package now contains three agent skills under `inst/skills/`,
  installable into a project with the new exported
  [`use_vizmodules_skills()`](https://j-andrews7.github.io/VizModules/reference/use_vizmodules_skills.md):
  `vizmodules-app` (wiring modules into an app),
  `vizmodules-custom-module` (building wrapper modules), and
  `vizmodules-new-module` (authoring a module in this package). They
  follow the [Agent Skills](https://agentskills.io) `SKILL.md`
  convention, so GitHub Copilot, OpenAI Codex, Claude Code, and
  compatible tools can discover them.
  [`use_vizmodules_skills()`](https://j-andrews7.github.io/VizModules/reference/use_vizmodules_skills.md)
  gains a `client` argument (`"agents"` by default, or
  `"github"`/`"claude"`) to install into `.agents/skills/`,
  `.github/skills/`, or `.claude/skills/` as needed.
  - Benchmarked against the README’s LLM-instruction prompt over 18
    paired runs
    ([\#341](https://github.com/j-andrews7/VizModules/issues/341)).
    Building an app the clear win - half the tokens (66k vs 123k) and
    40% of the wall time, with identical correctness. Wrapping a module
    was inconclusive, and authoring a module was cost-neutral. Every run
    in both arms passed every assertion, so the skills’ measured value
    is efficiency on lookup-heavy work rather than improved output.
  - Each skill carries the traps that cost benchmark runs real time:
    `useShinyjs()` being required in a hand-built app for
    `hide.inputs`/`hide.tabs` to work, pandoc being required by
    [`create_source_download_handler()`](https://j-andrews7.github.io/VizModules/reference/create_source_download_handler.md),
    `stat.hide.ns` defaulting to `TRUE` so an enabled Stats tab can draw
    nothing, and
    [`shiny::testServer()`](https://rdrr.io/pkg/shiny/man/testServer.html)
    being unable to drive a plotly output.
- The `dittoViz_yPlot` module gained an “Annotations” tab that
  highlights and labels individual jitter points, matching the
  `dittoViz_scatterPlot` module
  ([\#340](https://github.com/j-andrews7/VizModules/issues/340)).
  - The annotation controls are now the exported helpers
    [`uniform_annotation_inputs_ui()`](https://j-andrews7.github.io/VizModules/reference/uniform_annotation_inputs_ui.md)
    and
    [`reset_annotation_inputs()`](https://j-andrews7.github.io/VizModules/reference/reset_annotation_inputs.md),
    so other modules that draw individual points can pick them up, and
    `dittoViz_scatterPlot` now uses them rather than its own copy.
  - `dittoViz_yPlot`’s jitter positions are now drawn from a fixed seed,
    so they no longer reshuffle on every rebuild. Selections and
    annotations therefore stay attached to the points they were made on,
    and a plot redrawn with the same settings is reproducible.
  - Box/lasso selections are now matched to their points by index rather
    than by coordinates, so a label survives the rebuild that the
    selection itself triggers. Selections are cleared when the plot’s
    structure changes (Y data, grouping, color, shape, facet or plot
    types), since the indices only describe the layout they were
    captured on.
- Every module can now be initialized with an explicit group-to-color
  mapping via `defaults`
  ([\#334](https://github.com/j-andrews7/VizModules/issues/334)). Pass a
  named character vector under the module’s color input key,
  e.g. `defaults = list(palette.colours = c(setosa = "red", virginica = "#0072B2"))`,
  and the color picker is seeded with it.
  - Precedence runs picker \> `defaults` \> the module’s stock palette,
    so a plot can open on a specific palette while every color stays
    editable, and groups the mapping does not name still get a sensible
    default. Reset restores the supplied mapping rather than the stock
    palette.
  - Keys are `palette.colours` for most modules, `color.panel` for
    `dittoViz_scatterPlot`, `slice.colors` for `piePlot`, and
    `trace.colors` for `radarPlot`; the ungrouped single-color controls
    (`single.point.color`, `single.fill.color`, `single.color`) and the
    continuous palette selectors (`palette.name`, `gradient.palette`)
    are now seeded from `defaults` too. Since individual `defaults`
    entries may be reactive, a parent app can also drive the palette
    from its own state.
    [`resolve_palette()`](https://j-andrews7.github.io/VizModules/reference/resolve_palette.md)
    gains a `manual_colors` argument implementing the layering.
- The figure builder now passes each panel’s `defaults` to the module
  server as well as to its inputs UI, so registry defaults can seed
  server-rendered controls such as the color picker.
- Source data downloads are now more robust and now limit to the data
  actually shown on the plot rather than the entire input dataframe.
  This makes download snappier and keeps plot source data contained,
  which is important for publication. The switch to `viz_select_input`
  (described below) also required some changes to handle empty
  vectors/`NULL` values appropriately.
- Individual `defaults` entries can now be a
  [`reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html) or
  [`reactiveVal()`](https://rdrr.io/pkg/shiny/man/reactiveVal.html),
  letting a parent app drive a module parameter from its own state
  ([\#325](https://github.com/j-andrews7/VizModules/issues/325)).
  Previously the only route was `update*Input()` from the parent, which
  is an asynchronous client round-trip and so re-rendered the plot twice
  per change (a visible flicker). Reactive defaults are resolved
  server-side in the same reactive flush as the data, so the plot
  renders once, while the on-screen control stays populated and
  user-editable. An external change takes precedence over a value the
  user has typed, and Reset restores the reactive’s current value. Adds
  the exported helper
  [`setup_reactive_defaults()`](https://j-andrews7.github.io/VizModules/reference/setup_reactive_defaults.md);
  [`setup_auto_update_logic()`](https://j-andrews7.github.io/VizModules/reference/setup_auto_update_logic.md)
  gains an optional `params` argument to consume its store, and
  [`get_default()`](https://j-andrews7.github.io/VizModules/reference/get_default.md)
  now resolves reactive entries with
  [`isolate()`](https://rdrr.io/pkg/shiny/man/isolate.html). Modules
  with purely static `defaults` are unaffected. Not supported for the
  scatter module’s compound `custom.models` input.
- Wired up `hover.data` and `hover.round.digits` in the `dittoViz_yPlot`
  module ([\#317](https://github.com/j-andrews7/VizModules/issues/317)).
  When no columns are selected, the module reproduces
  [`dittoViz::yPlot()`](https://rdrr.io/pkg/dittoViz/man/yPlot.html)’s
  default hover content, so existing plots are unchanged.
- The `dittoViz_yPlot` module’s “Y Data” input can now take several
  columns at once (selecting more than one previously errored while
  computing the y-axis range).
  - New “Multivar Aesthetic” and “Multivar Split Dir” controls on the
    Facet tab expose
    [`dittoViz::yPlot()`](https://rdrr.io/pkg/dittoViz/man/yPlot.html)’s
    `multivar.aes`/`multivar.split.dir`, so the selected variables can
    each get their own facet (the default), sit side by side on the
    x-axis, or be mapped to the fill legend (in which case the colour
    picker keys off the variable names, since they are what is being
    coloured). The y-axis limits span every selected variable, the axis
    title drops the column name once it no longer describes the shared
    axis (keeping any adjustment, e.g. `log2(z-score)`), and the
    facet-specific handling (subplot spacing, boxplot dodging, shared
    axis titles) now also applies to variable facets.
  - Statistics are computed separately within each variable’s facet; the
    Stats tab is hidden for the “group” and “color” aesthetics, and when
    a `split.by` facet is combined with several variables, as
    significance brackets cannot be placed against those layouts without
    stuff getting hella complicated in ways the current stats
    implementation cannot yet handle. Ideally, this will be supported in
    the future but will take some thoughtful work to implement in a
    robust way.
- Every module select input is now a virtualised, searchable dropdown
  built on
  [`shinyWidgets::virtualSelectInput()`](https://dreamrs.github.io/shinyWidgets/reference/virtualSelectInput.html)
  ([\#330](https://github.com/j-andrews7/VizModules/issues/330)).
  Previously a select fed by a high-cardinality column (e.g. `var` in
  `dittoViz_yPlot` on a genome-wide table) rendered every option,
  producing a dropdown that was both slow and impossible to pick from
  even with max options set. Only the visible slice is rendered now, so
  tens of thousands of options stay usable, and long lists gain a search
  box automatically. Adds the exported helpers
  [`viz_select_input()`](https://j-andrews7.github.io/VizModules/reference/viz_select_input.md)
  and
  [`update_viz_select()`](https://j-andrews7.github.io/VizModules/reference/update_viz_select.md)
  for use in custom modules. Three widgets deliberately stay native
  because client-side JavaScript reads them directly: the figure
  builder’s “Panel labels” menu,
  [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)’s
  palette picker, and
  [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)’s
  select rows.
- [`dataFilterServer()`](https://j-andrews7.github.io/VizModules/reference/dataFilterServer.md)
  gains `filter.max.options` (default `50`), capping how many options a
  factor column’s DataTables filter dropdown renders at once. Typing
  still searches the full set. Note that DT serialises every level of a
  factor column into the page regardless, so `factor.char.cols = TRUE`
  remains a poor fit for columns with very many distinct values.
- The `dataFilter` table’s controls now sit on a single row for better
  use of space. With `col.visibility = TRUE` the module used DataTables’
  `Blfrtip` layout, which stacks the “Columns” button, the page-length
  select and the search box in three full-width blocks, wasting three
  rows of vertical space above the table. They now share one flex row
  with the search box aligned to the far end, styled by CSS the module
  ships itself.
- Tweaked
  [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)
  layout slightly for easier tetrising into compact UIs. Elements should
  now reflow more appropriately to prevent label/control overlaps in
  narrow contexts.
- [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)
  no longer reports a value for every step of a colour choice, so a
  dependent plot is rebuilt once per colour rather than dozens of times.
  A group’s swatch is a native `<input type="color">`, and the browser’s
  colour dialog previousl fired an event for each drag or click inside
  it (Chrome fires `change` just as often as `input`, rather than only
  on close). Now, the value is only reported when the input loses focus
  or the user moves the mouse outside it, preventing most unnecessary
  re-renders. Typing in a hex field is coalesced until the user pauses
  instead, while one-shot actions, i.e. palette swatches, “Apply”,
  “Reset”, selecting another group, and a hex code committed with Enter
  or by clicking away, still report immediately.
- Added ability to show/hide columns in the `dataFilter` module with
  DataTables’ built-in column visibility controls. This is useful for
  hiding columns that are not relevant to the user, or for hiding
  columns that are used for internal logic but not meant to be
  displayed. The `hide.columns` argument can be used to specify which
  columns to hide by default (by name or position), which also removes
  their filter boxes for a simpler interface, and
  `col.visibility = TRUE` adds a “Columns” button so users can toggle
  visibility via the DataTables UI. Hiding is display-only: hidden
  columns are still present in the returned filtered data, so downstream
  plotting modules can use them. The name/position lookup behind
  `hide.columns` is exposed as the new exported helper
  [`resolve_column_targets()`](https://j-andrews7.github.io/VizModules/reference/resolve_column_targets.md),
  which turns column names into the zero-based `targets` indices any
  hand-rolled \[DT::datatable()\] `columnDefs` entry needs.

### Deprecations and Removals

- Removed the `manual.colors` argument from
  [`dittoViz_scatterPlotServer()`](https://j-andrews7.github.io/VizModules/reference/dittoViz_scatterPlotServer.md).
  It was the only module with such an argument, and it hard-overrode the
  color picker, so the colors it supplied could not be edited. Pass the
  same named vector as `defaults = list(color.panel = ...)` instead,
  which every module now understands and which leaves the colors
  editable.

### Bug Fixes

- Corrected two documentation errors that would mislead anyone following
  the vignettes. `quick-start`, `defaults-and-hiding`, and
  `custom-modules` all used `defaults = list(main = ...)` as the worked
  example for reactive defaults, but no module exposes a plot title:
  every server passes `main = NULL` and none reads `input$main`, so the
  example was a silent no-op. The examples now use `color.by`, which
  modules do read, and the reactive-defaults sections note that an
  unrecognised key is silently ignored by
  [`get_default()`](https://j-andrews7.github.io/VizModules/reference/get_default.md).
  Separately, `custom-modules`’ “Hiding Base Module Inputs” example
  passed `hide.inputs` to `*InputsUI()`; that argument belongs to
  `*Server()`, and since no `*InputsUI()` accepts `...` the example
  failed with an unused-argument error. Found while benchmarking agent
  skills against the docs
  ([\#341](https://github.com/j-andrews7/VizModules/issues/341)).

- Every module server (and
  [`dataFilterServer()`](https://j-andrews7.github.io/VizModules/reference/dataFilterServer.md))
  now requires its `data` reactive to yield a data frame: values that
  are not data frames are coerced with
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html), and a
  `NULL` makes the module wait for data rather than error. A parent app
  that briefly emits `NULL` can no longer take a plot down with it.

- Fixed modules rendering their plot two or three times for a single
  change (somewhat related to
  [\#325](https://github.com/j-andrews7/VizModules/issues/325)). Several
  modules compute a value on the server and push it into one of their
  own inputs with `update*Input()`, which is an asynchronous client
  round-trip: the plot rendered once with the stale value and again when
  the client echoed the new one. On load `dittoViz_yPlot` did this three
  times over (y-axis range, stat comparison pairs, and the rebuilt
  `multiColorPicker`).

  - These inputs are now wrapped in
    [`freezeReactiveValue()`](https://rdrr.io/pkg/shiny/man/freezeReactiveValue.html)
    so dependents pause until the new value lands, giving a single
    render. This still applies to `stat.pairs` (`dittoViz_yPlot`,
    `plotthis_BoxPlot`, `plotthis_ViolinPlot`) and `facet.scale`
    (`plotthis_BoxPlot`). The colour picker and the y-axis range were
    handled this way too at first; both have since moved to a
    server-side store, for the reasons in the
    [\#338](https://github.com/j-andrews7/VizModules/issues/338) entry
    below.
  - Added a section in the “Adding a New Module” vignette describing
    this pattern.

- Fixed an initialization bug in
  [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)
  due to string indexing rather than position, leading to out of bounds
  errors when a group label was an empty string.

- Fixed the `dittoViz_yPlot` module re-rendering its plot when the user
  merely switched to the Data tab. The colour picker is built by a
  [`renderUI()`](https://rdrr.io/pkg/shiny/man/renderUI.html) on that
  tab, and Shiny suspends an output whose tab is hidden, so a change to
  the palette’s groups (setting “Multivar Aesthetic” to “color”, say,
  which keys the palette by variable name) could not rebuild the picker
  when it happened. The rebuild waited for the tab to be opened, and the
  value it reported then re-rendered the plot for what was only a tab
  click. The plot now depends on the *resolved* palette, the
  group-to-colour mapping it actually draws with (held in a
  [`reactiveVal()`](https://rdrr.io/pkg/shiny/man/reactiveVal.html)),
  rather than on the picker’s raw value. A rebuilt picker re-seeded from
  that same resolution therefore changes nothing to re-render for, while
  a colour the user actually picks comes straight through.

- Fixed every module that uses
  [`multiColorPicker()`](https://j-andrews7.github.io/VizModules/reference/multiColorPicker.md)
  rendering its plot an extra time on initialization, and again the
  first time the user opened the tab the picker lives on
  ([\#338](https://github.com/j-andrews7/VizModules/issues/338)). The
  plot depended on the picker’s raw `input$<key>`, which is `NULL` until
  the browser binds the widget and reports back — so the echo of a
  mapping the server had just seeded the picker with still counted as a
  change and rebuilt the plot. An attempt utilizing
  [`freezeReactiveValue()`](https://rdrr.io/pkg/shiny/man/freezeReactiveValue.html)
  to guard didn’t work: inside a
  [`renderUI()`](https://rdrr.io/pkg/shiny/man/renderUI.html) it pauses
  only the readers that run after it in the same flush, and at startup
  the plot output runs first, so the freeze landed too late to pause
  anything.

  - Every module now reads a server-resolved palette instead. The new
    exported helper
    [`setup_group_colors()`](https://j-andrews7.github.io/VizModules/reference/setup_group_colors.md)
    resolves the group-to-colour mapping as soon as the group set is
    known and holds it in a
    [`reactiveVal()`](https://rdrr.io/pkg/shiny/man/reactiveVal.html),
    which only invalidates on a real change. A rebuilt picker echoing
    the palette already in use costs nothing, while a colour the user
    picks comes straight through. `piePlot` and `radarPlot`, which had
    no guard at all, are covered for the first time.
  - The picker’s palette dropdown no longer carries an HTML `id`.
    Shiny’s select binding claims every `<select>` with one, so each
    picker was quietly registering a stray
    `input[["<inputId>-palette"]]` alongside its own value. The widget’s
    JavaScript and CSS both find that element by class, so nothing
    needed the id.
  - The “Adding a New Module” vignette’s “Updating Your Own Inputs From
    the Server” section now documents this pattern for
    [`renderUI()`](https://rdrr.io/pkg/shiny/man/renderUI.html)-rebuilt
    widgets.

- The y-axis limits now leave more room for significance brackets, and
  no longer cost an extra render on the way in. The plot read the raw
  `input$y.min`/`input$y.max`, which the module had just pushed to the
  browser, so their echo rebuilt it — the same
  [`freezeReactiveValue()`](https://rdrr.io/pkg/shiny/man/freezeReactiveValue.html)
  that could not cover the colour picker was covering these no better.

  - `dittoViz_yPlot`, `plotthis_BoxPlot`, `plotthis_BarPlot` and
    `plotthis_ViolinPlot` now read a server-side store, the new exported
    [`setup_axis_range()`](https://j-andrews7.github.io/VizModules/reference/setup_axis_range.md),
    so the echo of a limit the module itself set changes nothing while a
    limit the user types comes straight through. Startup drops a render
    in each.
  - Brackets are stacked above the data, and nothing had reserved room
    for them: the axis was silently rescaled at draw time to whatever
    they needed. Worse, that rescale was applied as an assignment rather
    than a maximum, so enabling statistics *shrank* a y-axis maximum the
    user had deliberately set — a plot limited to 0-20 was pulled back
    to the top of the brackets.
    [`apply_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/apply_stat_annotations.md)
    gains a `y.max` argument and now only ever raises the top, never
    lowers it.
  - The new exported
    [`stat_bracket_y_max()`](https://j-andrews7.github.io/VizModules/reference/stat_bracket_y_max.md)
    works out how high the brackets will reach, and the three modules
    that draw them reserve that room up front, so the `y.max` control
    shows the limit actually in use. It shares the bracket packing with
    the drawing code, so the two agree exactly, and it honours `hide.ns`
    (on by default) rather than reserving room for brackets that are
    never drawn.

- Fixed the `dittoViz_yPlot` reset button calling
  [`updateCheckboxGroupInput()`](https://rdrr.io/pkg/shiny/man/updateCheckboxGroupInput.html)
  on its “Plots” select, so resetting left the plot type selection
  untouched.

- Fixed axis titles not reflecting applied data adjustments in the
  `dittoViz_yPlot`, `dittoViz_scatterPlot`, and `linePlot` modules
  ([\#321](https://github.com/j-andrews7/VizModules/issues/321)). The
  annotation-persistence feature added in 0.3.0 was re-applying the
  previously captured title text on every rebuild, clobbering the
  freshly generated adjustment-aware label (e.g. `log2(units)`). Axis
  titles carrying an active adjustment are now always regenerated, while
  a manually edited title with no adjustment still persists and the
  dragged title position persists in all cases.
  [`finalize_manual_edits()`](https://j-andrews7.github.io/VizModules/reference/finalize_manual_edits.md)
  gains a `regen_keys` argument to drive this. Axis titles are also
  regenerated (rather than persisted) when the plotted variable for that
  axis changes, via the new exported helper
  [`reset_axis_title_text()`](https://j-andrews7.github.io/VizModules/reference/reset_axis_title_text.md),
  since a manual title only makes sense for the variable it was written
  for. Shared axis titles in faceted `linePlot`/`dumbbellPlot` figures
  (built via
  [`build_facet_annotations()`](https://j-andrews7.github.io/VizModules/reference/build_facet_annotations.md))
  are now tagged as axis annotations so their dragged position survives
  label changes; as a result they now pick up the axis-title font
  settings rather than the facet-title font settings.

- The main plot title is now blank by default in the `dittoViz_yPlot`
  and `dittoViz_scatterPlot` modules (previously dittoViz’s
  `main = "make"` auto-generated a title from the variable name and
  regenerated it on every re-render). Users can still add a title
  interactively by editing it on the plot.

## VizModules 0.3.0

CRAN release: 2026-07-27

### New Modules

- Turned the Figure Builder into a reusable, namespaced Shiny module
  ([`figureBuilderUI()`](https://j-andrews7.github.io/VizModules/reference/figureBuilderUI.md)
  /
  [`figureBuilderServer()`](https://j-andrews7.github.io/VizModules/reference/figureBuilderServer.md)),
  so it can be embedded inside a larger app and instantiated more than
  once, just like the plot modules.
  [`figureBuilderApp()`](https://j-andrews7.github.io/VizModules/reference/figureBuilderApp.md)
  is now a thin wrapper around this module and keeps its existing
  behaviour. The canvas CSS/JS was made namespace-safe (class-based,
  per-instance) so multiple builders can coexist on one page.
  - Panel labels (a, b, c …) now render live on the canvas as soon as
    they are chosen from the “Panel labels” menu (and renumber as panels
    are added, removed, or dragged), instead of only appearing in the
    exported SVG.
  - Moved the Figure Builder app into an exported
    [`figureBuilderApp()`](https://j-andrews7.github.io/VizModules/reference/figureBuilderApp.md)
    function so it can be launched directly
    ([`figureBuilderApp()`](https://j-andrews7.github.io/VizModules/reference/figureBuilderApp.md)),
    seeded with custom datasets via `data_list`, extended with custom
    modules via `module_registry`, and returned either as a
    [`shinyApp()`](https://rdrr.io/pkg/shiny/man/shinyApp.html) object
    or as separate `ui`/`server` components
    (`return_components = TRUE`). The bundled `inst/apps/figure-builder`
    app is now a thin wrapper around this function.
  - Added to Gallery App.

### Improved/New Functionality

- Facet/split selectors across all modules now only offer valid faceting
  variables. Faceting (or splitting) is restricted to **categorical
  columns** (character or factor) with **fewer than 50 unique values**;
  numeric columns and high-cardinality categoricals are no longer
  selectable, preventing accidental creation of an unwieldy number of
  panels. This is powered by a new internal helper, `.facet_check()`,
  whose output populates the facet/split input choices.
- Simplified boxplot outlier hiding to rely on native plotly
  `boxpoints = FALSE` behaviour (via ggplot2’s `outlier.shape = NA` in
  the `plotthis_BoxPlot` module and
  [`dittoViz::yPlot`](https://rdrr.io/pkg/dittoViz/man/yPlot.html)’s
  `boxplot.show.outliers` argument in `dittoViz_yPlot`), rather than
  post-hoc marker manipulation. Removed the now-unused internal helper
  `.remove_boxplot_outliers()`. This is more robust with plotly 4.12.0+.
- Added a new reusable custom Shiny input,
  [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
  (with
  [`updateMultiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/updateMultiDynamicInput.md)),
  that lets users dynamically add and remove rows of heterogeneous
  inputs. Each row is described by a generic `row_spec` (a named list of
  field specs using either a `type` alias — `select`, `text`, `numeric`,
  `slider`, `checkbox`, `colour` — or an arbitrary input constructor via
  `fn`), a `+ Add` button appends rows, each row has an `X` delete
  button, and fields wrap to a new line after `max_per_row` (default 4).
  The value returned to the server is a named list of rows (`model1`,
  `model2`, …), each a named list keyed by the field names. Add/delete
  are handled client-side, and values are read back generically via each
  field’s registered Shiny input binding, so any input type is
  supported.
  - Added vignette `vignette("using-custom-shiny-inputs")` documenting
    [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md)
    usage: row_spec definition, pre-filling with `elements`, reading
    values, and server-side updates.
- Added generic modeling capabilities to `dittoViz_scatterPlot module`.
  The module’s custom-model feature now supports **multiple** models at
  once via
  [`multiDynamicInput()`](https://j-andrews7.github.io/VizModules/reference/multiDynamicInput.md):
  add as many rows as you like, each with its own model type
  (`lm`/`glm`/`loess`/`nls`), formula, line colour, and line width, and
  every valid model is fitted against the active (filtered) data and
  overlaid as its own line (respecting faceting). Formulas are validated
  by the internal `.safe_build_model()` helper to ensure safety.
  - This includes the ability to add custom model backends via
    [`register_model_backend()`](https://j-andrews7.github.io/VizModules/reference/register_model_backend.md),
    [`get_model_backend()`](https://j-andrews7.github.io/VizModules/reference/get_model_backend.md),
    [`list_model_backends()`](https://j-andrews7.github.io/VizModules/reference/list_model_backends.md),
    and
    [`build_model_row_spec()`](https://j-andrews7.github.io/VizModules/reference/build_model_row_spec.md).
    Backends declare a `fit` function, a `predict` function, validated
    output classes, and optional extra UI `fields` that appear/hide
    dynamically based on the selected model type. The four built-in
    backends (lm, glm, loess, nls) are registered automatically at
    package load. Extra UI fields from backends are forwarded to `fit()`
    via `...`.
  - Added vignette
    [`vignette("custom-model-lines")`](https://j-andrews7.github.io/VizModules/articles/custom-model-lines.md)
    documenting the model backend registry: how the pipeline works,
    setting model defaults, registering custom backends (with drc and
    mgcv examples), and how extra fields flow through to the fit
    function.
- Pass `defaults`, `hide.inputs`, and `hide.tabs` arguments to the
  module app factory functions in all module app wrappers, so that users
  can pre-fill or hide controls when testing modules in isolation.
- More intelligent input hiding logic so that when individual inputs are
  hidden (via `hide.inputs` or dynamically in response to other inputs),
  the remaining controls reflow to fill the space and no empty gaps are
  left in the UI. Input grids are now laid out with a wrapping flexbox
  container via
  [`organize_inputs()`](https://j-andrews7.github.io/VizModules/reference/organize_inputs.md).
  Optional elements are handled gracefully.
- Added continuous color-scale trimming controls (“Lower Quantile”,
  “Upper Quantile”, “Lower Cutoff”, and “Upper Cutoff”) to the
  `plotthis_DotPlot`, `plotthis_BarPlot`, and `plotthis_SplitBarPlot`
  modules, exposing the new
  `lower_quantile`/`upper_quantile`/`lower_cutoff`/`upper_cutoff`
  arguments from plotthis 0.13.0. These controls appear only when the
  selected fill column is numeric.
- Added dot border controls (“Border Color” and “Border Size”) to the
  `plotthis_DotPlot` module, exposing the new `border_color` and
  `border_size` arguments from plotthis 0.13.0. `border_color` is
  limited to a single constant color in the module UI.
- Updated the `plotthis_DotPlot` “Fill Cutoff” control to pair a numeric
  value with a new “Fill Cutoff Direction” selector (`<`, `<=`, `>`,
  `>=`), matching plotthis 0.13.0’s string-expression `fill_cutoff`
  (e.g. `"< 18"`).
- Added annotation persistence, i.e. annotation positions persist when
  the plot is re-rendered. This extends to axis/facet titles and custom
  annotations, which means much less finagling during iterative editing.

### Bug Fixes

- Fixed broken input hiding when using `hide.inputs` and `hide.tabs`
  arguments in module app wrappers due to lazy UI injection via
  `renderUI`, which effectively overwrote the `hide` calls. `renderUI`
  also re-renders the input UIs every time a dataset changes - now if
  the dataset changes, the inputs are re-rendered but the `hide` calls
  are re-applied to maintain the hidden state.
- Fixed an error in `plotthis_SplitBarPlot` where the categorical text
  position input was not respected if the axes were flipped. Now the
  text position input is respected regardless of axis orientation.
- Export numerous internal helper functions for use in custom modules,
  particularly those related to axes, faceting, and layouts. It became
  apparent these were necessary as initial work began on
  `sciVizModules`.
- Fixed a bug in `dittoViz_yPlot` where plot selection and outlier
  hiding were not respected appropriately due to a typo in the
  `boxplot.show.outliers` input name.
- Fixed a bug in `dittoViz_scatterPlot` where 2 `split.by` inputs caused
  an error due to improper checks for empty strings on a vector of
  elements.
- Fixed a bug in `dittoViz_scatterPlot` where highlight aesthetics
  weren’t applied when a categorical x-axis was used.

### Deprecations and Removals

- Removed `ternaryPlot` module, as it is just a bad plot that’s
  impossible to actually interpret or really utilize effectively.

## VizModules 0.2.0

CRAN release: 2026-06-16

- Created the Figure Builder app so that users can dynamically construct
  multi-panel figures using different data sets and plot types on a
  single page. Allows for full page SVG export, source data dump
  organized per panel, and full customization of plot position and size.
- All `*OutputUI()` functions gained a `resizable` argument (default
  `TRUE`). When `FALSE`, the plot output is no longer wrapped in
  [`shinyjqui::jqui_resizable()`](https://yang-tang.github.io/shinyjqui/reference/Interactions.html),
  which avoids a redundant resize handle when the output is embedded in
  a container that already provides resizing (such as the Figure Builder
  app cards).
- Added a new `plotthis_DotPlot` module
  ([`plotthis_DotPlotInputsUI()`](https://j-andrews7.github.io/VizModules/reference/plotthis_DotPlotInputsUI.md),
  [`plotthis_DotPlotOutputUI()`](https://j-andrews7.github.io/VizModules/reference/plotthis_DotPlotOutputUI.md),
  [`plotthis_DotPlotServer()`](https://j-andrews7.github.io/VizModules/reference/plotthis_DotPlotServer.md),
  and the
  [`plotthis_DotPlotApp()`](https://j-andrews7.github.io/VizModules/reference/plotthis_DotPlotApp.md)
  convenience wrapper) that wraps
  [`plotthis::DotPlot()`](https://pwwang.github.io/plotthis/reference/dotplot.html)
  for interactive dot plots, including a custom dot-size legend since
  plotly still lacks that capability.
- Added the `example_markers` dataset, a simulated single-cell
  marker-gene expression table (immune cell types × marker genes) used
  as the default example data for the DotPlot module.
- Added “Source Data” download button at the bottom of every module’s
  control panel. The button creates and downloads a ZIP file containing
  a self-contained HTML of the plotly plot, a CSV of the plot data
  (retrieved via
  [`plotly::plotly_data()`](https://rdrr.io/pkg/plotly/man/plotly_data.html)),
  and for modules with statistics enabled (Box / Violin / yPlot), a
  table of the statistics info. Source downloads are now built from the
  exported
  [`collect_source_data()`](https://j-andrews7.github.io/VizModules/reference/collect_source_data.md)
  and
  [`create_source_download_handler()`](https://j-andrews7.github.io/VizModules/reference/create_source_download_handler.md)
  helpers, and each module server returns its source reactive so it can
  be reused (e.g. by the Figure Builder). Given source data is now
  required by many journals, this is important.
- Removed old interactive plot download button and associated helper
  function.
- Removed old dynamically hidden stats download button and associated
  logic, since stats are now included in the source download when
  applicable.
- Statistic helper functions are now exported allowing users to annotate
  plotly graphs with custom statistics:
  [`compute_pairwise_stats()`](https://j-andrews7.github.io/VizModules/reference/compute_pairwise_stats.md),
  [`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md),
  [`apply_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/apply_stat_annotations.md),
  [`generate_pair_strings()`](https://j-andrews7.github.io/VizModules/reference/generate_pair_strings.md),
  and
  [`parse_pair_strings()`](https://j-andrews7.github.io/VizModules/reference/parse_pair_strings.md).
- Exposed
  [`empty_plot()`](https://j-andrews7.github.io/VizModules/reference/empty_plot.md)
  for use as a placeholder, e.g. if parameters aren’t valid for a given
  plot type, to pass that info to user without ugly error messages.
- Faceting improvements - new internal helpers that control subplot
  spacing, subplot size, and facet_scale handling. This fixes much of
  the wonkiness for plots with many panels. Uniform inputs added for
  panel spacing across all modules.
- Axis titles now uniformly added as annotations to allow interactive
  repositioning.
- Condensed package wide workflows with simple helpers,
  e.g. [`apply_title_layout()`](https://j-andrews7.github.io/VizModules/reference/apply_title_layout.md),
  resulting in significantly less jank.
- Axis adjustments are now properly reflected in axis/legend titles for
  appropriate modules, e.g. `yPlot`, `scatterPlot`, `linePlot`.
- Removed a handful of spurious/non-functional inputs, particularly for
  the `dittoViz_scatterPlot` module.
- Custom `size.by` legends added for `plotthis_DotPlot` and
  `dittoViz_scatterPlot` modules, since plotly does not yet support
  these.
- Update docstrings to reflect new inputs and features and clarify which
  parameters of underlying plotting functions may not be implemented.
- Various border fixes for faceted plots.

## VizModules 0.1.1

CRAN release: 2026-04-08

- Minor DESCRIPTION and doc fixes for CRAN compliance.

## VizModules 0.1.0

- Submitted to CRAN.
