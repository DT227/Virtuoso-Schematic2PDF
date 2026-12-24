#!/bin/bash
# ps2pdf_sch.sh - Convert PS/EPS files from Virtuoso to cropped vector PDFs
#
# Usage:  [OPTION=value ...] ./ps2pdf_sch.sh a.ps [b.eps ...]
#         (csh/tcsh: env OPTION=value ... ./ps2pdf_sch.sh a.ps)
# Output: a .pdf with the same name, next to each input (overwritten if present)
#
# Options:
#   MARGIN=10      white margin in pt, integer (default 5)
#   CROP=0         do not crop, keep the original paper size
#   ROTATE=1       turn sideways drawings upright, based on the text direction
#   MERGE=all.pdf  also merge the results into one PDF, in input order
#   TITLES=t.txt   one title per line, matching the inputs; used as PDF
#                  bookmarks when MERGE is set
#   STAMP=1        also print the title at the top of each page (needs TITLES)
#   DARKEN=0.35    darken light colors down to this brightness, 0 to 1,
#                  smaller is darker (pure white is kept, 0 = off)
#   LINEW=0.6      minimum line width in pt (0 = off)
#   GS=/path/gs    Ghostscript to use (default: gs from the PATH)

GS=${GS:-gs}
MARGIN=${MARGIN:-5}
CROP=${CROP:-1}
ROTATE=${ROTATE:-0}
MERGE=${MERGE:-}
TITLES=${TITLES:-}
STAMP=${STAMP:-0}
DARKEN=${DARKEN:-0}
LINEW=${LINEW:-0}
[ "$ROTATE" = 1 ] && AR=/PageByPage || AR=/None

[ $# -ge 1 ] || { echo "Usage: $0 file.ps [file2.eps ...]" >&2; exit 1; }
command -v "$GS" >/dev/null || { echo "Error: Ghostscript ($GS) not found" >&2; exit 1; }

COMMON=(-q -dSAFER -dBATCH -dNOPAUSE)
PDFOPT=(-sDEVICE=pdfwrite -dCompatibilityLevel=1.4
        -dAutoRotatePages=$AR
        -dEmbedAllFonts=true -dSubsetFonts=true
        -dAutoFilterColorImages=false -dColorImageFilter=/FlateEncode
        -dAutoFilterGrayImages=false  -dGrayImageFilter=/FlateEncode
        -dDownsampleColorImages=false -dDownsampleGrayImages=false
        -dDownsampleMonoImages=false)

# Darken colors / thicken lines: wrap the PostScript color and stroke operators
# before the input file is read
FX=""
if [ "$DARKEN" != 0 ]; then
    FX+="
/s2pRGB /setrgbcolor load def
/s2pDark {
    currentcolorspace 0 get /Pattern ne {
        currentrgbcolor 3 copy .11 mul exch .59 mul add exch .3 mul add
        dup $DARKEN gt 1 index .985 lt and {
            $DARKEN exch div 4 1 roll
            3 { 3 index mul 3 1 roll } repeat
            s2pRGB pop
        } { pop pop pop pop } ifelse
    } if
} def
"
    for op in setgray setcmykcolor sethsbcolor setcolor; do
        FX+="/s2p_$op /$op load def /$op { s2p_$op s2pDark } def
"
    done
    FX+="/setrgbcolor { s2pRGB s2pDark } def"
fi
if [ "$LINEW" != 0 ]; then
    FX+="
/s2pStroke /stroke load def
/stroke {
    gsave
    $LINEW matrix defaultmatrix dup 0 get dup mul exch 1 get dup mul add sqrt mul
    matrix currentmatrix aload pop pop pop
    4 1 roll mul 3 1 roll mul sub abs sqrt
    dup 0 gt { div dup currentlinewidth gt { setlinewidth } { pop } ifelse }
             { pop pop } ifelse
    s2pStroke grestore newpath
} def"
fi

# Title of the n-th input file, with PostScript special characters escaped
title() { [ -n "$TITLES" ] && sed -n "$1p" "$TITLES" | sed 's/[\\()]/\\&/g'; }

# Add a strip above the page and print the title in it: stamp file.pdf "title"
stamp() {
    local w h fs
    # The drawing starts exactly MARGIN from the lower left corner, so the page
    # size follows from its bounding box
    read -r w h fs <<< "$("$GS" "${COMMON[@]}" -sDEVICE=bbox "$1" 2>&1 | awk -v m="$MARGIN" '
        /^%%BoundingBox:/ { if ($4>w) w=$4; if ($5>h) h=$5 }
        END { w+=m; h+=m; fs=int(w/45); if (fs<8) fs=8; print w, h, fs }')"
    "$GS" "${COMMON[@]}" "${PDFOPT[@]}" -dAutoRotatePages=/None \
        -dDEVICEWIDTHPOINTS="$w" -dDEVICEHEIGHTPOINTS=$((h + 2 * fs)) -dFIXEDMEDIA \
        -sOutputFile="$1.tmp$$" -c "<</NeverEmbed [ ]>> setdistillerparams
        <</EndPage { exch pop 2 ne dup {
            gsave initgraphics 0 setgray
            /Helvetica-Bold findfont $fs scalefont setfont
            $MARGIN $h $fs 2 idiv add moveto
            ($2) dup stringwidth pop $w $MARGIN 2 mul sub exch div
            dup 1 lt { dup scale } { pop } ifelse show
            grestore } if } >> setpagedevice" -f "$1" && mv -f "$1.tmp$$" "$1"
}

status=0
idx=0
pdfs=()
for in in "$@"; do
    idx=$((idx + 1))
    if [ ! -r "$in" ]; then
        echo "Skip: cannot read $in" >&2; status=1; continue
    fi
    out="${in%.*}.pdf"
    if [ "$in" = "$out" ]; then
        echo "Skip: $in is already a PDF" >&2; status=1; continue
    fi

    size=()
    # Empty NeverEmbed: embed standard fonts such as Helvetica too (journals
    # often require it)
    setup="<</NeverEmbed [ ]>> setdistillerparams"
    if [ "$CROP" = 1 ]; then
        # Measure the drawing; for several pages use the union of all pages
        box=$("$GS" "${COMMON[@]}" -sDEVICE=bbox "$in" 2>&1 | awk -v m="$MARGIN" '
            /^%%BoundingBox:/ && $4 > $2 && $5 > $3 {
                if (!n++) { a=$2; b=$3; c=$4; d=$5 }
                if ($2<a) a=$2; if ($3<b) b=$3
                if ($4>c) c=$4; if ($5>d) d=$5
            }
            END { if (n) print c-a+2*m, d-b+2*m, m-a, m-b }')
        if [ -n "$box" ]; then
            read -r w h dx dy <<< "$box"
            size=(-dDEVICEWIDTHPOINTS="$w" -dDEVICEHEIGHTPOINTS="$h" -dFIXEDMEDIA)
            setup="$setup <</PageOffset [$dx $dy]>> setpagedevice"
        else
            echo "Warning: no bounding box in $in, not cropped" >&2
        fi
    fi

    if "$GS" "${COMMON[@]}" "${PDFOPT[@]}" "${size[@]}" -sOutputFile="$out" -c "$setup $FX" -f "$in"; then
        if [ "$STAMP" = 1 ] && [ -n "$TITLES" ]; then
            stamp "$out" "$(title $idx)" || { echo "Failed: title on $out" >&2; status=1; continue; }
        fi
        echo "OK: $out"
        pdfs+=("$out")
    else
        echo "Failed: $in" >&2; status=1
    fi
done

# Merge: if any file failed, do not merge and leave the old PDF untouched
if [ -n "$MERGE" ]; then
    if [ $status -ne 0 ]; then
        echo "Not merged: some files failed" >&2; exit 1
    fi
    tmp="$MERGE.tmp$$"
    marks=""   # bookmarks (assumes one page per input file)
    if [ -n "$TITLES" ]; then
        for ((i = 1; i <= ${#pdfs[@]}; i++)); do
            marks+=" [ /Page $i /View [/Fit] /Title ($(title $i)) /OUT pdfmark"
        done
    fi
    if "$GS" "${COMMON[@]}" "${PDFOPT[@]}" -dAutoRotatePages=/None -sOutputFile="$tmp" \
            -c "<</NeverEmbed [ ]>> setdistillerparams$marks" -f "${pdfs[@]}" && mv -f "$tmp" "$MERGE"; then
        echo "Merged: $MERGE"
    else
        rm -f "$tmp"; echo "Failed: merge to $MERGE" >&2; status=1
    fi
fi
exit $status
