# sch2pdf

中文 | [English](README.md)

從 Virtuoso schematic 視窗直接輸出裁好白邊的向量 PDF，不用再手動把 PS 轉成 PDF。

- 可印整個 library、單一 cellview、框選範圍或目前畫面
- 可包含下層電路，每個 cell 一頁，合併成一個 PDF，附標題和書籤
- 支援黑白和彩色，可加深淺色、加粗線條

| 檔案 | 用途 |
|---|---|
| `sch2pdf.il` | Virtuoso 外掛：選單、視窗、列印 |
| `ps2pdf_sch.sh` | 轉檔腳本：PS 轉 PDF、裁切、合併（由外掛自動呼叫，也可單獨使用） |

## 需求

- Virtuoso Schematic Editor
- Ghostscript：終端機要能執行 `gs`
- `bash`
- `evince`：用來開啟 PDF，可換成其他程式（見[進階設定](#進階設定)）

## 安裝

### 1. 放置檔案

把 `sch2pdf.il` 和 `ps2pdf_sch.sh` 放在**同一個資料夾**。路徑不能包含單引號 `'`。

### 2. 設定 plotter

把下面整段貼到終端機執行。**只要貼一次**，重複貼會產生重複的設定。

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

- `sch2pdf` 是黑白，必要。
- `sch2pdf_color` 是彩色，只有勾選 Color 時才會用到。
- 如果用編輯器手動加入，每行結尾的 `\` 後面不能有空白。

### 3. 載入外掛

在 `.cdsinit` 加上這行，之後每次開 Virtuoso 都會自動載入：

```lisp
load("/your/path/sch2pdf.il")
```

也可以直接在 CIW 輸入同一行，立即載入。

> 外掛用 `deRegUserTriggers` 在 schematic 視窗加選單，可能蓋掉既有的自訂選單。如果發生這種情況，請刪除 `sch2pdf.il` 檔尾的兩行 `deRegUserTriggers(...)`，改在 CIW 輸入 `S2Popen()` 開啟視窗。

## 快速開始

1. 開啟一張 schematic。
2. 選 **PDF → Export PDF...**，或在 CIW 輸入 `S2Popen()`。
3. 確認 PDF File 的路徑，按 **OK**。

載入外掛之前就開著的 schematic 視窗可能沒有 PDF 選單，重新開啟該視窗即可。

## 視窗選項

用不到的欄位會依目前的選擇自動反灰。

### 列印範圍

| 選項 | 說明 |
|---|---|
| **Plot** | `library`：整個 library，每個 cell 一頁<br>`cellview`：指定的 cell<br>`viewing area`：視窗目前看到的範圍，以按下 OK 時的畫面為準 |
| **Library / Cell / View Name** | 要印的電路，預設為目前視窗的電路 |
| **Browse** | 從 Library Manager 選擇 |
| **Area to Plot** | 目前的列印範圍 |
| **Full Size** | 恢復成印整張 |
| **Select** | 在電路圖上點兩個角，只印框選的範圍 |

### 階層（只適用於 `cellview`）

| 選項 | 說明 |
|---|---|
| **Hierarchy** | `current level`：只印這一層<br>`hierarchy`：印所有下層<br>`levels down`：往下印指定的層數，`1` 是本層加下一層 |
| **View Name List** | 下層電路使用的 view（`library` 模式也會用到） |
| **Skip Libraries** | 不印也不展開的 library，用空白分隔 |
| **Skip Cells Below** | 這些 cell 本身會印，但不再往下展開，用空白分隔 |

- 同一個 cell 不論用了幾次，都只印一頁。
- 頁面由上層往下層排列。
- 框選範圍只對最上層有效，下層一律印整張。

### 輸出

| 選項 | 預設 | 說明 |
|---|---|---|
| **Color** | 關 | 彩色輸出 |
| **Darken light colors** | 開 | 加深太淺的顏色，只在勾選 Color 時有效 |
| **Line width** | `0` | `0` 維持原樣，`1` 至少 1 pt，`2` 至少 2 pt |
| **PDF File** | 工作目錄下的 `<cell>.pdf`（`library` 模式為 `<library>.pdf`） | 同名檔案會**直接覆蓋** |
| **Margin (pt)** | `5` | 白邊寬度，整數 |
| **Print level and cell name on each page** | 開 | 在每頁上方印標題，例如 `Level 1:  MyLib / bias_gen`；`library` 模式沒有 Level。只有一頁時不印 |
| **Auto rotate by text direction** | 開 | 圖橫躺時依文字方向轉正 |
| **Open PDF when done** | 開 | 完成後自動開啟 PDF |

不論有沒有印標題，PDF 都會附上書籤，列出每一頁的名稱。

## 建議設定

| 用途 | 設定 |
|---|---|
| 論文插圖 | `cellview`、`current level`、黑白、Line width `1` |
| 簡報 | 勾選 Color 和 Darken light colors、Line width `1` 或 `2` |
| 設計審查、存檔 | `cellview`、`hierarchy`、印標題 |

線條加粗時，較小的文字可能糊在一起。輸出後請放大檢查 W/L 等小字。

## 進階設定

修改 `sch2pdf.il` 開頭的 user settings，存檔後重新 `load`。重新載入前請先關閉 Export 視窗。

| 變數 | 預設 | 說明 |
|---|---|---|
| `S2PskipLibs` | `"basic sample analogLib"` | 預設不展開的 library，**建議加入 PDK library** |
| `S2Pviews` | `list("schematic")` | 可選的 schematic view 名稱 |
| `S2PdarkenLimit` | `0.35` | 顏色加深的程度，0 到 1，越小越深 |
| `S2PlineWidths` | `list(0.0 1.0 2.0)` | 滑桿三個刻度的最小線寬（pt） |
| `S2PlevelsWidth` | `70` | 層數格子的寬度（像素） |
| `S2Pviewer` | `"evince"` | 開啟 PDF 的程式 |
| `S2PtemplateFile` | `"~/sch2pdf_template.il"` | 從 Print 視窗存出的 template。檔案存在時會改用裡面的 plotter 和紙張，Color 不會切換 plotter |

### 更換紙張大小

`.cdsplotinit` 和 `sch2pdf.il` 要一起改，兩邊必須一致：

- `.cdsplotinit`：`:paperSize="名稱" 寬 高:`，單位是解析度點數（吋 × 300）
- `sch2pdf.il`：`S2PpaperSize` 填名稱，`S2PpaperDim` 填吋數

## 單獨使用轉檔腳本

```sh
chmod +x ps2pdf_sch.sh                                # 第一次使用前執行

./ps2pdf_sch.sh amp.ps                                # 產生 amp.pdf
./ps2pdf_sch.sh *.ps                                  # 批次轉換
MARGIN=10 ROTATE=1 ./ps2pdf_sch.sh amp.ps             # 設定白邊並轉正
MERGE=all.pdf ./ps2pdf_sch.sh top.ps ota.ps bias.ps   # 依序合併
```

csh/tcsh 要在前面加 `env`：

```csh
env MARGIN=10 ROTATE=1 ./ps2pdf_sch.sh amp.ps
```

| 選項 | 預設 | 說明 |
|---|---|---|
| `MARGIN` | `5` | 白邊寬度（pt，整數） |
| `CROP` | `1` | `0` 表示不裁切，保留原紙張大小 |
| `ROTATE` | `0` | `1` 表示依文字方向轉正 |
| `MERGE` | 無 | 合併後的 PDF 檔名 |
| `TITLES` | 無 | 標題文字檔，每行對應一個輸入檔，合併時作為書籤 |
| `STAMP` | `0` | `1` 表示把標題印在每頁上方，需搭配 `TITLES` |
| `DARKEN` | `0` | 顏色加深的亮度上限，例如 `0.35`；`0` 表示關閉 |
| `LINEW` | `0` | 最小線寬（pt）；`0` 表示關閉 |
| `GS` | `gs` | Ghostscript 的路徑 |

每個輸入檔都會在同一個資料夾產生同名的 `.pdf`，已存在的會被覆蓋。

## 疑難排解

| 狀況 | 處理方式 |
|---|---|
| `Paper size "16x11" is unknown to printer` | 執行 `cat -A ~/.cdsplotinit`，確認 plotter 設定存在，而且接續行的結尾是 `\$`。`\ $` 表示多了空白，`\^M$` 表示是 Windows 換行 |
| `NOT in the PDF (no plot output)` | 列出的 cell 沒有印出來，原因看 CIW 中更前面的訊息。空白的電路也可能出現這個訊息 |
| 勾 Color 後印不出來 | 確認 `~/.cdsplotinit` 裡有 `sch2pdf_color` |
| `PDF conversion failed` | 查看訊息中的 `log.txt`，並確認終端機能執行 `gs` |
| `missing .../ps2pdf_sch.sh` | 兩個檔案沒有放在同一個資料夾 |
| 彩色圖有物件消失 | 純白的物件不會被加深，在白底上看不到，請改用黑白 |
| 大電路的小字沒有印出來 | 加大紙張（見[更換紙張大小](#更換紙張大小)），或用 Select 分區輸出 |
| `has unsaved edits` | 電路有未存檔的修改。如果 PDF 不是最新內容，先存檔再輸出 |
| 每個 PDK 元件都各印一頁 | 把 PDK library 加入 Skip Libraries |

輸出失敗時，暫存檔會留在 CIW 訊息顯示的 `/tmp/sch2pdf...` 資料夾，查完可以直接刪除。

## 限制

- 只支援 schematic，不支援 layout。
- 不支援 multi-sheet schematic 的分頁列印。
