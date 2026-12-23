# Volcano plot module built on the VizModules dittoViz scatter plot.
# `data` needs columns gene, log2FC, and padj. The app UI needs shinyjs::useShinyjs()
# for hide.inputs and hide.tabs to work.

library(shiny)
library(VizModules)

.volcano_y <- "neg_log10_padj"
.volcano_colors <- c(Up = "#D55E00", Down = "#0072B2", NS = "#999999")

.volcano_defaults <- function(defaults) {
    base <- list(
        x.by = "log2FC", y.by = .volcano_y, color.by = "regulation",
        color.panel = .volcano_colors, annotate.by = "gene",
        fc_cutoff = 1, p_cutoff = 0.05, row_filter = ""
    )
    out <- as.list(defaults)
    if (is.character(out$color.panel)) {
        colors <- .volcano_colors
        colors[names(out$color.panel)] <- out$color.panel
        out$color.panel <- colors
    }
    c(out, base[setdiff(names(base), names(out))])
}

.volcano_prepare <- function(df, fc_cutoff, p_cutoff) {
    significant <- !is.na(df$log2FC) & !is.na(df$padj) & df$padj < p_cutoff
    regulation <- rep("NS", nrow(df))
    regulation[significant & df$log2FC > fc_cutoff] <- "Up"
    regulation[significant & df$log2FC < -fc_cutoff] <- "Down"
    df$regulation <- factor(regulation, levels = names(.volcano_colors))

    # padj of 0 is drawn level with the smallest nonzero padj.
    nonzero <- df$padj[!is.na(df$padj) & df$padj > 0]
    df[[.volcano_y]] <- -log10(pmax(df$padj, if (length(nonzero)) min(nonzero) else .Machine$double.xmin))
    df
}

# safe_eval_filter() only runs allow-listed functions, but does not bound memory or time:
# `:` can allocate huge vectors and grepl() accepts catastrophic regexes.
.volcano_filter <- function(text, df) {
    all_rows <- rep(TRUE, nrow(df))
    if (is.null(text) || !nzchar(trimws(text))) {
        return(list(keep = all_rows, error = NULL))
    }
    fail <- function(message) list(keep = all_rows, error = message)
    if (nchar(text) > 200) {
        return(fail("The filter is limited to 200 characters."))
    }
    parsed <- tryCatch(parse(text = text, keep.source = FALSE), error = function(e) NULL)
    if (is.null(parsed)) {
        return(fail("Could not parse the filter."))
    }
    if (any(c(":", "grepl") %in% all.names(parsed))) {
        return(fail("':' and grepl() are not available in this filter."))
    }
    problems <- character(0)
    keep <- withCallingHandlers(
        safe_eval_filter(text, df),
        warning = function(w) {
            problems <<- c(problems, conditionMessage(w))
            invokeRestart("muffleWarning")
        }
    )
    if (is.null(keep)) {
        return(fail(paste(problems, collapse = " ")))
    }
    list(keep = keep & !is.na(keep), error = NULL)
}

# Where the p cutoff falls on the y axis after the module's Y adjustments.
.volcano_cutoff_y <- function(p_cutoff, column, adjustment, adj.fxn) {
    column <- adjusted_values(column, NULL, adj.fxn)
    y <- adjusted_values(-log10(p_cutoff), NULL, adj.fxn)
    if (!is.numeric(y) || !is.numeric(column)) {
        return(NULL)
    }
    column <- column[is.finite(column)]
    if (identical(adjustment, "z-score")) {
        y <- (y - mean(column)) / stats::sd(column)
    } else if (identical(adjustment, "relative.to.max")) {
        y <- y / max(column)
    }
    if (is.finite(y)) y
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    defaults <- .volcano_defaults(defaults)
    fc_cutoff <- get_default(defaults, "fc_cutoff", 1, is.numeric)
    p_cutoff <- get_default(defaults, "p_cutoff", 0.05, is.numeric)
    # The grid cell class lets hide.inputs hide these like the base controls.
    cell <- function(...) div(class = "vizmodules-input-cell", ...)

    tagList(
        cell(numericInput(ns("fc_cutoff"), "|log2FC| cutoff", value = fc_cutoff, min = 0, step = 0.1)),
        cell(numericInput(ns("p_cutoff"), "padj cutoff", value = p_cutoff, min = 0, max = 1, step = 0.01)),
        cell(
            textInput(ns("row_filter"), "Row filter (Enter to apply)",
                value = get_default(defaults, "row_filter", "", is.character),
                placeholder = "e.g. abs(log2FC) > 0.5", updateOn = "blur"
            )
        ),
        dittoViz_scatterPlotInputsUI(id, .volcano_prepare(data, fc_cutoff, p_cutoff), defaults = defaults)
    )
}

volcanoOutputUI <- function(id) {
    dittoViz_scatterPlotOutputUI(id)
}

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))
    defaults <- .volcano_defaults(defaults)

    classified <- moduleServer(id, function(input, output, session) {
        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = get_default(defaults, "fc_cutoff", 1, is.numeric))
            updateNumericInput(session, "p_cutoff", value = get_default(defaults, "p_cutoff", 0.05, is.numeric))
            updateTextInput(session, "row_filter", value = get_default(defaults, "row_filter", "", is.character))
        })

        reactive({
            # Follows the base module's Auto Update switch and Update button.
            isolate_fn <- setup_auto_update_logic(input)
            df <- req(data())
            fc_cutoff <- isolate_fn(input$fc_cutoff)
            p_cutoff <- isolate_fn(input$p_cutoff)
            row_filter <- isolate_fn(input$row_filter)
            validate(
                need(all(c("gene", "log2FC", "padj") %in% names(df)), "Data needs columns gene, log2FC, and padj."),
                need(isTRUE(fc_cutoff >= 0), "The |log2FC| cutoff must be 0 or more."),
                need(isTRUE(p_cutoff > 0 && p_cutoff <= 1), "The padj cutoff must be above 0 and at most 1.")
            )
            df <- .volcano_prepare(df, fc_cutoff, p_cutoff)
            result <- .volcano_filter(row_filter, df)
            if (!is.null(result$error)) {
                showNotification(paste("Showing all rows.", result$error), type = "warning", session = session)
            }
            df[result$keep, , drop = FALSE]
        })
    })

    add_cutoff_label <- function(fig, input, isolate_fn) {
        if (!identical(isolate_fn(input$y.by), .volcano_y)) {
            return(fig)
        }
        # Readable title for the computed column, on plain and faceted plots.
        if (identical(fig$x$layout$yaxis$title$text, .volcano_y)) {
            fig$x$layout$yaxis$title$text <- "-log10(padj)"
        }
        fig$x$layout$annotations <- lapply(fig$x$layout$annotations, function(a) {
            if (identical(a$text, .volcano_y)) a$text <- "-log10(padj)"
            a
        })

        p_cutoff <- isolate_fn(input$p_cutoff)
        y <- .volcano_cutoff_y(
            p_cutoff, classified()[[.volcano_y]],
            isolate_fn(input$y.adjustment), isolate_fn(input$y.adj.fxn)
        )
        if (is.null(y)) {
            return(fig)
        }
        # Widen the axis if the cutoff lies beyond every point.
        range <- fig$x$layout$yaxis$range
        if (length(range) == 2 && y > range[[2]]) {
            fig$x$layout$yaxis$range <- c(range[[1]], y + 0.05 * (y - range[[1]]))
        }
        fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
            text = paste("padj =", format(p_cutoff, digits = 15)), showarrow = FALSE,
            xref = "paper", x = 1, xanchor = "right",
            yref = "y", y = y, yanchor = "bottom"
        )))
        fig
    }

    dittoViz_scatterPlotServer(
        id, classified,
        defaults = defaults,
        hide.inputs = hide.inputs,
        hide.tabs = hide.tabs,
        fig.fn = add_cutoff_label
    )
}
