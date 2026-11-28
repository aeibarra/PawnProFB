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
| 3 | **Letter sale receipt**, and the Letter purchase payout receipt (both stubs today) | No | Sale receipt built 2026-11-28 (`PrintLines`, Letter + 80 mm from one set of lines; Print button only, no auto-print). Purchase payout still a stub, waits for a store to ask |
| 4 | **80 mm layouts**: pawn payment, layaway, sale, purchase payout; End of Day checked on a real roll; auto-cut and cash drawer in the Epson driver | **Yes** | Built 2026-11-28 (pawn payment, layaway, sale, End of Day); **pending test on the TM-T20IV** (list below). Purchase payout waits for a store |

## Pending test on the TM-T20IV

All four print through `uPrinting.PrintLines` (Windows driver, no ReportBuilder). When the printer arrives:

1. Install the Epson driver on the network, with 80 mm paper and auto-cut (and the cash drawer kick, if wanted). Test from Windows.
2. Printer Settings: choose it as **Receipt printer (80 mm)** and press **Test**.
3. Set each one to **80 mm** under Receipt paper (Pawn Payment, Layaway, Sale, End of Day), then print:
   - [ ] Pawn payment receipt (Clients > Payments > Print Payment Receipt, pawn tab)
   - [ ] Layaway receipt (Layaway tab > Print Receipt, with a few payments)
   - [ ] Sale receipt (Sell Items > Print; Sale Tickets > Reprint shows REPRINT)
   - [ ] End of Day (Reports > End of Day > Print)
4. Check: the width fits the roll (about 72 mm), the fonts are readable, long descriptions are cut with "...", the cut lands below "Thank you!", and the drawer opens (if set).
5. Adjust spacing and fonts in one place, `PrintLines`, in `uPrinting.pas`; all four follow.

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
