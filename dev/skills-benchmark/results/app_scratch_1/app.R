library(shiny)
library(bslib)
library(plotly)

full <- readRDS("example_rnaseq.rds")
num_cols <- names(full)[vapply(full, is.numeric, logical(1))]
cat_cols <- setdiff(names(full), num_cols)

col_levels <- function(v) levels(droplevels(as.factor(v)))


# Control definitions ----------------------------------------------------------

ctl <- function(id, label, type, start = NULL, choices = NULL) {
  list(id = id, label = label, type = type, start = start, choices = choices)
}

fonts <- c("Arial", "Balto", "Courier New", "Droid Sans", "Droid Serif", "Droid Sans Mono",
           "Gravitas One", "Old Standard TT", "Open Sans", "Overpass", "PT Sans Narrow",
           "Raleway", "Times New Roman", "Verdana", "sans-serif", "serif", "monospace")
scales_ch <- c("fixed", "free", "free_x", "free_y")
none_ch <- c("(none)" = "")

legend_ctls <- list(
  ctl("legend.show", "Show Legend", "checkbox", TRUE),
  ctl("legend.font.family", "Legend Font", "select", "Arial", fonts),
  ctl("legend.font.color", "Legend Font Color", "color", "#000000"),
  ctl("legend.title.size", "Legend Title Size", "number", 14),
  ctl("legend.text.size", "Legend Text Size", "number", 12)
)

axis_ctls <- function(angle_x) list(
  ctl("axis.title.font.size", "Axis Title Size", "number", 18),
  ctl("axis.title.font.color", "Axis Title Color", "color", "#000000"),
  ctl("axis.title.font.family", "Axis Title Font", "select", "Arial", fonts),
  ctl("axis.showline", "Show Axis Borders", "checkbox", TRUE),
  ctl("axis.mirror", "Mirror Axis Borders", "checkbox", TRUE),
  ctl("show.grid.x", "Show X Gridlines", "checkbox", TRUE),
  ctl("show.grid.y", "Show Y Gridlines", "checkbox", TRUE),
  ctl("grid.color", "Gridline Color", "color", "#CCCCCC"),
  ctl("axis.linecolor", "Axis Line Color", "color", "#000000"),
  ctl("axis.linewidth", "Axis Line Width", "number", 0.5),
  ctl("axis.tickfont.size.x", "X Tick Label Size", "number", 12),
  ctl("axis.tickfont.size.y", "Y Tick Label Size", "number", 12),
  ctl("axis.tickfont.color.x", "X Tick Label Color", "color", "#000000"),
  ctl("axis.tickfont.color.y", "Y Tick Label Color", "color", "#000000"),
  ctl("axis.tickfont.family", "Tick Label Font", "select", "Arial", fonts),
  ctl("axis.tickangle.x", "X Tick Label Angle", "number", angle_x),
  ctl("axis.tickangle.y", "Y Tick Label Angle", "number", 0),
  ctl("axis.ticks", "Tick Position", "select", "outside", c("outside", "inside", none_ch)),
  ctl("axis.tickcolor", "Tick Mark Color", "color", "#000000"),
  ctl("axis.ticklen", "Tick Mark Length", "number", 5),
  ctl("axis.tickwidth", "Tick Mark Width", "number", 1),
  ctl("axis.scientific", "Scientific Notation Ticks", "checkbox", FALSE),
  ctl("axis.padding.x", "X Axis Padding", "number")
)

facet_title_ctls <- list(
  ctl("facet.title.font.size", "Facet Subplot Title Size", "number", 18),
  ctl("facet.title.font.color", "Facet Title Color", "color", "#000000"),
  ctl("facet.title.font.family", "Facet Title Font", "select", "Arial", fonts)
)

line_group <- function(prefix, axis, slopes = FALSE) {
  first <- if (slopes) {
    list(ctl("abline.slopes", "Ab Slopes", "text", ""),
         ctl("abline.intercepts", "Ab Y-intercepts", "text", ""))
  } else {
    list(ctl(paste0(prefix, ".intercepts"), paste0(axis, "-intercepts"), "text", ""))
  }
  lab <- if (slopes) "Ab" else axis
  c(first, list(
    ctl(paste0(prefix, ".colors"), paste(lab, "Colors"), "text", "#000000"),
    ctl(paste0(prefix, ".widths"), paste(lab, "Widths"), "text", "1"),
    ctl(paste0(prefix, ".linetypes"), paste(lab, "Line Types"), "text", "dashed"),
    ctl(paste0(prefix, ".opacities"), paste(lab, "Opacities (0-1)"), "text", "1")
  ))
}
line_ctls <- c(line_group("hline", "Y"), line_group("vline", "X"),
               line_group("abline", "Ab", slopes = TRUE))

box_tabs <- list(
  Data = list(
    ctl("x.data", "X Data", "select", "cell_type", c("cell_type", "gene", "condition", "replicate")),
    ctl("y.data", "Y Data", "select", "log2_cpm", c("log2_cpm", "avg_expression", "neg_log10_pval")),
    ctl("show.outliers", "Show Outliers", "checkbox", TRUE),
    ctl("palette.colours.Healthy", "Healthy Color", "color", "#0072B2"),
    ctl("palette.colours.Disease", "Disease Color", "color", "#D55E00"),
    ctl("x.order", "X Order", "order", col_levels(full$cell_type))
  ),
  Adjustments = list(
    ctl("boxplot.width", "Boxplot Width", "number", 0.8),
    ctl("sort_x", "Sort X By", "text", ""),
    ctl("y.max", "Max Value of Y Axis", "number"),
    ctl("y.min", "Y Axis Min", "number", 0),
    ctl("add.points", "Add Jitter Points", "checkbox", FALSE),
    ctl("pt.size", "Point Size", "number", 1),
    ctl("pt.alpha", "Point Alpha", "number", 1),
    ctl("webgl", "Plot with WebGL", "checkbox", TRUE),
    ctl("jitter.width", "Jitter Width", "number", 0.3),
    ctl("pt.color", "Point Outline Colour", "color", "#000000")
  ),
  Highlight = list(
    ctl("highlight", "Highlight", "text", ""),
    ctl("highlight.colour", "Highlight Colour", "color", "#000000"),
    ctl("highlight.size", "Highlight Size", "number", 1),
    ctl("highlight.alpha", "Highlight Alpha", "number", 1)
  ),
  Facet = list(
    ctl("facet.scale", "Facet Scale", "select", "fixed", scales_ch),
    ctl("facet.ncol", "Columns", "number"),
    ctl("facet.nrow", "Rows", "number"),
    ctl("facet.by.row", "Facet by Row", "checkbox", TRUE),
    ctl("subplot.margin.x", "Subplot Spacing (Horizontal)", "number", 0.03),
    ctl("subplot.margin.y", "Subplot Spacing (Vertical)", "number", 0.1)
  ),
  Stats = list(
    ctl("stats.enabled", "Enable Stats", "checkbox", TRUE),
    ctl("stat.test", "Test", "select", "wilcox.test", c("wilcox.test", "t.test", "kruskal.test", "anova")),
    ctl("stat.p.adjust", "P-value Adjustment", "select", "BH",
        c("holm", "hochberg", "hommel", "bonferroni", "BH", "BY", "fdr", "none")),
    ctl("stat.display", "Display", "select", "p.adj", c("p.adj", "p.value", "symbol")),
    ctl("stat.sig.threshold", "Significance Threshold", "number", 0.05),
    ctl("stat.hide.ns", "Hide Non-Significant", "checkbox", FALSE),
    ctl("stat.paired", "Paired Test", "checkbox", FALSE),
    ctl("stat.pairs", "Comparisons", "multi", NULL, c(none_ch, "Healthy vs Disease")),
    ctl("stat.line.color", "Line Color", "color", "#000000"),
    ctl("stat.line.width", "Line Width", "number", 1),
    ctl("stat.bracket.style", "Bracket Style", "select", "capped", c("capped", "flat")),
    ctl("stat.step.increase", "Bracket Spacing", "number", 0.06),
    ctl("stat.text.bump", "Text Offset", "number", 0.04),
    ctl("stat.bracket.inset", "Bracket Inset", "number", 0.025),
    ctl("stat.per.facet", "Per Facet Panel", "checkbox", TRUE)
  ),
  Legend = legend_ctls,
  Axes = c(list(ctl("rotate", "Rotate (swap X/Y)", "checkbox", FALSE)),
           axis_ctls(-45), facet_title_ctls),
  Lines = line_ctls
)

adjust_ch <- c(none_ch, "log2", "log", "log10", "neg_log10", "log1p", "as.factor", "abs", "sqrt")

line_tabs <- list(
  Data = list(
    ctl("x.value", "X Values", "multi", "cell_type", names(full)),
    ctl("y.value", "Y Values", "multi", "log2_cpm", names(full)),
    ctl("error.bar", "Error Bars", "checkbox", TRUE),
    ctl("error.ribbon", "Error Ribbon", "checkbox", FALSE),
    ctl("error.bar.type", "Error Type", "select", "sem", c("sd", "sem", "ci95", "columns")),
    ctl("error.bar.ci.method", "Confidence Interval Method", "select", "normal", c("normal", "t")),
    ctl("error.lower", "Lower Bound", "select", "", c(none_ch, num_cols)),
    ctl("error.upper", "Upper Bound", "select", "", c(none_ch, num_cols)),
    ctl("order.by", "Order by Y", "checkbox", FALSE),
    ctl("x.adjustment", "X Adjustment", "select", "", adjust_ch),
    ctl("y.adjustment", "Y Adjustment", "select", "", adjust_ch)
  ),
  Facet = list(
    ctl("facet.by", "Facet By", "select", "", c(none_ch, cat_cols)),
    ctl("facet.scales", "Facet Scales", "select", "fixed", scales_ch),
    ctl("facet.nrow", "Rows", "number"),
    ctl("facet.ncol", "Columns", "number"),
    ctl("subplot.margin.x", "Subplot Spacing (Horizontal)", "number", 0.05),
    ctl("subplot.margin.y", "Subplot Spacing (Vertical)", "number", 0.05)
  ),
  Aesthetics = list(
    ctl("plot.mode", "Plot Type", "select", "lines", c("lines", "markers", "lines+markers")),
    ctl("line.type", "Line Type", "select", "solid",
        c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")),
    ctl("palette.colours.Healthy", "Healthy Color", "color", "#0072B2"),
    ctl("palette.colours.Disease", "Disease Color", "color", "#D55E00"),
    ctl("error.bar.colour", "Error Bar Colour", "color", "#000000"),
    ctl("error.bar.width", "Error Bar Width", "number", 1),
    ctl("error.ribbon.opacity", "Ribbon Opacity", "number", 0.25)
  ),
  Legend = legend_ctls,
  Axes = c(
    list(
      ctl("flip.x", "Flip X Axis", "checkbox", FALSE),
      ctl("flip.y", "Flip Y Axis", "checkbox", FALSE),
      ctl("title.font.family", "Title Font", "select", "Arial", fonts),
      ctl("title.font.color", "Title Color", "color", "#000000"),
      ctl("title.font.size", "Title Size", "number", 26),
      ctl("axis.title.horizontal.position", "Title position", "number", 0.5)
    ),
    axis_ctls(0),
    list(ctl("axis.padding.y", "Y Axis Padding", "number")),
    facet_title_ctls
  ),
  Lines = line_ctls
)

flatten_tabs <- function(tabs) {
  out <- unlist(unname(tabs), recursive = FALSE)
  setNames(out, vapply(out, `[[`, "", "id"))
}
box_ctls <- flatten_tabs(box_tabs)
line_ctls_all <- flatten_tabs(line_tabs)


# Helpers ----------------------------------------------------------------------

num <- function(x, default = NA_real_) {
  if (is.null(x) || length(x) != 1 || !is.finite(suppressWarnings(as.numeric(x)))) default else as.numeric(x)
}

hex <- function(col, default = "#000000") {
  tryCatch(rgb(t(col2rgb(col)), maxColorValue = 255), error = function(e) default)
}

rgba <- function(col, alpha) {
  v <- col2rgb(hex(col))
  sprintf("rgba(%d,%d,%d,%g)", v[1], v[2], v[3], alpha)
}

split_csv <- function(s) {
  v <- trimws(strsplit(s %||% "", ",")[[1]])
  v[nzchar(v)]
}

# User text is evaluated only if every call in it is on this list.
safe_funs <- c("(", "c", ":", "+", "-", "*", "/", "^", "%%", "%/%", "==", "!=", "<", ">", "<=",
               ">=", "&", "|", "!", "&&", "||", "%in%", "abs", "log", "log2", "log10", "log1p",
               "sqrt", "exp", "round", "mean", "median", "sum", "sd", "var", "min", "max",
               "length", "quantile", "IQR", "mad", "is.na", "unique")

safe_eval <- function(expr, data) {
  check <- function(e) {
    if (is.call(e)) {
      f <- e[[1]]
      if (!is.name(f) || !as.character(f) %in% c(safe_funs, "n")) {
        stop("function not allowed: ", paste(deparse(f), collapse = ""))
      }
      for (a in as.list(e)[-1]) check(a)
    } else if (is.name(e)) {
      if (!as.character(e) %in% c(names(data), "T", "F")) stop("unknown name: ", as.character(e))
    }
  }
  check(expr)
  funs <- mget(safe_funs, envir = asNamespace("stats"), mode = "function", inherits = TRUE)
  funs$n <- function() nrow(data)
  funs$T <- TRUE
  funs$F <- FALSE
  env <- list2env(funs, parent = emptyenv())
  eval(expr, list2env(as.list(data), parent = env))
}

parse_one <- function(text) {
  p <- tryCatch(parse(text = text, keep.source = FALSE), error = function(e) NULL)
  if (length(p) == 1) p[[1]] else NULL
}

# Returns a logical vector over the rows of `data`.
highlight_rows <- function(spec, data, warn) {
  none <- rep(FALSE, nrow(data))
  spec <- trimws(spec %||% "")
  if (!nzchar(spec)) return(none)
  expr <- parse_one(spec)
  if (is.null(expr)) {
    val <- gsub("^[\"']|[\"']$", "", split_csv(spec))
    if (!anyNA(suppressWarnings(as.numeric(val)))) val <- as.numeric(val)
  } else {
    val <- tryCatch(safe_eval(expr, data), error = function(e) {
      warn(paste("Highlight:", conditionMessage(e)))
      NULL
    })
  }
  if (is.null(val)) return(none)
  if (is.logical(val) && length(val) %in% c(1, nrow(data))) {
    return(rep_len(val %in% TRUE, nrow(data)))
  }
  if (is.numeric(val) || is.character(val)) return(rownames(data) %in% as.character(val))
  warn("Highlight: the expression does not select rows.")
  none
}

facet_layout <- function(n, nrow, ncol, byrow, mx, my) {
  nrow <- floor(num(nrow))
  ncol <- floor(num(ncol))
  if (!is.na(nrow) && nrow < 1) nrow <- NA
  if (!is.na(ncol) && ncol < 1) ncol <- NA
  if (is.na(ncol)) {
    ncol <- if (!is.na(nrow)) ceiling(n / nrow) else if (n <= 3) n else if (n <= 8) ceiling(n / 2) else ceiling(sqrt(n))
  }
  ncol <- min(ncol, n)
  if (is.na(nrow) || nrow * ncol < n) nrow <- ceiling(n / ncol)
  nrow <- min(nrow, n)
  gap <- function(m, k) if (k > 1) min(max(num(m, 0), 0), 0.8 / (k - 1)) else 0
  mx <- gap(mx, ncol)
  my <- gap(my, nrow)
  w <- (1 - mx * (ncol - 1)) / ncol
  h <- (1 - my * (nrow - 1)) / nrow
  i <- seq_len(n) - 1
  row <- if (byrow) i %/% ncol else i %% nrow
  col <- if (byrow) i %% ncol else i %/% nrow
  data.frame(
    x0 = col * (w + mx), x1 = pmin(col * (w + mx) + w, 1),
    y0 = pmax(1 - row * (h + my) - h, 0), y1 = 1 - row * (h + my),
    bottom = row == ave(row, col, FUN = max),
    left = col == ave(col, row, FUN = min)
  )
}

axis_ref <- function(letter, i) paste0(letter, if (i == 1) "" else i)

axis_style <- function(o, s, numeric_axis) {
  k <- function(id) o[[paste0(id, ".", s)]]
  a <- list(
    showline = o$axis.showline, mirror = o$axis.mirror,
    linecolor = o$axis.linecolor, linewidth = num(o$axis.linewidth, 0.5),
    showgrid = k("show.grid"), gridcolor = o$grid.color, zeroline = FALSE,
    ticks = o$axis.ticks, tickcolor = o$axis.tickcolor,
    ticklen = num(o$axis.ticklen, 5), tickwidth = num(o$axis.tickwidth, 1),
    tickangle = num(k("axis.tickangle"), 0),
    tickfont = list(size = num(k("axis.tickfont.size"), 12), color = k("axis.tickfont.color"),
                    family = o$axis.tickfont.family),
    automargin = FALSE
  )
  if (numeric_axis && isTRUE(o$axis.scientific)) {
    a <- c(a, list(tickformat = ".2e", exponentformat = "e"))
  }
  a
}

# Reference lines for one panel. u is the data x axis and v the data y axis.
ref_shapes <- function(o, xa, ya, urange, swap, warn) {
  numbers <- function(id) {
    raw <- split_csv(o[[id]])
    val <- suppressWarnings(as.numeric(raw))
    if (anyNA(val)) warn(paste("Reference lines: non-numeric value ignored in", id))
    val[!is.na(val)]
  }
  pick <- function(id, i, default) {
    v <- split_csv(o[[id]])
    if (length(v)) v[(i - 1) %% length(v) + 1] else default
  }
  dashes <- c(solid = "solid", dashed = "dash", dotted = "dot", dotdash = "dashdot",
              longdash = "longdash", twodash = "longdashdot")
  style <- function(prefix, i) {
    lt <- pick(paste0(prefix, ".linetypes"), i, "dashed")
    list(color = hex(pick(paste0(prefix, ".colors"), i, "#000000")),
         width = num(pick(paste0(prefix, ".widths"), i, "1"), 1),
         dash = if (lt %in% names(dashes)) dashes[[lt]] else "dash")
  }
  shape <- function(prefix, i, u, v, uref, vref) {
    s <- list(type = "line", line = style(prefix, i),
              opacity = min(max(num(pick(paste0(prefix, ".opacities"), i, "1"), 1), 0), 1))
    xs <- if (swap) v else u
    ys <- if (swap) u else v
    c(s, list(x0 = xs[1], x1 = xs[2], y0 = ys[1], y1 = ys[2],
              xref = if (swap) vref else uref, yref = if (swap) uref else vref))
  }
  u_axis <- if (swap) ya else xa
  v_axis <- if (swap) xa else ya
  out <- list()
  h <- numbers("hline.intercepts")
  for (i in seq_along(h)) {
    out <- c(out, list(shape("hline", i, c(0, 1), c(h[i], h[i]), paste(u_axis, "domain"), v_axis)))
  }
  v <- numbers("vline.intercepts")
  for (i in seq_along(v)) {
    out <- c(out, list(shape("vline", i, c(v[i], v[i]), c(0, 1), u_axis, paste(v_axis, "domain"))))
  }
  slope <- numbers("abline.slopes")
  icept <- numbers("abline.intercepts")
  if (length(slope) && length(icept)) {
    for (i in seq_len(max(length(slope), length(icept)))) {
      m <- slope[(i - 1) %% length(slope) + 1]
      b <- icept[(i - 1) %% length(icept) + 1]
      out <- c(out, list(shape("abline", i, urange, b + m * urange, u_axis, v_axis)))
    }
  }
  out
}

# Screen axis definitions, facet titles, axis titles, margins and legend shared by both plots.
compose <- function(o, traces, grid, panels, shapes, annotations, xtitle, ytitle, extra = list()) {
  layout <- list()
  xchars <- ychars <- 1
  for (i in seq_along(panels)) {
    p <- panels[[i]]
    g <- grid[i, ]
    for (s in c("x", "y")) {
      spec <- p[[s]]
      a <- axis_style(o, s, is.null(spec$text))
      a$domain <- if (s == "x") c(g$x0, g$x1) else c(g$y0, g$y1)
      a$anchor <- axis_ref(if (s == "x") "y" else "x", i)
      a$range <- I(spec$range)
      a$type <- "linear"
      a$showticklabels <- spec$labels
      if (!is.null(spec$text)) {
        a$tickmode <- "array"
        a$tickvals <- I(seq_along(spec$text))
        a$ticktext <- I(spec$text)
      }
      chars <- if (!is.null(spec$text)) max(nchar(spec$text), 1) else if (isTRUE(o$axis.scientific)) 8 else 5
      if (s == "x") xchars <- max(xchars, chars) else ychars <- max(ychars, chars)
      layout[[paste0(s, "axis", if (i == 1) "" else i)]] <- a
    }
    if (!is.null(p$title)) {
      annotations <- c(annotations, list(list(
        text = p$title, x = (g$x0 + g$x1) / 2, y = g$y1, xref = "paper", yref = "paper",
        xanchor = "center", yanchor = "bottom", showarrow = FALSE,
        font = list(size = num(o$facet.title.font.size, 18), color = o$facet.title.font.color,
                    family = o$facet.title.font.family))))
    }
  }

  extent <- function(chars, s, along, across) {
    size <- num(o[[paste0("axis.tickfont.size.", s)]], 12)
    angle <- num(o[[paste0("axis.tickangle.", s)]], 0) * pi / 180
    chars * size * 0.6 * abs(along(angle)) + size * 1.3 * abs(across(angle)) +
      num(o$axis.ticklen, 5) + 4
  }
  xext <- extent(xchars, "x", sin, cos)
  yext <- extent(ychars, "y", cos, sin)
  tsize <- num(o$axis.title.font.size, 18)
  tfont <- list(size = tsize, color = o$axis.title.font.color, family = o$axis.title.font.family)
  annotations <- c(annotations, list(
    list(text = xtitle, x = 0.5, y = 0, xref = "paper", yref = "paper", xanchor = "center",
         yanchor = "top", yshift = -xext, showarrow = FALSE, font = tfont),
    list(text = ytitle, x = 0, y = 0.5, xref = "paper", yref = "paper", xanchor = "right",
         yanchor = "middle", xshift = -yext, textangle = -90, showarrow = FALSE, font = tfont)
  ))

  lfont <- function(size) list(size = size, color = o$legend.font.color, family = o$legend.font.family)
  top <- if (is.null(panels[[1]]$title)) 15 else num(o$facet.title.font.size, 18) * 1.5 + 8
  if (!is.null(extra$title)) top <- top + num(o$title.font.size, 26) * 1.5
  layout <- c(layout, extra, list(
    shapes = shapes, annotations = annotations,
    showlegend = o$legend.show,
    legend = list(title = list(text = "condition", font = lfont(num(o$legend.title.size, 14))),
                  font = lfont(num(o$legend.text.size, 12))),
    margin = list(l = yext + tsize * 1.5 + 10, r = 15, b = xext + tsize * 1.5 + 10, t = top),
    hovermode = "closest", boxmode = "overlay"
  ))
  as_figure(traces, layout)
}

as_figure <- function(traces, layout) {
  if (!length(traces)) traces <- list(list(type = "scatter", mode = "markers", x = list(), y = list()))
  fig <- plotly::as_widget(list(data = traces, layout = layout))
  plotly::config(fig, displaylogo = FALSE, toImageButtonOptions = list(format = "svg"))
}

message_figure <- function(text) {
  as_figure(list(), list(
    xaxis = list(visible = FALSE), yaxis = list(visible = FALSE),
    annotations = list(list(text = text, xref = "paper", yref = "paper", x = 0.5, y = 0.5,
                            showarrow = FALSE))))
}

row_text <- function(data) {
  cols <- lapply(names(data), function(n) paste0(n, ": ", data[[n]]))
  paste0("row: ", rownames(data), "<br>", do.call(paste, c(cols, sep = "<br>")))
}


# Box plot ---------------------------------------------------------------------

test_p <- function(values, test, paired, warn) {
  if (length(values) < 2 || any(lengths(values) == 0)) return(NA_real_)
  if (paired && test %in% c("wilcox.test", "t.test") && length(values[[1]]) != length(values[[2]])) {
    warn("Paired test skipped where the two groups differ in size.")
    return(NA_real_)
  }
  p <- tryCatch(suppressWarnings(switch(
    test,
    wilcox.test = wilcox.test(values[[1]], values[[2]], paired = paired)$p.value,
    t.test = t.test(values[[1]], values[[2]], paired = paired)$p.value,
    kruskal.test = kruskal.test(values)$p.value,
    anova = anova(lm(unlist(values) ~ factor(rep(seq_along(values), lengths(values)))))[["Pr(>F)"]][1]
  )), error = function(e) NA_real_)
  if (is.finite(p)) p else NA_real_
}

# Comparisons within one set of rows. Groups are identified by x level and condition.
comparisons <- function(d, o, split, warn) {
  omnibus <- o$stat.test %in% c("kruskal.test", "anova")
  wanted <- setdiff(o$stat.pairs, "")
  blocks <- if (split) unique(d$.x) else "all"
  out <- list()
  for (b in blocks) {
    s <- if (split) d[d$.x == b, ] else d
    g <- if (split) s$condition else factor(s$.x, levels = o$x.order)
    g <- droplevels(as.factor(g))
    if (nlevels(g) < 2) next
    values <- split(s$.y, g)
    sets <- if (omnibus) list(levels(g)) else combn(levels(g), 2, simplify = FALSE)
    for (set in sets) {
      if (!omnibus && length(wanted) &&
          !any(c(paste(set, collapse = " vs "), paste(rev(set), collapse = " vs ")) %in% wanted)) next
      p <- test_p(values[set], o$stat.test, isTRUE(o$stat.paired), warn)
      out <- c(out, list(data.frame(block = b, first = set[1], last = set[length(set)], p = p)))
    }
  }
  do.call(rbind, out)
}

p_labels <- function(p, padj, display, threshold) {
  shown <- if (display == "p.value") p else padj
  lab <- if (display == "symbol") {
    ifelse(padj <= 1e-4, "****", ifelse(padj <= 1e-3, "***", ifelse(padj <= 0.01, "**", "*")))
  } else {
    formatC(shown, format = "g", digits = 2)
  }
  ifelse(padj > threshold, "ns", lab)
}

build_box <- function(data, o, facet) {
  warns <- character()
  warn <- function(m) warns <<- union(warns, m)
  done <- function(fig, fit = NA_real_) list(fig = fig, warnings = warns, fit = fit)
  data <- data[is.finite(data[[o$y.data]]), , drop = FALSE]
  if (!nrow(data)) return(done(message_figure("No rows match the filter")))

  data$.x <- as.character(data[[o$x.data]])
  data$.y <- data[[o$y.data]]
  xlev <- intersect(union(o$x.order, col_levels(data[[o$x.data]])), data$.x)
  if (nzchar(trimws(o$sort_x %||% ""))) {
    expr <- parse_one(o$sort_x)
    keys <- tryCatch({
      if (is.null(expr)) stop("not a valid R expression")
      vapply(xlev, function(l) {
        v <- safe_eval(expr, data[data$.x == l, names(full), drop = FALSE])
        if (length(v) != 1) stop("the expression must give one value per group")
        as.numeric(v)
      }, numeric(1))
    }, error = function(e) {
      warn(paste("Sort X By:", conditionMessage(e)))
      NULL
    })
    if (!is.null(keys)) xlev <- xlev[order(keys)]
  }

  conds <- col_levels(data$condition)
  split <- o$x.data != "condition"
  k <- if (split) length(conds) else 1
  width <- min(max(num(o$boxplot.width, 0.8), 0.01), 1)
  bw <- width / k
  offset <- setNames(if (split) (seq_along(conds) - (k + 1) / 2) * bw else rep(0, length(conds)), conds)

  flev <- col_levels(data[[facet]])
  data$.f <- as.character(data[[facet]])
  grid <- facet_layout(length(flev), o$facet.nrow, o$facet.ncol, isTRUE(o$facet.by.row),
                       o$subplot.margin.x, o$subplot.margin.y)
  free_u <- o$facet.scale %in% c("free", "free_x")
  free_v <- o$facet.scale %in% c("free", "free_y")
  panel_levels <- lapply(flev, function(f) {
    if (free_u) xlev[xlev %in% data$.x[data$.f == f]] else xlev
  })

  # Tests
  stats <- NULL
  if (isTRUE(o$stats.enabled)) {
    if (isTRUE(o$stat.per.facet)) {
      stats <- do.call(rbind, lapply(flev, function(f) {
        r <- comparisons(data[data$.f == f, ], o, split, warn)
        if (!is.null(r)) cbind(r, panel = f)
      }))
      if (!is.null(stats)) stats$padj <- p.adjust(stats$p, o$stat.p.adjust)
    } else {
      r <- comparisons(data, o, split, warn)
      if (!is.null(r)) {
        r$padj <- p.adjust(r$p, o$stat.p.adjust)
        stats <- do.call(rbind, lapply(flev, function(f) cbind(r, panel = f)))
      }
    }
  }
  threshold <- num(o$stat.sig.threshold, 0.05)
  if (!is.null(stats)) {
    stats <- stats[!is.na(stats$p), ]
    stats$label <- p_labels(stats$p, stats$padj, o$stat.display, threshold)
    if (isTRUE(o$stat.hide.ns)) stats <- stats[stats$padj <= threshold, ]
  }

  # Vertical extent and bracket levels
  y_min <- num(o$y.min)
  y_max <- num(o$y.max)
  if (!is.na(y_min) && !is.na(y_max) && y_max <= y_min) {
    warn("Y axis maximum is not above the minimum, so the maximum was fitted to the data.")
    y_max <- NA_real_
  }
  step_frac <- num(o$stat.step.increase, 0.06)
  bump_frac <- num(o$stat.text.bump, 0.04)
  place <- lapply(seq_along(flev), function(i) {
    d <- data[data$.f == flev[i], ]
    ref <- if (free_v) d$.y else data$.y
    lo <- if (is.na(y_min)) min(ref) else y_min
    span <- max(ref) - lo
    if (span <= 0) span <- 1
    levs <- panel_levels[[i]]
    u <- match(d$.x, levs) + offset[as.character(d$condition)]
    top <- max(d$.y) + 0.05 * span
    br <- if (!is.null(stats)) stats[stats$panel == flev[i], ] else NULL
    if (!is.null(br) && nrow(br)) {
      pos <- function(block, group) {
        if (split) match(block, levs) + offset[group] else match(group, levs)
      }
      br$u1 <- unname(mapply(pos, br$block, br$first))
      br$u2 <- unname(mapply(pos, br$block, br$last))
      br <- br[!is.na(br$u1) & !is.na(br$u2), ]
      br <- br[order(abs(br$u2 - br$u1), pmin(br$u1, br$u2)), ]
      br$level <- NA_real_
      for (j in seq_len(nrow(br))) {
        ends <- sort(c(br$u1[j], br$u2[j]))
        level <- max(d$.y[u >= ends[1] - 1e-8 & u <= ends[2] + 1e-8]) + step_frac * span
        prev <- seq_len(j - 1)
        clash <- prev[pmin(br$u1, br$u2)[prev] <= ends[2] & pmax(br$u1, br$u2)[prev] >= ends[1]]
        if (length(clash)) level <- max(level, br$level[clash] + step_frac * span)
        br$level[j] <- level
      }
      if (nrow(br)) top <- max(top, br$level + (bump_frac + 0.04) * span)
    }
    list(br = br, span = span, top = top, lo = lo - if (is.na(y_min)) 0.05 * span else 0)
  })
  tops <- vapply(place, `[[`, 0, "top")
  lows <- vapply(place, `[[`, 0, "lo")
  if (!free_v) {
    tops[] <- max(tops)
    lows[] <- min(lows)
  }
  fit <- ceiling(max(tops) * 100) / 100
  if (!is.na(y_max)) tops[] <- y_max

  swap <- isTRUE(o$rotate)
  show_out <- isTRUE(o$show.outliers)
  gl <- isTRUE(o$webgl) && nrow(data) >= 5000
  hl <- highlight_rows(o$highlight, data[names(full)], warn)
  jitter <- ((as.integer(rownames(data)) * 0.6180339887) %% 1 - 0.5) * max(num(o$jitter.width, 0.3), 0) * bw
  text <- row_text(data[names(full)])
  colours <- setNames(vapply(conds, function(g) hex(o[[paste0("palette.colours.", g)]] %||% "#999999"), ""), conds)
  xy <- function(u, v) if (swap) list(x = I(unname(v)), y = I(unname(u))) else list(x = I(unname(u)), y = I(unname(v)))
  pad <- num(o$axis.padding.x)

  traces <- shapes <- annotations <- panels <- list()
  seen <- character()
  for (i in seq_along(flev)) {
    xa <- axis_ref("x", i)
    ya <- axis_ref("y", i)
    levs <- panel_levels[[i]]
    in_panel <- data$.f == flev[i]
    for (g in conds) {
      rows <- which(in_panel & data$condition == g)
      if (!length(rows)) next
      d <- data[rows, ]
      u <- match(d$.x, levs) + offset[[g]]
      traces <- c(traces, list(c(
        list(type = "box", name = g, legendgroup = g, showlegend = !g %in% seen,
             xaxis = xa, yaxis = ya, width = bw * 0.92, orientation = if (swap) "h" else "v",
             boxpoints = if (show_out) "outliers" else FALSE,
             fillcolor = colours[[g]], line = list(color = "#222222", width = 1),
             marker = list(color = colours[[g]], size = 6),
             hoverinfo = if (swap) "x+name" else "y+name"),
        xy(u, d$.y))))
      seen <- union(seen, g)

      points <- function(keep, fill, size, alpha, outline) {
        c(list(type = if (gl) "scattergl" else "scatter", mode = "markers", name = g,
               legendgroup = g, showlegend = FALSE, xaxis = xa, yaxis = ya,
               text = I(text[rows][keep]), hoverinfo = "text",
               marker = list(color = fill, size = 5 * max(size, 0), opacity = min(max(alpha, 0), 1),
                             line = list(color = outline, width = 0.7))),
          xy((u + jitter[rows])[keep], d$.y[keep]))
      }
      if (isTRUE(o$add.points)) {
        traces <- c(traces, list(points(rep(TRUE, length(rows)), colours[[g]], num(o$pt.size, 1),
                                        num(o$pt.alpha, 1), o$pt.color)))
      }
      if (any(hl[rows])) {
        traces <- c(traces, list(points(hl[rows], o$highlight.colour, num(o$highlight.size, 1),
                                        num(o$highlight.alpha, 1), o$highlight.colour)))
      }
    }

    br <- place[[i]]$br
    if (!is.null(br) && nrow(br)) {
      span <- place[[i]]$span
      inset <- num(o$stat.bracket.inset, 0.025)
      line <- list(color = o$stat.line.color, width = num(o$stat.line.width, 1))
      seg <- function(u0, u1, v0, v1) {
        a <- if (swap) list(x0 = v0, x1 = v1, y0 = u0, y1 = u1) else list(x0 = u0, x1 = u1, y0 = v0, y1 = v1)
        c(list(type = "line", xref = xa, yref = ya, line = line), a)
      }
      for (j in seq_len(nrow(br))) {
        ends <- sort(c(br$u1[j], br$u2[j]))
        if (diff(ends) > 2 * inset) ends <- ends + c(inset, -inset)
        v <- br$level[j]
        shapes <- c(shapes, list(seg(ends[1], ends[2], v, v)))
        if (o$stat.bracket.style == "capped") {
          shapes <- c(shapes, list(seg(ends[1], ends[1], v - 0.015 * span, v),
                                   seg(ends[2], ends[2], v - 0.015 * span, v)))
        }
        at <- xy(mean(ends), v + bump_frac * span)
        annotations <- c(annotations, list(list(
          text = br$label[j], x = unclass(at$x), y = unclass(at$y), xref = xa, yref = ya,
          showarrow = FALSE, textangle = if (swap) 90 else 0,
          font = list(size = 12, color = o$stat.line.color))))
      }
    }

    n <- max(length(levs), 1)
    shapes <- c(shapes, ref_shapes(o, xa, ya, c(0.4, n + 0.6), swap, warn))

    g <- grid[i, ]
    u_axis <- list(text = levs, range = c(0.4, n + 0.6), labels = free_u || if (swap) g$left else g$bottom)
    v_axis <- list(range = c(lows[i], tops[i]), labels = free_v || if (swap) g$bottom else g$left)
    sx <- if (swap) v_axis else u_axis
    sy <- if (swap) u_axis else v_axis
    if (!is.na(pad)) {
      sx$range <- if (swap) sx$range + c(-pad, pad) else c(1 - pad, n + pad)
    }
    panels[[i]] <- list(x = sx, y = sy, title = flev[i])
  }

  titles <- c(o$x.data, o$y.data)
  if (swap) titles <- rev(titles)
  done(compose(o, traces, grid, panels, shapes, annotations, titles[1], titles[2]), fit)
}


# Line plot --------------------------------------------------------------------

adjust <- function(v, how, name, warn) {
  if (!nzchar(how %||% "")) return(v)
  if (how == "as.factor") return(as.factor(v))
  if (!is.numeric(v)) {
    warn(paste0("Adjustment '", how, "' skipped for non-numeric column ", name, "."))
    return(v)
  }
  out <- suppressWarnings(switch(how, log2 = log2(v), log = log(v), log10 = log10(v),
                                 neg_log10 = -log10(v), log1p = log1p(v), abs = abs(v), sqrt = sqrt(v)))
  if (any(!is.finite(out))) {
    warn(paste0(how, " of ", name, " gave non-finite values; those rows were dropped."))
    out[!is.finite(out)] <- NA
  }
  out
}

build_line <- function(data, o) {
  warns <- character()
  warn <- function(m) warns <<- union(warns, m)
  done <- function(fig) list(fig = fig, warnings = warns)
  xs <- o$x.value
  ys <- o$y.value
  if (!length(xs) || !length(ys)) return(done(message_figure("Choose at least one X and one Y column")))
  if (!nrow(data)) return(done(message_figure("No rows match the filter")))

  # Each axis is either numeric or a shared set of categories.
  prepare <- function(cols, how) {
    vals <- setNames(lapply(cols, function(n) adjust(data[[n]], how, n, warn)), cols)
    categorical <- !all(vapply(vals, is.numeric, logical(1)))
    levs <- NULL
    if (categorical) {
      vals <- lapply(vals, as.factor)
      levs <- unique(unlist(lapply(vals, col_levels)))
      vals <- lapply(vals, function(v) match(as.character(v), levs))
    }
    list(vals = vals, levels = levs, categorical = categorical)
  }
  xp <- prepare(xs, o$x.adjustment)
  yp <- prepare(ys, o$y.adjustment)
  aggregate_y <- xp$categorical && !yp$categorical
  type <- o$error.bar.type

  if (isTRUE(o$order.by) && xp$categorical) {
    u <- unlist(xp$vals[rep(seq_along(xs), times = length(ys))], use.names = FALSE)
    v <- unlist(yp$vals[rep(seq_along(ys), each = length(xs))], use.names = FALSE)
    ord <- order(tapply(v, factor(u, levels = seq_along(xp$levels)), mean, na.rm = TRUE))
    xp$levels <- xp$levels[ord]
    xp$vals <- lapply(xp$vals, function(z) match(z, ord))
  }

  wanted <- isTRUE(o$error.bar) || isTRUE(o$error.ribbon)
  lo <- hi <- NULL
  intervals <- wanted && length(xs) == 1 && length(ys) == 1 && !yp$categorical &&
    (xp$categorical || type == "columns")
  if (wanted && !intervals) {
    warn("Error bars and ribbons need a single X and Y, and a categorical X unless the type is 'columns'.")
  }
  if (intervals && type == "columns") {
    if (nzchar(o$error.lower) && nzchar(o$error.upper)) {
      lo <- adjust(data[[o$error.lower]], o$y.adjustment, o$error.lower, warn)
      hi <- adjust(data[[o$error.upper]], o$y.adjustment, o$error.upper, warn)
      if (!is.numeric(lo) || !is.numeric(hi)) intervals <- FALSE
    } else {
      warn("Choose both a lower and an upper bound column.")
      intervals <- FALSE
    }
  }

  facet <- o$facet.by
  if (nzchar(facet)) {
    f <- droplevels(addNA(as.factor(data[[facet]]), ifany = TRUE))
    flev <- levels(f)
    flev[is.na(flev)] <- "NA"
    pid <- as.integer(f)
  } else {
    flev <- ""
    pid <- rep(1L, nrow(data))
  }
  grid <- facet_layout(length(flev), o$facet.nrow, o$facet.ncol, TRUE,
                       o$subplot.margin.x, o$subplot.margin.y)

  conds <- col_levels(data$condition)
  combos <- expand.grid(x = xs, y = ys, stringsAsFactors = FALSE)
  summarise <- function(rows, xn, yn) {
    d <- data.frame(u = xp$vals[[xn]][rows], v = yp$vals[[yn]][rows],
                    lo = if (is.null(lo)) rep(NA_real_, length(rows)) else lo[rows],
                    hi = if (is.null(hi)) rep(NA_real_, length(rows)) else hi[rows])
    d <- d[!is.na(d$u) & !is.na(d$v), ]
    if (!nrow(d)) return(NULL)
    if (aggregate_y) {
      s <- do.call(rbind, lapply(split(d, d$u), function(g) {
        data.frame(u = g$u[1], v = mean(g$v), n = nrow(g), sd = sd(g$v),
                   lo = mean(g$lo, na.rm = TRUE), hi = mean(g$hi, na.rm = TRUE))
      }))
    } else {
      s <- cbind(d, n = 1, sd = NA_real_)
    }
    s <- s[if (isTRUE(o$order.by) && !xp$categorical) order(s$v) else order(s$u), ]
    s$plus <- s$minus <- NA_real_
    if (intervals) {
      if (type == "columns") {
        lower <- pmin(s$lo, s$hi)
        upper <- pmax(s$lo, s$hi)
        s$plus <- pmax(upper - s$v, 0)
        s$minus <- pmax(s$v - lower, 0)
      } else {
        sem <- s$sd / sqrt(s$n)
        half <- switch(type, sd = s$sd, sem = sem,
                       ci95 = sem * if (o$error.bar.ci.method == "t") qt(0.975, pmax(s$n - 1, 1)) else qnorm(0.975))
        s$plus <- s$minus <- half
      }
    }
    s
  }

  series <- list()
  for (i in seq_along(flev)) {
    for (g in conds) {
      for (j in seq_len(nrow(combos))) {
        rows <- which(pid == i & data$condition == g)
        s <- summarise(rows, combos$x[j], combos$y[j])
        if (!is.null(s)) series <- c(series, list(list(panel = i, cond = g, combo = j, s = s)))
      }
    }
  }
  if (!length(series)) return(done(message_figure("Nothing to plot")))

  dash_types <- c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")
  dash_start <- match(o$line.type, dash_types)
  label_x <- function(u) if (xp$categorical) xp$levels[u] else signif(u, 4)
  label_y <- function(v) if (yp$categorical) yp$levels[v] else signif(v, 4)
  type_label <- c(sd = "SD", sem = "SEM", ci95 = "95% CI", columns = "bounds")[[type]]

  ribbons <- lines <- list()
  seen <- character()
  for (z in series) {
    s <- z$s
    g <- z$cond
    colour <- hex(o[[paste0("palette.colours.", g)]] %||% "#999999")
    name <- if (nrow(combos) > 1) paste0(g, " (", combos$y[z$combo], " by ", combos$x[z$combo], ")") else g
    xa <- axis_ref("x", z$panel)
    ya <- axis_ref("y", z$panel)
    base <- list(type = "scatter", name = name, legendgroup = name, xaxis = xa, yaxis = ya)

    if (intervals && isTRUE(o$error.ribbon)) {
      ok <- is.finite(s$plus) & is.finite(s$minus)
      run <- cumsum(c(TRUE, diff(ok) != 0))
      for (idx in split(seq_along(ok)[ok], run[ok])) {
        if (length(idx) < 2) next
        low <- s$v[idx] - s$minus[idx]
        high <- s$v[idx] + s$plus[idx]
        edge <- c(base, list(mode = "lines", showlegend = FALSE, line = list(width = 0, color = colour),
                             x = I(s$u[idx]), hoverinfo = "text"))
        fill <- rgba(colour, min(max(num(o$error.ribbon.opacity, 0.25), 0), 1))
        ribbons <- c(ribbons, list(
          c(edge, list(y = I(low), text = I(paste0(name, "<br>lower: ", signif(low, 4))))),
          c(edge, list(y = I(high), fill = "tonexty", fillcolor = fill,
                       text = I(paste0(name, "<br>upper: ", signif(high, 4)))))))
      }
    }

    mode <- if (nrow(s) == 1 && o$plot.mode == "lines") "lines+markers" else o$plot.mode
    hover <- paste0(name, "<br>", combos$x[z$combo], ": ", label_x(s$u), "<br>",
                    if (aggregate_y) "mean " else "", combos$y[z$combo], ": ", label_y(s$v))
    if (aggregate_y) hover <- paste0(hover, "<br>n: ", s$n)
    if (intervals) {
      hover <- paste0(hover, "<br>", type_label, ": ",
                      if (type == "columns") {
                        paste(signif(s$v - s$minus, 4), "to", signif(s$v + s$plus, 4))
                      } else signif(s$plus, 4))
    }
    trace <- c(base, list(
      mode = mode, showlegend = !name %in% seen, x = I(s$u), y = I(s$v),
      text = I(hover), hoverinfo = "text"))
    if (grepl("lines", mode)) {
      trace$line <- list(color = colour, width = 2,
                         dash = dash_types[(dash_start + z$combo - 2) %% length(dash_types) + 1])
    }
    if (grepl("markers", mode)) trace$marker <- list(color = colour, size = 8)
    if (intervals && isTRUE(o$error.bar)) {
      trace$error_y <- list(type = "data", symmetric = FALSE, array = I(s$plus), arrayminus = I(s$minus),
                            color = o$error.bar.colour, thickness = num(o$error.bar.width, 1), width = 4)
    }
    lines <- c(lines, list(trace))
    seen <- union(seen, name)
  }

  free_x <- o$facet.scales %in% c("free", "free_x")
  free_y <- o$facet.scales %in% c("free", "free_y")
  extent_of <- function(list_of, what) {
    vals <- unlist(lapply(list_of, function(z) {
      s <- z$s
      if (what == "u") s$u else c(s$v, if (intervals) c(s$v - s$minus, s$v + s$plus))
    }))
    range(vals[is.finite(vals)])
  }
  # Category panels with free scales show only the categories present in that panel.
  remap <- function(traces, i, axis, key) {
    ref <- axis_ref(axis, i)
    mine <- vapply(traces, function(t) t[[paste0(key, "axis")]] == ref, logical(1))
    present <- sort(unique(unlist(lapply(traces[mine], function(t) unclass(t[[key]])))))
    traces[mine] <- lapply(traces[mine], function(t) {
      t[[key]] <- I(match(unclass(t[[key]]), present))
      t
    })
    list(traces = traces, present = present)
  }

  traces <- c(ribbons, lines)
  panels <- shapes <- list()
  for (i in seq_along(flev)) {
    own <- Filter(function(z) z$panel == i, series)
    axis_spec <- function(p, free, what, padding, flip) {
      src <- if (free && length(own)) own else series
      text <- p$levels
      if (p$categorical && free) {
        r <- remap(traces, i, if (what == "u") "x" else "y", if (what == "u") "x" else "y")
        traces <<- r$traces
        text <- p$levels[r$present]
      }
      if (p$categorical) {
        pad <- if (is.na(padding)) 0.4 else padding
        range <- c(1 - pad, max(length(text), 1) + pad)
      } else {
        range <- extent_of(src, what)
        pad <- if (!is.na(padding)) padding else if (diff(range) > 0) 0.05 * diff(range) else 0.5
        range <- range + c(-pad, pad)
      }
      list(text = text, range = if (isTRUE(flip)) rev(range) else range)
    }
    g <- grid[i, ]
    sx <- axis_spec(xp, free_x, "u", num(o$axis.padding.x), o$flip.x)
    sy <- axis_spec(yp, free_y, "v", num(o$axis.padding.y), o$flip.y)
    sx$labels <- free_x || g$bottom
    sy$labels <- free_y || g$left
    panels[[i]] <- list(x = sx, y = sy, title = if (nzchar(facet)) flev[i])
    shapes <- c(shapes, ref_shapes(o, axis_ref("x", i), axis_ref("y", i), sort(sx$range), FALSE, warn))
  }

  xname <- paste(xs, collapse = ", ")
  yname <- paste(ys, collapse = ", ")
  position <- min(max(num(o$axis.title.horizontal.position, 0.5), 0), 1)
  title <- list(
    text = paste0(if (aggregate_y) "Mean " else "", yname, " by ", xname),
    x = position, xref = "paper",
    xanchor = if (position < 1 / 3) "left" else if (position > 2 / 3) "right" else "center",
    font = list(family = o$title.font.family, color = o$title.font.color,
                size = num(o$title.font.size, 26)))
  done(compose(o, traces, grid, panels, shapes, list(), xname,
               paste0(if (aggregate_y) "mean " else "", yname), extra = list(title = title)))
}


# Control panel UI and module --------------------------------------------------

make_input <- function(ns, c) {
  id <- ns(c$id)
  native <- "" %in% c$choices
  switch(
    c$type,
    select = selectInput(id, c$label, c$choices, selected = c$start, selectize = !native),
    multi = selectInput(id, c$label, c$choices, selected = c$start, multiple = TRUE,
                        selectize = !native, size = if (native) length(c$choices)),
    checkbox = checkboxInput(id, c$label, c$start),
    color = colourpicker::colourInput(id, c$label, c$start),
    number = numericInput(id, c$label, c$start %||% NA),
    text = textInput(id, c$label, c$start),
    order = uiOutput(ns("order_ui"))
  )
}

reset_input <- function(session, c) {
  id <- c$id
  switch(
    c$type,
    select = updateSelectInput(session, id, selected = c$start),
    multi = updateSelectInput(session, id, selected = c$start %||% character(0)),
    checkbox = updateCheckboxInput(session, id, value = c$start),
    color = colourpicker::updateColourInput(session, id, value = c$start),
    number = updateNumericInput(session, id, value = c$start %||% NA),
    text = updateTextInput(session, id, value = c$start)
  )
}

plot_ui <- function(id, title, tabs, height, ...) {
  ns <- NS(id)
  panels <- Map(function(name, ctls) tabPanel(name, div(class = "pt-2", lapply(ctls, make_input, ns = ns))),
                names(tabs), tabs)
  card(
    card_header(title),
    height = height + 90,
    layout_sidebar(
      sidebar = sidebar(
        width = 380,
        do.call(tabsetPanel, c(unname(panels), list(type = "pills"))),
        hr(),
        checkboxInput(ns("auto.update"), "Auto Update", TRUE),
        div(class = "d-flex gap-2",
            actionButton(ns("update"), "Update", class = "btn-primary"),
            actionButton(ns("reset"), "Reset")),
        ...
      ),
      plotlyOutput(ns("plot"), height = paste0(height, "px"))
    )
  )
}

# `build(data, opts, extra)` returns list(fig, warnings, fit).
plot_server <- function(id, ctls, data, build, extra = reactive(NULL), initial_fit = NULL) {
  moduleServer(id, function(input, output, session) {
    has_order <- "x.order" %in% names(ctls)
    has_ymax <- "y.max" %in% names(ctls)
    shown_fit <- reactiveVal(initial_fit)
    order_reset <- reactiveVal(0)

    if (has_order) {
      output$order_ui <- renderUI({
        order_reset()
        req(input$x.data)
        levs <- col_levels(full[[input$x.data]])
        if (length(levs) > 20) return(NULL)
        sortable::rank_list("X Order", labels = levs, input_id = session$ns("x.order"))
      })
      outputOptions(output, "order_ui", suspendWhenHidden = FALSE)
    }

    controls <- reactive({
      o <- lapply(ctls, function(c) input[[c$id]])
      required <- Filter(function(c) c$type %in% c("select", "checkbox", "color"), ctls)
      req(!any(vapply(o[names(required)], is.null, logical(1))))
      # Resolve values so that equivalent input states compare equal and do not redraw.
      if (has_order) {
        levs <- col_levels(full[[o$x.data]])
        o$x.order <- c(intersect(o$x.order, levs), setdiff(levs, o$x.order))
      }
      if (has_ymax) {
        v <- num(o$y.max)
        if (isTRUE(all.equal(v, isolate(shown_fit())))) v <- NA_real_
        o$y.max <- v
      }
      o
    })

    applied <- reactiveVal()
    observe(priority = 20, {
      if (isTRUE(input$auto.update)) applied(controls())
    })
    observeEvent(input$update, applied(controls()), priority = 20)

    # reactiveVal ignores identical values, so the plot is rebuilt only on a real change.
    drawn <- reactiveVal()
    observe(priority = 10, {
      req(applied())
      drawn(list(data = data(), opts = applied(), extra = extra()))
    })

    built <- reactive({
      s <- req(drawn())
      build(s$data, s$opts, s$extra)
    })
    output$plot <- renderPlotly(built()$fig)

    observeEvent(built(), {
      for (w in built()$warnings) showNotification(w, type = "warning", duration = 6)
      fit <- built()$fit
      if (has_ymax && is.na(drawn()$opts$y.max) && isTRUE(is.finite(fit))) {
        current <- num(isolate(input$y.max))
        if (isTRUE(all.equal(current, shown_fit())) && !isTRUE(all.equal(current, fit))) {
          shown_fit(fit)
          updateNumericInput(session, "y.max", value = fit)
        }
      }
    })

    observeEvent(input$reset, {
      for (c in ctls) if (!c$id %in% c("y.max", "x.order")) reset_input(session, c)
      if (has_order) order_reset(order_reset() + 1)
      if (has_ymax) {
        defaults <- lapply(ctls, `[[`, "start")
        fit <- build(data(), defaults, extra())$fit
        if (!is.finite(fit)) fit <- initial_fit
        shown_fit(fit)
        updateNumericInput(session, "y.max", value = fit)
      }
      updateCheckboxInput(session, "auto.update", value = TRUE)
    })

    list(drawn = drawn)
  })
}


# App --------------------------------------------------------------------------

box_defaults <- lapply(box_ctls, `[[`, "start")
initial_fit <- build_box(full, box_defaults, "gene")$fit
box_tabs$Adjustments <- lapply(box_tabs$Adjustments, function(c) {
  if (c$id == "y.max") c$start <- initial_fit
  c
})
box_ctls <- flatten_tabs(box_tabs)

ui <- page_fluid(
  h3("RNA-seq expression"),
  selectInput("facet_col", "Box plot facet column", c("gene", "replicate"), "gene"),
  plot_ui("box", "log2_cpm by cell type and condition", box_tabs, 700,
          downloadButton("box-download", "Download source data", class = "mt-2")),
  plot_ui("line", "Mean expression by cell type", line_tabs, 600),
  card(card_header("Data (filters apply to both plots)"), DT::DTOutput("table"), fill = FALSE)
)

server <- function(input, output, session) {
  output$table <- DT::renderDT(
    DT::formatRound(
      DT::datatable(full, filter = "top", options = list(pageLength = 10, scrollX = TRUE)),
      num_cols, 2)
  )

  # rows_all is NULL both before the table loads and when nothing matches.
  table_ready <- reactiveVal(FALSE)
  observeEvent(input$table_rows_all, table_ready(TRUE))
  filtered <- reactive({
    rows <- input$table_rows_all
    if (is.null(rows) && !table_ready()) return(full)
    full[sort(as.integer(rows)), , drop = FALSE]
  })

  box <- plot_server("box", box_ctls, filtered, build_box,
                     extra = reactive(req(input$facet_col)), initial_fit = initial_fit)
  plot_server("line", line_ctls_all, filtered, function(data, opts, extra) build_line(data, opts))

  output[["box-download"]] <- downloadHandler(
    filename = "box_plot_source_data.csv",
    content = function(file) write.csv(req(box$drawn())$data, file, row.names = FALSE)
  )
}

shinyApp(ui, server)
