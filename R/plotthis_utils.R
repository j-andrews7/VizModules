# Shared by the modules built on plotthis.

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
