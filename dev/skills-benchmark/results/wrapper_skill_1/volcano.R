# Volcano plot module built on VizModules::dittoViz_scatterPlot.
# `data` needs columns gene, log2FC (numeric), and padj (numeric). Other columns are kept
# and can be used in the row filter. The app UI must include shinyjs::useShinyjs().

library(shiny)
library(VizModules)

volcano_y <- "-log10(padj)"

volcano_defaults <- function(defaults = NULL) {
    base <- list(
        x.by = "log2FC",
        y.by = volcano_y,
        color.by = "class",
        color.panel = c(Up = "#D55E00", Down = "#0072B2", NS = "#999999"),
        annotate.by = "gene",
        hover.data = c("gene", "log2FC", "padj", "class"),
        fc_cutoff = 1,
        p_cutoff = 0.05,
        row_filter = ""
    )
    if (is.null(defaults)) base else utils::modifyList(base, defaults)
}

# Adds the plotted columns. Rows without log2FC or padj cannot be placed and are dropped.
volcano_prepare <- function(df, fc_cutoff, p_cutoff) {
    df <- as.data.frame(df)
    df <- df[is.finite(df$log2FC) & !is.na(df$padj), , drop = FALSE]

    # padj == 0 would give an infinite y value, so it is drawn at the smallest nonzero padj.
    positive <- df$padj[df$padj > 0]
    floor_p <- if (length(positive)) min(positive) else .Machine$double.xmin
    df[[volcano_y]] <- -log10(pmax(df$padj, floor_p))

    significant <- df$padj < p_cutoff
    class <- rep("NS", nrow(df))
    class[significant & df$log2FC > fc_cutoff] <- "Up"
    class[significant & df$log2FC < -fc_cutoff] <- "Down"
    df$class <- factor(class, levels = c("Up", "Down", "NS"))
    df
}

# Returns list(keep = logical or NULL, error = message or NULL).
volcano_filter <- function(text, df) {
    text <- trimws(if (is.null(text)) "" else text)
    if (!nzchar(text)) {
        return(list(keep = NULL, error = NULL))
    }
    if (nchar(text) > 500) {
        return(list(keep = NULL, error = "The filter is limited to 500 characters."))
    }
    # safe_eval_filter() permits ":", and something like 1:1e9 can exhaust server memory.
    parsed <- tryCatch(parse(text = text), error = function(e) NULL)
    if (":" %in% all.names(parsed)) {
        return(list(keep = NULL, error = "The ':' operator is not allowed in the filter."))
    }
    error <- NULL
    keep <- withCallingHandlers(
        safe_eval_filter(text, df),
        warning = function(w) {
            error <<- conditionMessage(w)
            invokeRestart("muffleWarning")
        }
    )
    list(keep = keep, error = if (is.null(keep)) error)
}

# Position of the p-value cutoff on the y axis, following the module's y adjustments.
volcano_cutoff_y <- function(y, p_cutoff, adjustment, adj.fxn) {
    # Internal VizModules function, used so the label matches the transformed points.
    transform <- function(v) VizModules:::adjusted_values(v, NULL, adj.fxn)
    cutoff <- transform(-log10(p_cutoff))
    y <- transform(y)
    y <- y[is.finite(y)]
    if (identical(adjustment, "z-score")) {
        cutoff <- (cutoff - mean(y)) / stats::sd(y)
    } else if (identical(adjustment, "relative.to.max")) {
        cutoff <- cutoff / max(y)
    }
    cutoff
}

volcano_label <- function(fig, y, p_cutoff) {
    # One label per row of facets. Marginal plots have no point traces with hover text.
    points <- Filter(function(t) {
        isTRUE(grepl("markers", t$mode)) && any(grepl("gene", unlist(t$text), fixed = TRUE))
    }, fig$x$data)
    y_axes <- unique(vapply(points, function(t) if (is.null(t$yaxis)) "y" else t$yaxis, ""))
    if (!length(y_axes)) y_axes <- "y"

    for (y_axis in y_axes) {
        layout_name <- sub("^y", "yaxis", y_axis)
        anchor <- fig$x$layout[[layout_name]]$anchor
        if (is.null(anchor)) anchor <- "x"

        # Widen a fixed axis range so that a strict cutoff stays visible.
        range <- unlist(fig$x$layout[[layout_name]]$range)
        if (length(range) == 2) {
            pad <- 0.08 * diff(range)
            fig$x$layout[[layout_name]]$range <- c(min(range[1], y), max(range[2], y + pad))
        }

        fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
            text = paste("padj =", format(p_cutoff)),
            x = 1, xref = paste(anchor, "domain"), xanchor = "right",
            y = y, yref = y_axis, yanchor = "bottom",
            showarrow = FALSE
        )))
    }
    fig
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    defaults <- volcano_defaults(defaults)
    tagList(
        numericInput(ns("fc_cutoff"), "|log2FC| cutoff", value = defaults$fc_cutoff, min = 0, step = 0.25),
        numericInput(ns("p_cutoff"), "padj cutoff", value = defaults$p_cutoff, min = 0, max = 1, step = 0.01),
        textInput(ns("row_filter"), "Row filter", value = defaults$row_filter,
            placeholder = "abs(log2FC) > 0.5"),
        dittoViz_scatterPlotInputsUI(
            id, volcano_prepare(data, defaults$fc_cutoff, defaults$p_cutoff),
            defaults = defaults
        )
    )
}

volcanoOutputUI <- function(id) {
    dittoViz_scatterPlotOutputUI(id)
}

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))
    defaults <- volcano_defaults(defaults)

    plot_data <- moduleServer(id, function(input, output, session) {
        source_data <- reactive({
            df <- req(data())
            validate(need(
                all(c("gene", "log2FC", "padj") %in% names(df)),
                "The data need columns gene, log2FC, and padj."
            ))
            df
        })

        typed <- debounce(reactive(input$row_filter), 700)
        # Only changes for a valid or empty filter, so unfinished text does not redraw the plot.
        applied <- reactiveVal(isolate(defaults$row_filter))
        observe({
            text <- typed()
            if (is.null(text)) return()
            result <- volcano_filter(text, source_data())
            if (is.null(result$error)) {
                applied(text)
                removeNotification(session$ns("row_filter_error"))
            } else {
                showNotification(result$error, id = session$ns("row_filter_error"), type = "warning")
            }
        }, priority = 1001)

        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = defaults$fc_cutoff)
            updateNumericInput(session, "p_cutoff", value = defaults$p_cutoff)
            updateTextInput(session, "row_filter", value = defaults$row_filter)
        })

        reactive({
            fc <- input$fc_cutoff
            p <- input$p_cutoff
            validate(
                need(isTRUE(fc >= 0), "The |log2FC| cutoff must be 0 or more."),
                need(isTRUE(p > 0 && p <= 1), "The padj cutoff must be above 0 and at most 1.")
            )
            df <- source_data()
            keep <- volcano_filter(applied(), df)$keep
            if (!is.null(keep)) df <- df[which(keep), , drop = FALSE]
            df <- volcano_prepare(df, fc, p)
            validate(need(nrow(df) > 0, "No genes to show. Check the row filter."))
            df
        })
    })

    add_label <- function(fig, input, isolate_fn) {
        # The cutoff has no position if the user has put another column on the y axis.
        if (!identical(isolate_fn(input$y.by), volcano_y)) {
            return(fig)
        }
        p <- isolate_fn(input$p_cutoff)
        y <- volcano_cutoff_y(
            plot_data()[[volcano_y]], p,
            isolate_fn(input$y.adjustment), isolate_fn(input$y.adj.fxn)
        )
        if (!isTRUE(is.finite(y))) {
            return(fig)
        }
        volcano_label(fig, y, p)
    }

    dittoViz_scatterPlotServer(id, plot_data, defaults = defaults,
        hide.inputs = hide.inputs, hide.tabs = hide.tabs, fig.fn = add_label)
}
