#' Keep the points picked with the box and lasso tools
#'
#' Points are gathered across selections and dropped by the Clear Annotations
#' button. plotly reports them as trace and point numbers, which only describe
#' the figure they were picked on, so they are also dropped when the data, or an
#' input that decides which trace a point is drawn in, change. Otherwise their
#' labels would move to other points.
#'
#' @param input The Shiny `input` object from inside `moduleServer()`.
#' @param source The plot's plotly event source ID.
#' @param drawn The `drawn` entry of the edit store from [setup_manual_edits()].
#' @param data The module's data `reactive`.
#' @param layout Function of no arguments returning the values that decide the
#'   traces and the order of the points in them.
#'
#' @return A [shiny::reactiveVal()] holding the selected points as
#'   `event_data("plotly_selected")` gives them, or `NULL`.
#'
#' @importFrom plotly event_data
#' @importFrom shiny reactiveVal observeEvent
#'
#' @author Jared Andrews
#' @rdname INTERNAL_setup_point_selection
#' @keywords internal
.setup_point_selection <- function(input, source, drawn, data, layout) {
    selected.data <- reactiveVal()

    # plotly warns about an event read before the figure registering it is drawn.
    observeEvent(if (drawn()) event_data("plotly_selected", source = source), {
        selected.full <- rbind(selected.data(), event_data("plotly_selected", source = source))
        keep <- selected.full[!duplicated(selected.full), ]
        selected.data(if (nrow(keep) == 0) NULL else keep)
    })

    observeEvent(input$annotation.clear, {
        selected.data(NULL)
    })

    # Compared by value: a table that reports the same rows again keeps the selection.
    last <- NULL
    observeEvent(list(layout(), data()), {
        now <- list(layout(), data())
        if (!identical(now, last)) {
            last <<- now
            selected.data(NULL)
        }
        # Ahead of the render, so the plot is not drawn once with the old labels.
    }, priority = 1000)

    selected.data
}
