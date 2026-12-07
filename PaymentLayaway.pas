unit PaymentLayaway;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, RzButton, Vcl.StdCtrls, Vcl.Buttons, System.UITypes,
  Vcl.ExtCtrls, Vcl.DBCtrls, Vcl.Mask, RzEdit, RzDBEdit, Data.DB;

type
  TfrmPaymentLayaway = class(TForm)
    GroupBox1: TGroupBox;
    btnCancel: TBitBtn;
    btnSave: TRzBitBtn;
    GroupBox2: TGroupBox;
    Label1: TLabel;
    RzDBDateTimeEdit1: TRzDBDateTimeEdit;
    edAmount: TDBEdit;
    Label2: TLabel;
    Label3: TLabel;
    MemoComment: TDBMemo;
    procedure FormShow(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
  private
    OriginalPayAmount: Currency;
  public
    NewRow: boolean;
  end;

var
  frmPaymentLayaway: TfrmPaymentLayaway;

implementation

{$R *.dfm}

uses PawnDM, PawnGlobal, uPawnDialogs;

procedure TfrmPaymentLayaway.btnCancelClick(Sender: TObject);
begin
  DM.qryPayments.Cancel;
  ModalResult := mrCancel;
end;

function AskCloseLayawayWhenPaid: Boolean;
var
  Dlg: TTaskDialog;
begin
//  Result := False;

  Dlg := TTaskDialog.Create(nil);
  try
    Dlg.Caption := 'Layaway';
    Dlg.Title := 'Layaway Paid in Full';
    Dlg.Text :=
      'The layaway balance is now $0.00.' + sLineBreak +
      'Would you like to close the layaway and release the items to the customer?';

    Dlg.MainIcon := tdiInformation;
    Dlg.CommonButtons := []; // we will define custom buttons

    with Dlg.Buttons.Add do
    begin
      Caption := 'Close Layaway && Release Items';
      ModalResult := mrYes;
      Default := True;
    end;

    with Dlg.Buttons.Add do
    begin
      Caption := 'Leave Layaway Open';
      ModalResult := mrNo;
    end;

    Result := Dlg.Execute and (Dlg.ModalResult = mrYes);
  finally
    Dlg.Free;
  end;
end;

procedure TfrmPaymentLayaway.btnSaveClick(Sender: TObject);
var
  TotalPaid: Currency;
  PricBalance: Currency;
  CloseLayaway: boolean;
  StartedFBTrans, Posted: Boolean;
begin
  CloseLayaway := false;
  StartedFBTrans := False;
  if DM.qryPaymentsPAY_AMOUNT.AsCurrency <= 0 then
  begin
    PawnInfo('Please enter the amount paid.', 'Layaway Payment', Self);
    edAmount.SetFocus;
    exit;
  end;

  TotalPaid := DM.GetTotalPaid - OriginalPayAmount + DM.qryPaymentsPAY_AMOUNT.AsCurrency;
  // In cents: paying the balance shown must close the layaway.
  PricBalance := RoundCents(DM.qryTransactionscTotalSalesAmount.AsCurrency - TotalPaid);

  if PricBalance = 0  then
    CloseLayaway := AskCloseLayawayWhenPaid;

  if PricBalance < 0  then
  begin
    if not PawnConfirm('You are paying more than the balance. Continue?', 'Layaway Payment', Self) then
      exit;
  end;

  DM.qryPaymentsPAY_PRINCIPAL.AsCurrency := DM.qryPaymentsPAY_AMOUNT.AsCurrency;
  DM.qryPaymentsPRINC_BALANCE.AsCurrency := PricBalance;
  DM.qryPaymentsPAY_INTEREST.AsCurrency := 0;
  DM.qryPaymentsINTEREST_BALANCE.AsCurrency := 0;

  if not DM.ConnFB.InTransaction then
  begin
    DM.ConnFB.StartTransaction;
    StartedFBTrans := True;
  end;

  Posted := False;
  try
    DM.qryPayments.Post;
    Posted := True;

    // Every payment's balance and the layaway's, from all the payments: an
    // edited older payment must not get the layaway's current balance, and
    // the later ones follow it.
    DM.RecalcLayawayPBalance;

    if CloseLayaway then
      DM.LaywayClosePayoffBalance(DM.qryTransactionsTRANSACTION_NO.AsInteger, false);

    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Commit;
  except
    on E: Exception do
      begin
        if StartedFBTrans and DM.ConnFB.InTransaction then
          DM.ConnFB.Rollback;
        // The payment itself was not saved: the screen keeps it, to correct
        // and Save again (the layaway is left as it was).
        if not Posted then
          begin
            if DM.qryTransactions.State in dsEditModes then
              DM.qryTransactions.Cancel;
            raise;
          end;
        // Saved, then a later step failed and the rollback undid it all, but
        // the screen still shows it saved: reload what the database holds.
        DM.ReloadAfterRollback(DM.qryTransactionsTRANSACTION_NO.AsInteger);
        PawnWarn('The payment was not saved:' + sLineBreak + E.Message + sLineBreak + sLineBreak +
                 'Please enter it again.', 'Layaway Payment', Self);
        ModalResult := mrCancel;
        exit;
      end;
  end;

  ModalResult := mrOk;

end;

// Closing with the title-bar X (or after a failed save) must not leave the
// payment half-entered: a later scroll would save it on its own, outside any
// database transaction.
procedure TfrmPaymentLayaway.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if DM.qryPayments.State in dsEditModes then
    DM.qryPayments.Cancel;
end;

procedure TfrmPaymentLayaway.FormShow(Sender: TObject);
begin
  if NewRow then
  begin
    OriginalPayAmount := 0;
    DM.qryPayments.Append;
  end
  else
  begin
    OriginalPayAmount := DM.qryPaymentsPAY_AMOUNT.AsCurrency;
    DM.qryPayments.Edit;
  end;

  edAmount.SetFocus;
end;

end.
