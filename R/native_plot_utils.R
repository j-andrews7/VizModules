# Shared pieces of the plots built directly with plotly: linePlot(), dumbbellPlot(),
# piePlot(), and radarPlot().

#' A plotly mapping to one column
#'
#' Unlike [stats::reformulate()], this never parses the name, so a column called
#' `Cell Type` or `% mito` works.
#'
#' @param col Name of the column.
#'
#' @return A one-sided formula naming it.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_column_formula
#' @keywords internal
.column_formula <- function(col) {
    rlang::new_formula(NULL, as.name(col))
}


#' Whether an adjustment argument asks for a transform
#'
#' @param adjustment A function, the name of one, or `NULL`/`""` for none.
#'
#' @return `TRUE` or `FALSE`.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_has_adjustment
#' @keywords internal
.has_adjustment <- function(adjustment) {
    is.function(adjustment) || nz_value(adjustment)
}


#' The rows of each facet panel
#'
#' Panels follow a factor's level order, and sorted order for any other column, as
#' ggplot2 facets do. Rows with no facet value get a last panel of their own.
#'
#' @param values The facet column's values.
#'
#' @return A list of row numbers, one element per panel, named by the panel's title.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_facet_rows
#' @keywords internal
.facet_rows <- function(values) {
    rows <- split(seq_along(values), addNA(factor(values), ifany = TRUE))
    names(rows)[is.na(names(rows))] <- "NA"
    rows
}


#' Arrange facet panels in a grid
#'
#' Wraps [plotly::subplot()], which only takes a number of rows and so cannot leave
#' the last row short of a requested number of columns, and which leaves the figure
#' with no data for the source download to export.
#'
#' @param plots A list of plotly figures, one per panel, each with every one of its
#'   series in the legend.
#' @param data The rows the panels draw.
#' @param facet.by Name of the facet column in `data`.
#' @param nrows,ncols Rows and columns in the grid.
#' @param facet.scales Passed to [resolve_facet_sharing()].
#' @param margin Passed to [plotly::subplot()].
#'
#' @return A built plotly figure, holding `data`, in which each series has one legend
#'   entry, given by the first panel that draws it.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_facet_subplot
#' @keywords internal
.facet_subplot <- function(plots, data, facet.by, nrows, ncols, facet.scales, margin) {
    n_blank <- nrows * ncols - length(plots)
    # Fewer blanks than this leave subplot() with the same number of columns.
    if (ceiling(length(plots) / nrows) == ncols) {
        n_blank <- 0
    }
    if (n_blank > 0) {
        blank <- suppressWarnings(suppressMessages(plotly::plotly_build(plot_ly())))
        blank$x$data <- list()
        blank$x$attrs <- NULL
        plots <- c(plots, rep(list(blank), n_blank))
    }

    sharing <- resolve_facet_sharing(facet.scales)
    fig <- subplot(
        plots, nrows = nrows, shareX = sharing$shareX, shareY = sharing$shareY,
        titleX = FALSE, titleY = FALSE, margin = margin
    )

    if (n_blank > 0) {
        # A blank cell has no axes of its own, and a shared x axis sits under the
        # lowest panel drawn on it instead of under the blank.
        axis_of <- function(tr, letter) .axis_layout_name(tr[[paste0(letter, "axis")]] %||% letter)
        used <- unlist(lapply(fig$x$data, function(tr) c(axis_of(tr, "x"), axis_of(tr, "y"))))
        axes <- grep("^[xy]axis[0-9]*$", names(fig$x$layout), value = TRUE)
        fig$x$layout[setdiff(axes, used)] <- NULL
        for (tr in fig$x$data) {
            fig$x$layout[[axis_of(tr, "x")]]$anchor <- tr$yaxis %||% "y"
        }
    }

    listed <- character(0)
    for (i in seq_along(fig$x$data)) {
        tr <- fig$x$data[[i]]
        series <- as.character(tr$legendgroup %||% tr$name)[1]
        if (isFALSE(tr$showlegend) || is.na(series)) {
            next
        }
        fig$x$data[[i]]$showlegend <- !series %in% listed
        listed <- c(listed, series)
    }

    # The export drops rows missing a plotted value, and these have a panel.
    if (anyNA(data[[facet.by]])) {
        data[[facet.by]] <- as.character(data[[facet.by]])
        data[[facet.by]][is.na(data[[facet.by]])] <- "NA"
    }
    .set_figure_data(fig, data)
}


#' Give a figure the data its source download exports
#'
#' For a figure whose traces were given vectors, or were combined by
#' [plotly::subplot()], [plotly::plotly_data()] otherwise finds nothing.
#'
#' @param fig A plotly figure.
#' @param data A data frame.
#'
#' @return `fig`, for which [plotly::plotly_data()] returns `data`.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_set_figure_data
#' @keywords internal
.set_figure_data <- function(fig, data) {
    base <- plot_ly(as.data.frame(data))
    fig$x$visdat <- c(fig$x$visdat, base$x$visdat)
    fig$x$cur_data <- base$x$cur_data
    fig
}


#' Match a palette to every level of a discrete colour column
#'
#' plotly matches an unnamed palette to the levels in the data it is given, so each
#' facet would colour its groups by where they fall among its own.
#'
#' @param values The colour column's values, over the whole figure.
#' @param palette A vector of colours, named by level or in level order.
#'
#' @return `palette` named by level. A palette with fewer colours than levels is
#'   interpolated, as plotly does. It is returned as it is for a numeric column, which
#'   takes a colour scale, and when it has a single value.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_level_palette
#' @keywords internal
.level_palette <- function(values, palette) {
    if (!(is.factor(values) || is.character(values) || is.logical(values)) || length(palette) < 2) {
        return(palette)
    }
    lvls <- levels(factor(values))
    if (!.has_group_names(palette) && length(palette) < length(lvls)) {
        palette <- grDevices::colorRampPalette(palette)(length(lvls))
    }
    resolve_palette(lvls, palette, unname(palette))
}
