unit EnterPayment;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs, DB,
  DBCtrls, StdCtrls, Buttons, DateUtils, System.UITypes,
  RzButton, RzEdit, RzDBEdit, Vcl.Mask, Vcl.ExtCtrls, Vcl.Menus;

type
  TfrmEnterPayment = class(TForm)
    GroupBox1: TGroupBox;
    btnCancel: TBitBtn;
    btnSave: TRzBitBtn;
    GroupBox2: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label6: TLabel;
    Label5: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label10: TLabel;
    MemoComment: TDBMemo;
    edInsterestBalance: TDBEdit;
    edPayPrinc: TDBEdit;
    edPrincBalance: TDBEdit;
    edPayInterest: TDBEdit;
    edAmount: TDBEdit;
    btnSplitPayment: TButton;
    RzDBDateTimeEdit1: TRzDBDateTimeEdit;
    procedure FormShow(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure edAmountExit(Sender: TObject);
    procedure edDateAfterEnter(Sender: TObject);
    procedure edDateAfterExit(Sender: TObject);
    procedure btnSplitPaymentClick(Sender: TObject);
    procedure edPayPrincExit(Sender: TObject);
    procedure edPayInterestExit(Sender: TObject);
    procedure mnuEnablePrincClick(Sender: TObject);
  private
    InterestBalanceAsOf: Currency;
    InterestOwedToday: Currency;
    NextPaymentDate: TDatetime;
    InterestDueAtNext: Currency;
    function BalanceBeforePayment: Currency;
    function InterestToRedeem: Currency;
    procedure SetInterestBalance;
    function PastDueUnpaid: Currency;
    function PastDueText(const AWhatNow: string): string;
  public
    { Public declarations }
    NewRow: boolean;
//    LastPricipalBalance, LastInterestBalance: Double;
    SaveDate: TDateTime;
//    function CalcMonth(First:boolean): Integer;
//    procedure CalcBalances;
  end;

var
  frmEnterPayment: TfrmEnterPayment;

implementation

uses PawnDM, SearchClient, uPawnDialogs;

{$R *.DFM}

{function MonthDiff(D1, D2: TDateTime): Double;
var
  ND, DayDelta: TDateTime;
  M: integer;
begin

  if D1 > D2 then
    begin
      ND := D1;
      D1 := D2;
      D2 := ND;
    end;

  ReplaceTime(D1, 0);
  ReplaceTime(D2, 0);
  ND := StartOfAMonth(YearOf(D1), MonthOf(D1));
  DayDelta := D1 - ND;
  D1 := D1 - DayDelta;
  D2 := D2 - DayDelta;
  M := MonthOf(D2) - MonthOf(D1);
  Result := M + DayOf(D2) / MonthDays[IsLeapYear(YearOf(D2)), MonthOf(D2)];
end;   }

//function TfrmEnterPayment.CalcMonth(First:boolean): Integer;
////var
////  F, F1, F2: Double;
//begin
////  if First then
////    begin
////      F := MonthsBetween(DM.qryPaymentsPAY_DATE.AsDateTime, DM.qryTransactionsTRAN_DATE.AsDateTime);//  MonthDiff(DM.qryTransactionsTRAN_DATE.AsDateTime, DM.qryPaymentsPAY_DATE.AsDateTime);
////      Result := trunc(F);
////      if (Frac(F) > 0) then
////        inc(Result);
////
////      if Result <= 0 then //If first month there is a minimum one month
////        Result := 1;
////    end
////  else
////    begin
////      F1 := MonthSpan(qryLastPaymentPayDate.AsDateTime, DM.qryTransactionsTRAN_DATE.AsDateTime);//MonthDiff(DM.qryTransactionsTRAN_DATE.AsDateTime, qryLastPaymentPayDate.AsDateTime);
////      F2 := MonthSpan(DM.qryPaymentsPAY_DATE.AsDateTime, DM.qryTransactionsTRAN_DATE.AsDateTime); //MonthDiff(DM.qryTransactionsTRAN_DATE.AsDateTime, DM.qryPaymentsPAY_DATE.AsDateTime);
////      Result := Abs(trunc(F2) - trunc(F1));
////    end;
//end;
//
//procedure TfrmEnterPayment.CalcBalances;
////var
////  MonthCount: integer;
//begin
////  MonthCount := CalcMonth(qryLastPaymentPaymentNo.AsInteger <= 0);
////  if qryLastPaymentPaymentNo.AsInteger <= 0 then
////    begin
////      LastPricipalBalance := DM.qryTransactionsTRAN_PAWN_AMOUNT.AsFloat;
////      LastInterestBalance := MonthCount * DM.qryTransactionsTRAN_PAWN_AMOUNT.AsFloat * DM.qryTransactionsTRAN_INTEREST.AsFloat / 100.0;
////    end
////  else
////    begin
////      LastPricipalBalance := qryLastPaymentPrincBalance.AsFloat;
////      LastInterestBalance := qryLastPaymentInsterestBalance.AsFloat + (MonthCount * qryLastPaymentPrincBalance.AsFloat * DM.qryTransactionsTRAN_INTEREST.AsFloat) / 100.0;
////    end;
////
//end;

procedure TfrmEnterPayment.FormShow(Sender: TObject);
begin
//  qryLastPayment.Close;
//  qryLastPayment.Open;
//  DM.LastPaymentForTransaction(DM.qryTransactionsTRANSACTION_NO.AsInteger);

  DM.GetPawnPaymentBalancesAndDueDate(InterestBalanceAsOf, InterestOwedToday, NextPaymentDate, InterestDueAtNext);

  if NewRow then
    begin
      DM.qryPayments.Append;
//      CalcBalances;

      DM.qryPaymentsINTEREST_BALANCE.AsCurrency := InterestBalanceAsOf;
      DM.qryPaymentsPRINC_BALANCE.AsCurrency := DM.qryTransactionsPRINC_BALANCE.AsCurrency;
{      if qryLastPaymentPaymentNo.AsInteger <= 0 then
        begin
          DM.qryPaymentsINTEREST_BALANCE.AsFloat :=
                MonthCount * DM.qryTransactionsTRAN_PAWN_AMOUNT.AsFloat * DM.qryTransactionsTRAN_INTEREST.AsFloat / 100.0;
          DM.qryPaymentsPRINC_BALANCE.AsFloat := DM.qryTransactionsTRAN_PAWN_AMOUNT.AsFloat;
        end
      else
        begin
          DM.qryPaymentsINTEREST_BALANCE.AsFloat :=
                qryLastPaymentInsterestBalance.AsFloat +
                MonthCount * qryLastPaymentPrincBalance.AsFloat * DM.qryTransactionsTRAN_INTEREST.AsFloat / 100.0;
          DM.qryPaymentsPRINC_BALANCE.AsFloat := qryLastPaymentPrincBalance.AsFloat;
        end;}
    end
  else
    begin
      DM.qryPayments.Edit;
      //CalcBalances;
    end;
    
  edAmount.SetFocus;
end;

procedure TfrmEnterPayment.mnuEnablePrincClick(Sender: TObject);
begin
  edPrincBalance.ReadOnly := false;
  edPrincBalance.Color := clWindow;
  edPrincBalance.PopupMenu := nil;
end;

procedure TfrmEnterPayment.btnCancelClick(Sender: TObject);
begin
  DM.qryPayments.Cancel;
  ModalResult := mrCancel;
end;

function TfrmEnterPayment.BalanceBeforePayment: Currency;
begin
  // The pawn's principal now (RebuildPawnBalances keeps it right); never
  // below 0, even on a pawn an old payment overpaid.
  Result := DM.qryTransactionsPRINC_BALANCE.AsCurrency;
  if Result < 0 then
    Result := 0;
end;

function TfrmEnterPayment.InterestToRedeem: Currency;
begin
  // "Interest Required to Redeem Today"; prepaid interest (< 0) is not refunded.
  Result := InterestBalanceAsOf;
  if Result < 0 then
    Result := 0;
end;

function TfrmEnterPayment.PastDueUnpaid: Currency;
var
  Paid: Currency;
begin
  // Interest past due that this payment's interest leaves unpaid: none when
  // nothing is past due. A negative interest pays none (Save refuses it);
  // taken as typed, $0.00 past due less -20.00 looked like $20.00 unpaid and
  // zeroed the principal with a message about $0.00.
  Paid := DM.qryPaymentsPAY_INTEREST.AsCurrency;
  if Paid < 0 then
    Paid := 0;
  Result := InterestOwedToday - Paid;
  if Result < 0 then
    Result := 0;
end;

function TfrmEnterPayment.PastDueText(const AWhatNow: string): string;
begin
  Result := Format('%m of interest is past due, and this payment puts %m in interest.'#13#10 +
                   'No principal can be paid until the interest past due is paid.'#13#10#13#10 +
                   '%sPut at least %m in Interest, or press Split Payment.',
                   [InterestOwedToday, DM.qryPaymentsPAY_INTEREST.AsCurrency, AWhatNow, InterestOwedToday]);
end;

procedure TfrmEnterPayment.btnSaveClick(Sender: TObject);
var
  StartedFBTrans, Posted: Boolean;
  Amount, Principal, Balance, RedeemAmount: Currency;
begin
  // Alt+S saves without leaving the box being typed in: take what is on
  // screen, so the checks below see it.
  DM.qryPayments.UpdateRecord;

  Amount := DM.qryPaymentsPAY_AMOUNT.AsCurrency;
  Principal := DM.qryPaymentsPAY_PRINCIPAL.AsCurrency;

  // A payment is money received: never $0 or less, and neither part below 0
  // (a negative interest would let the principal exceed the amount).
  if Amount <= 0 then
    begin
      PawnInfo('Please enter the amount paid.', 'Payment', Self);
      edAmount.SetFocus;
      exit;
    end;
  if (Principal < 0) or (DM.qryPaymentsPAY_INTEREST.AsCurrency < 0) then
    begin
      PawnInfo('Interest and principal cannot be negative.', 'Payment', Self);
      edPayInterest.SetFocus;
      exit;
    end;

  if Amount <> Principal + DM.qryPaymentsPAY_INTEREST.AsCurrency then
    begin
      PawnInfo('Interest + Principal must be equal to the Amount.', 'Payment', Self);
      exit;
    end;

  // A new payment can't pay more than redeeming costs, nor take the principal
  // below 0 (editing an old payment works as before).
  if NewRow then
    begin
      Balance := BalanceBeforePayment;
      RedeemAmount := Balance + InterestToRedeem;
      if Amount > RedeemAmount then
        begin
          PawnInfo(Format('%m is more than the %m needed to redeem this pawn (principal %m + interest %m).'#13#10 +
                          'Please correct the amount.', [Amount, RedeemAmount, Balance, InterestToRedeem]),
                   'Payment', Self);
          edAmount.SetFocus;
          exit;
        end;
      if Principal > Balance then
        begin
          PawnInfo(Format('The principal, %m, is more than the balance, %m: it would leave a negative balance.'#13#10 +
                          'Please correct the principal.', [Principal, Balance]),
                   'Payment', Self);
          edPayPrinc.SetFocus;
          exit;
        end;
      if (Principal > 0) and (PastDueUnpaid > 0) then
        begin
          PawnInfo(PastDueText(''), 'Payment', Self);
          edPayInterest.SetFocus;
          exit;
        end;
      // The Split button and a typed interest don't always pass through an
      // exit handler: set it from what is being saved.
      SetInterestBalance;
    end;

{  if NewRow then
    begin
      DM.qryPaymentsPRINC_BALANCE.AsFloat := DM.qryPaymentsPRINC_BALANCE.AsFloat - DM.qryPaymentsPAY_PRINCIPAL.AsFloat;
      DM.qryPaymentsINTEREST_BALANCE.AsFloat := DM.qryPaymentsINTEREST_BALANCE.AsFloat - DM.qryPaymentsPAY_INTEREST.AsFloat;
    end;}

  StartedFBTrans := False;
  if not DM.ConnFB.InTransaction then
  begin
    DM.ConnFB.StartTransaction;
    StartedFBTrans := True;
  end;

  Posted := False;
  try
    DM.qryPayments.Post;
    Posted := True;

    // From all the payments, not this one: saving an older payment must not
    // put its old balance back on the pawn.
    DM.RebuildPawnBalances(DM.qryTransactionsTRANSACTION_NO.AsInteger);

    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Commit;
  except
    on E: Exception do
      begin
        if StartedFBTrans and DM.ConnFB.InTransaction then
          DM.ConnFB.Rollback;
        // The payment itself was not saved: the screen keeps it, to correct
        // and Save again.
        if not Posted then
          raise;
        // Saved, then the balances failed and the rollback undid both, but
        // the screen still shows it saved: reload what the database holds.
        DM.ReloadAfterRollback(DM.qryTransactionsTRANSACTION_NO.AsInteger);
        PawnWarn('The payment was not saved:' + sLineBreak + E.Message + sLineBreak + sLineBreak +
                 'Please enter it again.', 'Payment', Self);
        ModalResult := mrCancel;
        exit;
      end;
  end;
  
  ModalResult := mrOK;
end;

procedure TfrmEnterPayment.FormClose(Sender: TObject;
  var Action: TCloseAction);
begin
  if DM.qryPayments.State in [dsEdit, dsInsert] then
    DM.qryPayments.Cancel;
end;

procedure TfrmEnterPayment.edAmountExit(Sender: TObject);
begin
  if NewRow then
    begin
      btnSplitPaymentClick(nil);

      edPayInterestExit(nil);
      edPayPrincExit(nil);
    end;
end;

procedure TfrmEnterPayment.edDateAfterEnter(Sender: TObject);
begin
  SaveDate := DM.qryPaymentsPAY_DATE.AsDateTime;
end;

procedure TfrmEnterPayment.edDateAfterExit(Sender: TObject);
begin
  if DM.qryPaymentsPAY_DATE.AsDateTime <> SaveDate then
    begin
//      CalcBalances;
      edAmountExit(nil);
    end;
end;

procedure TfrmEnterPayment.btnSplitPaymentClick(Sender: TObject);
var
  Amount, PastDue, Interest, Principal, Rest: Currency;
begin
  // 1) interest past due, 2) principal up to the balance, 3) the rest is
  // interest -- so paying the redeem amount saves its interest as interest
  // and leaves the balance at 0, never below. Anything above the redeem
  // amount also lands in interest; Save refuses it.
  Amount := DM.qryPaymentsPAY_AMOUNT.AsCurrency;
  PastDue := InterestOwedToday;
  if PastDue < 0 then
    PastDue := 0;

  if Amount <= PastDue then
    Interest := Amount
  else
    Interest := PastDue;
  Rest := Amount - Interest;

  Principal := BalanceBeforePayment;
  if Rest < Principal then
    Principal := Rest;
  if Principal < 0 then
    Principal := 0;

  Interest := Interest + (Rest - Principal);

  DM.qryPaymentsPAY_INTEREST.AsCurrency := Interest;
  DM.qryPaymentsPAY_PRINCIPAL.AsCurrency := Principal;
end;

procedure TfrmEnterPayment.edPayPrincExit(Sender: TObject);
var
  ShowWhy: Boolean;
begin
  if NewRow then
    begin
      // No principal while interest past due is left unpaid. Say why when the
      // clerk typed it (Sender = nil: called after the split, which never
      // does it), unless they are leaving through Cancel or Split Payment
      // (ActiveControl is already the control getting the focus; a message
      // box now would swallow that button's click, and the split fixes it).
      ShowWhy := False;
      if PastDueUnpaid > 0 then
        begin
          ShowWhy := (DM.qryPaymentsPAY_PRINCIPAL.AsCurrency <> 0) and (Sender <> nil) and
                     (ActiveControl <> btnCancel) and (ActiveControl <> btnSplitPayment);
          DM.qryPaymentsPAY_PRINCIPAL.AsFloat := 0;
        end;

      DM.qryPaymentsPRINC_BALANCE.AsFloat := DM.qryTransactionsPRINC_BALANCE.AsCurrency - DM.qryPaymentsPAY_PRINCIPAL.AsFloat;

      if ShowWhy then
        PawnInfo(PastDueText('Principal was set back to 0.00. '), 'Payment', Self);
    end;
end;

procedure TfrmEnterPayment.SetInterestBalance;
begin
  // I. Balance after this payment: the interest needed to redeem today less
  // the interest paid (below 0 = interest paid ahead). Not the past due: that
  // leaves the current period's interest out.
  DM.qryPaymentsINTEREST_BALANCE.AsCurrency := InterestBalanceAsOf - DM.qryPaymentsPAY_INTEREST.AsCurrency;
end;

procedure TfrmEnterPayment.edPayInterestExit(Sender: TObject);
begin
  if NewRow then
    SetInterestBalance;
end;

end.
