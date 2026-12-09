# Price tag system (plan)

Saved 2026-12-08. Status: step 1 built 2026-12-09 on branch `feature/price-tags`, to test.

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
| 1 | Foundation: design model, drawing code, item data, design storage, test screen | No | Built 2026-12-09; to test |
| 2 | Designer, in small usable pieces | No (early test print to the Epson or to PDF) | |
| 3 | Printing: label printer through the driver, Test Print | **Yes** (borrowed) | |
| 4 | Label queue: what needs a tag, print log, reprint, Receive Stock and Items screen | Yes | |

The designer comes before printing on purpose. Screen and paper use the **same drawing code** (only the scale changes: about 96 dots per inch on screen, 203 or 300 on a label printer). That keeps what you see and what prints the same, so printing is a thin layer at the end, done when the borrowed printers are here.

## Architecture

### Rules

1. **The design model knows nothing about the screen, the printer or the database.** It is plain data. That keeps it testable in a console test, like the pawn period tests.
2. **One drawing routine** draws a design for one item onto any canvas at any resolution. The designer, the preview and the printer all call it. Nothing else draws a label.
3. **Measurements are millimetres in the model.** Pixels and printer dots exist only inside the drawing code.
4. **SQL lives in two units only:** design storage and item data. Forms never contain label SQL.
5. **Forms stay thin.** The designer changes the model through small operations (move, resize, set font, ...). That keeps the form simple and makes undo possible later (command pattern).
6. **Designs are saved as JSON with a format version**, so later versions of PawnPro still open older designs.
7. **Repo conventions apply:** `uPawnDialogs` for messages, `uPrinting` (`GetPrintTarget(pdPriceTag)`) for the printer, `Step<N>_*` in `uDBMigrations` for every schema change, `DM.ConnFB` for the database, English data from the base lookup tables (not the `clnJ*` memtables; see "English is the language of record").

### Units

All label units start with `uLabel` so they sort together.

| Unit | What it holds | Uses | Never uses |
|---|---|---|---|
| `uLabelDesign.pas` | `TLabelDesign` (name, width and height in mm, no-print zones, elements) and `TLabelElement` (kind, field, position, size, font, alignment, rotation). JSON save and load | System units only | VCL, database |
| `uLabelFields.pas` | The list of item fields a label can show: id, caption for the designer, sample value. `TLabelValues`: field id → text, for one item | System units only | VCL, database |
| `uLabelBarcode.pas` | Barcode encoding: turns a value into bars (Code 128 first). Behind a small interface so a library can be added for QR / DataMatrix | System units only | VCL, database |
| `uLabelRender.pas` | Draws a design + values onto a `TCanvas` at a given DPI and zoom. Designer mode also draws guides (no-print zones, selection) | Design, fields, barcode, `Vcl.Graphics` | Database, forms |
| `uLabelItemData.pas` | Reads one or many items and fills `TLabelValues` (joins the J lookups, formats price and weight) | Fields, `DM.ConnFB` | Forms, drawing |
| `uLabelDesignStore.pas` | Lists, loads, saves, copies and deletes designs in `LABEL_DESIGNS`; the store's default design | Design, `DM.ConnFB` | Forms, drawing |
| `LabelDesigner.pas/.dfm` | `TfrmLabelDesigner`: the designer screen | All of the above | SQL |
| `uLabelPrint.pas` (step 3) | Prints designs for a list of items to the tag printer, one label per page | Render, item data, `uPrinting` | Forms |
| `uLabelQueue.pas` (step 4) | What needs a tag; writes the print log | `DM.ConnFB` | Drawing |

### Element kinds (first version)

- **Field:** a value from the item (price, description, ...).
- **Text:** fixed text typed by the store (a store name, "14K", "Thank you").
- **Barcode:** the item's barcode.

Lines and boxes come later, only if a store needs them.

### First field list

Item number / barcode (`INV_ITEM_BARCODE`), price (`UNIT_PRICE`), description, type, style, metal, gender, karat, weight with its unit, size / length, brand, model, serial number, store name, date put up for sale.

Left out on purpose: **cost**. Customers read the tags. Some jewelers print the cost as a letter code; ask the stores before adding it.

### Barcode

- The tag's barcode must be what the sale screens accept: `INV_ITEM_BARCODE`, today the item number as 6 digits (`TDM.GetBarcode`, for example `062086`). Sell Items matches a scan exactly against it.
- **Code 128** (numeric set C) is simple to write ourselves. Six digits come to about 68 bar widths.
  - One printer dot per bar width at 203 dpi (0.125 mm) is about 8.5 mm plus the blank margins. Many scanners struggle with bars that thin.
  - Two dots (0.25 mm) is about 17 mm plus margins: wider than a typical 12–13 mm tag wing, unless the barcode runs along the wing's long side.
- **QR or DataMatrix** fit a small square much better, but need a 2D scanner and a barcode library (license to check). Decide in step 2e, after asking which scanners the stores have.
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
- **2f** Rotation (0, 90, 180, 270) and no-print zones, for fold-over tags (two wings joined by a tail; the back wing is usually turned 180°).
- **2g** Design list: new, open, copy, rename, delete, set as default.
- **2h** Undo / redo, if wanted by then.

**Early print test** after 2c: print a design to the Epson TM-T20IV or to "Microsoft Print to PDF" at the label's size. That catches size and position problems early. The 80 mm receipts once printed about 7 mm off-centre through a driver, cause never proven.

## Step 3: printing

- `uLabelPrint` through `uPrinting` (`pdPriceTag`, the PC's item tag printer); `PriceTagDesigned` becomes True.
- One label per page. Warn when the driver's paper size doesn't match the design's size.
- Account for the printer's unprintable margin (`GetDeviceCaps` physical offset).
- Test Print in the designer with a chosen item.
- Test on every borrowed printer; record model, driver, dpi, label stock and result in a table here.

## Step 4: label queue

- Print log table (schema step at that time), one row per tag printed: item, date, PC, design, **price on the tag**.
- An item **needs a tag** when it is For Sale, not sold, and has no tag yet or its price changed since the last tag. Catching tags with an old price is the main point.
- Items enter the queue on their own: Receive Stock, defaulted pawns, classified purchases.
- **Items screen:** "Needs tag" filter, select several, Print, Reprint. Replaces the hidden **Print Labels / Print One Label** buttons (leftovers of the old app's barcode label screen).
- **Receive Stock:** after Save, offer "Print tags for these N items".
- Windows can't confirm a tag came out: after each batch ask once "Did the tags print OK?", then write the log.
- The printer comes from Printer Settings (per PC); the clerk never picks one. The design is the store's default, changeable at print time.
- Decide then: what happens to log rows when an item is deleted (the delete log already keeps the item).

## Already in place

- `uPrinting`: `pdPriceTag`, the `TagPrinter` setting per PC, `PriceTagDesigned = False`.
- Printer Settings (`SetupBarcodePrinter`): the "Item tag" printer box.
- Items screen (`Inventory.dfm`): `btnPrintLabel` / `btnPrintOneLabel`, hidden since the 3.37.7.1 review (item 15).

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
