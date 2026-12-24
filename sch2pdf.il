/* sch2pdf.il - Export Virtuoso schematics to a cropped vector PDF.

INSTALL
  1. Put this file and ps2pdf_sch.sh in the same directory.
     Ghostscript (gs) must be in the PATH.

  2. Add the plotters to ~/.cdsplotinit (each one only once).
     Nothing, not even a space, may follow the "\" at the end of a line.

     Black and white plotter (required):

sch2pdf|Sch2PDF PostScript: \
	:manufacturer=Adobe: \
	:type=epsfi: \
	:spool=lp: \
	:maximumPages#1: \
	:resolution#300: \
	:paperSize="16x11" 4800 3300:

     Color plotter (only needed for the "Color" option):

sch2pdf_color|Sch2PDF Color PostScript: \
	:manufacturer=Adobe: \
	:type=postscript2: \
	:spool=lp: \
	:maximumPages#1: \
	:resolution#300: \
	:paperSize="16x11" 4800 3300:

     The ":type=" line makes the difference: epsfi is black and white,
     postscript2 is color. Names, paper size and resolution must match the
     user settings below.

  3. Add this line to your .cdsinit, or type it in the CIW:
       load("/<your path>/sch2pdf.il")

USE
  Schematic window -> PDF -> Export PDF...   or type  S2Popen()  in the CIW.

COLOR OUTPUT
  - Tick "Color" in the form. If no page is plotted, check that sch2pdf_color
    is in ~/.cdsplotinit.
  - "Darken light colors" makes light colors readable on white paper. Lower
    S2PdarkenLimit below for darker colors.
  - Pure white objects are not darkened and stay invisible on white paper.
  - For papers, black and white usually gives the clearest lines.
  - If the file named in S2PtemplateFile exists, its plotter is always used
    and "Color" does not change the plotter.
*/

;--------------------------- user settings ---------------------------
; Plotter entry in .cdsplotinit:  model|name: ... :type=driver:
S2PplotterModel  = "sch2pdf"
S2PplotterName   = "Sch2PDF PostScript"
S2PplotterDriver = "epsfi"
; Plotter entry used when "Color" is ticked (same paper size and resolution)
S2PcolorModel    = "sch2pdf_color"
S2PcolorName     = "Sch2PDF Color PostScript"
S2PcolorDriver   = "postscript2"
S2PpaperSize     = "16x11"
S2PpaperDim      = list(16.0 11.0)
S2Presolution    = 300

; Optional: a template saved from the Print form. If this file exists, its
; plotter and paper settings are used instead of the ones above, and "Color"
; does not change the plotter.
S2PtemplateFile = "~/sch2pdf_template.il"

; Schematic views offered in the form, the first one is the default.
; Add your own names here, e.g. list("schematic" "schematic_v2")
S2Pviews = list("schematic")

; Libraries that are never descended into (add your PDK library here)
S2PskipLibs = "basic sample analogLib"

; "Darken light colors": brightness limit, 0 to 1, smaller is darker
S2PdarkenLimit = 0.35

; Minimum line width in pt for the slider: 0 Default (unchanged), 1 Thick,
; 2 Ultrathick
S2PlineWidths = list(0.0 1.0 2.0)

; Width in pixels of the "levels down" number box
S2PlevelsWidth = 70

; PDF viewer
S2Pviewer = "evince"
;----------------------------------------------------------------------

; Directory this file was loaded from. If detection fails, set it by hand.
S2PinstallDir = strcat("/" buildString(
  reverse(cdr(reverse(parseString(simplifyFilename(get_filename(piport)) "/")))) "/"))

procedure(S2PshellQuote(str)
  when(index(str "'")
    error("sch2pdf: path must not contain a single quote: %s\n" str)
  )
  strcat("'" str "'")
)

; Remove the given keys from a disembodied property list
procedure(S2PdropKeys(dpl keys)
  let((result rest)
    result = list(nil)
    rest = cdr(dpl)
    while(rest
      unless(memq(car(rest) keys)
        result = append(result list(car(rest) cadr(rest)))
      )
      rest = cddr(rest)
    )
    result
  )
)

; Is there a saved template?
procedure(S2PhasTemplate()
  S2PtemplateFile != "" && isFile(S2PtemplateFile)
)

; Base plot options: from the saved template, or built in
procedure(S2PbaseOptions(color)
  if(S2PhasTemplate() then
    printf("sch2pdf: using template %s\n" S2PtemplateFile)
    schPlotOptions = nil
    load(S2PtemplateFile)
    unless(schPlotOptions
      error("sch2pdf: no schPlotOptions in %s\n" S2PtemplateFile)
    )
    ; scale and plotsize belong to the design the template was saved from
    S2PdropKeys(schPlotOptions list('scale 'plotsize))
  else
    list(nil
      'hierleveldown 0
      'noteText      ""
      'indexsheet    nil
      'vsheets       1
      'hsheets       1
      'display       "display"
      'pagecount     1
      'nullpage      nil
      'paperdim      S2PpaperDim
      'papersize     S2PpaperSize
      'resolution    S2Presolution
      'plottertype   if(color then S2PcolorDriver else S2PplotterDriver)
      'plotter       if(color then S2PcolorModel else S2PplotterModel)
      'time          "now"
      'tmpdir        "/tmp"
      'copy          1
      'unit          "inches"
      'center        t
      'mail          nil
      'orientation   "automatic"
      'offset        list(0.0 0.0)
    )
  )
)

; The plotter may be known by its model or by its name, so try both and
; remember the one that works. A template is used as it is.
S2PgoodPlotter      = nil
S2PgoodColorPlotter = nil

procedure(S2PplotOne(base item psFile color)
  let((names good done)
    good = if(color then S2PgoodColorPlotter else S2PgoodPlotter)
    if(S2PhasTemplate() then
      names = list(base->plotter)
    else
      if(good then
        names = list(good)
      else
        names = if(color then
          list(S2PcolorModel S2PcolorName)
        else
          list(S2PplotterModel S2PplotterName)
        )
      )
    )
    while(names && !done
      printf("sch2pdf: plotter \"%s\"\n" car(names))
      done = S2PplotWith(base item psFile car(names))
      when(done && !S2PhasTemplate()
        if(color then
          S2PgoodColorPlotter = car(names)
        else
          S2PgoodPlotter = car(names)
        )
      )
      names = cdr(names)
    )
    done
  )
)

; Plot one item (see S2PmakeItem). Returns t if psFile was made.
procedure(S2PplotWith(base item psFile plotter)
  let((tries)
    schPlotOptions = copy(base)
    schPlotOptions->plotter    = plotter
    schPlotOptions->library    = nth(0 item)
    schPlotOptions->cell       = nth(1 item)
    schPlotOptions->view       = nth(2 item)
    schPlotOptions->bBox       = nth(3 item)
    schPlotOptions->outputfile = psFile
    schPlotOptions->plotToFile = t
    schPlotOptions->plot       = "cellview"
    schPlotOptions->fullarea   = nth(4 item)
    schPlotOptions->fit        = t
    schPlotOptions->hierarchy  = nil
    schPlotOptions->multisheet = nil
    schPlotOptions->header     = nil
    schPlotOptions->notes      = nil
    schPlotOptions->grid       = nil
    errset(schPlot() t)
    tries = 0
    while(tries < 3 && !(isFile(psFile) && fileLength(psFile) > 0)
      system("sleep 1")
      tries = tries + 1
    )
    isFile(psFile) && fileLength(psFile) > 0
  )
)

; Page title. level: 0 = top, nil = no level (library plot)
procedure(S2Ptitle(cv level)
  let((name)
    name = strcat(cv~>libName " / " cv~>cellName)
    if(level then sprintf(nil "Level %d:  %s" level name) else name)
  )
)

; What to plot: (lib cell view bBox fullArea title).
; area: bBox to plot, nil = full size
procedure(S2PmakeItem(cv area level)
  list(cv~>libName cv~>cellName cv~>viewName
       if(area then area else cv~>bBox)
       if(area then nil else t)
       S2Ptitle(cv level))
)

; First view of viewNames that exists for lib/cell, or nil
procedure(S2PfindView(lib cell viewNames)
  let((found)
    foreach(v viewNames
      when(!found && ddGetObj(lib cell v) found = v)
    )
    found
  )
)

; List of items, top first, each cell once.
; levels: 0 = this cellview only, N = N levels down, -1 = no limit.
; Goes level by level, so a cell is always reached at its smallest depth.
procedure(S2Pcollect(topCV area levels viewNames skipLibs skipCells)
  let((queue opened items seen cv depth key view sub)
    seen = makeTable("s2pSeen" nil)
    seen[strcat(topCV~>libName "/" topCV~>cellName)] = t
    items = list(S2PmakeItem(topCV area 0))
    queue = list(list(topCV 0))
    while(queue
      cv    = nth(0 car(queue))
      depth = nth(1 car(queue))
      queue = cdr(queue)
      when((levels < 0 || depth < levels) && !member(cv~>cellName skipCells)
        foreach(inst cv~>instances
          key = strcat(inst~>libName "/" inst~>cellName)
          unless(seen[key] || member(inst~>libName skipLibs)
            seen[key] = t
            view = S2PfindView(inst~>libName inst~>cellName viewNames)
            when(view
              sub = dbOpenCellViewByType(inst~>libName inst~>cellName view nil "r")
              if(sub then
                opened = cons(sub opened)
                items  = append(items list(S2PmakeItem(sub nil depth+1)))
                queue  = append(queue list(list(sub depth+1)))
              else
                warn("sch2pdf: cannot open %s, skipped\n" key)
              )
            )
          )
        )
      )
    )
    foreach(c opened dbClose(c))
    items
  )
)

; One item per cell of a library, using the first view found in viewNames
procedure(S2PcollectLib(libName viewNames)
  let((lib items view cv)
    lib = ddGetObj(libName)
    if(!lib then
      warn("sch2pdf: library %s not found\n" libName)
    else
      foreach(cell sort(lib~>cells~>name nil)
        view = S2PfindView(libName cell viewNames)
        when(view
          cv = dbOpenCellViewByType(libName cell view nil "r")
          if(cv then
            items = append(items list(S2PmakeItem(cv nil nil)))
            dbClose(cv)
          else
            warn("sch2pdf: cannot open %s/%s, skipped\n" libName cell)
          )
        )
      )
    )
    items
  )
)

; Plot items (from S2Pcollect or S2PcollectLib) into one PDF, a page each.
; Returns the PDF path, or nil on failure.
procedure(S2Pexport(items pdfFile @key (margin 5) (rotate t) (view nil)
                    (stamp nil) (color nil)
                    (darken nil) (lineWidth 0.0))
  let((titles titleFile port script base tmpDir psFiles psFile failed n cmd log rc oldOptions ok)
    script = strcat(S2PinstallDir "/ps2pdf_sch.sh")
    unless(isFile(script) error("sch2pdf: missing %s\n" script))
    unless(items error("sch2pdf: nothing to plot\n"))
    when(pdfFile == "" error("sch2pdf: PDF file name is empty\n"))
    unless(member(substring(pdfFile 1 1) list("/" "~"))
      pdfFile = strcat(getWorkingDir() "/" pdfFile)
    )
    pdfFile = simplifyFilename(pdfFile)

    tmpDir = makeTempFileName("/tmp/sch2pdf")
    unless(createDir(tmpDir) error("sch2pdf: cannot create %s\n" tmpDir))

    oldOptions = if(boundp('schPlotOptions) then schPlotOptions else nil)
    n = 0
    unwindProtect(
      {
        base = S2PbaseOptions(color)
        foreach(item items
          n = n + 1
          printf("sch2pdf: [%d/%d] %s/%s\n" n length(items) nth(0 item) nth(1 item))
          psFile = sprintf(nil "%s/%04d.ps" tmpDir n)
          if(S2PplotOne(base item psFile color) then
            psFiles = append(psFiles list(psFile))
            titles  = append(titles list(nth(5 item)))
          else
            failed = append(failed list(strcat(nth(0 item) "/" nth(1 item))))
          )
        )
      }
      schPlotOptions = oldOptions
    )

    when(failed
      warn("sch2pdf: NOT in the PDF (no plot output): %L. See the messages above\n" failed)
      when(color && !psFiles
        warn("sch2pdf: is the \"%s\" plotter defined in .cdsplotinit?\n" S2PcolorModel)
      )
    )
    when(psFiles
      log = strcat(tmpDir "/log.txt")
      ; One title per line, in page order
      titleFile = strcat(tmpDir "/titles.txt")
      port = outfile(titleFile "w")
      foreach(title titles fprintf(port "%s\n" title))
      close(port)
      ; Virtuoso's own libraries can break the system gs, so unset them
      cmd = sprintf(nil "env -u LD_LIBRARY_PATH -u LD_PRELOAD MARGIN=%d ROTATE=%d CROP=1 STAMP=%d DARKEN=%g LINEW=%g TITLES=%s MERGE=%s bash %s"
                    margin if(rotate then 1 else 0) if(stamp then 1 else 0)
                    if(darken then float(S2PdarkenLimit) else 0.0) float(lineWidth || 0.0)
                    S2PshellQuote(titleFile)
                    S2PshellQuote(pdfFile) S2PshellQuote(script))
      foreach(f psFiles cmd = strcat(cmd " " S2PshellQuote(f)))
      rc = system(strcat(cmd " > " S2PshellQuote(log) " 2>&1"))
      ok = (rc == 0) && isFile(pdfFile)
      unless(ok
        warn("sch2pdf: PDF conversion failed, see %s\n" log)
      )
    )

    if(ok then
      system(strcat("rm -rf " S2PshellQuote(tmpDir)))
      printf("sch2pdf: done, %d page(s): %s\n" length(psFiles) pdfFile)
      when(view
        system(strcat(S2Pviewer " " S2PshellQuote(pdfFile) " > /dev/null 2>&1 &"))
      )
      pdfFile
    else
      printf("sch2pdf: failed, temporary files kept in %s\n" tmpDir)
      nil
    )
  )
)

;------------------------------- GUI ---------------------------------
S2PcurrentWin = nil   ; schematic window the form was opened from
S2PgForm      = nil   ; the form, created on first use
S2Parea       = nil   ; (lib cell view bBox) picked with Select, nil = full size
S2PautoOutput = ""    ; PDF name proposed by the form

procedure(S2PwindowCV()
  car(errset(geGetEditCellView(S2PcurrentWin)))
)

; Is cv the cellview currently named in the form?
procedure(S2PisFormCV(cv)
  cv && cv~>libName == S2PgForm->pLib->value &&
    cv~>cellName == S2PgForm->pCell->value && cv~>viewName == S2PgForm->pView->value
)

; Does the picked area belong to the cellview currently named in the form?
procedure(S2PareaValid()
  S2Parea && nth(0 S2Parea) == S2PgForm->pLib->value &&
    nth(1 S2Parea) == S2PgForm->pCell->value && nth(2 S2Parea) == S2PgForm->pView->value
)

procedure(S2PshowArea()
  S2PgForm->pArea->value =
    if(S2PareaValid() then sprintf(nil "%L" nth(3 S2Parea)) else "Full Size")
)

; Propose a PDF name, unless the user typed another one
procedure(S2PproposeOutput()
  let((name)
    when(S2PgForm->pOutput->value == S2PautoOutput
      name = if(S2PgForm->pPlot->value == "library" then
        S2PgForm->pLib->value
      else
        S2PgForm->pCell->value
      )
      S2PautoOutput = strcat(getWorkingDir() "/" name ".pdf")
      S2PgForm->pOutput->value = S2PautoOutput
    )
  )
)

; Enable only the fields that apply to the current choices
procedure(S2PupdateForm()
  let((form plot isLib isCell isView isSub cv)
    form   = S2PgForm
    plot   = form->pPlot->value
    isLib  = plot == "library"
    isCell = plot == "cellview"
    isView = plot == "viewing area"
    isSub  = isCell && form->pHier->value != "current level"

    ; viewing area always means the cellview in the window
    when(isView
      cv = S2PwindowCV()
      when(cv S2PsetFormCV(cv))
    )

    hiSetFieldEnabled(form->pLib       !isView)
    hiSetFieldEnabled(form->pCell      isCell)
    hiSetFieldEnabled(form->pView      isCell)
    hiSetFieldEnabled(form->pBrowse    !isView)
    hiSetFieldEnabled(form->pArea      isCell)
    hiSetFieldEnabled(form->pFull      isCell)
    hiSetFieldEnabled(form->pSelect    isCell)
    hiSetFieldEnabled(form->pHier      isCell)
    hiSetFieldEnabled(form->pLevels    isCell && form->pHier->value == "levels down")
    hiSetFieldEnabled(form->pViewList  isLib || isSub)
    hiSetFieldEnabled(form->pSkipLibs  isSub)
    hiSetFieldEnabled(form->pSkipCells isSub)
    hiSetFieldEnabled(form->pStamp     isLib || isSub)
    hiSetFieldEnabled(form->pDarken    form->pColor->value)
    S2PshowArea()
    S2PproposeOutput()
  )
)

; Library, cell or view was changed
procedure(S2PcellChanged()
  when(isCallable('ddsUpdateSyncWithForm) errset(ddsUpdateSyncWithForm()))
  S2PshowArea()
  S2PproposeOutput()
)

; Sub-cells normally use the same view as the top
procedure(S2PviewChanged()
  S2PgForm->pViewList->value = S2PgForm->pView->value
  S2PcellChanged()
)

; Show the cellview in the form
procedure(S2PsetFormCV(cv)
  S2PgForm->pLib->value  = cv~>libName
  S2PgForm->pCell->value = cv~>cellName
  S2PgForm->pView->value =
    if(member(cv~>viewName S2Pviews) then cv~>viewName else car(S2Pviews))
  S2PgForm->pViewList->value = S2PgForm->pView->value
)

procedure(S2PfullSize()
  S2Parea = nil
  S2PshowArea()
)

; Select button: draw a box in the schematic window
procedure(S2PselectArea()
  if(S2PisFormCV(S2PwindowCV()) then
    hiSetCurrentWindow(S2PcurrentWin)
    enterBox(
      ?prompts  list("Click the first corner of the plot area" "Click the opposite corner")
      ?doneProc "S2PselectDone"
    )
  else
    warn("sch2pdf: Select needs this cellview open in the window the form was started from\n")
  )
)

procedure(S2PselectDone(win done box)
  let((cv)
    cv = geGetEditCellView(win)
    when(done && box && cv
      S2Parea = list(cv~>libName cv~>cellName cv~>viewName box)
      S2PshowArea()
    )
  )
)

procedure(S2PwarnUnsaved(cv)
  when(cv~>modifiedButNotSaved
    warn("sch2pdf: %s has unsaved edits; save first if the PDF looks outdated\n"
         cv~>cellName)
  )
)

; OK / Apply
procedure(S2PformCB()
  let((form plot cv items levels)
    form = S2PgForm
    plot = form->pPlot->value
    when(plot == "library"
      items = S2PcollectLib(form->pLib->value parseString(form->pViewList->value))
    )
    when(plot == "viewing area"
      cv = S2PwindowCV()
      if(cv && member(cv~>viewName S2Pviews) then
        S2PwarnUnsaved(cv)
        items = S2Pcollect(cv hiGetViewBBox(S2PcurrentWin) 0 nil nil nil)
      else
        warn("sch2pdf: the window is closed or its view is not one of %L\n" S2Pviews)
      )
    )
    when(plot == "cellview"
      cv = dbOpenCellViewByType(form->pLib->value form->pCell->value
                                form->pView->value nil "r")
      if(cv then
        S2PwarnUnsaved(cv)
        levels = 0
        when(form->pHier->value == "hierarchy"   levels = -1)
        when(form->pHier->value == "levels down" levels = form->pLevels->value)
        items = S2Pcollect(cv if(S2PareaValid() then nth(3 S2Parea) else nil) levels
                           parseString(form->pViewList->value)
                           parseString(form->pSkipLibs->value)
                           parseString(form->pSkipCells->value))
        dbClose(cv)
      else
        warn("sch2pdf: cannot open %s/%s/%s\n"
             form->pLib->value form->pCell->value form->pView->value)
      )
    )

    if(items then
      S2Pexport(items form->pOutput->value
        ?margin form->pMargin->value
        ?rotate form->pRotate->value
        ?view   form->pOpen->value
        ?color  form->pColor->value
        ?darken form->pColor->value && form->pDarken->value
        ?lineWidth nth(form->pLineWidth->value S2PlineWidths)
        ?stamp  form->pStamp->value && length(items) > 1
      )
    else
      warn("sch2pdf: nothing to plot\n")
    )
  )
)

procedure(S2Plabel(name text)
  hiCreateLabel(?name name ?labelText text ?justification 'right)
)

procedure(S2PcreateForm()
  let((lib cell view change update grid)
    change = "S2PcellChanged()"
    update = "S2PupdateForm()"
    if(isCallable('ddHiCreateLibraryComboField) then
      lib  = ddHiCreateLibraryComboField(?name 'pLib  ?value "" ?callback change)
      cell = ddHiCreateCellComboField(?name 'pCell ?value "" ?callback change)
    else
      lib  = hiCreateStringField(?name 'pLib  ?value "" ?callback change)
      cell = hiCreateStringField(?name 'pCell ?value "" ?callback change)
    )
    view = hiCreateCyclicField(?name 'pView ?choices S2Pviews ?value car(S2Pviews)
                               ?callback "S2PviewChanged()")
    grid = hiCreateGridLayout('S2Pgrid ?items list(
      list(S2Plabel('lPlot "Plot") 'row 0 'col 0)
      list(hiCreateRadioField(?name 'pPlot ?prompt ""
             ?choices list("library" "cellview" "viewing area")
             ?value "cellview" ?callback list(update)) 'row 0 'col 1)

      list(S2Plabel('lLib "Library Name") 'row 1 'col 0)
      list(lib 'row 1 'col 1)
      list(hiCreateFormButton(?name 'pBrowse ?buttonText "Browse"
             ?callback "ddsSyncWithForm(hiGetCurrentForm() 'pBrowse 'pLib 'pCell)")
           'row 1 'col 2)
      list(S2Plabel('lCell "Cell Name") 'row 2 'col 0)
      list(cell 'row 2 'col 1)
      list(S2Plabel('lView "View Name") 'row 3 'col 0)
      list(view 'row 3 'col 1)

      list(S2Plabel('lArea "Area to Plot") 'row 4 'col 0)
      list(hiCreateStringField(?name 'pArea ?value "Full Size" ?editable nil) 'row 4 'col 1)
      list(hiCreateHorizontalBoxLayout('S2PareaBox ?items list(
             list('stretch_item 1)
             hiCreateFormButton(?name 'pFull ?buttonText "Full Size"
               ?callback "S2PfullSize()")
             hiCreateFormButton(?name 'pSelect ?buttonText "Select"
               ?callback "S2PselectArea()")
             list('stretch_item 1)))
           'row 5 'col 1)

      list(S2Plabel('lHier "Hierarchy") 'row 6 'col 0)
      list(hiCreateGridLayout('S2PhierBox ?items list(
             list(hiCreateRadioField(?name 'pHier ?prompt ""
                    ?choices list("current level" "hierarchy" "levels down")
                    ?value "current level" ?callback list(update)) 'row 0 'col 0)
             list(hiCreateIntField(?name 'pLevels ?value 1 ?range list(1 nil)) 'row 0 'col 1)
             list('col_min_width 1 S2PlevelsWidth)
             list('col_stretch 0 0)
             list('col_stretch 1 0)
             list('col_stretch 2 1)))
           'row 6 'col 1)
      list(S2Plabel('lViewList "View Name List") 'row 7 'col 0)
      list(hiCreateCyclicField(?name 'pViewList ?choices S2Pviews ?value car(S2Pviews)) 'row 7 'col 1)
      list(S2Plabel('lSkipLibs "Skip Libraries") 'row 8 'col 0)
      list(hiCreateStringField(?name 'pSkipLibs ?value S2PskipLibs) 'row 8 'col 1)
      list(S2Plabel('lSkipCells "Skip Cells Below") 'row 9 'col 0)
      list(hiCreateStringField(?name 'pSkipCells ?value "") 'row 9 'col 1)

      list(S2Plabel('lOutput "PDF File") 'row 10 'col 0)
      list(hiCreateStringField(?name 'pOutput ?value "") 'row 10 'col 1)
      list(S2Plabel('lMargin "Margin (pt)") 'row 11 'col 0)
      list(hiCreateIntField(?name 'pMargin ?value 5 ?range list(0 nil)) 'row 11 'col 1)
      list(hiCreateBooleanButton(?name 'pRotate ?buttonText "Auto rotate by text direction"
             ?value t) 'row 12 'col 1)
      list(hiCreateBooleanButton(?name 'pOpen ?buttonText "Open PDF when done"
             ?value t) 'row 13 'col 1)
      list(hiCreateBooleanButton(?name 'pStamp ?buttonText "Print level and cell name on each page"
             ?value t) 'row 14 'col 1)
      list(hiCreateBooleanButton(?name 'pColor ?buttonText "Color"
             ?value nil ?callback update) 'row 15 'col 1)
      list(hiCreateBooleanButton(?name 'pDarken ?buttonText "Darken light colors"
             ?value t) 'row 16 'col 1)
      list(S2Plabel('lLineWidth "Line width") 'row 17 'col 0)
      list(hiCreateScaleField(?name 'pLineWidth ?prompt "" ?value 0 ?range 0:2)
           'row 17 'col 1)
      ; names of the three slider positions: left, middle, right
      list(hiCreateGridLayout('S2PwidthBox ?items list(
             list(hiCreateLabel(?name 'lWidth0 ?labelText "0 (Default)"
                    ?justification 'left) 'row 0 'col 0)
             list(hiCreateLabel(?name 'lWidth1 ?labelText "1 (Thick)"
                    ?justification 'center) 'row 0 'col 1)
             list(hiCreateLabel(?name 'lWidth2 ?labelText "2 (Ultrathick)"
                    ?justification 'right) 'row 0 'col 2)
             list('col_stretch 0 1)
             list('col_stretch 1 1)
             list('col_stretch 2 1)))
           'row 18 'col 1)
      list('col_stretch 0 0)
      list('col_stretch 1 1)
      list('col_stretch 2 0)
    ))
    ; gensym: a fresh name, so reloading this file never clashes with an old form
    S2PgForm = hiCreateLayoutForm(gensym('S2PlayoutForm) "Export Schematic to PDF"
      hiCreateVerticalBoxLayout('S2Pvbox ?items list(grid list('stretch_item 1)))
      ?callback     "S2PformCB()"
      ?buttonLayout 'OKCancelApply
      ?dialogStyle  'modeless
      ?initialSize  560:570
    )
    hiInstantiateForm(S2PgForm)
    when(isCallable('ddHiCreateLibraryComboField)
      ddHiLinkFields(S2PgForm->pLib S2PgForm->pCell)
    )
    S2PgForm
  )
)

procedure(S2Popen(@optional (win hiGetCurrentWindow()))
  let((cv)
    cv = car(errset(geGetEditCellView(win)))
    if(!cv then
      warn("sch2pdf: open a schematic window first\n")
    else
      S2PcurrentWin = win
      unless(S2PgForm S2PcreateForm())
      S2PsetFormCV(cv)
      S2PautoOutput = S2PgForm->pOutput->value
      S2PupdateForm()
      hiDisplayForm(S2PgForm)
    )
  )
)

; Menu trigger: returns the list of menus to add to the window
procedure(S2PmenuTrigger(args)
  let((item)
    item = hiCreateMenuItem(
      ?name     'S2PexportItem
      ?itemText "Export PDF..."
      ?callback "S2Popen()"
    )
    list(hiCreatePulldownMenu('S2PpulldownMenu "PDF" list(item)))
  )
)

deRegUserTriggers("schematic"   nil 'S2PmenuTrigger)
deRegUserTriggers("schematicXL" nil 'S2PmenuTrigger)
printf("sch2pdf loaded: schematic window -> PDF -> Export PDF...\n")
