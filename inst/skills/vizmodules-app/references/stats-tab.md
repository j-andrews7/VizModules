# Statistics

`dittoViz_yPlot`, `plotthis_BoxPlot`, and `dittoViz_freqPlot` have a Stats tab that draws significance
brackets. The switch is `stats.enabled`. Every other key starts with `stat.`, without the second "s".

| Key | Values | Default |
|---|---|---|
| `stats.enabled` | | `FALSE` |
| `stat.test` | `"wilcox.test"`, `"t.test"`, `"kruskal.test"`, `"anova"` | `"wilcox.test"` |
| `stat.p.adjust` | `"holm"`, `"hochberg"`, `"hommel"`, `"bonferroni"`, `"BH"`, `"BY"`, `"fdr"`, `"none"` | `"holm"` |
| `stat.display` | `"p.adj"`, `"p.value"`, `"symbol"` | `"p.adj"` |
| `stat.pairs` | `c("A vs B", ...)`, in either order | all pairs |
| `stat.hide.ns` | Hide non-significant brackets | `TRUE` |
| `stat.sig.threshold` | | `0.05` |
| `stat.paired` | | `FALSE` |
| `stat.per.facet` | Test each facet panel separately | `TRUE` |
| `stat.bracket.style` | `"capped"`, `"flat"` | `"capped"` |
| `stat.line.color`, `stat.line.width` | | `"#000000"`, `1` |
| `stat.step.increase`, `stat.text.bump`, `stat.bracket.inset` | Bracket spacing | |

```r
defaults = list(
    x.data = "cell_type", y.data = "log2_cpm", group.by = "condition",
    stats.enabled = TRUE, stat.p.adjust = "BH"
)
```

- With `group.by`, groups are compared within each x category.
- `kruskal.test` and `anova` give one overall p-value and no brackets.
- Paired tests need equal group sizes, with rows in matching order.
- Tests use the values as plotted, after any adjustment.

No brackets are drawn, although the tests still run and are in the download, when the values run along
the x-axis: a rotated box plot, or a plot that includes `"ridgeplot"`.

- **`dittoViz_yPlot`** hides the tab for several `var` columns with a `split.by` facet, or shown by group or
  color.
- **`dittoViz_freqPlot`** always tests each facet separately, so `stat.per.facet` has no effect. It compares
  one value per sample, so small numbers of samples may never reach significance.

## Brackets on your own plotly figure

```r
stats_df <- compute_pairwise_stats(df, "group", "value", test = "wilcox.test", p.adjust.method = "holm")
ann <- create_stat_annotations(stats_df, fig, df, "group", "value", display = "symbol")
fig <- apply_stat_annotations(fig, ann)
```

- `fig` can come from `ggplotly()` or `plot_ly()`. Category positions are read from its axis.
- Pass `group.by` and `facet.by` to both of the first two functions, and `free.y = TRUE` to the second if
  the panels have separate y scales.
- `df` must hold the values as plotted. `adjust_column_values()` applies dittoViz's transformations.
- For a selector, `generate_pair_strings(df, x, group.by)` makes the choices, and `parse_pair_strings()`
  converts the selected ones for the `pairs` argument.
