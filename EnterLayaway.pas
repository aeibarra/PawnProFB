unit EnterLayaway;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, RzEdit, RzDBEdit, Vcl.Mask, System.UITypes,
  Vcl.ExtCtrls, Vcl.DBCtrls, Vcl.StdCtrls, Vcl.Buttons, RzButton;

type
  TfrmEnterLayaway = class(TForm)
    GroupBox2: TGroupBox;
    btnSave: TRzBitBtn;
    btnCancel: TBitBtn;
    GroupBox1: TGroupBox;
    Label1: TLabel;
    Label3: TLabel;
    Label5: TLabel;
    Label2: TLabel;
    DBMemo1: TDBMemo;
    edAmount: TDBEdit;
    edTicketNo: TDBEdit;
    RzDBDateTimeEdit1: TRzDBDateTimeEdit;
    edSalesTax: TDBEdit;
    Label4: TLabel;
    edTotalAmount: TDBEdit;
    Label6: TLabel;
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure btnSaveClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure edAmountKeyPress(Sender: TObject; var Key: Char);
    procedure edAmountExit(Sender: TObject);
  private
    FSuggestedTicketNo: integer;  // the number a new layaway showed
    procedure CalculateSalesTaxAndTotalAmount;
    { Private declarations }
  public
    NewRow: boolean;
  end;

var
  frmEnterLayaway: TfrmEnterLayaway;

implementation

{$R *.dfm}

uses PawnDM, PawnGlobal, uPawnDialogs;

procedure TfrmEnterLayaway.CalculateSalesTaxAndTotalAmount;
var
  Tax, Total: Currency;
begin
  // Rounded to cents, as Sell Items does ($19.99 at 7% = $1.40, not $1.3993).
  CalcTaxAndTotal(DM.qryTransactionsTRAN_PAWN_AMOUNT.AsCurrency, DM.qryStoreSALES_TAX_PERC.AsCurrency, Tax, Total);
  DM.qryTransactionsTRAN_SALES_TAX.AsCurrency := Tax;
end;

procedure TfrmEnterLayaway.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TfrmEnterLayaway.btnSaveClick(Sender: TObject);
var
  DateMsg: string;
  TotalPaid: Currency;
  StartedFBTrans, AutoNo, Posted: Boolean;
  TicketMsg: string;
begin
  // A wrong date decides which day this reaches law enforcement, and
  // LeadsOnline refuse anything outside their retention window -- so a mistyped
  // year can mean a real transaction is never reported at all.
  case CheckTransactionDate(DM.qryTransactionsTRAN_DATE.AsDateTime, NewRow, DateMsg) of
    tdImpossible:
      begin
        PawnWarn(DateMsg);
        Exit;
      end;
    tdUnlikely:
      if not PawnConfirm(DateMsg) then
        Exit;
  end;

  if DM.qryTransactionsTRAN_PAWN_AMOUNT.AsFloat <= 0 then
    begin
      PawnInfo('Please enter the layaway amount.', 'Layaway', Self);
      edAmount.SetFocus;
      exit;
    end;

  CalculateSalesTaxAndTotalAmount;

  if NewRow then
    TotalPaid := 0
  else
    TotalPaid := DM.GetTotalPaid;
  DM.qryTransactionsPRINC_BALANCE.AsCurrency := DM.qryTransactionscTotalSalesAmount.AsCurrency - TotalPaid;

  // Ticket number taken inside the save: see TDM.AssignNewTicketNo.
  TicketMsg := '';
  StartedFBTrans := False;
  Posted := False;
  if not DM.ConnFB.InTransaction then
  begin
    DM.ConnFB.StartTransaction;
    StartedFBTrans := True;
  end;
  try
    if NewRow then
      begin
        AutoNo := (Trim(DM.qryTransactionsTRAN_TICKET_NO.AsString) = '') or
                  (Trim(DM.qryTransactionsTRAN_TICKET_NO.AsString) = IntToStr(FSuggestedTicketNo));
        if not DM.AssignNewTicketNo(LayawayTicketNo, FSuggestedTicketNo, TicketMsg) then
          begin
            if StartedFBTrans and DM.ConnFB.InTransaction then
              DM.ConnFB.Rollback;
            PawnWarn(TicketMsg);
            edTicketNo.SetFocus;
            exit;
          end;
        if AutoNo then
          FSuggestedTicketNo := DM.qryTransactionsTRAN_TICKET_NO.AsInteger;
      end
    else if not DM.TicketNoChangeAllowed(LayawayTicketNo, TicketMsg) then
      begin
        if StartedFBTrans and DM.ConnFB.InTransaction then
          DM.ConnFB.Rollback;
        PawnWarn(TicketMsg);
        edTicketNo.SetFocus;
        exit;
      end;

    DM.qryTransactions.Post;
    Posted := True;

    // A changed amount changes every payment's balance too.
    if not NewRow then
      DM.RecalcLayawayPBalance;

    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Commit;
  except
    on E: Exception do
      begin
        if StartedFBTrans and DM.ConnFB.InTransaction then
          DM.ConnFB.Rollback;
        // The layaway itself was not saved: the screen keeps what was typed,
        // to correct and Save again.
        if not Posted then
          raise;
        // Saved, then the balances failed and the rollback undid both, but
        // the list still shows it saved: reload what the database holds.
        DM.ReloadAfterRollback(DM.qryTransactionsTRANSACTION_NO.AsInteger);
        PawnWarn('The layaway was not saved:' + sLineBreak + E.Message, 'Layaway', Self);
        ModalResult := mrCancel;
        exit;
      end;
  end;

  if NewRow and (TicketMsg <> '') then
    PawnInfo(TicketMsg, 'Layaway', Self);
  ModalResult := mrOk;

end;

procedure TfrmEnterLayaway.edAmountExit(Sender: TObject);
begin
  CalculateSalesTaxAndTotalAmount;
end;

procedure TfrmEnterLayaway.edAmountKeyPress(Sender: TObject; var Key: Char);
var
  TranAmount: Currency;
begin
  if Key = #13 then
  begin
    TranAmount := edAmount.EditText.ToExtended;
    if TranAmount <> DM.qryTransactionsTRAN_PAWN_AMOUNT.AsCurrency then
      DM.qryTransactionsTRAN_PAWN_AMOUNT.AsCurrency := TranAmount;

    CalculateSalesTaxAndTotalAmount;
    Key := #0;
  end;

end;

procedure TfrmEnterLayaway.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  DM.qryTransactions.Cancel;
end;

procedure TfrmEnterLayaway.FormShow(Sender: TObject);
begin
  if NewRow then
    begin
      DM.qryTransactions.Append;
      DM.qryTransactionsTRAN_TYPE.AsString := TranLayaway; //Lawaway
      FSuggestedTicketNo := DM.GetNextTicketNo(LayawayTicketNo);
      DM.qryTransactionsTRAN_TICKET_NO.AsInteger := FSuggestedTicketNo;
      DM.qryTransactionsTRAN_MATURITY.AsDateTime := IncMonth(Date, 1);
      DM.qryTransactionsTRAN_INTEREST.AsFloat := 0.0;
    end
  else
    begin
      DM.qryTransactions.Edit;
    end;

  edAmount.SetFocus;

end;

end.
