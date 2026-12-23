# NA

## Summary

Data visualization is central to modern data analysis, enabling
exploration of complex datasets, hypothesis generation, and
communication of results. `VizModules` is an R package that provides a
curated library of 16 interactivity-first `shiny` \[@shiny\] modules for
common plot types, including scatter, bar, line, box, density, area,
dot, histogram, pie, radar, and heatmap, along with a data-filtering
module. Most modules render interactive `plotly` \[@plotly\] graphics
with input tooltips, hover highlighting, draggable text and shape
annotations, and one-click export in multiple formats, while exposing
the underlying plot’s full aesthetic controls through a simple
interface, so users can produce publication-quality figures without
writing code. Each module has a consistent three-function interface,
allowing developers to embed it in any `shiny` application in \<10 lines
of code. Built on `dittoViz` \[@dittoViz\], `plotthis` \[@plotthis\],
`ggplot2` \[@ggplot2\], `plotly`, and `ComplexHeatmap`
\[@ComplexHeatmap\], `VizModules` decouples plotting logic from data,
accepts inputs ranging from in-memory data frames to uploaded CSV, TSV,
and Excel files, and contains a multi-pane [“Figure
Builder”](https://j-andrews7-vizmodules.share.connect.posit.cloud/)
module for free-form composition and vector (SVG) export of complete
figures that can be embedded in any application. The modules are
designed as building blocks: the companion Bioconductor
\[@Bioconductor\] package `sciVizModules` \[@sciVizModules\] extends
them to provide 41 domain-specific scientific modules ().

## Statement of need

Developers who want to build fully customizable, interactive plots in
`shiny` must implement input controls for every aesthetic, reactive
wiring between controls and plots, download handlers, and any necessary
interactive refinements. This process is time-consuming, error-prone,
and duplicated across projects, and it rarely produces a consistent
visual language within or between applications. Yet these efforts are
what let non-programmers explore and visualize their data. Scientific
domains compound the cost, as a volcano, Manhattan, or Kaplan–Meier plot
needs the same plumbing plus its field’s conventions, which each group
otherwise rebuilds. These needs place a continual support burden on
computational staff and slow the path from data to insight.

`VizModules` addresses both problems with reusable, production-ready
visualization building blocks. For developers, it removes visualization
plumbing and provides a tested, uniform foundation that can be dropped
into existing applications or extended into specialized modules. For
non-programmers, it exposes comprehensive plotting and styling controls
and, when applicable, statistical testing, directly in the user
interface, enabling independent, reproducible data exploration and
figure generation. The target audience therefore spans software teams
building analysis platforms, analysts assembling bespoke dashboards, and
end users who need to visualize data without coding expertise.

## State of the field

R’s most common graphics packages (`ggplot2` for static graphics and
`plotly` for interactivity) provide developers enormous flexibility but
operate at a relatively low level. Teams must still design and maintain
the controls, layouts, and reactive logic for every new `shiny`
application. Several packages aim to streamline this process, but with
goals distinct from `VizModules`.

`esquisse` \[@esquisse\] offers a drag-and-drop interface for building
individual `ggplot2` charts and exporting their code, but it does not
produce reusable `shiny` modules, emphasize interactivity, or support
composing multiple coordinated visualizations within an application.
`datamods` \[@datamods\] provides polished `shiny` modules for
importing, validating, and filtering data, complementing `VizModules`’
focus on the visualization layer.

Framework-level tools take a heavier approach. `teal` \[@teal\] is a
full exploratory-analysis framework, originally developed for
clinical-trial reporting, in which applications are assembled from
analysis modules within the `teal` runtime. It is powerful but requires
adopting its application architecture and favours analysis workflows
over deep, per-plot flexibility and control. `periscope2`
\[@periscope2\] standardizes application scaffolding (layout, logging,
and generic downloads) without a library of visualization modules, and
`blockr` \[@blockr\] builds no-code analysis pipelines from connected
blocks rather than offering modules for existing applications. Within
Bioconductor, `iSEE` \[@iSEE\] provides linked, extensible panels for
exploring data structure as a `SummarizedExperiment`, but its panels run
inside the `iSEE` application and are extended by subclassing its panel
classes.

`VizModules` occupies a distinct niche by offering a curated set of
interactivity-first, deeply customizable plotting modules that drop into
any `shiny` application, with full aesthetic control of each plot handed
to the end user. It complements the tools above: its modules can sit
inside a `periscope2` shell, pair with `datamods` importers, or
prototype visual components for a `teal` or `blockr` deployment.

## Software design

`VizModules` adopts a modular architecture layered on established
plotting libraries (). Every visualization exposes a trio of functions:
`*InputsUI()` for controls, `*OutputUI()` for the plot, and `*Server()`
for logic. This allows controls and outputs to be placed independently
within a layout, and keeps reactively supplied data decoupled from the
plot.

A `defaults` argument pre-fills controls, and the server’s `hide.inputs`
and `hide.tabs` arguments hide them, without altering the module’s
logic, letting developers enforce application-level defaults while
reusing the same tested module. Individual `defaults` entries may
themselves be reactive, so a parent application can drive a module
parameter, such as an explicit group-to-color mapping, from its own
state while the control remains editable by the user. A
[`createModuleApp()`](https://j-andrews7.github.io/VizModules/reference/createModuleApp.md)
factory turns any module trio into a complete application for simple
testing.

The package fully embraces `plotly` for interactivity, either converting
`ggplot2` objects via `ggplotly()` or constructing `plotly` figures
natively, and applies targeted `plotly` refinements where `ggplot2`
conversion is imperfect. This enables the use of existing plotting
functions that return `ggplot2` objects, such as those of `plotthis` and
`dittoViz`. However, the module contract is not tied to one rendering
backend. The `ComplexHeatmap` module instead delivers sub-heatmap zoom
and cell hover, click, and selection through `InteractiveComplexHeatmap`
\[@InteractiveComplexHeatmap\] while exposing the same controls,
defaults, and download behaviour as the rest of the package. Modules
built on `ggplot2` plotting functions draw their figure in a cached step
keyed on the data and the inputs that shape it, then style it in a
second step (), so changing a title, font, or axis restyles the plot
without redrawing it, making module usage snappy and responsive. Manual
refinements such as repositioned draggable annotations and edited axis
titles persist when a plot is redrawn.

`VizModules` is designed for extension (). A wrapper module converts
whatever it is given, such as a `SummarizedExperiment` or a table of
model results, to a data frame within its own namespace and passes it to
a base module’s server under the same identifier, adding its own
controls and steering the base through `defaults` and `hide.inputs`. The
scatter server also accepts a `fig.fn` hook through which a wrapper adds
its own layers, such as reference lines or loading arrows, while keeping
the base module’s styling, edit persistence, and export. The helpers
behind the built-in modules are exported, so a module written from
scratch can easily utilize the same statistics plumbing, colour pickers
and scales, size legends, uniform styling, cached drawing, and
source-data export without reimplementing them.

![Architecture of VizModules and sciVizModules. VizModules builds
general-purpose modules, each with the same three-function contract, on
established plotting libraries, exports the helpers they share, and
ships Agent Skills for coding agents. sciVizModules builds domain
modules by wrapping a base module (e.g., the volcano, Manhattan, and PCA
biplot modules wrap the scatter module) or from those helpers (green
arrows). Modules from either package drop into any shiny application and
the Figure Builder (grey
arrows).](reference/figures/vizmodules-ecosystem.svg)

Architecture of `VizModules` and `sciVizModules`. `VizModules` builds
general-purpose modules, each with the same three-function contract, on
established plotting libraries, exports the helpers they share, and
ships Agent Skills for coding agents. `sciVizModules` builds domain
modules by wrapping a base module (e.g., the volcano, Manhattan, and PCA
biplot modules wrap the scatter module) or from those helpers (green
arrows). Modules from either package drop into any `shiny` application
and the Figure Builder (grey arrows).

![Inside a module, and where to extend it. Left: the steps a typical
module runs, from a reactive data frame to an interactive plot and a
source-data archive, with the exported helpers behind each. A module
built on a ggplot2 plotting function draws the plot in a cached step and
styles it in a second one. Right: the extension points, each pointing at
the step it changes. A wrapper converts any data structure to a data
frame, adds its own controls, presets or hides those of the base module,
and, for the scatter module, draws extra layers through fig.fn. A module
written from scratch supplies its own plot function and reuses the other
steps. Both routes yield a module with the same three
functions.](reference/figures/vizmodules-module-anatomy.svg)

Inside a module, and where to extend it. Left: the steps a typical
module runs, from a reactive data frame to an interactive plot and a
source-data archive, with the exported helpers behind each. A module
built on a `ggplot2` plotting function draws the plot in a cached step
and styles it in a second one. Right: the extension points, each
pointing at the step it changes. A wrapper converts any data structure
to a data frame, adds its own controls, presets or hides those of the
base module, and, for the scatter module, draws extra layers through
`fig.fn`. A module written from scratch supplies its own plot function
and reuses the other steps. Both routes yield a module with the same
three functions.

`VizModules` is implemented primarily in R, with select UI inputs such
as a `multiColorPicker` input for individually mapping colors to
discrete variable levels and a `multiDynamicInput` for adding and
removing rows of heterogeneous controls utilizing Javascript. Select
inputs are virtualized and searchable, so columns with tens of thousands
of distinct values remain usable, and each control carries a hover
tooltip that automatically draws from the documentation of the
underlying plotting function. The `BoxPlot`, `yPlot`, and `freqPlot`
modules add an integrated statistics tab supporting pairwise tests
(Wilcoxon rank-sum and paired or unpaired t-tests) and omnibus tests
(Kruskal–Wallis and ANOVA), with bracket annotations placed by an
interval-packing algorithm, configurable p-value adjustment, and
per-facet or nested-group comparisons. The scatter module fits any
number of user-specified trend lines through an extensible backend
registry, with `lm`, `glm`, and `loess` built in and others, such as
`drc` dose–response models, registrable from user code. Finally, helper
functions collect each plot together with its underlying data (limited
to the rows actually drawn), the inputs used to generate it, and any
statistical results into a single downloadable archive at the click of a
button, supporting reproducibility, downstream editing, and plot source
data collection for publication.

## Research impact statement

`VizModules` is available on
[CRAN](https://cran.r-project.org/web/packages/VizModules/index.html),
actively maintained, and well-documented with a `pkgdown`
[website](https://j-andrews7.github.io/VizModules/) and vignettes
covering module use in applications, authoring and extending modules,
statistical testing, data filtering, and custom inputs. It’s also
covered by a `testthat` suite spanning its plotting functions, module
servers, and internal helpers. The package ships three [Agent
Skills](https://agentskills.io), installable into a project with
[`use_vizmodules_skills()`](https://j-andrews7.github.io/VizModules/reference/use_vizmodules_skills.md),
that give coding agents the package’s conventions and an inventory of
every module’s input keys for efficient usage. A hosted [module
gallery](https://j-andrews7-vizmodules.share.connect.posit.cloud/) lets
users evaluate every module and assemble multi-panel figures with
automatic panel labelling and single-file SVG export in the browser.

We measured how much the package and two of these skills save a coding
agent (). The first task was an app with a box plot and a line plot that
share a filterable table, with significance brackets, fixed starting
colors, a dropdown driving the facets, and several hidden controls. It
was built without `VizModules`, with it, and with it and the
`vizmodules-app` skill. A `VizModules` app comes with its modules’
controls, so the prompt for the runs without the package also listed the
173 controls its users see, and any other installed package could be
used. The second task was a volcano plot module wrapping the scatter
module, with adjustable cutoffs, a cutoff label, and a row filter safe
for public use. It builds on the package by definition, so it was only
run with and without the `vizmodules-custom-module` skill. Claude Sonnet
5.6 attempted each task four times per condition in non-interactive
Claude Code (version 2.1.227) sessions, each in a new project directory
without web access. Runs with the package had its help pages and
vignettes.

A script opened each finished app in headless Chrome and checked it
against the prompt (12 checks for the app, 10 for the wrapper), for
example that a facet change drew the plot once and that an unsafe filter
expression was not run. A second script confirmed that all 12 versions
of the app had the same 173 controls and drew the same values. Changing
the controls one at a time altered the plot for at least 167 of the 169
tested in every version.

![Effect of VizModules and its Agent Skills on two tasks. Bars and the
numbers below them are the mean of four runs per condition, and points
are the individual runs. The volcano wrapper builds on VizModules by
definition, so it has no condition without the package. Cost is the API
cost reported by Claude Code, tokens include cached input, model time
excludes running R and the browser, and lines of code exclude blank
lines and comments.](reference/figures/vizmodules-benchmark.png)

Effect of `VizModules` and its Agent Skills on two tasks. Bars and the
numbers below them are the mean of four runs per condition, and points
are the individual runs. The volcano wrapper builds on `VizModules` by
definition, so it has no condition without the package. Cost is the API
cost reported by Claude Code, tokens include cached input, model time
excludes running R and the browser, and lines of code exclude blank
lines and comments.

All 20 runs passed every check, so the conditions differ in what a
working result cost. Building the app with `VizModules` cost 41% less
and took 71% less model time than building the same app without it, with
62 lines of code instead of 980, though it used about as many tokens.
Adding the skill brought the savings to 80% and 88%. These are small
samples from one model. The runs without the package were given a
finished list of controls, so the work of designing them is not counted,
and the difference would be smaller for an app that needs few of them.
The skills were revised after a pilot on the same two tasks, so they are
likely to save less on requests they cover less directly. The third
skill, `vizmodules-new-module`, was not tested. The prompts, scripts,
and results are in the repository under `dev/skills-benchmark`.

The clearest evidence for the building-block design is `sciVizModules`
\[@sciVizModules\], a companion package available from Bioconductor that
provides 41 modules across nine domains: bulk and differential
expression, gene-set enrichment, single-cell analysis (via `dittoSeq`
\[@dittoSeq\]), principal component analysis, genomics, somatic
mutation, clinical biostatistics, pharmacology, and structural biology.
It accepts common data structures such as `SummarizedExperiment` and
`SingleCellExperiment`, and reads DESeq2/edgeR/limma, MAGeCK, AlphaFold,
PDB/mmCIF, and GROMACS output. Twelve of its modules wrap a `VizModules`
base module directly, seven on the scatter module alone (volcano, MA,
Manhattan, GWAS QQ, PCA biplot, CRISPR screen rank, and dose–response
plots), a sample PCA module wraps the PCA biplot in turn, and the other
28 are written with the same three-function design and exported helpers.
Its modules therefore inherit the interactivity, styling controls, and
export of the base package.

By giving developers a tested, interactivity-first visualization base
and providing downstream users a code-free way to explore and visualize
their data, `VizModules` shortens the path from raw data to
production-ready applications and publication-quality visualizations.

## AI usage disclosure

`VizModules` and `sciVizModules` were developed with assistance from
generative AI tools, including GitHub Copilot and Claude Code (Sonnet
4.6, Opus 4.6–5.5), for code optimization, debugging, and documentation
formatting. The core architecture, module logic, and testing strategy
were designed and authored by the developers, and all AI-assisted
contributions were manually tested. The Agent Skills bundled with the
package are maintained alongside the code they describe and are intended
to make agent-assisted use of `VizModules` accurate and efficient for
others.
