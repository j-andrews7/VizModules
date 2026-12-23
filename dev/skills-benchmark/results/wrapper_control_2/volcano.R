# Volcano plot module built on the VizModules scatter plot module.
# `data` needs the columns gene, log2FC, and padj. Rows with a missing log2FC or padj are not plotted.
# The app's UI must call shinyjs::useShinyjs() for hide.inputs and hide.tabs to take effect.

library(shiny)
library(VizModules)

.volcano_y <- "neg_log10_padj"
.volcano_colors <- c(Up = "#D55E00", Down = "#0072B2", NS = "#999999")
.volcano_filter_max_chars <- 200

.volcano_defaults <- function(defaults) {
    base <- list(
        fc_cutoff = 1,
        p_cutoff = 0.05,
        row_filter = "",
        x.by = "log2FC",
        y.by = .volcano_y,
        color.by = "significance",
        color.panel = .volcano_colors,
        annotate.by = "gene",
        hover.data = c("gene", "log2FC", "padj", "significance")
    )
    out <- c(defaults, base[setdiff(names(base), names(defaults))])
    # A partial color.panel from the app keeps the volcano colors for the other classes.
    if (is.character(out$color.panel)) {
        out$color.panel <- c(out$color.panel, .volcano_colors[setdiff(names(.volcano_colors), names(out$color.panel))])
    }
    out
}

.volcano_is_number <- function(x) is.numeric(x) && length(x) == 1 && is.finite(x)

.volcano_columns <- function(df, fc, p) {
    df <- as.data.frame(df)
    df <- df[is.finite(df$log2FC) & !is.na(df$padj), , drop = FALSE]
    # padj can underflow to 0; draw those genes at the smallest nonzero value instead of Inf.
    positive <- df$padj[df$padj > 0]
    floor_p <- if (length(positive)) min(positive) else .Machine$double.xmin
    df[[.volcano_y]] <- -log10(pmax(df$padj, floor_p))
    class <- rep("NS", nrow(df))
    class[df$padj < p & df$log2FC > fc] <- "Up"
    class[df$padj < p & df$log2FC < -fc] <- "Down"
    df$significance <- factor(class, levels = names(.volcano_colors))
    df
}

# Returns the rows to keep, plus a message when the expression is rejected (all rows are then kept).
.volcano_filter <- function(text, df) {
    all_rows <- function(message = "") list(keep = rep(TRUE, nrow(df)), message = message)
    if (!is.character(text) || length(text) != 1 || is.na(text) || !nzchar(trimws(text))) {
        return(all_rows())
    }
    reject <- function(reason) all_rows(paste("Filter not applied:", reason))
    if (nchar(text) > .volcano_filter_max_chars) {
        return(reject(paste("use at most", .volcano_filter_max_chars, "characters.")))
    }
    parsed <- tryCatch(parse(text = text, keep.source = FALSE), error = function(e) NULL)
    if (is.null(parsed)) {
        return(reject("the expression is incomplete or not valid R."))
    }
    # safe_eval_filter() allows these, but `:` can exhaust memory and a regex can stall or crash R.
    if (any(c(":", "grepl") %in% all.names(parsed))) {
        return(reject("`:` and `grepl` are not available. Try %in%, startsWith(), or endsWith()."))
    }
    keep <- tryCatch(safe_eval_filter(text, df), warning = function(w) conditionMessage(w))
    if (!is.logical(keep)) {
        return(reject(if (is.character(keep)) keep else "the expression could not be evaluated."))
    }
    list(keep = keep %in% TRUE, message = "")
}

# Where the p-value cutoff falls on the drawn axis, following the module's axis adjustments.
.volcano_cutoff_position <- function(values, p, adjustment, adj.fxn) {
    adj.fxn <- blank_to_null(adj.fxn)
    at <- suppressWarnings(adjusted_values(-log10(p), NULL, adj.fxn))
    values <- suppressWarnings(adjusted_values(values, NULL, adj.fxn))
    if (!is.numeric(at) || !is.numeric(values)) {
        return(NULL)
    }
    values <- values[is.finite(values)]
    if (identical(adjustment, "z-score")) {
        at <- (at - mean(values)) / stats::sd(values)
    } else if (identical(adjustment, "relative.to.max")) {
        at <- at / max(values)
    }
    if (.volcano_is_number(at)) at
}

# Shows the computed column as -log10(padj) in axis titles, which are annotations on faceted plots.
.volcano_axis_titles <- function(fig) {
    relabel <- function(text) gsub(.volcano_y, "-log10(padj)", text, fixed = TRUE)
    for (name in c("xaxis", "yaxis")) {
        if (is.character(fig$x$layout[[name]]$title$text)) {
            fig$x$layout[[name]]$title$text <- relabel(fig$x$layout[[name]]$title$text)
        }
    }
    fig$x$layout$annotations <- lapply(fig$x$layout$annotations, function(a) {
        if (identical(a$annotationType, "axis")) a$text <- relabel(a$text)
        a
    })
    fig
}

.volcano_label <- function(fig, input, isolate_fn, df, p) {
    axis <- if (identical(isolate_fn(input$y.by), .volcano_y)) {
        "y"
    } else if (identical(isolate_fn(input$x.by), .volcano_y)) {
        "x"
    } else {
        return(fig)
    }
    at <- .volcano_cutoff_position(
        df[[.volcano_y]], p,
        isolate_fn(input[[paste0(axis, ".adjustment")]]),
        isolate_fn(input[[paste0(axis, ".adj.fxn")]])
    )
    if (is.null(at)) {
        return(fig)
    }

    # One label per facet panel. Without facets, extra axes belong to marginal plots.
    panels <- list(c("x", "y"))
    if (any(nzchar(isolate_fn(input$split.by)))) {
        panels <- unique(lapply(fig$x$data, function(trace) c(trace$xaxis %||% "x", trace$yaxis %||% "y")))
    }
    for (panel in panels) {
        label <- list(text = paste("padj =", format(p)), showarrow = FALSE)
        label <- c(label, if (axis == "y") {
            list(xref = paste(panel[1], "domain"), x = 1, xanchor = "right", yref = panel[2], y = at, yanchor = "bottom")
        } else {
            list(xref = panel[1], x = at, xanchor = "left", yref = paste(panel[2], "domain"), y = 1, yanchor = "top")
        })
        fig$x$layout$annotations <- c(fig$x$layout$annotations, list(label))

        # Widen the axis if a row filter left the cutoff outside the plotted range.
        name <- sub("^([xy])", "\\1axis", panel[if (axis == "y") 2 else 1])
        range <- unlist(fig$x$layout[[name]]$range)
        if (is.numeric(range) && length(range) == 2 && (at < range[1] || at > range[2])) {
            pad <- 0.08 * diff(range(c(range, at)))
            fig$x$layout[[name]]$range <- range(c(range, at - pad, at + pad))
        }
    }
    fig
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    defaults <- .volcano_defaults(defaults)
    fc <- get_default(defaults, "fc_cutoff", 1, .volcano_is_number)
    p <- get_default(defaults, "p_cutoff", 0.05, .volcano_is_number)

    tagList(
        organize_inputs(tagList(
            numericInput(ns("fc_cutoff"), "|log2FC| cutoff", value = fc, min = 0, step = 0.25),
            numericInput(ns("p_cutoff"), "padj cutoff", value = p, min = 0, max = 1, step = 0.01),
            div(
                textInput(ns("row_filter"), "Row filter",
                    value = get_default(defaults, "row_filter", "", is.character),
                    placeholder = "e.g. abs(log2FC) > 0.5"
                ),
                div(class = "text-danger", textOutput(ns("row_filter_message")))
            )
        ), columns = 2),
        dittoViz_scatterPlotInputsUI(id, .volcano_columns(data, fc, p), defaults = defaults)
    )
}

volcanoOutputUI <- function(id) {
    dittoViz_scatterPlotOutputUI(id)
}

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))
    defaults <- .volcano_defaults(defaults)

    state <- moduleServer(id, function(input, output, session) {
        # Debounced so that typing does not redraw the plot on every keystroke.
        typed <- debounce(reactive(list(
            fc = input$fc_cutoff, p = input$p_cutoff, filter = input$row_filter
        )), 700)

        # Follows the module's Auto Update switch and Update button.
        settings <- reactive({
            isolate_fn <- setup_auto_update_logic(input)
            isolate_fn(typed())
        })

        cutoffs <- reactive({
            s <- settings()
            validate(
                need(.volcano_is_number(s$fc) && s$fc >= 0, "The log2FC cutoff must be 0 or more."),
                need(.volcano_is_number(s$p) && s$p > 0 && s$p <= 1, "The padj cutoff must be above 0 and at most 1.")
            )
            s
        })

        rows <- reactive({
            raw <- req(data())
            missing <- setdiff(c("gene", "log2FC", "padj"), names(raw))
            validate(need(length(missing) == 0, paste("Missing columns:", paste(missing, collapse = ", "))))
            df <- .volcano_columns(raw, cutoffs()$fc, cutoffs()$p)
            filter <- .volcano_filter(cutoffs()$filter, df)
            list(data = df[filter$keep, , drop = FALSE], message = filter$message)
        })

        output$row_filter_message <- renderText(rows()$message)

        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = get_default(defaults, "fc_cutoff", 1, .volcano_is_number))
            updateNumericInput(session, "p_cutoff", value = get_default(defaults, "p_cutoff", 0.05, .volcano_is_number))
            updateTextInput(session, "row_filter", value = get_default(defaults, "row_filter", "", is.character))
        })

        list(data = reactive(rows()$data), cutoffs = cutoffs)
    })

    dittoViz_scatterPlotServer(
        id, state$data,
        defaults = defaults,
        hide.inputs = hide.inputs,
        hide.tabs = hide.tabs,
        fig.fn = function(fig, input, isolate_fn) {
            fig <- .volcano_label(fig, input, isolate_fn, state$data(), state$cutoffs()$p)
            .volcano_axis_titles(fig)
        }
    )
}
