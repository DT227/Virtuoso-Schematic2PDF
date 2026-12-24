# sch2pdf

[中文](README.zh-TW.md) | English

Export cropped vector PDFs straight from the Virtuoso schematic window, with no manual PS to PDF conversion.

- Plot a whole library, one cellview, a selected area or the current view
- Include sub-schematics, one page per cell, merged into one PDF with titles and bookmarks
- Black and white or color, with options to darken light colors and thicken lines

| File | Purpose |
|---|---|
| `sch2pdf.il` | Virtuoso plug-in: menu, form and plotting |
| `ps2pdf_sch.sh` | Conversion script: PS to PDF, cropping and merging (called by the plug-in, also usable on its own) |

## Requirements

- Virtuoso Schematic Editor
- Ghostscript: `gs` must run from the terminal
- `bash`
- `evince` to open the PDF, or another viewer (see [Advanced settings](#advanced-settings))

## Installation

### 1. Copy the files

Put `sch2pdf.il` and `ps2pdf_sch.sh` in **the same directory**. The path must not contain a single quote (`'`).

### 2. Set up the plotters

Paste this whole block into a terminal. **Do this only once**, since pasting it again creates duplicate entries.

```sh
cat >> ~/.cdsplotinit << 'EOF'

sch2pdf|Sch2PDF PostScript: \
	:manufacturer=Adobe: \
	:type=epsfi: \
	:spool=lp: \
	:maximumPages#1: \
	:resolution#300: \
	:paperSize="16x11" 4800 3300:

sch2pdf_color|Sch2PDF Color PostScript: \
	:manufacturer=Adobe: \
	:type=postscript2: \
	:spool=lp: \
	:maximumPages#1: \
	:resolution#300: \
	:paperSize="16x11" 4800 3300:

EOF
```

- `sch2pdf` is the black and white plotter and is required.
- `sch2pdf_color` is the color plotter and is only used when Color is ticked.
- If you add the entries with an editor, make sure nothing, not even a space, follows the `\` at the end of a line.

### 3. Load the plug-in

Add this line to your `.cdsinit` to load the plug-in every time Virtuoso starts:

```lisp
load("/your/path/sch2pdf.il")
```

You can also type the same line in the CIW to load it right away.

> The plug-in adds its menu to schematic windows with `deRegUserTriggers`, which may replace an existing custom menu. If that happens, delete the two `deRegUserTriggers(...)` lines at the end of `sch2pdf.il` and open the form by typing `S2Popen()` in the CIW.

## Quick start

1. Open a schematic.
2. Choose **PDF → Export PDF...**, or type `S2Popen()` in the CIW.
3. Check the path in PDF File and click **OK**.

Schematic windows that were already open before the plug-in was loaded may not show the PDF menu. Reopen the window to get it.

## Form options

Fields that do not apply to the current choices are grayed out.

### Plot area

| Option | Description |
|---|---|
| **Plot** | `library`: the whole library, one page per cell<br>`cellview`: the cell named below<br>`viewing area`: what the window shows at the moment you click OK |
| **Library / Cell / View Name** | The design to plot, by default the one in the current window |
| **Browse** | Pick the design in the Library Manager |
| **Area to Plot** | The current plot area |
| **Full Size** | Go back to plotting the whole schematic |
| **Select** | Click two corners in the schematic to plot only that area |

### Hierarchy (`cellview` only)

| Option | Description |
|---|---|
| **Hierarchy** | `current level`: this level only<br>`hierarchy`: all levels below<br>`levels down`: the given number of levels; `1` means this level plus one below |
| **View Name List** | View used for sub-cells (also used in `library` mode) |
| **Skip Libraries** | Libraries that are neither plotted nor descended into, separated by spaces |
| **Skip Cells Below** | Cells that are plotted but not descended into, separated by spaces |

- Each cell is plotted once, no matter how often it is used.
- Pages are ordered from the top level down.
- A selected area applies to the top level only. Sub-cells are always plotted in full.

### Output

| Option | Default | Description |
|---|---|---|
| **PDF File** | `<cell>.pdf` in the working directory (`<library>.pdf` in `library` mode) | An existing file is **overwritten without asking** |
| **Margin (pt)** | `5` | White margin, integer |
| **Auto rotate by text direction** | On | Turn sideways drawings upright, based on the text direction |
| **Open PDF when done** | On | Open the PDF after export |
| **Print level and cell name on each page** | On | Print a title at the top of each page, such as `Level 1:  MyLib / bias_gen`. `library` mode has no level. Single-page PDFs get no title |
| **Color** | Off | Color output |
| **Darken light colors** | On | Darken colors that are too light. Only applies when Color is ticked |
| **Line width** | `0` | `0` keeps the original width, `1` is at least 1 pt, `2` is at least 2 pt |

The PDF always has bookmarks that name each page, with or without printed titles.

## Suggested settings

| Purpose | Settings |
|---|---|
| Figures in papers | `cellview`, `current level`, black and white, Line width `1` |
| Slides | Color and Darken light colors, Line width `1` or `2` |
| Design reviews, archiving | `cellview`, `hierarchy`, titles on |

Thicker lines can make small text run together. Zoom in on the PDF to check small text such as W/L values.

## Advanced settings

Edit the user settings at the top of `sch2pdf.il`, save, and `load` the file again. Close the Export form before you reload.

| Variable | Default | Description |
|---|---|---|
| `S2PskipLibs` | `"basic sample analogLib"` | Libraries skipped by default. **Adding your PDK library is recommended** |
| `S2Pviews` | `list("schematic")` | Schematic view names offered in the form |
| `S2PdarkenLimit` | `0.35` | How dark light colors become, 0 to 1, smaller is darker |
| `S2PlineWidths` | `list(0.0 1.0 2.0)` | Minimum line width in pt for the three slider positions |
| `S2PlevelsWidth` | `70` | Width of the levels box in pixels |
| `S2Pviewer` | `"evince"` | Program that opens the PDF |
| `S2PtemplateFile` | `"~/sch2pdf_template.il"` | Template saved from the Print form. If the file exists, its plotter and paper are used and Color does not switch the plotter |

### Changing the paper size

Change `.cdsplotinit` and `sch2pdf.il` together. The two must match:

- `.cdsplotinit`: `:paperSize="name" width height:`, in resolution units (inches × 300)
- `sch2pdf.il`: the name in `S2PpaperSize` and the size in inches in `S2PpaperDim`

## Using the conversion script on its own

```sh
chmod +x ps2pdf_sch.sh                                # once, before first use

./ps2pdf_sch.sh amp.ps                                # creates amp.pdf
./ps2pdf_sch.sh *.ps                                  # convert several files
MARGIN=10 ROTATE=1 ./ps2pdf_sch.sh amp.ps             # set the margin and rotate
MERGE=all.pdf ./ps2pdf_sch.sh top.ps ota.ps bias.ps   # merge in this order
```

In csh/tcsh, put `env` in front:

```csh
env MARGIN=10 ROTATE=1 ./ps2pdf_sch.sh amp.ps
```

| Option | Default | Description |
|---|---|---|
| `MARGIN` | `5` | White margin in pt, integer |
| `CROP` | `1` | `0` keeps the original paper size |
| `ROTATE` | `0` | `1` turns drawings upright, based on the text direction |
| `MERGE` | none | File name of the merged PDF |
| `TITLES` | none | Text file with one title per input file, used as bookmarks when merging |
| `STAMP` | `0` | `1` prints the title at the top of each page, needs `TITLES` |
| `DARKEN` | `0` | Brightness limit for darkening colors, such as `0.35`; `0` turns it off |
| `LINEW` | `0` | Minimum line width in pt; `0` turns it off |
| `GS` | `gs` | Path to Ghostscript |

Each input file gets a `.pdf` with the same name in the same directory. Existing files are overwritten.

## Troubleshooting

| Problem | What to do |
|---|---|
| `Paper size "16x11" is unknown to printer` | Run `cat -A ~/.cdsplotinit`. Check that the plotter entry exists and that continued lines end in `\$`. `\ $` means there is an extra space, and `\^M$` means Windows line endings |
| `NOT in the PDF (no plot output)` | The listed cells were not plotted. See the earlier CIW messages for the reason. Empty schematics can also cause this |
| No output when Color is ticked | Check that `sch2pdf_color` is in `~/.cdsplotinit` |
| `PDF conversion failed` | Read the `log.txt` named in the message, and check that `gs` runs from the terminal |
| `missing .../ps2pdf_sch.sh` | The two files are not in the same directory |
| Objects are missing in color output | Pure white objects are not darkened and cannot be seen on white. Use black and white instead |
| Small text is missing in large schematics | Use a larger paper size (see [Changing the paper size](#changing-the-paper-size)), or plot the schematic in parts with Select |
| `has unsaved edits` | The schematic has unsaved changes. If the PDF is out of date, save and export again |
| Every PDK device gets its own page | Add the PDK library to Skip Libraries |

When an export fails, the temporary files stay in the `/tmp/sch2pdf...` directory named in the CIW. You can delete it once you are done checking.

## Limitations

- Schematics only, no layout support.
- Multi-sheet schematics are not split into sheets.
