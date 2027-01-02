#' Apply axis styling to all subplot axes in a plotly figure
#'
#' When using plotly subplots (e.g., via split.by in dittoViz), axis styling
#' must be applied to all subplot axes (xaxis, xaxis2, xaxis3, etc.) individually.
#' This helper function detects how many subplots exist and applies the provided
#' axis styling to all of them.
#'
#' @param fig A plotly figure object.
#' @param xaxis_style A named list of axis styling parameters for x-axes.
#' @param yaxis_style A named list of axis styling parameters for y-axes.
#'
#' @return The modified plotly figure with axis styling applied to all subplots.
#'
#' @details
#' The styling is queued with [plotly::layout()], which merges it into each
#' axis when the figure is built, so the axes' other properties (range, domain,
#' title text, ...) are kept. Only the styling is queued, never a copy of the
#' axis as it stands, so a property written to the figure's layout after this
#' call (such as a range raised by [apply_stat_annotations()]) is not reverted
#' at build time.
#'
#' When the styling holds a title font, axis titles given as plain strings become
#' `list(text = )`, so the merge adds the font to them instead of replacing them.
#' plotly names an axis after its variable only when it builds the figure, so
#' build a figure relying on that before styling it.
#'
#' Axes recorded as belonging to overlay panels drawn beside the plot, such as
#' the marginal distributions [add_marginal_plots()] adds, are left alone.
#'
#' @importFrom utils modifyList
#'
#' @author Jared Andrews
#' @export
#' @examples
#' fig <- plotly::plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
#' xaxis_style <- list(showline = TRUE, linecolor = "black", linewidth = 1)
#' yaxis_style <- list(showline = TRUE, linecolor = "black", linewidth = 1)
#' apply_subplot_axis_styling(fig, xaxis_style, yaxis_style)
apply_subplot_axis_styling <- function(fig, xaxis_style, yaxis_style) {
    # Extract the layout to determine how many subplots exist
    if (is.null(fig) || is.null(fig$x) || is.null(fig$x$layout)) {
        return(fig)
    }
    if (is.list(xaxis_style$title) || is.list(yaxis_style$title)) {
        fig <- .titles_as_lists(fig)
    }

    layout_names <- names(fig$x$layout)

    # Handle empty layout
    if (is.null(layout_names) || length(layout_names) == 0) {
        return(fig)
    }

    # Find all xaxis and yaxis entries (xaxis, xaxis2, xaxis3, etc.)
    xaxis_names <- grep("^xaxis[0-9]*$", layout_names, value = TRUE)
    yaxis_names <- grep("^yaxis[0-9]*$", layout_names, value = TRUE)

    # If no subplot x-axes detected, apply to main xaxis
    if (length(xaxis_names) == 0) {
        xaxis_names <- "xaxis"
    }

    # If no subplot y-axes detected, apply to main yaxis
    if (length(yaxis_names) == 0) {
        yaxis_names <- "yaxis"
    }

    # Axes of overlay panels drawn beside the plot (marginal distributions) keep
    # the styling they were drawn with.
    overlay <- fig$x$.vizmodules_overlay_axes
    xaxis_names <- setdiff(xaxis_names, overlay)
    yaxis_names <- setdiff(yaxis_names, overlay)

    # Build a list of layout updates. Only the styling is queued: plotly_build()
    # merges queued updates recursively into the existing axis, so its other
    # properties survive anyway. Queuing a copy of the whole axis instead would
    # freeze it as it stands now, and at build time that copy would overwrite
    # anything written to the layout since (e.g. the range raised to fit
    # significance brackets).
    layout_updates <- list()

    # A NULL in the style (an input that has not reported) means "leave this
    # alone"; queued as is, the recursive merge would delete the property instead.
    drop_nulls <- function(x) {
        if (!is.list(x)) {
            return(x)
        }
        x <- lapply(x, drop_nulls)
        x[!vapply(x, is.null, logical(1))]
    }
    xaxis_style <- drop_nulls(xaxis_style)
    yaxis_style <- drop_nulls(yaxis_style)

    # Apply x-axis styling to all x-axes
    for (xaxis_name in xaxis_names) {
        layout_updates[[xaxis_name]] <- xaxis_style
    }

    # Apply y-axis styling to all y-axes. Matched subplot axes (yaxis2 with
    # matches = "y", ...) get the full style too, border properties included, so
    # plotly draws their axis lines rather than hiding them.
    for (yaxis_name in yaxis_names) {
        layout_updates[[yaxis_name]] <- yaxis_style
    }

    # Apply all updates at once using do.call
    fig <- do.call(plotly::layout, c(list(p = fig), layout_updates))

    fig
}

#' Rewrite a figure's plain string titles as title lists
#'
#' plotly merges queued [plotly::layout()] updates with `modifyList()`, under
#' which a title font (`title = list(font = )`) replaces a title held as a string
#' outright. Held as `list(text = )`, the title keeps its text. This rewrites the
#' main and axis titles, both those in the layout and those still queued. Blank
#' titles are left for the font to replace: plotly keeps margin room for a title
#' whose text is `""`, and none for one without text.
#'
#' @param fig A plotly figure.
#' @return The figure.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_titles_as_lists
#' @keywords internal
.titles_as_lists <- function(fig) {
    is_text <- function(title) is.character(title) && any(nzchar(title))
    convert <- function(layout) {
        if (is_text(layout$title)) {
            layout$title <- list(text = layout$title)
        }
        for (a in grep("^[xy]axis[0-9]*$", names(layout), value = TRUE)) {
            if (is.list(layout[[a]]) && is_text(layout[[a]]$title)) {
                layout[[a]]$title <- list(text = layout[[a]]$title)
            }
        }
        layout
    }
    fig$x$layout <- convert(fig$x$layout)
    if (length(fig$x$layoutAttrs)) {
        fig$x$layoutAttrs <- lapply(fig$x$layoutAttrs, convert)
    }
    fig
}


#' Convert native cartesian axis titles to draggable annotations
#'
#' Plotly's native axis titles can have their text edited interactively but
#' cannot be dragged to a new position. Faceted figures already render their
#' shared x/y axis titles as paper-anchored annotations (via
#' `build_facet_annotations()` or [plotly::ggplotly()]), which the plot
#' configuration makes both editable and draggable. This helper brings the same
#' behaviour to single-panel (non-faceted) figures by replacing the native x/y
#' axis titles with equivalent paper-anchored annotations.
#'
#' The figure is first built with `plotly::plotly_build()` so that titles
#' assigned via `layout()` (which are otherwise held in
#' `layoutAttrs` until build time) are consolidated into the layout. Any
#' pre-existing annotations (for example statistical brackets or facet labels)
#' are preserved, and the font already applied to each native axis title is
#' carried over to the corresponding annotation.
#'
#' Multi-panel figures (faceting or `split.by`, detected by the presence
#' of secondary axes such as `xaxis2`/`yaxis2`) keep their shared title
#' annotations.
#'
#' Then every axis title annotation, single-panel or shared, is placed a fixed
#' number of pixels beyond the tick labels: the y title just left of the
#' leftmost column's tick labels and the x title just below the bottom row's.
#' The distance is worked out from the tick labels as styled (their text, font
#' size and family, angle, and the tick length), and held as the annotation's
#' `xshift`/`yshift` from the panel edge, so it stays the same however large the
#' plot is drawn. A main title placed above the plot area (see
#' [apply_title_layout()]) is lifted clear of any facet strip titles. The room
#' each side of the figure then needs is recorded for [apply_render_margins()],
#' which widens a margin too narrow to show its title.
#'
#' @param fig A plotly figure object.
#'
#' @return The built plotly figure with single-panel axis titles converted to
#'   paper-anchored, draggable annotations, and every axis title placed beside
#'   its tick labels.
#'
#' @author Jared Andrews
#' @export
#' @examples
#' fig <- plotly::plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
#' fig <- plotly::layout(fig, xaxis = list(title = "Weight"), yaxis = list(title = "MPG"))
#' axis_titles_as_annotations(fig)
axis_titles_as_annotations <- function(fig) {
    if (is.null(fig)) {
        return(fig)
    }

    # Build so that titles set via layout() (held in layoutAttrs) are
    # consolidated into fig$x$layout. Skipped when nothing is queued.
    fig <- .ensure_built(fig)

    if (is.null(fig$x) || is.null(fig$x$layout)) {
        return(fig)
    }

    # Overlay panels drawn beside the plot (marginal distributions) are not facets.
    layout_names <- setdiff(names(fig$x$layout), fig$x$.vizmodules_overlay_axes)

    # Multi-panel (faceted / split) figures already render their shared axis
    # titles as draggable annotations; they only need placing.
    has_secondary_axes <- any(grepl("^xaxis[2-9][0-9]*$", layout_names)) ||
        any(grepl("^yaxis[2-9][0-9]*$", layout_names))
    if (has_secondary_axes) {
        return(.place_titles(fig))
    }

    extract <- function(title) {
        if (is.null(title)) {
            return(list(text = NULL, font = NULL))
        }
        if (is.character(title)) {
            return(list(text = title, font = NULL))
        }
        if (is.list(title)) {
            return(list(text = title$text, font = title$font))
        }
        list(text = NULL, font = NULL)
    }

    x_axis <- extract(fig$x$layout$xaxis$title)
    y_axis <- extract(fig$x$layout$yaxis$title)

    has_x <- !is.null(x_axis$text) && nzchar(x_axis$text)
    has_y <- !is.null(y_axis$text) && nzchar(y_axis$text)
    if (!has_x && !has_y) {
        return(.place_titles(fig))
    }

    # Clear native titles so they do not render alongside the annotations.
    if (!is.null(fig$x$layout$xaxis)) {
        fig$x$layout$xaxis$title <- list(text = "")
    }

    if (!is.null(fig$x$layout$yaxis)) {
        fig$x$layout$yaxis$title <- list(text = "")
    }

    new_anns <- list()

    # Placed beside the tick labels by .place_titles() below.
    if (has_x) {
        new_anns[[length(new_anns) + 1L]] <- list(
            x = 0.5, y = 0, xref = "paper", yref = "paper",
            text = x_axis$text, showarrow = FALSE, xanchor = "center",
            yanchor = "top", annotationType = "axis", font = x_axis$font
        )
    }

    if (has_y) {
        new_anns[[length(new_anns) + 1L]] <- list(
            x = 0, y = 0.5, xref = "paper", yref = "paper",
            text = y_axis$text, showarrow = FALSE, xanchor = "right",
            yanchor = "middle", textangle = -90, annotationType = "axis",
            font = y_axis$font
        )
    }

    existing <- fig$x$layout$annotations

    if (is.null(existing)) {
        existing <- list()
    }

    fig$x$layout$annotations <- c(existing, new_anns)

    .place_titles(fig)
}


# Advance widths of Helvetica, whose metrics Arial shares, in em, for printable ASCII.
.helvetica_widths <- stats::setNames(c(
    0.278, 0.278, 0.355, 0.556, 0.556, 0.889, 0.667, 0.191, 0.333, 0.333, 0.389, 0.584, 0.278, 0.333,
    0.278, 0.278, rep(0.556, 10), 0.278, 0.278, 0.584, 0.584, 0.584, 0.556, 1.015,
    0.667, 0.667, 0.722, 0.722, 0.667, 0.611, 0.778, 0.722, 0.278, 0.5, 0.667, 0.556, 0.833, 0.722,
    0.778, 0.667, 0.778, 0.722, 0.667, 0.611, 0.722, 0.667, 0.944, 0.667, 0.667, 0.611,
    0.278, 0.278, 0.278, 0.469, 0.556, 0.333,
    0.556, 0.556, 0.5, 0.556, 0.556, 0.278, 0.556, 0.556, 0.222, 0.222, 0.5, 0.222, 0.833, 0.556,
    0.556, 0.556, 0.556, 0.333, 0.5, 0.278, 0.556, 0.5, 0.722, 0.5, 0.5, 0.5,
    0.334, 0.26, 0.334, 0.584
), intToUtf8(32:126, multiple = TRUE))


# How much wider than Arial a font family's text runs, for the families the font
# inputs offer. Web fonts a browser may not have fall back to something else, so
# unknown families get a slightly generous factor.
.font_width_factor <- function(family) {
    family <- tolower(trimws(as.character(family %||% "")[1]))
    if (is.na(family) || !nzchar(family)) {
        return(1)
    }
    switch(family,
        "arial" = , "helvetica" = , "sans-serif" = , "droid sans" = , "overpass" = 1,
        "times new roman" = , "times" = , "serif" = , "droid serif" = , "old standard tt" = 0.95,
        "verdana" = 1.2,
        1.1
    )
}


# The estimated width in pixels of the widest line of `text`, drawn at `size` px in
# `family`. HTML tags are dropped, superscripts (scientific-notation exponents)
# count at 0.7 size, and lines break at <br> or a newline. Monospaced families take
# 0.6 em per character.
.text_width_px <- function(text, size = 12, family = NULL) {
    text <- as.character(unlist(text))
    if (!length(text)) {
        return(0)
    }
    mono <- tolower(as.character(family %||% "")[1]) %in% c("courier new", "courier", "monospace", "droid sans mono")
    em <- function(s) {
        s <- gsub("<[^>]+>", "", s)
        s <- gsub("&[#a-zA-Z0-9]+;", "x", s)
        chars <- strsplit(s, "", fixed = TRUE)[[1]]
        if (!length(chars)) {
            return(0)
        }
        if (mono) {
            return(0.6 * length(chars))
        }
        w <- unname(.helvetica_widths[chars])
        w[is.na(w)] <- 0.6
        sum(w)
    }
    lines <- unlist(strsplit(text, "<br\\s*/?>|\n", perl = TRUE))
    widths <- vapply(lines, function(line) {
        sup <- regmatches(line, gregexpr("<sup>.*?</sup>", line, perl = TRUE))[[1]]
        em(gsub("<sup>.*?</sup>", "", line, perl = TRUE)) + 0.7 * sum(vapply(sup, em, numeric(1)))
    }, numeric(1))
    max(c(0, widths)) * size * (if (mono) 1 else .font_width_factor(family))
}


# Numbers as plotly labels its own ticks by default: SI suffixes from ten thousand
# up (50k, 1.5M), or powers of ten under `exponentformat = "power"`.
.plotly_number_labels <- function(values, exponentformat = NULL) {
    values <- values[is.finite(values)]
    if (!length(values)) {
        return(character(0))
    }
    if (identical(exponentformat, "power")) {
        return(.power_labels(values))
    }
    big <- max(abs(values))
    if (big >= 1e4) {
        power <- min(3L, as.integer(floor(log10(big) / 3)))
        suffix <- c("k", "M", "B")[power]
        return(paste0(format(values / 10^(3 * power), trim = TRUE, drop0trailing = TRUE), suffix))
    }
    format(values, trim = TRUE, drop0trailing = TRUE, scientific = FALSE)
}


# The tick labels an axis shows, or a stand-in of the same width: its fixed tick
# text, else its categories, else round numbers across its range as plotly would
# write them, else a month for a date axis.
.axis_tick_labels <- function(fig, name) {
    ax <- fig$x$layout[[name]]
    if (length(ax$ticktext)) {
        return(as.character(unlist(ax$ticktext)))
    }
    type <- ax$type %||% ""
    if (identical(type, "date")) {
        return("May 2020")
    }
    shown <- .axis_categories(fig, name)
    # Missing values, which are NA or "NaN" here, are not categories.
    shown <- shown[!is.na(shown)]
    numbers <- suppressWarnings(as.numeric(shown))
    if (type %in% c("category", "multicategory") || any(is.na(numbers) & !is.nan(numbers))) {
        return(shown)
    }
    log_axis <- identical(type, "log")
    rng <- suppressWarnings(as.numeric(unlist(ax$range)))
    if (length(rng) != 2 || !all(is.finite(rng))) {
        rng <- .axis_data_extents(fig, name)[[name]]
        if (is.null(rng)) {
            rng <- suppressWarnings(as.numeric(shown))
        }
        if (log_axis) {
            rng <- log10(rng[is.finite(rng) & rng > 0])
        }
        rng <- rng[is.finite(rng)]
        if (!length(rng)) {
            return(character(0))
        }
        rng <- range(rng)
    }
    # Plotly labels only the ticks within the axis, which autorange pads by about 5%.
    pad <- 0.05 * diff(range(rng))
    ticks <- pretty(rng, n = 6)
    ticks <- ticks[ticks >= min(rng) - pad - 1e-9 & ticks <= max(rng) + pad + 1e-9]
    if (log_axis) {
        ticks <- 10^ticks
    }
    .plotly_number_labels(ticks, ax$exponentformat)
}


# How far an axis' tick labels reach from the edge of its panel, in pixels: the
# tick length when the ticks are outside, plotly's 3 px gap, and the depth of the
# widest label turned to the tick angle.
.tick_label_extent <- function(fig, name) {
    ax <- fig$x$layout[[name]]
    ticklen <- suppressWarnings(as.numeric(ax$ticklen %||% 5)[1])
    ticks <- if (identical(ax$ticks, "outside") && is.finite(ticklen)) ticklen else 0
    if (isFALSE(ax$showticklabels) || isFALSE(ax$visible)) {
        return(ticks)
    }
    labels <- .axis_tick_labels(fig, name)
    if (!length(labels)) {
        return(ticks)
    }
    size <- suppressWarnings(as.numeric(ax$tickfont$size %||% 12)[1])
    if (!is.finite(size)) {
        size <- 12
    }
    w <- max(vapply(labels, .text_width_px, numeric(1), size = size, family = ax$tickfont$family))
    lines <- max(lengths(strsplit(labels, "<br\\s*/?>|\n", perl = TRUE)), 1L)
    h <- 1.25 * size * lines
    angle <- suppressWarnings(as.numeric(ax$tickangle)[1])
    theta <- if (length(angle) && is.finite(angle)) abs(angle) * pi / 180 else 0
    depth <- if (startsWith(name, "y")) {
        w * abs(cos(theta)) + h * abs(sin(theta))
    } else {
        w * abs(sin(theta)) + h * abs(cos(theta))
    }
    ticks + 3 + depth
}


# Height in pixels of a block of text: its lines at 1.3 times the font size.
.text_height_px <- function(text, size) {
    size <- suppressWarnings(as.numeric(size %||% 14)[1])
    if (!is.finite(size)) {
        size <- 14
    }
    lines <- max(lengths(strsplit(as.character(unlist(text)), "<br\\s*/?>|\n", perl = TRUE)), 1L)
    1.3 * size * lines
}


#' Record the room a figure needs beyond its plot area
#'
#' Elements drawn outside the plot area (axis titles, a main title, a size
#' legend, or the labels of a pie, radar, or parallel coordinates plot) record the
#' pixels they need on each side in `fig$x$.vizmodules_room`, and
#' [apply_render_margins()] widens any margin input that leaves less. Each side
#' keeps the largest room asked of it.
#'
#' @param fig A plotly figure.
#' @param ... Named pixel amounts, any of `l`, `r`, `t`, and `b`.
#'
#' @return The figure, with the room recorded.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_add_room
#' @keywords internal
.add_room <- function(fig, ...) {
    room <- fig$x$.vizmodules_room %||% list()
    asked <- list(...)
    for (s in intersect(names(asked), c("l", "r", "t", "b"))) {
        value <- suppressWarnings(as.numeric(asked[[s]])[1])
        if (length(value) && is.finite(value)) {
            room[[s]] <- max(room[[s]], value)
        }
    }
    fig$x$.vizmodules_room <- room
    fig
}


#' A main title placed just above the plot area
#'
#' The title is anchored to the top of the plot area and raised `title.gap`
#' pixels above it, plus the height of anything drawn there (`above`), so its
#' distance from the plot does not change with the figure's size. The room it
#' then needs above the plot area is returned with it.
#'
#' That room holds a line of title even when the title is empty: a module plot
#' draws plotly's "Click to enter Plot title" placeholder there, which has to be
#' inside the figure to be clicked, and with labels above the plot it would not
#' be. A longer title typed in is fitted by [finalize_manual_edits()], which
#' widens the top margin when it needs more.
#'
#' @param title A plotly `layout.title` list, holding at least `text` and `font`.
#' @param above Pixels already taken above the plot area, by labels drawn there.
#' @param title.gap Pixels between those labels (or the plot) and the title.
#'
#' @return A list: `title`, the title list to give [plotly::layout()], and `room`,
#'   the pixels the top margin needs.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_title_above_plot
#' @keywords internal
.title_above_plot <- function(title, above = 0, title.gap = 10) {
    title$yref <- "paper"
    title$y <- 1
    title$yanchor <- "bottom"
    title$pad <- list(b = title.gap + above)
    has_title <- is.character(title$text) && length(title$text) == 1 && !is.na(title$text) && nzchar(title$text)
    list(
        title = title,
        room = above + 4 + title.gap + .text_height_px(if (has_title) title$text else "x", title$font$size)
    )
}


#' Place a figure's axis titles and main title beside what they label
#'
#' Sets every axis title annotation (`annotationType = "axis"`) a fixed `gap` in
#' pixels beyond the tick labels: the y title right-aligned at the left edge of
#' the leftmost column of panels, the x title top-aligned at the bottom edge of
#' the bottom row, each pushed out by an `xshift`/`yshift` the depth of the
#' tick labels there (see `.tick_label_extent()`). They are centred on the panels,
#' leaving out overlay panels (see [mark_overlay_axes()]). A main title anchored
#' to the top of the plot area (`yref = "paper"`, `yanchor = "bottom"`) is raised
#' above the top row's facet strip titles. The titles of a facet grid's row strips
#' stay where they are, and the room they need on the right is recorded. Placing a figure twice gives the same
#' result as placing it once.
#'
#' The room each side of the figure needs to show these (`l`, `b`, `t`, in
#' pixels) is recorded in `fig$x$.vizmodules_room` for [apply_render_margins()]
#' (see `.add_room()`).
#'
#' @param fig A plotly figure.
#' @param gap Pixels between the tick labels and an axis title.
#' @param title.gap Pixels between the top of the plot area (or its strips) and
#'   the main title.
#'
#' @return The built figure.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_place_titles
#' @keywords internal
.place_titles <- function(fig, gap = 6, title.gap = 10) {
    if (is.null(fig)) {
        return(fig)
    }
    fig <- .ensure_built(fig)
    layout <- fig$x$layout
    if (is.null(layout)) {
        return(fig)
    }

    axes <- .styled_axis_names(fig)
    domain <- function(a) {
        d <- suppressWarnings(as.numeric(unlist(layout[[a]]$domain)))
        if (length(d) == 2 && all(is.finite(d))) d else c(0, 1)
    }
    # The edge of the panel an axis sits on: the start of its counter axis' domain.
    edge <- function(a) {
        letter <- substr(a, 1, 1)
        other <- if (letter == "x") "y" else "x"
        anchor <- layout[[a]]$anchor
        counter <- if (is.character(anchor) && grepl(paste0("^", other, "[0-9]*$"), anchor)) {
            .axis_layout_name(anchor)
        } else {
            sub(paste0("^", letter), other, a)
        }
        domain(counter)[1]
    }
    on_side <- function(a, away) {
        is.null(layout[[a]]$overlaying) && !identical(layout[[a]]$side, away)
    }
    xs <- grep("^xaxis", axes, value = TRUE)
    ys <- grep("^yaxis", axes, value = TRUE)
    centre <- function(names) {
        if (!length(names)) {
            return(0.5)
        }
        mean(range(unlist(lapply(names, domain))))
    }
    # The tick labels by the title: those of the outermost panels on that side.
    reach <- function(names) {
        if (!length(names)) {
            return(list(edge = 0, extent = 0))
        }
        edges <- vapply(names, edge, numeric(1))
        outer <- names[edges <= min(edges) + 1e-6]
        list(edge = min(edges), extent = max(vapply(outer, function(a) .tick_label_extent(fig, a), numeric(1))))
    }
    left <- reach(Filter(function(a) on_side(a, "right"), ys))
    bottom <- reach(Filter(function(a) on_side(a, "top"), xs))

    room <- list()
    anns <- layout$annotations
    for (i in seq_along(anns)) {
        a <- anns[[i]]
        if (!identical(a$annotationType, "axis")) {
            next
        }
        shift <- if (identical(.annotation_edit_key(a), "axis:y")) "x" else "y"
        a$xref <- "paper"
        a$yref <- "paper"
        a$showarrow <- FALSE
        if (shift == "x") {
            a$x <- left$edge
            a$xanchor <- "right"
            a$xshift <- -(left$extent + gap)
            a$y <- centre(ys)
            a$yanchor <- "middle"
            a$yshift <- NULL
            room$l <- max(room$l, left$extent + gap + .text_height_px(a$text, a$font$size) + 4)
        } else {
            a$y <- bottom$edge
            a$yanchor <- "top"
            a$yshift <- -(bottom$extent + gap)
            a$x <- centre(xs)
            a$xanchor <- "center"
            a$xshift <- NULL
            room$b <- max(room$b, bottom$extent + gap + .text_height_px(a$text, a$font$size) + 4)
        }
        anns[[i]] <- a
    }
    fig$x$layout$annotations <- anns

    # Facet strip titles along the top of the plot: paper-anchored, bottom-aligned
    # annotations at or above its top edge.
    top <- max(c(1, unlist(lapply(ys, function(a) domain(a)[2]))))
    strips <- Filter(function(a) {
        is.null(a$annotationType) && identical(a$xref, "paper") && identical(a$yref, "paper") &&
            identical(a$yanchor, "bottom") && is.numeric(a$y) && length(a$y) == 1 && a$y >= top - 1e-6
    }, anns)
    strip_top <- if (length(strips)) max(vapply(strips, function(a) a$y, numeric(1))) else top
    strip_height <- if (length(strips)) {
        max(vapply(strips, function(a) {
            .text_height_px(a$text, a$font$size) + max(0, as.numeric(a$yshift %||% 0))
        }, numeric(1)))
    } else {
        0
    }

    title <- layout$title
    if (is.list(title) && identical(title$yref, "paper") && identical(title$yanchor, "bottom")) {
        title$y <- strip_top
        title$pad <- utils::modifyList(as.list(title$pad), list(b = title.gap + strip_height))
        fig$x$layout$title <- title
        has_title <- is.character(title$text) && length(title$text) == 1 && nzchar(title$text)
        room$t <- strip_height + 4 + if (has_title) title.gap + .text_height_px(title$text, title$font$size) else 0
    } else if (strip_height > 0) {
        room$t <- strip_height + 4
    }

    # Row strip titles run down the right of the plot, one line of text deep.
    row_strips <- Filter(.is_row_strip, anns)
    if (length(row_strips)) {
        fig <- .add_room(fig, r = 4 + max(vapply(row_strips, function(a) {
            .text_height_px(a$text, a$font$size)
        }, numeric(1))))
    }

    # These sides are this function's to set, so a second placement replaces them;
    # the room other elements recorded (a size legend's, on the right) is kept.
    kept <- fig$x$.vizmodules_room %||% list()
    kept[c("l", "b", "t")] <- NULL
    fig$x$.vizmodules_room <- c(kept, room)
    fig
}


#' Build a plotly axis title spec carrying its font
#'
#' Plot functions that set an axis title as a bare string leave it without a font, so
#' [axis_titles_as_annotations()] has nothing to carry over to the draggable annotation. This
#' returns the `list(text, font)` form instead, omitting `text` when it is `NULL` so no
#' empty title is serialised.
#'
#' @param text Character scalar or `NULL`. The axis title text.
#' @param font Named list of plotly font properties (`size`, `color`, `family`).
#'
#' @return A named list suitable for a plotly axis `title`.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_axis_title_spec
#' @keywords internal
.axis_title_spec <- function(text, font) {
    if (is.null(text)) {
        return(list(font = font))
    }
    list(text = text, font = font)
}


#' Build an adjustment-aware axis label
#'
#' Wraps a base column name with the names of any data adjustments that are
#' applied to it before plotting, so that an axis title accurately describes the
#' values displayed. The wrapping order mirrors how the modules apply the
#' adjustments (the `adj.fxn` first, then the recognized `adjustment` rescales
#' the result), producing labels such as `"z-score(log2(units))"`.
#'
#' Empty strings, `NA`, and `NULL` adjustments are ignored, so when no
#' adjustment is requested the base label is returned unchanged.
#'
#' @param base Character scalar. The base axis label (typically the column name).
#' @param adjustment Character scalar. A recognized data adjustment such as
#'   `"z-score"` or `"relative.to.max"`. Optional.
#' @param adj.fxn Character scalar. The name of a transformation function such as
#'   `"log2"` or `"sqrt"`. Optional.
#'
#' @return A character scalar containing the (possibly wrapped) axis label.
#'
#' @author Jared Andrews
#' @export
#' @examples
#' adjusted_axis_label("units")
#' adjusted_axis_label("units", adjustment = "z-score")
#' adjusted_axis_label("units", adjustment = "z-score", adj.fxn = "log2")
adjusted_axis_label <- function(base, adjustment = NULL, adj.fxn = NULL) {
    if (is.null(base) || length(base) == 0 || is.na(base[1]) || !nzchar(base[1])) {
        return(base)
    }

    label <- base[1]

    is_set <- function(x) {
        !is.null(x) && length(x) > 0 && !is.na(x[1]) && nzchar(as.character(x[1]))
    }

    if (is_set(adj.fxn)) {
        label <- paste0(adj.fxn[1], "(", label, ")")
    }
    if (is_set(adjustment)) {
        label <- paste0(adjustment[1], "(", label, ")")
    }

    label
}


#' Create Plotly axis style list
#'
#' Constructs a style list for a Plotly axis using values from a Shiny
#' `input` object, including title font, axis lines, tick
#' appearance, and gridline settings.
#'
#' @param input Shiny input object. Expected to contain axis-related fields
#'   such as `title.font.family`, `text.colour`, `axis.showline`,
#'   `axis.mirror`, `axis.linecolor`, `axis.linewidth`,
#'   `axis.tickfont.size.x`, `axis.tickfont.size.y`,
#'   `axis.tickfont.color.x`, `axis.tickfont.color.y`,
#'   `axis.tickfont.family`, `axis.tickangle.x`,
#'   `axis.tickangle.y`, `axis.ticks`, `axis.tickcolor`,
#'   `axis.ticklen`, `axis.tickwidth`, `show.grid.x`,
#'   `show.grid.y`, and `grid.color`. A missing per-axis tick label size
#'   or color falls back on `axis.tickfont.size` or `axis.tickfont.color`.
#' @param axis_side Character. Which axis to style, either `"x"` or
#'   `"y"`. Determines which axis's tick label size, color, and angle
#'   are used, and which gridline inputs are applied.
#' @param isolate_fn Function. A function used to isolate Shiny inputs,
#'   typically `shiny::isolate`. Defaults to `isolate`.
#' @param ggplot.axis.styling Logical. Whether ggplot axis styling is applied.
#'   Defaults to `TRUE`.
#' @return A named list containing Plotly-compatible axis styling
#'   components, including title font, line properties, tick label
#'   formatting, and gridline visibility.
#'
#' @details The function collects axis- and font-related settings from
#'   the provided `input` object and assembles them into a list
#'   suitable for use as an axis specification in Plotly layouts. The
#'   tick angle and gridline visibility are chosen based on the value
#'   of `axis_side`. If gridline inputs are not present in the
#'   input object, defaults to showing gridlines. Any other input that is
#'   missing is `NULL` in the list, which [apply_subplot_axis_styling()] takes
#'   as "leave this as it is".
#'
#' @author Jacob Martin
#' @export
#' @examples
#' # Build a fake input list and use identity as the isolate function
#' input <- list(
#'     axis.title.font.size = 14, axis.title.font.family = "Arial",
#'     axis.title.font.color = "black", axis.tickfont.size.x = 10, axis.tickfont.size.y = 12,
#'     axis.tickfont.color.x = "black", axis.tickfont.color.y = "grey30",
#'     axis.tickfont.family = "Arial",
#'     axis.tickangle.x = 0, axis.tickangle.y = 0, axis.ticks = "outside",
#'     axis.tickcolor = "black", axis.ticklen = 5, axis.tickwidth = 1,
#'     show.grid.x = TRUE, show.grid.y = TRUE, grid.color = "grey90"
#' )
#' create_axis_styles(input, axis_side = "x", isolate_fn = identity)
create_axis_styles <- function(input, axis_side = c("x", "y"), isolate_fn = isolate, ggplot.axis.styling = TRUE) {
    axis_side <- match.arg(axis_side)

    # Determine gridline visibility based on axis side
    # Each axis has its own tick label size and color; a caller passing the
    # shared keys styles both axes alike.
    if (axis_side == "x") {
        show_grid <- isolate_fn(input$show.grid.x)
        tick_angle <- isolate_fn(input$axis.tickangle.x)
        tick_size <- isolate_fn(input$axis.tickfont.size.x)
        tick_color <- isolate_fn(input$axis.tickfont.color.x)
    } else {
        show_grid <- isolate_fn(input$show.grid.y)
        tick_angle <- isolate_fn(input$axis.tickangle.y)
        tick_size <- isolate_fn(input$axis.tickfont.size.y)
        tick_color <- isolate_fn(input$axis.tickfont.color.y)
    }
    style <- list(
        title = list(
            font = list(
                size   = isolate_fn(input$axis.title.font.size),
                family = isolate_fn(input$axis.title.font.family),
                color  = isolate_fn(input$axis.title.font.color)
            )
        ),
        tickfont = list(
            size   = tick_size %||% isolate_fn(input$axis.tickfont.size),
            color  = tick_color %||% isolate_fn(input$axis.tickfont.color),
            family = isolate_fn(input$axis.tickfont.family)
        ),
        tickangle = tick_angle,
        ticks = isolate_fn(input$axis.ticks),
        tickcolor = isolate_fn(input$axis.tickcolor),
        ticklen = isolate_fn(input$axis.ticklen),
        tickwidth = isolate_fn(input$axis.tickwidth),
        # Shown unless switched off, for a module without the gridline inputs.
        showgrid = show_grid %||% TRUE,
        gridcolor = isolate_fn(input$grid.color)
    )
    if (!ggplot.axis.styling) {
        style$showline <- isolate_fn(input$axis.showline)
        style$mirror <- isolate_fn(input$axis.mirror)
        style$linecolor <- isolate_fn(input$axis.linecolor)
        style$linewidth <- isolate_fn(input$axis.linewidth)
    }

    return(style)
}


#' Create ggplot axis styling theme arguments
#'
#' Creates ggplot2 theme arguments for axis borders and lines based on user inputs.
#' This function handles axis styling through ggplot2 themes rather than plotly overlays,
#' which provides better control especially when faceting is used.
#'
#' When faceting is enabled, panel borders are always shown for the full plot.
#' When faceting is disabled:
#' - If both axis.showline and axis.mirror are TRUE: Full panel border
#' - If only axis.showline is TRUE: Axis lines on x and y axes only
#' - Otherwise: No borders
#'
#' An input that is missing counts as `FALSE`.
#'
#' @param input Shiny input object containing axis styling parameters.
#' @param isolate_fn Function to use for isolating reactive values (default: isolate).
#'
#' @return A named list of ggplot2 theme arguments to be passed to theme_args parameter.
#'
#' @importFrom ggplot2 element_rect element_line element_blank
#'
#' @author Jacob Martin
#' @export
#' @examples
#' input <- list(
#'     axis.showline = TRUE, axis.mirror = TRUE,
#'     axis.linecolor = "black", axis.linewidth = 1
#' )
#' create_ggplot_axis_style(input, isolate_fn = identity)
create_ggplot_axis_style <- function(input, isolate_fn = isolate) {
    # A blank width is a logical NA, which ggplot2's theme elements refuse.
    linewidth <- na_to_null(isolate_fn(input$axis.linewidth)) %||% 0.5
    show_line <- isTRUE(isolate_fn(input$axis.showline))
    mirror <- isTRUE(isolate_fn(input$axis.mirror))
    if (show_line && mirror) {
        # Return full axis border when both show line and mirror are on
        theme_args <- list(
            panel.border = ggplot2::element_rect(
                colour = isolate_fn(input$axis.linecolor),
                fill = NA,
                linewidth = linewidth
            ),
            axis.line = element_blank(),
            axis.ticks = element_blank()
        )
    } else if (show_line) {
        # Set it so the axis line is only shown on x and y axis
        theme_args <- list(
            axis.line = ggplot2::element_line(
                colour = isolate_fn(input$axis.linecolor),
                linewidth = linewidth
            ),
            panel.border = element_blank(),
            axis.ticks = element_blank()
        )
    } else {
        # No borders when axis.showline is FALSE
        theme_args <- list(
            panel.border = element_blank(),
            axis.line = element_blank(),
            axis.ticks = element_blank()
        )
    }
    return(theme_args)
}

#' Apply axis title font styling to shared facet axis annotations
#'
#' When ggplotly converts a faceted ggplot, shared axis titles become
#' annotations rather than axis title properties. This function finds
#' those shared title annotations and applies the user's axis title
#' font settings to them, and the facet title font settings to the facet
#' strip titles (both the column strips and the row strips of a grid).
#'
#' @param fig A plotly figure object.
#' @param input Shiny input object containing axis title font fields.
#' @param isolate_fn Function to isolate reactive values. Defaults to
#'   `shiny::isolate`.
#'
#' @return The modified plotly figure with updated annotation fonts.
#'
#' @author Jacob Martin
#' @export
#' @examples
#' \dontrun{
#' p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
#'     ggplot2::geom_point() +
#'     ggplot2::facet_wrap(~cyl)
#' fig <- plotly::ggplotly(p)
#' input <- list(
#'     axis.title.font.size = 14, axis.title.font.family = "Arial",
#'     axis.title.font.color = "black", facet.title.font.size = 12,
#'     facet.title.font.family = "Arial", facet.title.font.color = "black"
#' )
#' apply_axis_title_to_annotations(fig, input, isolate_fn = identity)
#' }
apply_axis_title_to_annotations <- function(fig, input, isolate_fn = isolate) {
    annotations <- fig$x$layout$annotations
    if (is.null(annotations) || length(annotations) == 0) {
        return(fig)
    }

    axis_font <- list(
        size   = isolate_fn(input$axis.title.font.size),
        family = isolate_fn(input$axis.title.font.family),
        color  = isolate_fn(input$axis.title.font.color)
    )

    facet_font <- list(
        size   = isolate_fn(input$facet.title.font.size),
        family = isolate_fn(input$facet.title.font.family),
        color  = isolate_fn(input$facet.title.font.color)
    )

    for (i in seq_along(annotations)) {
        ann <- annotations[[i]]

        # Skip annotations that aren't paper-referenced
        if (is.null(ann$xref) || ann$xref != "paper" ||
            is.null(ann$yref) || ann$yref != "paper") {
            next
        }



        # Shared Y-axis title: near left of plot, rotated -90
        is_axis <- !is.null(ann$annotationType) && ann$annotationType == "axis"

        if (is_axis) {
            fig$x$layout$annotations[[i]]$font <- axis_font
        }
        # identical(): an annotation without an xanchor is not a facet title,
        # and `NULL == "center"` would make this condition an error.
        is_facet_title <- is.null(ann$annotationType) && identical(ann$xanchor, "center")
        if (is_facet_title || .is_row_strip(ann)) {
            fig$x$layout$annotations[[i]]$font <- facet_font
        }
    }

    fig
}


# Whether an annotation is the title of a facet grid's row strip, which ggplotly
# draws turned on its side just right of the plot area.
.is_row_strip <- function(ann) {
    is.null(ann$annotationType) && identical(ann$xref, "paper") && identical(ann$yref, "paper") &&
        identical(ann$xanchor, "left") && isTRUE(ann$textangle == 90)
}


#' Apply plot title styling to a plotly figure
#'
#' Applies title font settings from the Shiny input object to an
#' existing plotly figure. The title is centered horizontally on `title_x` and,
#' by default, sits 10 pixels above the top of the plot area whatever the
#' figure's height; [axis_titles_as_annotations()] raises it further above any
#' facet strip titles. [finalize_manual_edits()] widens the top margin to fit a
#' title typed into the plot.
#'
#' @param plot A plotly figure object.
#' @param input Shiny input object containing title font fields.
#' @param isolate_fn Function to isolate reactive values.
#' @param title_y `NULL` (the default) to place the title just above the plot
#'   area, or a number to place its top at that fraction of the figure's height
#'   instead, which puts it closer to or further from the plot as the figure is
#'   drawn shorter or taller.
#' @param title_x Numeric position for the title in the plotly layout.
#' @return The modified plotly figure with updated title styling.
#'
#' @author Jacob Martin
#' @export
#' @examples
#' \dontrun{
#' p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
#' input <- list(
#'     title.font.size = 16, title.font.family = "Arial", title.font.color = "black"
#' )
#' apply_title_layout(p, input, isolate_fn = identity)
#' }
apply_title_layout <- function(plot, input, isolate_fn, title_y = NULL, title_x = 0.5) {
    title <- list(
        font = list(
            size = isolate_fn(input$title.font.size),
            family = isolate_fn(input$title.font.family),
            color = isolate_fn(input$title.font.color)
        ),
        x = title_x, xanchor = "center"
    )
    title <- c(title, if (is.null(title_y)) {
        list(yref = "paper", y = 1, yanchor = "bottom", pad = list(b = 10))
    } else {
        list(y = title_y, yanchor = "top")
    })
    ggplotly(plot) |>
        .titles_as_lists() |>
        layout(title = title)
}


#' Apply standard render-time margin layout to a plotly figure
#'
#' The `renderPlotly` block in every plot module server applies the same
#' user-configurable margins. This helper extracts that block into one call.
#'
#' The inputs are minimums: a side is widened to the room what is drawn beyond
#' the plot area there needs, when the input leaves less. That room is recorded
#' by [axis_titles_as_annotations()] (axis titles and the main title),
#' [add_size_legend()] (on the right), and [piePlot()], [radarPlot()], and
#' [parallelCoordinatesPlot()] (their titles and outer labels). A main title
#' typed into the plot arrives after the margins are set, so
#' [finalize_manual_edits()] widens the top margin for that one.
#'
#' The margins are written into the built figure, rather than queued with
#' [plotly::layout()], because building a parallel coordinates plot drops a
#' queued top margin.
#'
#' @param fig A plotly figure object.
#' @param input Shiny input object. Expected to contain `margin.t`,
#'   `margin.b`, `margin.l`, and `margin.r`.
#'
#' @return The built plotly figure with margins applied.
#'
#' @author Jacob Martin
#' @export
#' @examples
#' fig <- plotly::plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
#' input <- list(margin.t = 40, margin.b = 40, margin.l = 40, margin.r = 40)
#' apply_render_margins(fig, input)
#'
#' # Axis titles placed beside their tick labels widen a margin too narrow for them.
#' fig <- plotly::layout(fig, xaxis = list(title = "Weight"), yaxis = list(title = "MPG"))
#' fig <- axis_titles_as_annotations(fig)
#' apply_render_margins(fig, list(margin.l = 10, margin.b = 10))$x$layout$margin
apply_render_margins <- function(fig, input) {
    if (is.null(fig)) {
        return(fig)
    }
    room <- fig$x$.vizmodules_room
    side <- function(s) {
        value <- suppressWarnings(as.numeric(input[[paste0("margin.", s)]])[1])
        needed <- suppressWarnings(as.numeric(room[[s]])[1])
        values <- c(
            if (length(value) && is.finite(value)) value,
            if (length(needed) && is.finite(needed)) ceiling(needed)
        )
        if (length(values)) max(values)
    }
    fig$x$.vizmodules_room <- NULL
    fig <- .ensure_built(fig)
    margin <- list(t = side("t"), b = side("b"), l = side("l"), r = side("r"), autoexpand = TRUE)
    fig$x$layout$margin <- utils::modifyList(as.list(fig$x$layout$margin), Filter(Negate(is.null), margin))
    fig
}




#' Set the notation of a figure's numeric tick labels
#'
#' Tick labels of large or small numbers can come out in scientific notation
#' (`1e+05`) or not depending only on which breaks an axis happens to get, since
#' a ggplot converted with [plotly::ggplotly()] carries the labels R's
#' [format()] gave its breaks as fixed tick text. This sets the notation
#' explicitly instead, for every x and y axis of the figure.
#'
#' Fixed tick text is rewritten only on axes whose labels are all numbers that
#' match the tick positions (or are 10, 2, or e raised to them, for a log scale),
#' so categorical axes, even ones whose categories look like numbers, and
#' formatted labels (`"25%"`, `"$1,000"`) are left alone. With
#' `scientific = FALSE`, only labels already in scientific notation are rewritten;
#' with `TRUE`, every numeric label is written as a power of ten (1.5 times 10 to the 5th).
#' Axes plotly labels itself get `exponentformat = "power"` when `scientific` is
#' `TRUE`, and are otherwise left to plotly, whose default abbreviates large
#' numbers (`100k`) rather than using scientific notation.
#'
#' Axes marked with [mark_overlay_axes()] are left alone.
#'
#' @param fig A plotly figure.
#' @param scientific Logical. Whether numeric tick labels use scientific
#'   notation. Default `FALSE`.
#'
#' @return The built plotly figure with its tick labels updated.
#'
#' @seealso [apply_uniform_styling()], which applies this from the Axes tab's
#'   "Scientific Notation Ticks" input.
#'
#' @author Jared Andrews
#' @export
#' @examples
#' p <- ggplot2::ggplot(data.frame(x = c("a", "b"), y = c(1e5, 3e5)), ggplot2::aes(x, y)) +
#'     ggplot2::geom_col()
#' fig <- plotly::ggplotly(p)
#' apply_tick_notation(fig)$x$layout$yaxis$ticktext
#' apply_tick_notation(fig, scientific = TRUE)$x$layout$yaxis$ticktext
apply_tick_notation <- function(fig, scientific = FALSE) {
    if (is.null(fig)) {
        return(fig)
    }
    scientific <- isTRUE(scientific)
    fig <- .ensure_built(fig)

    for (name in .styled_axis_names(fig)) {
        ax <- fig$x$layout[[name]]
        if (length(ax$ticktext)) {
            nums <- .numeric_tick_labels(fig, name)
            if (is.null(nums)) {
                next
            }
            if (scientific) {
                fig$x$layout[[name]]$ticktext <- .power_labels(nums)
            } else if (any(grepl("[0-9][eE][+-]?[0-9]", unlist(ax$ticktext)))) {
                fig$x$layout[[name]]$ticktext <- format(nums, scientific = FALSE, trim = TRUE, drop0trailing = TRUE)
            }
        } else if (scientific && !isTRUE(ax$type %in% c("category", "multicategory", "date"))) {
            fig$x$layout[[name]]$exponentformat <- "power"
            fig$x$layout[[name]]$showexponent <- "all"
        }
    }
    fig
}


#' Set the padding between a figure's data and the edges of its plot area
#'
#' Sets each x and y axis range to the extent of the data drawn on it, widened
#' at each end by a fraction of that extent: `0` makes the data fill the plot
#' area, `0.05` matches ggplot2's default expansion. The extent is read from the
#' figure's traces as drawn: points and lines, bars from their base, error bars,
#' fills down to zero, and the totals of bars and areas plotly stacks. A
#' categorical axis (as [plotly::ggplotly()] draws one) spans its categories'
#' bands, each one unit wide, so `0` puts the outer bands' edges on the plot area's.
#'
#' Axes that share a scale (matched axes, or the identical ranges of a faceted
#' plot's fixed scales) get the same range, so they still line up. Reversed axes
#' stay reversed, and log axes are padded in log units. Axes holding dates or
#' plotly categories, or with no numeric data on them, are left alone, as are
#' axes marked with [mark_overlay_axes()].
#'
#' Only what the traces draw counts. Annotations and shapes, such as
#' significance brackets or reference lines, do not widen the range and can be
#' cut off, so use axis limits instead on an axis that carries them.
#'
#' @param fig A plotly figure.
#' @param x,y Padding for the x and y axes, as a fraction of the data's extent
#'   added at each end. `NULL` or `NA` leaves that axis as it is.
#' @param swap Logical. Apply `x` to the figure's y axes and `y` to its x axes,
#'   for a plot drawn with its axes swapped (a rotated or flipped plot), so the
#'   padding follows the variable rather than the screen direction.
#'
#' @return The built plotly figure with the axis ranges set.
#'
#' @seealso [apply_uniform_styling()], which applies this from the Axes tab's
#'   "X Axis Padding" and "Y Axis Padding" inputs.
#'
#' @author Jared Andrews
#' @export
#' @examples
#' fig <- plotly::plot_ly(mtcars,
#'     x = ~wt, y = ~mpg, type = "scatter", mode = "markers"
#' )
#' # Points reaching the edges of the plot area.
#' apply_axis_padding(fig, x = 0, y = 0)$x$layout$xaxis$range
#'
#' # A ggplot area plot with its default expansion removed along x only.
#' df <- data.frame(year = 2000:2020, n = cumsum(c(5, rep(1, 20))))
#' p <- ggplot2::ggplot(df, ggplot2::aes(year, n)) +
#'     ggplot2::geom_area()
#' apply_axis_padding(plotly::ggplotly(p), x = 0)
apply_axis_padding <- function(fig, x = NULL, y = NULL, swap = FALSE) {
    pad <- list(x = .padding_value(x), y = .padding_value(y))
    if (isTRUE(swap)) {
        pad <- list(x = pad$y, y = pad$x)
    }
    if (is.null(fig) || (is.null(pad$x) && is.null(pad$y))) {
        return(fig)
    }
    fig <- .ensure_built(fig)

    names <- .styled_axis_names(fig)
    extents <- .axis_data_extents(fig, names)

    for (letter in c("x", "y")) {
        p <- pad[[letter]]
        axes <- grep(paste0("^", letter, "axis[0-9]*$"), names, value = TRUE)
        if (is.null(p) || !length(axes)) {
            next
        }
        log_axis <- vapply(axes, function(a) identical(fig$x$layout[[a]]$type, "log"), logical(1))
        keys <- vapply(axes, function(a) .shared_scale_key(fig$x$layout, a), character(1))

        for (key in unique(keys)) {
            group <- axes[keys == key]
            ext <- unlist(extents[group], use.names = FALSE)
            if (any(log_axis[group])) {
                ext <- log10(ext[ext > 0])
            }
            ext <- ext[is.finite(ext)]
            if (!length(ext)) {
                next
            }
            lo <- min(ext)
            hi <- max(ext)
            if (hi - lo <= 0) {
                lo <- lo - 0.5
                hi <- hi + 0.5
            }
            span <- hi - lo
            new_range <- c(lo - p * span, hi + p * span)

            for (a in group) {
                ax <- fig$x$layout[[a]]
                reversed <- identical(ax$autorange, "reversed") ||
                    (is.numeric(ax$range) && length(ax$range) == 2 && isTRUE(ax$range[1] > ax$range[2]))
                fig$x$layout[[a]]$range <- if (reversed) rev(new_range) else new_range
                fig$x$layout[[a]]$autorange <- FALSE
            }
        }
    }
    fig
}


# A padding input's value: a single finite, non-negative number, or NULL.
.padding_value <- function(value) {
    value <- suppressWarnings(as.numeric(value)[1])
    if (length(value) == 0 || !is.finite(value)) {
        return(NULL)
    }
    max(value, 0)
}


# The figure's x/y axes the Axes tab styles: those in its layout or referenced by a
# trace, less the overlay panels' (see mark_overlay_axes()).
.styled_axis_names <- function(fig) {
    in_layout <- grep("^[xy]axis[0-9]*$", names(fig$x$layout), value = TRUE)
    in_traces <- unlist(lapply(fig$x$data, function(tr) {
        c(.axis_layout_name(tr$xaxis %||% "x"), .axis_layout_name(tr$yaxis %||% "y"))
    }))
    setdiff(unique(c(in_layout, in_traces)), fig$x$.vizmodules_overlay_axes)
}


# Tick labels as numbers, when every label is one and they label the tick positions
# themselves (or 10, 2, or e raised to them, on a log scale); NULL otherwise, as for
# a categorical axis whose categories merely look like numbers, including those
# named for their own positions (clusters 1, 2, 3, ...).
.numeric_tick_labels <- function(fig, name) {
    ax <- fig$x$layout[[name]]
    txt <- gsub("\u2212", "-", trimws(as.character(unlist(ax$ticktext))), fixed = TRUE)
    nums <- suppressWarnings(as.numeric(txt))
    vals <- suppressWarnings(as.numeric(unlist(ax$tickvals)))
    if (!length(nums) || anyNA(nums) || length(vals) != length(nums) || anyNA(vals)) {
        return(NULL)
    }
    same <- function(a) isTRUE(all.equal(nums, a, tolerance = 1e-6, check.attributes = FALSE))
    numeric <- same(vals) || same(10^vals) || same(2^vals) || same(exp(vals))
    if (numeric && !substr(name, 1, 1) %in% .ggplot_discrete_axis(fig)) nums
}


# The axes ("x" or "y") a ggplotly figure drew a categorical variable on.
# ggplotly draws a discrete scale as a linear axis and does not say so in the
# layout, but keeps each layer's mapping (`attrs`) and data (`visdat`), which show
# whether the variable on x or y was numeric. coord_flip() swaps the axes without
# swapping the mapping; horizontal bars or boxes of a variable mapped to x show it.
.ggplot_discrete_axis <- function(fig) {
    discrete <- function(letter) {
        for (id in names(fig$x$attrs)) {
            mapped <- fig$x$attrs[[id]][[letter]]
            layer <- fig$x$visdat[[id]]
            if (!inherits(mapped, "formula") || !is.function(layer)) {
                next
            }
            # A computed mapping (after_stat()) cannot be evaluated, and is numeric.
            value <- tryCatch(rlang::eval_tidy(rlang::f_rhs(mapped), layer()), error = function(e) NULL)
            if (is.factor(value) || is.character(value) || is.logical(value)) {
                return(TRUE)
            }
        }
        FALSE
    }
    on <- c("x", "y")[c(discrete("x"), discrete("y"))]
    flipped <- identical(on, "x") && any(vapply(fig$x$data, function(tr) {
        isTRUE(tr$type %in% c("bar", "box")) && identical(tr$orientation, "h")
    }, logical(1)))
    if (flipped) "y" else on
}


# Numbers as powers of ten, mantissa first: 150000 -> "1.5x10<sup>5</sup>" (with a
# multiplication sign); zero stays "0".
.power_labels <- function(nums) {
    out <- format(nums, scientific = TRUE, trim = TRUE)
    out <- sub("^(-?[0-9.]+)[eE]([+-]?)0*([0-9]+)$", "\\1\u00d710<sup>\\2\\3</sup>", out)
    out <- sub("<sup>+", "<sup>", out, fixed = TRUE)
    out[nums == 0] <- "0"
    out
}


# Axes sharing a scale get the same key: an axis that `matches` another takes that
# axis' key, and axes with identical fixed ranges (a faceted ggplot's fixed scales)
# share one.
.shared_scale_key <- function(layout, name, depth = 0L) {
    ax <- layout[[name]]
    if (!is.null(ax$matches) && depth < 10L) {
        return(.shared_scale_key(layout, .axis_layout_name(ax$matches), depth + 1L))
    }
    if (is.numeric(ax$range) && length(ax$range) == 2 && all(is.finite(ax$range))) {
        return(paste(substr(name, 1, 1), paste(signif(sort(ax$range), 10), collapse = ",")))
    }
    name
}


# Whether an axis is categorical as ggplotly draws one: labels that are not the
# numbers at their positions, at consecutive whole-number positions.
.is_band_axis <- function(fig, name) {
    ax <- fig$x$layout[[name]]
    vals <- suppressWarnings(as.numeric(unlist(ax$tickvals)))
    length(ax$ticktext) > 0 && length(vals) > 0 && !anyNA(vals) &&
        is.null(.numeric_tick_labels(fig, name)) &&
        all(vals == round(vals)) && (length(vals) == 1 || all(diff(sort(vals)) == 1))
}


# The extent of the data drawn on each of `axes`: a named list holding, for each
# axis padding can be computed for, a numeric vector whose range is that extent.
.axis_data_extents <- function(fig, axes) {
    layout <- fig$x$layout
    ext <- list()
    # Axes whose extent is settled (categorical bands) or cannot be computed.
    done <- character(0)
    bad <- character(0)

    # Category axes place category i (counting from 0) at i, in categoryarray's
    # order or else the order the traces first show them.
    categories <- list()
    for (a in axes) {
        ax <- layout[[a]]
        if (isTRUE(ax$type %in% c("multicategory", "date"))) {
            bad <- c(bad, a)
        } else if (identical(ax$type, "category")) {
            categories[[a]] <- .axis_categories(fig, a)
        } else if (.is_band_axis(fig, a)) {
            ext[[a]] <- range(as.numeric(unlist(ax$tickvals))) + c(-0.5, 0.5)
            done <- c(done, a)
        }
    }

    add <- function(axis, v) {
        if (!axis %in% axes || axis %in% c(done, bad)) {
            return(invisible())
        }
        v <- unlist(v, use.names = FALSE)
        if (is.null(v)) {
            return(invisible())
        }
        if (axis %in% names(categories) && !is.numeric(v)) {
            v <- match(as.character(v), categories[[axis]]) - 1
        }
        if (!is.numeric(v) && !is.logical(v)) {
            # Text or dates: no padding can be computed for this axis.
            bad <<- c(bad, axis)
            return(invisible())
        }
        v <- as.numeric(v)
        v <- v[is.finite(v)]
        if (length(v)) {
            ext[[axis]] <<- range(c(ext[[axis]], v))
        }
        invisible()
    }
    errors <- function(err, centre) {
        if (is.null(err) || isFALSE(err$visible) || is.null(err$array)) {
            return(NULL)
        }
        centre <- suppressWarnings(as.numeric(unlist(centre)))
        plus <- suppressWarnings(as.numeric(unlist(err$array)))
        minus <- if (is.null(err$arrayminus)) plus else suppressWarnings(as.numeric(unlist(err$arrayminus)))
        if (length(plus) != length(centre) || length(minus) != length(centre)) {
            return(NULL)
        }
        c(centre + plus, centre - minus)
    }

    # Bars and areas plotly stacks itself, by the stack they belong to. Bars given
    # their own base (as ggplotly's are) are drawn from it, not stacked.
    stacks <- list()
    stack_onto <- function(key, axis, pos, val, by_sign = FALSE) {
        old <- stacks[[key]]
        stacks[[key]] <<- list(
            axis = axis, by_sign = by_sign,
            pos = c(old$pos, as.character(pos)), val = c(old$val, val)
        )
    }
    stacked_bars <- isTRUE(layout$barmode %in% c("stack", "relative"))

    for (tr in fig$x$data) {
        if (isFALSE(tr$visible)) {
            next
        }
        xa <- .axis_layout_name(tr$xaxis %||% "x")
        ya <- .axis_layout_name(tr$yaxis %||% "y")
        type <- tr$type %||% "scatter"

        if (identical(type, "bar")) {
            horizontal <- identical(tr$orientation, "h")
            pos <- unlist(if (horizontal) tr$y else tr$x, use.names = FALSE)
            val <- suppressWarnings(as.numeric(unlist(if (horizontal) tr$x else tr$y)))
            base <- suppressWarnings(as.numeric(unlist(tr$base %||% 0)))
            width <- suppressWarnings(as.numeric(unlist(tr$width %||% 0.8)))
            pos_axis <- if (horizontal) ya else xa
            val_axis <- if (horizontal) xa else ya
            if (pos_axis %in% names(categories) && !is.numeric(pos)) {
                pos <- match(as.character(pos), categories[[pos_axis]]) - 1
            }
            add(pos_axis, if (is.numeric(pos)) c(pos - width / 2, pos + width / 2) else pos)
            if (stacked_bars && is.null(tr$base) && length(pos) == length(val)) {
                if (nz_value(layout$barnorm)) {
                    bad <- c(bad, val_axis)
                }
                stack_onto(paste("bar", xa, ya, tr$offsetgroup), val_axis, pos, val,
                    by_sign = identical(layout$barmode, "relative")
                )
            } else if (length(val)) {
                add(val_axis, c(base, base + val))
            }
        } else if (identical(type, "scatter") && nz_value(tr$stackgroup)) {
            horizontal <- identical(tr$orientation, "h")
            val_axis <- if (horizontal) xa else ya
            pos <- unlist(if (horizontal) tr$y else tr$x, use.names = FALSE)
            add(if (horizontal) ya else xa, pos)
            if (nz_value(tr$groupnorm)) {
                bad <- c(bad, val_axis)
            }
            stack_onto(
                paste("area", xa, ya, tr$stackgroup), val_axis, pos,
                suppressWarnings(as.numeric(unlist(if (horizontal) tr$x else tr$y)))
            )
        } else if (type %in% c("scatter", "scattergl", "box", "violin")) {
            add(xa, tr$x)
            add(ya, tr$y)
            add(xa, errors(tr$error_x, tr$x))
            add(ya, errors(tr$error_y, tr$y))
            if (identical(tr$fill, "tozeroy")) add(ya, 0)
            if (identical(tr$fill, "tozerox")) add(xa, 0)
        } else {
            # Heatmaps, histograms plotly bins itself, and the like: their extent
            # is not in the trace, so their axes are left alone.
            bad <- c(bad, setdiff(c(xa, ya), done))
        }
    }
    for (s in stacks) {
        s$val[!is.finite(s$val)] <- 0
        # "relative" bars stack upwards and downwards apart; anything else is one pile.
        pile <- if (s$by_sign) paste(s$pos, s$val < 0) else s$pos
        add(s$axis, c(0, unlist(lapply(split(s$val, pile), cumsum))))
    }
    ext[setdiff(names(ext), bad)]
}


# A category axis' categories in the order plotly places them: its categoryarray
# when it has one, else every category in the order the axis' traces first show it
# (or sorted, under an alphabetical categoryorder).
.axis_categories <- function(fig, axis) {
    ax <- fig$x$layout[[axis]]
    if (length(ax$categoryarray) && identical(ax$categoryorder %||% "array", "array")) {
        return(as.character(unlist(ax$categoryarray)))
    }
    letter <- substr(axis, 1, 1)
    values <- lapply(fig$x$data, function(tr) {
        if (!identical(.axis_layout_name(tr[[paste0(letter, "axis")]] %||% letter), axis)) {
            return(NULL)
        }
        as.character(unlist(tr[[letter]]))
    })
    values <- unique(unlist(values))
    switch(ax$categoryorder %||% "trace",
        "category ascending" = sort(values),
        "category descending" = sort(values, decreasing = TRUE),
        values
    )
}
