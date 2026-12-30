# Helpers

## Standard tabs

Each takes `ns` and `defaults`. Call its reset function in the Reset observer.

| UI | Controls | Reset |
|---|---|---|
| `uniform_axes_inputs_ui(ns, defaults, include.rotate, include.flip, include.padding)` | Fonts, borders, gridlines, ticks, padding, facet titles | `reset_axes_inputs(session, defaults)` |
| `uniform_legend_inputs_ui(ns, defaults)` | Visibility, fonts, text sizes | `reset_legend_inputs(session, defaults)` |
| `uniform_lines_inputs_ui(ns, defaults, include.fit.lines)` | Reference lines | `reset_lines_inputs(session, include.fit.lines, defaults)` |
| `uniform_plotly_inputs_ui(ns, defaults)` | Download format, margins, drawn shapes | `reset_plotly_inputs(session, defaults)` |
| `uniform_subplot_spacing_inputs_ui(ns, defaults)` | Space between facet panels (Facet tab) | `reset_plotly_inputs()` |
| `uniform_stats_inputs_ui(ns, defaults)` | Tests and brackets | `reset_stats_inputs(session, defaults, pair_strings)` |
| `uniform_annotation_inputs_ui(ns, defaults, choices)` | Highlighting and labelling points | `reset_annotation_inputs(session, defaults, choices)` |
| `uniform_colorscale_inputs_ui(ns, defaults)` | Continuous color scale. Apply with `resolve_colorscale()` | `reset_colorscale_inputs(session, defaults)` |

If an axis has its own limit inputs, leave it out of `include.padding`, and out of `padding.axes` in
`apply_uniform_styling()`.

## Inputs

| Helper | Use |
|---|---|
| `organize_inputs(tag.list, id, title, tack, columns)` | Lay out the tabs |
| `module_tack_ui(ns, defaults)` | Auto Update, Update, Reset, and Source Download |
| `viz_select_input()`, `update_viz_select()` | Dropdowns that stay fast with many choices |
| `discrete_choices(data, keep = )` | Columns for color, shape, and group. Pass the input's default as `keep` |
| `facet_check(data)` | Columns for facets |
| `level_order_input()`, `level_order_choices()` | Drag-and-drop category order |
| `hide_input()`, `show_input()` | Hide or show a control and close the gap |
| `toggle_facet_title_inputs(session, faceted, hidden = hide.inputs)` | Swap main title and facet title controls |

## Server

| Helper | Use | Read in the drawing function |
|---|---|---|
| `require_data_frame(data)` | Wait for `NULL` data and convert other types. First line of the server | `data()` |
| `setup_reactive_defaults(defaults, input, session)` | Reactive defaults. First in `moduleServer()`. Read inputs as `params$get("key")` in a reactive without `isolate_fn`, such as `palette_groups` | |
| `cached_structure(build, input, session, data, params, extra)` | Draw and cache the plot | |
| `setup_auto_update_logic(input, params)` | Gives `isolate_fn` for the styling step | |
| `setup_group_colors(input, key, groups, default_palette, defaults, params)` | Color picker values | `isolate_fn(palette_store())` |
| `.setup_fitted_range(input, session, data, fit, key, defaults, headroom, params)` | Axis limits fitted to the data | `isolate_fn(y_limits$store())` |
| `setup_level_order(input, session, data, column, defaults)` | Category order | `isolate_fn(x_order())` |
| `.setup_point_selection(input, source, drawn, data, layout)` | Lasso and box selections | |
| `setup_manual_edits()`, `finalize_manual_edits()`, `reset_manual_edits()` | Keep users' edits, and discard them on Reset | |
| `reset_group_colors(session, key, defaults, groups, default_palette)` | Reset a color picker | |
| `collect_source_data()`, `create_source_download_handler()` | Source Download | |

`.setup_fitted_range()` returns a list with `store` and `reset(range, default)`. Call `reset` in the Reset
observer.

## Values

| Helper | Use |
|---|---|
| `nz_value(x)` | Is this a non-empty string? Safe when the input has no value yet |
| `blank_to_null(x)`, `na_to_null(x)` | Empty inputs to `NULL` |
| `resolve_palette(groups, selected, default_palette, manual)` | Final color for each group |
| `default_group_colors(defaults, key)` | Colors given in `defaults` |
| `as_plotted(df, cols, adjustment, adj.fxn)`, `adjusted_values()` | Data as drawn, after transformation |
| `adjustment_fn(adjustment, adj.fxn)` | Pass to dittoViz as `*.adj.fxn`, and leave `*.adjustment` unset |
| `with_stable_seed(expr)` | Keep jitter in place |

## Figure

`apply_uniform_styling()` applies the Axes, Legend, Lines, and Plotly tabs, so do not call the functions
behind it yourself. Others, for the drawing function:

| Helper | Use |
|---|---|
| `create_ggplot_axis_style(input, isolate_fn)` | Theme settings for a ggplot |
| `apply_facet_subplot_spacing(fig, spacing, ncol, nrow)` | Space between facet panels |
| `add_size_legend()` | Size legend, which plotly leaves out |
| `add_marginal_plots()` | Density, histogram, or rug beside the plot |
| `split_color_shape_legend()` | Separate color and shape legends |
| `mark_overlay_axes(fig, axes)` | Protect the axes of extra panels from the shared styling |
| `auto_webgl(fig)`, with `webgl_input(ns)` | Speed up plots with many points |
| `empty_plot()` | Placeholder when there is nothing to draw |

In `renderPlotly()`, `apply_render_margins(fig, input)` comes just before `finalize_manual_edits()`. Labels you
draw outside the plot area need room reserved with `.add_room()`.

## Highlighting and labelling points

1. Include the `annotate.by` column in the hover text, which is where values are read from.
2. `parse_highlight_values(x, available)` reads the typed list.
3. `apply_highlight_styling()` restyles the points. Set `require.markers = TRUE` if boxes or violins are drawn
   from the same data.
4. `create_highlight_annotations()` and `create_selected_annotations()` make labels, and
   `merge_annotation_sets()` combines them.
5. Add them to `fig$x$layout$annotations`. Replacing it removes facet titles and brackets.
