# Volcano plot module built on VizModules::dittoViz_scatterPlot.
# The app's UI must call shinyjs::useShinyjs() for hide.inputs to work.
library(shiny)
library(VizModules)

.volcano_colors <- c(Up = "#D55E00", Down = "#0072B2", NS = "#999999")

.volcano_defaults <- function(defaults) {
    utils::modifyList(
        list(
            x.by = "log2FC", y.by = "neg_log10_padj", color.by = "class",
            color.panel = .volcano_colors, annotate.by = "gene",
            fc_cutoff = 1, p_cutoff = 0.05, row_filter = ""
        ),
        as.list(defaults)
    )
}

.volcano_valid_cutoffs <- function(fc, p) {
    is.numeric(fc) && length(fc) == 1 && is.finite(fc) && fc >= 0 &&
        is.numeric(p) && length(p) == 1 && is.finite(p) && p > 0 && p <= 1
}

.volcano_prepare <- function(data, fc, p) {
    data <- as.data.frame(data)
    validate(
        need(all(c("gene", "log2FC", "padj") %in% names(data)), "Data needs columns gene, log2FC, and padj."),
        need(is.numeric(data$log2FC) && is.numeric(data$padj), "log2FC and padj must be numeric.")
    )
    # padj == 0 is drawn at the smallest non-zero padj rather than at infinity.
    positive <- data$padj[which(data$padj > 0)]
    smallest <- if (length(positive)) min(positive) else .Machine$double.xmin
    data$neg_log10_padj <- -log10(pmax(data$padj, smallest))

    passes <- !is.na(data$padj) & data$padj < p & !is.na(data$log2FC)
    direction <- rep("NS", nrow(data))
    direction[passes & data$log2FC > fc] <- "Up"
    direction[passes & data$log2FC < -fc] <- "Down"
    data$class <- factor(direction, levels = names(.volcano_colors))
    data
}

# safe_eval_filter() blocks arbitrary code. The extra limits block expressions that
# can exhaust memory (`:`) or CPU (user-supplied regular expressions).
.volcano_filter <- function(text, data) {
    fail <- function(message) list(data = data, error = message)
    if (!is.character(text) || length(text) != 1 || !nzchar(trimws(text))) {
        return(list(data = data, error = NULL))
    }
    if (nchar(text) > 200) {
        return(fail("The filter is limited to 200 characters."))
    }
    parsed <- tryCatch(parse(text = text, keep.source = FALSE), error = function(e) NULL)
    if (length(parsed) != 1) {
        return(fail("The filter is not a single complete expression."))
    }
    blocked <- intersect(all.names(parsed), c(":", "grepl", "trimws"))
    if (length(blocked)) {
        return(fail(paste("Not allowed in a filter:", paste(blocked, collapse = ", "))))
    }

    problem <- "The filter could not be evaluated."
    keep <- tryCatch(
        withCallingHandlers(
            safe_eval_filter(text, data),
            warning = function(w) {
                problem <<- conditionMessage(w)
                invokeRestart("muffleWarning")
            }
        ),
        error = function(e) NULL
    )
    if (is.null(keep)) {
        return(fail(problem))
    }
    list(data = data[which(keep), , drop = FALSE], error = NULL)
}

# Position of the p cutoff after any Y adjustment chosen on the Adjustments tab.
.volcano_cutoff_y <- function(values, p, adjustment, adj.fxn) {
    y <- -log10(p)
    if (nz_value(adj.fxn)) {
        values <- adjusted_values(values, adj.fxn = adj.fxn)
        y <- adjusted_values(y, adj.fxn = adj.fxn)
    }
    values <- if (is.numeric(values)) values[is.finite(values)]
    if (identical(adjustment, "z-score")) {
        y <- (y - mean(values)) / stats::sd(values)
    } else if (identical(adjustment, "relative.to.max")) {
        y <- y / max(values)
    }
    if (is.numeric(y) && is.finite(y)) y
}

.volcano_decorate <- function(fig, y, p, faceted) {
    rename <- function(text) {
        if (is.character(text)) gsub("neg_log10_padj", "-log10(padj)", text, fixed = TRUE) else text
    }
    fig$x$layout$yaxis$title$text <- rename(fig$x$layout$yaxis$title$text)
    fig$x$layout$annotations <- lapply(fig$x$layout$annotations, function(a) {
        a$text <- rename(a$text)
        a
    })
    if (is.null(y)) {
        return(fig)
    }

    # Widen the Y range if the cutoff lies outside the data.
    axes <- if (faceted) grep("^yaxis[0-9]*$", names(fig$x$layout), value = TRUE) else "yaxis"
    for (axis in axes) {
        limits <- fig$x$layout[[axis]]$range
        if (length(limits) == 2) {
            limits <- unlist(limits)
            pad <- 0.08 * diff(limits)
            if (y < limits[1]) limits[1] <- y - pad
            if (y > limits[2] - pad) limits[2] <- y + pad
            fig$x$layout[[axis]]$range <- limits
        }
    }

    right <- fig$x$layout$xaxis$domain[[2]]
    if (is.null(right)) right <- 1
    fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
        text = paste("padj =", format(p)), showarrow = FALSE,
        xref = "paper", x = right, xanchor = "right",
        yref = "y", y = y, yanchor = "bottom"
    )))
    fig
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    defaults <- .volcano_defaults(defaults)
    cutoff <- function(key, fallback) get_default(defaults, key, fallback, is.numeric)
    fc <- cutoff("fc_cutoff", 1)
    p <- cutoff("p_cutoff", 0.05)

    tagList(
        # Grid cells let hide.inputs hide these like any base control.
        organize_inputs(tagList(
            numericInput(ns("fc_cutoff"), "|log2FC| cutoff", value = fc, min = 0, step = 0.25),
            numericInput(ns("p_cutoff"), "padj cutoff", value = p, min = 0, max = 1, step = 0.01)
        ), columns = 2),
        organize_inputs(tagList(
            textInput(ns("row_filter"), "Row filter (press Enter to apply)",
                value = get_default(defaults, "row_filter", "", is.character),
                width = "100%", placeholder = "e.g. abs(log2FC) > 0.5", updateOn = "blur"
            )
        ), columns = 1),
        uiOutput(ns("volcano_status")),
        dittoViz_scatterPlotInputsUI(id, .volcano_prepare(data, fc, p), defaults = defaults)
    )
}

volcanoOutputUI <- function(id) {
    dittoViz_scatterPlotOutputUI(id)
}

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))
    defaults <- .volcano_defaults(defaults)
    controls <- NULL
    volcano <- NULL

    moduleServer(id, function(input, output, session) {
        # Follows the base module's Auto Update switch and Update button.
        controls <<- reactive({
            live <- !isFALSE(input$auto.update)
            if (!live) input$update
            read <- if (live) identity else isolate
            list(fc = read(input$fc_cutoff), p = read(input$p_cutoff), filter = read(input$row_filter))
        })

        volcano <<- reactive({
            now <- controls()
            # An invalid or half-typed cutoff keeps the previous plot.
            req(.volcano_valid_cutoffs(now$fc, now$p), cancelOutput = TRUE)
            .volcano_filter(now$filter, .volcano_prepare(req(data()), now$fc, now$p))
        })

        output$volcano_status <- renderUI({
            now <- controls()
            if (!.volcano_valid_cutoffs(now$fc, now$p)) {
                return(helpText("Cutoffs need |log2FC| >= 0 and 0 < padj <= 1. The plot was not updated."))
            }
            result <- volcano()
            if (!is.null(result$error)) {
                return(div(class = "text-danger", paste("Filter not applied.", result$error)))
            }
            if (nzchar(trimws(now$filter))) {
                helpText(paste("Filter keeps", nrow(result$data), "rows."))
            }
        })

        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = get_default(defaults, "fc_cutoff", 1, is.numeric))
            updateNumericInput(session, "p_cutoff", value = get_default(defaults, "p_cutoff", 0.05, is.numeric))
            updateTextInput(session, "row_filter", value = get_default(defaults, "row_filter", "", is.character))
        })
    })

    # Called outside moduleServer() so that it shares this id's namespace.
    dittoViz_scatterPlotServer(
        id,
        data = reactive(volcano()$data),
        defaults = defaults,
        hide.inputs = hide.inputs,
        hide.tabs = hide.tabs,
        fig.fn = function(fig, input, isolate_fn) {
            p <- controls()$p
            y <- if (identical(isolate_fn(input$y.by), "neg_log10_padj")) {
                .volcano_cutoff_y(
                    volcano()$data$neg_log10_padj, p,
                    isolate_fn(input$y.adjustment), isolate_fn(input$y.adj.fxn)
                )
            }
            .volcano_decorate(fig, y, p, faceted = any(nzchar(isolate_fn(input$split.by))))
        }
    )
}
