# Shared by the modules built on plotthis.

#' Convert a plotthis plot to plotly
#'
#' plotthis fixes most of its plots' aspect ratio in the theme. plotly has no
#' equivalent, and `ggplotly()` warns about it on every call, so it is dropped.
#'
#' @param p A ggplot from a plotthis plot function.
#' @return A plotly figure.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_plotthis_to_plotly
#' @keywords internal
.plotthis_to_plotly <- function(p) {
    ggplotly(p + theme(aspect.ratio = NULL))
}


#' Give a plotthis plot a facet column it can use
#'
#' plotthis hands the facet column's name to [ggplot2::facet_wrap()], which parses
#' it as code, so a name such as `"facet col"` is an error. Such a column is copied
#' under a syntactic name to facet by; the strips show its values either way.
#'
#' @param df The data frame to plot.
#' @param facet.by The facet column, or `NULL`.
#' @return `list(data, facet.by)`, to pass to the plotthis function.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_plotthis_facet
#' @keywords internal
.plotthis_facet <- function(df, facet.by) {
    if (!is.null(facet.by) && make.names(facet.by) != facet.by) {
        alias <- utils::tail(make.unique(c(names(df), make.names(facet.by))), 1)
        df[[alias]] <- df[[facet.by]]
        facet.by <- alias
    }
    list(data = df, facet.by = facet.by)
}


#' The colour of a plot with no grouping column, and the input that sets it
#'
#' The input takes the place of the group colour picker. It is built when its tab is
#' first opened, so until then the plot and the input both resolve their colour here.
#'
#' @param value The `single.fill.color` input's value, or `NULL`.
#' @param defaults A named list of module defaults, or `NULL`.
#' @param fallback The colour used when neither gives one.
#' @param ns The module's namespace function.
#' @return `.single_fill_color()` returns the colour, `.single_fill_input()` a
#'   [colourpicker::colourInput()] with the id `single.fill.color` set to it.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_single_fill_color
#' @keywords internal
.single_fill_color <- function(value, defaults, fallback) {
    if (nz_value(value)) value else get_default(defaults, "single.fill.color", fallback, is.character)
}

#' @rdname INTERNAL_single_fill_color
#' @keywords internal
.single_fill_input <- function(value, defaults, fallback, ns) {
    colourInput(ns("single.fill.color"),
        label = "Fill color", value = .single_fill_color(value, defaults, fallback)
    )
}
