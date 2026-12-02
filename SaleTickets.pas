unit SaleTickets;

{ Sale Tickets: the history of the numbered sale tickets (SALES / SALE_LINES)
  made by Sell Items and the Items screen's sale drawer.

  - Tickets of a date range (today by default), all / completed / voided,
    with the selected ticket's lines below and the range's completed total.
  - Find: a ticket number, or an item's barcode (every ticket that item was
    on, sold or voided), whatever the dates.
  - Reprint Receipt (completed tickets): DMReports.PrintSaleReceipt, in the
    version the store chose (Letter / 80 mm).
  - Void Ticket (completed tickets): TDM.VoidSale, all or nothing; its items
    go back to For Sale and the ticket stays, marked Voided, with the reason.

  Modeless from the main toolbar and from a modeless Sell Items (one
  instance, ShowSaleTickets); modal from a modal Sell Items. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  System.UITypes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  Vcl.Buttons, Vcl.ExtCtrls, Vcl.Grids, Vcl.DBGrids, Vcl.Mask, Data.DB,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client, RzEdit, RzButton;

type
  TfrmSaleTickets = class(TForm)
    pnTop: TPanel;
    lblFrom: TLabel;
    edFrom: TRzDateTimeEdit;
    lblTo: TLabel;
    edTo: TRzDateTimeEdit;
    lblShow: TLabel;
    cbShow: TComboBox;
    lblFind: TLabel;
    edFind: TEdit;
    btnFind: TRzBitBtn;
    btnClose: TBitBtn;
    gbTickets: TGroupBox;
    gridTickets: TDBGrid;
    Splitter1: TSplitter;
    gbLines: TGroupBox;
    gridLines: TDBGrid;
    pnBottom: TPanel;
    lblSummary: TLabel;
    btnReprint: TRzBitBtn;
    btnVoid: TRzBitBtn;
    qryTickets: TFDQuery;
    dsTickets: TDataSource;
    qryLines: TFDQuery;
    dsLines: TDataSource;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure btnFindClick(Sender: TObject);
    procedure edFindKeyPress(Sender: TObject; var Key: Char);
    procedure btnReprintClick(Sender: TObject);
    procedure btnVoidClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure dsTicketsDataChange(Sender: TObject; Field: TField);
    procedure gridTicketsDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
  private
    FLoading: boolean;
    FLinesSaleNo: integer;
    procedure OpenTickets(LocateSaleNo: integer = 0);
    procedure OpenLines;
    procedure UpdateSummary;
    procedure UpdateButtons;
    function CurrentIsCompleted: boolean;
  public
    { True for the single toolbar instance (frees itself on close). }
    Modeless: boolean;
    { Re-reads the list (a sale completed or voided elsewhere). }
    procedure RefreshTickets;
  end;

var
  frmSaleTickets: TfrmSaleTickets;

{ Opens the Sale Tickets screen: the single modeless one (brought to front
  when already open), or a modal one when called from a modal screen. }
procedure ShowSaleTickets(AsModal: boolean = False);

{ Keeps an open Sale Tickets screen in step after a sale or a void elsewhere. }
procedure RefreshSaleTicketsScreen;

implementation

{$R *.dfm}

uses PawnDM, PawnGlobal, uPawnDialogs, ReportsDM, SearchClient, Inventory, SellItems, uPrinting;

const
  TicketsSQL =
    'select s.SALE_NO, s.SALE_TICKET_NO, s.SALE_DATE, s.SUBTOTAL, s.DISCOUNT_AMOUNT, ' +
    '       s.TAX_AMOUNT, s.TOTAL, COALESCE(pt.PAYMENT_TYPE, ''Cash'') as PAY_TYPE, ' +
    '       s.SALE_STATUS, ' +
    '       CASE s.SALE_STATUS WHEN ''V'' THEN ''VOIDED'' ELSE ''Completed'' END as STATUS_TEXT, ' +
    '       s.VOID_DATE, s.VOID_REASON, ' +
    '       (select count(*) from SALE_LINES l where l.SALE_NO = s.SALE_NO) as LINE_COUNT ' +
    'from SALES s left join PAYMENT_TYPES pt on pt.PAY_TYPE_NO = s.PAY_TYPE_NO ';

procedure ShowSaleTickets(AsModal: boolean);
var
  F: TfrmSaleTickets;
begin
  if AsModal then
    begin
      F := TfrmSaleTickets.Create(Application);
      try
        F.ShowModal;
      finally
        F.Free;
      end;
      exit;
    end;

  if Assigned(frmSaleTickets) then
    begin
      if not (csDestroying in frmSaleTickets.ComponentState) then
        begin
          frmSaleTickets.RefreshTickets;
          frmSaleTickets.BringToFront;
        end;
      exit;
    end;

  frmSaleTickets := TfrmSaleTickets.Create(Application);
  frmSaleTickets.Modeless := True;
  frmSaleTickets.Show;
end;

procedure RefreshSaleTicketsScreen;
begin
  if (frmSaleTickets <> nil) and not (csDestroying in frmSaleTickets.ComponentState) then
    frmSaleTickets.RefreshTickets;
end;

{ ---- setup ----------------------------------------------------------------- }

procedure TfrmSaleTickets.FormCreate(Sender: TObject);
begin
  FLoading := True;
  try
    edFrom.Date := Date;
    edTo.Date := Date;
    cbShow.ItemIndex := 0;
  finally
    FLoading := False;
  end;
  OpenTickets;
end;

procedure TfrmSaleTickets.FormShow(Sender: TObject);
begin
  edFind.SetFocus;
end;

procedure TfrmSaleTickets.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if Modeless then
    Action := caFree;
end;

procedure TfrmSaleTickets.FormDestroy(Sender: TObject);
begin
  if frmSaleTickets = Self then
    frmSaleTickets := nil;
end;

procedure TfrmSaleTickets.btnCloseClick(Sender: TObject);
begin
  Close;
end;

{ ---- the list -------------------------------------------------------------- }

{ The date range and status, or, when Find has text, the tickets with that
  number or with an item of that barcode (any date, any status). }
procedure TfrmSaleTickets.OpenTickets(LocateSaleNo: integer);
var
  Find: string;
  N: integer;
begin
  Find := Trim(edFind.Text);
  qryTickets.DisableControls;
  try
    qryTickets.Close;
    if Find <> '' then
      begin
        qryTickets.SQL.Text := TicketsSQL +
          'where s.SALE_TICKET_NO = :N ' +
          '   or s.SALE_NO in (select l.SALE_NO from SALE_LINES l ' +
          '                    join INVENTORY_ITEMS i on i.INV_ITEM_NO = l.INV_ITEM_NO ' +
          '                    where UPPER(i.INV_ITEM_BARCODE) = :CODE) ' +
          'order by s.SALE_TICKET_NO desc';
        if not TryStrToInt(Find, N) then
          N := -1;
        qryTickets.ParamByName('N').AsInteger := N;
        qryTickets.ParamByName('CODE').AsString := UpperCase(Find);
        gbTickets.Caption := Format(' Tickets for "%s" ', [Find]);
      end
    else
      begin
        qryTickets.SQL.Text := TicketsSQL + 'where s.SALE_DATE between :F and :T ';
        case cbShow.ItemIndex of
          1: qryTickets.SQL.Add('and s.SALE_STATUS = ''C'' ');
          2: qryTickets.SQL.Add('and s.SALE_STATUS = ''V'' ');
        end;
        qryTickets.SQL.Add('order by s.SALE_TICKET_NO desc');
        qryTickets.ParamByName('F').AsDate := Trunc(edFrom.Date);
        qryTickets.ParamByName('T').AsDate := Trunc(edTo.Date);
        gbTickets.Caption := ' Tickets ';
      end;
    qryTickets.Open;

    for N := 0 to qryTickets.FieldCount - 1 do
      if qryTickets.Fields[N] is TNumericField then
        if qryTickets.Fields[N].FieldName <> 'LINE_COUNT' then
          if qryTickets.Fields[N].FieldName <> 'SALE_NO' then
            if qryTickets.Fields[N].FieldName <> 'SALE_TICKET_NO' then
              TNumericField(qryTickets.Fields[N]).DisplayFormat := '$,0.00';

    if LocateSaleNo <> 0 then
      qryTickets.Locate('SALE_NO', LocateSaleNo, []);
  finally
    qryTickets.EnableControls;
  end;
  FLinesSaleNo := -1;
  OpenLines;
  UpdateSummary;
  UpdateButtons;
end;

procedure TfrmSaleTickets.RefreshTickets;
var
  SaleNo: integer;
begin
  SaleNo := 0;
  if qryTickets.Active and not qryTickets.IsEmpty then
    SaleNo := qryTickets.FieldByName('SALE_NO').AsInteger;
  OpenTickets(SaleNo);
end;

procedure TfrmSaleTickets.OpenLines;
var
  SaleNo, I: integer;
begin
  SaleNo := 0;
  if qryTickets.Active and not qryTickets.IsEmpty then
    SaleNo := qryTickets.FieldByName('SALE_NO').AsInteger;
  if SaleNo = FLinesSaleNo then
    exit;
  FLinesSaleNo := SaleNo;

  qryLines.Close;
  qryLines.ParamByName('SALE_NO').AsInteger := SaleNo;
  qryLines.Open;
  for I := 0 to qryLines.FieldCount - 1 do
    if (qryLines.Fields[I] is TNumericField) and
       not SameText(qryLines.Fields[I].FieldName, 'ITEM_COUNT') then
      TNumericField(qryLines.Fields[I]).DisplayFormat := '$,0.00';

  if SaleNo = 0 then
    gbLines.Caption := ' Lines '
  else
    gbLines.Caption := Format(' Lines of ticket %d ', [qryTickets.FieldByName('SALE_TICKET_NO').AsInteger]);
end;

{ The count, and the total of the completed tickets (voided ones are listed,
  not added). }
procedure TfrmSaleTickets.UpdateSummary;
var
  BM: TBookmark;
  Count, Voided: integer;
  Total: Currency;
begin
  Count := 0; Voided := 0; Total := 0;
  if qryTickets.Active then
    begin
      qryTickets.DisableControls;
      BM := qryTickets.GetBookmark;
      try
        qryTickets.First;
        while not qryTickets.Eof do
          begin
            Inc(Count);
            if qryTickets.FieldByName('SALE_STATUS').AsString = SaleStatus_Voided then
              Inc(Voided)
            else
              Total := Total + qryTickets.FieldByName('TOTAL').AsCurrency;
            qryTickets.Next;
          end;
        if qryTickets.BookmarkValid(BM) then
          qryTickets.GotoBookmark(BM);
      finally
        qryTickets.FreeBookmark(BM);
        qryTickets.EnableControls;
      end;
    end;

  lblSummary.Caption := Format('%d ticket(s)', [Count]);
  if Voided > 0 then
    lblSummary.Caption := lblSummary.Caption + Format(' (%d voided)', [Voided]);
  lblSummary.Caption := lblSummary.Caption + '  -  completed total ' + FormatCurr('$,0.00', Total);
end;

function TfrmSaleTickets.CurrentIsCompleted: boolean;
begin
  Result := qryTickets.Active and not qryTickets.IsEmpty and
            (qryTickets.FieldByName('SALE_STATUS').AsString = SaleStatus_Completed);
end;

procedure TfrmSaleTickets.UpdateButtons;
begin
  btnReprint.Enabled := CurrentIsCompleted;
  btnReprint.ImageIndex := ReceiptButtonImage(pdSaleRcpt);
  btnVoid.Enabled := CurrentIsCompleted;
end;

procedure TfrmSaleTickets.dsTicketsDataChange(Sender: TObject; Field: TField);
begin
  if (Field <> nil) or FLoading then
    exit;
  if qryTickets.ControlsDisabled then
    exit;   // OpenTickets / UpdateSummary walking the list
  OpenLines;
  UpdateButtons;
end;

procedure TfrmSaleTickets.FilterChange(Sender: TObject);
begin
  if FLoading or not Visible then
    exit;
  edFind.Clear;   // the dates and status apply only without a Find
  OpenTickets;
end;

procedure TfrmSaleTickets.edFindKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
    begin
      Key := #0;
      btnFindClick(Sender);
    end;
end;

procedure TfrmSaleTickets.btnFindClick(Sender: TObject);
begin
  OpenTickets;
  if (Trim(edFind.Text) <> '') and qryTickets.IsEmpty then
    PawnInfo(Format('No sale ticket has the number or an item with the barcode "%s".',
                    [Trim(edFind.Text)]), 'Sale Tickets', Self);
  edFind.SetFocus;
  edFind.SelectAll;
end;

// Voided tickets in grey, so the completed ones stand out.
procedure TfrmSaleTickets.gridTicketsDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  if qryTickets.IsEmpty then
    exit;
  if qryTickets.FieldByName('SALE_STATUS').AsString = SaleStatus_Voided then
    begin
      if not (gdSelected in State) then
        gridTickets.Canvas.Font.Color := clGrayText;
      gridTickets.DefaultDrawColumnCell(Rect, DataCol, Column, State);
    end;
end;

{ ---- actions --------------------------------------------------------------- }

procedure TfrmSaleTickets.btnReprintClick(Sender: TObject);
begin
  if CurrentIsCompleted then
    DMReports.PrintSaleReceipt(qryTickets.FieldByName('SALE_TICKET_NO').AsInteger, True);
end;

{ Voids the whole ticket (TDM.VoidSale): its items go back to For Sale; the
  ticket stays, marked Voided, with the reason. The other open screens are
  refreshed so those items show For Sale again. }
procedure TfrmSaleTickets.btnVoidClick(Sender: TObject);
var
  SaleNo, TicketNo: integer;
  Reason: string;
begin
  if not CurrentIsCompleted then
    exit;
  SaleNo := qryTickets.FieldByName('SALE_NO').AsInteger;
  TicketNo := qryTickets.FieldByName('SALE_TICKET_NO').AsInteger;

  if not PawnConfirm(Format('Void sale ticket #%d (%d item(s), total %s)?' + sLineBreak +
                            'All its items go back to For Sale. The ticket stays in the ' +
                            'history, marked Voided.',
                            [TicketNo, qryTickets.FieldByName('LINE_COUNT').AsInteger,
                             FormatCurr('$,0.00', qryTickets.FieldByName('TOTAL').AsCurrency)]),
                     'Void Ticket', Self) then
    exit;

  Reason := '';
  if not PawnPrompt('Reason for voiding (optional):', 'Void Ticket', Reason, Self) then
    exit;

  try
    DM.VoidSale(SaleNo, Reason);
  except
    on E: Exception do
      begin
        PawnWarn(E.Message, 'Void Ticket', Self);
        exit;
      end;
  end;

  RefreshClientsAfterItemChange;
  if (frmInventory <> nil) and frmInventory.qryInvItems.Active then
    frmInventory.btnSearchClick(nil);
  RefreshSellItemsScreen;
  OpenTickets(SaleNo);
  PawnInfo(Format('Sale ticket #%d was voided. Its items are For Sale again.', [TicketNo]),
           'Void Ticket', Self);
end;

end.
