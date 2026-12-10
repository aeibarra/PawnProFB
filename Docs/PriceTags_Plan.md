# Price tag system (plan)

Saved 2026-12-08. Status: step 1, 2a and 2b tested and committed 2026-12-09 on branch `feature/price-tags`; 2c (with the double-click fit) tested and committed 2026-12-09; the early print test tested and committed 2026-12-09 (size right; the Epson's paper corner 1.6 mm off its driver's); 2d (fonts, alignment, fixed text, text that doesn't fit) tested and committed 2026-12-09; 2e (barcode, Code 128) tested and committed 2026-12-09; 2f split in two: rotation tested and committed 2026-12-09; no-print zones tested and committed 2026-12-10; 2g (copy a design, the default design) tested and committed 2026-12-10; 2h (undo) skipped for now. Step 3 split (the user, 2026-12-10): part 1, what needs no tag printer, tested and committed 2026-12-10; paper size and position wait for the borrowed tag printers. Step 4 (label queue) designed with the user 2026-12-10, in two slices: 4a (the tag log, the print confirmation, the Items screen) tested by the user and committed 2026-12-10, with additions asked for while testing (the Pic and Tag columns, cameras on Search Customer, the sale strip border, the status colour bars) and the right-click Needs New Tag, also tested and committed; 4b (Receive Stock's Print Tags) tested by the user and committed 2026-12-10. Next: step 3 part 2 (paper size, position) when the borrowed tag printers arrive.

## Goal

Print the price tags that hang on jewelry for sale, using the item data already in PawnPro, on labels the store designs itself.

Today the stores design and print their tags in separate label software, either the program that came with the printer or a general one (for example Bravo), and type the item details by hand. PawnPro should replace the retyping, and the store should still be the one designing its tags.

## Decisions (2026-12-08)

- **Two modules, related but independent.**
  - **Label designer:** its own button in the system. A blank canvas where the store sets the label size and places item information visually.
  - **Label queue:** in Receive Stock and on the For Sale items. Tracks which tags were printed and which still need printing, and prints or reprints them.
- **Our own designer, store-friendly, like the label programs the stores already use.** ReportBuilder's end-user designer (installed, Standard 23) was considered and set aside: it is built for programmers.
- **Built little by little.** No deadline.
- **Printing through the Windows driver**, like the 80 mm receipts, so any brand of label printer works. Raw printer languages (ZPL and others) only if barcodes come out poor through the driver.
- **Test printers:** when printing is close, the user borrows a couple of the stores' tag printers and we test on all of them.
- **No import of existing designs.** Each label program saves designs in its own format; each store redoes its tag once in ours.

## Order

| # | Step | Needs a label printer? | Status |
|---|---|---|---|
| 1 | Foundation: design model, drawing code, item data, design storage, test screen | No | Done 2026-12-09 |
| 2 | Designer, in small usable pieces | No (early test print to the Epson or to PDF) | Done: 2a to 2g and the early print test (2f zones and 2g on 2026-12-10); 2h skipped for now |
| 3 | Printing: label printer through the driver, Test Print | **Yes** (borrowed) | Part 1 (no tag printer needed) done 2026-12-10; paper size and position wait for the printers |
| 4 | Label queue: what needs a tag, print log, reprint, Receive Stock and Items screen | Yes | 4a and 4b committed 2026-12-10 |

The designer comes before printing on purpose. Screen and paper use the **same drawing code** (only the scale changes: about 96 dots per inch on screen, 203 or 300 on a label printer). That keeps what you see and what prints the same, so printing is a thin layer at the end, done when the borrowed printers are here.

## Architecture

### Rules

1. **The design model knows nothing about the screen, the printer or the database.** It is plain data. That keeps it testable in a console test, like the pawn period tests.
2. **One drawing routine** draws a design for one item onto any canvas at any resolution. The designer, the preview and the printer all call it. Nothing else draws a label.
3. **Measurements are millimetres in the model.** Pixels and printer dots exist only inside the drawing code.
4. **SQL lives in three units only:** design storage, item data and the tag queue (`uLabelQueue`, step 4). Forms never contain label SQL.
5. **Forms stay thin.** The designer changes the model through small operations (move, resize, set font, ...). That keeps the form simple and makes undo possible later (command pattern).
6. **Designs are saved as JSON with a format version**, so later versions of PawnPro still open older designs.
7. **Repo conventions apply:** `uPawnDialogs` for messages, `uPrinting` (`GetPrintTarget(pdPriceTag)`) for the printer, `Step<N>_*` in `uDBMigrations` for every schema change, `DM.ConnFB` for the database, English data from the base lookup tables (not the `clnJ*` memtables; see "English is the language of record").

### Units

All label units start with `uLabel` so they sort together.

| Unit | What it holds | Uses | Never uses |
|---|---|---|---|
| `uLabelDesign.pas` | `TLabelDesign` (name, width and height in mm, elements) and `TLabelElement` (kind: field, fixed text, barcode or no-print zone; field, position, size, font, alignment, rotation). JSON save and load | System units only | VCL, database |
| `uLabelFields.pas` | The list of item fields a label can show: id, caption for the designer, sample value. `TLabelValues`: field id → text, for one item | System units only | VCL, database |
| `uLabelBarcode.pas` | Barcode encoding: turns a value into bars (Code 128, built in 2e). A 2D code (QR / DataMatrix) would be added here as its own function | System units only | VCL, database |
| `uLabelRender.pas` | Draws a design + values onto a `TCanvas` at a given DPI and zoom. Nothing is drawn inside a no-print zone. Designer mode also draws guides (zones shaded, frames, selection) | Design, fields, barcode, `Vcl.Graphics` | Database, forms |
| `uLabelItemData.pas` | Reads one or many items and fills `TLabelValues` (joins the J lookups, formats price and weight) | Fields, `DM.ConnFB` | Forms, drawing |
| `uLabelDesignStore.pas` | Lists, loads, saves, copies and deletes designs in `LABEL_DESIGNS`; the store's default design | Design, `DM.ConnFB` | Forms, drawing |
| `uLabelUnits.pas` | Inches / millimetres: conversion, how lengths show in the boxes, reading typed lengths | System units only | VCL, database |
| `uLabelRuler.pas` | The designer's rulers: where the ticks go (plain arithmetic) and drawing them | Units, render, `Vcl.Graphics` | Database, forms |
| `uLabelEditor.pas` | `TLabelDesignEditor`: the design being edited, its saved number and whether it has unsaved changes. Every change goes through it and fires `OnChange` (undo hooks in here later) | Design | VCL, database |
| `LabelDesigner.pas/.dfm` | `TfrmLabelDesigner`: the designer screen | All of the above | SQL |
| `uLabelPage.pas` | The printer's page (dpi, paper, the part it can reach) and what won't fit, in words for the store | Design, units | VCL, printer, database |
| `uLabelPrint.pas` (started in the early print test) | Prints designs to the tag printer, one label per page | Render, page, `uPrinting` | Forms |
| `uLabelQueue.pas` (step 4) | What needs a tag (`NeedsTagCondition`, `TagStateColumn`, `ItemsNeedingTags`); writes the print log; the `IN (...)` lists for many items (`ItemNoLists`, also used by `uLabelItemData`) | A FireDAC connection passed in (no `PawnDM`: the label tests compile it) | Drawing |

### Element kinds (first version)

- **Field:** a value from the item (price, description, ...).
- **Text:** fixed text typed by the store (a store name, "14K", "Thank you").
- **Barcode:** the item's barcode.
- **No-print zone** (2f): nothing prints inside it, such as a tag's tail.

Lines and boxes come later, only if a store needs them.

### First field list

Item number / barcode (`INV_ITEM_BARCODE`), price (`UNIT_PRICE`), description, type, style, metal, gender, karat, weight with its unit, size / length, brand, model, serial number, store name, date put up for sale.

Left out on purpose: **cost**. Customers read the tags. Some jewelers print the cost as a letter code; ask the stores before adding it.

### Barcode

- The tag's barcode must be what the sale screens accept: `INV_ITEM_BARCODE`, today the item number as 6 digits (`TDM.GetBarcode`, for example `062086`). Sell Items matches a scan exactly against it.
- **Code 128** (numeric set C) is simple to write ourselves. Six digits come to about 68 bar widths.
  - One printer dot per bar width at 203 dpi (0.125 mm) is about 8.5 mm plus the blank margins. Many scanners struggle with bars that thin.
  - Two dots (0.25 mm) is about 17 mm plus margins: wider than a typical 12–13 mm tag wing, unless the barcode runs along the wing's long side.
- **QR or DataMatrix** fit a small square much better, but need a 2D scanner and a barcode library (license to check). Still to decide, after asking which scanners the stores have; 2e built Code 128 only (see "2e built").
- Bar widths are always whole printer dots; the drawing code rounds them, never stretches them.

### Design storage (schema)

Added in step 1 with the full schema-change checklist (CLAUDE.md "When you add a schema change"): migration script, `PawnPro_DB_Firebird50_Schema.sql`, regenerated full deploy, `Step19_LabelDesigns` in `uDBMigrations`, `CURRENT_DB_VERSION` = 19.

```
LABEL_DESIGNS
  DESIGN_NO     INTEGER GENERATED BY DEFAULT AS IDENTITY, primary key
  DESIGN_NAME   VARCHAR(60) NOT NULL, unique
  LAYOUT        BLOB SUB_TYPE TEXT   -- the design as JSON (with its format version)
  CREATED       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
  MODIFIED      TIMESTAMP
```

The label size lives inside the JSON, not in columns. The store's default design is APP_STATE `LABEL_DEFAULT_DESIGN` (integer).

## Step 1: foundation

- `uLabelDesign`, `uLabelFields`, `uLabelRender` (field and text elements; barcode waits for step 2e).
- `uLabelItemData`: values for one item.
- `LABEL_DESIGNS` + `uLabelDesignStore` (schema v19).
- A small test screen: type an item number, see a sample design drawn at 100 %, 200 % and 400 %.
- Console tests in `Tools\Tests` (`RunLabelTests.ps1`): JSON save and load give back the same design; mm to dots at 96, 203 and 300 dpi.

**Done when** a design saved to the database and read back draws the same item the same way at every zoom.

### Built (2026-12-09)

- Units: `uLabelFields`, `uLabelDesign`, `uLabelRender`, `uLabelItemData`, `uLabelDesignStore`, and the screen `LabelDesigner.pas` (`TfrmLabelDesigner`).
- Schema v19: `LABEL_DESIGNS` (`Step19_LabelDesigns`, `Schema/Migrations/PawnPro_FB5_LabelDesigns.sql`, schema file, full deploy regenerated).
- `Tools\Tests\RunLabelTests.ps1`: 285 checks pass. Besides the plan's checks, it draws a design on a bitmap and checks that nothing is drawn outside the label.
- Work is on branch `feature/price-tags`, so AJ fixes can still ship from `main`.

Decisions made while building:

- **The test screen is the first version of the Label Designer**, not a throwaway screen. Step 2 adds editing to it.
- **The Label Designer button is visible on the branch** (Settings tab, next to Printer Settings). The plan said hidden until step 2, but then step 1 could not be tested; since the branch is not released, stores can't see it.
- **The design's name is stored only in `DESIGN_NAME`**, not in the JSON: one copy, no drift.
- **Prices without cents when whole:** `$1,250`, but `$1,249.99`. A tag has little room.
- **Description** follows the sale receipt's rule (`TSaleTicket.ItemDescription`): the item's description, or metal + type when it has none.
- **Element boxes:** text is one line, vertically centred, cut at the box's edges. Shrink to fit is decided in 2d.
- **Elements drawn outside the label are cut at its edge**, as on the paper.
- **Name lookups compare like the unique key** (the column's collation), so "Sample Tag" and "sample tag" are the same name.

### Step 1 tests

The first start of this build moves the test database to schema 19 (a new table only; older EXEs still run on it).

1. Settings tab → **Label Designer**. With no designs: an empty canvas and "No label designs yet".
2. **Add Sample Design** → "Sample tag 2.2 x 0.5 in" appears and is selected. Status: 55.88 x 12.7 mm (2.2 x 0.5 in). Left wing: $1,250 and 062086; right wing: 14K and 3.5 g. Dotted boxes around the four elements.
3. Click **Add Sample Design** again → no second copy; the same design stays selected.
4. Zoom 100 %, 200 %, 400 %, 800 % → the same tag, only bigger; at 800 % the canvas scrolls.
5. Type an item number of a For Sale item (for example `062086` on the Perez copy) + Enter → its price, number, karat and weight. Compare with the item's screen.
6. An item with no karat or weight → those boxes are empty (not 0K, not 0 g).
7. An item with cents in its price → `$1,249.99`; whole → `$1,250`.
8. A number that doesn't exist → "No item has the number ..."; the tag doesn't change.
9. Clear the number + Enter → back to the sample values.
10. Close and reopen → the sample design is still there.

## Step 2: designer

Each piece is usable on its own:

- **2a** Label setup: name, width × height (mm or inches), blank canvas with rulers, zoom.
- **2b** Place fields: field list on the side; add a field to the label; select, move with the mouse or the arrow keys, delete.
- **2c** Resize; exact position and size in a properties panel.
- **2d** Font (name, size, bold), alignment, fixed text. Decide what happens when text doesn't fit: shrink to fit or cut.
- **2e** Barcode element (Code 128; QR / DataMatrix decision).
- **2f** Rotation (0, 90, 180, 270) and no-print zones, for fold-over tags (two wings joined by a tail; the back wing is usually turned 180°). Built in two parts: rotation first, then the zones.
- **2g** Design list: copy, set as default. (New, open, rename and delete came early, in 2a.) Deleting the default design must clear `LABEL_DEFAULT_DESIGN`.
- **2h** Undo / redo: **skipped for now** (the user, 2026-12-10). Tags are small and stores may never miss it; it belongs to a later phase, if stores ask. See "2h: undo (skipped for now)".

### 2a built (2026-12-09, tested by the user the same day)

- New units: `uLabelUnits`, `uLabelRuler`, `uLabelEditor` (see the units table). `TLabelDesignStore.Delete`; `CheckLabelSize` / `LabelSizeInRange` in `uLabelDesign`; `PawnYesNoCancel` in `uPawnDialogs`.
- The screen: design list with **New**, **Save**, **Delete** and **Add Sample Design** on top; a **Label** box on the right (name, width, height, units) and the **Show an item** box under it; the label with rulers in the middle.
- `RunLabelTests.ps1`: 1177 checks pass (units, typed lengths, ruler ticks at every zoom, rulers drawn only in their bands, size limits, the editor's change events and refusals, new-design names).

Decisions made while building:

- **New saves at once**, named "New label" ("New label 2", ... when taken) with the size of the design on screen, so it is in the list right away; the cursor goes to the Name box to rename it.
- **Typed values apply when leaving the box or pressing Enter**, and before any save. A bad value shows a message and the box goes back to the design's value.
- **Sizes:** from 5 mm to 300 mm (0.2 in to 11.81 in) on each side. Typed in the chosen unit; a unit typed after the number wins (`56 mm` while showing inches; `2.2"`); `2,2` reads as `2.2`.
- **Inches or millimetres is a per-user display setting** (`[LabelDesigner] Units` in the local PawnPro.ini), default inches. Designs stay in millimetres. Inches show 3 decimals, millimetres 2. A box left untouched keeps the exact stored size, so tabbing through doesn't mark the design changed.
- **Resizing leaves the elements where they are**; anything now off the label is cut, as on paper.
- **Unsaved changes:** the title shows `*`, the status line says "Not saved.", and Save is enabled only then. Opening another design, New, Add Sample Design or Close asks "Save the changes ...?" with Yes / No / Cancel.
- **Delete asks first** and can't be undone; the first remaining design opens.
- **Rulers** run along the top and the left, 0 at the label's corner, on screen only. Ticks are never closer than 4 pixels; on a 96 dpi screen that is sixteenths of an inch at every zoom, and 2 mm steps at 100 % but 1 mm from 200 %.
- **The item shown stays** when another design opens, to compare designs on the same item.

### 2a tests

1. Settings tab → **Label Designer** → the first design opens. Right side: its name, Width 2.2, Height 0.5, Units Inches. Rulers on top and left, 0 at the label's corner, 1 and 2 at the inches.
2. Units → **Millimeters** → 55.88 and 12.7; rulers numbered every 10 mm. Close and reopen → still millimetres. (Back to inches if preferred.)
3. Zoom 100 % and 800 % → ruler ticks never smudge (in millimetres: 2 mm steps at 100 %, 1 mm at 800 %); at 800 % the rulers scroll with the label.
4. **New** → "New label" is added and selected, same size as the design before, Name box ready to type. Type "Ring tag" + Enter → title "Label Designer - Ring tag *", Save enabled, status "Not saved."
5. Width 1.5, Height 1 + Tab → the label and rulers redraw at the new size. Type `40 mm` in Width while in inches → shows 1.575.
6. Width `abc` → message, box goes back. Width 0.1 → "A label can be from 5 mm to 300 mm ...", box goes back. Empty name → "Give the label design a name."
7. **Save** → the `*` goes, Save disabled, "Ring tag" in the list in name order.
8. Change the width, then pick another design in the list → "Save the changes ...?". **Cancel** → stays, change kept. **No** → the other design opens; back to Ring tag → old width. **Yes** → saved, then switches.
9. Change something, then **Close** (or Esc) → the same question; Cancel keeps the screen open.
10. Rename Ring tag to the sample's name, Save → "There is already a label design named ..."; it stays unsaved.
11. **Delete** Ring tag → asks → gone, the first remaining design opens. Delete every design → "No label designs yet..." and the boxes empty and greyed. **New** from there → a 2.2 x 0.5 in label.
12. Show an item (step 1 test 5) still works, and the item stays when switching designs.

### 2b built (2026-12-09, tested by the user the same day)

- The **field list** is on the left. Drag a field onto the label (it lands centred where it is let go) or double-click it (it lands in the middle of the label).
- **Selecting:** a click selects the element under the mouse (a blue frame; its name shows in the **Selected** box on the right). A click on empty space selects nothing.
- **Moving:** drag with the mouse, or the arrow keys (0.1 mm; with Shift, 1 mm) while the label has the focus. **Removing:** the Delete key, or **Remove** in the Selected box.
- Code: `TLabelDesignEditor` gained `Select`, `ElementAt`, `AddField`, `MoveSelectedTo` / `MoveSelectedBy`, `DeleteSelected`; `TLabelDesign.ElementAt`; in `uLabelRender` `ToMMX` / `ToMMY` (pixel to millimetres), `DrawSelection`, `MeasureLabelText` and the `ldoEmptyFieldNames` option; `LabelFieldCaption` in `uLabelFields`.
- `RunLabelTests.ps1`: 1276 checks pass.

Decisions made while building:

- **A new field** uses the default font (Arial 8, left-aligned). Its box fits the field's sample value plus 1 mm across and 0.4 mm down, rounded up to a tenth of a millimetre, never bigger than the label.
- **Elements stay on the label:** a drop, a drag or an arrow key never puts any part of one past the edge. One left partly off by making the label smaller is cut until it is moved, then it comes back on.
- **A drag moves in 0.1 mm steps from where the element was**, and only after the mouse has moved 3 pixels: a click never moves anything by accident.
- **Where elements overlap, a click keeps the selected one**, so it can be dragged out from under another.
- **A field with no value for the item shown shows its name in grey**, on screen only: nothing prints there. Otherwise an empty field would be an invisible box.
- **The screen opens maximized**: the field list, the label and the properties need the room.
- Each mouse move of a drag is its own change for now; undo (2h) will make one drag one step.
- Fixed on the way (found reading the code, not seen in testing): a change made while the canvas was scrolled (at 800 %) could put the label back at the top-left, out of step with the scroll bars. Dragging at 800 % would have hit it all the time.

### 2b tests

1. Open the Label Designer → it fills the screen; the field list is on the left; the Selected box says "Nothing selected".
2. Drag **Description** onto the label's blank tail → "Yellow Gold Ring" appears where it was dropped, with a blue frame; Selected: Description; the title gets a `*`.
3. Double-click **Store name** → it appears in the middle of the label, selected.
4. Drag it around → it moves in small steps and stops at the label's edges. Save, then just click an element without moving → no `*`.
5. Arrow keys → it moves 0.1 mm a press (watch the rulers); Shift + arrows → 1 mm. The arrows don't jump to another control.
6. Click empty space → nothing selected; Remove is greyed.
7. Drag one field over another, then click where they overlap → the selected one stays selected and can be dragged out.
8. Select one and press **Delete** → gone. Select another and click **Remove** → gone. Delete in the Name box still just deletes text.
9. Show a real item with no brand (step 1 test 5), add **Brand** → its box shows "Brand" in grey.
10. Save, close, reopen → the fields are where they were left.
11. Zoom 800 %, scroll right, move an element → the canvas doesn't jump.
12. Make the label narrower so a field is partly off → it is cut at the edge; press an arrow key on it → it comes fully back on the label.

### 2c built (2026-12-09, tested by the user the same day)

- **Resize handles** on the selected element: four corners and the middle of each side. Drag a handle to move those sides.
- **The Selected box** now has **Left**, **Top**, **Width** and **Height** (in the chosen units), applied like the label's own size: on leaving the box, on Enter, and before any save.
- The keyboard and mouse hints moved to the bottom of the field list.
- Code:
  - `TLabelBounds` and `TLabelEdges` in `uLabelDesign`, and `TLabelElement.Bounds`.
  - In `TLabelDesignEditor`: `ResizeSelected` (mouse) and `SetSelectedBounds` (typed).
  - In `uLabelRender`: `TLabelHandle`, `LabelHandleEdges`, `HandleRect`, `HandleAt`, and handles in `DrawSelection`.
- `RunLabelTests.ps1`: 1412 checks pass.

Decisions made while building:

- **Handles sit just outside the box**, so the whole box can still be grabbed to move it, however small it is at 100 %. Where handles overlap on a tiny box, the corners win.
- **A drag on a handle** moves its sides in 0.1 mm steps from where they were, and starts after 3 pixels, like moving. A side stops at the label's edge, and 1 mm short of the opposite side.
- **Typed values that don't fit are refused, with the reason:**
  - smaller than 1 mm;
  - bigger than the label;
  - left or top below 0;
  - past the right edge or the bottom.
  
  The box goes back to the element's values. Typed values are never quietly moved or shrunk, except by a hair: a box that misses by less than 0.03 mm (the rounding of an inch value shown to 0.001 in) is fitted exactly.
- **Untouched boxes are never checked.** An element left partly off the label (the label was made smaller) doesn't block saving or switching designs; it is refused only when someone types a new value for it.
- The cursor shows what a drag would do: arrows on a handle, a four-way arrow on an element.
- **Double-click fits the box to its text** (the user's request after testing 2c): on the element or on its handles, like double-clicking a column edge in Excel. The size follows the rule for a new field: the field's sample value (a text element's own text) in the element's own font, plus 1 mm across and 0.4 mm down. **The text stays where it is**: the box keeps its left edge, centre or right edge as the text is aligned, and its middle up and down, so only the box changes. It stays on the label. `TLabelDesignEditor.FitSelectedToText`, `ElementSampleText` in `uLabelRender`.

### 2c tests

1. Select a field → eight small white squares around it, and its Left, Top, Width and Height in the Selected box (in the chosen units).
2. Drag the right-hand handle → the box gets wider in small steps; the text stays put. The Width box changes while dragging. Drag it past the label's edge → it stops at the edge.
3. Drag the top-left corner inwards → it shrinks from that corner; keep going → it stops at about 1 mm.
4. Over a handle the cursor is a two-way arrow; over a field, a four-way arrow.
5. Zoom 100 % and select the smallest field → it can still be grabbed and moved by its middle.
6. Type Left 0.1, Top 0.05 (inches) + Enter → it jumps there. Type Width 3 → "The box can't be bigger than the label." and the boxes go back. Type Left 2 → "would go past the right edge". Type Width 0.01 → "at least 1 mm (0.04 in)". Type `abc` → "Type the position and size as numbers of in ...".
7. Switch Units to Millimeters → the four boxes show millimetres too.
8. Type a new Width and click on the label (or press Save) → the value is applied first.
9. Make the label narrower so a field is partly off, select it, then tab through its boxes without typing and press Save → it saves, no message.
10. Save, close, reopen → the sizes are kept.
11. Make a field much wider and taller with its handles, then double-click it → the box hugs its text again and the text doesn't move. Same with a double-click on one of its handles.
12. Double-click a centred field of the sample design after widening it from the right → it shrinks evenly round the text. Double-click a field at the label's right edge that is too narrow → it grows but stays on the label.

**Early print test** after 2c: print a design to the Epson TM-T20IV or to "Microsoft Print to PDF" at the label's size. That catches size and position problems early. The 80 mm receipts once printed about 7 mm off-centre through a driver, cause never proven.

### Early print test built (2026-12-09)

- **Test Print** in the designer's top bar prints one label, with the values on screen (sample or the item shown), to this PC's **item tag printer** (Printer Settings, `GetPrintTarget(pdPriceTag)`). For this test, the tag printer is set to the Epson or to Microsoft Print to PDF.
- Before printing, a confirmation gives the printer's facts and warns about what won't work, so no label is wasted:
  - the facts: dots per inch, the paper size set in the driver, where on the paper it can start printing;
  - the warnings: paper of another size than the label; parts of the label the printer can't reach, and how much on which side; dots that aren't square.
- The test label has a **thin black frame just inside its edge** (0.2 mm; `ldoEdgeFrame`). It shows the printed size and where the label landed; a frame cut off on one side means the print is shifted.
- Code: `uLabelPage` (page facts and warnings, no printer: console-tested), `uLabelPrint` (`ReadLabelPage`, `PrintLabel`), `uPrinting.SelectPrinter` made public. `RunLabelTests.ps1`: 1478 checks pass.

Decisions made while building:

- **The label's top-left corner goes at the paper's top-left corner**, as on a tag printer whose paper is the label. The drawing starts at minus the driver's unprintable offset (`PHYSICALOFFSETX/Y`), so a printer that can't reach its paper's edge loses that strip; the warning says how much. The label is never quietly moved to where the printer can reach: that would hide a wrong setup.
- **The driver's default settings are used** (`SelectPrinter`, a fresh default device mode). On a tag printer the store sets its label stock in Windows once. Setting the paper size from the design (`DEVMODE` custom size) is left for step 3, after seeing what the borrowed tag printers' drivers accept.
- **Print to PDF's Save As can be cancelled**: nothing prints, no error (`TPrinter.BeginDoc` leaves `Printing` False).
- The paper counts as the label's size within 0.5 mm; less than 0.1 mm out of reach isn't mentioned.
- `PriceTagDesigned` stays False: Printer Settings still says tag printing isn't built, which is true for the Items screen.

### Early print test: tests

Setup: Settings → **Printer Settings** → set the **item tag printer** to **Microsoft Print to PDF** (later to the Epson TM-T20IV).

1. Before setting it up: **Test Print** → "Item price tag: nothing was printed. No item tag printer is set up on this PC."
2. With Print to PDF, on the sample design: **Test Print** → the confirmation says 600 dpi, paper 8.5 x 11 in, printing from 0 in, and warns that the paper is 8.5 x 11 in and the label 2.2 x 0.5 in. **No** → nothing prints.
3. **Yes** → Save As → save the PDF. Open it at 100 % (or print it on paper): a thin frame at the page's top-left corner, **2.2 x 0.5 in (55.9 x 12.7 mm)**, with $1,250 / 062086 on the left wing and 14K / 3.5 g on the right, laid out as on screen.
4. Test Print again and **Cancel** the Save As → nothing happens, no error.
5. Show a real item, then Test Print → the confirmation says "with item ...", and its values print.
6. Make a design in millimetres, say 50 x 25 mm, with a few fields; print it to PDF → the frame measures 50 x 25 mm.
7. Set the tag printer to the **Epson TM-T20IV**. Test Print → the confirmation gives its dots per inch, its paper, and how far in from the left it starts printing, with a warning about the strip it can't reach. Print → the label at the top of the roll, the left strip missing as warned. Measure the frame's height (12.7 mm) and the printed width (55.9 mm minus the warned strip). Note how much paper it feeds and whether it cuts.

Tell me the measurements, where the frame landed, and anything odd: they decide how step 3 handles paper size and position.

### Early print test: results (2026-12-09)

Epson TM-T20IV, 80 mm roll, the sample design (2.2 x 0.5 in). Measured from a photo, to about 0.3 mm. The scale comes from the paper's own width and the frame's height; the tape lay higher than the paper and read about 3 % large.

- **Size: right.** From the first printed dot to the frame's right line: 51.7 mm, which is 55.8 mm minus the 4 mm strip the driver reports. The frame is 12.5 mm high between the centres of its lines (12.7 mm outside). "Yel" and "$1," fell in the strip, as the warning said.
- **The driver's offset is applied:** the drawing starts 4 mm before the first dot, as the driver reports.
- **The driver's corner is not the paper's:** the head's first dot is about 2.4 mm from the paper's left edge, not 4 mm. So the whole label landed about 1.6 mm to the left (its right line 54.1 mm from the paper's edge instead of 55.8). That is where this roll sits under the head. Software can't see it.
- **Top:** about 10.9 mm of blank paper before the label, the distance from this receipt printer's head to its cutter. **Bottom:** cut about 1.5 mm after the label. A tag printer that feeds by the gap between labels works differently.

**Microsoft Print to PDF** (600 dpi), the same design, read from the PDF's own drawing commands: the label's corner exactly at the page's corner, 300 dots high (0.5 in exactly), 1316 dots wide. That is a 55.7 mm wide design; 2.2 in would be 1320 dots. The frame is 5 dots (0.21 mm). So the drawing is exact where the printer can reach its paper's corner.

For step 3: a printer's real corner can differ from what its driver reports. A per-printer **position adjustment** (left and top, in mm) is probably needed. Confirm on the borrowed tag printers before building it.

### 2d built (2026-12-09, tested by the user the same day)

- **A formatting bar above the label**, as in Word and the label programs: **Font**, **Size** (points), **B** (bold) and **Left / Center / Right**. It shows the selected element and changes it; with nothing selected it is greyed out.
  - Picking a font or a size from its list applies at once. A typed one applies on Enter or on leaving the box, like the other boxes, and before any save.
  - The font list has this PC's scalable fonts (TrueType and OpenType), except the few whose line is too tall for a tag (see the decisions).
  - **Typing in the Font box completes the name** (the user's request after the first try): what is typed, counted from the start of the name, then the rest of the first font that begins with it, selected, so each key narrows it down. Entering the Font or Size box selects its value, so typing replaces it. The Font box is 25 % wider.
- **Fixed text:** the first entry of the field list. Double-click it or drag it onto the label: a "Text" element appears, and the new **Text** box in the Selected group is ready to type over. Its text is the same on every tag.
- **Text too long for its box gets smaller until it fits**, down to 4 points. Past that it is cut and ends with "…".
- The Label group is more compact (Name beside its box), so the Selected group's new Text row still fits.
- Code:
  - `TLabelDesignEditor`: `AddText`, `SetSelectedText`, `SetSelectedFont`, `SetSelectedAlign`, and `TidyFontSize`.
  - `uLabelRender`: `FitTextHeight` (the shrink rule, pure), `FontLineTooTall` (pure), `FitElementFont`, `LabelFontNames`, and `LabelShrinkMinFontSize`.
  - `uLabelUnits`: `FormatFontSize`, `TryParseFontSize`.
- `RunLabelTests.ps1`: 1611 checks pass.

Decisions made while building:

- **Text that doesn't fit shrinks; it is never cut silently.** "$12,500" cut to "$12,50" would mislead a customer, so a value is shown whole, smaller if need be. Below 4 points a 203 dpi printer can't print readable text, so the shrinking stops there and the text is cut with "…", which shows that something is missing.
- **Only the width counts.** The width changes with the item (a longer description, a bigger price). The height is the same for every item, so the screen already shows it as it prints.
- **Each surface fits its own text** (the screen at its zoom, the printer at its dots), so what is drawn always fits. The size may differ by a hair between screen and paper; never the result.
- **A bigger font or a longer text grows the box**, keeping the text where it is (its left edge, centre or right edge as aligned, and its middle up and down), and on the label. A smaller one leaves the box as it is: the store may have made it wide on purpose for longer values. Double-click still fits it tight.
- **Font sizes go in half points** (7.3 becomes 7.5), from 2 to 200. At 203 dpi a finer step changes nothing.
- **Alignment moves the text inside its box**; the box stays.
- **Bold and alignment are buttons that take no focus.** A value typed in a box and not yet applied is applied first, then the button.
- **The VCL's own AutoComplete is off** in the Font and Size boxes. It added the key to the end of the whole text wherever the caret was (typing "a" into "Tahoma" gave "aTahoma"), and it applied each completion as if picked from the list (typing "12" applied 10 first). Our completion applies nothing until Enter, leaving the box, or a pick from the list.
- The window's narrowest width went from 1100 to 1120 pixels, so the wider bar still fits.
- **A font this PC hasn't got** (the design was made on another PC) is kept and shown by name until another is picked; Windows draws a look-alike. Warning about it at print time is left for step 3.
- **Fonts whose line is more than twice the size of their letters are not in the list** (found in the first test: Sans Serif Collection drew its letters high and cut, and double-click made a box as tall as the label). Windows centres a font's whole line in the box, and the box is sized to that line. On the development PC (302 fonts) most lines are 1.1 to 1.4 times the letters and the tallest kept is 1.86; only three go over 2: Javanese Text (2.27), Sans Serif Collection (3.41) and Cambria Math (5.58), fonts for many scripts or for maths that reserve room for marks far above and below. None is a tag font, so leaving them out is simpler than drawing them differently. A design that already has one keeps it until another font is picked.
- **New fixed text starts as "Text"**, left-aligned, in Arial 8, like a new field.

### 2d tests

1. Select a field → the bar above the label shows Arial, 8, **B** up, **Left** down. Click on an empty part of the label → the bar is greyed out.
2. Pick another font from the Font list (**Arial Narrow** if the list has it: it comes with Office) → the text changes; the box stays if the text still fits, and grows if it doesn't.
3. Pick **12** from the Size list → the text gets bigger and the box grows to fit, the text staying where it was (a left-aligned one grows to the right).
4. Click in the Size box → its value is selected. Type 7.3 + Enter → it shows 7.5. Type `12` → nothing changes until Enter (no 10 on the way). Type 1 → "A font size can be from 2 to 200 points." Type `abc` → "Type the font size as a number of points ...". Each time the box goes back.
5. Click in the Font box → its name is selected. Type `t` → the first font starting with T, the rest selected; go on to `tah` → **Tahoma**, with "oma" selected; the label hasn't changed yet. Enter → applied. Click in the middle of the name and type → it still completes from the start of the name. Type `zzz` + Enter → "There is no font "zzz" on this PC. Pick one from the list." Type `sans s` → no **Sans Serif Collection** (and no **Cambria Math** under `cam`): left out on purpose. The element that has it keeps it until another font is picked; pick one → double-click fits the box to the text again.
6. **B** → bold, and again → not bold. **Center** and **Right** → the text moves inside its box; the box doesn't move.
7. Type a new size and, without pressing Enter, click **B** → both are applied.
8. Double-click **Fixed text** at the top of the field list → "Text" in the middle of the label, and the Text box (Selected group) with "Text" selected. Type `Thank you` + Enter → the label shows it; its box grew to fit. Drag **Fixed text** onto the label → another one where it was dropped.
9. Empty the Text box + Enter → "Type the text. To have none, remove it from the label."; the text comes back. Select a field → the Text box is greyed out.
10. **Shrinking:** select the "Thank you" text and drag its right handle to the left → the text gets smaller as the box narrows. Keep going → it stops shrinking and ends with "…".
11. Show an item with a long description in a narrow description box → smaller text, or "…" if far too long.
12. Save, close, reopen → fonts, sizes, bold, alignment and texts are kept. **Test Print** to PDF → the print matches the screen.

### 2e built (2026-12-09, tested by the user the same day)

- **Item barcode** is the second entry of the field list, after Fixed text (named so at the user's request: "Barcode" alone didn't say what it holds). Double-click it or drag it onto the label: the item's barcode, about 22 x 5 mm (bars of about 0.25 mm). It holds the item number exactly as the sale screens scan it (`INV_ITEM_BARCODE`).
- **Code 128, written by us** (`uLabelBarcode`): digits two to a symbol (set C), any other character one to a symbol (set B), switching as the standard recommends (ISO/IEC 15417, annex E). "062086" is 68 modules.
- **The bars are whole printer dots**: as many dots per module as fit in the box, never stretched. The quiet zones (10 modules on each side) are inside the box; the bars are centred and as tall as the box.
- **The screen shows the bars as this PC's item tag printer will print them.** Its dots per inch are read when the designer opens. A PC with no tag printer shows them for a 203 dpi printer, the coarsest common one.
- A barcode has no font or alignment: the format bar is greyed out when one is selected. Double-click leaves its box as it is.
- **A barcode that can't be drawn leaves the tag blank there**, and the designer says why in red: "Barcode doesn't fit: make the box wider", or "Can't make a barcode of ..." (a character Code 128 can't hold, such as an accent). With no item number it shows "Item barcode" in grey, like an empty field.
- Code:
  - `uLabelBarcode`: `Code128Symbols`, `Code128Modules`.
  - `uLabelRender`: `BarcodeModuleDots` and `BarcodeWidthMM` (pure), `ElementCaption`, `TLabelScale.BarDpi`; `ldoEmptyFieldNames` is now `ldoHints`.
  - `TLabelDesign.AddBarcode`, `TLabelDesignEditor.AddBarcode`; the editor's font, alignment, text and fit operations leave a barcode alone.
- `RunLabelTests.ps1`: 1726 checks pass.

Decisions made while building:

- **Code 128 only, for now.** QR and DataMatrix wait for the stores' answer about their scanners, and are worth building only if Code 128 doesn't fit their tags.
- **No number printed under the bars.** The store places an Item number field where it wants one, in its own font and size.
- **The quiet zones are inside the box**, so whatever is placed beside the box, the scanner still finds the barcode.
- **The widest whole-dot bars that fit.** On the sample tag's wing (12.4 mm), "062086" gets bars of one dot: 0.125 mm at 203 dpi, 0.085 mm at 300 dpi. That is thin, and many scanners struggle with it (see Barcode above). A barcode along the whole tag, or turned on the wing (2f), gets wider bars.
- **The design format stays 1.** An older PawnPro refuses a design with a barcode, saying to update PawnPro (it doesn't know the kind); designs without one still open there.
- **Checked:**
  - The Code 128 table matches reportlab's, symbol by symbol.
  - 2,010 values encoded here decode back exactly, check symbol included, with reportlab's table.
  - Bars drawn at 203, 300 and 600 dpi are exactly 2, 3 and 6 dots per module.
  - Not yet checked: a real scanner (2e tests, step 7).

### 2e tests

1. Double-click **Item barcode** in the field list → a barcode in the middle of the label, about 22 x 5 mm (0.87 x 0.2 in), selected. The format bar is greyed out.
2. Drag its right handle to the left → the bars get thinner in steps (fewer dots each) and stay centred. Keep going → "Barcode doesn't fit: make the box wider" in red. Widen it again → the bars come back.
3. Zoom from 100 % to 800 % → the same bars, only bigger.
4. Type a real item's number + Enter → its barcode. An item number with letters (from the old system) gets a barcode too.
5. Double-click the barcode → its box doesn't change. Arrow keys, typed Left/Top/Width/Height and Remove work as for any element.
6. Save, close, reopen → the barcode is kept.
7. **Test Print** to the Epson, with a real item shown → in **Sell Items**, scan the printed barcode → that item is found. Try a wide barcode, then a narrow one with one-dot bars, to see what the scanner can read.

### 2f, part 1: rotation built (2026-12-09, tested by the user the same day)

- **Turn**, a new row in the Selected group: 0° (upright), 90° (reads down), 180° (upside down), 270° (reads up). It works for fields, fixed text and the item barcode.
- **Remove** moved up, beside the element's name, so the Turn row fits without making the window taller.
- **The box stays the box on the label**, as the store sees it; the text or bars are drawn turned inside it. A quarter turn (to or from 90° or 270°) turns the box with it, around its middle: width and height swap. A box longer than the label is high gets shorter, and it stays on the label. 0° to 180°, or 90° to 270°, keeps the box.
- **Everything works turned**:
  - Text that doesn't fit shrinks, then ends in "...", along its own length.
  - Fitting (double-click) and growing (a bigger font, a longer text) keep the side the text starts from as before. The start is the box's top at 90°, its right side at 180° and its bottom at 270°.
  - A barcode keeps whole printer dots: the tests read the exact bars at 90°, 180° and 270°.
- How it's drawn: a turned element is drawn upright and turned into its box by a quarter-turn transform in Windows' drawing (advanced graphics mode), set for that element only. Upright elements are drawn exactly as before.
- Code:
  - `TLabelRotation`, `TLabelElement.Rotation`, `AlongMM` / `AcrossMM`, saved as `"rotation"` in degrees.
  - `uLabelRender`: `ElementContentRect`, `ElementTransform` (pure), `DrawElement`.
  - `TLabelDesignEditor.SetSelectedRotation`.
- `RunLabelTests.ps1`: 1791 checks pass.

Decisions made while building:

- **Quarter turns only.** A design with any other angle is refused when opened, not drawn somewhere else.
- **The design format stays 1.** A key added later must have a default (an element without `"rotation"` is upright), and no PawnPro without rotation was ever released to a store.
- **Turned, "left-aligned" means "from the start of the text"**: at the top of the box at 90°, at its right side at 180°, at its bottom at 270°.

### 2f rotation tests

1. Select the price on the sample design → **Turn** shows "0° (upright)". Pick **90° (reads down)** → the price reads downwards, and its box is now tall and narrow around the same middle.
2. Pick **180° (upside down)** → upside down; the box doesn't change shape. **270°** → reads upwards. **0°** → back as it was.
3. Turn a long text (the Description) to 90° → its box is no taller than the label, and the text shrinks to fit or ends with "...".
4. With a turned text: make the font bigger → the box grows along the text from where it starts. Double-click → the box fits the text again.
5. Add an **Item barcode**, turn it 90° and make its box tall (along the wing) → the bars run across the tag, wider than when it was flat on a 12 mm wing.
6. Move, resize and type Left/Top/Width/Height on a turned element → as for any other.
7. Save, close, reopen → the turns are kept.
8. **Test Print** to the Epson (or PDF) → the turned text and barcode print as on screen. Scan the turned barcode in **Sell Items**.

### 2f, part 2: no-print zones built (2026-12-10, tested by the user the same day)

- **No-print zone**, a new entry in the field list, after Item barcode. Drag it onto the label or double-click it: a strip 10 mm wide, as tall as the label, centred where it lands. It moves, resizes, takes a typed box and is removed like any field.
- **Nothing prints inside a zone**, on screen or on paper. Any part of a field, fixed text or barcode that reaches into it is cut off at its edge, and so is the test print's edge frame. This is the user's choice (2026-12-10): cut it out, rather than warn or push the element out of the zone.
- **The designer shows a zone shaded and hatched**; the zone itself never prints. The dotted frames are not cut, so the store still sees where a box runs under a zone.
- **A zone has no font, alignment or turn**: those controls are off while it is selected, and double-click does nothing to it.
- **Clicking where a field and a zone overlap picks the field**, wherever each is in the list.
- Code:
  - `lekZone`, saved as `"kind":"zone"` with its box only.
  - `TLabelDesign.AddZone` and `TLabelElement.HasFont` (true for fields and fixed text).
  - `uLabelRender.DrawLabel` cuts the zones out of everything that prints (`ExcludeClipRect`), then draws the designer's frames. The `ldoZones` option shades the zones.
  - `TLabelDesignEditor.AddZone`.
  - Font, size, bold and alignment are now saved only for fields and fixed text, and the turn for everything except zones. A barcode used to save an unused font; designs read the same either way.
- `RunLabelTests.ps1`: 1843 checks pass.

Decisions made while building:

- **A zone is an element**, not a separate list on the design. It moves, resizes and is removed by the same code and the same screen as everything else.
- **The design format stays 1.** No store has the designer yet. A PawnPro from before zones refuses a design that has one ("Update PawnPro on this PC") rather than printing on the tail.

### 2f zone tests

1. Open the sample design and double-click **No-print zone**. A hatched grey strip appears in the middle, as tall as the label. The Selected box says "No-print zone"; Font, Size, Bold, the alignment buttons and Turn are greyed out.
2. Drag the zone over the price. The part of the price under it disappears, but its dotted box still shows across the zone.
3. Drag the zone across a barcode. The bars under it disappear (a cut barcode won't scan: move one or the other).
4. Click where the price and the zone overlap: the price is selected. Click the zone where nothing else is: the zone is selected.
5. Resize the zone with its handles, type its Left/Top/Width/Height, nudge it with the arrow keys, then press Delete. Each works as for any field.
6. Double-click the zone: nothing changes.
7. Save, close and reopen: the zone is where it was.
8. **Test Print**: nothing prints inside the zone (the frame stops at it too), and the zone itself doesn't print.

### 2g built (2026-12-10, tested by the user the same day)

- **Copy**, beside New, copies the open design as it is saved, named "<name> copy" ("<name> copy 2" when that is taken). The copy opens with its name selected, ready to type over. Changes not saved yet are offered for saving first, as when opening another design; left unsaved, they are not in the copy.
- **Set as Default** makes the open design the store's default: the one tags will print with unless the clerk picks another (step 4). The list shows it as "<name> (default)", and the button is off while the default is open. Unsaved changes are not touched.
- **The default design opens first** when the designer opens, and after a delete.
- **Deleting the default design clears the default**, in the same transaction as the delete. The confirmation says it is the default.
- **Zoom moved to the bottom bar**, beside Close, to make room for the two new buttons at the screen's smallest size.
- Code:
  - `TLabelDesignStore.CopyDesign` copies the saved layout in SQL (`INSERT ... SELECT`), with the same name checks as Save.
  - `DefaultDesignNo` / `SetDefaultDesignNo` read and write APP_STATE `LABEL_DEFAULT_DESIGN` through `SPS_APP_STATE` / `SPU_APP_STATE`, on the store's own connection. A default that no longer exists reads as none.
  - `CopyDesignName` (in `uLabelEditor`, pure) cuts a long name so the copy's name still fits 60 characters.
- `RunLabelTests.ps1`: 1850 checks pass. Copy, the default and delete need the database: tested by hand.

Decisions made while building:

- **Copy works from the saved design**, so what is copied is always something that was saved, never half-typed changes.
- **No design becomes the default on its own.** What tags print with when no default is set is decided in step 4 (probably the only design, or the clerk picks one).

### 2g tests

1. Open the designer: the default design opens, if one is set. Otherwise the first design opens, as before.
2. Select the sample design and click **Set as Default**. The list shows it as "Sample tag 2.2 x 0.5 in (default)", and Set as Default turns off.
3. Click **Copy**. "Sample tag 2.2 x 0.5 in copy" appears and opens with its name selected. Type "Ring tag" and press Tab, then Save. The list has both designs, and only the sample says "(default)".
4. Copy the sample again: "Sample tag 2.2 x 0.5 in copy" (the first copy was renamed). Copy it once more without renaming: "... copy 2".
5. Change something on a design without saving, then click **Copy** and answer **No**. The copy doesn't have the change, and the original is as it was saved.
6. Open "Ring tag" and click **Set as Default**. The "(default)" mark moves to it.
7. Close the designer and open it again: "Ring tag" opens first.
8. Delete "Ring tag". The confirmation says it is the default design. Afterwards no design says "(default)", and Set as Default is on for every design.
9. Make the window as small as it goes: every button in the top bar shows. Zoom is at the bottom, beside Close, and still works.

### 2h: undo (skipped for now)

The user decided on 2026-12-10 to leave undo for a later phase: labels are small, and stores may never use it. Closing or switching designs and answering No to "Save the changes?" already throws away everything since the last save. The proposal, kept for when a store asks:

- **Undo and Redo buttons**, plus Ctrl+Z and Ctrl+Y.
- **What is undone:** adding and removing elements; moving and resizing (mouse, arrow keys, typed box, double-click fit); font, size, bold, alignment, turn and fixed text; the label's size and name.
- **What is not undone:** Save, New, Copy, Delete and Set as Default. They change the database, not the design on screen.
- **A mouse drag is one step.** Each arrow-key press is one step.
- **A new change after an undo clears Redo.**
- **The history belongs to the open design**: about 100 steps, kept across a save, started fresh when another design opens. Undoing back to the saved design clears the "not saved" mark.
- **In a text box, Ctrl+Z undoes that box's typing**; elsewhere it undoes the design.
- **Built in `TLabelDesignEditor`**, which already makes every change: a snapshot of the design and the selection before each change. Nothing built so far needs to change for it.

## Step 3: printing

- `uLabelPrint` through `uPrinting` (`pdPriceTag`, the PC's item tag printer); `PriceTagDesigned` becomes True. (Started in the early print test: one label, Test Print, the warnings and the unprintable margin are done.)
- One label per page.
- Decide: set the paper size from the design (`DEVMODE` custom size), or ask the store to set the label stock in the driver, after trying the borrowed printers' drivers.
- Decide: a per-printer position adjustment (left and top, in mm), set with the framed test label. The Epson printed 1.6 mm left of where its driver said (early print test results). Build it if the tag printers are off too.
- Warn before printing when a design uses a font this PC hasn't got (designs are shared by all the store's PCs; 2d keeps such a font by name). **Done in part 1.**
- Test on every borrowed printer; record model, driver, dpi, label stock and result in a table here.

Split on 2026-12-10, at the user's choice: no store's tag printer is at hand yet. **Part 1** builds what needs none. The paper size and the position adjustment are decided with the borrowed printers, after step 4 if they come later.

### Step 3, part 1 built (2026-12-10, tested by the user the same day)

- **A missing font is warned about before printing.** Test Print's confirmation now also says when the design uses a font this PC hasn't got: "This PC hasn't got the font "X", so that text will print in another font, which may not fit its box. Install the font on this PC, or pick another one in the designer." Several missing fonts are named in one sentence. Windows would otherwise print in a font of its own choosing without a word.
- **Several tags print in one job, one label per page** (`PrintLabels`). Test Print uses it for its one label; step 4's Items screen and Receive Stock will print many.
- Code:
  - `TLabelDesign.FontNames`: the fonts the fields and fixed text use, each once.
  - `uLabelPage.MissingFontWarnings`: the sentence; pure, with the font check passed in (`TFontInstalledFunc`).
  - `uLabelRender.LabelFontInstalled`: asks Windows, without case.
  - `uLabelPrint.PrintLabels`; `PrintLabel` is now one label through it.
- `RunLabelTests.ps1`: 1862 checks pass.

### Step 3, part 1 tests

1. **Test Print** on any design with Arial fonts: the confirmation is as before, with no font warning.
2. Make a font go missing. In the designer, **Copy** the sample design, then in your database tool run:
   `UPDATE LABEL_DESIGNS SET LAYOUT = REPLACE(LAYOUT, '"font":"Arial"', '"font":"Missing Test Font"') WHERE DESIGN_NAME = 'Sample tag 2.2 x 0.5 in copy';`
   (Any design name works; this one is the copy's.)
3. Reopen the designer and open that copy. Selecting a field shows "Missing Test Font" in the Font box; the label on screen is drawn in Windows' stand-in.
4. **Test Print**: under "Watch out", the confirmation says "This PC hasn't got the font "Missing Test Font" ...". **No** prints nothing.
5. Pick Arial for every field again (or delete the copy): the warning is gone.
6. **Test Print** to Print to PDF and to the Epson: one label, as before.

## Step 4: label queue

- Print log table (schema step at that time), one row per tag printed: item, date, PC, design, **price on the tag**.
- An item **needs a tag** when it is For Sale, not sold, and has no tag yet or its price changed since the last tag. Catching tags with an old price is the main point.
- Items enter the queue on their own: Receive Stock, defaulted pawns, classified purchases.
- **Items screen:** "Needs tag" filter, select several, Print, Reprint. Replaces the hidden **Print Labels / Print One Label** buttons (leftovers of the old app's barcode label screen).
- **Receive Stock:** after Save, offer "Print tags for these N items".
- Windows can't confirm a tag came out: after each batch ask once "Did the tags print OK?", then write the log.
- The printer comes from Printer Settings (per PC); the clerk never picks one. The design is the store's default, changeable at print time.
- Decide then: what happens to log rows when an item is deleted (the delete log already keeps the item).

### Step 4 design (agreed with the user 2026-12-10)

The user's answers:

- **At go-live, the items already For Sale count as tagged** at their current price, because they carry tags from the store's old label software. **There is also a way to mark an item as tagged by hand.**
- **Items screen: two buttons.** "Print Tag" prints the highlighted item; "Print Tags" prints every For Sale item in the list. They are the two hidden print buttons the screen already has.
- **Receive Stock: a Print Tags button** for the receipt's items still For Sale. Items are saved one at a time there, so there is no single Save moment to hang an offer on.

The rest of the design:

- **The tag log, `PRICE_TAG_LOG` (schema v20).** One row per tag, holding:
  - the item;
  - when;
  - how: P = printed, M = marked as tagged by hand, S = already tagged when this began, U = needs a new tag (added later the same day: lost, damaged, or marked by mistake);
  - the price on the tag;
  - for P, the design's name;
  - the PC (as the delete logs record it).

  **No foreign key to the items, so a deleted item's rows stay.** Adding one at startup would need the items table free while other PCs may be connected (as for `SALE_LINES`). Rows left behind harm nothing: they only serve "needs a tag", which starts from the item, and the delete log keeps the item.
- **Go-live seeding.** The migration writes an S row, at its current price, for every item For Sale when it runs, but only if the log is empty.
- **An item needs a tag** when it is For Sale (`INV_ITEM_STATUS = 'S'`) and it has no tag row, or its latest row is a U, or its latest row's price is not its price now. This catches:
  - defaulted pawns (they become new items);
  - received stock;
  - price changes, whichever screen made them.
- **Items screen:**
  - A **Needs tag** box in Item Status lists only the For Sale items that need a tag. While it is ticked, the other status boxes are off.
  - **Print Tag** prints the highlighted item and **Print Tags** the items in the list that need a tag. Items not For Sale, and (since the user's test, 2026-12-10) items whose tag already shows their price, are left out, and the confirmation says so. More filters and options for these buttons wait until the stores have used them.
  - **Mark as Tagged** marks the highlighted item tagged at its current price, after a confirmation.
- **The print confirmation** is one dialog for every place that prints tags. It shows:
  - how many tags;
  - the design, the store's default picked first (or the first design when no default is set), which the clerk may change;
  - the PC's item tag printer;
  - the warnings: paper, out-of-reach parts, missing fonts, and items with no price.

  **Print** prints them all in one job. Then it asks once: "Did the N tags print OK?" Yes writes a P row for each. No writes nothing, so the items still need tags.
- **`PriceTagDesigned` becomes True**, so Printer Settings stops saying tag printing isn't built.

Slices:

- **4a**: the log (v20) and the queue unit (`uLabelQueue`), the print confirmation, and the Items screen (Needs tag, Print Tag, Print Tags, Mark as Tagged).
- **4b**: Receive Stock's Print Tags.

### 4a built (2026-12-10, tested by the user the same day)

- **The tag log, schema v20.** `Step20_PriceTagLog` creates `PRICE_TAG_LOG` and its index (item, then tag number) when missing. If the log is empty, it then writes an S row, at its current price, for every For Sale item. Also in `Schema/Migrations/PawnPro_FB5_PriceTagLog.sql`, the schema file and the full deploy.
- **`uLabelQueue`**, where the queue's SQL lives:
  - `NeedsTagCondition(alias)`: the WHERE condition for "needs a tag". No price and a price of 0 count as the same.
  - `LogPrintedTags`: P rows for one print, in one transaction, with the price each tag printed with.
  - `MarkItemTagged`: an M row at the item's price in the database.
  - The PC is recorded as the delete logs do: the client's host name, else its address, else the user.
- **The print confirmation** (`LabelPrintTags`, `PrintPriceTags`), for every place that prints tags:
  - First it checks this PC's item tag printer, as every print does, and that the store has a design.
  - It loads the items fresh. One sold or deleted since the list was made is left out, and the count says so.
  - It shows: "Print N price tags.", how many items are left out, the design (the default first, marked "(default)"), the printer, and under "Watch out" the paper, out-of-reach parts, missing fonts and items with no price ("Nothing." when all is well). Picking another design checks it again.
  - **Print** prints them in one job, one label per page. Then: "Did the N price tags print OK?" Yes writes the P rows, with the design's name; No writes nothing. Cancelling Print to PDF's Save As asks nothing.
- **Items screen:**
  - **Needs tag** in Item Status. When ticked, Search lists the items that need a tag and the other status boxes are greyed out. The tick is remembered on this PC.
  - **Print Tag** (the highlighted item, whatever its tag) and **Print Tags** (the items in the list that need a tag: no tag yet, or a red one): the old hidden Print One Label / Print Labels buttons. Print Tags first printed every For Sale item listed; the user's test showed that with For Sale ticked that is the whole stock (1339 tags), when a clerk expects only the red ones.
  - **Mark as Tagged** (the highlighted item, after a confirmation with its barcode and price).
  - After printing or marking, a Needs tag list searches again, so the tagged items leave it.
  - Needs tag and Mark as Tagged show only when the store has a design. The print buttons also need this PC's item tag printer, set in Printer Settings.
- **`PriceTagDesigned = True`**: Printer Settings no longer says tag printing isn't built.
- **The Items list shows pictures and tags** (asked for by the user after testing 4a, 2026-12-10), in two narrow columns after Barcode:
  - **Pic**: a camera when the item has pictures.
  - **Tag**, for For Sale items: the tag icon when the latest tag shows the item's price now, a red tag icon when it shows an old price (the item is carrying a wrong price), nothing when it has no tag yet. Shown only when the store has a design.
  - The list's hint for the highlighted row adds "2 pictures" and "Price tag: ...".
  - The list refreshes, keeping the highlighted item, after printing or marking tags and after taking a picture.
  - Code: `uLabelQueue.TagStateColumn` (the same latest-tag rule as `NeedsTagCondition`, sharing its SQL); the DFM holds a 0 in its place, replaced when the screen opens. Two icons were added at the end of `DM.svgMain`, in the tags' blue style: `TagOldPrice` (the tag icon in red) and `CameraColor` (the old camera was solid black). The two columns show no text, so the grid paints the cell, selection included, and only the icon is drawn on it: `uGridIcons` (`HideFieldDisplayText`, `DrawGridCellIcon`), also used by Search Customer's two Pics columns, which showed an "X".
- **Needs New Tag, on a right-click menu on the Items list** (the user's choice, 2026-12-10): for a tag lost, damaged, or marked by mistake. It writes a U row (nothing is deleted, so the log keeps the story); the item then needs a tag until one is printed or it is marked again, and shows the red tag (after the user's test: blank looked like nothing happened). Red now means "the tag on the item must be replaced": an old price, or lost, damaged or marked by mistake; the hint says which. The same menu has Print Tag and Mark as Tagged, each on only when it applies. Right-clicking moves the highlight to that row first. A menu, not a button: it is rare, and the bottom bar already has four buttons. No schema change: TAGGED_HOW has no constraint, and only the comments mention U.
- `uLabelItemData.LoadLabelTagItems` loads many items in a few queries (500 per query), in the order given.
- `uLabelPage.NoPriceWarnings`: the no-price sentence.
- `RunLabelTests.ps1`: 1881 checks pass. The log, the Needs tag list and the screens need the database: tested by hand.

### 4a tests

On the Perez Cash test database (the `PAWNDATA` alias):

1. **Start PawnPro.** It updates the database to version 20 on its own.
   - In your database tool: `SELECT TAGGED_HOW, COUNT(*) FROM PRICE_TAG_LOG GROUP BY 1` gives one S row per For Sale item.
   - `SELECT COUNT(*) FROM INVENTORY_ITEMS WHERE INV_ITEM_STATUS = 'S'` gives the same number.
2. **Items screen.**
   - Item Status has **Needs tag**. The bottom has **Print Tag**, **Print Tags** and **Mark as Tagged** (the print buttons only if this PC has an item tag printer in Printer Settings).
   - Tick Needs tag: For Sale, Pawn, Layaway and Sold grey out. Search: the list is empty, since everything was tagged at go-live.
3. **A price change puts an item in the queue.** Change the price of a For Sale item and save. Needs tag, Search: that item is listed.
4. **Print Tag**, with that item highlighted.
   - The confirmation says "Print 1 price tag.", the design (the default, marked "(default)"), the printer, and "Nothing." under Watch out.
   - Pick another design in the list: Watch out is checked again for it.
   - **Print**. When the tag is out: "Did the price tag print OK?" **No**: the item is still listed under Needs tag.
   - Print again and answer **Yes**: the list searches again and the item is gone.
   - `SELECT * FROM PRICE_TAG_LOG ORDER BY TAG_NO DESC` shows a P row with its price, the design's name and this PC.
5. **Print Tags.**
   - Untick Needs tag, tick For Sale and Pawn, Search.
   - **Print Tags**: the confirmation counts only the For Sale items that need a tag, and says "Left out: N already have a tag with their price, N aren't For Sale."
   - With For Sale ticked and every item tagged, Print Tags says every item already has a tag, and to use Print Tag for one.
   - **Cancel** prints nothing and writes nothing.
6. **No price.** Set an item's price to 0, then print its tag: Watch out says "1 item has no price: its tag will show none."
7. **Mark as Tagged.**
   - Change another item's price. Under Needs tag, highlight it and click **Mark as Tagged**: the confirmation shows its barcode and new price.
   - **Yes**: it leaves the list. The log has an M row.
8. **Not For Sale.** Highlight a pawned item and click Print Tag or Mark as Tagged: "Price tags are for For Sale items. Highlight one in the list."
9. **A store without designs.** In the designer, delete every design (or use a database without any). Needs tag and the three buttons are gone from the Items screen.
10. **A PC without a tag printer.** Clear the Item tag printer in Printer Settings: Print Tag and Print Tags are gone, while Needs tag and Mark as Tagged stay.
11. **Pic and Tag columns.**
    - Items with pictures show a camera under Pic. Take a picture of an item that has none (Item Pictures): when the window closes, the camera appears.
    - For Sale items tagged at go-live show the tag icon under Tag. Pawned, layaway and sold items show nothing there.
    - Change a For Sale item's price: its Tag turns into the red tag. Print its tag (or Mark as Tagged): back to the normal tag, and the item stays highlighted.
    - Hover over the list: the hint ends with the pictures and "Price tag: ..." of the highlighted item.
    - With no design in the store, the Tag column is gone.
12. **Needs New Tag (right-click).**
    - Right-click an item that isn't highlighted: the highlight moves to it, and the menu shows Print Tag, Mark as Tagged and Needs New Tag.
    - On an item tagged at its price: Mark as Tagged is greyed out, Needs New Tag is on. Click it: the confirmation names the item. **Yes**: its Tag cell shows the red tag, the hint says "needs a new one", and with Needs tag ticked it is listed. The log has a U row with this PC.
    - On that item now: Needs New Tag is greyed out, Mark as Tagged is on. Print its tag or mark it: the tag icon is back.
    - On a red-tag item (old price), Needs New Tag is greyed out: it already needs one.
    - On a pawned item, the three are greyed out. On a PC with no tag printer, Print Tag isn't in the menu. With no design in the store, right-click shows no menu.

### 4b built (2026-12-10, tested by the user the same day)

- **Receive Stock has Print Tags**, after Item Pictures, under the receipt's items. It prints the tags of the receipt's items that need one (For Sale, with no tag yet or a red tag), in the grid's order, through the same confirmation as the Items screen. Those already tagged at their price and those no longer For Sale (sold, on layaway) are left out, and the confirmation counts them. Deleted items are skipped.
  - When none needs a tag, it says so: every For Sale item already has a tag with its price (use Print Tag on the Items screen to print one again), or the receipt has no For Sale items.
  - Shown when the store has a design and this PC has an item tag printer, as on the Items screen. Greyed out on a voided receipt and on one with no items left.
  - After Yes, an open Items screen searches again, so its Tag column shows the new tags.
- **`uLabelQueue.ItemsNeedingTags`**: of the items given, those that need a tag, by the same rule as the Items screen's Tag column (`TagStateColumn`), with the others counted (not For Sale, already tagged). Any screen holding item numbers can use it.
- **`uLabelQueue.ItemNoLists`**: item numbers as `IN (...)` lists, each number once, 500 to a list. `LoadLabelTagItems` used to build its own; now both use this one.
- **`LabelPrintTags.PriceTagsInUse`**: the store has a design. The Items screen and Receive Stock both ask it before showing tag controls.
- **A Tag column on the receipt's items** (asked for by the user after testing 4b, 2026-12-10), after Barcode, the same as the Items screen's: the tag icon, the red tag, or nothing. Shown when the store has a design. It refreshes after Print Tags and after editing an item. Code shared with the Items screen in `uGridIcons`: `DrawTagStateIcon` (tag state to icon) and `GridColumnByField`.
- **Print Tag on Receive Stock too** (asked for by the user, 2026-12-10), after Print Tags: the highlighted item's tag, whatever its Tag column shows, as on the Items screen (a tag lost or damaged is printed again without leaving the receipt). Greyed out unless the highlighted item is For Sale, as Edit and Remove follow the highlight here; the check reads the status letter (`ITEM_STATUS` in the lines' SQL), not the status words.
- **A single-tag icon for Print Tag** (asked for by the user, 2026-12-10): `TagSingle`, the back tag of the two-tag icon alone, centred, at the end of `DM.svgMain` and the three image lists (index 68). Print Tag on both screens uses it; Print Tags keeps the two tags, so one tag or many shows at a glance.
- `RunLabelTests.ps1`: 1894 checks pass (the IN lists are new). Print Tags itself needs the database: tested by hand.

### 4b tests

On the Perez Cash test database, with a design and the item tag printer set on this PC:

1. **The button.** Receive Stock: **Print Tags** is at the bottom of the receipt's items, after Item Pictures. On a voided receipt it is greyed out.
2. **A new receipt.**
   - Make a receipt and add two items, one of them with Copies = 1 (3 items in all).
   - **Print Tags**: "Print 3 price tags.", nothing left out. Print and answer **Yes**.
   - With the Items screen open, its list refreshes; the three show the tag icon.
3. **Nothing left to print.** Print Tags again: "Every For Sale item of this receipt already has a tag with its price."
4. **A price change.** Edit one of the items and change its price. Print Tags: "Print 1 price tag.", "Left out: 2 already have a tag with their price." Cancel.
5. **Not For Sale.** Sell one of the items (Sell Items). Print Tags: the sold item is counted as not For Sale.
6. **Needs New Tag.** On the Items screen, right-click another item of the receipt, Needs New Tag. Back in Receive Stock, Print Tags includes it.
7. **No answer Yes.** Print, then answer **No**: Print Tags still offers the same items.
8. **Without tags.** On a PC with no item tag printer (Printer Settings), or with no design in the store, Receive Stock shows no Print Tags; reopen the screen after the change.
9. **The Tag column.** Receipt 5's three items show the tag icon. Change an item's price: its tag turns red. Print Tags, Yes: back to the tag icon, and the highlighted item stays highlighted. With no design in the store, the column is gone.
10. **Print Tag.** Highlight an item that already has its tag: Print Tag prints it anyway (Print Tags would leave it out). Highlight a sold item: Print Tag is greyed out. The Items screen's Print Tag shows the single tag too.

## Already in place

- `uPrinting`: `pdPriceTag`, the `TagPrinter` setting per PC, `PriceTagDesigned` (True since step 4a).
- Printer Settings (`SetupBarcodePrinter`): the "Item tag" printer box.
- Items screen (`Inventory.dfm`): `btnPrintLabel` / `btnPrintOneLabel`, hidden since the 3.37.7.1 review (item 15); now Print Tags / Print Tag (step 4a).

## To collect from the stores

From two or three stores:

- a real tag, or photos of both sides, and its size and shape (barbell, rat-tail, flat; roll or sheet)
- the printer model
- a screenshot of their tag design in their current software
- the scanner model (does it read QR / DataMatrix?)

## Open questions

- **"Double-sided" tags:** fold-over wings printed on one face (most likely), or printing on both faces of the label?
- **Sheets of labels** (laser printer, many per page)? That would add labels per page and "start at position N" for part-used sheets.
- **Cost code** on the tag?
- **Pawn storage tags** (ticket number, due date) with the same designer later? The model could take a second data source; not planned now.
- **Barcode library** for QR / DataMatrix, and its license.
