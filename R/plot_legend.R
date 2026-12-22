#' Rendered diameter of the U+25CF circle glyph relative to its font-size
#'
#' The HTML "black circle" glyph (`&#9679;`, U+25CF) used by the custom
#' size legend inks at roughly 0.44x its font-size across the sans-serif fonts
#' in plotly's default font stack (measured via the rendered ink bounding box;
#' the ratio is a property of the glyph design and is stable across those
#' fonts). A plotly marker's `size` attribute, by contrast, is its
#' diameter in px. Dividing a target marker diameter by this ratio yields the
#' glyph font-size that renders at that diameter, so the legend circles match
#' the plotted dots.
#'
#' @keywords internal
#' @noRd
.CIRCLE_GLYPH_DIAMETER_RATIO <- 0.44

#' Apply uniform legend styling to a plotly figure
#'
#' Shows or hides the legend and sets the font family, color and sizes of its
#' title and entry labels, so the "Legend" UI inputs behave consistently across
#' plot types. Existing legend settings (orientation, position, and any font
#' property not supplied) are preserved because `plotly::layout()` merges the
#' supplied attributes into the current layout. `NULL`, `NA` or blank values
#' are ignored, leaving the corresponding property untouched.
#'
#' Numeric colour mappings (for example `fill.by`/`color.by` on a
#' continuous variable) are rendered as a *colorbar* rather than a
#' categorical legend. The layout-level legend font and visibility do not affect
#' a colorbar, so the colorbar title and tick fonts are updated directly on each
#' trace (and on any shared `coloraxis`) using the same values, and hiding the
#' legend turns each colorbar's `showscale` off. This keeps the "Legend"
#' controls functional for both categorical and continuous legends.
#'
#' @param fig A plotly figure object.
#' @param title.size Numeric font size for the legend (or colorbar) title, and
#'   for the titles of a legend's sections (`legendgrouptitle`, such as the
#'   colour and shape sections of a scatter plot mapping both), or `NULL` to
#'   leave unchanged.
#' @param text.size Numeric font size for the legend entry labels (or colorbar
#'   tick labels), or `NULL` to leave unchanged.
#' @param position Optional length-2 vector `c(x, xanchor)` placing the legend
#'   horizontally, e.g. `c(1.02, "left")`. `NULL` (the default) leaves the
#'   position unchanged.
#' @param font.family Character font family for the legend title, section
#'   titles and entry labels (and colorbar title and ticks), or `NULL` to leave
#'   unchanged.
#' @param font.color Character color for the legend title, section titles and
#'   entry labels (and colorbar title and ticks), or `NULL` to leave unchanged.
#' @param show Logical. `FALSE` hides the legend and every colorbar; `TRUE` or
#'   `NULL` (the default) leave their visibility unchanged.
#' @param item.gap Numeric space in pixels between legend groups (plotly's
#'   `legend.tracegroupgap`), or `NULL` to leave unchanged. A ggplotly legend
#'   puts each entry in a group of its own, so this is the gap between its
#'   entries; a legend with sections (see [split_color_shape_legend()]) has one
#'   group per section. Entries in one group sit as close as plotly draws them.
#' @return The plotly figure with the requested legend styling applied.
#'   Returns the figure unchanged when `fig` is `NULL` or nothing valid is
#'   supplied.
#'
#' @author Jared Andrews
#' @importFrom plotly layout plotly_build
#' @importFrom utils modifyList
#' @export
#' @examples
#' fig <- plotly::plot_ly(iris,
#'     x = ~Sepal.Length, y = ~Sepal.Width,
#'     color = ~Species, type = "scatter", mode = "markers"
#' )
#' apply_legend_styling(fig, title.size = 16, text.size = 10, font.family = "Courier New")
#' apply_legend_styling(fig, show = FALSE)
apply_legend_styling <- function(fig, title.size = NULL, text.size = NULL, position = NULL,
                                 font.family = NULL, font.color = NULL, show = NULL, item.gap = NULL) {
    if (is.null(fig)) {
        return(fig)
    }

    valid_size <- function(s) is.numeric(s) && length(s) == 1L && !is.na(s)
    valid_string <- function(s) is.character(s) && length(s) == 1L && !is.na(s) && nzchar(s)
    hide <- isFALSE(show)

    # Family and colour style the title and the entries alike; each takes its
    # own size.
    shared_font <- list()
    if (valid_string(font.family)) {
        shared_font$family <- font.family
    }
    if (valid_string(font.color)) {
        shared_font$color <- font.color
    }
    legend_font <- shared_font
    if (valid_size(text.size)) {
        legend_font$size <- text.size
    }
    title_font <- shared_font
    if (valid_size(title.size)) {
        title_font$size <- title.size
    }

    valid_gap <- valid_size(item.gap) && item.gap >= 0
    if (length(legend_font) == 0L && length(title_font) == 0L && is.null(position) && !hide && !valid_gap) {
        return(fig)
    }

    # Categorical legend: title/entry fonts are layout attributes that
    # plotly::layout() merges into the current legend, preserving position,
    # orientation, and any font property not given here.
    legend_args <- list()
    if (length(legend_font) > 0L) {
        legend_args$font <- legend_font
    }
    if (length(title_font) > 0L) {
        legend_args$title <- list(font = title_font)
        # The titles of a legend's sections (see split_color_shape_legend()).
        legend_args$grouptitlefont <- title_font
    }

    if (!is.null(position)) {
        legend_args$x <- position[1]
        legend_args$xanchor <- position[2]
    }
    if (valid_gap) {
        legend_args$tracegroupgap <- item.gap
    }

    if (length(legend_args) > 0L) {
        fig <- plotly::layout(fig, legend = legend_args)
    }
    if (hide) {
        fig <- plotly::layout(fig, showlegend = FALSE)
    }

    # Continuous legend (colorbar): styled per trace/coloraxis because the
    # layout-level legend font has no effect on a colorbar.
    style_colorbar <- function(cb) {
        if (is.null(cb)) {
            return(NULL)
        }
        if (length(title_font) > 0L) {
            # Newer plotly nests the title font under title$font; older
            # versions (and ggplotly output) use the titlefont attribute.
            if (is.list(cb$title)) {
                cb$title$font <- modifyList(cb$title$font %||% list(), title_font)
            } else {
                cb$titlefont <- modifyList(cb$titlefont %||% list(), title_font)
            }
        }
        if (length(legend_font) > 0L) {
            cb$tickfont <- modifyList(cb$tickfont %||% list(), legend_font)
        }
        cb
    }

    # Whether a trace (or its marker/line) draws a colorbar. layout.showlegend
    # does not hide one, and ggplotly draws each on a dummy trace of its own.
    draws_colorbar <- function(x) is.list(x) && (!is.null(x$colorbar) || isTRUE(x$showscale))

    fig <- .ensure_built(fig)

    traces <- fig$x$data
    if (!is.null(traces) && length(traces) > 0L) {
        for (i in seq_along(traces)) {
            # Heatmap-type traces carry their colorbar at the top level. Read
            # the trace as it stands, so the whole-trace pass keeps the edits
            # made to its marker and line.
            for (key in c("marker", "line", "")) {
                trace <- fig$x$data[[i]]
                part <- if (nzchar(key)) trace[[key]] else trace
                if (!draws_colorbar(part)) {
                    next
                }
                part$colorbar <- style_colorbar(part$colorbar)
                if (hide) {
                    part$showscale <- FALSE
                }
                if (nzchar(key)) {
                    fig$x$data[[i]][[key]] <- part
                } else {
                    fig$x$data[[i]] <- part
                }
            }
        }
    }

    if (!is.null(fig$x$layout$coloraxis)) {
        fig$x$layout$coloraxis$colorbar <-
            style_colorbar(fig$x$layout$coloraxis$colorbar)
        if (hide) {
            fig$x$layout$coloraxis$showscale <- FALSE
        }
    }

    fig
}

#' Apply the uniform Legend inputs to a plotly figure
#'
#' Reads the inputs created by [uniform_legend_inputs_ui()] (`legend.show`,
#' `legend.font.family`, `legend.font.color`, `legend.title.size` and
#' `legend.text.size`) and applies them with [apply_legend_styling()], with no
#' gap between legend groups (`item.gap = 0`). A ggplotly legend puts each
#' entry in a group of its own, and plotly's default 10 pixel gap between them
#' makes a long legend scroll. An input
#' that has not reported yet (`NULL`) leaves its property unchanged, so the
#' legend stays visible until `legend.show` is `FALSE`.
#'
#' @param fig A plotly figure object.
#' @param input Shiny input object (or a list) containing the legend fields.
#' @param isolate_fn Function to isolate reactive values. Defaults to
#'   `shiny::isolate`.
#' @param position Passed to [apply_legend_styling()]; `NULL` keeps the legend
#'   where it is.
#'
#' @return The plotly figure with the legend inputs applied.
#'
#' @author Jared Andrews
#' @export
#' @seealso [uniform_legend_inputs_ui()], [reset_legend_inputs()], [apply_legend_styling()]
#' @examples
#' fig <- plotly::plot_ly(iris,
#'     x = ~Sepal.Length, y = ~Sepal.Width,
#'     color = ~Species, type = "scatter", mode = "markers"
#' )
#' legend_input <- list(
#'     legend.show = TRUE, legend.font.family = "Courier New", legend.font.color = "#333333",
#'     legend.title.size = 16, legend.text.size = 12
#' )
#' apply_legend_inputs(fig, legend_input, isolate_fn = identity)
apply_legend_inputs <- function(fig, input, isolate_fn = isolate, position = NULL) {
    apply_legend_styling(
        fig,
        title.size = isolate_fn(input$legend.title.size),
        text.size = isolate_fn(input$legend.text.size),
        position = position,
        font.family = isolate_fn(input$legend.font.family),
        font.color = isolate_fn(input$legend.font.color),
        show = isolate_fn(input$legend.show),
        item.gap = 0
    )
}


#' Hide jitter points from plotly legend
#'
#' Hides jitter point traces from the legend by setting showlegend to FALSE.
#' The jitter points remain visible in the plot but do not clutter the legend
#' with individual point entries.
#'
#' @param fig A plotly figure object containing scatter traces for jitter points.
#'
#' @return The modified plotly figure with jitter points hidden from the legend.
#'
#' @details This function iterates through all traces in the plotly figure and
#'   identifies scatter traces that represent jitter points (mode = "markers").
#'   For each jitter trace, it sets showlegend to FALSE, preventing them from
#'   appearing in the legend while keeping them visible in the plot. Box traces
#'   and other trace types are returned unchanged.
#'
#' @author Jacob Martin
#' @keywords internal
#' @rdname INTERNAL_hide_jitter_from_legend
.hide_jitter_from_legend <- function(fig) {
    stopifnot("plotly" %in% class(fig))
    for (i in seq_along(fig$x$data)) {
        fig_data <- fig$x$data[[i]]
        # Points drawn with WebGL (see auto_webgl()) are scattergl traces.
        if (isTRUE(fig_data$type %in% c("scatter", "scattergl")) && identical(fig_data$mode, "markers")) {
            fig_data$showlegend <- FALSE
        }
        fig$x$data[[i]] <- fig_data
    }
    fig
}


#' Give a plot's colour and shape their own legend sections
#'
#' A ggplot mapping both colour and shape to discrete columns has two legends,
#' but [plotly::ggplotly()] merges them into one with an entry per combination,
#' named `"(colour,shape)"` under a `"colour<br />shape"` title. This draws them
#' as ggplot2 does instead: one legend in two titled sections, an entry per
#' colour level and one per shape level (in black, as ggplot2 draws shape keys).
#' Clicking an entry hides or shows every trace of its level, and
#' double-clicking one shows only its level (`inst/src/legendSections.js`).
#'
#' The point traces drawn for each combination are kept, out of the legend and
#' tagged with their levels (in `meta`). A trace drawn for a colour alone, such
#' as a yPlot's boxes (`"(colour,1)"`, ggplot's placeholder shape for them),
#' becomes its level's colour entry; a level without one gets a data-less
#' legend-only trace, as does every shape level. Those are appended after the
#' existing traces, so no trace's index (a selection's curve number) moves.
#' Traces grouped under a colour level by name (the scatter plot's marginals)
#' are hidden and shown with it.
#'
#' @param fig A built plotly figure.
#' @param color.levels,shape.levels The colour and shape levels as plotted.
#' @param color.title,shape.title The sections' titles. `NULL` takes each from
#'   the legend title ggplotly wrote.
#' @param marker.size The size, in px, of the entries' markers.
#'
#' @return The figure, unchanged when no trace is drawn for a combination of a
#'   colour and a shape level.
#'
#' @seealso [apply_legend_styling()], whose title fonts style the section titles.
#' @author Jared Andrews
#' @export
#' @examples
#' d <- transform(mtcars, am = factor(am), vs = factor(vs))
#' p <- ggplot2::ggplot(d, ggplot2::aes(wt, mpg, colour = am, shape = vs)) +
#'     ggplot2::geom_point()
#' fig <- plotly::plotly_build(plotly::ggplotly(p))
#' fig <- split_color_shape_legend(fig, levels(d$am), levels(d$vs))
split_color_shape_legend <- function(fig, color.levels, shape.levels,
                                     color.title = NULL, shape.title = NULL, marker.size = 8) {
    traces <- fig$x$data
    color.levels <- unique(as.character(color.levels))
    shape.levels <- unique(as.character(shape.levels))
    if (!length(traces) || !length(color.levels) || !length(shape.levels)) {
        return(fig)
    }

    # The colour level a "(colour,...)" name starts with, and the rest. Longest
    # first, so a level that is a prefix of another (or holds a comma) is not
    # taken for it.
    by_length <- color.levels[order(-nchar(color.levels))]
    parse_name <- function(name) {
        if (!is.character(name) || length(name) != 1L || !startsWith(name, "(") || !endsWith(name, ")")) {
            return(NULL)
        }
        inner <- substr(name, 2L, nchar(name) - 1L)
        for (level in by_length) {
            prefix <- paste0(level, ",")
            if (startsWith(inner, prefix)) {
                return(list(color = level, rest = substring(inner, nchar(prefix) + 1L)))
            }
        }
        NULL
    }
    is_points <- function(tr) {
        mode <- tr$mode %||% ""
        isTRUE(tr$type %in% c("scatter", "scattergl")) && grepl("markers", mode, fixed = TRUE) &&
            !grepl("lines", mode, fixed = TRUE)
    }

    tags <- vector("list", length(traces))
    for (i in seq_along(traces)) {
        parsed <- parse_name(traces[[i]]$name)
        if (is.null(parsed)) {
            next
        }
        tags[[i]] <- if (is_points(traces[[i]]) && parsed$rest %in% shape.levels) {
            list(color = parsed$color, shape = parsed$rest)
        } else {
            list(color = parsed$color)
        }
    }
    combos <- which(vapply(tags, function(t) !is.null(t$shape), logical(1)))
    if (!length(combos)) {
        return(fig)
    }
    for (i in which(vapply(tags, is.null, logical(1)))) {
        group <- traces[[i]]$legendgroup
        if (is.character(group) && length(group) == 1L && group %in% color.levels) {
            tags[[i]] <- list(color = group, grouped = TRUE)
        }
    }

    # Titles: ggplotly's "colour<br />shape".
    parts <- strsplit(as.character(fig$x$layout$legend$title$text %||% ""), "<br\\s*/?>")[[1]]
    color.title <- color.title %||% (if (length(parts) >= 1L) parts[1]) %||% ""
    shape.title <- shape.title %||% (if (length(parts) >= 2L) parts[2]) %||% ""
    if (!is.null(fig$x$layout$legend$title)) {
        fig$x$layout$legend$title$text <- ""
    }

    color_group <- "vizmodules-color"
    shape_group <- "vizmodules-shape"
    # Ranks put the colour section first, each in level order.
    color_rank <- function(level) match(level, color.levels)
    shape_rank <- function(level) length(color.levels) + match(level, shape.levels)
    entry_of <- setNames(rep(NA_integer_, length(color.levels)), color.levels)

    for (i in which(!vapply(tags, is.null, logical(1)))) {
        tag <- tags[[i]]
        tr <- fig$x$data[[i]]
        if (!is.null(tag$shape)) {
            tr$showlegend <- FALSE
        } else if (!isTRUE(tag$grouped)) {
            # Drawn for a colour alone: named for it, and its first legend entry is
            # the level's.
            tr$name <- tag$color
            tr$legendgroup <- color_group
            if (is.na(entry_of[[tag$color]]) && !isFALSE(tr$showlegend)) {
                entry_of[[tag$color]] <- i
                tag$entry <- "color"
                tr$legendgrouptitle <- list(text = color.title)
                tr$legendrank <- color_rank(tag$color)
            } else {
                tr$showlegend <- FALSE
            }
        }
        tag$grouped <- NULL
        tr$meta <- c(if (is.list(tr$meta)) tr$meta, list(vizmodules_legend = tag))
        fig$x$data[[i]] <- tr
    }

    # Entries for the levels no trace stands for, on the plot's first panel.
    first <- traces[[combos[1]]]
    entry <- function(name, group, title, rank, marker, tag) {
        list(
            type = "scatter", mode = "markers", x = list(NA), y = list(NA),
            xaxis = first$xaxis %||% "x", yaxis = first$yaxis %||% "y",
            name = name, legendgroup = group, legendgrouptitle = list(text = title),
            legendrank = rank, showlegend = TRUE, hoverinfo = "skip",
            marker = c(marker, list(size = marker.size)),
            meta = list(vizmodules_legend = tag)
        )
    }
    single <- function(x) if (is.character(x) && length(x) >= 1L) x[[1]] else NULL
    combo_for <- function(field, level) {
        combos[vapply(combos, function(i) identical(tags[[i]][[field]], level), logical(1))][1]
    }
    added <- list()
    for (level in color.levels[is.na(entry_of)]) {
        i <- combo_for("color", level)
        if (is.na(i)) {
            next
        }
        marker <- traces[[i]]$marker
        color <- single(marker$color)
        if (is.null(color) || identical(color, "transparent")) {
            color <- single(marker$line$color) %||% "#000000"
        }
        added[[length(added) + 1L]] <- entry(
            level, color_group, color.title, color_rank(level),
            list(symbol = "circle", color = color, line = list(width = 0)),
            list(entry = "color", color = level)
        )
    }
    for (level in shape.levels) {
        i <- combo_for("shape", level)
        if (is.na(i)) {
            next
        }
        marker <- traces[[i]]$marker
        # A shape drawn without a fill (ggplot's 21-25 with no fill) keeps none.
        fill <- if (identical(single(marker$color), "transparent")) "transparent" else "#000000"
        added[[length(added) + 1L]] <- entry(
            level, shape_group, shape.title, shape_rank(level),
            list(
                symbol = single(marker$symbol) %||% "circle", color = fill,
                line = list(color = "#000000", width = marker$line$width %||% 1)
            ),
            list(entry = "shape", shape = level)
        )
    }
    fig$x$data <- c(fig$x$data, added)

    fig$dependencies <- c(fig$dependencies, list(htmlDependency(
        name = "vizmodules-legend-sections",
        version = .pkg_version("VizModules"),
        src = "src",
        package = "VizModules",
        script = "legendSections.js"
    )))
    htmlwidgets::onRender(fig, htmlwidgets::JS(
        "function(el) { if (window.VizModulesLegend) { window.VizModulesLegend.attach(el); } }"
    ))
}


#' Add a point-size legend to a plotly figure
#'
#' plotly drops the size legend when marker size encodes a numeric column
#' (plotly.R#705), whether the figure comes from [plotly::ggplotly()] or is
#' built by hand. This draws one in its place: a title over a column of circles
#' with numeric labels, outside the right edge of the plot area so it does not
#' overlap the data. The breaks run evenly across the size scale's `limits`, and
#' each circle is drawn at the size the scale gives its value, so the legend
#' follows the plot's size scaling. The DotPlot and scatter plot modules use it,
#' and a module in another package can too.
#'
#' The legend's top left corner is placed at one point, `(start.x, start.y)`, in
#' paper coordinates, and its title, circles, and labels sit a fixed number of
#' pixels from that point, so their spacing does not change with the plot's size. Its
#' annotations share `annotationGroup = "size legend"`, which makes a module
#' plot move the whole legend when any part of it is dragged (see
#' [finalize_manual_edits()]). The room it needs right of the plot area is
#' recorded for [apply_render_margins()], which widens the right margin to fit.
#' How far the legend sits from the plot is a fraction of the plot's width, so
#' that room is worked out for a plot 1000 pixels wide.
#'
#' For a ggplot drawn with `scale_size(range = r, limits = l)`, pass
#' `size.range = r` and `limits = l`. Without `size.range`, the circles are read
#' from the figure's own markers instead, taking its smallest and largest to be
#' the data's minimum and maximum.
#'
#' Call it after the figure's traces are complete. It builds the figure and
#' appends its annotations to the built layout, so later
#' [plotly::plotly_build()] calls (e.g. [apply_legend_inputs()] or
#' [axis_titles_as_annotations()]) do not duplicate them. A module hiding its
#' legend should pass `size.by = NULL`.
#'
#' @param fig A plotly figure object.
#' @param data A data frame containing the variable mapped to point size.
#' @param size.by Character string, or `NULL`. Name of the column in
#'   `data` whose range determines the legend break labels. When `NULL`
#'   or empty (no size mapping is in effect), the figure is returned unchanged.
#' @param gap Numeric. Pixels between consecutive legend entries. Defaults to
#'   `6`.
#' @param size.values Numeric vector of font sizes (px) used to render the
#'   circle glyphs, one per legend entry. When `NULL` (the default), the
#'   glyph sizes follow the plot's size scaling: from `size.range` when it is
#'   given, otherwise from the marker sizes in `fig`. The marker pixel
#'   diameters are converted to glyph font-sizes via
#'   `.CIRCLE_GLYPH_DIAMETER_RATIO` so the rendered circles match the plotted
#'   dots. When supplied, the vector is used verbatim as font sizes and its
#'   length determines the number of legend entries.
#' @param title Character. Legend title. Defaults to `size.by`.
#' @param digits Integer, or `NULL`. Decimal places the break labels are
#'   rounded to. When `NULL` (the default), the break values are printed as
#'   they are. Breaks that come out with the same label share one entry.
#' @param title.size Numeric, or `NULL`. Font size (px) of the legend
#'   title annotation. When `NULL`, plotly's default is used.
#' @param text.size Numeric, or `NULL`. Font size (px) of the numeric
#'   label annotations. Defaults to `12` when `NULL`.
#' @param start.y Numeric. Paper-space y coordinate (0–1) of the legend's top
#'   edge, the top of its title; the entries stack downward beneath the title.
#'   Lower it to offset the size legend from an overlapping color/shape legend.
#'   Invalid values fall back to the default. Defaults to `0.95`.
#' @param start.x Numeric. Paper-space x coordinate of the legend's left edge.
#'   Values just above `1` place the legend to the right of the plot area; the
#'   default, `1.02`, lines it up with plotly's own legend and colorbar. Invalid
#'   values fall back to the default.
#' @param font.family Character, or `NULL`. Font family of the title and label
#'   annotations. When `NULL`, plotly's default is used.
#' @param font.color Character, or `NULL`. Font color of the title and label
#'   annotations. Defaults to `"#000000"` when `NULL`. The circles stay black.
#' @param limits Numeric length-2 vector, or `NULL`. The `size.by` values drawn
#'   at the smallest and largest sizes, as given to the plot's size scale. The
#'   breaks run evenly between them. A `NA` end takes the data's minimum or
#'   maximum, and limits that are not in increasing order fall back to the
#'   data's range. Defaults to `NULL`, the data's range.
#' @param size.range Numeric length-2 vector, or `NULL`. The size range the
#'   plot's size scale maps `limits` onto, in ggplot2 size units (the `range`
#'   of [ggplot2::scale_size()]). When given, each circle is drawn at the size
#'   the scale gives its break. When `NULL` (the default), the circles are read
#'   from the marker sizes in `fig`.
#' @param breaks Numeric vector, or `NULL`. The `size.by` values to draw a circle
#'   for, in place of five spaced evenly between the limits. Values outside the
#'   limits are dropped. Useful for round labels, or to leave out the lower limit
#'   of a scale whose `size.range` starts at 0, which would draw an empty circle.
#'   When `size.values` is also given, it is recycled to one glyph size per break.
#'   Defaults to `NULL`.
#'
#' @return The built plotly figure with size-legend annotations appended, or
#'   the unmodified figure when `size.by` is `NULL`/empty, not present in
#'   `data`, not numeric, or has no finite values.
#'
#' @export
#' @author Jacob Martin, Jared Andrews
#' @examples
#' library(plotly)
#' df <- data.frame(x = 1:5, y = c(2, 4, 3, 5, 1), n = c(10, 40, 25, 80, 55))
#' fig <- plot_ly(df, x = ~x, y = ~y, type = "scatter", mode = "markers",
#'     marker = list(size = sqrt(df$n) * 3))
#' add_size_legend(fig, df, size.by = "n", title = "Count", digits = 0)
#'
#' # A ggplot with a fixed size scale: the legend runs 0, 25, ..., 100.
#' library(ggplot2)
#' p <- ggplot(df, aes(x, y, size = n)) +
#'     geom_point() +
#'     scale_size(range = c(2, 8), limits = c(0, 100))
#' add_size_legend(ggplotly(p), df, size.by = "n", limits = c(0, 100), size.range = c(2, 8))
add_size_legend <- function(fig, data, size.by, gap = 6, size.values = NULL, title = size.by,
                            digits = NULL, title.size = NULL, text.size = NULL, start.y = 0.95,
                            start.x = 1.02, font.family = NULL, font.color = NULL,
                            limits = NULL, size.range = NULL, breaks = NULL) {
    # No size mapping -> nothing to draw, return the figure untouched.
    if (is.null(size.by) || !is.character(size.by) || length(size.by) != 1 ||
        !nzchar(size.by) || !size.by %in% names(data)) {
        return(fig)
    }

    vals <- data[[size.by]]
    if (!is.numeric(vals) || !any(is.finite(vals))) {
        return(fig)
    }

    valid_size <- function(s) is.numeric(s) && length(s) == 1L && !is.na(s)

    if (!valid_size(start.x)) {
        start.x <- 1.02
    }

    if (!valid_size(start.y)) {
        start.y <- 0.95
    }

    lims <- .size_limits(vals, limits[1], limits[2])
    # Caller-chosen breaks, kept within the limits; without any, five run evenly
    # between them (or one per size.values glyph).
    breaks <- if (is.numeric(breaks)) breaks[is.finite(breaks) & breaks >= lims[1] & breaks <= lims[2]] else numeric(0)
    breaks <- sort(unique(breaks))
    if (length(breaks) == 0) {
        n_breaks <- if (!is.null(size.values)) length(size.values) else 5L
        breaks <- seq(from = lims[1], to = lims[2], length.out = n_breaks)
    }
    if (!is.null(size.values) && length(size.values) != length(breaks)) {
        size.values <- rep_len(size.values, length(breaks))
    }
    labels <- format(if (valid_size(digits)) round(breaks, digits) else breaks, trim = TRUE, scientific = FALSE)
    # One entry per label: a constant column has a single break, and rounding can
    # give neighbouring breaks the same label.
    shown <- !duplicated(labels)
    breaks <- breaks[shown]
    labels <- labels[shown]
    size.values <- size.values[shown]
    n_breaks <- length(breaks)

    # Build the figure once up front. This consolidates marker attributes (so
    # marker sizes can be read back) and, crucially, lets us append the legend
    # annotations directly to the built layout below. Using add_annotations()
    # instead would defer the annotations into layoutAttrs, which any later
    # plotly_build() call (e.g. apply_legend_styling(),
    # axis_titles_as_annotations()) re-merges, duplicating every annotation.
    fig <- .ensure_built(fig)

    # Size each circle as the plot sizes its break, on ggplot2's area scale
    # (scale_size(), which plotthis and dittoViz both use): from the scale's own
    # range when the caller gives it, otherwise from the figure's markers.
    if (is.null(size.values)) {
        range_known <- is.numeric(size.range) && length(size.range) == 2L && all(is.finite(size.range))
        marker_sizes <- if (range_known) numeric(0) else .extract_marker_sizes(fig)
        break_diameters <- if (range_known) {
            .size_scale_px(breaks, size.range, lims)
        } else if (length(marker_sizes) > 0) {
            # The smallest and largest markers are the data's extremes, which sit
            # inside the limits when those are wider than the data. Diameter is
            # linear in the square root of a value's position within the limits,
            # so the breaks are placed on that line.
            d_min <- min(marker_sizes)
            d_max <- max(marker_sizes)
            ends <- .size_scale_position(range(vals[is.finite(vals)]), lims)
            pos <- .size_scale_position(breaks, lims)
            if (ends[2] > ends[1]) {
                pmax(0, d_min + (d_max - d_min) * (pos - ends[1]) / (ends[2] - ends[1]))
            } else {
                frac <- if (n_breaks > 1L) seq(0, 1, length.out = n_breaks) else 0
                d_min + (d_max - d_min) * sqrt(frac)
            }
        }
        # A plotly marker's `size` is its diameter in px, but the HTML circle
        # glyph (U+25CF) only inks ~0.44x its font-size. Scale the font-size
        # up so the legend glyphs render at the plotted marker diameters.
        size.values <- if (is.null(break_diameters)) {
            c(10, 20, 30, 40, 50)
        } else {
            break_diameters / .CIRCLE_GLYPH_DIAMETER_RATIO
        }
    }

    if (!valid_size(gap) || gap < 0) {
        gap <- 6
    }

    valid_string <- function(s) is.character(s) && length(s) == 1L && !is.na(s) && nzchar(s)
    text_font <- list(color = if (valid_string(font.color)) font.color else "#000000")
    if (valid_string(font.family)) {
        text_font$family <- font.family
    }
    title_font <- text_font
    if (valid_size(title.size)) {
        title_font$size <- title.size
    }
    label_font <- c(text_font, list(size = if (valid_size(text.size)) text.size else 12))

    # Strip the size variable from the (categorical) color/shape legend title.
    # When point size maps to a column, ggplotly joins each aesthetic's guide
    # title with "<br />", so the color legend ends up titled e.g.
    # "color<br />size". This manual legend already conveys size, so drop the
    # size line -- but only when the title actually combines multiple guides, so
    # a standalone (already-merged) title is left untouched.
    legend_title <- fig$x$layout$legend$title$text
    if (!is.null(legend_title) && is.character(legend_title) &&
        length(legend_title) == 1L) {
        parts <- unlist(strsplit(legend_title, "<br\\s*/?>|\n"))
        if (length(parts) > 1L) {
            kept <- parts[parts != size.by]
            if (length(kept) == 0L) {
                kept <- parts[1]
            }
            fig$x$layout$legend$title$text <- paste(kept, collapse = "<br />")
        }
    }

    # Every part of the legend shares one anchor, (start.x, start.y), its top
    # left corner, and is offset from it in pixels: plotly measures
    # `xshift`/`yshift` in pixels, so the spacing within the legend does not
    # change with the plot's size. The title hangs from the anchor, left-aligned
    # like plotly's own legend titles; the entries stack down beneath it, circles
    # centred on one vertical line with the widest at the anchor's left edge, and
    # labels in a column beside them. Sharing the anchor and a group (see
    # .add_group_drag_listener()) lets the legend be dragged as one piece.
    diameters <- size.values * .CIRCLE_GLYPH_DIAMETER_RATIO
    widest <- max(diameters, 0)
    label_gap_px <- 6
    label_height <- .text_height_px("0", label_font$size)
    heights <- pmax(diameters, label_height)
    title_height <- .text_height_px(title, title_font$size %||% 12) + 3
    centers <- title_height + cumsum(heights + gap) - gap - heights / 2

    member <- function(...) {
        # Tagged so facet-title styling (apply_axis_title_to_annotations()) does
        # not take these paper annotations for strip labels.
        list(xref = "paper", yref = "paper", x = start.x, y = start.y, showarrow = FALSE,
             annotationType = "legend", annotationGroup = "size legend", ...)
    }
    new_anns <- list(member(text = title, xanchor = "left", yanchor = "top", font = title_font))
    for (i in seq_along(size.values)) {
        new_anns[[length(new_anns) + 1L]] <- member(
            text = paste0("<span style='font-size:", size.values[i], "px; color:#000000;'>&#9679;</span>"),
            xanchor = "center", yanchor = "middle", xshift = widest / 2, yshift = -centers[i]
        )
        new_anns[[length(new_anns) + 1L]] <- member(
            text = labels[i], xanchor = "left", yanchor = "middle",
            xshift = widest + label_gap_px, yshift = -centers[i], font = label_font
        )
    }

    # Appended to the built layout (see the plotly_build() note above), so later
    # builds do not duplicate them.
    fig$x$layout$annotations <- c(fig$x$layout$annotations %||% list(), new_anns)

    # The right margin has to hold the legend. Its distance from the plot is a
    # fraction of the plot's width, which is not known here, so a plot
    # .SIZE_LEGEND_PLOT_WIDTH pixels wide is assumed.
    width <- max(
        .text_width_px(title, title_font$size %||% 12, title_font$family),
        widest + label_gap_px + max(vapply(labels, .text_width_px, numeric(1),
            size = label_font$size, family = label_font$family
        ))
    )
    .add_room(fig, r = (start.x - 1) * .SIZE_LEGEND_PLOT_WIDTH + width + 4)
}


# The plot width, in pixels, assumed when working out how far beyond the plot
# area a size legend reaches (see add_size_legend()).
.SIZE_LEGEND_PLOT_WIDTH <- 1000


#' Extract marker sizes from a plotly figure
#'
#' Builds the figure (to consolidate any deferred trace attributes) and
#' collects the numeric marker sizes across all traces. Used to derive a
#' custom size legend that matches the plot's actual point sizes.
#'
#' @param fig A plotly figure object.
#'
#' @return A numeric vector of finite marker sizes, possibly empty.
#'
#' @importFrom plotly plotly_build
#'
#' @author Jared Andrews
#' @keywords internal
#' @rdname INTERNAL_extract_marker_sizes
.extract_marker_sizes <- function(fig) {
    built <- tryCatch(.ensure_built(fig), error = function(e) NULL)
    if (is.null(built) || is.null(built$x$data)) {
        return(numeric(0))
    }
    sizes <- numeric(0)
    for (tr in built$x$data) {
        s <- tr$marker$size
        if (!is.null(s) && is.numeric(s)) {
            sizes <- c(sizes, s)
        }
    }
    sizes[is.finite(sizes)]
}


#' Size range for a numeric size mapping
#'
#' The smallest and largest point sizes, in ggplot2 size units, from a module's
#' min/max inputs. An end that is missing, `NA` or not numeric falls back to
#' ggplot2's default range, `c(1, 6)`.
#'
#' @param min,max The smallest and largest sizes.
#' @return A numeric length-2 vector.
#'
#' @author Jared Andrews
#' @keywords internal
#' @noRd
.size_range <- function(min, max) {
    valid <- function(s) is.numeric(s) && length(s) == 1L && is.finite(s)
    c(if (valid(min)) min else 1, if (valid(max)) max else 6)
}


#' Limits for a numeric size mapping
#'
#' The values drawn at the smallest and largest sizes. A blank or `NA` end takes
#' the data's minimum or maximum. Limits that do not increase (say a lower limit
#' above the data's maximum) fall back to the data's range, since ggplot2 would
#' otherwise reverse the scale. A module resolves the limits once and gives the
#' same pair to `.size_scale()` and `add_size_legend()`, so the two agree.
#'
#' @param values The numeric values mapped to size.
#' @param lower,upper The requested limits, or `NULL`/`NA` for the data's own.
#' @return A numeric length-2 vector, or `NULL` when `values` has no finite value.
#'
#' @author Jared Andrews
#' @keywords internal
#' @noRd
.size_limits <- function(values, lower = NULL, upper = NULL) {
    values <- values[is.finite(values)]
    if (length(values) == 0L) {
        return(NULL)
    }
    valid <- function(s) is.numeric(s) && length(s) == 1L && is.finite(s)
    data_range <- range(values)
    lims <- c(if (valid(lower)) lower else data_range[1], if (valid(upper)) upper else data_range[2])
    if (lims[1] < lims[2]) lims else data_range
}


#' Size scale for a numeric size mapping
#'
#' ggplot2's area size scale (what [ggplot2::scale_size()] builds) over the
#' given limits, except that a value beyond a limit is drawn at that end's size
#' rather than dropped. Adding it to a plot replaces any size scale already
#' there.
#'
#' @param range The smallest and largest sizes, in ggplot2 size units.
#' @param limits The values drawn at those sizes, or `NULL` for the data's range.
#' @return A ggplot2 continuous scale for the `size` aesthetic.
#'
#' @author Jared Andrews
#' @keywords internal
#' @noRd
.size_scale <- function(range, limits = NULL) {
    ggplot2::continuous_scale(
        "size",
        palette = scales::area_pal(range),
        limits = limits,
        oob = scales::squish
    )
}


#' Position of values on an area size scale
#'
#' The square root of each value's position between the limits, values beyond
#' them taken as the nearest one. A point's diameter on ggplot2's area scale is
#' linear in this.
#'
#' @param values Numeric values.
#' @param limits The scale's limits.
#' @return A numeric vector in `[0, 1]`.
#'
#' @author Jared Andrews
#' @keywords internal
#' @noRd
.size_scale_position <- function(values, limits) {
    sqrt(scales::rescale(pmin(pmax(values, limits[1]), limits[2]), from = limits))
}


#' Diameter of the marker drawn for a value on an area size scale
#'
#' The size `.size_scale()` (or `ggplot2::scale_size()`) gives each value, in
#' the pixels `plotly::ggplotly()` draws it at: a size is in mm, at 96 px to the
#' inch.
#'
#' @param values Numeric values.
#' @param range The scale's smallest and largest sizes, in ggplot2 size units.
#' @param limits The scale's limits.
#' @return Marker diameters in px.
#'
#' @author Jared Andrews
#' @keywords internal
#' @noRd
.size_scale_px <- function(values, range, limits) {
    (range[1] + (range[2] - range[1]) * .size_scale_position(values, limits)) * 96 / 25.4
}
