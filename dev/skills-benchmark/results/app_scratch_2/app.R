library(shiny)
library(plotly)
library(DT)
library(colourpicker)
library(sortable)

dat <- as.data.frame(readRDS("example_rnaseq.rds"))

cat_cols <- c("cell_type", "gene", "condition", "replicate")
num_cols <- c("log2_cpm", "avg_expression", "neg_log10_pval")
cond_cols <- c(Healthy = "#0072B2", Disease = "#D55E00")

# Control definitions -----------------------------------------------------

ctl <- function(id, tab, label, type, start, choices = NULL) {
  list(id = id, tab = tab, label = label, type = type, start = start, choices = choices)
}
sel <- function(id, tab, label, start, choices) ctl(id, tab, label, "select", start, choices)
num <- function(id, tab, label, start = NA_real_) ctl(id, tab, label, "number", start)
chk <- function(id, tab, label, start) ctl(id, tab, label, "checkbox", start)
col <- function(id, tab, label, start = "#000000") ctl(id, tab, label, "color", start)
txt <- function(id, tab, label, start = "") ctl(id, tab, label, "text", start)
multi <- function(id, tab, label, start, choices) ctl(id, tab, label, "multi", start, choices)
none_or <- function(x) c("(none)" = "", setNames(x, x))

fonts <- c("Arial", "Balto", "Courier New", "Droid Sans", "Droid Serif", "Droid Sans Mono",
           "Gravitas One", "Old Standard TT", "Open Sans", "Overpass", "PT Sans Narrow",
           "Raleway", "Times New Roman", "Verdana", "sans-serif", "serif", "monospace")
scales <- c("fixed", "free", "free_x", "free_y")
adjustments <- c("log2", "log", "log10", "neg_log10", "log1p", "as.factor", "abs", "sqrt")

# Fitted y maximum: data maximum plus headroom for one level of brackets.
fit_top <- function(v) ceiling(max(v, na.rm = TRUE) * 1.15 * 100) / 100
fitted_max <- vapply(dat[num_cols], fit_top, numeric(1))

legend_ctls <- list(
  chk("legend.show", "Legend", "Show Legend", TRUE),
  sel("legend.font.family", "Legend", "Legend Font", "Arial", fonts),
  col("legend.font.color", "Legend", "Legend Font Color"),
  num("legend.title.size", "Legend", "Legend Title Size", 14),
  num("legend.text.size", "Legend", "Legend Text Size", 12)
)

axis_ctls <- function(angle_x) list(
  num("axis.title.font.size", "Axes", "Axis Title Size", 18),
  col("axis.title.font.color", "Axes", "Axis Title Color"),
  sel("axis.title.font.family", "Axes", "Axis Title Font", "Arial", fonts),
  chk("axis.showline", "Axes", "Show Axis Borders", TRUE),
  chk("axis.mirror", "Axes", "Mirror Axis Borders", TRUE),
  chk("show.grid.x", "Axes", "Show X Gridlines", TRUE),
  chk("show.grid.y", "Axes", "Show Y Gridlines", TRUE),
  col("grid.color", "Axes", "Gridline Color", "#CCCCCC"),
  col("axis.linecolor", "Axes", "Axis Line Color"),
  num("axis.linewidth", "Axes", "Axis Line Width", 0.5),
  num("axis.tickfont.size.x", "Axes", "X Tick Label Size", 12),
  num("axis.tickfont.size.y", "Axes", "Y Tick Label Size", 12),
  col("axis.tickfont.color.x", "Axes", "X Tick Label Color"),
  col("axis.tickfont.color.y", "Axes", "Y Tick Label Color"),
  sel("axis.tickfont.family", "Axes", "Tick Label Font", "Arial", fonts),
  num("axis.tickangle.x", "Axes", "X Tick Label Angle", angle_x),
  num("axis.tickangle.y", "Axes", "Y Tick Label Angle", 0),
  sel("axis.ticks", "Axes", "Tick Position", "outside", c("outside", "inside", "(none)" = "")),
  col("axis.tickcolor", "Axes", "Tick Mark Color"),
  num("axis.ticklen", "Axes", "Tick Mark Length", 5),
  num("axis.tickwidth", "Axes", "Tick Mark Width", 1),
  chk("axis.scientific", "Axes", "Scientific Notation Ticks", FALSE),
  num("axis.padding.x", "Axes", "X Axis Padding")
)

facet_title_ctls <- list(
  num("facet.title.font.size", "Axes", "Facet Subplot Title Size", 18),
  col("facet.title.font.color", "Axes", "Facet Title Color"),
  sel("facet.title.font.family", "Axes", "Facet Title Font", "Arial", fonts)
)

line_group <- function(prefix, label) list(
  txt(paste0(prefix, ".colors"), "Lines", paste(label, "Colors"), "#000000"),
  txt(paste0(prefix, ".widths"), "Lines", paste(label, "Widths"), "1"),
  txt(paste0(prefix, ".linetypes"), "Lines", paste(label, "Line Types"), "dashed"),
  txt(paste0(prefix, ".opacities"), "Lines", paste(label, "Opacities (0-1)"), "1")
)

ref_ctls <- c(
  list(txt("hline.intercepts", "Lines", "Y-intercepts")), line_group("hline", "Y"),
  list(txt("vline.intercepts", "Lines", "X-intercepts")), line_group("vline", "X"),
  list(txt("abline.slopes", "Lines", "Ab Slopes"),
       txt("abline.intercepts", "Lines", "Ab Y-intercepts")),
  line_group("abline", "Ab")
)

box_ctls <- c(
  list(
    sel("x.data", "Data", "X Data", "cell_type", cat_cols),
    sel("y.data", "Data", "Y Data", "log2_cpm", num_cols),
    chk("show.outliers", "Data", "Show Outliers", TRUE),
    col("palette.colours.Healthy", "Data", "Healthy Color", cond_cols[["Healthy"]]),
    col("palette.colours.Disease", "Data", "Disease Color", cond_cols[["Disease"]]),
    ctl("x.order", "Data", "X Order", "order", levels(dat$cell_type)),
    num("boxplot.width", "Adjustments", "Boxplot Width", 0.8),
    txt("sort_x", "Adjustments", "Sort X By"),
    num("y.max", "Adjustments", "Max Value of Y Axis", fitted_max[["log2_cpm"]]),
    num("y.min", "Adjustments", "Y Axis Min", 0),
    chk("add.points", "Adjustments", "Add Jitter Points", FALSE),
    num("pt.size", "Adjustments", "Point Size", 1),
    num("pt.alpha", "Adjustments", "Point Alpha", 1),
    chk("webgl", "Adjustments", "Plot with WebGL", TRUE),
    num("jitter.width", "Adjustments", "Jitter Width", 0.3),
    col("pt.color", "Adjustments", "Point Outline Colour"),
    txt("highlight", "Highlight", "Highlight"),
    col("highlight.colour", "Highlight", "Highlight Colour"),
    num("highlight.size", "Highlight", "Highlight Size", 1),
    num("highlight.alpha", "Highlight", "Highlight Alpha", 1),
    sel("facet.scale", "Facet", "Facet Scale", "fixed", scales),
    num("facet.ncol", "Facet", "Columns"),
    num("facet.nrow", "Facet", "Rows"),
    chk("facet.by.row", "Facet", "Facet by Row", TRUE),
    num("subplot.margin.x", "Facet", "Subplot Spacing (Horizontal)", 0.03),
    num("subplot.margin.y", "Facet", "Subplot Spacing (Vertical)", 0.1),
    chk("stats.enabled", "Stats", "Enable Stats", TRUE),
    sel("stat.test", "Stats", "Test", "wilcox.test",
        c("wilcox.test", "t.test", "kruskal.test", "anova")),
    sel("stat.p.adjust", "Stats", "P-value Adjustment", "BH",
        c("holm", "hochberg", "hommel", "bonferroni", "BH", "BY", "fdr", "none")),
    sel("stat.display", "Stats", "Display", "p.adj", c("p.adj", "p.value", "symbol")),
    num("stat.sig.threshold", "Stats", "Significance Threshold", 0.05),
    chk("stat.hide.ns", "Stats", "Hide Non-Significant", FALSE),
    chk("stat.paired", "Stats", "Paired Test", FALSE),
    multi("stat.pairs", "Stats", "Comparisons", character(0), c("(none)", "Healthy vs Disease")),
    col("stat.line.color", "Stats", "Line Color"),
    num("stat.line.width", "Stats", "Line Width", 1),
    sel("stat.bracket.style", "Stats", "Bracket Style", "capped", c("capped", "flat")),
    num("stat.step.increase", "Stats", "Bracket Spacing", 0.06),
    num("stat.text.bump", "Stats", "Text Offset", 0.04),
    num("stat.bracket.inset", "Stats", "Bracket Inset", 0.025),
    chk("stat.per.facet", "Stats", "Per Facet Panel", TRUE),
    chk("rotate", "Axes", "Rotate (swap X/Y)", FALSE)
  ),
  legend_ctls, axis_ctls(-45), facet_title_ctls, ref_ctls
)

line_ctls <- c(
  list(
    multi("x.value", "Data", "X Values", "cell_type", c(cat_cols, num_cols)),
    multi("y.value", "Data", "Y Values", "log2_cpm", c(cat_cols, num_cols)),
    chk("error.bar", "Data", "Error Bars", TRUE),
    chk("error.ribbon", "Data", "Error Ribbon", FALSE),
    sel("error.bar.type", "Data", "Error Type", "sem", c("sd", "sem", "ci95", "columns")),
    sel("error.bar.ci.method", "Data", "Confidence Interval Method", "normal", c("normal", "t")),
    sel("error.lower", "Data", "Lower Bound", "", none_or(num_cols)),
    sel("error.upper", "Data", "Upper Bound", "", none_or(num_cols)),
    chk("order.by", "Data", "Order by Y", FALSE),
    sel("x.adjustment", "Data", "X Adjustment", "", none_or(adjustments)),
    sel("y.adjustment", "Data", "Y Adjustment", "", none_or(adjustments)),
    sel("facet.by", "Facet", "Facet By", "", none_or(cat_cols)),
    sel("facet.scales", "Facet", "Facet Scales", "fixed", scales),
    num("facet.nrow", "Facet", "Rows"),
    num("facet.ncol", "Facet", "Columns"),
    num("subplot.margin.x", "Facet", "Subplot Spacing (Horizontal)", 0.05),
    num("subplot.margin.y", "Facet", "Subplot Spacing (Vertical)", 0.05),
    sel("plot.mode", "Aesthetics", "Plot Type", "lines", c("lines", "markers", "lines+markers")),
    sel("line.type", "Aesthetics", "Line Type", "solid",
        c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")),
    col("palette.colours.Healthy", "Aesthetics", "Healthy Color", cond_cols[["Healthy"]]),
    col("palette.colours.Disease", "Aesthetics", "Disease Color", cond_cols[["Disease"]]),
    col("error.bar.colour", "Aesthetics", "Error Bar Colour"),
    num("error.bar.width", "Aesthetics", "Error Bar Width", 1),
    num("error.ribbon.opacity", "Aesthetics", "Ribbon Opacity", 0.25),
    chk("flip.x", "Axes", "Flip X Axis", FALSE),
    chk("flip.y", "Axes", "Flip Y Axis", FALSE),
    sel("title.font.family", "Axes", "Title Font", "Arial", fonts),
    col("title.font.color", "Axes", "Title Color"),
    num("title.font.size", "Axes", "Title Size", 26),
    num("axis.title.horizontal.position", "Axes", "Title position", 0.5),
    num("axis.padding.y", "Axes", "Y Axis Padding")
  ),
  legend_ctls, axis_ctls(0), facet_title_ctls, ref_ctls
)

# UI builders -------------------------------------------------------------

widget <- function(prefix, ct) {
  id <- paste0(prefix, "-", ct$id)
  switch(ct$type,
    select = selectInput(id, ct$label, ct$choices, ct$start, selectize = FALSE),
    multi = selectInput(id, ct$label, ct$choices, ct$start, multiple = TRUE),
    number = numericInput(id, ct$label, ct$start),
    checkbox = checkboxInput(id, ct$label, ct$start),
    color = colourInput(id, ct$label, ct$start),
    text = textInput(id, ct$label, ct$start),
    order = uiOutput(paste0(prefix, "_order_ui"))
  )
}

control_panel <- function(prefix, specs) {
  tabs <- unique(vapply(specs, `[[`, "", "tab"))
  panels <- lapply(tabs, function(t) {
    tabPanel(t, div(class = "ctl-body",
                    lapply(Filter(function(ct) ct$tab == t, specs), widget, prefix = prefix)))
  })
  wellPanel(
    do.call(tabsetPanel, c(panels, id = paste0(prefix, "_tabs"))),
    hr(),
    checkboxInput(paste0(prefix, "-auto.update"), "Auto Update", TRUE),
    actionButton(paste0(prefix, "-update"), "Update"),
    actionButton(paste0(prefix, "-reset"), "Reset")
  )
}

ui <- fluidPage(
  tags$head(tags$style(".ctl-body {max-height: 560px; overflow-y: auto; overflow-x: hidden; padding-top: 10px;}")),
  titlePanel("RNA-seq expression explorer"),
  selectInput("facet_col", "Box plot facet column", c("gene", "replicate"), "gene",
              selectize = FALSE),
  fluidRow(
    column(3, control_panel("box", box_ctls)),
    column(9, plotlyOutput("box-plot", height = "780px"),
           downloadButton("box_download", "Download box plot data"))
  ),
  hr(),
  fluidRow(
    column(3, control_panel("line", line_ctls)),
    column(9, plotlyOutput("line-plot", height = "700px"))
  ),
  hr(),
  p("Column filters in this table apply to both plots."),
  DTOutput("tbl")
)

# Helpers -----------------------------------------------------------------

`%or%` <- function(x, y) if (length(x) == 1 && is.finite(x)) x else y

# Text expressions are restricted to these functions and the data columns,
# so that a text box cannot run arbitrary code on the server.
safe_funs <- c("+", "-", "*", "/", "^", "%%", "%/%", "==", "!=", "<", "<=", ">", ">=", "&", "|",
               "&&", "||", "!", "(", "%in%", "c", ":", "mean", "median", "sum", "min", "max", "sd",
               "var", "quantile", "IQR", "mad", "length", "unique", "abs", "log", "log2", "log10",
               "log1p", "sqrt", "exp", "round", "is.na", "grepl", "startsWith", "endsWith",
               "nchar", "ifelse")
safe_env <- list2env(mget(safe_funs, envir = asNamespace("stats"), inherits = TRUE),
                     parent = emptyenv())

safe_eval <- function(text, data) {
  check <- function(e) {
    if (is.call(e)) {
      if (!is.symbol(e[[1]]) || !as.character(e[[1]]) %in% safe_funs) {
        stop("function not allowed: ", deparse(e[[1]]))
      }
      for (a in as.list(e)[-1]) check(a)
    } else if (is.symbol(e)) {
      if (!as.character(e) %in% names(data)) stop("unknown column: ", as.character(e))
    }
  }
  e <- str2lang(text)
  check(e)
  eval(e, data, safe_env)
}

warn_user <- function(...) {
  if (!is.null(getDefaultReactiveDomain())) showNotification(paste0(...), type = "warning")
}

split_text <- function(x) {
  out <- trimws(strsplit(x %||% "", ",")[[1]])
  out[nzchar(out)]
}
split_num <- function(x) {
  v <- suppressWarnings(as.numeric(split_text(x)))
  v[is.finite(v)]
}

hex <- function(x, default = "#000000") {
  tryCatch(rgb(t(col2rgb(x)), maxColorValue = 255), error = function(e) default)
}
rgba <- function(x, alpha) {
  v <- col2rgb(hex(x))
  sprintf("rgba(%d,%d,%d,%s)", v[1], v[2], v[3], alpha)
}

axis_name <- function(letter, i) paste0(letter, if (i > 1) i else "")

facet_grid_layout <- function(n, ncol, nrow, by_row, mx, my) {
  ncol <- if (isTRUE(ncol >= 1)) floor(ncol) else NA
  nrow <- if (isTRUE(nrow >= 1)) floor(nrow) else NA
  if (is.na(ncol)) ncol <- if (is.na(nrow)) ceiling(sqrt(n)) else ceiling(n / nrow)
  nrow <- max(nrow, ceiling(n / ncol), na.rm = TRUE)
  mx <- min(max(mx %or% 0, 0), 0.6 / max(ncol - 1, 1))
  my <- min(max(my %or% 0, 0), 0.6 / max(nrow - 1, 1))
  w <- (1 - mx * (ncol - 1)) / ncol
  h <- (1 - my * (nrow - 1)) / nrow
  i <- seq_len(n) - 1
  r <- if (by_row) i %/% ncol else i %% nrow
  k <- if (by_row) i %% ncol else i %/% nrow
  x0 <- k * (w + mx)
  y1 <- 1 - r * (h + my)
  data.frame(row = r, col = k, x0 = x0, x1 = pmin(x0 + w, 1), y0 = pmax(y1 - h, 0), y1 = y1)
}

# Reference lines for one panel. "h" and "v" refer to data coordinates, so
# they follow the data when the axes are swapped.
ref_shapes <- function(s, i, xr, swap = FALSE) {
  xa <- axis_name("x", i)
  ya <- axis_name("y", i)
  dash_map <- c(solid = "solid", dashed = "dash", dotted = "dot", dotdash = "dashdot",
                longdash = "longdash", twodash = "longdashdot")
  style <- function(prefix, k) {
    pick <- function(name, default) {
      v <- split_text(s[[paste0(prefix, ".", name)]])
      if (length(v)) v[(k - 1) %% length(v) + 1] else default
    }
    width <- suppressWarnings(as.numeric(pick("widths", "1")))
    opacity <- suppressWarnings(as.numeric(pick("opacities", "1")))
    dash <- unname(dash_map[pick("linetypes", "dashed")])
    list(opacity = min(max(opacity %or% 1, 0), 1),
         line = list(color = hex(pick("colors", "#000000")), width = width %or% 1,
                     dash = if (is.na(dash)) "dash" else dash))
  }
  # u is the category/x coordinate and v the value/y coordinate; a "domain"
  # coordinate runs from 0 to 1 across the panel.
  seg <- function(u, v, udom, vdom, st) {
    a <- if (swap) v else u
    b <- if (swap) u else v
    c(list(type = "line",
           xref = paste0(xa, if (if (swap) vdom else udom) " domain" else ""),
           yref = paste0(ya, if (if (swap) udom else vdom) " domain" else ""),
           x0 = a[1], x1 = a[2], y0 = b[1], y1 = b[2]), st)
  }
  h <- split_num(s$hline.intercepts)
  v <- split_num(s$vline.intercepts)
  slope <- split_num(s$abline.slopes)
  icpt <- split_num(s$abline.intercepts)
  if (!length(icpt)) icpt <- 0
  n_ab <- if (length(slope)) max(length(slope), length(icpt)) else 0
  c(
    lapply(seq_along(h), function(k) seg(c(0, 1), h[c(k, k)], TRUE, FALSE, style("hline", k))),
    lapply(seq_along(v), function(k) seg(v[c(k, k)], c(0, 1), FALSE, TRUE, style("vline", k))),
    lapply(seq_len(n_ab), function(k) {
      m <- rep_len(slope, n_ab)[k]
      b <- rep_len(icpt, n_ab)[k]
      seg(xr, b + m * xr, FALSE, FALSE, style("abline", k))
    })
  )
}

# Axes, titles, facet strips and legend shared by both plots.
# panels: one list per facet, each with x and y entries of list(range, labels).
finish_plot <- function(fig, s, panels, geo, titles, xtitle, ytitle, free_x, free_y,
                        shapes, annotations, main_title = NULL, legend_title = "condition") {
  n <- length(panels)
  style <- function(letter) {
    list(showline = s$axis.showline, mirror = s$axis.mirror && s$axis.showline,
         showgrid = s[[paste0("show.grid.", letter)]], gridcolor = s$grid.color,
         linecolor = s$axis.linecolor, linewidth = s$axis.linewidth %or% 0.5,
         zeroline = FALSE, ticks = s$axis.ticks, tickcolor = s$axis.tickcolor,
         ticklen = s$axis.ticklen %or% 5, tickwidth = s$axis.tickwidth %or% 1,
         tickangle = s[[paste0("axis.tickangle.", letter)]] %or% 0,
         tickfont = list(size = s[[paste0("axis.tickfont.size.", letter)]] %or% 12,
                         color = s[[paste0("axis.tickfont.color.", letter)]],
                         family = s$axis.tickfont.family))
  }
  title_font <- list(size = s$axis.title.font.size %or% 18, color = s$axis.title.font.color,
                     family = s$axis.title.font.family)

  # Pixel extent of the tick labels, used to place the axis titles.
  label_px <- function(letter) {
    labels <- unlist(lapply(panels, function(p) p[[letter]]$labels))
    chars <- if (length(labels)) max(nchar(labels)) else 4
    size <- s[[paste0("axis.tickfont.size.", letter)]] %or% 12
    a <- (s[[paste0("axis.tickangle.", letter)]] %or% 0) * pi / 180
    long <- chars * size * 0.6
    if (letter == "x") long * abs(sin(a)) + size * abs(cos(a))
    else long * abs(cos(a)) + size * abs(sin(a))
  }
  tick <- s$axis.ticklen %or% 5
  x_off <- label_px("x") + tick + 8
  y_off <- label_px("y") + tick + 8

  lay <- list()
  for (i in seq_len(n)) {
    g <- geo[i, ]
    bottom <- !any(geo$col == g$col & geo$row > g$row)
    left <- g$col == 0
    for (letter in c("x", "y")) {
      info <- panels[[i]][[letter]]
      ax <- style(letter)
      ax$domain <- if (letter == "x") c(g$x0, g$x1) else c(g$y0, g$y1)
      ax$anchor <- axis_name(if (letter == "x") "y" else "x", i)
      ax$range <- info$range
      ax$autorange <- FALSE
      if (!is.null(info$labels)) {
        ax$tickmode <- "array"
        ax$tickvals <- as.list(seq_along(info$labels))
        ax$ticktext <- as.list(info$labels)
      } else if (s$axis.scientific) {
        ax$tickformat <- ".2e"
      }
      free <- if (letter == "x") free_x else free_y
      edge <- if (letter == "x") bottom else left
      ax$showticklabels <- free || edge
      if (n == 1) {
        ax$title <- list(text = if (letter == "x") xtitle else ytitle, font = title_font,
                         standoff = 10)
        ax$automargin <- TRUE
      }
      lay[[axis_name(paste0(letter, "axis"), i)]] <- ax
    }
  }

  if (!is.null(titles)) {
    annotations <- c(annotations, lapply(seq_len(n), function(i) {
      list(text = titles[i], x = (geo$x0[i] + geo$x1[i]) / 2, y = geo$y1[i],
           xref = "paper", yref = "paper", xanchor = "center", yanchor = "bottom",
           showarrow = FALSE,
           font = list(size = s$facet.title.font.size %or% 18,
                       color = s$facet.title.font.color, family = s$facet.title.font.family))
    }))
  }
  if (n > 1) {
    annotations <- c(annotations, list(
      list(text = xtitle, x = 0.5, y = 0, xref = "paper", yref = "paper", xanchor = "center",
           yanchor = "top", yshift = -x_off, showarrow = FALSE, font = title_font),
      list(text = ytitle, x = 0, y = 0.5, xref = "paper", yref = "paper", xanchor = "right",
           yanchor = "middle", xshift = -y_off, textangle = -90, showarrow = FALSE,
           font = title_font)
    ))
  }

  top <- 20 + if (is.null(titles)) 0 else (s$facet.title.font.size %or% 18) * 1.4
  if (!is.null(main_title)) {
    size <- s$title.font.size %or% 26
    top <- top + size * 1.4
    lay$title <- list(text = main_title, x = s$axis.title.horizontal.position %or% 0.5,
                      xref = "paper", xanchor = "auto",
                      font = list(size = size, color = s$title.font.color,
                                  family = s$title.font.family))
  }
  lay$margin <- list(t = top, b = x_off + title_font$size * 1.5 + 6,
                     l = y_off + title_font$size * 1.5 + 6, r = 20)
  lay$showlegend <- s$legend.show
  legend_font <- function(size) {
    list(size = size, color = s$legend.font.color, family = s$legend.font.family)
  }
  lay$legend <- list(title = list(text = legend_title,
                                  font = legend_font(s$legend.title.size %or% 14)),
                     font = legend_font(s$legend.text.size %or% 12))
  lay$shapes <- shapes
  lay$annotations <- annotations
  lay$boxmode <- "overlay"
  lay$hovermode <- "closest"

  fig <- do.call(layout, c(list(p = fig), lay))
  config(fig, displaylogo = FALSE, toImageButtonOptions = list(format = "svg"))
}

# Box plot ----------------------------------------------------------------

test_p <- function(groups, test, paired) {
  if (length(groups) < 2 || any(lengths(groups) < 1)) return(NA_real_)
  tryCatch(suppressWarnings({
    if (paired && test %in% c("wilcox.test", "t.test") &&
        length(groups[[1]]) != length(groups[[2]])) {
      NA_real_
    } else if (test == "wilcox.test") {
      wilcox.test(groups[[1]], groups[[2]], paired = paired)$p.value
    } else if (test == "t.test") {
      t.test(groups[[1]], groups[[2]], paired = paired)$p.value
    } else if (test == "kruskal.test") {
      kruskal.test(groups)$p.value
    } else {
      y <- unlist(groups, use.names = FALSE)
      g <- factor(rep(seq_along(groups), lengths(groups)))
      summary(aov(y ~ g))[[1]][["Pr(>F)"]][1]
    }
  }), error = function(e) NA_real_)
}

# d has columns .panel, .cluster (set of boxes compared), .group and .y.
box_stats <- function(d, s) {
  pooled <- !s$stat.per.facet
  key <- if (pooled) rep("all", nrow(d)) else d$.panel
  wanted <- setdiff(s$stat.pairs, "(none)")
  omnibus <- s$stat.test %in% c("kruskal.test", "anova")
  res <- list()
  for (part in split(d, list(key, d$.cluster), drop = TRUE)) {
    groups <- split(part$.y, factor(part$.group, levels = unique(part$.group)))
    if (length(groups) < 2) next
    pairs <- if (omnibus) list(names(groups)) else combn(names(groups), 2, simplify = FALSE)
    for (pr in pairs) {
      if (!omnibus && length(wanted) &&
          !any(c(paste(pr, collapse = " vs "), paste(rev(pr), collapse = " vs ")) %in% wanted)) next
      res[[length(res) + 1]] <- data.frame(
        panel = if (pooled) "all" else part$.panel[1], cluster = part$.cluster[1],
        g1 = pr[1], g2 = pr[length(pr)],
        p = test_p(if (omnibus) groups else groups[pr], s$stat.test, s$stat.paired))
    }
  }
  res <- do.call(rbind, res)
  if (is.null(res)) return(NULL)
  res <- res[!is.na(res$p), , drop = FALSE]
  res$p.adj <- p.adjust(res$p, s$stat.p.adjust)
  res
}

stat_label <- function(p, p_adj, s) {
  threshold <- s$stat.sig.threshold %or% 0.05
  shown <- if (s$stat.display == "p.value") p else p_adj
  if (shown > threshold) return("ns")
  if (s$stat.display == "symbol") {
    return(strrep("*", max(1, sum(shown <= c(threshold, 0.01, 0.001, 0.0001)))))
  }
  paste("p =", format(signif(shown, 2)))
}

highlight_rows <- function(text, data) {
  text <- trimws(text %||% "")
  if (!nzchar(text)) return(integer(0))
  tryCatch({
    v <- safe_eval(text, data)
    if (is.logical(v)) which(rep_len(v, nrow(data)))
    else if (is.numeric(v)) intersect(v, seq_len(nrow(data)))
    else which(rownames(data) %in% v)
  }, error = function(e) {
    warn_user("Highlight ignored: ", conditionMessage(e))
    integer(0)
  })
}

build_box <- function(d, s, facet_col) {
  xv <- s$x.data
  yv <- s$y.data
  d$.row <- match(rownames(d), rownames(dat))
  d$.y <- d[[yv]]
  d$.x <- as.character(d[[xv]])
  d$.panel <- as.character(d[[facet_col]])
  d$.group <- as.character(d$condition)
  same <- xv == "condition"
  d$.cluster <- if (same) "all" else d$.x

  x_levels <- intersect(s$x.order, d$.x)
  sort_expr <- trimws(s$sort_x)
  if (nzchar(sort_expr)) {
    x_levels <- tryCatch({
      score <- vapply(x_levels, function(l) {
        v <- safe_eval(sort_expr, d[d$.x == l, names(dat), drop = FALSE])
        stopifnot("expression must give one value per group" = length(v) == 1)
        as.numeric(v)
      }, numeric(1))
      x_levels[order(score)]
    }, error = function(e) {
      warn_user("Sort X By ignored: ", conditionMessage(e))
      x_levels
    })
  }
  fill_levels <- levels(droplevels(d$condition))
  panel_levels <- levels(droplevels(factor(d[[facet_col]])))
  colours <- c(Healthy = s$palette.colours.Healthy, Disease = s$palette.colours.Disease)

  width <- min(max(s$boxplot.width %or% 0.8, 0.01), 1)
  slot <- if (same) width else width / length(fill_levels)
  rotate <- s$rotate
  free_x <- s$facet.scale %in% c("free", "free_x")
  free_y <- s$facet.scale %in% c("free", "free_y")
  xy <- function(pos, val) if (rotate) list(x = val, y = pos) else list(x = pos, y = val)

  highlighted <- highlight_rows(s$highlight, dat)
  stats <- if (s$stats.enabled) box_stats(d, s)
  if (!is.null(stats) && s$stat.hide.ns) {
    stats <- stats[stats$p.adj <= (s$stat.sig.threshold %or% 0.05), , drop = FALSE]
  }

  # A fitted value left in the Y max box means "fit to what is plotted".
  user_max <- s$y.max
  if (!is.finite(user_max %or% NA) || user_max %in% fitted_max) user_max <- NA
  user_min <- s$y.min %or% NA
  ref_y <- split_num(s$hline.intercepts)
  step <- s$stat.step.increase %or% 0.06
  bump <- s$stat.text.bump %or% 0.04
  inset <- s$stat.bracket.inset %or% 0.025

  # Vertical extent and bracket heights of each panel.
  info <- lapply(panel_levels, function(pl) {
    part <- d[d$.panel == pl, , drop = FALSE]
    low <- if (is.na(user_min)) min(part$.y, na.rm = TRUE) else user_min
    span <- max(part$.y, na.rm = TRUE) - low
    if (!is.finite(span) || span <= 0) span <- 1
    st <- if (!is.null(stats)) stats[stats$panel %in% c(pl, "all"), , drop = FALSE]
    if (!is.null(st) && nrow(st)) {
      st <- st[st$cluster %in% part$.cluster, , drop = FALSE]
      level <- ave(seq_len(nrow(st)), st$cluster, FUN = seq_along)
      base <- vapply(st$cluster, function(cl) max(part$.y[part$.cluster == cl], na.rm = TRUE), 0)
      st$at <- base + step * span * level
    }
    high <- max(part$.y, st$at + bump * span, ref_y, na.rm = TRUE) + 0.05 * span
    if (is.na(user_min)) low <- min(low, ref_y) - 0.05 * span
    list(part = part, st = st, span = span, low = low, high = high)
  })
  low_all <- min(vapply(info, `[[`, 0, "low"))
  high_all <- max(vapply(info, `[[`, 0, "high"))

  geo <- facet_grid_layout(length(panel_levels), s$facet.ncol, s$facet.nrow, s$facet.by.row,
                           s$subplot.margin.x, s$subplot.margin.y)
  pad <- s$axis.padding.x %or% 0
  use_gl <- s$webgl && nrow(d) >= 5000
  point_type <- if (use_gl) "scattergl" else "scatter"

  fig <- plot_ly()
  panels <- shapes <- annotations <- list()
  legend_done <- character(0)

  for (i in seq_along(panel_levels)) {
    inf <- info[[i]]
    part <- inf$part
    lv <- if (free_x) x_levels[x_levels %in% part$.x] else x_levels
    offset <- if (same) 0 else
      (match(part$.group, fill_levels) - (length(fill_levels) + 1) / 2) * slot
    part$.pos <- match(part$.x, lv) + offset
    jitter <- ((part$.row * 0.6180339887) %% 1 - 0.5) * (s$jitter.width %or% 0.3) * slot
    part$.jit <- part$.pos + jitter
    part$.hover <- sprintf("%s, %s, %s, %s<br>%s: %s<br>row %s", part$cell_type, part$gene,
                           part$condition, part$replicate, yv, signif(part$.y, 4), part$.row)
    xa <- axis_name("x", i)
    ya <- axis_name("y", i)

    points <- function(fig, p, marker, name) {
      at <- xy(p$.jit, p$.y)
      add_trace(fig, type = point_type, mode = "markers", x = at$x, y = at$y, marker = marker,
                text = p$.hover, hoverinfo = "text", name = name, legendgroup = name,
                showlegend = FALSE, xaxis = xa, yaxis = ya)
    }

    for (f in fill_levels) {
      p <- part[part$.group == f, , drop = FALSE]
      if (!nrow(p)) next
      at <- xy(p$.pos, p$.y)
      fig <- add_trace(fig, type = "box", x = at$x, y = at$y, name = f, legendgroup = f,
                       orientation = if (rotate) "h" else "v", width = slot,
                       boxpoints = if (s$show.outliers) "outliers" else FALSE,
                       fillcolor = rgba(colours[[f]], 0.5),
                       line = list(color = colours[[f]], width = 1.5),
                       marker = list(color = colours[[f]]),
                       hoverinfo = if (rotate) "x+name" else "y+name",
                       showlegend = !f %in% legend_done, xaxis = xa, yaxis = ya)
      legend_done <- c(legend_done, f)
      if (s$add.points) {
        fig <- points(fig, p, list(color = colours[[f]], size = 5 * (s$pt.size %or% 1),
                                   opacity = s$pt.alpha %or% 1,
                                   line = list(color = s$pt.color, width = 1)), f)
      }
    }
    hl <- part[part$.row %in% highlighted, , drop = FALSE]
    if (nrow(hl)) {
      fig <- points(fig, hl, list(color = s$highlight.colour,
                                  size = 7 * (s$highlight.size %or% 1),
                                  opacity = s$highlight.alpha %or% 1), "highlight")
    }

    cat_range <- c(0.5 - pad, length(lv) + 0.5 + pad)
    val_range <- c(
      if (!is.na(user_min)) user_min else if (free_y) inf$low else low_all,
      if (!is.na(user_max)) user_max else if (free_y) inf$high else high_all)
    # Padding belongs to whichever data axis is drawn horizontally.
    if (rotate) {
      cat_range <- c(0.5, length(lv) + 0.5)
      val_range <- val_range + c(-pad, pad)
    }
    cat_axis <- list(range = cat_range, labels = lv)
    val_axis <- list(range = val_range, labels = NULL)
    panels[[i]] <- if (rotate) list(x = val_axis, y = cat_axis) else list(x = cat_axis, y = val_axis)
    shapes <- c(shapes, ref_shapes(s, i, cat_range, rotate))

    st <- inf$st
    if (!is.null(st) && nrow(st)) {
      line <- list(color = s$stat.line.color, width = s$stat.line.width %or% 1)
      seg <- function(p0, v0, p1, v1) {
        a <- xy(p0, v0)
        b <- xy(p1, v1)
        list(type = "line", xref = xa, yref = ya, x0 = a$x, y0 = a$y, x1 = b$x, y1 = b$y,
             line = line)
      }
      pos_of <- function(cluster, group) {
        if (same) return(match(group, lv))
        match(cluster, lv) + (match(group, fill_levels) - (length(fill_levels) + 1) / 2) * slot
      }
      for (k in seq_len(nrow(st))) {
        ends <- sort(c(pos_of(st$cluster[k], st$g1[k]), pos_of(st$cluster[k], st$g2[k])))
        if (length(ends) < 2) next
        ends <- ends + c(inset, -inset)
        at <- st$at[k]
        shapes <- c(shapes, list(seg(ends[1], at, ends[2], at)))
        if (s$stat.bracket.style == "capped") {
          cap <- at - 0.015 * inf$span
          shapes <- c(shapes, list(seg(ends[1], cap, ends[1], at), seg(ends[2], cap, ends[2], at)))
        }
        label <- xy(mean(ends), at + bump * inf$span)
        annotations <- c(annotations, list(list(
          text = stat_label(st$p[k], st$p.adj[k], s), x = label$x, y = label$y, xref = xa,
          yref = ya, showarrow = FALSE, textangle = if (rotate) 90 else 0,
          font = list(size = 11, color = s$stat.line.color))))
      }
    }
  }

  xt <- if (rotate) yv else xv
  yt <- if (rotate) xv else yv
  finish_plot(fig, s, panels, geo, panel_levels, xt, yt,
              free_x = if (rotate) free_y else free_x,
              free_y = if (rotate) free_x else free_y,
              shapes = shapes, annotations = annotations)
}

# Line plot ---------------------------------------------------------------

adjust <- function(v, how, what) {
  if (!nzchar(how)) return(v)
  if (how == "as.factor") return(as.factor(v))
  validate(need(is.numeric(v), paste0(what, " adjustment '", how, "' needs a numeric column.")))
  out <- suppressWarnings(switch(how,
    log2 = log2(v), log = log(v), log10 = log10(v), neg_log10 = -log10(v), log1p = log1p(v),
    abs = abs(v), sqrt = sqrt(v)))
  out[!is.finite(out)] <- NA
  out
}

# Adjusted columns; if any is categorical, all are placed on one categorical axis.
line_axis_values <- function(d, cols, how, what) {
  vals <- lapply(setNames(cols, cols), function(c) adjust(d[[c]], how, what))
  categorical <- !all(vapply(vals, is.numeric, TRUE))
  levels <- NULL
  if (categorical) {
    vals <- lapply(vals, function(v) droplevels(as.factor(v)))
    levels <- unique(unlist(lapply(vals, base::levels)))
    vals <- lapply(vals, as.character)
  }
  list(values = vals, categorical = categorical, levels = levels)
}

build_line <- function(d, s) {
  validate(need(length(s$x.value) && length(s$y.value), "Select at least one X and one Y column."))
  xs <- line_axis_values(d, s$x.value, s$x.adjustment, "X")
  ys <- line_axis_values(d, s$y.value, s$y.adjustment, "Y")
  aggregate_y <- xs$categorical && !ys$categorical

  if (s$order.by && xs$categorical) {
    y1 <- ys$values[[1]]
    y1 <- if (ys$categorical) match(y1, ys$levels) else y1
    score <- tapply(y1, factor(xs$values[[1]], levels = xs$levels), mean, na.rm = TRUE)
    xs$levels <- xs$levels[order(score)]
  }

  single <- length(s$x.value) == 1 && length(s$y.value) == 1 && !ys$categorical
  type <- s$error.bar.type
  interval_ok <- single && (type == "columns" || aggregate_y)
  bound <- function(name) {
    if (nzchar(name)) adjust(d[[name]], s$y.adjustment, "Y")
    else rep(NA_real_, nrow(d))
  }
  lower <- if (interval_ok && type == "columns") bound(s$error.lower)
  upper <- if (interval_ok && type == "columns") bound(s$error.upper)

  facet <- if (nzchar(s$facet.by)) as.character(d[[s$facet.by]]) else rep("", nrow(d))
  panel_levels <- if (nzchar(s$facet.by)) levels(droplevels(as.factor(d[[s$facet.by]]))) else ""
  conditions <- levels(droplevels(d$condition))
  colours <- c(Healthy = s$palette.colours.Healthy, Disease = s$palette.colours.Disease)
  combos <- expand.grid(x = s$x.value, y = s$y.value, stringsAsFactors = FALSE)
  dashes <- c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")
  dashes <- c(s$line.type, setdiff(dashes, s$line.type))
  free_x <- s$facet.scales %in% c("free", "free_x")
  free_y <- s$facet.scales %in% c("free", "free_y")

  mean_or_na <- function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE)

  # One data frame per trace: position, value and interval bounds.
  series <- list()
  for (i in seq_along(panel_levels)) {
    in_panel <- facet == panel_levels[i]
    xlv <- xs$levels
    ylv <- ys$levels
    if (xs$categorical && free_x) {
      xlv <- xlv[xlv %in% unlist(lapply(xs$values, `[`, in_panel))]
    }
    if (ys$categorical && free_y) {
      ylv <- ylv[ylv %in% unlist(lapply(ys$values, `[`, in_panel))]
    }
    for (k in seq_len(nrow(combos))) {
      for (cond in conditions) {
        rows <- which(in_panel & d$condition == cond)
        xv <- xs$values[[combos$x[k]]][rows]
        yv <- ys$values[[combos$y[k]]][rows]
        x <- if (xs$categorical) match(xv, xlv) else xv
        y <- if (ys$categorical) match(yv, ylv) else yv
        keep <- !is.na(x) & !is.na(y)
        rows <- rows[keep]
        x <- x[keep]
        y <- y[keep]
        if (!length(x)) next
        if (aggregate_y) {
          groups <- split(seq_along(x), x)
          pts <- do.call(rbind, lapply(groups, function(g) {
            v <- y[g]
            m <- mean(v)
            n <- length(v)
            lo <- hi <- NA_real_
            if (interval_ok && type == "columns") {
              lo <- mean_or_na(lower[rows[g]])
              hi <- mean_or_na(upper[rows[g]])
            } else if (interval_ok && n > 1) {
              half <- switch(type,
                sd = sd(v),
                sem = sd(v) / sqrt(n),
                ci95 = sd(v) / sqrt(n) *
                  if (s$error.bar.ci.method == "t") qt(0.975, n - 1) else qnorm(0.975))
              lo <- m - half
              hi <- m + half
            }
            data.frame(x = x[g[1]], y = m, lo = lo, hi = hi, n = n)
          }))
          pts <- pts[order(pts$x), ]
        } else {
          with_bounds <- interval_ok && type == "columns"
          pts <- data.frame(x = x, y = y,
                            lo = if (with_bounds) lower[rows] else NA_real_,
                            hi = if (with_bounds) upper[rows] else NA_real_, n = 1)
          pts <- pts[order(if (s$order.by) pts$y else pts$x), ]
        }
        swapped <- which(pts$lo > pts$hi)
        pts[swapped, c("lo", "hi")] <- pts[swapped, c("hi", "lo")]
        label <- if (nrow(combos) == 1) cond else
          paste0(cond, ": ", combos$y[k], if (length(s$x.value) > 1) paste0(" by ", combos$x[k]))
        series[[length(series) + 1]] <- list(
          panel = i, cond = cond, name = label, pts = pts, xlv = xlv,
          dash = dashes[(k - 1) %% length(dashes) + 1])
      }
    }
  }
  validate(need(length(series), "No finite values to plot."))

  ref_y <- split_num(s$hline.intercepts)
  axis_range <- function(values, levels, pad, flip, categorical) {
    if (categorical) {
      r <- c(0.5, max(length(levels), 1) + 0.5)
    } else {
      r <- range(values, finite = TRUE)
      m <- diff(r) * 0.05
      if (m == 0) m <- 0.5
      r <- r + c(-m, m)
    }
    r <- r + c(-1, 1) * (pad %or% 0)
    if (flip) rev(r) else r
  }
  panel_values <- function(i, cols) {
    keep <- if (is.null(i)) series else Filter(function(z) z$panel == i, series)
    unlist(lapply(keep, function(z) unlist(z$pts[cols])))
  }

  geo <- facet_grid_layout(length(panel_levels), s$facet.ncol, s$facet.nrow, TRUE,
                           s$subplot.margin.x, s$subplot.margin.y)
  panels <- shapes <- list()
  for (i in seq_along(panel_levels)) {
    in_panel <- facet == panel_levels[i]
    xlv <- xs$levels
    ylv <- ys$levels
    if (xs$categorical && free_x) {
      xlv <- xlv[xlv %in% unlist(lapply(xs$values, `[`, in_panel))]
    }
    if (ys$categorical && free_y) {
      ylv <- ylv[ylv %in% unlist(lapply(ys$values, `[`, in_panel))]
    }
    xr <- axis_range(panel_values(if (free_x) i, "x"), xlv, s$axis.padding.x, s$flip.x,
                     xs$categorical)
    y_values <- panel_values(if (free_y) i, c("y", "lo", "hi"))
    yr <- axis_range(c(y_values, ref_y), ylv, s$axis.padding.y, s$flip.y, ys$categorical)
    panels[[i]] <- list(x = list(range = xr, labels = xlv), y = list(range = yr, labels = ylv))
    shapes <- c(shapes, ref_shapes(s, i, sort(xr)))
  }

  # plotly.js coerces "NaN" to a missing value; a JSON null would become zero.
  as_error <- function(v) lapply(v, function(z) if (is.na(z)) "NaN" else z)

  fig <- plot_ly()
  legend_done <- character(0)
  for (z in series) {
    pts <- z$pts
    colour <- colours[[z$cond]]
    xa <- axis_name("x", z$panel)
    ya <- axis_name("y", z$panel)
    has <- !is.na(pts$lo) | !is.na(pts$hi)

    if (s$error.ribbon && any(has)) {
      opacity <- min(max(s$error.ribbon.opacity %or% 0.25, 0), 1)
      run <- cumsum(!has)
      for (part in split(pts[has, ], run[has])) {
        if (nrow(part) < 2) next
        edge <- function(fig, values, what, ...) {
          add_trace(fig, type = "scatter", mode = "lines", x = part$x, y = values,
                    line = list(width = 0, color = colour), legendgroup = z$name,
                    name = paste(z$name, what), showlegend = FALSE, hoverinfo = "y+name",
                    xaxis = xa, yaxis = ya, ...)
        }
        fig <- edge(fig, pmax(part$hi, part$y, na.rm = TRUE), "upper")
        fig <- edge(fig, pmin(part$lo, part$y, na.rm = TRUE), "lower", fill = "tonexty",
                    fillcolor = rgba(colour, opacity))
      }
    }

    text <- paste0(
      z$name,
      "<br>x: ", if (xs$categorical) z$xlv[pts$x] else signif(pts$x, 4),
      "<br>y: ", signif(pts$y, 4),
      if (aggregate_y) paste0("<br>n: ", pts$n))
    args <- list(fig, type = "scatter", mode = s$plot.mode, x = pts$x, y = pts$y, name = z$name,
                 legendgroup = z$name, showlegend = !z$name %in% legend_done, text = text,
                 hoverinfo = "text", xaxis = xa, yaxis = ya)
    if (grepl("lines", s$plot.mode)) args$line <- list(color = colour, dash = z$dash, width = 2)
    if (grepl("markers", s$plot.mode)) args$marker <- list(color = colour, size = 8)
    if (s$error.bar && any(has)) {
      plus <- pmax(pts$hi - pts$y, 0)
      minus <- pmax(pts$y - pts$lo, 0)
      plus[has & is.na(plus)] <- 0
      minus[has & is.na(minus)] <- 0
      args$error_y <- list(type = "data", symmetric = FALSE, array = as_error(plus),
                           arrayminus = as_error(minus), color = s$error.bar.colour,
                           thickness = s$error.bar.width %or% 1, width = 4)
    }
    fig <- do.call(add_trace, args)
    legend_done <- c(legend_done, z$name)
  }

  wrap <- function(cols, how) {
    paste(if (nzchar(how)) paste0(how, "(", cols, ")") else cols, collapse = ", ")
  }
  xtitle <- wrap(s$x.value, s$x.adjustment)
  ytitle <- paste0(if (aggregate_y) "mean ", wrap(s$y.value, s$y.adjustment))
  main <- paste(if (aggregate_y) paste("Mean", wrap(s$y.value, s$y.adjustment)) else ytitle,
                "by", xtitle)
  finish_plot(fig, s, panels, geo, if (nzchar(s$facet.by)) panel_levels, xtitle, ytitle,
              free_x, free_y, shapes, list(), main_title = main)
}

# Server ------------------------------------------------------------------

server <- function(input, output, session) {
  output$tbl <- renderDT(
    datatable(dat, filter = "top", options = list(pageLength = 10, scrollX = TRUE)))

  # reactiveVal only invalidates on a changed value, so sorting or paging the
  # table (and its first report of all rows) does not redraw the plots.
  rows <- reactiveVal(seq_len(nrow(dat)))
  # While loading, the table reports no rows once; that is not an empty filter.
  table_ready <- FALSE
  observeEvent(input$tbl_rows_all, {
    shown <- sort(as.integer(unlist(input$tbl_rows_all)))
    if (length(shown)) table_ready <<- TRUE
    if (table_ready) rows(shown)
  }, ignoreNULL = FALSE, ignoreInit = TRUE)
  filtered <- reactive({
    validate(need(length(rows()) > 0, "No rows match the table filters."))
    dat[rows(), , drop = FALSE]
  })

  order_reset <- reactiveVal(0)
  output$box_order_ui <- renderUI({
    order_reset()
    x <- input[["box-x.data"]]
    req(x)
    lv <- levels(dat[[x]])
    if (length(lv) > 20) return(NULL)
    rank_list("X Order", lv, input_id = "box-x.order")
  })
  outputOptions(output, "box_order_ui", suspendWhenHidden = FALSE)

  observeEvent(input[["box-y.data"]], {
    updateNumericInput(session, "box-y.max", value = fitted_max[[input[["box-y.data"]]]])
  }, ignoreInit = TRUE)

  # Collects a panel's controls and applies them according to Auto Update.
  settings <- function(prefix, specs, finalise = identity) {
    ids <- vapply(specs, `[[`, "", "id")
    live <- reactive({
      s <- setNames(lapply(ids, function(id) input[[paste0(prefix, "-", id)]]), ids)
      req(!is.null(s$legend.show))
      finalise(s)
    })
    applied <- reactiveVal(NULL)
    observe({
      if (isTRUE(input[[paste0(prefix, "-auto.update")]])) applied(live())
    }, priority = 10)
    observeEvent(input[[paste0(prefix, "-update")]], applied(live()))

    observeEvent(input[[paste0(prefix, "-reset")]], {
      for (ct in specs) {
        id <- paste0(prefix, "-", ct$id)
        switch(ct$type,
          select = updateSelectInput(session, id, selected = ct$start),
          multi = updateSelectInput(session, id, selected = ct$start),
          number = updateNumericInput(session, id, value = ct$start),
          checkbox = updateCheckboxInput(session, id, value = ct$start),
          color = updateColourInput(session, id, value = ct$start),
          text = updateTextInput(session, id, value = ct$start),
          order = order_reset(isolate(order_reset()) + 1)
        )
      }
      updateCheckboxInput(session, paste0(prefix, "-auto.update"), value = TRUE)
    })
    applied
  }

  box_settings <- settings("box", box_ctls, function(s) {
    # The order list may be absent or still show the previous X column.
    lv <- levels(dat[[s$x.data]])
    if (!setequal(s$x.order, lv)) s$x.order <- lv
    s$x.order <- as.character(unlist(s$x.order))
    # Refitting the Y max box after a Y Data change must not count as a change.
    if (isTRUE(s$y.max %in% fitted_max)) s$y.max <- NA_real_
    s
  })
  line_settings <- settings("line", line_ctls)

  output[["box-plot"]] <- renderPlotly({
    req(box_settings(), input$facet_col)
    build_box(filtered(), box_settings(), input$facet_col)
  })
  output[["line-plot"]] <- renderPlotly({
    req(line_settings())
    build_line(filtered(), line_settings())
  })

  output$box_download <- downloadHandler(
    filename = "box_plot_source_data.csv",
    content = function(file) write.csv(dat[rows(), , drop = FALSE], file, row.names = FALSE)
  )
}

shinyApp(ui, server)
