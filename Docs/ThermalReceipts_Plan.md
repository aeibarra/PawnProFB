# Thermal receipts (80 mm): plan and tracker

Plan, started 2026-11-18. Nothing is built yet.
This file tracks every customer slip that should print on the 3-inch receipt printer.
Update the **Tracker** table as each one moves forward.

## The short version

- **Printer:** Epson **TM-T20IV**, Ethernet model. It prints 80 mm thermal paper and has an auto-cutter.
- **Six receipts** go on it: the four the stores asked for (pawn payment, layaway opening, layaway payment, sale), plus a void receipt and an end-of-day cash summary.
- **Two of them already exist, but on Letter paper:** the pawn payment receipt and the layaway receipt. They need an 80 mm layout, not just a different printer.
- **One "Receipt printer" setting** will cover all of them, so a store sets it up once.
- **Not on thermal paper:** the pawn and purchase tickets (the police form and contract) and the envelope item labels.

## Printer

| | |
|---|---|
| Chosen | Epson TM-T20IV. 203 dpi, roughly 250 mm/s, auto-cutter, ESC/POS. |
| Connection | **Ethernet** (USB + serial + Ethernet model), so every PC in a store can print to it. Resellers list it as C31CL47002. Confirm the exact part number with the seller. |
| Price | About US$184–470, depending on model and reseller (November 2026). |
| Also tested | A Rongta RP850P (80 mm, ESC/POS, cheaper) is fine as a second development printer. It is not the store standard: its Windows driver and support are weaker. |
| Paper | 80 mm rolls; about **72 mm printable** (576 dots). Thermal print fades over the years, so anything with legal or long-term value stays on laser paper. |

## How the receipts will print

- **ReportBuilder** layouts printed through the **Windows driver**, like every other report in the app. The store logo, fonts and layout stay editable in the designer.
  - Paper: 80 mm wide, and the length grows with the content (continuous roll).
  - The cut, and the cash-drawer kick, are first set in the Epson driver.
  - If the driver turns out unreliable for either, the app sends raw ESC/POS commands for just those two.
- **Printer settings** ([uPrinting.pas](../uPrinting.pas), built 2026-11-25):
  - Each PC sets up printers, not documents: page printer, Letter receipts (optional printer/tray), **receipt printer (80 mm)**, envelope label, item tag. The police form goes to the page printer, which is the dot-matrix printer at a store using a dot-matrix form.
  - Every receipt has **two versions, Letter and 80 mm**. The store chooses per receipt which one it uses (Printer Settings > Store settings > Receipt paper; APP_STATE `RCPT_PAPER_PAYMENT` / `_LAYAWAY` / `_SALE`, default Letter), because some stores keep their regular printers.
  - A receipt set to 80 mm prints on the PC's receipt printer; a PC without one prints the Letter version.
  - Versions not designed yet are stubs in `TDMReports` (`Print*80mm`, `PrintSaleReceiptLetter`) that print nothing and say so. When a layout is designed: put the real print in its stub and flip its entry in `uPrinting.ReceiptVersionDesigned`.
- **Reprint:** every receipt can be printed again. A reprint says **REPRINT** and its print date, so it can't be passed off as the original.
- **Language:** receipts print in English, the language of record for US stores. The multilanguage plan translates only what is shown on screen.

## Receipts

### 1. Pawn payment receipt — exists, needs the 80 mm layout

- **Today:** `TDMReports.RepPrintPayReceipt` in [ReportsDM.dfm](../ReportsDM.dfm), Letter size.
  - Printed by `TDMReports.PrintPaymentReceipt(PaymentNo, PrinterName, PrinterTray)`.
  - The client screen's Print Pay Receipt button calls it (`btnPrintPayReceiptClick`). That button shows only when `UsePaymentReceiptPrinter` is on.
- **Content:**
  - store header
  - customer
  - pawn ticket number
  - payment date
  - amount paid, split into principal and interest
  - new principal balance
  - next due date
- **To do:** an 80 mm layout, moved to the new `ReceiptPrinter` setting.

### 2. Pawn redeem receipt — new heading on receipt 1

- The final payment that pays off a pawn: the customer takes the items back.
- **Content:** what receipt 1 prints, plus a **"Redeemed – items returned"** heading and the list of items returned.
- **To do:** decide whether it is a heading on receipt 1 or its own layout. Printing it automatically when a pawn is redeemed is optional.

### 3. Layaway opening receipt — exists, needs the 80 mm layout

- **Today:** `TDMReports.RepLayawayRcpt` in [ReportsDM.dfm](../ReportsDM.dfm), Letter size.
  - It shares its procedure with receipt 4.
  - It reads `qryLayawayRcpt` (the items) and `qryLayawayPayments` (payments, as a sub-report).
- **Content:**
  - store header
  - customer
  - layaway ticket number
  - items and prices, tax and total
  - down payment
  - balance
  - layaway terms (due date, what happens if it is not paid)
- **To do:** an 80 mm layout.

### 4. Layaway payment receipt — exists, needs the 80 mm layout

- **Today:** the same `RepLayawayRcpt`. The payment sub-report appears when the layaway has payments.
- **Content:**
  - layaway ticket number
  - this payment
  - payments so far
  - remaining balance
- **To do:** an 80 mm layout. Decide whether it lists every earlier payment or only this one plus the totals; a short slip prints only the totals.

### 5. Layaway payoff / pickup receipt — new heading on receipt 4

- The last layaway payment: the items are delivered.
- **Content:** what receipt 4 prints, plus **"Paid in full – items delivered"** and the items.
- **To do:** a heading on receipt 4 when the balance reaches 0.

### 6. Sales receipt — new

- Prints from the sale tickets saved since schema v12 (`SALES` and `SALE_LINES`, written by `TDM.CompleteSale`). These tables already store everything a reprint needs: the money as it was on the day, and each line's price, discount share and net.
- **Content:**
  - store header
  - **receipt number** (`SALE_TICKET_NO`)
  - date
  - each item: description, quantity, price
  - subtotal
  - discount (type and amount)
  - tax rate and tax
  - total
  - payment method (Cash for now)
- **Where it prints from:**
  - Complete Sale in the sale drawer ([Inventory.pas](../Inventory.pas)). Printing could be automatic, or a Print button next to the receipt number.
  - The sale ticket history screen, for reprints. This screen is still to be built.
- **To do:**
  - build the ticket history screen (list by date, using index `SALES_IDX1`)
  - build the 80 mm layout
  - add print and reprint

### 7. Void receipt — new

- Prints when a sale ticket is voided (`TDM.VoidSale`). The ticket stays in history with `SALE_STATUS = 'V'`.
- **Content:**
  - "VOID"
  - the original receipt number and date
  - items returned to stock
  - amount refunded
  - void reason
  - void date
- **To do:** an 80 mm layout, printed after a void (from the drawer's Undo Sale or from the history screen).

### 8. Purchase payout slip — new

- When the store buys from a customer: a slip for a payment on the purchase, i.e. money paid out to the seller.
- **Content:** customer, purchase ticket, items, amount paid out, signature line.
- It goes **alongside** the purchase ticket (the police form), never instead of it.
- **Routed** (`pdPurchasePayoutRcpt`, Receipt paper "Purchase"); both versions are stubs (`TDMReports.PrintPurchasePayoutLetter` / `PrintPurchasePayout80mm`).
- **To do:** design the Letter and 80 mm layouts.

### Payments tab: one button for the three transaction types

The Clients screen's **Print Payment Receipt** (Payments tab) prints the selected payment's receipt for whichever transaction tab is open, mapped by `uPrinting.PaymentReceiptDoc`: Pawn → pawn payment receipt (1), Purchase → payout slip (8), Layaway → the layaway receipt (3/4, the same as the Layaway tab's Print Receipt). It shows only when this PC can print that receipt.

### 9. End of Day — built 2026-11-27

- The closing report for the cash drawer, for one calendar day: main toolbar, Reports, **End of Day** ([EndOfDay.pas](../EndOfDay.pas)). On screen, and printed in Letter or 80 mm (Receipt paper > End of Day).
- **Content:**
  - **Sales:** tickets dated that day (also ones voided later), subtotal, discounts, tax, by payment type
  - **Refunds:** tickets voided that day, whatever day they were sold
  - **Payments received:** pawn payments (interest and principal), layaway payments
  - **Money out:** new pawn loans, purchases (`TRAN_PAWN_AMOUNT`, not voided, as in the Purchases report)
  - **Expected cash** = cash sales - cash refunds + pawn and layaway payments - new loans - purchases
- Pawn and layaway payments count as cash: no screen records a payment method (`PAYMENTS.PAY_METHOD` is always 1). Payments recorded on a purchase are only noted, not counted.
- Report only: no opening cash or counted cash is entered or saved. If the stores want Over / Short, that needs a small table (schema change).
- Prints through `uPrinting.PrintLines` (no ReportBuilder layout), so both versions are real.

### 10. Jewelry price tags — new, on a separate label printer

- A "barbell" tag that folds around the piece: the barcode on one side, the description and price on the other.
- This is what the Inventory screen's **Print Labels / Print One Label** buttons should do. Today they do nothing.
- **Sample:** Richard (Ricardo) sent photos on 2026-11-18. It's an EAN-13 barcode `0 000000 000079`, plus `PENDANT TEAR` / `10K 1.20 DWT .10CT` / `$$100.00`.
  - The double `$` is a bug in their label software. Don't copy it.
  - Their numbering is not PawnPro's: in Ricardo's DB, item 79 is a ring.
- **Fields:**

| Tag | PawnPro |
|---|---|
| Barcode | `INV_ITEM_BARCODE` (6 digits) |
| Description | `DESCRIPTION`, or metal + type when it's empty |
| Karat | `KT` |
| Weight | `WEIGHT` + `WEIGHT_UNIT` (DWT or g) |
| Carats | sum of `STONES.CT` for the item |
| Price | `UNIT_PRICE` |

- **Barcode:** Code 128. It is shorter than EAN-13 for 6 digits, so it fits a small tag. Scanning it should find the item on the Items screen and in the sale drawer.
- **Printer:** a thermal-transfer label printer (with a ribbon), with jewelry barbell tag stock. Direct-thermal tags fade and smudge. **Not** the TM-T20IV.
- **To do:**
  - ask Richard which label printer and tag size he uses (usually on the roll's box)
  - ask the stores whether the price prints on the tag
  - ~~add a `TagPrinter` setting~~ done 2026-11-26: "Item tag printer" row in Printer Settings (`pdPriceTag` in uPrinting; `PriceTagDesigned` is False until the tags print)
  - build the tag layout and wire up the two buttons (selected items / one item)

## Not on the thermal printer

| Document | Why not |
|---|---|
| Pawn ticket, purchase ticket (police form) | Contract terms, signatures and full item descriptions for LeadsOnline. They belong on laser or pre-printed forms, and thermal print fades. |
| Envelope item labels (`rptEnvelopeItemLabel`) | Label stock, in their own label printer (`EnvelopeLabelPrinterName`). |
| Lists and reports (Report01, Report02, transaction lists, purchases) | Full-page reports. |

## Order of work

1. **Printer setup.** Install the TM-T20IV on the network. Set the 80 mm paper and auto-cut in the Epson driver, then test a print from Windows.
2. **The `ReceiptPrinter` setting** in [uPawnProIniPrinters.pas](../uPawnProIniPrinters.pas) and the printer settings screen.
3. **Sales receipt (6)**, together with the **ticket history + reprint** screen. This is already the next item on the roadmap.
4. **Pawn payment receipt (1)** and **layaway receipts (3, 4)** moved to 80 mm. The redeem (2) and payoff (5) headings go in at the same time.
5. **Void receipt (7).**
6. **Optional, if the stores ask:** purchase payout slip (8) and end-of-day summary (9).

## Tracker

Status: **Planned**, **In progress**, **Built** (compiles), **Tested** (printed on the TM-T20IV), **Deployed** (at a store).

| # | Receipt | Report | Status | Notes |
|---|---|---|---|---|
| — | TM-T20IV setup (driver, paper, cut) | — | Tested | APD 6 driver; 80 mm receipts bypass it (raw ESC/POS, see below) |
| — | `ReceiptPrinter` setting | — | Built | uPrinting + Printer Settings screen |
| 1 | Pawn payment receipt | `RepPrintPayReceipt` / `PrintLines` | Tested | Letter exists; 80 mm (PrintPaymentReceipt80mm) printed on the TM-T20IV 2026-12-01; Qty at the right edge |
| 2 | Pawn redeem receipt | (receipt 1) | Planned | Heading + items returned |
| 3 | Layaway opening receipt | `RepLayawayRcpt` / `PrintLines` | Tested | Letter exists; 80 mm (PrintLayawayReceipt80mm, items, payments, balance, PAID IN FULL) printed 2026-12-01 |
| 4 | Layaway payment receipt | `RepLayawayRcpt` / `PrintLines` | Tested | Same receipt as 3 (lists every payment) |
| 5 | Layaway payoff / pickup | (receipt 4) | Planned | "Paid in full" |
| 6 | Sales receipt | `PrintLines` | Built | Letter and 80 mm from one set of lines (TDMReports.PrintSaleReceiptLines); reprint says REPRINT; 80 mm printed on the TM-T20IV 2026-12-01 |
| 7 | Void receipt | new | Planned | After `VoidSale` |
| 8 | Purchase payout slip | new | Planned | Routed; Letter and 80 mm both stubs; Payments tab button |
| 9 | End of Day | `PrintLines` | Tested | Letter and 80 mm; 80 mm printed on the TM-T20IV 2026-12-01 |
| 10 | Jewelry price tags | new | Planned | Label printer, not the TM-T20IV; ask Richard for his printer and tag size |

## How 80 mm receipts print (raw ESC/POS)

Found while testing on the TM-T20IV, 2026-12-01:

- **The Epson driver shifts rows sideways.** Through the Windows driver (APD 6), some rows of a receipt printed several millimetres to the right, by a different amount and on different rows on each print. It happened with text, with TA_CENTER, in every DPI mode, and even with the whole receipt sent as one image. Every value the code gave Windows was correct.
- **The fix: the driver is bypassed.** `PrintLines` draws the 80 mm receipt on a black-and-white bitmap at the printer's resolution (203 dpi, 576 dots = 72 mm). `SendEscPosRaster` sends it straight to the printer as raw ESC/POS (`GS v 0` raster, then feed and `GS V` cut) with the RAW datatype. Every dot lands where it was drawn.
- **Consequences:**
  - PawnPro sends the paper cut. The driver's *Cut at end of document* no longer applies to these receipts.
  - The driver's cash-drawer kick does not apply either. Add `ESC p` to the raw data when a store with a drawer asks.
  - The receipt printer must understand ESC/POS. Epson does; a Star printer needs ESC/POS mode.
  - Letter receipts are unchanged: they print through the Windows driver.
- **Look:** Arial (darker on thermal paper than Segoe UI), 9 pt, no extra line spacing, the address right under the store name. A count with no amount (pawn items, Qty) goes to the right edge so descriptions get the room.

## Open questions

- **Sale receipt:** print automatically on Complete Sale, or only with a Print button?
- **Layaway payment receipt:** list every earlier payment, or only the totals?
- **Redeem receipt:** its own layout, or a heading on the payment receipt?
- **Customer copy and store copy:** print two of any receipt? The cutter makes this easy.
- **Store header:** name, address and phone from `STORE`. Do the stores want a logo?
- **Cash drawer:** open it on every receipt, or only on cash sales and payments?
