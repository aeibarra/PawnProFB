# POS roadmap (Sell Items, sale tickets, receipts)

Saved 2026-11-27. This is the order agreed for finishing the point-of-sale side of PawnPro.

## Already built

- **Sell Items screen and the Items screen's sale drawer.** Both use the shared sale code (`uSaleTicket`).
  - Discount in $ or %.
  - Numbered sale tickets, saved in `SALES` / `SALE_LINES`.
  - Enter moves to the next price.
  - Cash received and change (Sell Items only).
- **Printer setup ([uPrinting.pas](../uPrinting.pas)).**
  - Printers are set up per PC: page, Letter receipts, 80 mm receipt, envelope label, item tag.
  - Each receipt has a Letter and an 80 mm version; the store chooses one per receipt.
- **The Payments tab's Print Payment Receipt** covers pawn, purchase and layaway.
- **The End of Day report** ([EndOfDay.pas](../EndOfDay.pas)): Letter and 80 mm.

## Next, in order

| # | Item | Needs the TM-T20IV? | Status |
|---|---|---|---|
| 1 | **Sale ticket history**: list past tickets by date or ticket number, see their lines, reprint, void | No | Built 2026-11-27 ([SaleTickets.pas](../SaleTickets.pas)); to test in the app |
| 2 | **Payment type on a sale**: Cash / card / check, saved in `SALES.PAY_TYPE_NO` (today always 1 = Cash). End of Day then splits correctly | No | Built 2026-11-28: **Sell Items only** (Paid by list; one type per sale, no reference). Drawer and Quick Sale still save Cash |
| 3 | **Letter sale receipt** | No | Sale receipt built 2026-11-28 (`PrintLines`, Letter + 80 mm from one set of lines; Print button only, no auto-print). Purchase payout receipt dropped 2026-12-02: the police report is enough |
| 4 | **80 mm layouts**: pawn payment, layaway, sale; End of Day checked on a real roll; auto-cut and cash drawer in the Epson driver | **Yes** | Built 2026-11-28; **tested on the TM-T20IV 2026-12-01** (pawn payment, layaway, sale, End of Day). |

## Tested on the TM-T20IV (2026-12-01)

- [x] Pawn payment receipt
- [x] Layaway receipt
- [x] Sale receipt, and the REPRINT from Sale Tickets
- [x] End of Day

80 mm receipts now print with ReportBuilder (`uReceiptReport.pas`), for Epson and Star. All four were retested on the Epson TM-T20IV on 2026-12-02; Star is untested. See "How 80 mm receipts print" in [ThermalReceipts_Plan.md](ThermalReceipts_Plan.md).

## Later, or if the stores ask

- **Auto-print on Complete Sale**, with a store-wide on/off switch per receipt (`RCPT_AUTO_*`).
- **Payment method on pawn and layaway payments** (`PAYMENTS.PAY_METHOD`; no screen sets it, so End of Day assumes cash).
- **Customer on a sale** (`SALES.CUST_NO`; the column exists but is unused).
- **Partial returns and exchanges.** A void cancels the whole ticket today.
- **Per-line discount.** Today the discount applies only to the whole sale.
- **Cash count at closing**: opening cash, counted cash, Over / Short. Needs a small table (schema change).
- **Who made the sale.** There is no clerk login.
- **Jewelry price tags.** The tag printer can be set up; printing the tags waits for Richard's label printer and tag size.

See also [ThermalReceipts_Plan.md](ThermalReceipts_Plan.md), which has the receipt-by-receipt tracker.
