library(shiny)
library(plotly)

dat <- readRDS("example_rnaseq.rds")

cat_cols <- c("cell_type", "gene", "condition", "replicate")
num_cols <- c("log2_cpm", "avg_expression", "neg_log10_pval")
conditions <- levels(dat$condition)
fonts <- c("Arial", "Balto", "Courier New", "Droid Sans", "Droid Serif", "Droid Sans Mono",
           "Gravitas One", "Old Standard TT", "Open Sans", "Overpass", "PT Sans Narrow",
           "Raleway", "Times New Roman", "Verdana", "sans-serif", "serif", "monospace")
adjustments <- c("(none)" = "", "log2", "log", "log10", "neg_log10", "log1p", "as.factor", "abs", "sqrt")

levels_of <- function(v) if (is.factor(v)) levels(v) else as.character(sort(unique(v)))
resolve_order <- function(order, lv) c(order[order %in% lv], setdiff(lv, order))
num <- function(x, default = NA) if (length(x) == 1 && !is.na(x)) x else default

# ---- Control specification ----------------------------------------------

ctl <- function(type, id, label, value, choices = NULL) {
  list(type = type, id = id, label = label, value = value, choices = choices)
}
sel <- function(id, label, choices, value = choices[[1]]) ctl("select", id, label, value, choices)
multi <- function(id, label, choices, value) ctl("multi", id, label, value, choices)
chk <- function(id, label, value) ctl("check", id, label, value)
nmb <- function(id, label, value = NA) ctl("number", id, label, value)
txt <- function(id, label, value = "") ctl("text", id, label, value)
clr <- function(id, label, value) ctl("color", id, label, value)

colour_controls <- list(
  clr("palette.colours.Healthy", "Healthy Color", "#0072B2"),
  clr("palette.colours.Disease", "Disease Color", "#D55E00")
)

legend_controls <- list(
  chk("legend.show", "Show Legend", TRUE),
  sel("legend.font.family", "Legend Font", fonts),
  clr("legend.font.color", "Legend Font Color", "#000000"),
  nmb("legend.title.size", "Legend Title Size", 14),
  nmb("legend.text.size", "Legend Text Size", 12)
)

axis_controls <- function(angle_x) list(
  nmb("axis.title.font.size", "Axis Title Size", 18),
  clr("axis.title.font.color", "Axis Title Color", "#000000"),
  sel("axis.title.font.family", "Axis Title Font", fonts),
  chk("axis.showline", "Show Axis Borders", TRUE),
  chk("axis.mirror", "Mirror Axis Borders", TRUE),
  chk("show.grid.x", "Show X Gridlines", TRUE),
  chk("show.grid.y", "Show Y Gridlines", TRUE),
  clr("grid.color", "Gridline Color", "#CCCCCC"),
  clr("axis.linecolor", "Axis Line Color", "#000000"),
  nmb("axis.linewidth", "Axis Line Width", 0.5),
  nmb("axis.tickfont.size.x", "X Tick Label Size", 12),
  nmb("axis.tickfont.size.y", "Y Tick Label Size", 12),
  clr("axis.tickfont.color.x", "X Tick Label Color", "#000000"),
  clr("axis.tickfont.color.y", "Y Tick Label Color", "#000000"),
  sel("axis.tickfont.family", "Tick Label Font", fonts),
  nmb("axis.tickangle.x", "X Tick Label Angle", angle_x),
  nmb("axis.tickangle.y", "Y Tick Label Angle", 0),
  sel("axis.ticks", "Tick Position", c("outside", "inside", "(none)" = "")),
  clr("axis.tickcolor", "Tick Mark Color", "#000000"),
  nmb("axis.ticklen", "Tick Mark Length", 5),
  nmb("axis.tickwidth", "Tick Mark Width", 1),
  chk("axis.scientific", "Scientific Notation Ticks", FALSE),
  nmb("axis.padding.x", "X Axis Padding")
)

facet_title_controls <- list(
  nmb("facet.title.font.size", "Facet Subplot Title Size", 18),
  clr("facet.title.font.color", "Facet Title Color", "#000000"),
  sel("facet.title.font.family", "Facet Title Font", fonts)
)

line_group <- function(prefix, axis_label) list(
  txt(paste0(prefix, ".colors"), paste(axis_label, "Colors"), "#000000"),
  txt(paste0(prefix, ".widths"), paste(axis_label, "Widths"), "1"),
  txt(paste0(prefix, ".linetypes"), paste(axis_label, "Line Types"), "dashed"),
  txt(paste0(prefix, ".opacities"), paste(axis_label, "Opacities (0-1)"), "1")
)
reference_controls <- c(
  list(txt("hline.intercepts", "Y-intercepts")), line_group("hline", "Y"),
  list(txt("vline.intercepts", "X-intercepts")), line_group("vline", "X"),
  list(txt("abline.slopes", "Ab Slopes"), txt("abline.intercepts", "Ab Y-intercepts")),
  line_group("abline", "Ab")
)

box_tabs <- list(
  Data = c(list(
    sel("x.data", "X Data", cat_cols),
    sel("y.data", "Y Data", num_cols),
    chk("show.outliers", "Show Outliers", TRUE)),
    colour_controls,
    list(ctl("order", "x.order", "X Order", levels(dat$cell_type)))),
  Adjustments = list(
    nmb("boxplot.width", "Boxplot Width", 0.8),
    txt("sort_x", "Sort X By"),
    nmb("y.max", "Max Value of Y Axis"),
    nmb("y.min", "Y Axis Min", 0),
    chk("add.points", "Add Jitter Points", FALSE),
    nmb("pt.size", "Point Size", 1),
    nmb("pt.alpha", "Point Alpha", 1),
    chk("webgl", "Plot with WebGL", TRUE),
    nmb("jitter.width", "Jitter Width", 0.3),
    clr("pt.color", "Point Outline Colour", "#000000")),
  Highlight = list(
    txt("highlight", "Highlight"),
    clr("highlight.colour", "Highlight Colour", "#000000"),
    nmb("highlight.size", "Highlight Size", 1),
    nmb("highlight.alpha", "Highlight Alpha", 1)),
  Facet = list(
    sel("facet.scale", "Facet Scale", c("fixed", "free", "free_x", "free_y")),
    nmb("facet.ncol", "Columns"),
    nmb("facet.nrow", "Rows"),
    chk("facet.by.row", "Facet by Row", TRUE),
    nmb("subplot.margin.x", "Subplot Spacing (Horizontal)", 0.03),
    nmb("subplot.margin.y", "Subplot Spacing (Vertical)", 0.1)),
  Stats = list(
    chk("stats.enabled", "Enable Stats", TRUE),
    sel("stat.test", "Test", c("wilcox.test", "t.test", "kruskal.test", "anova")),
    sel("stat.p.adjust", "P-value Adjustment",
        c("holm", "hochberg", "hommel", "bonferroni", "BH", "BY", "fdr", "none"), "BH"),
    sel("stat.display", "Display", c("p.adj", "p.value", "symbol")),
    nmb("stat.sig.threshold", "Significance Threshold", 0.05),
    chk("stat.hide.ns", "Hide Non-Significant", FALSE),
    chk("stat.paired", "Paired Test", FALSE),
    multi("stat.pairs", "Comparisons", c("(none)", "Healthy vs Disease"), character(0)),
    clr("stat.line.color", "Line Color", "#000000"),
    nmb("stat.line.width", "Line Width", 1),
    sel("stat.bracket.style", "Bracket Style", c("capped", "flat")),
    nmb("stat.step.increase", "Bracket Spacing", 0.06),
    nmb("stat.text.bump", "Text Offset", 0.04),
    nmb("stat.bracket.inset", "Bracket Inset", 0.025),
    chk("stat.per.facet", "Per Facet Panel", TRUE)),
  Legend = legend_controls,
  Axes = c(list(chk("rotate", "Rotate (swap X/Y)", FALSE)), axis_controls(-45), facet_title_controls),
  Lines = reference_controls
)

line_tabs <- list(
  Data = list(
    multi("x.value", "X Values", c(cat_cols, num_cols), "cell_type"),
    multi("y.value", "Y Values", c(cat_cols, num_cols), "log2_cpm"),
    chk("error.bar", "Error Bars", TRUE),
    chk("error.ribbon", "Error Ribbon", FALSE),
    sel("error.bar.type", "Error Type", c("sd", "sem", "ci95", "columns"), "sem"),
    sel("error.bar.ci.method", "Confidence Interval Method", c("normal", "t")),
    sel("error.lower", "Lower Bound", c("(none)" = "", num_cols)),
    sel("error.upper", "Upper Bound", c("(none)" = "", num_cols)),
    chk("order.by", "Order by Y", FALSE),
    sel("x.adjustment", "X Adjustment", adjustments),
    sel("y.adjustment", "Y Adjustment", adjustments)),
  Facet = list(
    sel("facet.by", "Facet By", c("(none)" = "", cat_cols)),
    sel("facet.scales", "Facet Scales", c("fixed", "free", "free_x", "free_y")),
    nmb("facet.nrow", "Rows"),
    nmb("facet.ncol", "Columns"),
    nmb("subplot.margin.x", "Subplot Spacing (Horizontal)", 0.05),
    nmb("subplot.margin.y", "Subplot Spacing (Vertical)", 0.05)),
  Aesthetics = c(list(
    sel("plot.mode", "Plot Type", c("lines", "markers", "lines+markers")),
    sel("line.type", "Line Type", c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot"))),
    colour_controls,
    list(
      clr("error.bar.colour", "Error Bar Colour", "#000000"),
      nmb("error.bar.width", "Error Bar Width", 1),
      nmb("error.ribbon.opacity", "Ribbon Opacity", 0.25))),
  Legend = legend_controls,
  Axes = c(list(
    chk("flip.x", "Flip X Axis", FALSE),
    chk("flip.y", "Flip Y Axis", FALSE),
    sel("title.font.family", "Title Font", fonts),
    clr("title.font.color", "Title Color", "#000000"),
    nmb("title.font.size", "Title Size", 26),
    nmb("axis.title.horizontal.position", "Title position", 0.5)),
    axis_controls(0),
    list(nmb("axis.padding.y", "Y Axis Padding")),
    facet_title_controls),
  Lines = reference_controls
)

flatten <- function(tabs) unlist(unname(tabs), recursive = FALSE)
defaults <- function(tabs) {
  all <- flatten(tabs)
  setNames(lapply(all, `[[`, "value"), vapply(all, `[[`, "", "id"))
}

# ---- Restricted evaluation of user expressions --------------------------
# Text inputs are never passed to a plain eval(): only these functions and the data columns resolve.

safe_names <- c("(", "c", ":", "+", "-", "*", "/", "^", "%%", "%/%", "==", "!=", "<", ">", "<=",
                ">=", "&", "|", "!", "%in%", "abs", "sqrt", "exp", "log", "log2", "log10", "log1p",
                "mean", "median", "sd", "var", "min", "max", "sum", "length", "quantile", "IQR",
                "mad", "is.na", "round")
safe_env <- list2env(mget(safe_names, envir = asNamespace("stats"), inherits = TRUE), parent = emptyenv())
safe_env$`:` <- function(from, to) {
  if (abs(to - from) > 1e5) stop("sequence too long")
  seq(from, to)
}

safe_eval <- function(text, data) {
  expr <- parse(text = text, keep.source = FALSE)
  allowed <- function(e) {
    if (is.numeric(e) || is.character(e) || is.logical(e)) return(TRUE)
    if (is.name(e)) return(as.character(e) %in% names(data))
    is.call(e) && is.name(e[[1]]) && as.character(e[[1]]) %in% safe_names &&
      all(vapply(as.list(e)[-1], allowed, logical(1)))
  }
  if (length(expr) != 1 || !allowed(expr[[1]])) stop("unsupported expression")
  eval(expr[[1]], data, safe_env)
}

highlight_rows <- function(text, d) {
  text <- trimws(text)
  if (!nzchar(text)) return(integer(0))
  value <- tryCatch(safe_eval(text, d), error = function(e) {
    gsub("^[\"']|[\"']$", "", trimws(strsplit(text, ",")[[1]]))
  })
  if (is.logical(value)) {
    if (length(value) == 1) return(if (isTRUE(value)) seq_len(nrow(d)) else integer(0))
    return(which(value))
  }
  if (is.numeric(value)) return(intersect(value, seq_len(nrow(d))))
  which(rownames(d) %in% value)
}

# ---- Shared plotly helpers ----------------------------------------------

rgba <- function(colour, alpha) {
  v <- grDevices::col2rgb(colour)
  sprintf("rgba(%d,%d,%d,%g)", v[1], v[2], v[3], min(max(alpha, 0), 1))
}

panel_grid <- function(n, ncol, nrow, byrow, mx, my) {
  ncol <- floor(num(ncol))
  nrow <- floor(num(nrow))
  if (!is.na(ncol) && ncol < 1) ncol <- NA
  if (!is.na(nrow) && nrow < 1) nrow <- NA
  if (is.na(ncol)) ncol <- if (is.na(nrow)) ceiling(sqrt(n)) else ceiling(n / nrow)
  nrow <- max(nrow, ceiling(n / ncol), na.rm = TRUE)
  mx <- min(max(num(mx, 0), 0), 0.5 / max(ncol - 1, 1))
  my <- min(max(num(my, 0), 0), 0.5 / max(nrow - 1, 1))
  w <- (1 - mx * (ncol - 1)) / ncol
  h <- (1 - my * (nrow - 1)) / nrow
  i <- seq_len(n) - 1
  row <- if (byrow) i %/% ncol else i %% nrow
  col <- if (byrow) i %% ncol else i %/% nrow
  clamp <- function(v) pmin(pmax(v, 0), 1)
  list(
    x = lapply(col, function(k) clamp(c(k * (w + mx), k * (w + mx) + w))),
    y = lapply(row, function(k) clamp(c(1 - k * (h + my) - h, 1 - k * (h + my)))),
    left = col == ave(col, row, FUN = min),
    bottom = row == ave(row, col, FUN = max)
  )
}

axis_id <- function(letter, i) paste0(letter, if (i > 1) i else "")

axis_style <- function(s, a, numeric_axis) {
  out <- list(
    showline = s$axis.showline, mirror = s$axis.showline && s$axis.mirror,
    linecolor = s$axis.linecolor, linewidth = num(s$axis.linewidth, 0.5),
    showgrid = s[[paste0("show.grid.", a)]], gridcolor = s$grid.color, zeroline = FALSE,
    tickfont = list(size = num(s[[paste0("axis.tickfont.size.", a)]], 12),
                    color = s[[paste0("axis.tickfont.color.", a)]],
                    family = s$axis.tickfont.family),
    tickangle = num(s[[paste0("axis.tickangle.", a)]], 0),
    ticks = s$axis.ticks, tickcolor = s$axis.tickcolor,
    ticklen = num(s$axis.ticklen, 5), tickwidth = num(s$axis.tickwidth, 1),
    automargin = TRUE
  )
  if (numeric_axis && s$axis.scientific) out$tickformat <- ".2e"
  out
}

split_text <- function(x) {
  parts <- trimws(strsplit(x, ",")[[1]])
  parts[nzchar(parts)]
}
split_numbers <- function(x) {
  v <- suppressWarnings(as.numeric(split_text(x)))
  v[is.finite(v)]
}

reference_shapes <- function(s, xid, yid, xrange) {
  dashes <- c(solid = "solid", dashed = "dash", dotted = "dot", dotdash = "dashdot",
              longdash = "longdash", twodash = "longdashdot")
  style <- function(prefix, k) {
    pick <- function(field, default) {
      v <- split_text(s[[paste0(prefix, ".", field)]])
      if (length(v)) v[(k - 1) %% length(v) + 1] else default
    }
    colour <- pick("colors", "#000000")
    colour <- tryCatch(rgba(colour, 1), error = function(e) "rgba(0,0,0,1)")
    dash <- dashes[pick("linetypes", "dashed")]
    opacity <- suppressWarnings(as.numeric(pick("opacities", "1")))
    width <- suppressWarnings(as.numeric(pick("widths", "1")))
    list(line = list(color = colour, width = num(width, 1),
                     dash = if (is.na(dash)) "dash" else unname(dash)),
         opacity = min(max(num(opacity, 1), 0), 1))
  }
  segment <- function(prefix, k, x0, x1, y0, y1, xref, yref) {
    c(list(type = "line", x0 = x0, x1 = x1, y0 = y0, y1 = y1, xref = xref, yref = yref),
      style(prefix, k))
  }
  h <- split_numbers(s$hline.intercepts)
  v <- split_numbers(s$vline.intercepts)
  slope <- split_numbers(s$abline.slopes)
  icpt <- split_numbers(s$abline.intercepts)
  n_ab <- if (length(slope) && length(icpt)) max(length(slope), length(icpt)) else 0
  slope <- rep_len(slope, n_ab)
  icpt <- rep_len(icpt, n_ab)
  c(
    lapply(seq_along(h), function(k) segment("hline", k, 0, 1, h[k], h[k], paste(xid, "domain"), yid)),
    lapply(seq_along(v), function(k) segment("vline", k, v[k], v[k], 0, 1, xid, paste(yid, "domain"))),
    lapply(seq_len(n_ab), function(k) {
      y <- icpt[k] + slope[k] * xrange
      segment("abline", k, xrange[1], xrange[2], y[1], y[2], xid, yid)
    })
  )
}

# Each panel is list(title, x, y); x and y are list(range, numeric) plus labels for categorical axes.
apply_layout <- function(p, panels, grid, s, xlab, ylab, fixed_x, fixed_y, faceted,
                         shapes = list(), annotations = list(), title = NULL) {
  lay <- list()
  title_font <- list(size = num(s$axis.title.font.size, 18), color = s$axis.title.font.color,
                     family = s$axis.title.font.family)
  for (i in seq_along(panels)) {
    pn <- panels[[i]]
    make_axis <- function(a, spec, fixed, label, edge) {
      out <- axis_style(s, a, is.null(spec$labels))
      out$domain <- grid[[a]][[i]]
      out$anchor <- axis_id(if (a == "x") "y" else "x", i)
      out$range <- spec$range
      out$showticklabels <- !fixed || edge
      if (!is.null(spec$labels)) {
        out$tickmode <- "array"
        out$tickvals <- as.list(seq_along(spec$labels))
        out$ticktext <- as.list(spec$labels)
      }
      if (fixed && i > 1) out$matches <- a
      if (!faceted) out$title <- list(text = label, font = title_font)
      out
    }
    lay[[axis_id("xaxis", i)]] <- make_axis("x", pn$x, fixed_x, xlab, grid$bottom[i])
    lay[[axis_id("yaxis", i)]] <- make_axis("y", pn$y, fixed_y, ylab, grid$left[i])
    shapes <- c(shapes, reference_shapes(s, axis_id("x", i), axis_id("y", i), pn$x$range))
    if (faceted) {
      annotations <- c(annotations, list(list(
        text = pn$title, x = mean(grid$x[[i]]), y = grid$y[[i]][2], xref = "paper", yref = "paper",
        xanchor = "center", yanchor = "bottom", showarrow = FALSE,
        font = list(size = num(s$facet.title.font.size, 18), color = s$facet.title.font.color,
                    family = s$facet.title.font.family))))
    }
  }
  # Room taken by tick labels, so that titles clear long or angled category names.
  label_room <- function(a) {
    labels <- unlist(lapply(panels, function(pn) pn[[a]]$labels))
    chars <- if (length(labels)) max(nchar(labels)) else 4
    size <- num(s[[paste0("axis.tickfont.size.", a)]], 12)
    angle <- num(s[[paste0("axis.tickangle.", a)]], 0) * pi / 180
    across <- if (a == "x") abs(sin(angle)) else abs(cos(angle))
    chars * 0.6 * size * across + size * sqrt(1 - across^2) + num(s$axis.ticklen, 5) + 8
  }
  room <- c(x = label_room("x"), y = label_room("y"))
  if (faceted) {
    shared <- list(xref = "paper", yref = "paper", showarrow = FALSE, font = title_font)
    annotations <- c(annotations, list(
      c(list(text = xlab, x = 0.5, y = 0, xanchor = "center", yanchor = "top", yshift = -room[["x"]]), shared),
      c(list(text = ylab, x = 0, y = 0.5, xanchor = "right", yanchor = "middle", xshift = -room[["y"]],
             textangle = -90), shared)))
  }
  top <- 20 + if (faceted) num(s$facet.title.font.size, 18) * 1.5 else 0
  if (!is.null(title)) {
    top <- top + num(s$title.font.size, 26) * 1.6
    lay$title <- list(text = title, xref = "paper", xanchor = "auto",
                      x = min(max(num(s$axis.title.horizontal.position, 0.5), 0), 1),
                      font = list(size = num(s$title.font.size, 26), color = s$title.font.color,
                                  family = s$title.font.family))
  }
  legend_font <- function(size) {
    list(size = size, color = s$legend.font.color, family = s$legend.font.family)
  }
  lay <- c(lay, list(
    shapes = shapes, annotations = annotations, showlegend = s$legend.show,
    legend = list(title = list(text = "condition", font = legend_font(num(s$legend.title.size, 14))),
                  font = legend_font(num(s$legend.text.size, 12))),
    margin = list(t = top, r = 20, l = room[["y"]] + num(s$axis.title.font.size, 18) * 1.8,
                  b = room[["x"]] + num(s$axis.title.font.size, 18) * 1.8)))
  do.call(layout, c(list(p), lay))
}

empty_plot <- function(message) {
  hidden <- list(visible = FALSE)
  plot_ly(x = numeric(0), y = numeric(0), type = "scatter", mode = "markers") |>
    layout(xaxis = hidden, yaxis = hidden, annotations = list(list(
      text = message, showarrow = FALSE, xref = "paper", yref = "paper", x = 0.5, y = 0.5)))
}

add <- function(p, ...) add_trace(p, ..., inherit = FALSE)

condition_colours <- function(s) {
  setNames(vapply(conditions, function(g) s[[paste0("palette.colours.", g)]], ""), conditions)
}

# ---- Box plot ------------------------------------------------------------

box_tests <- function(d, x, y, facet, s, lv) {
  units <- if (s$stat.per.facet) split(d, as.character(d[[facet]])) else list(all = d)
  omnibus <- s$stat.test %in% c("kruskal.test", "anova")
  wanted <- setdiff(s$stat.pairs, "(none)")
  results <- list()
  for (u in names(units)) {
    sub <- units[[u]]
    # With condition on the x axis, the comparison is between x positions.
    blocks <- if (x == "condition") list(sub) else
      lapply(setNames(lv, lv), function(l) sub[sub[[x]] == l, ])
    for (b in seq_along(blocks)) {
      values <- split(blocks[[b]][[y]], droplevels(blocks[[b]]$condition))
      if (length(values) < 2) next
      xlev <- if (x == "condition") NA else names(blocks)[b]
      record <- function(g1, g2, p) {
        results[[length(results) + 1]] <<- data.frame(unit = u, xlev = xlev, g1 = g1, g2 = g2, p = p)
      }
      run <- function(expr) tryCatch(suppressWarnings(expr), error = function(e) NA_real_)
      if (omnibus) {
        long <- stack(values)
        p <- run(if (s$stat.test == "anova") {
          summary(aov(values ~ ind, long))[[1]][["Pr(>F)"]][1]
        } else kruskal.test(long$values, long$ind)$p.value)
        record(names(values)[1], names(values)[length(values)], p)
      } else {
        for (pair in combn(names(values), 2, simplify = FALSE)) {
          if (length(wanted) && !paste(pair, collapse = " vs ") %in% wanted) next
          a <- values[[pair[1]]]
          z <- values[[pair[2]]]
          test <- match.fun(s$stat.test)
          p <- if (s$stat.paired && length(a) != length(z)) NA_real_ else
            run(test(a, z, paired = s$stat.paired)$p.value)
          record(pair[1], pair[2], p)
        }
      }
    }
  }
  if (!length(results)) return(NULL)
  res <- do.call(rbind, results)
  res$p.adj <- p.adjust(res$p, s$stat.p.adjust)
  res
}

p_label <- function(p, p.adj, display, threshold) {
  if (p.adj > threshold) return("ns")
  if (display == "symbol") {
    return(if (p.adj <= 1e-4) "****" else if (p.adj <= 0.001) "***" else if (p.adj <= 0.01) "**" else "*")
  }
  format(signif(if (display == "p.adj") p.adj else p, 2))
}

build_box <- function(d, s, facet) {
  if (!nrow(d)) return(list(plot = empty_plot("No rows match the table filters"), notes = NULL))
  notes <- character(0)
  x <- s$x.data
  y <- s$y.data
  rotate <- s$rotate
  lv <- resolve_order(s$x.order, levels_of(dat[[x]]))
  lv <- lv[lv %in% d[[x]]]
  if (nzchar(trimws(s$sort_x))) {
    keys <- tryCatch({
      vapply(levels_of(dat[[x]])[levels_of(dat[[x]]) %in% d[[x]]], function(l) {
        value <- safe_eval(s$sort_x, d[d[[x]] == l, ])
        stopifnot(length(value) == 1)
        as.numeric(value)
      }, numeric(1))
    }, error = function(e) NULL)
    if (is.null(keys)) {
      notes <- c(notes, "Sort X By was ignored: it must be an expression returning one number per group.")
    } else {
      lv <- names(keys)[order(keys)]
    }
  }

  panel_names <- levels_of(dat[[facet]])
  panel_names <- panel_names[panel_names %in% d[[facet]]]
  n <- length(panel_names)
  grid <- panel_grid(n, s$facet.ncol, s$facet.nrow, s$facet.by.row, s$subplot.margin.x, s$subplot.margin.y)
  free_cat <- s$facet.scale %in% c("free", if (rotate) "free_y" else "free_x")
  free_val <- s$facet.scale %in% c("free", if (rotate) "free_x" else "free_y")

  present <- conditions[conditions %in% d$condition]
  dodge <- if (x == "condition") 1 else length(present)
  slot <- num(s$boxplot.width, 0.8) / dodge
  offset <- setNames(if (dodge > 1) (seq_along(present) - (dodge + 1) / 2) * slot else
    rep(0, length(present)), present)
  cols <- condition_colours(s)
  marked <- highlight_rows(s$highlight, d)
  d$.mark <- seq_len(nrow(d)) %in% marked
  # Deterministic jitter, so points stay put between redraws.
  d$.jitter <- ((as.integer(rownames(d)) * 0.6180339887) %% 1 - 0.5) * num(s$jitter.width, 0.3) * slot

  tests <- if (s$stats.enabled) box_tests(d, x, y, facet, s, lv)
  threshold <- num(s$stat.sig.threshold, 0.05)
  if (!is.null(tests)) {
    if (anyNA(tests$p)) notes <- c(notes, "Some comparisons could not be tested and have no bracket.")
    tests <- tests[!is.na(tests$p), ]
    if (s$stat.hide.ns) tests <- tests[tests$p.adj <= threshold, ]
  }
  omnibus <- s$stat.test %in% c("kruskal.test", "anova")

  # Categorical positions and values map to screen x/y here, which implements rotation.
  xy <- function(pos, val) if (rotate) list(x = val, y = pos) else list(x = pos, y = val)
  p <- plot_ly()
  panels <- shapes <- annotations <- list()
  seen <- character(0)
  span <- function(v) { r <- diff(range(v, na.rm = TRUE)); if (r > 0) r else 1 }
  tops <- bottoms <- numeric(n)

  for (i in seq_len(n)) {
    sub <- d[d[[facet]] == panel_names[i], ]
    cats <- if (free_cat) lv[lv %in% sub[[x]]] else lv
    sub$.pos <- match(as.character(sub[[x]]), cats)
    sub$.centre <- sub$.pos + unname(offset[as.character(sub$condition)])
    axes <- list(xaxis = axis_id("x", i), yaxis = axis_id("y", i))
    R <- span(if (free_val) sub[[y]] else d[[y]])
    top <- max(sub[[y]], na.rm = TRUE)

    for (g in present) {
      gd <- sub[sub$condition == g, ]
      if (!nrow(gd)) next
      show <- !g %in% seen
      seen <- c(seen, g)
      p <- do.call(add, c(list(p), xy(I(gd$.centre), I(gd[[y]])), axes, list(
        type = "box", orientation = if (rotate) "h" else "v", width = slot,
        name = g, legendgroup = g, showlegend = show,
        boxpoints = if (s$show.outliers) "outliers" else FALSE,
        fillcolor = rgba(cols[[g]], 0.5), line = list(color = cols[[g]], width = 1.5),
        marker = list(color = cols[[g]]),
        hoverinfo = if (rotate) "x+name" else "y+name")))

      point_trace <- function(p, rows, marker) {
        if (!nrow(rows)) return(p)
        pos <- rows$.centre + if (s$add.points) rows$.jitter else 0
        hover <- sprintf("row %s<br>%s, %s<br>%s, %s<br>%s: %s", rownames(rows), rows$cell_type,
                         rows$gene, rows$condition, rows$replicate, y, rows[[y]])
        do.call(add, c(list(p), xy(I(pos), I(rows[[y]])), axes, list(
          type = if (s$webgl && nrow(d) >= 5000) "scattergl" else "scatter", mode = "markers",
          marker = marker, text = I(hover), hoverinfo = "text", legendgroup = g, showlegend = FALSE)))
      }
      if (s$add.points) {
        p <- point_trace(p, gd, list(size = 5 * num(s$pt.size, 1), color = cols[[g]],
                                     opacity = num(s$pt.alpha, 1),
                                     line = list(color = s$pt.color, width = 1)))
      }
      p <- point_trace(p, gd[gd$.mark, ], list(size = 7 * num(s$highlight.size, 1),
                                               color = s$highlight.colour,
                                               opacity = num(s$highlight.alpha, 1)))
    }

    mine <- if (is.null(tests)) NULL else
      tests[tests$unit == if (s$stat.per.facet) panel_names[i] else "all", ]
    level <- list()
    for (k in seq_len(NROW(mine))) {
      t <- mine[k, ]
      if (x == "condition") {
        ends <- match(c(t$g1, t$g2), cats)
        group <- sub
        key <- "all"
      } else {
        pos <- match(t$xlev, cats)
        ends <- pos + unname(offset[c(t$g1, t$g2)])
        group <- sub[which(sub$.pos == pos), ]
        key <- t$xlev
      }
      if (anyNA(ends) || !nrow(group)) next
      level[[key]] <- max(level[[key]], 0) + 1
      height <- max(group[[y]], na.rm = TRUE) + level[[key]] * num(s$stat.step.increase, 0.06) * R
      text_at <- height + if (omnibus) 0 else num(s$stat.text.bump, 0.04) * R
      top <- max(top, text_at, height)
      if (!omnibus) {
        inset <- num(s$stat.bracket.inset, 0.025) * sign(diff(ends))
        ends <- ends + c(inset, -inset)
        line <- function(a, b, va, vb) {
          from <- xy(a, va)
          to <- xy(b, vb)
          list(type = "line", x0 = from$x, y0 = from$y, x1 = to$x, y1 = to$y,
               xref = axes$xaxis, yref = axes$yaxis,
               line = list(color = s$stat.line.color, width = num(s$stat.line.width, 1)))
        }
        shapes <- c(shapes, list(line(ends[1], ends[2], height, height)))
        if (s$stat.bracket.style == "capped") {
          shapes <- c(shapes, list(line(ends[1], ends[1], height - 0.015 * R, height),
                                   line(ends[2], ends[2], height - 0.015 * R, height)))
        }
      }
      annotations <- c(annotations, list(c(xy(mean(ends), text_at), list(
        text = p_label(t$p, t$p.adj, s$stat.display, threshold),
        xref = axes$xaxis, yref = axes$yaxis, showarrow = FALSE,
        font = list(size = 11, color = s$stat.line.color)))))
    }
    tops[i] <- top + 0.05 * R
    bottoms[i] <- min(sub[[y]], na.rm = TRUE) - 0.05 * R
    panels[[i]] <- list(title = panel_names[i], cats = cats)
  }

  if (!free_val) {
    tops[] <- max(tops)
    bottoms[] <- min(bottoms)
  }
  pad <- num(s$axis.padding.x)
  for (i in seq_len(n)) {
    value <- list(range = c(num(s$y.min, bottoms[i]), num(s$y.max, tops[i])))
    k <- length(panels[[i]]$cats)
    category <- list(range = c(0.5, k + 0.5), labels = panels[[i]]$cats)
    if (!is.na(pad)) {
      if (rotate) value$range <- value$range + c(-pad, pad) else category$range <- category$range + c(-pad, pad)
    }
    panels[[i]]$x <- if (rotate) value else category
    panels[[i]]$y <- if (rotate) category else value
  }

  p <- apply_layout(p, panels, grid, s, xlab = if (rotate) y else x, ylab = if (rotate) x else y,
                    fixed_x = !(if (rotate) free_val else free_cat),
                    fixed_y = !(if (rotate) free_cat else free_val),
                    faceted = TRUE, shapes = shapes, annotations = annotations) |>
    layout(boxmode = "overlay")
  list(plot = p, top = max(tops), notes = notes)
}

# ---- Line plot -----------------------------------------------------------

transform_values <- function(v, how) {
  if (!nzchar(how)) return(v)
  if (how == "as.factor") return(factor(v))
  if (!is.numeric(v)) return(v)
  f <- switch(how, neg_log10 = function(z) -log10(z), match.fun(how))
  out <- suppressWarnings(f(v))
  out[!is.finite(out)] <- NA
  out
}

build_line <- function(d, s) {
  done <- function(plot, notes = NULL) list(plot = plot, notes = notes)
  if (!nrow(d)) return(done(empty_plot("No rows match the table filters")))
  xs <- s$x.value
  ys <- s$y.value
  if (!length(xs) || !length(ys)) return(done(empty_plot("Select at least one X and one Y column")))
  notes <- character(0)

  # Transform the full columns first so that factor levels do not depend on the filter.
  prepare <- function(cols, how) {
    full <- lapply(setNames(cols, cols), function(k) transform_values(dat[[k]], how))
    numeric_axis <- all(vapply(full, is.numeric, logical(1)))
    levels <- if (!numeric_axis) unique(unlist(lapply(full, levels_of)))
    rows <- as.integer(rownames(d))
    values <- lapply(full, function(v) {
      v <- v[rows]
      if (numeric_axis) v else match(as.character(v), levels)
    })
    list(values = values, numeric = numeric_axis, levels = levels)
  }
  X <- prepare(xs, s$x.adjustment)
  Y <- prepare(ys, s$y.adjustment)

  columns <- s$error.bar.type == "columns"
  wants <- s$error.bar || s$error.ribbon
  interval <- wants && length(xs) == 1 && length(ys) == 1 && Y$numeric && (columns || !X$numeric)
  if (wants && !interval) {
    notes <- c(notes, "No error interval: it needs one X, one numeric Y, and a categorical X unless the type is 'columns'.")
  }
  if (interval && columns) {
    if (!nzchar(s$error.lower) || !nzchar(s$error.upper)) {
      interval <- FALSE
      notes <- c(notes, "Choose both a Lower Bound and an Upper Bound column.")
    } else {
      d$.lower <- transform_values(d[[s$error.lower]], s$y.adjustment)
      d$.upper <- transform_values(d[[s$error.upper]], s$y.adjustment)
    }
  }

  x_order <- seq_along(X$levels)
  if (s$order.by && !X$numeric) {
    pooled <- tapply(rep(Y$values[[1]], length(xs)), factor(unlist(X$values), x_order), mean, na.rm = TRUE)
    x_order <- order(pooled)
  }
  average <- !X$numeric && Y$numeric
  mean_or_na <- function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE)

  summarise <- function(rows, xi, yi) {
    xv <- X$values[[xi]][rows]
    yv <- Y$values[[yi]][rows]
    lo <- hi <- rep(NA_real_, length(rows))
    if (average) {
      groups <- split(seq_along(rows), factor(xv, x_order))
      groups <- groups[lengths(groups) > 0]
      out <- data.frame(x = as.integer(names(groups)),
                        y = vapply(groups, function(i) mean_or_na(yv[i]), numeric(1)),
                        n = vapply(groups, function(i) sum(!is.na(yv[i])), numeric(1)))
      if (interval && columns) {
        a <- vapply(groups, function(i) mean_or_na(d$.lower[rows][i]), numeric(1))
        b <- vapply(groups, function(i) mean_or_na(d$.upper[rows][i]), numeric(1))
        lo <- pmin(a, b)
        hi <- pmax(a, b)
      } else {
        spread <- vapply(groups, function(i) sd(yv[i], na.rm = TRUE), numeric(1))
        half <- switch(s$error.bar.type,
          sd = spread,
          sem = spread / sqrt(out$n),
          ci95 = spread / sqrt(out$n) * if (s$error.bar.ci.method == "t") {
            qt(0.975, pmax(out$n - 1, 1))
          } else qnorm(0.975),
          rep(NA_real_, nrow(out)))
        half[out$n < 2] <- NA
        lo <- out$y - half
        hi <- out$y + half
      }
    } else {
      if (interval && columns) {
        lo <- pmin(d$.lower[rows], d$.upper[rows])
        hi <- pmax(d$.lower[rows], d$.upper[rows])
      }
      out <- data.frame(x = if (X$numeric) xv else match(xv, x_order), y = yv)
    }
    out$lo <- if (interval) unname(lo) else NA_real_
    out$hi <- if (interval) unname(hi) else NA_real_
    # Categorical positions are renumbered to follow the display order.
    if (!X$numeric && average) out$x <- match(out$x, x_order)
    o <- if (s$order.by && X$numeric) order(out$y) else order(out$x)
    out[o[!is.na(out$x[o])], , drop = FALSE]
  }

  facet <- s$facet.by
  faceted <- nzchar(facet)
  panel_names <- if (faceted) levels_of(dat[[facet]])[levels_of(dat[[facet]]) %in% d[[facet]]] else ""
  n <- length(panel_names)
  grid <- panel_grid(n, s$facet.ncol, s$facet.nrow, TRUE, s$subplot.margin.x, s$subplot.margin.y)
  free_x <- s$facet.scales %in% c("free", "free_x")
  free_y <- s$facet.scales %in% c("free", "free_y")

  present <- conditions[conditions %in% d$condition]
  series <- expand.grid(g = present, xi = seq_along(xs), yi = seq_along(ys), stringsAsFactors = FALSE)
  dashes <- c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")
  cols <- condition_colours(s)
  p <- plot_ly()
  panels <- list()
  seen <- character(0)
  x_values <- y_values <- vector("list", n)

  for (i in seq_len(n)) {
    in_panel <- if (faceted) which(d[[facet]] == panel_names[i]) else seq_len(nrow(d))
    tables <- lapply(seq_len(nrow(series)), function(k) {
      summarise(in_panel[d$condition[in_panel] == series$g[k]], series$xi[k], series$yi[k])
    })
    # A free categorical x axis keeps only the levels present in its panel.
    kept <- if (!X$numeric) {
      if (free_x) sort(unique(unlist(lapply(tables, `[[`, "x")))) else which(x_order %in% unlist(X$values))
    }
    x_labels <- if (!X$numeric) X$levels[x_order][kept]
    axes <- list(xaxis = axis_id("x", i), yaxis = axis_id("y", i))

    for (k in seq_len(nrow(series))) {
      tb <- tables[[k]]
      if (!nrow(tb)) next
      if (!X$numeric) tb$x <- match(tb$x, kept)
      g <- series$g[k]
      xi <- series$xi[k]
      yi <- series$yi[k]
      extra <- c(if (length(xs) > 1) xs[xi], if (length(ys) > 1) ys[yi])
      name <- if (length(extra)) sprintf("%s (%s)", g, paste(extra, collapse = ", ")) else g
      show <- !name %in% seen
      seen <- c(seen, name)
      shift <- (xi - 1) * length(ys) + yi - 1
      dash <- dashes[(match(s$line.type, dashes) - 1 + shift) %% length(dashes) + 1]
      x_values[[i]] <- c(x_values[[i]], tb$x)
      y_values[[i]] <- c(y_values[[i]], tb$y, if (interval) c(tb$lo, tb$hi))

      if (interval && s$error.ribbon) {
        ok <- !is.na(tb$y) & !is.na(tb$lo) & !is.na(tb$hi)
        for (run in split(which(ok), cumsum(!ok)[ok])) {
          if (length(run) < 2) next
          band <- tb[run, ]
          p <- do.call(add, c(list(p), axes, list(
            type = "scatter", mode = "lines", x = c(band$x, rev(band$x)), y = c(band$hi, rev(band$lo)),
            fill = "toself", fillcolor = rgba(cols[[g]], num(s$error.ribbon.opacity, 0.25)),
            line = list(width = 0, color = cols[[g]]), hoveron = "points", hoverinfo = "text",
            text = c(paste(name, "upper:", signif(band$hi, 4)),
                     paste(name, "lower:", signif(rev(band$lo), 4))),
            legendgroup = name, showlegend = FALSE)))
        }
      }

      x_text <- if (X$numeric) tb$x else x_labels[tb$x]
      y_text <- if (Y$numeric) signif(tb$y, 4) else Y$levels[tb$y]
      # A line through a single point is invisible, so add its marker.
      mode <- if (s$plot.mode == "lines" && nrow(tb) == 1) "lines+markers" else s$plot.mode
      trace <- list(
        type = "scatter", x = I(tb$x), y = I(tb$y), name = name, legendgroup = name, showlegend = show,
        mode = mode, text = I(sprintf("%s<br>%s: %s<br>%s: %s", name, xs[xi], x_text, ys[yi], y_text)),
        hoverinfo = "text")
      # plotly adds lines or markers to the mode if their styling is supplied.
      if (grepl("lines", mode)) trace$line <- list(color = cols[[g]], dash = dash)
      if (grepl("markers", mode)) trace$marker <- list(color = cols[[g]], size = 8)
      if (interval && s$error.bar) {
        colour <- if (length(s$error.bar.colour) && nzchar(s$error.bar.colour)) s$error.bar.colour else cols[[g]]
        trace$error_y <- list(
          type = "data", symmetric = FALSE, color = colour, thickness = num(s$error.bar.width, 1),
          array = I(ifelse(tb$hi > tb$y, tb$hi - tb$y, NA)),
          arrayminus = I(ifelse(tb$lo < tb$y, tb$y - tb$lo, NA)))
      }
      p <- do.call(add, c(list(p), axes, trace))
    }
    panels[[i]] <- list(title = panel_names[i], x_labels = x_labels)
  }

  axis_range <- function(values, labels, numeric_axis, pad, flip) {
    pad <- num(pad)
    if (!is.null(labels)) {
      r <- c(0.5, length(labels) + 0.5)
      if (!is.na(pad)) r <- r + c(-pad, pad)
    } else {
      values <- values[is.finite(values)]
      r <- if (length(values)) range(values) else c(0, 1)
      extra <- if (!is.na(pad)) pad else if (diff(r) > 0) 0.05 * diff(r) else 0.5
      r <- r + c(-extra, extra)
    }
    if (flip) rev(r) else r
  }
  for (i in seq_len(n)) {
    labels <- panels[[i]]$x_labels
    panels[[i]]$x <- list(labels = labels, range = axis_range(
      if (free_x) x_values[[i]] else unlist(x_values), labels, X$numeric, s$axis.padding.x, s$flip.x))
    panels[[i]]$y <- list(labels = Y$levels, range = axis_range(
      if (free_y) y_values[[i]] else unlist(y_values), Y$levels, Y$numeric, s$axis.padding.y, s$flip.y))
  }

  label <- function(cols, how) {
    text <- paste(cols, collapse = ", ")
    if (nzchar(how)) sprintf("%s(%s)", how, text) else text
  }
  xlab <- label(xs, s$x.adjustment)
  ylab <- label(ys, s$y.adjustment)
  if (average) ylab <- paste("Mean", ylab)
  done(apply_layout(p, panels, grid, s, xlab, ylab, fixed_x = !free_x, fixed_y = !free_y,
                    faceted = faceted, title = paste(ylab, "by", xlab)), notes)
}

# ---- UI ------------------------------------------------------------------

# Fit the starting y maximum to the data, brackets included.
initial_ymax <- round(build_box(dat, defaults(box_tabs), "gene")$top, 2)
box_tabs$Adjustments[[3]]$value <- initial_ymax

widget <- function(prefix, c) {
  id <- paste0(prefix, "-", c$id)
  switch(c$type,
    select = selectInput(id, c$label, c$choices, c$value, selectize = !"" %in% c$choices),
    multi = selectInput(id, c$label, c$choices, c$value, multiple = TRUE),
    check = checkboxInput(id, c$label, c$value),
    number = numericInput(id, c$label, c$value),
    text = textInput(id, c$label, c$value),
    color = colourpicker::colourInput(id, c$label, c$value),
    order = uiOutput(paste0(prefix, "-x_order_ui")))
}

control_panel <- function(prefix, tabs) {
  panels <- lapply(names(tabs), function(name) {
    tabPanel(name, div(class = "controls", lapply(tabs[[name]], widget, prefix = prefix)))
  })
  wellPanel(
    do.call(tabsetPanel, c(panels, list(id = paste0(prefix, "-tabs"), type = "pills"))),
    hr(),
    checkboxInput(paste0(prefix, "-auto.update"), "Auto Update", TRUE),
    actionButton(paste0(prefix, "-update"), "Update", class = "btn-primary"),
    actionButton(paste0(prefix, "-reset"), "Reset"))
}

ui <- fluidPage(
  tags$head(tags$style(".controls { max-height: 520px; overflow-y: auto; overflow-x: hidden;
                        padding: 10px 4px; } .controls .form-group { width: 100%; }")),
  titlePanel("RNA-seq expression"),
  selectInput("facet_col", "Box plot facet column", c("gene", "replicate")),
  fluidRow(
    column(4, control_panel("box", box_tabs)),
    column(8, plotlyOutput("box-plot", height = "700px"),
           downloadButton("box-download", "Download box plot data (CSV)"))),
  hr(),
  fluidRow(
    column(4, control_panel("line", line_tabs)),
    column(8, plotlyOutput("line-plot", height = "700px"))),
  hr(),
  h4("Data (column filters apply to both plots)"),
  DT::DTOutput("table")
)

# ---- Server --------------------------------------------------------------

server <- function(input, output, session) {
  output$table <- DT::renderDT(
    DT::datatable(dat, filter = "top", rownames = FALSE, options = list(pageLength = 10)) |>
      DT::formatRound(num_cols, 2))

  rows <- reactive({
    r <- input$table_rows_all
    if (!is.null(r)) return(sort(as.integer(r)))
    # NULL means either "table not ready" or "no matching rows".
    searching <- any(nzchar(c(input$table_search, input$table_search_columns)))
    if (searching) integer(0) else seq_len(nrow(dat))
  })

  order_resets <- reactiveVal(0)
  output[["box-x_order_ui"]] <- renderUI({
    order_resets()
    lv <- levels_of(dat[[input[["box-x.data"]]]])
    if (length(lv) <= 20) sortable::rank_list("X Order", lv, input_id = "box-x.order")
  })
  outputOptions(output, "box-x_order_ui", suspendWhenHidden = FALSE)

  # y.max displays the fitted limit until the user types their own value.
  ymax_manual <- reactiveVal(NULL)
  pushed <- initial_ymax
  observeEvent(input[["box-y.data"]], ymax_manual(NULL), priority = 20, ignoreInit = TRUE)
  observeEvent(input[["box-y.max"]], {
    value <- input[["box-y.max"]]
    ours <- !is.null(value) && !is.na(value) && any(abs(pushed - value) < 1e-8)
    ymax_manual(if (ours || is.null(value) || is.na(value)) NULL else value)
  }, priority = 10, ignoreNULL = FALSE)
  push_ymax <- function(value) {
    pushed <<- utils::tail(c(pushed, value), 5)
    updateNumericInput(session, "box-y.max", value = value)
  }

  read_controls <- function(prefix, tabs) {
    ids <- vapply(flatten(tabs), `[[`, "", "id")
    setNames(lapply(ids, function(id) input[[paste0(prefix, "-", id)]]), ids)
  }
  box_controls <- reactive({
    s <- read_controls("box", box_tabs)
    s$x.order <- resolve_order(s$x.order, levels_of(dat[[s$x.data]]))
    s["y.max"] <- list(ymax_manual())
    s
  })
  line_controls <- reactive(read_controls("line", line_tabs))

  # reactiveVal ignores identical values, so each real change draws exactly once.
  drawer <- function(prefix, controls, context) {
    drawn <- reactiveVal()
    held <- NULL
    clicks <- 0
    observe({
      current <- controls()
      extra <- context()
      click <- as.integer(input[[paste0(prefix, "-update")]])
      if (is.null(held) || isTRUE(input[[paste0(prefix, "-auto.update")]]) || click != clicks) {
        held <<- current
      }
      clicks <<- click
      drawn(c(extra, list(controls = held, click = click)))
    })
    drawn
  }
  box_state <- drawer("box", box_controls, function() list(rows = rows(), facet = input$facet_col))
  line_state <- drawer("line", line_controls, function() list(rows = rows()))

  notify <- function(prefix, notes) {
    id <- paste0(prefix, "-notes")
    if (length(notes)) {
      showNotification(paste(notes, collapse = " "), id = id, type = "warning")
    } else removeNotification(id)
  }

  output[["box-plot"]] <- renderPlotly({
    state <- req(box_state())
    result <- build_box(dat[state$rows, ], state$controls, state$facet)
    notify("box", result$notes)
    typed <- isolate(input[["box-y.max"]])
    if (!is.null(result$top) && is.null(isolate(ymax_manual())) && length(typed) && !is.na(typed)) {
      push_ymax(round(result$top, 2))
    }
    result$plot
  })

  output[["line-plot"]] <- renderPlotly({
    state <- req(line_state())
    result <- build_line(dat[state$rows, ], state$controls)
    notify("line", result$notes)
    result$plot
  })

  output[["box-download"]] <- downloadHandler(
    filename = "box_plot_source_data.csv",
    content = function(file) write.csv(dat[box_state()$rows, ], file, row.names = FALSE))

  reset <- function(prefix, tabs) {
    for (c in flatten(tabs)) {
      id <- paste0(prefix, "-", c$id)
      switch(c$type,
        select = updateSelectInput(session, id, selected = c$value),
        multi = updateSelectInput(session, id,
                                  selected = if (length(c$value)) c$value else character(0)),
        check = updateCheckboxInput(session, id, value = c$value),
        number = updateNumericInput(session, id, value = c$value),
        text = updateTextInput(session, id, value = c$value),
        color = colourpicker::updateColourInput(session, id, value = c$value),
        order = order_resets(order_resets() + 1))
    }
    updateCheckboxInput(session, paste0(prefix, "-auto.update"), value = TRUE)
  }
  observeEvent(input[["box-reset"]], {
    pushed <<- c(pushed, initial_ymax)
    ymax_manual(NULL)
    reset("box", box_tabs)
  })
  observeEvent(input[["line-reset"]], reset("line", line_tabs))
}

shinyApp(ui, server)
