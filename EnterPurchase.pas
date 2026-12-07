unit EnterPurchase;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Buttons, DB, System.UITypes,
  DBCtrls, Mask, RzEdit, RzDBEdit, RzButton, RzForms,
  Vcl.ExtCtrls;

type
  TfrmEnterPurchase = class(TForm)
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    Label1: TLabel;
    DBMemo1: TDBMemo;
    Label3: TLabel;
    edAmount: TDBEdit;
    Label5: TLabel;
    Label4: TLabel;
    Label2: TLabel;
    edTicketNo: TDBEdit;
    RzDBDateTimeEdit1: TRzDBDateTimeEdit;
    RzDBDateTimeEdit2: TRzDBDateTimeEdit;
    btnSave: TRzBitBtn;
    btnCancel: TBitBtn;
    procedure FormShow(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
  private
    FSuggestedTicketNo: integer;  // the number a new purchase showed
  public
    { Public declarations }
    NewRow: boolean;
  end;

var
  frmEnterPurchase: TfrmEnterPurchase;

implementation

uses PawnDM, PawnGlobal, uPawnDialogs;

{$R *.dfm}

procedure TfrmEnterPurchase.FormShow(Sender: TObject);
begin
  if NewRow then
    begin
      DM.qryTransactions.Append;
      DM.qryTransactionsTRAN_TYPE.AsString := 'U';
      FSuggestedTicketNo := DM.GetNextTicketNo(PawnTicketNo);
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

procedure TfrmEnterPurchase.btnSaveClick(Sender: TObject);
var
  DateMsg: string;
  StartedFBTrans, AutoNo: Boolean;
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
      MessageDlg('Please enter purchase amount.', mtInformation, [mbOk], 0);
      edAmount.SetFocus;
      exit;
    end;

  // Ticket number taken inside the save (pawns and purchases share the
  // counter): see TDM.AssignNewTicketNo.
  TicketMsg := '';
  StartedFBTrans := False;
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
        if not DM.AssignNewTicketNo(PawnTicketNo, FSuggestedTicketNo, TicketMsg) then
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
    else if not DM.TicketNoChangeAllowed(PawnTicketNo, TicketMsg) then
      begin
        if StartedFBTrans and DM.ConnFB.InTransaction then
          DM.ConnFB.Rollback;
        PawnWarn(TicketMsg);
        edTicketNo.SetFocus;
        exit;
      end;

    DM.qryTransactionsTRAN_TIME.AsDateTime := Time;

    DM.qryTransactions.Post;

    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Commit;
  except
    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Rollback;
    raise;
  end;

  if NewRow and (TicketMsg <> '') then
    PawnInfo(TicketMsg, 'Purchase', Self);
  ModalResult := mrOk;
end;

procedure TfrmEnterPurchase.btnCancelClick(Sender: TObject);
begin
  DM.qryTransactions.Cancel;
  ModalResult := mrCancel;
end;

procedure TfrmEnterPurchase.FormClose(Sender: TObject;
  var Action: TCloseAction);
begin
  if DM.qryTransactions.State in [dsEdit, dsInsert] then
    DM.qryTransactions.Cancel;
end;

end.
