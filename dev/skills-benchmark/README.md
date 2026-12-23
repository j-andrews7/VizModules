# Benchmark: building apps with and without VizModules and its skills

A coding agent (Claude Sonnet 5.6 in Claude Code 2.1.227) was given the same task under up to three conditions, four runs each:

| Arm | Library | Skills | Prompt |
|---|---|---|---|
| `scratch` | everything installed except VizModules and sciVizModules | none | `prompts/app_scratch.txt` |
| `control` | VizModules 0.7.0, with help pages and vignettes | none | `prompts/app.txt`, `prompts/wrapper.txt` |
| `skill` | as `control` | the three VizModules skills in `.claude/skills/` | as `control` |

There are two tasks. `app` is a box plot and a line plot that share a filterable table. `wrapper` is a volcano plot module built on the scatter module, so it has no `scratch` arm.

`results/runs.csv` has one row per run, `results/summary.md` has the means and ranges, and `results/<run>/` has each run's code and the output of each check.

## The runs without VizModules

A VizModules app comes with the modules' own controls, so the `scratch` prompt asks for the same ones. `controls.csv` lists all 173 that a user of the finished VizModules app can see, with the input ID, tab, label, type, starting value, choices, and a description. It was read from one of those apps, not written by hand. The Plotly tab, the grouping controls, and the box plot's facet control are left out because the task has them hidden, as are the box plot's title controls, which the module hides when the plot is faceted.

The prompt does not ask for module behavior that is not a control, such as keeping titles and legends where a user dragged them. The agent could use any other installed package, including plotthis and dittoViz, and VizModules could not be loaded. No transcript refers to a VizModules library or source path.

## How the apps were checked

`grade.R` opens an app in headless Chrome and tests it against its prompt: 12 checks for `app`, 10 for `wrapper`. All 20 runs passed all of them. Two of the 12 test that some controls and the Plotly tab are hidden, which a `scratch` app passes by not having them.

`compare_apps.R` tests that the 12 versions of `app` are the same app. All of them have the 173 controls in `controls.csv` and no others, with the same choices, and draw the same line means, standard errors, and box plot values. The starting values are the same except for cosmetic ones the prompt leaves open (tick label angle, plot type, and bracket label), which differ by one or two in seven of the eight VizModules apps. `results/<run>/same_app.csv` lists them.

`grade_controls.R` changes one control at a time and records whether that plot's data or layout changes, and changes back when the control does. Some controls only have an effect in a certain state, which is set first (a reference line's color needs a line, for example). It also tests Auto Update, Update, and Reset. The WebGL switch and the comparison picker are not tested because neither has a visible effect with this data. As a measure of false positives, 16 dummy tests per app set a control to the value it already has, and none of the 192 was reported as a change. The test shows that a control does something, and does not show that it does the right thing.

Of the 169 controls tested, 169 worked in three `scratch` apps and 168 in the fourth, whose "lines" plot type also draws markers. In the VizModules apps 167 worked. The line plot's Flip X Axis and Flip Y Axis switches did nothing there, because of a bug in VizModules that was fixed after these runs: the reversed axis was sent as a layout-only update, and plotly kept the axis as it was.

## Limits

- Four runs per arm, one model, and one app are a small sample.
- The skills were revised after a pilot on these same two tasks, so expect smaller savings on requests they cover less directly.
- The `scratch` runs and the first `control` run of each task were made a day after the others, with the same model and Claude Code version. Those two `control` runs replace pilot runs made with slightly older vignettes, so that every run with VizModules had the same installed package.
- The `scratch` agent was handed a finished specification of every control. Deciding on those controls is work the benchmark does not count.
- The difference would be smaller for an app that needs only a few controls.
- `vizmodules-new-module` was not benchmarked.

## Rerunning it

It needs the `claude` command line tool, R with the packages in `DESCRIPTION`, `chromote`, Chrome, and Python. The scripts were written for Git Bash on Windows. Runs cost about $0.40 to $2.50 each.

1. Install VizModules into `lib_skill/`, copy that to `lib_control/`, and delete `lib_control/VizModules/skills`. VizModules ships its skills, so the control runs could otherwise find them.
2. Fill `lib_scratch/` with links to every installed package except VizModules and sciVizModules: `powershell -File mklib.ps1 -Dst lib_scratch`.
3. `python run.py 4 app:scratch:1 app:control:1 app:skill:1 wrapper:control:1 wrapper:skill:1 ...`
4. `bash gradeall.sh <run> ...`, then `bash controlsall.sh <app run> ...` and `Rscript compare_apps.R 8900 <app run> ...`. Do this after the agents finish, because a busy machine makes Chrome time out.
5. `python summarize.py`, then `Rscript figure.R` to redraw `man/figures/vizmodules-benchmark.png` from `results/runs.csv`.

To rebuild the control specification, run `extract_controls.R` on a finished VizModules app to write `ref.json`, then `make_spec.py` to write `controls.csv` and `tests.json`.

`trace.py <run>` prints the steps of a run. The full transcripts are not in the repository because they contain local paths.
