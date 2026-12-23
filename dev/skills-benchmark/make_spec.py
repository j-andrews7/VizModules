"""ref.json (from extract_controls.R) -> controls.csv, the spec given to the runs without VizModules, and tests.json, the change grade_controls.R makes to each."""
import csv, html, json, re
ref = json.load(open("ref.json", encoding="utf8"))
NOTEST = {"box-webgl", "box-stat.pairs"} # no visible effect with this data: too few points for WebGL, and only one possible comparison
SKIP = {"box-group.by", "line-group.by", "box-facet.by", "box-title.font.family", "box-title.font.color", "box-title.font.size", "box-axis.title.horizontal.position"}
DESC = {"axis.title.horizontal.position": "Horizontal position of the plot title, 0 (left) to 1 (right)", "axis.padding.x": "Extra space at each end of the x axis, in axis units; blank for automatic",
        "axis.padding.y": "Extra space at each end of the y axis, in axis units; blank for automatic", "auto.update": "When off, changing a control does not redraw the plot until Update is clicked",
        "sort_x": "An R expression on the columns, such as mean(log2_cpm), evaluated for each x group; the groups are ordered by it, ascending. Blank keeps the X Order", "update": "Redraw the plot with the current controls", "reset": "Return every control of this plot to its starting value", "rotate": "Swap the x and y axes",
        "axis.scientific": "Show numeric tick labels in scientific notation", "axis.ticks": "Where tick marks are drawn; '' for none", "axis.showline": "Draw the axis lines",
        "axis.mirror": "Repeat the axis lines on the opposite side", "flip.x": "Reverse the x axis", "flip.y": "Reverse the y axis"}
COL = {"box-pt.": {"box-add.points": True}, "box-jitter": {"box-add.points": True}, "box-webgl": {"box-add.points": True}, "box-highlight": {"box-add.points": True}}
SET = {"box-x.data": "replicate", "box-y.data": "avg_expression", "box-x.order": ["pDC", "Monocyte", "NK Cell", "B Cell", "CD8 T", "CD4 T"], "box-sort_x": "mean(log2_cpm)", "box-highlight": "log2_cpm > 8",
       "box-boxplot.width": .4, "box-y.max": 20, "box-y.min": -5, "box-facet.scale": "free_y", "facet.scales": "free_y", "facet.ncol": 2, "facet.nrow": 4, "box-facet.by.row": False,
       "stat.test": "t.test", "stat.p.adjust": "none", "stat.display": "symbol", "stat.sig.threshold": 1, "stat.pairs": None, "stat.bracket.style": "flat", "line-x.value": "replicate",
       "line-y.value": "avg_expression", "error.bar.type": "sd", "error.bar.ci.method": "t", "error.lower": "neg_log10_pval", "error.upper": "avg_expression", "x.adjustment": "log1p", "y.adjustment": "log1p",
       "line-facet.by": "gene", "plot.mode": "lines+markers", "line.type": "dash", "axis.ticks": "inside", "axis.tickangle.x": 30, "axis.tickangle.y": 30, "axis.padding.x": 2, "axis.padding.y": 2,
       "legend.font.family": "Courier New", "title.font.family": "Courier New", "axis.title.font.family": "Courier New", "axis.tickfont.family": "Courier New", "facet.title.font.family": "Courier New",
       "hline.intercepts": "5", "vline.intercepts": "2", "abline.slopes": "1", "abline.intercepts": "2", "colors": "#CC00CC", "widths": "4", "linetypes": "dotted", "opacities": "0.3"}
def look(d, i):
    p, k = i.split("-", 1)
    return next((d[x] for x in (i, k, k.split(".")[-1]) if x in d), None)
def pre(i):
    p, k = i.split("-", 1); q = {}
    for a, b in COL.items():
        if i.startswith(a): q.update(b)
    if i.startswith("box-highlight."): q["box-highlight"] = "log2_cpm > 8"
    if i == "line-x.adjustment": q["line-x.value"] = "avg_expression"
    if i in ("box-x.order", "box-sort_x"): q["box-legend.show"] = True # its own group, away from the test that changes the x column
    if i in ("box-stat.test", "box-stat.paired", "box-stat.p.adjust", "box-stat.display", "box-stat.per.facet"): q.update({"box-stat.sig.threshold": 1, "box-stat.display": "p.adj"}) # else every bracket reads "ns" with three values per box
    if i == "box-stat.sig.threshold": q["box-stat.hide.ns"] = True
    m = re.match(r"(hline|vline|abline)\.(colors|widths|linetypes|opacities)", k)
    if m: q.update({f"{p}-abline.slopes": "1", f"{p}-abline.intercepts": "0"} if m[1] == "abline" else {f"{p}-{m[1]}.intercepts": "5" if m[1] == "hline" else "2"})
    if k == "abline.slopes": q[f"{p}-abline.intercepts"] = "0"
    if k == "abline.intercepts": q[f"{p}-abline.slopes"] = "1"
    if i == "line-error.bar.ci.method": q["line-error.bar.type"] = "ci95"
    if i in ("line-error.lower", "line-error.upper"): q.update({"line-error.bar.type": "columns", "line-error.lower": "log2_cpm", "line-error.upper": "log2_cpm"})
    if i == "line-error.ribbon.opacity": q["line-error.ribbon"] = True
    if p == "line" and re.match(r"(facet\.(n|scales|title)|subplot)", k): q["line-facet.by"] = "gene"
    if i == "line-plot.mode": q["line-plot.mode"] = "lines" # some apps start with markers too
    if k in ("flip.x", "flip.y"): q["line-legend.show"] = True # their own group, so no other redraw carries them
    if i == "line-subplot.margin.y": q["line-facet.nrow"] = 2 # one row of panels has no vertical spacing
    if i == "box-show.outliers": q["facet_col"] = "replicate" # three values per box cannot include an outlier; eight can
    return q
rows, tests = [], []
for x in ref:
    i, kind = x["id"], x["kind"]
    if x["tab"] == "Plotly" or i in SKIP: continue
    k = i.split("-", 1)[1]; tip = re.sub(r"\s+", " ", html.unescape(x["tip"])).strip()
    lab, val = x["label"], x["value"]
    if kind == "palette":
        for v in val:
            rows.append([f"{i}.{v['name']}", x["tab"], f"{v['name']} Color", "color", v["value"], "", f"Color of {v['name']}"])
        tests.append(dict(id=i, kind=kind, set="#CC00CC", key=x["key"], pre={})); continue
    v = "fitted to the data" if i == "box-y.max" else "" if val is None else json.dumps(val) if isinstance(val, (bool, list)) else val
    ch = "" if not x["choices"] else " | ".join(c if c else "(none)" for c in x["choices"])
    if kind == "order": tip += " The input's value is a character vector of the groups in order."; kind = "reorderable list"
    if x["multiple"]: kind = "select, multiple"
    rows.append([i, x["tab"] or "(below the tabs)", lab, kind, "" if kind == "button" else v, ch, DESC.get(k, tip) or lab])
    if kind == "button" or k == "auto.update" or i in NOTEST: continue
    s = look(SET, i)
    if s is None and k != "stat.pairs":
        s = (not val) if kind == "checkbox" else "#CC00CC" if kind == "color" else round((val or 1) * 2 + (0 if val else 1), 4) if kind == "number" else None
        if k.endswith(("alpha", "opacity")): s = .4
        assert s is not None, i
    tests.append(dict(id=i, kind=kind, set=s, key=x["key"], pre=pre(i)))
# Controls set to the value they already have, spread through the list: any reported to work is a false positive
for p in ("box", "line"):
    for n in range(8): tests.insert(9 + n * 20, dict(id=f"{p}-null.{n + 1}", target=f"{p}-legend.show", kind="null", set=True, key="", pre={}))
with open("controls.csv", "w", newline="", encoding="utf8") as f:
    w = csv.writer(f); w.writerow(["id", "tab", "label", "type", "start", "choices", "description"]); w.writerows(rows)
json.dump(tests, open("tests.json", "w"), indent=0)
print(len(rows), "controls;", sum(t["kind"] != "null" for t in tests), "tested by one change")
