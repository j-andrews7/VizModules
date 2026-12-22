# Statistical Testing

The `BoxPlot`, `yPlot`, and `freqPlot` modules have a **Stats** tab that
compares groups and draws the results as brackets above the data. The
functions behind it are exported, so you can add brackets to your own
plotly figures.

## Using the Stats tab

The example apps open with testing already on. This one compares
salaries between neighboring job levels:

``` r

library(VizModules)
plotthis_BoxPlotApp()
```

Every control can be set in `defaults`. Comparisons are written as
`"A vs B"`, in either order:

``` r

plotthis_BoxPlotApp(
    data_list = list("iris" = example_iris),
    defaults = list(
        x.data        = "Species",
        y.data        = "Sepal.Length",
        stats.enabled = TRUE,
        stat.display  = "symbol",
        stat.pairs    = c("setosa vs versicolor", "versicolor vs virginica")
    )
)
```

| Control | Input ID | Default | Description |
|----|----|----|----|
| Enable Stats | `stats.enabled` | `FALSE` | Turns testing on |
| Test | `stat.test` | `"wilcox.test"` | Or `"t.test"`, `"kruskal.test"`, `"anova"` |
| P-value Adjustment | `stat.p.adjust` | `"holm"` | Any [`p.adjust()`](https://rdrr.io/r/stats/p.adjust.html) method |
| Display | `stat.display` | `"p.adj"` | Or `"p.value"`, or `"symbol"` for `*` to `****` |
| Significance Threshold | `stat.sig.threshold` | `0.05` | Results above this are labelled `ns` |
| Hide Non-Significant | `stat.hide.ns` | `TRUE` | Leaves out `ns` brackets |
| Paired Test | `stat.paired` | `FALSE` | Paired Wilcoxon or t-test |
| Comparisons | `stat.pairs` | all pairs | The pairs to test |
| Per Facet Panel | `stat.per.facet` | `TRUE` | Tests each facet panel separately |
| Bracket Style | `stat.bracket.style` | `"capped"` | Or `"flat"`, without end ticks |

The tab also has controls for bracket color, width, and spacing.

If no brackets appear, the comparisons may all be non-significant. Turn
off **Hide Non-Significant** to see them.

### Tests

- The Wilcoxon and t-tests compare pairs of groups, and draw one bracket
  per pair.
- The Kruskal-Wallis test and ANOVA compare all groups at once, and show
  one p-value.
- Paired tests need the same number of observations in each group,
  sorted so that row *i* of one group pairs with row *i* of the other.

### Adjusted axes

Tests use the values as plotted. If a `yPlot` has a log10 **Y Adjustment
Function**, a t-test compares log10 values. When a function and a **Y
Adjustment** such as z-score are both set, the function is applied
first.

### When brackets are not drawn

Brackets need room above the data on a vertical value axis. They are
left out of a rotated `BoxPlot`, and of a `yPlot` or `freqPlot` that
includes a ridge plot. The tests still run, and their results are in the
download.

If each facet panel has its own y scale (`"free"` or `"free_y"`),
brackets sit above each panel’s own data, and **Y Axis Min** and **Y
Axis Max** are ignored.

### Downloading results

The **Source Download** button includes a CSV of the test results, with
the correction method and threshold in its header.

## Adding brackets to your own figure

Three functions do the work:

1.  [`compute_pairwise_stats()`](https://j-andrews7.github.io/VizModules/reference/compute_pairwise_stats.md)
    runs the tests and returns a data frame.
2.  [`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md)
    works out where each bracket goes.
3.  [`apply_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/apply_stat_annotations.md)
    adds them to the figure.

``` r

library(VizModules)
library(ggplot2)
library(plotly)

stats_df <- compute_pairwise_stats(
    df   = example_iris,
    x    = "Species",
    y    = "Sepal.Length",
    test = "wilcox.test",
    p.adjust.method = "holm"
)

p <- ggplot(example_iris, aes(x = Species, y = Sepal.Length)) +
    geom_boxplot()
fig <- ggplotly(p)

stat_result <- create_stat_annotations(
    stats_df = stats_df,
    fig      = fig,
    df       = example_iris,
    x        = "Species",
    y        = "Sepal.Length",
    display  = "symbol"
)

apply_stat_annotations(fig, stat_result)
```

The category positions are read from the figure, which can come from
[`ggplotly()`](https://rdrr.io/pkg/plotly/man/ggplotly.html) or
[`plot_ly()`](https://rdrr.io/pkg/plotly/man/plot_ly.html).

### Choosing comparisons

All pairs are tested by default. To test only some, pass `pairs` as a
list of length-2 vectors:

``` r

stats_df <- compute_pairwise_stats(
    df    = example_iris,
    x     = "Species",
    y     = "Sepal.Length",
    pairs = list(c("setosa", "versicolor"), c("versicolor", "virginica"))
)
```

For a selector in your own app,
[`generate_pair_strings()`](https://j-andrews7.github.io/VizModules/reference/generate_pair_strings.md)
makes the `"A vs B"` choices, and
[`parse_pair_strings()`](https://j-andrews7.github.io/VizModules/reference/parse_pair_strings.md)
converts the selected ones to this list. If a group name can contain
`" vs "`, pass the group names as `levels` to
[`parse_pair_strings()`](https://j-andrews7.github.io/VizModules/reference/parse_pair_strings.md).

### Facets and groups

`facet.by` with `per.facet = TRUE` tests each panel separately.
`group.by` compares the groups within each x category.

``` r

compute_pairwise_stats(
    df        = example_rnaseq,
    x         = "condition",
    y         = "log2_cpm",
    test      = "wilcox.test",
    facet.by  = "gene",
    per.facet = TRUE
)
```

Pass the same `facet.by` and `group.by` to
[`create_stat_annotations()`](https://j-andrews7.github.io/VizModules/reference/create_stat_annotations.md),
and `free.y = TRUE` if the panels have separate y scales.

### Transformed values

These functions use the values you give them. If the plot transforms a
column, transform it in the data too, or the brackets will be drawn at
the wrong height.
[`adjust_column_values()`](https://j-andrews7.github.io/VizModules/reference/adjust_column_values.md)
applies the same transformations as dittoViz:

``` r

plotted <- adjust_column_values(example_iris, y.col = "Sepal.Length", y.adj.fun = "log10")

stats_df <- compute_pairwise_stats(plotted, x = "Species", y = "Sepal.Length.adj")
fig <- dittoViz::yPlot(example_iris, "Sepal.Length", "Species",
    var.adj.fxn = log10, plots = "boxplot", do.hover = TRUE)
stat_result <- create_stat_annotations(stats_df, fig = fig, df = plotted,
    x = "Species", y = "Sepal.Length.adj")
apply_stat_annotations(fig, stat_result)
```

### Columns in the results

| Column | Description |
|----|----|
| `group1`, `group2` | Groups compared (`"all"` for Kruskal-Wallis and ANOVA) |
| `p.value`, `p.adj` | Raw and adjusted p-values |
| `p.signif` | `ns`, `*`, `**`, `***`, or `****` |
| `test` | Test name |
| `facet_level`, `x_level` | Facet panel and x category, or `NA` |
