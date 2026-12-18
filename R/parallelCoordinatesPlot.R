#' Create an Interactive Parallel Coordinates Plot with plotly
#'
#' Generates a customizable interactive parallel coordinates plot using plotly,
#' supporting dimension selection, color mapping, and font styling.
#'
#' The title sits a fixed number of pixels above the dimension labels. The room
#' the title and the labels need beyond the plot area is recorded for
#' [apply_render_margins()].
#'
#' @param data A data.frame or tibble containing the data to plot.
#' @param dimensions Character vector of column names to use as dimensions (axes).
#'   Must contain at least two columns. Non-numeric columns are mapped to integers.
#' @param color.by Optional character, column name to color lines by.
#'   Numeric columns use a continuous colorscale (`color.scale`); categorical
#'   columns use a discrete palette (`palette.selection`) and are displayed
#'   with category names on the colorbar. Default: NULL.
#' @param color.scale Character, plotly colorscale name for line coloring when
#'   `color.by` is numeric. Options include "Viridis", "Cividis", "Inferno",
#'   "Magma", "Plasma", "Blues", "Greens", "Reds", "Oranges", "RdBu", "RdYlBu",
#'   "Spectral", "Jet", "Hot", "Cool", "Portland". Default: "Viridis".
#' @param palette.selection Character vector of hex colors used to color lines
#'   when `color.by` is categorical. May be unnamed (colors applied in
#'   order to the sorted unique levels) or named by level. If `NULL`, the
#'   plotly `color.scale` is used as a fallback. Default: NULL.
#' @param show.colorbar Logical, whether to show the colorbar. Default: TRUE.
#' @param label.font.size Numeric, font size for dimension labels. Default: 12.
#' @param label.font.color Character, hex color for dimension labels. Default: "black".
#' @param label.font.family Character, font family for dimension labels. Default: "Arial".
#' @param tick.font.size Numeric, font size for axis tick labels. Default: 10.
#' @param tick.font.color Character, hex color for axis tick labels. Default: "black".
#' @param tick.font.family Character, font family for axis tick labels. Default: "Arial".
#' @param title.text Character, main title text for the plot. Default: "".
#' @param title.font.size Numeric, font size for plot title. Default: 16.
#' @param title.font.family Character, font family for plot title. Default: "Arial".
#' @param title.font.color Character, hex color for plot title text. Default: "black".
#' @param bgcolor Character, hex color for the plot background. Default: "#FFFFFF".
#'
#' @details
#' plotly draws a parallel coordinates trace's lines with WebGL at a fixed width
#' of one pixel and fully opaque: its `line` takes only a colour and colour
#' scale, so line width and opacity cannot be set.
#'
#' @return A plotly object representing the interactive parallel coordinates plot.
#'
#' @import plotly
#'
#' @author Jacob Martin, Jared Andrews
#' @export
#'
#' @examples
#' fig <- parallelCoordinatesPlot(
#'     data = mtcars,
#'     dimensions = c("mpg", "cyl", "disp", "hp", "wt"),
#'     color.by = "mpg",
#'     color.scale = "Viridis"
#' )
parallelCoordinatesPlot <- function(
  data,
  dimensions,
  color.by = NULL,
  color.scale = "Viridis",
  palette.selection = NULL,
  show.colorbar = TRUE,
  label.font.size = 12,
  label.font.color = "black",
  label.font.family = "Arial",
  tick.font.size = 10,
  tick.font.color = "black",
  tick.font.family = "Arial",
  title.text = "",
  title.font.size = 16,
  title.font.family = "Arial",
  title.font.color = "black",
  bgcolor = "#FFFFFF"
) {
    df <- data

    # Build dimensions list for parcoords
    dim_list <- lapply(dimensions, function(col) {
        vals <- df[[col]]
        dim_spec <- list(label = col, values = vals)

        # For categorical columns, add tickvals and ticktext mapping
        if (!is.numeric(vals)) {
            lvls <- unique(as.character(vals))
            lvls <- sort(lvls)
            int_vals <- match(as.character(vals), lvls)
            dim_spec$values <- int_vals
            dim_spec$tickvals <- seq_along(lvls)
            dim_spec$ticktext <- lvls
        }

        dim_spec
    })

    # Build line spec
    if (!is.null(color.by) && nzchar(color.by) && color.by %in% names(df)) {
        color_vals <- df[[color.by]]
        is_categorical <- !is.numeric(color_vals)

        if (is_categorical) {
            # Map categorical color column to integers
            lvls <- sort(unique(as.character(color_vals)))
            color_vals <- match(as.character(color_vals), lvls)
            n_lvls <- length(lvls)

            # Resolve palette colors against levels
            if (!is.null(palette.selection) && length(palette.selection) > 0) {
                pal_colors <- palette.selection
                if (!is.null(names(pal_colors)) && any(nzchar(names(pal_colors)))) {
                    matched <- pal_colors[match(lvls, names(pal_colors))]
                    if (any(is.na(matched))) {
                        fill <- rep_len(unname(pal_colors), n_lvls)
                        matched[is.na(matched)] <- fill[is.na(matched)]
                    }
                    pal_colors <- unname(matched)
                } else {
                    pal_colors <- unname(rep_len(pal_colors, n_lvls))
                }

                # Build a discrete plotly colorscale with one solid band per level.
                # plotly's parcoords renderer rejects colorscales that contain
                # duplicate stop positions (it silently falls back to the default
                # continuous scale), so each band boundary is split by a tiny
                # epsilon to keep the stop positions strictly increasing while
                # still producing hard, discrete colour steps.
                if (n_lvls == 1) {
                    discrete_scale <- list(list(0, pal_colors[1]), list(1, pal_colors[1]))
                } else {
                    eps <- 1e-6
                    discrete_scale <- list(list(0, pal_colors[1]))
                    for (k in seq_len(n_lvls - 1)) {
                        boundary <- k / n_lvls
                        discrete_scale[[length(discrete_scale) + 1]] <- list(boundary - eps, pal_colors[k])
                        discrete_scale[[length(discrete_scale) + 1]] <- list(boundary + eps, pal_colors[k + 1])
                    }
                    discrete_scale[[length(discrete_scale) + 1]] <- list(1, pal_colors[n_lvls])
                }

                # Centre each integer category value within its colour band by
                # padding the colour range half a step on either side.
                line_spec <- list(
                    color = color_vals,
                    colorscale = discrete_scale,
                    autocolorscale = FALSE,
                    showscale = show.colorbar,
                    cmin = 0.5,
                    cmax = n_lvls + 0.5,
                    colorbar = list(
                        title = list(text = color.by),
                        tickmode = "array",
                        tickvals = seq_len(n_lvls),
                        ticktext = lvls
                    )
                )
            } else {
                # Fallback: use the plotly native colorscale on integer-mapped values
                line_spec <- list(
                    color = color_vals,
                    colorscale = color.scale,
                    showscale = show.colorbar,
                    cmin = min(color_vals, na.rm = TRUE),
                    cmax = max(color_vals, na.rm = TRUE),
                    colorbar = list(
                        title = list(text = color.by)
                    )
                )
            }
        } else {
            line_spec <- list(
                color = color_vals,
                colorscale = color.scale,
                showscale = show.colorbar,
                cmin = min(color_vals, na.rm = TRUE),
                cmax = max(color_vals, na.rm = TRUE),
                colorbar = list(
                    title = list(text = color.by)
                )
            )
        }
    } else {
        line_spec <- list(color = "#2C7BB6")
    }

    fig <- plot_ly(
        data = df,
        type = "parcoords",
        line = line_spec,
        dimensions = dim_list,
        labelfont = list(
            size = label.font.size,
            color = label.font.color,
            family = label.font.family
        ),
        tickfont = list(
            size = tick.font.size,
            color = tick.font.color,
            family = tick.font.family
        )
    )

    reach <- .parcoords_label_reach(dim_list, label.font.size, label.font.family, tick.font.size, tick.font.family)
    title <- .title_above_plot(list(
        text = title.text,
        font = list(size = title.font.size, family = title.font.family, color = title.font.color),
        x = 0.47, xanchor = "center"
    ), above = reach$t)

    fig <- fig |> layout(
        title = title$title,
        paper_bgcolor = bgcolor,
        plot_bgcolor = bgcolor,
        margin = list(t = 80, l = 80, r = 80, b = 60)
    )

    .add_room(fig, t = title$room, b = reach$b + 4, l = reach$l + 4, r = reach$r + 4)
}


#' How far a parallel coordinates plot's labels reach beyond its plot area
#'
#' plotly draws a parallel coordinates trace's axes across the plot area, the
#' first at its left edge and the last at its right, with each dimension's label
#' 28 pixels above the axis, its range (the values at the axis' ends) just above
#' and below it, and its tick labels left of it. So the labels reach above the
#' plot area, below it, left of it (the first axis' tick labels, and half of its
#' centred label and range), and right of it (half of the last axis' label and
#' range).
#'
#' @param dimensions The trace's `dimensions`: lists holding `label`, `values`,
#'   and, for a categorical dimension, `ticktext`.
#' @param label.size,label.family The dimension labels' font size and family.
#' @param tick.size,tick.family The tick labels' font size and family.
#'
#' @return A list of pixels, `t`, `b`, `l`, and `r`.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_parcoords_label_reach
#' @keywords internal
.parcoords_label_reach <- function(dimensions, label.size = 12, label.family = NULL,
                                   tick.size = 10, tick.family = NULL) {
    # The range is drawn in plotly's default 12 pixel font.
    range_size <- 12
    half_label <- function(d) {
        lims <- if (is.null(d$ticktext) && is.numeric(d$values)) range(d$values, na.rm = TRUE)
        range_w <- if (length(lims) == 2 && all(is.finite(lims))) {
            max(vapply(format(signif(lims, 4), trim = TRUE), .text_width_px, numeric(1), size = range_size))
        } else {
            0
        }
        max(.text_width_px(as.character(d$label %||% ""), label.size, label.family), range_w) / 2
    }
    tick_width <- function(d) {
        labels <- if (!is.null(d$ticktext)) {
            as.character(d$ticktext)
        } else if (is.numeric(d$values) && any(is.finite(d$values))) {
            format(pretty(range(d$values, na.rm = TRUE)), trim = TRUE)
        }
        if (!length(labels)) {
            return(0)
        }
        max(vapply(labels, .text_width_px, numeric(1), size = tick.size, family = tick.family))
    }
    if (!length(dimensions)) {
        return(list(t = 0, b = 0, l = 0, r = 0))
    }
    first <- dimensions[[1]]
    last <- dimensions[[length(dimensions)]]
    list(
        t = 28 + label.size,
        b = 10 + range_size,
        l = max(tick_width(first) + 4, half_label(first)),
        r = half_label(last)
    )
}
