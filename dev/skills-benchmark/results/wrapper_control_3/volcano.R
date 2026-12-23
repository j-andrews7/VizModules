# Volcano plot module wrapping the VizModules dittoViz scatter plot module.
# Data needs the columns gene, log2FC, and padj. The app UI must call shinyjs::useShinyjs().

library(shiny)
library(VizModules)

.volcano_defaults <- function(defaults = NULL) {
    base <- list(
        x.by = "log2FC",
        y.by = "neg_log10_padj",
        color.by = "regulation",
        annotate.by = "gene",
        hover.data = c("gene", "log2FC", "adj_p", "regulation"),
        color.panel = c(Up = "#D55E00", Down = "#0072B2", NS = "#999999"),
        fc_cutoff = 1,
        p_cutoff = 0.05,
        row_filter = ""
    )
    out <- utils::modifyList(base, as.list(defaults))
    # A partial color.panel from the app keeps the remaining class colors.
    if (is.character(out$color.panel)) {
        out$color.panel <- c(out$color.panel, base$color.panel[setdiff(names(base$color.panel), names(out$color.panel))])
    }
    out
}

.volcano_value <- function(x) if (is.reactive(x)) isolate(x()) else x

.volcano_prepare <- function(df, fc_cutoff, p_cutoff) {
    df <- as.data.frame(df)
    df <- df[is.finite(df$log2FC) & !is.na(df$padj), , drop = FALSE]
    # padj of 0 would give an infinite y value.
    floor_p <- min(df$padj[df$padj > 0], 1)
    df$neg_log10_padj <- -log10(pmax(df$padj, floor_p))
    significant <- df$padj < p_cutoff
    regulation <- rep("NS", nrow(df))
    regulation[significant & df$log2FC > fc_cutoff] <- "Up"
    regulation[significant & df$log2FC < -fc_cutoff] <- "Down"
    df$regulation <- factor(regulation, levels = c("Up", "Down", "NS"))
    # Text copy for hover, because the module's hover rounding shows small padj as 0.
    df$adj_p <- sprintf("%.3g", df$padj)
    df
}

# Returns list(keep = logical or NULL, error = message or NULL).
.volcano_filter <- function(text, df) {
    if (is.null(text) || !nzchar(trimws(text))) {
        return(list())
    }
    if (nchar(text) > 500) {
        return(list(error = "Filter is longer than 500 characters."))
    }
    message <- "Filter could not be evaluated."
    keep <- tryCatch(
        {
            # safe_eval_filter() allows these, but they can exhaust memory or CPU on a public server.
            parsed <- tryCatch(parse(text = text), error = function(e) NULL)
            if (any(c(":", "grepl") %in% all.names(parsed))) {
                stop("':' and grepl() are not allowed.")
            }
            withCallingHandlers(
                safe_eval_filter(text, df),
                warning = function(w) {
                    message <<- conditionMessage(w)
                    invokeRestart("muffleWarning")
                }
            )
        },
        error = function(e) {
            message <<- conditionMessage(e)
            NULL
        }
    )
    if (is.null(keep)) list(error = message) else list(keep = keep)
}

# Position of the p cutoff on the y axis as drawn, following the module's Y adjustments.
.volcano_cut_position <- function(p_cutoff, y, adjustment, adj.fxn) {
    values <- adjusted_values(c(-log10(p_cutoff), y), NULL, if (nzchar(adj.fxn)) adj.fxn)
    if (!is.numeric(values)) {
        return(NULL)
    }
    at <- values[1]
    ref <- values[-1][is.finite(values[-1])]
    if (identical(adjustment, "z-score")) at <- (at - mean(ref)) / stats::sd(ref)
    if (identical(adjustment, "relative.to.max")) at <- at / max(ref)
    if (is.finite(at)) at
}

.volcano_decorate <- function(fig, df, p_cutoff, y.by, adjustment, adj.fxn, faceted) {
    if (!identical(y.by, "neg_log10_padj")) {
        return(fig)
    }
    adjustment <- if (is.null(adjustment)) "" else adjustment
    adj.fxn <- if (is.null(adj.fxn)) "" else adj.fxn

    old_title <- adjusted_axis_label(y.by, adjustment, adj.fxn)
    new_title <- adjusted_axis_label("-log10(padj)", adjustment, adj.fxn)
    if (identical(fig$x$layout$yaxis$title$text, old_title)) {
        fig$x$layout$yaxis$title$text <- new_title
    }
    # Faceted plots hold the axis title in an annotation.
    fig$x$layout$annotations <- lapply(fig$x$layout$annotations, function(a) {
        if (identical(a$text, old_title)) a$text <- new_title
        a
    })

    at <- .volcano_cut_position(p_cutoff, df$neg_log10_padj, adjustment, adj.fxn)
    if (is.null(at)) {
        return(fig)
    }
    # Without facets, other y axes belong to marginal plots.
    axes <- if (faceted) grep("^yaxis[0-9]*$", names(fig$x$layout), value = TRUE) else "yaxis"
    for (axis in axes) {
        range <- fig$x$layout[[axis]]$range
        # Widen the axis when the cutoff falls outside the data.
        if (is.numeric(range) && length(range) == 2 && range[2] > range[1]) {
            span <- range[2] - range[1]
            if (at > range[2] - 0.05 * span) range[2] <- at + 0.07 * span
            if (at < range[1]) range[1] <- at - 0.02 * span
            fig$x$layout[[axis]]$range <- range
        }
        fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
            text = paste("padj =", format(p_cutoff, digits = 15)), showarrow = FALSE,
            xref = "paper", x = 1, xanchor = "right",
            yref = sub("axis", "", axis), y = at, yanchor = "bottom"
        )))
    }
    fig
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    defaults <- .volcano_defaults(defaults)
    fc <- .volcano_value(defaults$fc_cutoff)
    p <- .volcano_value(defaults$p_cutoff)
    tagList(
        numericInput(ns("fc_cutoff"), "|log2FC| cutoff", value = fc, min = 0, step = 0.25),
        numericInput(ns("p_cutoff"), "padj cutoff", value = p, min = 0, max = 1, step = 0.01),
        textInput(ns("row_filter"), "Row filter (press Enter to apply)",
            value = .volcano_value(defaults$row_filter),
            placeholder = "e.g. abs(log2FC) > 0.5", updateOn = "blur"
        ),
        dittoViz_scatterPlotInputsUI(id, .volcano_prepare(data, fc, p), defaults = defaults)
    )
}

volcanoOutputUI <- function(id) {
    dittoViz_scatterPlotOutputUI(id)
}

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))
    defaults <- .volcano_defaults(defaults)

    state <- moduleServer(id, function(input, output, session) {
        # Both respect the base module's Auto Update switch.
        cutoffs <- reactive({
            isolate_fn <- setup_auto_update_logic(input)
            fc <- isolate_fn(input$fc_cutoff)
            p <- isolate_fn(input$p_cutoff)
            # A half-typed or out-of-range value leaves the current plot in place.
            req(isTRUE(fc >= 0), isTRUE(p > 0 && p <= 1), cancelOutput = TRUE)
            list(fc = fc, p = p)
        })
        filter_text <- reactive({
            isolate_fn <- setup_auto_update_logic(input)
            isolate_fn(input$row_filter)
        })

        shown <- reactive({
            df <- req(data())
            validate(need(
                all(c("gene", "log2FC", "padj") %in% names(df)),
                "Data needs the columns gene, log2FC, and padj."
            ))
            df <- .volcano_prepare(df, cutoffs()$fc, cutoffs()$p)
            result <- .volcano_filter(filter_text(), df)
            note <- session$ns("row_filter_error")
            if (is.null(result$error)) {
                removeNotification(note)
            } else {
                showNotification(paste("Showing all rows.", result$error), id = note, type = "warning")
            }
            if (is.null(result$keep)) df else df[which(result$keep), , drop = FALSE]
        })

        # updateTextInput() does not reach the server for a blur-updated input.
        set_filter <- function(value) {
            shinyjs::runjs(sprintf(
                "$('#%s').val(%s).trigger('blur');",
                session$ns("row_filter"), jsonlite::toJSON(value, auto_unbox = TRUE)
            ))
        }
        if (is.reactive(defaults$row_filter)) {
            observeEvent(defaults$row_filter(), set_filter(defaults$row_filter()), ignoreInit = TRUE)
        }

        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = .volcano_value(defaults$fc_cutoff))
            updateNumericInput(session, "p_cutoff", value = .volcano_value(defaults$p_cutoff))
            set_filter(.volcano_value(defaults$row_filter))
        })

        list(data = shown, cutoffs = cutoffs)
    })

    dittoViz_scatterPlotServer(
        id, state$data,
        defaults = defaults,
        hide.inputs = hide.inputs,
        hide.tabs = hide.tabs,
        fig.fn = function(fig, input, isolate_fn) {
            # A cutoff change also changes the data reactive, which triggers this redraw.
            .volcano_decorate(fig,
                df = isolate(state$data()),
                p_cutoff = isolate(state$cutoffs())$p,
                y.by = isolate_fn(input$y.by),
                adjustment = isolate_fn(input$y.adjustment),
                adj.fxn = isolate_fn(input$y.adj.fxn),
                faceted = any(nzchar(isolate_fn(input$split.by)))
            )
        }
    )
}
