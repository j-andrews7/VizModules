# Volcano plot module built on VizModules' dittoViz scatter plot module.
# `data` needs the columns gene, log2FC, and padj. The app's UI needs shinyjs::useShinyjs().

library(shiny)
library(VizModules)

.volcano_y <- "-log10(padj)"

.volcano_defaults <- function(defaults) {
    out <- utils::modifyList(list(
        x.by = "log2FC", y.by = .volcano_y, color.by = "direction", annotate.by = "gene",
        fc_cutoff = 1, p_cutoff = 0.05, row_filter = ""
    ), as.list(defaults))

    # Merged by name, so an app can recolor one class and keep the other two.
    colors <- c(Up = "#D55E00", Down = "#0072B2", NS = "#999999")
    user <- defaults[["color.panel"]]
    if (is.null(user)) {
        out$color.panel <- colors
    } else if (!is.reactive(user) && !is.null(names(user))) {
        colors[names(user)] <- user
        out$color.panel <- colors
    }
    out
}

.volcano_prepare <- function(data, fc_cutoff, p_cutoff) {
    data <- as.data.frame(data)

    # padj = 0 is drawn at the smallest nonzero padj, since -log10(0) is infinite.
    nonzero <- data$padj[which(data$padj > 0)]
    smallest <- if (length(nonzero)) min(nonzero) else .Machine$double.xmin
    data[[.volcano_y]] <- -log10(pmax(data$padj, smallest))

    passes <- !is.na(data$padj) & data$padj < p_cutoff & !is.na(data$log2FC)
    direction <- rep("NS", nrow(data))
    direction[passes & data$log2FC > fc_cutoff] <- "Up"
    direction[passes & data$log2FC < -fc_cutoff] <- "Down"
    data$direction <- factor(direction, levels = c("Up", "Down", "NS"))
    data
}

# Returns list(keep, problem). A NULL `keep` means no filtering.
.volcano_filter <- function(text, data) {
    if (!is.character(text) || length(text) != 1 || !nzchar(trimws(text))) {
        return(list())
    }
    if (nchar(text) > 200) {
        return(list(problem = "Filter expression is longer than 200 characters."))
    }
    # safe_eval_filter() allows these two, but `:` can allocate huge vectors and
    # a user-written regular expression can exhaust memory or CPU.
    parsed <- tryCatch(parse(text = text, keep.source = FALSE), error = function(e) NULL)
    if (any(c(":", "grepl") %in% all.names(parsed))) {
        return(list(problem = "`:` and grepl() are not allowed in the filter."))
    }
    problem <- NULL
    keep <- tryCatch(
        withCallingHandlers(safe_eval_filter(text, data), warning = function(w) {
            problem <<- conditionMessage(w)
            invokeRestart("muffleWarning")
        }),
        error = function(e) {
            problem <<- "Could not evaluate the filter expression."
            NULL
        }
    )
    list(keep = keep, problem = if (is.null(keep)) problem)
}

# Label each panel row at y = -log10(p_cutoff), widening the axis if the cutoff is outside it.
.volcano_label <- function(fig, p_cutoff, faceted) {
    y <- -log10(p_cutoff)
    axes <- if (faceted) grep("^yaxis[0-9]*$", names(fig$x$layout), value = TRUE) else "yaxis"

    for (axis in axes) {
        settings <- fig$x$layout[[axis]]
        limits <- unlist(settings$range)
        if (length(limits) == 2 && (y < limits[1] || y > limits[2])) {
            pad <- 0.08 * diff(range(limits, y))
            fig$x$layout[[axis]]$range <- c(min(limits[1], y - pad), max(limits[2], y + pad))
        }
        x_axis <- if (is.null(settings$anchor)) "x" else settings$anchor
        fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
            text = paste("padj =", format(p_cutoff)),
            x = 1, xref = paste(x_axis, "domain"), xanchor = "right",
            y = y, yref = sub("axis", "", axis), yanchor = "bottom",
            showarrow = FALSE
        )))
    }
    fig
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    defaults <- .volcano_defaults(defaults)
    fc_cutoff <- get_default(defaults, "fc_cutoff", 1)
    p_cutoff <- get_default(defaults, "p_cutoff", 0.05)

    # The cell class lets hide.inputs hide these like the base module's controls.
    cell <- function(x) div(class = "vizmodules-input-cell", x)

    tagList(
        cell(numericInput(ns("fc_cutoff"), "|log2FC| cutoff", value = fc_cutoff, min = 0, step = 0.25)),
        cell(numericInput(ns("p_cutoff"), "padj cutoff", value = p_cutoff, min = 0, max = 1, step = 0.01)),
        cell(textInput(ns("row_filter"), "Row filter",
            value = get_default(defaults, "row_filter", ""),
            placeholder = "abs(log2FC) > 0.5"
        )),
        dittoViz_scatterPlotInputsUI(id, .volcano_prepare(data, fc_cutoff, p_cutoff), defaults = defaults)
    )
}

volcanoOutputUI <- function(id) {
    dittoViz_scatterPlotOutputUI(id)
}

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))
    defaults <- .volcano_defaults(defaults)

    own <- moduleServer(id, function(input, output, session) {
        typed_cutoffs <- debounce(reactive(list(fc = input$fc_cutoff, p = input$p_cutoff)), 500)
        typed_filter <- debounce(reactive(input$row_filter), 800)

        # Follows the base module's Auto Update switch and Update button.
        settings <- reactive({
            isolate_fn <- setup_auto_update_logic(input)
            c(isolate_fn(typed_cutoffs()), list(filter = isolate_fn(typed_filter())))
        })

        prepared <- reactive({
            s <- settings()
            df <- req(data())
            validate(
                need(all(c("gene", "log2FC", "padj") %in% names(df)), "Data needs columns gene, log2FC, and padj."),
                need(is.numeric(s$fc) && isTRUE(s$fc >= 0), "The log2FC cutoff must be 0 or more."),
                need(is.numeric(s$p) && isTRUE(s$p > 0 && s$p <= 1), "The padj cutoff must be above 0 and at most 1.")
            )
            .volcano_prepare(df, s$fc, s$p)
        })

        filtered <- reactive(.volcano_filter(settings()$filter, prepared()))

        observe({
            problem <- filtered()$problem
            note <- session$ns("filter_problem")
            if (is.null(problem)) {
                removeNotification(note)
            } else {
                showNotification(paste(problem, "Showing all rows."), id = note, type = "warning", duration = NULL)
            }
        })

        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = get_default(defaults, "fc_cutoff", 1))
            updateNumericInput(session, "p_cutoff", value = get_default(defaults, "p_cutoff", 0.05))
            updateTextInput(session, "row_filter", value = get_default(defaults, "row_filter", ""))
        })

        list(
            data = reactive({
                keep <- filtered()$keep
                if (is.null(keep)) prepared() else prepared()[which(keep), , drop = FALSE]
            }),
            p_cutoff = reactive(settings()$p)
        )
    })

    add_label <- function(fig, input, isolate_fn) {
        # The cutoff has no position on another column or a transformed axis.
        if (!identical(isolate_fn(input$y.by), .volcano_y) ||
            nz_value(isolate_fn(input$y.adjustment)) || nz_value(isolate_fn(input$y.adj.fxn))) {
            return(fig)
        }
        .volcano_label(fig, own$p_cutoff(), faceted = any(nzchar(isolate_fn(input$split.by))))
    }

    dittoViz_scatterPlotServer(id, own$data,
        defaults = defaults, hide.inputs = hide.inputs, hide.tabs = hide.tabs, fig.fn = add_label
    )
}
