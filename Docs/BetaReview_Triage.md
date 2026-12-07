# Beta review triage (3.37.7.1)

Our decisions on [BetaReleaseReview_3.37.7.1.md](BetaReleaseReview_3.37.7.1.md), item by item, and the tests to run after the fixes.

Started 2026-12-04.

## Decisions

Status: **Fix** (agreed, to do), **Fixed** (done, waiting for test), **Tested**, **Won't fix**, **Later**, **Open** (not discussed yet).

| # | Finding | Review priority | Decision | Status |
|---|---|---|---|---|
| 1 | Deleting an item also deletes a customer's ID photo | Release blocker | Valid. Delete only item photos (type 2) in the three places: SearchClient (Clients screen delete), PawnDM RemoveStockReceiptItem and VoidStockReceipt (done 2026-12-04, not committed). Tests 1.1–1.8 passed 2026-12-04 on the Perez Cash test copy | Tested |
| 2 | Editing an old payment changes the current pawn balance | Release blocker | Valid. Rebuild all balances from the payments after every save or delete. Critical: full test below. Done 2026-12-04, not committed: `TDM.RebuildPawnBalances` runs after a payment is saved (EnterPayment), deleted (Clients screen, in one database transaction with the delete) and when a pawn's loan amount is changed; the Princ Balance box on the payment screen is now read-only; the payment screen reads same-day payments in entry order, like the reports. Layaways unchanged. Tests 2.1–2.22 passed 2026-12-04 on the AJ copy | Tested |
| 3 | Pawn interest misses the monthly due date | Release blocker | Valid, and worse: it also charges a month **early** (pawn Jul 1, 3rd month charged on Aug 31). The review's fix (calendar months only) is wrong for 30-day stores. Fix: the store setting D/M (`PAWN_DATE_CALCULATION_BASE`) decides every pawn period, see "Item 3 fix" below. Done 2026-12-04, not committed: new unit `uPawnPeriods` (the rule and the engine), Store Settings > Pawn Periods, automated test `Tools\Tests\RunPawnPeriodTests.ps1` (885,695 checks pass). Tests 3.1–3.14, 3.16, 3.17 and 3.15 passed 2026-12-05 on the AJ copy (3.6 saved as the automatic split 10/60, which still shows interest following the lower principal; 3.10 on 80 mm) | Tested |
| 4 | Two clerks can get the same ticket number | Blocker (several PCs) | Valid (pawn, purchase and layaway). Fix: number taken at save; a typed number is kept but refused if already used, see "Item 4 fix" below. Done 2026-12-04, not committed. Tests 4.1 and 4.5–4.8b passed 2026-12-05 on the AJ copy (14922, 14923; 4.6 saved 14930 and the counter followed; 4.8b refused on 14920). Tests 4.2–4.4 passed 2026-12-05 on the AJ copy, the second PC played by moving the counter up by one while the New screen was open (pawn 14932, purchase 14934, layaway 5, each with the "already used" message). 4.9 passed 2026-12-07 on the Perez copy: on the LeadsOnline export list each ticket appeared once, with its own number | Tested |
| 5 | Cents errors: payment split check, layaway tax | High | Valid. Fix: pawn split compared in cents; layaway tax rounded to cents at save (`CalcTaxAndTotal`, as Sell Items) and payoff compared in cents; a startup migration step rounds existing layaways' stored tax. Done 2026-12-04, not committed (pawn split check: done with item 18; layaway: `CalcTaxAndTotal` at save, totals and payoff in cents via `RoundCents`, migration step v18) . Tests 5.1–5.9 passed 2026-12-05 on the AJ copy (5.1–5.3 on a new $500 pawn: on a $100 pawn the $100.07 payment is above the redeem amount; 5.7 on layaway 3, made unrounded with an UPDATE on the test copy) | Tested |
| 6 | Image backup to an empty drive copies nothing | Release blocker | Real only when a store changes or swaps the image backup drive; the weekly check re-queues missing photos. Also: close-on-exit skips the photos without a message when the backup folder is missing. Not worth the extra code now | Won't fix |
| 7 | LeadsOnline sandbox test hides the ticket from production | Blocker (SOAP stores) | Valid (low chance, serious result). Fix B: in sandbox mode save no history at all (tickets, photos, no-activity days). No schema change. Done 2026-12-04, not committed: the export screen and the no-activity form read the Sandbox setting once per send and use it both for the address and to skip the save; the message at the end says it was the test system and nothing was saved. Excluding a transaction (right-click) is still saved in sandbox: it is the store's decision, not a send. Checked 2026-12-04: the Perez Cash test copy (still set to Sandbox) has 50 "sent" tickets (8/31–9/6/2026) and 43 photos, but they are made-up test rows, not real sends (photo numbers that don't exist, evenly spaced times, every ticket time 00:00:00), and 1 no-activity day (11/16/2026). AJ has no LeadsOnline history. Still to ask: was sandbox ever used on a store's own database? If so, that store's rows from those days must be deleted once, by hand, before its first real export Tests 7.1–7.3b passed 2026-12-07 on the Perez copy (sandbox; history still 50 / 43 / 1). 7.4 skipped: the export list is the same query in both modes, so 7.1 (still listed after Refresh) shows it, without switching a copy of real store data to production. 7.5 at the first real export. The user confirmed 2026-12-07 that no store ever ran the sandbox on its real database, so no store has tickets hidden this way | Tested |
| 8 | Failed LeadsOnline photo upload is never retried | High (SOAP stores) | Valid, and also covers photos taken after the ticket was sent. Fix: a sent ticket with unsent photos stays on the export list as "Photos pending (n)"; sending it uploads only the photos, with the ticket key saved at the first send. Done 2026-12-04, not committed (LeadsOnlineSoapExport; no schema change, the key was already saved). "Sent" = LeadsOnline holds the ticket (codes 0, 6, 13). A photo is pending until LeadsOnline accepts it, so a photo whose file is missing or that LeadsOnline keeps refusing keeps the ticket listed (the store can exclude it). The ID photo counted is the customer's newest one **taken before the ticket was sent**: a new ID photo doesn't bring back all of that customer's old tickets. Photos not tried (Cancel, line down) show as failed. Known limit: if an item is removed from a ticket after it was sent, a later photo can land on the wrong item at LeadsOnline (item positions shift). A store with earlier web-service sends (Lucky Jewelry) may see some old tickets come back once as Photos pending: their photos never reached LeadsOnline. Tests 8.1–8.12 passed 2026-12-07 on new pawn 41206 (8.1 corrected: the copy skips CSV-sent tickets, so the setting is off for that test; 8.6 after the item 26 fix; 8.10: the new photo went on the right item). 8.13 at the first real store export | Tested |
| 9 | Encryption failure leaves an unencrypted backup | High | Valid. Fix (user's design): back up and encrypt in a local work folder (e.g. `C:\DB\BackupWork`, writable by the Firebird service), copy only the `.enc` to the backup folder under a temporary name and rename when complete, then delete both local files, also on failure. Done 2026-12-04, not committed (`TDM.BackupDatabaseToFileWithConnection` in PawnDM). The work folder is `BackupWork` in the database's own folder (where Firebird already writes; the path comes from the server, so an alias works too), created on first use. The copy is checked for size before the rename. Old backups are pruned only after a success. A run that died (power cut, killed) leaves nothing that looks like a backup: the next run empties the work folder and deletes a leftover `.tmp` in the backup folder. A missing backup folder now gives a clear message on the close-time backup too. Tests 9.1 (Backup screen and on close), 9.5, 9.6, 9.7 (Firebird runs as a service on the test PC) and 9.8 passed 2026-12-05 on the AJ copy, backup folder `F:\PawnProBackupTest`. 9.5 was first run with `(W)`: that also hides the folder's contents from the user, so PawnPro could not find the `.fbk` to delete it and one was left in the work folder. The next backup removed it, which is the 9.9 clean-up. With `(WD)`, as the test now says, the work folder was empty. 9.2 passed 2026-12-05: the 3:43 backup decrypted with `Tools\PawnProDecrypt.exe` and restored with `gbak -c` into a scratch database matching the AJ copy (341 transactions, 1,082 payments, 594 items, schema v18); the decrypted files were deleted. 9.9 passed 2026-12-07 on the Perez copy (PawnPro ended during the backup; the next backup to a USB stick, E:\PawnBackup, worked and the work folder was empty; no .tmp or .fbk on the stick). 9.4 passed 2026-12-07 (stick pulled during the copy: "Backup failed", work folder empty, only a .tmp left on the stick and no new .enc, not in the backup log; the next backup to the stick worked and deleted the .tmp). 9.3 skipped: same cleanup as 9.4 | Tested |
| 10 | A stone edit can be lost without an error | High | Valid and common (blank carat, weight, type or unit never match). Fix A: update and delete stones by `STONE_NO`; check the save result and show an error, keeping the screen open. No item+stones transaction (very unlikely case). Done 2026-12-04, not committed (`Entertems.dfm` / `.pas`, the Clients screen's item form): update, delete and refetch now find a stone by `STONE_NO`; the stones are saved in one database transaction and the result is checked; on a failure everything rolls back, the screen stays open with the reason, and Save tries again. Worse than the review thought: on the Perez Cash copy 31,548 of 31,549 stones have a blank (31,473 have no type), so editing or deleting almost any stone there was silently lost. AJ has no stones. Receive Stock's item screen (`EnterRcvItem`) already saved by `STONE_NO` and checked the result: not changed. Checked with a console test on a throwaway database (13 checks: blank stone edit, fill in, clear, add, delete, a stone deleted by another PC, and a retry after the rollback re-applying everything). Tests 10.1–10.7 passed 2026-12-05 on the Perez copy (ticket 41195); 10.8 stopped at item 23 (Edit on a stone with a weight crashed). After the item 23 fix, 10.8 was done on Receive Stock (item 062086; I deleted its stone 34228 as the other PC): "The stones could not be saved.", the screen stayed open, and after reopening the stone was gone, as expected for that screen. 10.8 on the pawn item screen then passed (item 062025; I deleted stone 34197 while the user's edit of it was open): "The stones could not be saved: A stone was changed or deleted on another computer while this item was open. Cancel and open the item again.", the screen stayed open, and the database showed the other two stones (34198, 34227) unchanged; reopened, the two stones were shown. 10.9 passed 2026-12-07 on Receive Stock item 062086 (stone 34234: shape and color, type filled in, carat, type cleared, removed; each checked in the database) | Tested |
| 11 | Receive Stock: item on a voided receipt, or without a receipt line | High | Real but very unlikely: needs another PC to void the same receipt while the item screen is open, or a database failure between item and line (that one already shows an error). Fixable by hand on the Items screen | Won't fix |
| 12 | Camera code leaks memory, can crash when unplugged | High (camera users) | Real but Low: the leak is about 10-20 KB per camera open; the crash needs the camera to fail in a fraction of a second. Fix only the crash: check `GetFormat`'s result before reading it (one line). Leak left as is. Done 2026-12-04, not committed (`VSample.pas`, `TVideoSample.GetStreamInfo`): the format is read only when `GetFormat` succeeded; a failure goes back to the three callers in `VFrames.pas`, which already stop the video on a failure. The other `GetFormat` call in the file is in commented-out code. Tests 12.1–12.5 passed 2026-12-05 on the new build (Brio 101; 12.3 at 1920*1080 YUY2 after item 22). In 12.5 the picture just freezes, with no message: nothing listens for DirectShow's device-lost event, left as is | Tested |
| 13 | Duplicate barcodes: Sell Items adds the first match | High (barcode checkout) | Can't happen: the barcode is the 6-digit item number (`GetBarcode`, the same rule in the old SQL Anywhere app) and the barcode box is read-only. Only hand-edited old data could have duplicates. Check each store DB once with `SELECT INV_ITEM_BARCODE, COUNT(*) FROM INVENTORY_ITEMS GROUP BY INV_ITEM_BARCODE HAVING COUNT(*) > 1`; if it finds any, prefer the For Sale match in SellItems (one line) | Won't fix |
| 14 | Gold-price check leaves a connection open at shutdown | Low | Real: closing the app during the web request skipped closing the worker's database connection, and an open connection at exit can stall shutdown. The connection now closes in a `finally` on every path (PawnMain.pas, done 2026-12-04, not committed). Tests 14.1–14.2 passed 2026-12-05 | Tested |
| 15 | Price tag buttons do nothing | Note | Real: Print Labels / Print One Label on the Items screen have no handler; tag printing waits for Richard's label printer and tag size. Both buttons hidden (`Visible = False` in Inventory.dfm, done 2026-12-04, not committed) until tag printing is built. Test 15.1 passed 2026-12-05 | Tested |
| 16 | Install USB checked | Information | Nothing to do. Installing from the physical USB onto a clean PC is still untested: the first store install is that test | — |
| 17 | (Added during testing) Received stock can't get pictures | Our request | Item Pictures was only on the Clients screen, for an item on a ticket. Added an **Item Pictures** button to the Items screen (any item) and to Receive Stock's Items Received (next to Add / Edit / Remove; not in the item pop-up, because a new item has no number until it is saved); pictures of an item with no ticket are named `ITEM_<item no>_<nn>`. Police exports are unaffected (they find pictures through the ticket's items). Done 2026-12-04, not committed. Tests 17.1–17.4b passed 2026-12-07 on the Perez copy: a received stock item's picture was named ITEM_062087_01 (the item added in 17.4b), the pawned item's 41195_07_01, both saved as files (F:\PawnImages\202612\5743.jpg, 5744.jpg). 17.5 passed 2026-12-07 (nothing from Receive Stock on the export list; the list is built from tickets and a photo is reached only through its ticket's items). 17.6 passed 2026-12-07 (ImageDirectory blanked in PawnPro.ini: the button greyed out on Items, Receive Stock and Clients; restored after) | Tested |
| 18 | (Found in test 2.17) A redeem payment's interest goes to principal | Ours | Valid. The payment split puts only the interest *past due* ("Interest Owed Today") into interest. In the first month that is $0, so a clerk who takes the full redeem amount ($85 balance + $10 interest = $95) gets $0 interest and $95 principal, and the balance goes to −$10; taking only $85, the redeem goes through with no interest at all. Fix: see "Item 18 fix" below. Done 2026-12-04, not committed (EnterPayment). Tests 18.1–18.7 passed 2026-12-05 on the AJ copy (14917, 14918, 14912) | Tested |
| 19 | (Found in test 2.22) The pawn list's I. Balance is out of date | Ours | Valid. The Clients screen's pawn list shows the interest balance saved with the last payment, not what is owed now: on AJ ticket 14805 it showed ($1.00) when $1,089.00 was needed to redeem (and $690.00 before, when the real figure was ($110.00)). Not caused by the item 2 fix: it was always a snapshot. Fix: see "Item 19 fix" below. Done 2026-12-04, not committed. Tests 19.1–19.5 and 19.8 passed 2026-12-05 on the AJ copy; 19.6 covered by test 20.3, 19.7 by test 3.12 | Tested |
| 20 | (Found in test 3.x, AJ ticket 14908) Payments tab: Period column blank; a payment's I. Balance wrong | Ours | Valid, two old faults on the Clients screen's Payments tab. (a) The Period column was never linked to its field, so it was always blank. (b) A new payment saved its I. Balance as interest *past due* less interest paid, leaving out the current period: 14908 (two periods started, $20 to redeem, $10 past due) paid $20 interest and saved ($10.00) instead of $0.00. Display only: interest itself is always worked out from the payments. Fix: see "Item 20 fix" below. Done 2026-12-05, not committed. Tests 20.1–20.5 passed 2026-12-05 on the AJ copy (14908–14911); then, at the user's request, a message explaining why a typed principal is set back to 0 (tests 20.7–20.11). Tests 20.6–20.11 passed 2026-12-05 | Tested |
| 21 | (Found in test 18.5, AJ ticket 14912) "On <date>, another $X will be added" is too low when past-due interest is partly paid | Ours | Valid, and older than this review (the engine before item 3 did the same). The engine took any interest paid beyond whole periods off the next period's interest, as if paid ahead. When the period it went to has already started, it is not ahead: 14912 ($15 paid on $30 due) said another $5.00 for a $10.00 period, and AJ's 14805 said another $399.00 for a $690.00 period (tests 2.22 and 3.16 took $399 from the same logic). Message only: interest owed, redeem, past due, receipts and reports never used this figure. Fix: see "Item 21 fix" below. Done 2026-12-05, not committed. Tests 21.1–21.4 passed 2026-12-05 on the AJ copy (14805, 14919, 14920, 14907) | Tested |
| 22 | (Found in test 12.3) A high camera resolution saves a broken photo | Ours | Valid, and older than this review (not from the item 12 fix: the camera reported the new size correctly). The resolution list offered every format the camera has, but PawnPro can only read some of them: every **MJPG** size failed. The picture froze on the last good frame, "Unknown compression" was written on it, and Take Picture saved that (AJ test photo `F:\PawnImages\202612\2.jpg`: 1920 × 1080, the old 640 × 480 frame in a corner). Also: the box remembered the last choice but the camera opened at its default size, so the box could say 1920*1080 while the label said 640 x 480. Fix: see "Item 22 fix" below. Done 2026-12-05, not committed. Tests 22.1–22.6 passed 2026-12-05 | Tested |
| 23 | (Found in test 10.8, Perez ticket 41195) Edit on a stone with a weight is an access violation | Ours | Valid, and older than this review: it came with the Receive Stock item screen in 3.37.7.0, so the pilot stores have it. On a pawn or purchase item, Edit on a stone that has a weight (or Add while such a stone is selected) showed an access violation and the stone screen didn't open. Receive Stock was not affected. Not caused by the item 10 fix. Fix: see "Item 23 fix" below. Done 2026-12-05, not committed. Tests 23.1–23.4 passed 2026-12-05 on the Perez copy | Tested |
| 24 | (Found in test 10.8 on Receive Stock, item 062086) Receive Stock's item screen: a stone that fails to save gives no reason, and Save again gives a technical error | Ours | Valid, and older than this review. The message was only "The stones could not be saved.", with no reason. From the code: pressing Save again would show "Dataset not in edit or insert mode", because the item had already been saved by the first Save (the pawn item screen had the same fault, fixed in item 10). The stones were not saved in a transaction of their own. Fix: see "Item 24 fix" below. Done 2026-12-05, not committed. Tests 24.1–24.4 passed 2026-12-05 on the Perez copy, but on the layaway item screen (layaway 4, CUBAN CHAIN 062081; I deleted stone 34231), which runs the same shared save. An earlier try on pawn item 054557 gave no error because the stone had not actually been changed: FireDAC keeps no pending change for an edit with no change, so there is nothing to lose (checked on the throwaway database). Then 24.2–24.4 passed on Receive Stock's own item screen (item 062086; I deleted stone 34233 while the user had changed its carat and removed stone 34234): the new message on both Saves, no other error; the database still had 34234 after the failed save (the removal rolled back with it), and after Cancel and reopening only 34234 was left | Tested |
| 25 | (Found while checking test 17.4) In FILE mode every picture is also stored in the database | High | Valid, and older than this review (since the Firebird version). (a) The Item Pictures screen (item and customer ID photos) put each picture into its database row before saving it as a file, so a FILE-mode store keeps every picture twice: on the Perez copy all 107 pictures since July, e.g. 41195_07_01 is 139 KB on disk and 139 KB in the database. About 120–140 KB more database and backup per picture; nothing reads that copy in FILE mode. (b) Found with it, not reachable: Export Images > Extract Images to Folder wrote every row out to its file, including rows with no picture data, which on a FILE-mode store would turn each such picture on disk into a 0-byte file (5,629 on the Perez copy). Its Migrate to Folder tab has been disabled in every version since 2026-06-26 (`ImagesStorageSettings.FormCreate`), so no store could press it; guarded anyway, in case the tab is turned back on for the disk-only migration. Fix: see "Item 25 fix" below. Done 2026-12-07, not committed. Stores using cameras need this version. Tests 25.1–25.3 passed 2026-12-07 on the Perez copy (pictures 5745–5747 and the retaken 5744: files on disk, no database copy); 25.4 not testable (the tab is disabled) | Tested |
| 26 | (Found in test 8.6) LeadsOnline export: Cancel cannot stop a send | Medium (SOAP stores) | Valid, and older than this review (since 2026-08-14, commit 016e14f), so the stores on the web service have it. The send held the window from start to finish and let it respond only after each whole ticket. The Close button's change to Cancel, and the "Submitting n of m" progress, were never drawn before the first ticket ended, so with one ticket ticked there was no Cancel at all. A Cancel click during a ticket's photos waited for the whole ticket, although the code was written to stop between photos; on a bad line each photo waits out its own retry, so the screen looked frozen. Fix: see "Item 26 fix" below. Done 2026-12-07, not committed. Tests 26.1–26.3 passed 2026-12-07 on 41206 (Cancel after the first photo: "1 image(s) sent, 2 failed", nothing saved); 26.4 passed (Cancel during the 4th of 5: "Cancelled after 4 of 5", the 5th untouched) | Tested |
| 27 | (Pre-deploy review) Delete Client erases the client's whole history | High | Valid, and older than this review. The database deletes a client's transactions, items and payments with the client (`FK_TRANSACTIONS_CUSTOMER` is `ON DELETE CASCADE`), behind one plain "Are you sure?": no reason asked for sold items, their sale tickets not voided, the client not logged, ID photos left behind. Fix: Delete Client refuses while the client has any transaction (pawn, purchase or layaway) and says to delete those first, which goes through Delete Transaction's reason and ticket voids. A client with none is deleted after a confirm, with their ID photos (customer-ID type only). Done 2026-12-07, not committed. 27.1–27.4 passed 2026-12-07 on the Perez copy, checked in the database: the test clients (10420–10423) are gone; 27.3's ID photo (image 5755) is gone from IMAGES_DATA and from the image folder; 27.4's client was refused while pawn 41208 existed, then the pawn was deleted (logged in TRANSACTIONS_DELETED with its item, no payments left) and the client deleted | Tested |
| 28 | (Pre-deploy review) A purchased item can be sold the same day | Question | A purchase's items are saved For Sale, "not classified" until Change Status (For Sale / Scrap), and every sale screen only checks For Sale and not sold, so there is no waiting period. The user: purchases, like pawns, usually have a waiting period, but first ask the store how it really works. Data: the Perez copy has 7,691 unsold, never-classified purchase items (2010–2026), and 58 purchase items were sold without being classified; AJ has none. Nothing changed | Later |
| 29 | (Pre-deploy review) Layaway: editing or deleting an older payment leaves wrong balances | Medium | Valid, and older than this review. Saving a layaway payment put the layaway's current balance on that payment, so an edited older payment showed today's balance, and the payments after it kept their old balances (on screen and on a reprinted receipt). Deleting one recalculated only the layaway, and not in one database transaction with the delete. Fix: as item 2 did for pawns, `TDM.RecalcLayawayPBalance` now rebuilds every payment's balance from all the payments (date order, then entry order) and the layaway's; run after a layaway payment is saved, deleted (now in one transaction with the delete) and when the layaway's amount is edited. Done 2026-12-07, not committed. 29.1 and 29.2 passed 2026-12-07 on the Perez copy, layaway 5 ($321.00 with tax): payments 150 / 100 / 80 gave 171 / 71 / (9); payment No 1 edited to 120 gave 201 / 101 / 21 and the layaway 21, checked in the database. 29.3 passed (the receipt showed those balances). 29.4 passed (No 2 deleted). 29.5 and 29.6 then done on the same layaway, checked in the database: amount 400.00 (total $428.00) gave 308 / 228 on the two payments, a payment of exactly 228.00 closed it (balance 0, close reason 5, the item's sold date set) | Tested |
| 30 | (Pre-deploy review) After a failed save, a half-saved record could be saved later on its own | Medium (rare) | Valid, and older than this review. When reopening, cancelling or closing a layaway, or saving a layaway or pawn payment, failed part-way, the database was rolled back but the screen's records were left half-edited, or showing as saved what had been undone. The next click on another row could then save the half-edited record by itself, outside any transaction. Also: the layaway payment screen, closed with the title-bar X, left the typed payment pending in the same way. Fix: `TDM.ReloadAfterRollback` cancels what is pending and reloads the ticket after a rollback; the payment screens and the layaway screen keep what was typed when the record itself was not saved (to correct and Save again), and otherwise say "was not saved" and close; the layaway payment screen cancels on close. Done 2026-12-07, not committed. 30.1 passed 2026-12-07 on the Perez copy (layaway 5, re-opened first: status back to A, the item's sold date cleared; the 25.00 typed and closed with X was not saved, checked in the database). 30.2 and 30.3 passed 2026-12-07 (test trigger ZZ_TEST_FAIL_TRAN on layaway 5's record, removed after): both showed the error; the database unchanged (3 payments, balance 0, still active, the item not sold). 30.4 and 30.5 passed 2026-12-07 (test triggers on new payments of layaway 5 and on pawn 41206's record, removed after): both showed the error; no payment saved on either, pawn 41206 still $2,500.00, checked in the database | Tested |
| 31 | (Pre-deploy review) A failed pawn save could save the pawn anyway | Medium (rare) | Valid, and older than this review. After a failed save the pawn screen rolled back and then refreshed the pawn, and that refresh saved it again, outside the transaction (without its items), or failed on a pawn that the rollback had removed. Fix: no refresh. A pawn not saved stays on screen to correct and Save again; one saved and then undone (a later step failed) is reloaded, with "The pawn was not saved", and the screen closes. Done 2026-12-07, not committed. 31.1 passed 2026-12-07 on pawn 41206 (test trigger on its payments' updates, removed after, with the test exception): loan changed to 3,000.00 gave "The pawn was not saved: ... ZZ_TEST_FAIL ... Please enter it again.", the screen closed; the database still $2,500.00, balance $2,480.00, its payment unchanged. 31.2 passed 2026-12-07: the new pawn made for 27.4 (ticket 41208, $1,000.00) saved normally, checked in the database | Tested |
| 32 | (Pre-deploy review) A pawn payment of $0 or less is accepted | Low | Valid. The layaway payment screen already refused it. Fix: the pawn payment screen refuses an amount of $0 or less, and a negative interest or principal (a negative interest let the principal be more than the amount). Done 2026-12-07, not committed. 32.1 and 32.3 passed 2026-12-07 on pawn 41206 (one payment saved: 20.00 principal, balance $2,480.00, checked in the database). 32.2 found an older fault (since item 20, 3.37.8.0): typing a negative interest made the past-due check see $20.00 unpaid when nothing was past due ($0.00 less -20.00), so leaving Principal zeroed it with "$0.00 of interest is past due ... Put at least $0.00 in Interest". Fixed: `PastDueUnpaid` counts a negative interest as none paid, so with nothing past due there is no message and Save gives the negative-amount message. 32.2 passed on the 17:29 build (Interest ($20.00), Principal $120.00 kept, Save: "Interest and principal cannot be negative.") | Tested |
| 33 | (Pre-deploy review) A pawn amount of 0 gives a division-by-zero error | Low | Valid. A new pawn with 0 typed in the amount, then Tab, showed a floating-point error (the $5 minimum interest is turned into a rate by dividing by the amount); "..." > the rate from the interest did the same. Fix: no amount, no interest; the rate menu does nothing without an amount. Checked while here (the user's rule): a pawn redeemed the next day, or the same day, costs the principal plus the first period's whole interest, with either period setting; 3 cases added to `RunPawnPeriodTests.ps1` (885,720 checks pass). Done 2026-12-07, not committed. 33.4 passed 2026-12-07 on pawn 41206 (made today, $20.00 principal paid): "Interest Required to Redeem Today: $250.00", so redeem = $2,480.00 + $250.00. 33.1–33.3 passed 2026-12-07 | Tested |
| 34 | (Pre-deploy review) Wording | Low | The layaway screen said "Please enter purchase amount." in a plain Windows box; Close Layaway said "This Layaway is already close.". Fix: "Please enter the layaway amount." / "Please enter the purchase amount." / "This layaway is already closed.", in PawnPro's own dialogs, also the layaway payment screen's two messages. Done 2026-12-07, not committed. 34.1–34.3 passed 2026-12-07 | Tested |
| 35 | (Pre-deploy review) A closed pawn accepts payments | Medium | Valid, and older than this review. A closed layaway refused payment changes ("Re-open the layaway first"), but a closed pawn (redeemed, defaulted or voided) let the clerk add, edit and delete payments, changing the balance the close had already settled. The user decided 2026-12-07: a closed pawn refuses them. Fix: the Clients screen's payment Add, Edit (also a double-click on a payment) and Delete refuse on a closed pawn: "This pawn is closed, so its payments cannot be added or changed. Reactivate the pawn first." (or "... deleted ..."). The closed layaway's two messages now use PawnPro's dialog too. Done 2026-12-07, not committed. 35.1–35.5 passed 2026-12-07 on the Perez copy (AARON MONTALVO: pawn 41207 redeemed, pawn 41206 active, layaway 3 closed) | Tested |
| 36 | (User request) Layaway numbers start at 5000, with random gaps | Low | The user asked 2026-12-07 for layaway numbers to work like sale tickets (4000 + a random 1-9 per sale): they counted 1, 2, 3, ..., so two receipts showed how many layaways the store had made. New layaways now start after 4999 (the first is 5000-5008) and each adds a random 1-9; older layaways keep their numbers (stores: Perez 1-5, AJ 1-5, the rest none). Pawn and purchase numbers unchanged (+1). The number shown on the new layaway screen is the one saved, unless another PC saved a layaway at or past it meanwhile (then the next one, with the existing "Saved as ticket ..." message); a typed number works as before. No schema change: the counter (TABLE_KEYS LayawayTicketNo) is moved up by the code. Done 2026-12-07, not committed. 36.1-36.4 passed 2026-12-07 on the Perez copy (the user's IDE build): layaways 5000 and 5006 (TRANSACTION_NO 41957, 41958), the next pawn 41209; 36.5 found item 37, then passed with it 2026-12-07: both deleted, the counter stays at 5006, so the next layaway is above it | Tested |
| 37 | (Found in 36.5) The Layaway tab's Delete button did nothing | Low | Valid, and older than this review: the button was never connected to any code (nor in the old ASA version). Fix: it runs Delete Transaction, as on the Pawn and Purchase tabs. A layaway's items are its own rows (typed on the layaway, not taken from stock), so they and its payments go with it, and the database logs the deletion; a paid-off layaway counts as sold, so a reason is asked. Done 2026-12-07, not committed. 37.1-37.3 passed 2026-12-07 on the Perez copy (EXE 18:08): layaways 5000 and 5006 deleted with their items, both logged in TRANSACTIONS_DELETED; layaways 1-5 untouched | Tested |

## Item 3 fix (agreed 2026-12-04)

**Cause.** Interest counts months as days ÷ 30.44 (`MonthsBetween`), while the due date uses calendar months. Checked over every pawn date in 2026, 13 months each: a new month is charged late on 2.3% of days and **early on 0.4%**.

**Rule.** One function decides when each period starts, from the store setting:

| Setting | New period starts | Pawn Feb 1 | Pawn Jan 31 |
|---|---|---|---|
| **D**, every 30 days (default, Florida counts per 30-day period) | pawn date + 30, + 60, + 90... | Mar 3, Apr 2, May 2 | Mar 2, Apr 1, May 1 |
| **M**, same day each month | always counted from the pawn date | Mar 1, Apr 1, May 1 | Feb 28, Mar 31, Apr 30 |

The first period is charged on the pawn date, as today. A new period starts **on** its date.

**Used by:** interest owed (`GetCurrentInterestBalance`), next due date and past due (`GetInterestAndNextPaymentInfo`), the payment's period number (`GetPawnPeriod`, which drifts for the 29th–31st today), "Next payment due" on the payment receipt (`TDMReports.CalcPaymentDueDate`, months only today), and the interest balance in EnterTransactions (`MonthsBetween`). Report01 and Report02 follow through the engine.

**New setting on screen.** Store Settings > Pawn Defaults:

```
Pawn periods
 (•) Every 30 days (recommended)
     A new period, and its interest, starts every 30 days from the pawn date.
     Florida pawn law counts charges per 30-day period.
 ( ) Same day each month
     A new period starts on the pawn's day each month (Feb 1, Mar 1, Apr 1...).
     February periods are shorter than 30 days.
```

Saving a different value asks first: "This changes the due dates and interest of all open pawns. Change it?"

**Before the update reaches a store:** check its D/M value (one query) and tell it that due dates on open pawns may move by a day or two. D stores: dates move a little earlier (today's month is 30.44 days, so about 2–3 days after 6 months).

**Checked 2026-12-04:** AJ and Perez Cash are both **D**. On the AJ copy, as of 12/04/2026, 22 of the 117 open pawns show one more period of interest than before (about $758 in all, never more than one period); ticket 14805's next date moves from 12/15 to 12/12.

**Done (2026-12-04).** The rule and the engine moved to `uPawnPeriods.pas` (no database, so the test can run it); `TDM.GetCurrentInterestBalance` / `GetInterestAndNextPaymentInfo` / `GetPawnPeriod` / `CalcPawnDefaultDate` now call it. The D/M constants moved there from PawnGlobal. Store Settings has the Pawn Periods choice with the confirm; other PCs of the store pick a change up when they restart PawnPro.

**Receipt due date (decided while building).** The payment screen's date ("On ..., another $X will be added") is when the next period's interest is *added*. The receipt's "Due Date" / "Next payment due" is when the customer must pay: the end of the first period the interest paid does not cover (`TDM.GetPawnDueDate`, as of the receipt's payment). For a customer who pays one period at a time, on the day or a few days early or late, that is the pawn's day one period later, which is what the old receipt printed; it now also follows the D/M setting and moves later when interest is prepaid. Before, a payment made before the pawn's day of the month already showed a month later and one made after it did not, and prepaid interest was ignored.

**Automated test:** a test program in `Tools\Tests` checks the interest and dates for exact cases (both settings, the 29th–31st, Feb 29 2028, payments in the middle of a period, principal paid down). Run after every change to the interest code.

## Item 4 fix (agreed 2026-12-04)

Pawn and purchase share one counter (`TABLE_KEYS` PAWN); layaway has its own. Sales tickets already work this way.

- **Clerk left the suggested number:** at Save, inside the save transaction, PawnPro takes the next number from the counter (one `UPDATE ... RETURNING`, which also locks the counter until the save commits, so two PCs can never get the same one). If it differs from the number on screen, it tells the clerk: "Saved as ticket 1236 (1235 was just used on another PC)."
- **Clerk typed a number** (a pre-printed form, for example): PawnPro keeps it, but refuses to save if another transaction on the same counter already has it. The existing warnings for a lower number stay.
- **Editing an existing transaction:** the check runs only when the number is changed, so old duplicates already in the data don't block edits.
- **A failed save** rolls back, so no number is used up and saving again works.

**Done (2026-12-04).** `TDM.AssignNewTicketNo` / `TakeNextTicketNo` / `TicketNoChangeAllowed` / `TicketNoUsed`, used by the pawn screen (also New Pawn with Items), Purchase and Layaway. Purchase and Layaway saves now run in one database transaction, as the pawn save already did. Details:

- Taking the next number skips numbers already used (e.g. typed by hand earlier), so a counter that was set back can't hand out a duplicate.
- A typed number moves the counter **up** to it, never down. The pawn screen's "lower than the previous one" warning and "Update Ticket Number?" question are unchanged (answering Yes still sets the counter back, as before). Purchase and Layaway used to set the counter to whatever was saved, even a lower number; now they only move it up.
- A blank ticket number gets the next free number. A non-numeric typed number (Perez Cash has 166 old ones like `GA./&F00000`) is checked for duplicates but doesn't move the counter.
- Existing duplicates are left alone: 193 numbers on the Perez Cash copy (one used 67 times), 2 on AJ. Checking a number reads all transactions (no index): about 20 ms on Perez Cash's 38,748.
- If two PCs press Save at the very same moment, the second one waits for the first or gets a database "conflict" message; pressing Save again then works and gets the next number.

## Item 18 fix (added 2026-12-04)

On a new payment (the payment screen's split):

- **Principal never goes below zero.** The split gives interest first what is past due (as now), then principal up to the balance; whatever is left above the balance is interest, up to the interest required to redeem today. So paying the full redeem amount saves the interest as interest and leaves the balance at 0.
- **More than the redeem amount:** the payment screen says so ("$X is more than the $Y needed to redeem") and does not save until the amount is corrected.
- **A typed split:** Save refuses a principal larger than the balance (it would leave a negative balance, like AJ ticket 14824).
- Editing an old payment keeps working as now (no automatic split).

Done 2026-12-04 in `EnterPayment.pas`: the split (also the Split Payment button) and the two Save checks, which apply to a new payment only. The redeem amount is the pawn's principal plus "Interest Required to Redeem Today" (prepaid interest is not refunded, so it counts as 0). The "Interest + Principal must equal the Amount" check now compares exact money amounts and uses the PawnPro message box.

## Item 19 fix (added 2026-12-04)

- **Clients screen, Pawn Transactions, I. Balance:** for an active pawn, the interest needed to redeem today, from the same calculation as the message under Payments / Items and as Report02. Blank for a closed pawn. Prepaid interest shows in brackets, as now. Worked out once per pawn when the list loads and again after a payment is saved or deleted.
- **Pawn screen (Edit), "Insterest Balance" box:** the same figure, read-only; label spelled "Interest Balance".
  - Found while building: on a **new** pawn this box is an input. It holds the first month's interest, and the "..." menu next to Interest % reads it to work out the rate. So a new pawn works exactly as before; only **editing an existing pawn** shows the live figure, and there the "..." menu is greyed out (it would read the old stored number, which is no longer shown). The rate of an existing pawn can still be changed by typing it.
- **Done 2026-12-04:** calculated field `cInterestToRedeem` on `DM.qryTransactions` (`TDM.InterestToRedeemToday`, the same as the message: as of today or a later-dated payment). Kept per pawn and worked out again when its payments change (`RebuildPawnBalances`), its date / loan / rate change, the customer is opened again, the day changes, or the pawn-period setting changes. Only the rows on screen are worked out (Perez Cash's largest customer has 184 open pawns).
- **Not changed:** the Payments tab's I. Balance column (each payment's own record, from when it was saved), and the stored `TRANSACTIONS.INTEREST_BALANCE` (still written, no schema change). The Late-payment report (Report01) still reads the stored column; that is part of its planned rework, not this item.

## Item 20 fix (added 2026-12-05)

- **Period column:** linked to the payment's period number (`cPeriodNo`, from `uPawnPeriods`, the same as the interest), in `SearchClient.dfm`.
- **A new payment's I. Balance:** "Interest Required to Redeem Today" less the interest paid; below 0 means interest paid ahead. It is set when the interest is typed and again at Save, so the Split Payment button gets it too (`EnterPayment.pas`).
- **No principal while interest past due is left unpaid:** the same rule, now checked against the past due directly, and now **explained** (the user's request in test 20.5). Leaving a typed principal sets it back to 0.00 with a message: how much interest is past due, how much this payment puts in interest, and "Put at least $X in Interest, or press Split Payment". No message when leaving through Cancel or Split Payment (a message box there would swallow the button's click; the split fixes it anyway). Save checks the same rule, so Alt+S (which saves without leaving the box) can't get round it; Save first takes what is typed on screen.
- **Unchanged:** Payments already saved keep their old I. Balance: it is only that payment's record, the interest owed is always worked out from the payments, and it reaches the pawn list's I. Balance no more (item 19).

## Item 21 fix (added 2026-12-05)

- `uPawnPeriods.PawnInterestAndNextPayment`: "another $X" is now the next period's whole interest, on the principal at its start. The message reads "Interest Required to Redeem Today $A. On D, another $X": on D the interest to redeem is A + X, also when interest was paid ahead (A below 0) or a past-due period is partly paid.
- Nothing else read this figure except the payment screen's "nothing left to pay" check (past due 0 and next 0), which now stops only when no principal is left.
- `Tools\Tests\PawnPeriodTests.dpr`: the 'prepaid' and 14805 expectations corrected ($10, $690), two new cases (14912; part of a period paid ahead). 885,705 checks pass.

## Item 22 fix (added 2026-12-05)

- `VSample.pas` (`LoadListOfResolution`): the resolution list shows only the formats PawnPro can turn into a picture: RGB24, YUY2/YUYV/YUNV and I420/YV12/IYUV. MJPG is no longer listed. This camera (Brio 101) still offers high sizes in YUY2, up to 1920 × 1080; the preview is slower there, which is fine for photos.
- `CapturePicFromCamera.pas`: the chosen resolution is saved by its name (e.g. "1920*1080  (YUY2)", `PawnPro.ini [SELECTED_CAMERA_RES]`) and applied when the camera opens. It was saved by its place in the list and only shown in the box. A number saved by an older version is ignored once (the box starts empty, the camera at its default size).
- Take Picture refuses a frame that couldn't be read ("The camera picture can't be read in this resolution. Choose another resolution, then take the picture again.") instead of saving it. That can still happen if a camera's default format is one PawnPro can't read; the picture then says "This camera picture can't be read. Choose another resolution." (`VFrames.pas`, `LastFrameUnreadable`).
- Not done: making MJPG frames readable. More code, and the cause isn't confirmed. Only worth it if YUY2 at high sizes turns out too slow.

## Item 23 fix (added 2026-12-05)

- `EnterPawnStoneInfo.dfm`: the stone screen's seven data controls no longer name `frmEnterItems.dsStones`. `FormShow` links them to the caller's stones (`StonesSource`), as it already did. The design-time link was resolved while the screen was still loading: it filled the weight box, and the box's change handler ran before `StonesSource` was set. So it crashed whenever the selected stone had a weight. From Receive Stock no screen is named frmEnterItems, so the link never resolved there.
- `EnterPawnStoneInfo.pas` (`UpdateWeightUnitState`): returns at once while `StonesSource` is not set, so linking the controls again in the IDE can't bring the crash back.
- Checked with a console test (the real stone screen, a stand-in item screen). Before: it failed to open on a stone with weight 0.02. After: it opens with the weight shown and the stone ready to edit, also for a blank weight.

## Item 24 fix (added 2026-12-05)

- `PawnDM.pas`: new `TDM.SaveStoneChanges`. The pawn item screen's stone save from item 10, moved here unchanged: one database transaction, all or none, the result checked, and "A stone was changed or deleted on another computer while this item was open. Cancel and open the item again." when a stone is no longer there.
- `Entertems.pas` (pawn / purchase item screen): calls it instead of its own copy. No change in behaviour.
- `EnterRcvItem.pas` (Receive Stock's item screen): calls it too, so it gets the same message and the same all-or-none save. Save again after a failure no longer posts the item a second time (it was already saved), so the technical error is gone.

## Item 25 fix (added 2026-12-07)

- `ItemPictures.pas` (`AdEditPicture`): in FILE mode the picture is saved only as a file (`SaveImageProc`); its database row keeps no picture data, and a retake drops the old copy. DATABASE mode is unchanged.
- `PawnDM.pas` (`ExportAllImagesToFolder`): exports only rows that hold picture data, and never overwrites a picture already on disk ("n already on disk, left as they were.").
- Not done: clearing the copies already in store databases. That belongs to the disk-only image plan (`Docs/DiskOnlyImageMigrationPlan.md`), after a check that each file is on disk.

## Item 26 fix (added 2026-12-07)

- `LeadsOnlineSoapExport.pas`: the send lets the window respond before each ticket (so Cancel and the progress show from the start), before a ticket's photos, and after each photo, so a Cancel click stops it between photos. Photos not tried count as failed, as before.
- While sending, the grid takes no clicks (a click on another row would move the row the result is written to), and View Sent Tickets and Notify that no Transactions are greyed out (they open other screens).
- At the user's request: while sending, the Close button shows the Cancel icon (red), not the exit door; back to the door when the send ends.

## Pre-deploy review fixes (added 2026-12-07)

After all 26 items were tested and committed (65803c7), the user asked for a full review of the application, process by process, before deploying. Findings 27–34 above; the user agreed to fix all but 28, which waits for the store. No schema change. Version **3.37.8.1** (a fix on top of 3.37.8.0).

- **27, Delete Client** (`SearchClient.pas`, `btnClientDeleteClick`): counts the client's transactions first. Their ID photos are deleted through the image storage in use (`DeleteImageProc`: the file in FILE mode, the row in DATABASE mode), then their rows, in one database transaction with the client.
- **29, layaway balances** (`PawnDM.pas`, `RecalcLayawayPBalance`): rebuilt from all the payments, like `RebuildPawnBalances` for pawns. Called by the layaway payment screen (instead of copying that payment's balance to the layaway), by Delete payment on the Layaway tab (now in one transaction with the delete, like pawns), and by the layaway screen when an existing layaway is saved.
- **30, 31, half-saved records** (`TDM.ReloadAfterRollback`; `EnterTransactions`, `EnterPayment`, `PaymentLayaway`, `EnterLayaway`; the reopen / cancel / close layaway routines in `PawnDM`). The rule on every save: if the record's own Post failed, it is still on screen as typed (Save again, or Cancel); if it was posted and a later step failed, the rollback undid it, so the ticket is reloaded from the database, the message says it was not saved, and the screen closes. A routine called inside a caller's transaction leaves the reload to the caller.
- **32, 33, 34**: checks and wording only.
- **35, closed pawn payments** (`SearchClient.pas`, `IsClosedPawnSelected`): checked in `AddEditPayments` (Add, Edit, double-click) and `btnPayDeleteClick`, next to the existing closed-layaway check. Purchases are not affected (they stay active). Redeeming is unchanged: the payment is entered while the pawn is active, then the pawn is closed.
- **36, layaway numbers** (`PawnGlobal.pas` `LayawayTicketStartAfter` = 4999 / `LayawayTicketMaxStep` = 9; `PawnDM.pas` `NextTicketNoSQL`, `GetNextTicketNo`, `TakeNextTicketNo`): the new-layaway screen draws the number when it opens (`MAXVALUE(LAST_KEY, 4999) + 1..9`); at Save, `TakeNextTicketNo(Key, Wanted)` claims that number when the counter is still below it and it is unused, otherwise steps again. Pawns pass their shown number too, which is what +1 gave anyway.
- **37, layaway Delete** (`SearchClient.dfm`): `btnDeleteLayaway.OnClick = btnTranDeleteClick`.

## Small fixes found during testing (2026-12-05)

- Late payments report (Report01): the title said "Pawns with Payments 1 **Months** Late"; it now says "1 Month Late" (2 and up unchanged). `Report01.pas`, seen in test 3.12.
- Pawn list screen (Report02): the Pawns / Payments choice sat under the date range with no title, so it looked like part of that option (it applies to Active Pawns too). The user gave it a bold "Report to Print" heading and a wider box; its two options use the same font size as the options above. `Report02.dfm`.
- Clients screen, at the user's request: a search by ticket number now goes to that ticket, opening the tab for its type (pawn, purchase or layaway) and selecting its row. Before, it showed the first row of whatever tab was open, so a customer with many tickets meant looking for it again. For the customer the search selects. A pawn and a layaway can share a number (separate counters): then the newest. `SearchClient.pas`, `GoToSearchedTicket`. Tests: on the Perez copy, customer HADASA VEITIA (149 tickets) -- search 24047 (pawn, far down the list): the Pawn tab, that row selected, its items shown; with the Pawn tab open, search 26587 (purchase): the Purchase tab opens on it; search 4 (layaway): the Layaway tab on ticket 4; a search by name only: as before (first row). The user reported it working 2026-12-05 (on an EXE built from the IDE).
- LeadsOnline export screen (seen in test 8.1, 2026-12-07): the Result column was 100 px wide, so it showed "Photos pendin" and hid the count. Now 135 px, taken from Detail (339 to 304; Detail is cut off anyway). `LeadsOnlineSoapExport.dfm`. Test: the export screen shows "Photos pending (1)" / "(2)" in full.
- Clients screen, at the user's decision (2026-12-07): the pawn list's **Next Int. to pay** column is gone, with everything behind it. It was blank in every version: the line that filled it was commented out in the first commit. Removed: the grid column (`SearchClient.dfm`), the calculated field `cPawnNextMinPayment` (`PawnDM`), its entry in the police forms' data pipeline `DBPTransaction` (no form printed it; the later fields' positions moved down by one), and `qryInvItemsAfterScroll`. That handler copied the blank field into the two "Interest Owed Today ..." messages whenever the selected item changed, so clicking an item on the Items tab used to blank the message; the message now stays. `GetPawnPaymentUserMessageAboutBalancesAndDueDate` stays: it writes that message. Tests: (a) the pawn list goes Maturity, I. Balance, Comment; (b) on an open pawn, the message under the lists stays when you click between its items on the Items tab; (c) a customer with no pawns, or the Purchase tab: no message; (d) print a police form for a pawn (whichever the page printer uses): prints as before.

## Tests to run after the fixes

Use a test database, not a store's. Write down what you see next to each step.

**Build under test: 3.37.8.0** (built 2026-12-04, all agreed fixes: 1–5, 7–10, 12, 14, 15, 17–19; rebuilt 2026-12-05 with items 20–24, and 2026-12-07 with items 25, 26 and the small fixes, same version; last build 2026-12-07 12:54, msbuild + UPX, Check-Version passed). **3.37.8.1** (built 2026-12-07 14:41, rebuilt 17:29 with the 32.2 fix and 17:47 with item 35, same version, msbuild + UPX, Check-Version passed) adds the pre-deploy review fixes, items 27 and 29–37 (rebuilt 18:08 with 36 and 37, msbuild + UPX, Check-Version passed). Its first start on each test copy brings the database to schema version 18 (test 5.9).

### Item 1: deleting an item keeps the customer's ID photo

Test database only. Queries run in isql: `"C:\Program Files\Firebird\Firebird_5_0\isql.exe" -user SYSDBA -password <password> 127.0.0.1/3050:PAWNDATA`

1.1 Find items whose number is the same as a customer's who has an ID photo. Pick one row; **N** = its CUST_NO:

```sql
SELECT C.CUST_NO, C.CUST_LAST, C.CUST_FIRST, I.INV_ITEM_BARCODE, T.TRAN_TICKET_NO, T.TRAN_TYPE,
       O.CUST_LAST AS OWNER_LAST, O.CUST_FIRST AS OWNER_FIRST
FROM IMAGES_DATA D
JOIN CUSTOMER C ON C.CUST_NO = D.IMAG_REF_TO_ROW_NO
JOIN INVENTORY_ITEMS I ON I.INV_ITEM_NO = C.CUST_NO
JOIN TRANSACTIONS T ON T.TRANSACTION_NO = I.TRANSACTION_NO
JOIN CUSTOMER O ON O.CUST_NO = T.CUST_NO
WHERE D.IMAGE_TYPE_NO = 1 AND I.SOLD_DATE IS NULL
ROWS 10;
```

Check query (used below; put the number in place of N):

```sql
SELECT IMAGE_TYPE_NO, COUNT(*) FROM IMAGES_DATA WHERE IMAG_REF_TO_ROW_NO = N GROUP BY IMAGE_TYPE_NO;
```

| Step | Do | Expected |
|---|---|---|
| 1.2 | Clients screen: open customer CUST_LAST, CUST_FIRST | The ID photo shows |
| 1.3 | Open the owner (OWNER_LAST, OWNER_FIRST), ticket TRAN_TICKET_NO on the tab TRAN_TYPE says (P = Pawn Transactions, U = Purchase Transactions, L = Layaway), the item with barcode INV_ITEM_BARCODE. If it has no picture, add one. Run the check query | Type 1 count 1, type 2 count 1 or more |
| 1.4 | Delete that item | Deleted, no error |
| 1.5 | Open the customer from 1.2 again | The ID photo still shows |
| 1.6 | Run the check query | Only type 1, count 1. No type 2 row (before the fix: no rows at all) |
| 1.7 | Receive Stock: receive one item; with it selected, click **Item Pictures** (item 17) and take a picture. Run the check query with its number (the barcode without the leading zeros). Remove the item from the receipt, run the query again | Removed, no error. Type 2 gone. A type 1 row, if there was one, is still there |
| 1.8 | Receive Stock: receive two items; add a picture to each with **Item Pictures**. Void the receipt. Run the check query for each | Voided, no error. Type 2 gone for both. Any type 1 row still there |

### Item 2: payments and the pawn balance (critical)

Progress: 2.1–2.22 all passed 2026-12-04 on the AJ copy (2.1–2.21 on ticket 14901, 2.22 on 14805).

2.0 Once, before testing (read-only), on the test database and on a copy of each store's database: list the pawns whose saved balance does not match "loan − principal paid". After the fix, such a pawn's balance changes to the worked-out value the next time one of its payments is saved or deleted. Expected: no rows on data made in PawnPro FB; any rows on migrated data, show Claude before going live.

```sql
SELECT T.TRANSACTION_NO, T.TRAN_TICKET_NO, T.TRAN_STATUS, T.TRAN_PAWN_AMOUNT, T.PRINC_BALANCE,
       T.TRAN_PAWN_AMOUNT - COALESCE(SUM(P.PAY_PRINCIPAL), 0) AS FROM_PAYMENTS
FROM TRANSACTIONS T LEFT JOIN PAYMENTS P ON P.TRANSACTION_NO = T.TRANSACTION_NO
WHERE T.TRAN_TYPE = 'P'
GROUP BY T.TRANSACTION_NO, T.TRAN_TICKET_NO, T.TRAN_STATUS, T.TRAN_PAWN_AMOUNT, T.PRINC_BALANCE
HAVING ABS(COALESCE(T.PRINC_BALANCE, 0) - (T.TRAN_PAWN_AMOUNT - COALESCE(SUM(P.PAY_PRINCIPAL), 0))) >= 0.005;
```

**Setup:** Clients screen, any customer: a new pawn dated **12/01/2026**, loan **$100.00**, one item. Write down its interest % (**r**).
- Adding a payment: type the date and the Amount, then Tab. Interest fills in as 0.00 and Principal as the amount (nothing is past due in the first month).
- Editing a payment: type the Amount and the Principal yourself.
- Where to look: the pawn's **Princ. Balance** column, and each payment's **P. Balance** column.

| Step | Do | Payments' P. Balance | Pawn's Princ. Balance |
|---|---|---|---|
| 2.1 | Add payment A: date 12/02/2026, amount 10.00 | A 90.00 | 90.00 |
| 2.2 | Add payment B: date 12/03/2026, amount 20.00 | A 90.00, B 70.00 | 70.00 |
| 2.3 | Edit A: change only the comment. Save | A 90.00, B 70.00 | **70.00** (before the fix: 90.00) |
| 2.4 | Edit A: date 12/01/2026. Save | A 90.00, B 70.00 | 70.00 |
| 2.5 | Edit B: Amount 25.00, Principal 25.00. Save | A 90.00, B 65.00 | 65.00 |
| 2.6 | Edit A: Amount 15.00, Principal 15.00. Save | A 85.00, B 60.00 | 60.00 |
| 2.7 | Delete A | B 75.00 | 75.00 |
| 2.8 | Delete B | none | 100.00 |
| 2.9 | Add payment C: date 12/04/2026, amount 5.00. Look at Princ Balance on the payment screen before saving | The screen shows 95.00. After Save: C 95.00 | 95.00 |
| 2.10 | Add payment D: date 12/04/2026, amount 10.00 | C 95.00, D 85.00 | 85.00 |
| 2.11 | Edit D: date 12/02/2026 (D is now older than C). Save | D 90.00, C 85.00 | 85.00 |
| 2.12 | Edit the pawn: loan 120.00. Save | D 110.00, C 105.00 | 105.00 |
| 2.13 | Edit the pawn: loan back to 100.00. Save | D 90.00, C 85.00 | 85.00 |
| 2.14 | Edit any payment: click in Princ Balance and try to type. Cancel | Grey, takes no typing | unchanged |
| 2.15 | Print the receipt of D, then of C | D shows 90.00, C shows 85.00 | |
| 2.16 | Report02 and the main screen grid: find this pawn | | 85.00 in both |
| 2.17 | Add payment E: date 12/04/2026, amount 85.00. Then redeem the pawn as usual | E 0.00 | 0.00. Redeem works as before |

The interest message on the Clients screen, after 2.3, 2.6, 2.7 and 2.11:
- **Interest Owed Today:** $0.00.
- **Interest Required to Redeem Today:** $100.00 × r the whole time (e.g. $10.00 at 10%). The first month's interest is on the full loan, because every payment came after the pawn date.
- **"On 01/01/2027, another $X will be added":** X = the pawn's balance × r. At 10%: after 2.3 $7.00, after 2.6 $6.00, after 2.7 $7.50, after 2.11 $8.50.

After 2.17 the payment screen may not open for this pawn: a fully paid pawn is treated as done. That is old behaviour, not part of this fix.

Regression, layaway (must work as before):

| Step | Do | Expected |
|---|---|---|
| 2.18 | New layaway with one item; note its total. Add a payment of 10.00, then one of 20.00 | Balance = total − 30.00 |
| 2.19 | Edit the 10.00 payment: comment only. Save | Balance unchanged |
| 2.20 | Delete the 20.00 payment | Balance = total − 10.00 |
| 2.21 | Pay exactly the balance | It offers to close the layaway. Close it: works as before |

**Real data (AJ copy, `DB\AJ\PAWNDATA.FDB`; the untouched original is `PAWNDATA_AsReceived_20261204.FDB`).** The 2.0 check found 4 open pawns whose payment balances the old bug got wrong: 14805 (loan $6,900, payments saved $4,500), 14824 (loan $1,000, $1,300 principal paid; the 11/14 payment repeats the 08/22 one), 14655 (saved $270, loan $300), 11596 (should be $405). The store must review them before the new version is installed at AJ.

| Step | Do | Expected |
|---|---|---|
| 2.22 | Open ticket 14805. Note the interest message (before: Owed Today $0.00, Required to Redeem ($110.00), on 12/15/2026 another $340.00). Add a payment of 1.00 dated today and Tab: the split shows Interest 0.00, Principal 1.00, because nothing is past due. Change it by hand to Interest 1.00, Principal 0.00. Save | Every payment's P. Balance becomes 6,900.00 and the pawn's Princ. Balance stays 6,900.00. The message becomes Owed Today $399.00, Required to Redeem $1,089.00, on 12/15/2026 another $399.00 (6 months x $690 = $4,140 accrued, $3,051 paid). **Since item 21: another $690.00**; the $399 was that bug. This is what AJ would see at its next payment on that ticket |

### Item 3: pawn periods, interest and due dates (critical)

Setup: a test database. Make pawns of **$100.00 at 10%** (easy to check: one period = $10.00), **backdated** with the pawn date below. **T** = today. Don't run the "same day each month" steps on the 29th–31st of a month.

Store Settings set to **Every 30 days**:

| Step | Pawn date | Expected today |
|---|---|---|
| 3.1 | T − 29 days | Interest owed $10.00 (1 period), past due $0.00, next due **T + 1** |
| 3.2 | T − 30 days | Interest owed $20.00 (2 periods), past due $10.00, next due **T + 30** |
| 3.3 | T − 59 days | $20.00, past due $10.00, next due **T + 1** |
| 3.4 | T − 60 days | $30.00, past due $20.00, next due **T + 30** |
| 3.5 | T − 45 days, then pay **$20.00**, all to interest (type Interest $20.00, Principal $0.00) | Owed $0.00, next due **T + 15**, $10.00 due then |
| 3.6 | T − 45 days, then pay **$70.00**: Interest $20.00, Principal $50.00 | Principal $50.00. Next period's interest **$5.00** |

Store Settings changed to **Same day each month** (it must ask before saving):

| Step | Pawn date | Expected today |
|---|---|---|
| 3.7 | Same day last month (e.g. today Mar 15 → Feb 15) | $20.00, past due $10.00, next due **same day next month** |
| 3.8 | Day after that (Feb 16) | $10.00, past due $0.00, next due **tomorrow** |
| 3.9 | Same day 2 months ago | $30.00, past due $20.00 |

For both settings:

| Step | Do | Expected |
|---|---|---|
| 3.10 | Print the payment receipt for 3.5 (Letter and 80 mm if you have both) | Due date **T + 45**: the $20 pays the first two periods, so the third (starting T + 15) must be paid by T + 45. The payment screen's "On T + 15" is when that third period's $10 is added |
| 3.11 | Look at the period number on the payments | Counts up with the periods above |
| 3.12 | Late payment report (Report01) and Report02 | Same amounts and late/not late as the payment screen |
| 3.13 | Store Settings: change the setting, then Cancel at the question | Nothing changes |
| 3.14 | Change it back to **Every 30 days** and save | 3.1–3.4 show the D results again |
| 3.15 | New pawn | Maturity date as before (30-day or month, by the setting) |
| 3.16 | AJ copy (setting D), ticket 14805, run before 12/12/2026 | The message says **On 12/12/2026**, another $399.00 (it said 12/15 in test 2.22). Interest to redeem still $1,089.00. **Since item 21: another $690.00** (the $399 was that bug) |
| 3.17 | Run `Tools\Tests\RunPawnPeriodTests.ps1` | `PASS` (it also runs after any later change to the interest code) |

### Item 4: ticket numbers (needs two PCs on the same database)

| Step | Do | Expected |
|---|---|---|
| 4.1 | One PC: new pawn, keep the suggested number, Save | Saved with that number, no message |
| 4.2 | Open **New Pawn** on PC 1 and PC 2 (both show the same number N). Save on PC 1, then on PC 2 | PC 1 saves N. PC 2 saves **N + 1** and says so |
| 4.3 | Same as 4.2, but a **purchase** on PC 2 | Purchase gets N + 1 (shared counter) |
| 4.4 | Same as 4.2 with two **layaways** | Second one gets the next layaway number |
| 4.5 | New pawn: type a number that **already exists** | Refused: "Ticket number N is already used. Please type another number, or put back S to get the next free one." Nothing saved; change the number and save works |
| 4.5b | Same, then put back the suggested number and Save | Saved with the next free number |
| 4.6 | New pawn: type a **higher**, unused number | Saved; the next suggested number follows it, as today |
| 4.7 | New pawn: type a **lower**, unused number | The existing "lower than the previous one" warning, as today |
| 4.8 | Edit an old pawn without changing its number (also one that shares its number with another old ticket, if the data has any) | Saves normally |
| 4.8b | Edit a pawn and change its number to another existing pawn's or purchase's number | Refused with the same message; Cancel leaves it unchanged |
| 4.9 | LeadsOnline export after 4.2–4.4 | Each ticket listed once, with its own number |

### Item 5: cents

| Step | Do | Expected |
|---|---|---|
| 5.1 | Pawn payment $10.30: type Interest $10.10, Principal $0.20 | Saves, no "must be equal" message |
| 5.2 | Pawn payments: $0.30 = $0.10 + $0.20; $100.07 = $33.33 + $66.74 | Both save |
| 5.3 | Pawn payment where the parts really don't add up ($10.30 = $10.10 + $0.10) | Still refused, as today |
| 5.4 | New layaway, one item **$19.99**, store tax 7% | Tax **$1.40**, total **$21.39** |
| 5.5 | Pay **$21.39** on it | Asks to close the layaway as paid in full. No "more than the balance" message |
| 5.6 | New layaway $19.99 again, pay **$21.40** | "You are paying more than the balance" (a real overpayment) |
| 5.7 | A layaway with tax saved unrounded, as before the update. Neither test copy has one (all their layaways are whole dollars), so make one: after 5.4, in Workbench run `UPDATE TRANSACTIONS SET TRAN_SALES_TAX = 1.3993, PRINC_BALANCE = 21.3893 WHERE TRAN_TYPE = 'L' AND TRAN_TICKET_NO = '<5.4's ticket>'` and commit; open the customer again and pay the balance shown (**$21.39**) | Asks to close as paid in full (no "more than the balance") |
| 5.9 | First start of the new version on each test copy | Starts normally; schema version 18 (`SELECT VALUE_INT FROM APP_STATE WHERE STATE_KEY = 'DB_SCHEMA_VERSION'`). The v18 step only rounds layaway amounts that aren't whole cents: none on either copy |
| 5.8 | Print the layaway receipt (Letter and 80 mm) for 5.4 | Same tax and total as the screen |

### Item 7: LeadsOnline sandbox leaves no history (test database only, never send test tickets to production)

| Step | Do | Expected |
|---|---|---|
| 7.1 | LeadsOnline Settings: tick Sandbox (the Perez Cash copy already is). Export a ticket with photos, then Refresh | Sandbox accepts it; the message at the end says **SANDBOX** ... nothing was saved here. After Refresh the ticket is **still on the export list** |
| 7.2 | Sent Tickets | Nothing new from 7.1 (the copy's 50 made-up test rows from September are still there) |
| 7.3 | Declare a no-activity day in sandbox | Declared; the message says SANDBOX. The list on the left gets no new row |
| 7.3b | After 7.1–7.3, count the history rows (I can run it): `SELECT COUNT(*) FROM LEADS_SOAP_SUBMISSION`, `LEADS_SOAP_IMAGE_SENT`, `LEADS_SOAP_NO_ACTIVITY` | Unchanged on the Perez Cash copy: 50, 43, 1 |
| 7.4 | Untick Sandbox (production) and open the export screen | The 7.1 ticket is on the list, ready for production. **Don't send it** |
| 7.5 | First real export at a store (production) | Sent tickets leave the list and show in Sent Tickets, as before |

### Item 8: LeadsOnline photos pending (sandbox, Perez Cash test copy)

Sandbox saves nothing (item 7), so here a ticket never becomes "sent" by itself. Steps 8.4, 8.7 and 8.9 make it look sent with one SQL statement in Workbench (commit after each), as it would be at a store. The statements are below the table; replace `<ticket>` with the test pawn's ticket number.

| Step | Do | Expected |
|---|---|---|
| 8.1 | LeadsOnline Settings: untick **Do not resend what the CSV export already sent** (corrected 2026-12-07: the copy has it ticked, and all 44 made-up "sent" tickets were in its CSV export, so they never showed). Export screen: date range 07/14/2026 – 08/15/2026, Refresh | 48 tickets. The 44 made-up "sent" ones (41152–41202) show as **Photos pending (1)** or **(2)**, detail "LeadsOnline already has this ticket. Only its photos will be sent."; the other 4 as never sent. The list loads as fast as before (about a second) |
| 8.2 | Tick only one of them, Send. Then tick the setting from 8.1 again | Only its photos are tried, not the ticket. The sandbox never had that ticket, so it should refuse them: **Failed**, "Ticket already sent — 0 image(s) sent, n failed" (n = its Photos pending number). With the setting ticked again, the 44 are hidden again |
| 8.3 | New pawn: 2 items, a photo of each, and an ID photo of the customer. Export it (sandbox) | Sent — 3 image(s) sent. After Refresh it is still listed with no outcome (nothing saved) |
| 8.4 | Workbench: run **SQL 8.4** below, commit. Refresh | **Photos pending (3)**; Item images 2, ID images 1 |
| 8.5 | Send it | **Photos sent** (green), "Ticket already sent — 3 image(s) sent". The ticket itself is not sent again. Still listed after Refresh (sandbox saves nothing; at a store it leaves the list) |
| 8.6 | Send it again and click **Cancel** right away | Stops between photos, no hang: Failed, "Ticket already sent — n image(s) sent, m failed" (photos not tried count as failed) |
| 8.7 | Workbench: run **SQL 8.7** (marks its 2 item photos as accepted), commit. Refresh | **Photos pending (1)**: the ID photo. Sending it uploads just that one |
| 8.8 | Take a **new** ID photo of the same customer. Refresh | Still **Photos pending (1)**, for the old ID photo: the new one belongs to the customer's later tickets |
| 8.9 | Workbench: run **SQL 8.9** (marks the ID photo as accepted), commit. Refresh | The ticket **leaves the list**: all its photos went |
| 8.10 | Take a new photo of one of its items. Refresh | Back as **Photos pending (1)**. Send: just that photo goes, on the right item |
| 8.11 | Unplug the network, send it | Failed after the usual wait; still Photos pending after reconnecting and Refresh |
| 8.12 | Clean up: run **SQL 8.12**, commit | The test pawn is back on the list as never sent |
| 8.13 | First real export at a store (production) | Tickets whose photos all go leave the list. A store with earlier web-service sends may see a few old tickets come back once as Photos pending |

```sql
-- SQL 8.4: mark the test pawn as accepted by LeadsOnline, with the key the app sends
INSERT INTO LEADS_SOAP_SUBMISSION (TRANSACTION_NO, TICKET_TYPE, TICKET_NUMBER, TICKET_DATETIME, ERROR_CODE)
SELECT TRANSACTION_NO, 'Pawn', TRAN_TICKET_NO,
       CAST(TRAN_DATE AS VARCHAR(10)) || 'T' ||
       SUBSTRING(CAST(COALESCE(TRAN_TIME, TIME '00:00:00') AS VARCHAR(13)) FROM 1 FOR 8),
       0
  FROM TRANSACTIONS
 WHERE TRAN_TYPE = 'P' AND TRAN_TICKET_NO = '<ticket>';

-- SQL 8.7: mark its item photos as accepted
INSERT INTO LEADS_SOAP_IMAGE_SENT (TRANSACTION_NO, IMAGES_DATA_NO, IMAGE_CATEGORY, ERROR_CODE)
SELECT I.TRANSACTION_NO, IM.IMAGES_DATA_NO, 'Item', 0
  FROM IMAGES_DATA IM
  JOIN INVENTORY_ITEMS I ON I.INV_ITEM_NO = IM.IMAG_REF_TO_ROW_NO
  JOIN TRANSACTIONS T ON T.TRANSACTION_NO = I.TRANSACTION_NO
 WHERE IM.IMAGE_TYPE_NO = 2 AND T.TRAN_TYPE = 'P' AND T.TRAN_TICKET_NO = '<ticket>';

-- SQL 8.9: mark the customer's ID photo(s) taken before the send as accepted
INSERT INTO LEADS_SOAP_IMAGE_SENT (TRANSACTION_NO, IMAGES_DATA_NO, IMAGE_CATEGORY, ERROR_CODE)
SELECT T.TRANSACTION_NO, IM.IMAGES_DATA_NO, 'CustomerID', 0
  FROM TRANSACTIONS T
  JOIN LEADS_SOAP_SUBMISSION S ON S.TRANSACTION_NO = T.TRANSACTION_NO
  JOIN IMAGES_DATA IM ON IM.IMAG_REF_TO_ROW_NO = T.CUST_NO AND IM.IMAGE_TYPE_NO = 1
                     AND IM.CREATED <= S.SUBMITTED_AT
 WHERE T.TRAN_TYPE = 'P' AND T.TRAN_TICKET_NO = '<ticket>';

-- SQL 8.12: clean up
DELETE FROM LEADS_SOAP_IMAGE_SENT
 WHERE TRANSACTION_NO = (SELECT TRANSACTION_NO FROM TRANSACTIONS WHERE TRAN_TYPE = 'P' AND TRAN_TICKET_NO = '<ticket>');
DELETE FROM LEADS_SOAP_SUBMISSION
 WHERE TRANSACTION_NO = (SELECT TRANSACTION_NO FROM TRANSACTIONS WHERE TRAN_TYPE = 'P' AND TRAN_TICKET_NO = '<ticket>');
```

### Item 9: backup through a local work folder

The work folder is `BackupWork` inside the database's folder: on this PC, with PawnPro.ini pointing at the AJ copy, `C:\ProjectsGIT\PawnProFB\DB\AJ\BackupWork`; at a store, `C:\DB\BackupWork`.

| Step | Do | Expected |
|---|---|---|
| 9.1 | Normal backup (Backup screen, then again by closing PawnPro with backup on) | Only `PawnPro_<date>.fbk.enc` in the backup folder, no `.fbk`. The work folder exists and is empty afterwards. View backup log shows the file in the backup folder |
| 9.2 | Decrypt that backup with PawnProDecrypt and restore it | Restores and opens |
| 9.3 | Backup folder on a USB drive with less free space than one backup | "Backup failed" message (could not copy the backup ... not enough space). **No** `.fbk`, `.enc` or `.tmp` left on the USB. The older backups are still there. Work folder empty |
| 9.4 | Unplug the USB drive during the copy (the "Backing up database" step, near its end) | "Backup failed" message. Work folder empty. Plug it back in: at most a `PawnPro_<date>.fbk.enc.tmp` on it (never a `.fbk`, never a half `.enc`); the next backup to that drive deletes it |
| 9.5 | Encryption failure: in a command prompt run `icacls "<work folder>" /deny %USERNAME%:(WD)` (not `(W)`: that also stops PawnPro from listing the folder, so it can't find the `.fbk` to delete), then back up. Afterwards `icacls "<work folder>" /remove:d %USERNAME%` | "Backup failed" message. Nothing new in the backup folder (no `.fbk`), old backups intact. The work folder has no `.fbk` left |
| 9.6 | Backup folder that doesn't exist (unplug the USB, then close PawnPro with backup on) | "The backup did not complete: The backup folder ... was not found. Check that the backup drive is connected." PawnPro still closes |
| 9.7 | On a PC installed like a store (Firebird as a service) | 9.1 works: Firebird can write to `C:\DB\BackupWork` and PawnPro can read and delete there |
| 9.8 | Eight backups in a row | Only the 7 newest `.enc` files stay, as today |
| 9.9 | End PawnPro in Task Manager while "Backing up database" shows. Start it and back up again | The new backup works; the work folder is empty afterwards (the old leftovers are gone) |

### Item 10: stones

Perez Cash copy (PawnPro.ini `database=` back to `PAWNDATA`). Almost every stone there has a blank type, so any item with stones shows the bug. Pawn ticket **41195** (Zamora del Rosario) has an item with two stones, both with a blank type.

| Step | Do | Expected |
|---|---|---|
| 10.1 | Clients screen, ticket 41195, edit the item. Edit the first stone: change its shape and color. Save, close, reopen the item | The new shape and color are there (before the fix they silently went back) |
| 10.2 | Fill in the type on the second stone (and weight / unit if blank). Save, reopen | Type there |
| 10.3 | Change the carat of the second stone, now complete. Save, reopen | New carat there |
| 10.4 | Clear a value (remove the type you added). Save, reopen | Type blank |
| 10.5 | Delete the first stone. Save, reopen | It's gone |
| 10.6 | Add a new stone to the item. Save, reopen | It's there |
| 10.7 | New item with two stones (one with a blank type) | Both saved |
| 10.8 | Another PC deleted the stone: open the item and edit a stone; in Workbench run `DELETE FROM STONES WHERE STONE_NO = <that stone>` and commit; press Save | Message: the stones could not be saved, "A stone was changed or deleted on another computer while this item was open. Cancel and open the item again." The screen stays open. Cancel; reopen: the item's own changes were saved, that stone is gone |
| 10.9 | Receive Stock: 10.1–10.5 on a received item (its own item screen, not changed) | Same results |

### Item 12: camera

| Step | Do | Expected |
|---|---|---|
| 12.1 | Take a customer ID photo and an item photo | Works as before |
| 12.2 | Open and close the camera 20 times in a row | No error; PawnPro stays responsive |
| 12.3 | Change the camera resolution, then take a photo | Works as before |
| 12.4 | Unplug the camera, then open it | A message that the camera isn't available. PawnPro keeps running |
| 12.5 | With the camera picture showing, unplug the camera, then change the resolution (or open the camera settings) | The picture stops; no crash. Plug it back in, close and open the camera: works |

### Item 14: closing while the gold price loads

| Step | Do | Expected |
|---|---|---|
| 14.1 | Start PawnPro and close it right away, while the gold price still says "Loading price..." | PawnPro closes within a few seconds, with no error, and PawnProFB.exe is gone from Task Manager (Details tab) |
| 14.2 | Start PawnPro, wait for the gold price to show, then close it | Closes normally; PawnProFB.exe is gone from Task Manager |

### Item 15: price tag buttons hidden

| Step | Do | Expected |
|---|---|---|
| 15.1 | Open the Items screen; open and close the sale drawer; resize the window | No Print Labels or Print One Label buttons anywhere; no empty gap where they were |

### Item 17: Item Pictures on the Items screen

| Step | Do | Expected |
|---|---|---|
| 17.1 | Open the Items screen | An **Item Pictures** button at the bottom right of the item list. Open and close the sale drawer, resize the window: it stays at the right edge |
| 17.2 | Select a received stock item (no ticket), click Item Pictures, take a picture | Saved; its name is `ITEM_<6-digit item no>_01` |
| 17.3 | Close and open Item Pictures again on the same item | The picture is there |
| 17.4 | Select a pawned item, click Item Pictures | Shows the same pictures as Item Pictures on the Clients screen for that item. A new one is named `<ticket>_<item's place on the ticket>_<nn>`, as there |
| 17.4b | Receive Stock: Add an item, Save. With the new item still selected, click **Item Pictures**, take a picture. Close, select another item and back | The picture is on the right item. The button is greyed out on a removed (grey) line and on an empty receipt |
| 17.5 | Export to police (test database / sandbox only) | A picture of a stock item is never offered or sent |
| 17.6 | FILE image mode with no image folder set (test PC only) | The button is greyed out, as on the Clients screen |

### Item 18: redeem payment splits interest first

New pawn dated today − 3 days, loan $100.00, 10% (first month's interest $10.00).

| Step | Do | Expected |
|---|---|---|
| 18.1 | Add a payment of 50.00 | Interest 0.00, Principal 50.00, P. Balance 50.00 (as now) |
| 18.2 | Add a payment of 60.00 (balance 50 + interest to redeem 10) | Interest 10.00, Principal 50.00, P. Balance 0.00 |
| 18.3 | On another new $100 pawn, add a payment of 120.00 | Message: 120.00 is more than the 110.00 needed to redeem. Not saved until corrected |
| 18.4 | On that pawn, type Amount 105.00, Interest 0.00, Principal 105.00. Save | Refused: principal larger than the balance |
| 18.5 | A third new pawn of $100.00 at 10%, dated **today − 65 days** (every 30 days: 3 periods, $30.00 to redeem, $20.00 past due). Pay **15.00**, less than what is past due | Interest 15.00, Principal 0.00 (as now). Then delete this payment |
| 18.6 | On that pawn, pay **130.00** (the redeem amount) | Interest 30.00, Principal 100.00, P. Balance 0.00 |
| 18.7 | Redeem the pawns from 18.2 and 18.6 as usual | Works as before |

### Item 19: pawn list shows the interest owed now

AJ copy, RODRIGUEZ, DEBORAH (ticket 14805), unless said otherwise.

| Step | Do | Expected |
|---|---|---|
| 19.1 | Search ticket 14805, select the pawn | I. Balance on the pawn list equals "Interest Required to Redeem Today" in the message ($1,089.00 if run before 12/15/2026) |
| 19.2 | Look at her closed pawns (14771, 14734, 14711, 14687) | I. Balance is blank |
| 19.3 | Add a payment of 10.00 on 14805, Interest 10.00, Principal 0.00. Save | I. Balance goes down by 10.00 straight away and still equals the message |
| 19.4 | Delete that payment | Back to the figure in 19.1 |
| 19.5 | Edit pawn 14805 | The "Interest Balance" box shows the same figure as the list, greyed (read-only); the "..." button next to Interest % is greyed. Cancel |
| 19.6 | New pawn dated today, loan $100.00, 10%. Add a payment of 20.00, Interest 20.00, Principal 0.00 | I. Balance ($10.00), the same as the message (one month due, two paid) |
| 19.7 | Report02 for that customer | Interest figures as before |
| 19.8 | New pawn: type a loan of 100.00, Tab | As before: the "Interest Balance" box shows the first month's interest and can be typed in; "..." > "Calculate interest base on..." works out the rate from it. Cancel |

### Item 20: Payments tab, Period and I. Balance

AJ copy. New pawn of $100.00 at 10% for each step unless said otherwise.

| Step | Do | Expected |
|---|---|---|
| 20.1 | Look at the payments of 14908 (and 14805) | The Period column shows a number on every payment, counting up with the periods |
| 20.2 | Pawn dated today − 35 days (2 periods started: $20.00 to redeem, $10.00 past due). Pay 20.00: Interest 20.00, Principal 0.00 | The payment's I. Balance is $0.00 (was ($10.00)); the message: redeem interest $0.00 |
| 20.3 | Pawn dated today. Pay 20.00, Interest 20.00, Principal 0.00 | I. Balance ($10.00): one period paid ahead |
| 20.4 | Pawn dated today − 65 days ($30.00 to redeem, $20.00 past due). Pay 60.00 (Split) | Interest 20.00, Principal 40.00 (principal not zeroed); I. Balance $10.00 |
| 20.5 | Pawn dated today − 65 days. Type Amount 50.00, Tab; then Interest 0.00 and Principal 50.00 | Principal goes back to 0.00 on leaving it ($20.00 past due unpaid), and Save asks Interest + Principal to equal the Amount, as before. Cancel |
| 20.6 | Pawn dated today − 35 days. Pay 120.00 (the redeem amount) | Interest 20.00, Principal 100.00, P. Balance 0.00, I. Balance $0.00 |
| 20.7 | Pawn from 20.5: Amount 50.00, Tab; Interest 0.00, Principal 50.00, **Tab** | Message: "$20.00 of interest is past due, and this payment puts $0.00 in interest ... Principal was set back to 0.00. Put at least $20.00 in Interest, or press Split Payment." Principal shows 0.00 |
| 20.8 | Same, but after typing Principal 50.00 **click Save** | The same message; nothing saved. Then type Interest 20.00, Principal 30.00, Save: saved |
| 20.9 | New payment on another past-due pawn: Interest 0.00, Principal 50.00, then **click Cancel** | No message; the screen closes, nothing saved |
| 20.10 | Same, but **click Split Payment** | No message; the split gives Interest = past due, the rest to principal |
| 20.11 | Same, but press **Alt+S** while still in the Principal box | Message (without "set back to 0.00"), nothing saved, cursor in Interest |

### Item 21: "another $X" in the interest message

| Step | Do | Expected |
|---|---|---|
| 21.1 | AJ ticket 14805 (setting every 30 days), before 12/12/2026 | Redeem $1,089.00, on 12/12/2026 another **$690.00** (was $399.00) |
| 21.2 | New pawn dated 10/01/2026, $100 at 10%. Pay 15.00 (all interest) | Owed $5.00, redeem $15.00, on 12/30/2026 another **$10.00** (was $5.00) |
| 21.3 | New pawn dated today, $100 at 10%. Pay 15.00: Interest 15.00, Principal 0.00 | Redeem ($5.00), on the next date another **$10.00** (was $5.00) |
| 21.4 | 14907 (principal $40) and 14909 (one period paid ahead) | Unchanged: another $4.00 and another $10.00 |

### Item 22: camera resolutions

Same camera as item 12. Do 22.1 first: it is the first time the camera opens with this build.

| Step | Do | Expected |
|---|---|---|
| 22.1 | Open the camera (first time with this build) | Resolution box empty (the old saved number is ignored), label shows the camera's default size, picture live |
| 22.2 | Open the resolution list | No MJPG entries; YUY2 sizes (and any RGB24 / I420 / YV12) only |
| 22.3 | Choose the largest YUY2 size (1920*1080), take a picture, open it in Item Pictures | The label says 1920 x 1080; the photo is the live picture, full size, no error text |
| 22.4 | Close the camera and open it again | The box still shows 1920*1080 (YUY2) **and** the label says Video size 1920 x 1080 |
| 22.5 | Choose 640*480 (YUY2), close, open again | Box and label 640 x 480 |
| 22.6 | Item 12 again (12.1–12.5) on this build, 12.3 with a YUY2 size | As in item 12 |

### Item 23: stone Edit

On the EXE rebuilt 2026-12-05 18:45 (Perez copy, ticket 41195). Then go on with 10.8.

| Step | Do | Expected |
|---|---|---|
| 23.1 | Open the item, select a stone that has a weight, Edit | The stone screen opens with its weight; no error |
| 23.2 | Change its carat, Save the stone, Save the item, open the item again | The new carat is kept |
| 23.3 | With a stone that has a weight selected, Add | An empty stone screen opens; Save it: the stone is added |
| 23.4 | Receive Stock: Edit a stone that has a weight | Opens as before |

### Item 24: Receive Stock stone save

On the EXE rebuilt with item 24 (Perez copy).

| Step | Do | Expected |
|---|---|---|
| 24.1 | Receive Stock, item 062086 (its stone was deleted in 10.8): add two stones, Save; reopen, edit one, remove the other, Save; reopen | Every change kept |
| 24.2 | Edit the stone, Save the stone screen, don't Save the item. Tell me, and I delete that stone. Then Save | "The stones could not be saved: A stone was changed or deleted on another computer while this item was open. Cancel and open the item again." The screen stays open |
| 24.3 | Save again | The same message, no other error |
| 24.4 | Cancel, open the item again | The item's own changes kept, the stone gone |
| 24.5 | Pawn item screen (ticket 41195): edit a stone, Save, reopen | The change is kept (the shared save) |

### Item 25: pictures stored once

On the EXE rebuilt with item 25 (Perez copy, FILE mode).

| Step | Do | Expected |
|---|---|---|
| 25.1 | Take a new item picture (any item) | Shown in Item Pictures; the file is in the image folder; its database row has no picture data (I check) |
| 25.2 | Retake 41195_07_01 (FANCY W STONES, 062025), taken before the fix | The new picture shows; the file is the new one; the old database copy is gone (I check) |
| 25.3 | Customer Picture ID: take a picture | As 25.1 |
| 25.4 | Export Images > Extract Images to Folder (test PC only) | Not testable: the Migrate to Folder tab is disabled in every version since 2026-06-26. The guard is for when it is turned back on |

### Item 26: Cancel during a LeadsOnline send

On the EXE built 2026-12-07 11:42 (Perez copy, sandbox); 12:54 has it too.

| Step | Do | Expected |
|---|---|---|
| 26.1 | Tick one ticket, Submit | At once: the Close button reads **Cancel**, with the cancel icon; the progress bar and "Submitting 1 of 1 (ticket ...)" show. While it runs, the grid takes no clicks and Refresh, Check all, Clear all, View Sent Tickets and Notify that no Transactions are greyed out |
| 26.2 | Test 8.6: 41206 (Photos pending (3)), Submit, press Cancel right away | Stops between photos, no hang: "Cancelled after 1 of 1 ... 0 accepted, 1 failed"; the row: **Failed**, "Ticket already sent — n image(s) sent, m failed", n + m = 3 |
| 26.3 | After the run | The button reads Close again, with the exit door icon; the grid and the buttons work as before |
| 26.4 | Tick 3 or more tickets, Submit, Cancel while one is going | Stops after the ticket being sent: "Cancelled after k of n"; the tickets after it have no result |

### Items 27–37: pre-deploy review fixes

On 3.37.8.1, Perez copy. Some steps make a save fail on purpose: when you get there, tell me the ticket and I add a test trigger to the test copy that makes that one ticket's step fail, and I remove it after (each such step says which).

**Item 27, Delete Client**

| Step | Do | Expected |
|---|---|---|
| 27.1 | Select a client with tickets (e.g. HADASA VEITIA), Delete Client | "This client has N transaction(s), so the client cannot be deleted ..."; nothing deleted |
| 27.2 | Add a test client, Delete Client, answer No | Nothing happens |
| 27.3 | Same client: Customer Pictures, take an ID photo. Delete Client, Yes | The client is gone. I check: no ID photo row left for that client, and the photo file is gone from the image folder |
| 27.4 | Make a pawn for a new test client, then Delete Client | Refused, as 27.1. Delete the pawn (Delete Transaction), then Delete Client: deleted |

**Item 29, layaway balances.** A new layaway for a test client, $300.00 (total with tax = T), with an item.

| Step | Do | Expected |
|---|---|---|
| 29.1 | Pay 50.00, then 50.00, then 50.00 | P. Balance on the payments: T − 50, T − 100, T − 150; the layaway: T − 150 (as before) |
| 29.2 | Edit the **first** payment, No 1 (the **bottom** row: the grid lists the newest first) to 80.00 | Payments: T − 80, T − 130, T − 180; the layaway T − 180 (before: the first showed T − 180, the others unchanged). Editing the newest payment proves nothing: its balance was always right |
| 29.3 | Print Payment Receipt | On a layaway this prints the whole layaway receipt, not one payment's. Letter: every payment with its own balance (T − 80, T − 130, T − 180) and the balance T − 180. 80 mm: the payments' amounts, Total paid and the balance |
| 29.4 | Delete the second payment | Payments: T − 80, T − 130; the layaway T − 130 |
| 29.5 | Edit the layaway: amount 400.00, Save | Every payment's balance and the layaway's go up by the new total less T |
| 29.6 | Pay exactly the balance | "Layaway Paid in Full"; Close & Release: closed, balance $0.00, as before |

**Item 30, half-saved records**

| Step | Do | Expected |
|---|---|---|
| 30.1 | Layaway: Add payment, type 25.00, close the screen with the title-bar **X**. Click another layaway, then back | No new payment (before, it could be saved by itself) |
| 30.2 | *Trigger: updates of this layaway fail.* Add a payment of 10.00, Save | "The payment was not saved: ... Please enter it again."; the screen closes; no new payment, the balance unchanged (I check the database too) |
| 30.3 | Same trigger: Close Layaway, pay off the balance | An error; the layaway still open with its balance; no payoff payment (I check). I remove the trigger |
| 30.4 | *Trigger: new payments of this layaway fail.* Add a payment of 10.00, Save | An error, but the screen stays open with 10.00 in it; Cancel: no payment. I remove the trigger |
| 30.5 | *Trigger: updates of this pawn fail.* Pawn payment of 10.00, Save | "The payment was not saved: ..."; the screen closes; no new payment (I check). I remove the trigger |

**Item 31, pawn save**

| Step | Do | Expected |
|---|---|---|
| 31.1 | *Trigger: payment updates of this pawn fail* (a pawn with payments). Edit the pawn, change the loan amount, Save | "The pawn was not saved: ... Please enter it again."; the screen closes; the pawn shows its old amount (I check the database). I remove the trigger |
| 31.2 | New pawn as usual, Save | Saved as before |

**Item 32, pawn payment amount**

| Step | Do | Expected |
|---|---|---|
| 32.1 | Pawn payment: Amount 0.00, Save | "Please enter the amount paid."; nothing saved |
| 32.2 | Amount 100.00, Interest −20.00, Principal 120.00, Save | "Interest and principal cannot be negative."; nothing saved |
| 32.3 | A normal payment | Saved as before |

**Item 33, pawn amount 0, and the next-day redeem**

| Step | Do | Expected |
|---|---|---|
| 33.1 | New pawn: type 0 in the amount, Tab | No error; the interest box 0.00 |
| 33.2 | Still 0: "..." > the rate from the interest | No error, nothing changes |
| 33.3 | Type 100.00, Tab | The interest as before (e.g. $10.00 at 10%). Cancel |
| 33.4 | A pawn made yesterday, $100 at 10%: Payments > Add | Redeem: $110.00 (principal + the first period's interest) |

**Item 34, wording**

| Step | Do | Expected |
|---|---|---|
| 34.1 | New layaway, no amount, Save | "Please enter the layaway amount." in PawnPro's dialog |
| 34.2 | New purchase, no amount, Save | "Please enter the purchase amount." |
| 34.3 | A closed layaway: Close Layaway | "This layaway is already closed." |

**Item 35, closed pawn payments**

| Step | Do | Expected |
|---|---|---|
| 35.1 | Client AARON MONTALVO, pawn 41207 (redeemed, one payment): Payments > Add | "This pawn is closed, so its payments cannot be added or changed. Reactivate the pawn first."; no payment screen |
| 35.2 | Same pawn: select a payment, Edit; then double-click it | The same message both times |
| 35.3 | Same pawn: select a payment, Delete | "This pawn is closed, so its payments cannot be deleted. Reactivate the pawn first."; the payment is still there |
| 35.4 | An active pawn (e.g. 41206): Payments > Add, then Cancel | The payment screen opens as before |
| 35.5 | Same client, Layaway tab, layaway 3 (closed): Payments > Add | "Payments cannot be added or modified on an inactive layaway. Re-open the layaway first." in PawnPro's dialog (was a plain Windows box) |

**Item 36, layaway numbers**

| Step | Do | Expected |
|---|---|---|
| 36.1 | Any client, Layaway tab: New layaway | The ticket number box shows a number from 5000 to 5008 (not 6). Write it down |
| 36.2 | Type an amount, Save; when the item selection opens, close it without adding any | Saved with the number shown, no "Saved as ticket ..." message; layaways 1-5 keep their numbers |
| 36.3 | New layaway again, Save, no items | A number 1 to 9 higher than 36.1's, the one shown |
| 36.4 | Pawn tab: New pawn, look at the ticket number, then Cancel | 41209, as before (last + 1) |
| 36.5 | Delete the two test layaways, 5000 and 5006 (Layaway tab, Delete; see item 37) | Deleted. Their numbers are not given again |

**Item 37, layaway Delete**

| Step | Do | Expected |
|---|---|---|
| 37.1 | AARON MONTALVO, Layaway tab: layaway 5000, Delete, answer No | Nothing deleted |
| 37.2 | Same, Delete, Yes | Layaway 5000 and its item are gone; I check the deleted-records log |
| 37.3 | Layaway 5006: Delete, Yes | Gone too (this is 36.5) |
