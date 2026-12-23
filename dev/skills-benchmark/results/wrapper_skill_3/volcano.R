# Volcano plot module built on VizModules' dittoViz_scatterPlot module.
# `data` needs columns gene (character), log2FC and padj (numeric). The module adds
# `-log10(padj)` and `class` (Up, Down, NS), replacing any columns with those names.
# The app's UI must call shinyjs::useShinyjs() for hide.inputs and hide.tabs to work.

library(shiny)
library(VizModules)

.volcano_y <- "-log10(padj)"
.volcano_colors <- c(Up = "#D55E00", Down = "#0072B2", NS = "#999999")

.valid_fc <- function(x) is.numeric(x) && length(x) == 1 && is.finite(x) && x >= 0
.valid_p <- function(x) is.numeric(x) && length(x) == 1 && is.finite(x) && x > 0 && x <= 1

.volcano_start <- function(defaults) {
    list(
        fc = as.numeric(get_default(defaults, "fc_cutoff", 1, .valid_fc)),
        p = as.numeric(get_default(defaults, "p_cutoff", 0.05, .valid_p)),
        filter = get_default(defaults, "row_filter", "", is.character)
    )
}

.volcano_defaults <- function(defaults) {
    utils::modifyList(list(
        x.by = "log2FC", y.by = .volcano_y, color.by = "class", color.panel = .volcano_colors,
        annotate.by = "gene", hover.data = c("gene", "log2FC", "padj", "class")
    ), as.list(defaults))
}

.volcano_prepare <- function(df, fc_cutoff, p_cutoff) {
    df <- df[!is.na(df$log2FC) & !is.na(df$padj), , drop = FALSE]
    # padj == 0 is drawn at the smallest nonzero padj, since -log10(0) is infinite.
    smallest <- min(df$padj[df$padj > 0], Inf)
    if (!is.finite(smallest)) smallest <- .Machine$double.xmin
    df[[.volcano_y]] <- -log10(pmax(df$padj, smallest))
    significant <- df$padj < p_cutoff
    class <- rep("NS", nrow(df))
    class[significant & df$log2FC > fc_cutoff] <- "Up"
    class[significant & df$log2FC < -fc_cutoff] <- "Down"
    # All levels are kept so that users' colors survive when a class is empty.
    df$class <- factor(class, levels = names(.volcano_colors))
    df
}

# Returns list(keep = <logical>) or list(problem = <message>).
.volcano_rows <- function(df, text) {
    if (!nzchar(text)) return(list(keep = rep(TRUE, nrow(df))))
    if (nchar(text) > 500) return(list(problem = "The filter is longer than 500 characters."))
    # safe_eval_filter() allows `:`, which can exhaust memory (e.g. 1:1e10).
    parsed <- tryCatch(parse(text = text), error = function(e) NULL)
    if (":" %in% all.names(parsed)) return(list(problem = "The ':' operator is not allowed."))
    problem <- "The filter could not be applied."
    keep <- tryCatch(
        withCallingHandlers(safe_eval_filter(text, df), warning = function(w) {
            problem <<- conditionMessage(w)
            invokeRestart("muffleWarning")
        }),
        error = function(e) NULL
    )
    if (is.null(keep)) list(problem = problem) else list(keep = keep & !is.na(keep))
}

.volcano_label <- function(fig, p_cutoff, split) {
    y <- -log10(p_cutoff)
    panels <- list(c("x", "y"))
    if (split) {
        panels <- unique(lapply(fig$x$data, function(trace) {
            c(if (is.null(trace$xaxis)) "x" else trace$xaxis,
              if (is.null(trace$yaxis)) "y" else trace$yaxis)
        }))
    }
    for (panel in panels) {
        # A cutoff above every point would otherwise put the label outside the axis.
        axis <- sub("^y", "yaxis", panel[2])
        range <- fig$x$layout[[axis]]$range
        if (length(range) == 2 && range[[2]] > range[[1]] && y * 1.08 > range[[2]]) {
            fig$x$layout[[axis]]$range <- c(range[[1]], y * 1.08)
        }
        fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
            text = paste("padj =", format(p_cutoff)), showarrow = FALSE,
            xref = paste(panel[1], "domain"), x = 1, xanchor = "right",
            yref = panel[2], y = y, yanchor = "bottom"
        )))
    }
    fig
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    start <- .volcano_start(defaults)
    # The cell class lets hide.inputs hide these like the base module's inputs.
    cell <- function(...) div(class = "vizmodules-input-cell", ...)
    tagList(
        cell(numericInput(ns("fc_cutoff"), "|log2FC| cutoff", start$fc, min = 0, step = 0.1)),
        cell(numericInput(ns("p_cutoff"), "padj cutoff", start$p, min = 0, max = 1, step = 0.01)),
        cell(
            textInput(ns("row_filter"), "Row filter", start$filter, placeholder = "abs(log2FC) > 0.5"),
            div(class = "text-danger", textOutput(ns("row_filter_message")))
        ),
        dittoViz_scatterPlotInputsUI(id, .volcano_prepare(data, start$fc, start$p),
            defaults = .volcano_defaults(defaults))
    )
}

volcanoOutputUI <- function(id) dittoViz_scatterPlotOutputUI(id)

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))

    state <- moduleServer(id, function(input, output, session) {
        start <- .volcano_start(defaults)

        # Holds the last valid cutoffs, so a half-typed number leaves the plot as it was.
        cutoffs <- reactiveVal(start[c("fc", "p")])
        observe({
            current <- isolate(cutoffs())
            if (.valid_fc(input$fc_cutoff)) current$fc <- as.numeric(input$fc_cutoff)
            if (.valid_p(input$p_cutoff)) current$p <- as.numeric(input$p_cutoff)
            cutoffs(current)
        }, priority = 1002)

        classified <- reactive({
            df <- req(data())
            validate(need(
                all(c("gene", "log2FC", "padj") %in% names(df)) &&
                    is.numeric(df$log2FC) && is.numeric(df$padj),
                "Data needs a gene column and numeric log2FC and padj columns."
            ))
            .volcano_prepare(df, cutoffs()$fc, cutoffs()$p)
        })

        # Only a usable filter is applied, so invalid or unfinished text does not redraw the plot.
        query <- debounce(reactive(input$row_filter), 700)
        applied <- reactiveVal(trimws(start$filter))
        problem <- reactiveVal("")
        observe({
            text <- if (is.null(query())) trimws(start$filter) else trimws(query())
            result <- .volcano_rows(classified(), text)
            if (is.null(result$problem)) {
                applied(text)
                problem("")
            } else {
                problem(paste("Filter not applied.", result$problem))
            }
        }, priority = 1001)
        output$row_filter_message <- renderText(problem())

        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = start$fc)
            updateNumericInput(session, "p_cutoff", value = start$p)
            updateTextInput(session, "row_filter", value = start$filter)
        })

        plot_data <- reactive({
            df <- classified()
            keep <- .volcano_rows(df, applied())$keep
            if (is.null(keep)) df else df[keep, , drop = FALSE]
        })

        list(data = plot_data, cutoffs = cutoffs)
    })

    add_label <- function(fig, input, isolate_fn) {
        # The label's height is only meaningful on an untransformed -log10(padj) axis.
        if (!identical(isolate_fn(input$y.by), .volcano_y) ||
            nz_value(isolate_fn(input$y.adjustment)) || nz_value(isolate_fn(input$y.adj.fxn))) {
            return(fig)
        }
        split <- isolate_fn(input$split.by)
        .volcano_label(fig, isolate_fn(state$cutoffs())$p, any(nzchar(split)))
    }

    dittoViz_scatterPlotServer(id, state$data, defaults = .volcano_defaults(defaults),
        hide.inputs = hide.inputs, hide.tabs = hide.tabs, fig.fn = add_label)
}
