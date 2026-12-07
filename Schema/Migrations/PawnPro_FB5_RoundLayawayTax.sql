/*******************************************************************************
 * PawnPro — Firebird 5 migration: layaway tax in whole cents (schema v18)
 *
 * The layaway screen saved its sales tax unrounded ($19.99 at 7% = 1.3993), so
 * paying the $21.39 shown left -0.0007 and the payment screen asked "You are
 * paying more than the balance". The app now rounds the tax at save (as Sell
 * Items does) and compares balances in cents; this rounds what is already
 * stored: the tax, the layaway's balance and its payments' balances, all with
 * one rounding so they still agree.
 *
 * Data-only. Idempotent: only rows not already in whole cents are touched.
 *
 * Mirror of Step18_RoundLayawayTax in uDBMigrations.pas.
 ******************************************************************************/

UPDATE TRANSACTIONS
   SET TRAN_SALES_TAX = ROUND(TRAN_SALES_TAX, 2)
 WHERE TRAN_TYPE = 'L'
   AND TRAN_SALES_TAX <> ROUND(TRAN_SALES_TAX, 2);

UPDATE TRANSACTIONS
   SET PRINC_BALANCE = ROUND(PRINC_BALANCE, 2)
 WHERE TRAN_TYPE = 'L'
   AND PRINC_BALANCE <> ROUND(PRINC_BALANCE, 2);

UPDATE PAYMENTS
   SET PRINC_BALANCE = ROUND(PRINC_BALANCE, 2)
 WHERE PRINC_BALANCE <> ROUND(PRINC_BALANCE, 2)
   AND TRANSACTION_NO IN (SELECT TRANSACTION_NO FROM TRANSACTIONS WHERE TRAN_TYPE = 'L');

COMMIT;
