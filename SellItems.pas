unit SellItems;

{ "Sell Items" screen -- moves For Sale items to Sold until the POS exists.
  Cash sale, no customer. Print reprints the ticket's receipt; its Letter
  and 80 mm layouts are still to be designed (Docs/ThermalReceipts_Plan.md).

  Left: every item currently For Sale (INV_ITEM_STATUS 'S', not sold), from
  purchases, defaulted pawns and supplier stock, narrowed by barcode /
  description. Items already in this sale are hidden from it.
  Right: the items of this sale, with an editable Sale Price that starts from
  UNIT_PRICE, a discount for the whole sale ($ or %), and the store's tax.

  The same register as the Items screen's sale drawer: the sale itself (lines,
  totals, checks, Complete Sale, the locked completed ticket with its receipt
  number until New Sale / Clear) is TSaleTicket in uSaleTicket.pas, shared by
  both. Complete Sale -> TDM.CompleteSale: all or nothing, saved as a numbered
  sale ticket (SALES / SALE_LINES).

  Opened two ways: from the main toolbar, modeless (one instance, frees itself
  on close), or modally from the Items screen with its selected item. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.Buttons, Vcl.ExtCtrls, Vcl.Grids,
  Vcl.DBGrids, Vcl.Mask, Data.DB, System.UITypes,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client,
  RzButton, RzEdit, uSaleTicket;

type
  TfrmSellItems = class(TForm)
    pnFind: TPanel;
    lblFind: TLabel;
    edFind: TEdit;
    btnFind: TRzBitBtn;
    pnLists: TPanel;
    gbForSale: TGroupBox;
    gridForSale: TDBGrid;
    pnForSaleButtons: TPanel;
    btnAddToSale: TRzBitBtn;
    lblForSaleCount: TLabel;
    qryForSale: TFDQuery;
    dsForSale: TDataSource;
    clnSale: TFDMemTable;
    dsSale: TDataSource;
    btnClose: TBitBtn;
    Panel1: TPanel;
    pnSaleStrip: TPanel;
    lblSaleCount: TLabel;
    btnToggleSale: TRzToolButton;
    btnSaleItem: TRzToolButton;
    btnBackToStock: TRzToolButton;
    gbThisSale: TGroupBox;
    gridSale: TDBGrid;
    pnSaleButtons: TPanel;
    lblDiscount: TLabel;
    btnRemoveFromSale: TRzBitBtn;
    edDiscount: TRzNumericEdit;
    lblPaidBy: TLabel;
    cbPaidBy: TComboBox;
    cbDiscountType: TComboBox;
    pnSaleTotals: TPanel;
    lblSoldDate: TLabel;
    lblSubtotalCaption: TLabel;
    lblSubtotal: TLabel;
    lblDiscountCaption: TLabel;
    lblDiscountAmt: TLabel;
    lblTaxCaption: TLabel;
    lblTax: TLabel;
    lblTotalCaption: TLabel;
    lblTotal: TLabel;
    edSoldDate: TRzDateTimeEdit;
    btnCompleteSale: TRzBitBtn;
    btnPrintSalesReceipt: TRzBitBtn;
    lblCashReceived: TLabel;
    lblChangeCaption: TLabel;
    lblChange: TLabel;
    edCashReceived: TRzNumericEdit;
    Panel2: TPanel;
    btnTickets: TRzBitBtn;
    lblRcptNo: TLabel;
    btnNewSale: TRzBitBtn;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormDestroy(Sender: TObject);
    procedure btnFindClick(Sender: TObject);
    procedure edFindKeyPress(Sender: TObject; var Key: Char);
    procedure btnAddToSaleClick(Sender: TObject);
    procedure gridForSaleDblClick(Sender: TObject);
    procedure btnRemoveFromSaleClick(Sender: TObject);
    procedure gridSaleKeyPress(Sender: TObject; var Key: Char);
    procedure gridSaleExit(Sender: TObject);
    procedure gridSaleKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DiscountChange(Sender: TObject);
    procedure CashReceivedChange(Sender: TObject);
    procedure PaidByChange(Sender: TObject);
    procedure btnCompleteSaleClick(Sender: TObject);
    procedure btnNewSaleClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure btnTicketsClick(Sender: TObject);
    procedure btnToggleSaleClick(Sender: TObject);
    procedure btnPrintSalesReceiptClick(Sender: TObject);
    procedure dsForSaleDataChange(Sender: TObject; Field: TField);
  private
    // The open sale, shared rules with the Items screen's drawer.
    FTicket: TSaleTicket;
    // The sale total as last shown (tax included), for the change.
    FSaleTotal: Currency;
    procedure OpenForSale(const AFind: string; LocateItemNo: integer = 0);
    procedure ApplyInSaleFilter(LocateItemNo: integer = 0);
    procedure qryForSaleFilterInSale(DataSet: TDataSet; var Accept: Boolean);
    function AddCurrentForSaleItem: boolean;
    procedure SaleChanged(Sender: TObject);
    function PostSaleEdit: boolean;
    procedure WMPostSaleEdit(var Msg: TMessage); message WM_POST_SALE_EDIT;
    procedure RecalcTotals;
    procedure UpdateChange;
    procedure LoadPayTypes;
    procedure SelectCash;
    function PayTypeNo: integer;
    function PaidInCash: boolean;
    procedure UpdateSaleLock;
    procedure UpdateSaleButtons;
  public
    { True when opened from the main toolbar: modeless like Clients and Items
      (one instance, frees itself on close). False (default) when the Items
      screen shows it modally. }
    Modeless: boolean;

    { Adds one item to this sale (the Items screen passes its selected item
      before showing this screen). False when that item is not For Sale. }
    function AddItemToSale(InvItemNo: integer): boolean;

    { Re-reads the For Sale list (items sold or changed elsewhere). }
    procedure RefreshForSale;
  end;

var
  frmSellItems: TfrmSellItems;

{ Keeps an open toolbar Sell Items screen in step after a sale made elsewhere. }
procedure RefreshSellItemsScreen;

implementation

{$R *.dfm}

uses PawnDM, PawnGlobal, uPawnDialogs, SearchClient, Inventory, ReportsDM, SaleTickets;

const
  ForSaleSQL =
    'SELECT ii.INV_ITEM_NO, ii.INV_ITEM_BARCODE, ii.INV_ITEM_COUNT, ii.DESCRIPTION, ' +
    '       jt.J_TYPE_DESC, jm.J_METAL_DESC, ii.KT, ii.WEIGHT, ii.WEIGHT_UNIT, ' +
    '       ii.UNIT_COST, ii.UNIT_PRICE ' +
    'FROM INVENTORY_ITEMS ii ' +
    'LEFT JOIN J_TYPES jt ON ii.J_TYPE = jt.J_TYPE ' +
    'LEFT JOIN J_METALS jm ON ii.J_METAL = jm.J_METAL ' +
    'WHERE ii.INV_ITEM_STATUS = ''S'' AND ii.SOLD_DATE IS NULL ';

procedure RefreshSellItemsScreen;
begin
  if (frmSellItems <> nil) and not (csDestroying in frmSellItems.ComponentState) then
    frmSellItems.RefreshForSale;
end;

{ ---- setup ---------------------------------------------------------------- }

procedure TfrmSellItems.FormCreate(Sender: TObject);
begin
  FTicket := TSaleTicket.Create(Self, clnSale);
  FTicket.OnChange := SaleChanged;

  // Items in this sale are hidden from the For Sale list.
  qryForSale.OnFilterRecord := qryForSaleFilterInSale;

  // A price typed in the sale grid is saved on Enter, or when the grid loses
  // focus, not only when moving to another row.
  gridSale.OnKeyPress := gridSaleKeyPress;
  gridSale.OnExit := gridSaleExit;
  gridSale.OnKeyDown := gridSaleKeyDown;

  edSoldDate.Date := Date;
  LoadPayTypes;
  lblTaxCaption.Caption := Format('Tax (%s%%):', [FormatFloat('0.##', FTicket.TaxPerc)]);
  OpenForSale('');
  UpdateSaleLock;
end;

procedure TfrmSellItems.FormShow(Sender: TObject);
begin
  edFind.SetFocus;
end;

// Items left in an open (not completed) sale are lost on close: ask first.
// Covers the Close button, Esc and the window's X.
procedure TfrmSellItems.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if not FTicket.Completed and (FTicket.Count > 0) then
    CanClose := PawnConfirm('Close without completing this sale?', 'Sell Items', Self);
end;

procedure TfrmSellItems.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if Modeless then
    Action := caFree;
end;

procedure TfrmSellItems.FormDestroy(Sender: TObject);
begin
  // Cleared here, not in FormClose: caFree is deferred, and PawnMain must not
  // create a second instance while this one is still being released.
  if frmSellItems = Self then
    frmSellItems := nil;
end;

{ The sale ticket history. Modal when this screen is (the Items screen's
  copy), so it is not left behind a modal window. }
procedure TfrmSellItems.btnTicketsClick(Sender: TObject);
begin
  ShowSaleTickets(not Modeless);
end;

procedure TfrmSellItems.btnCloseClick(Sender: TObject);
begin
  if Modeless then
    Close
  else
    ModalResult := mrCancel;   // the Items screen refreshes either way
end;

{ ---- the For Sale list ---------------------------------------------------- }

procedure TfrmSellItems.OpenForSale(const AFind: string; LocateItemNo: integer);
var
  F: string;
begin
  F := Trim(AFind);
  qryForSale.Close;
  if F = '' then
    qryForSale.SQL.Text := ForSaleSQL + 'ORDER BY ii.INV_ITEM_BARCODE'
  else
    begin
      qryForSale.SQL.Text := ForSaleSQL +
        'AND (UPPER(ii.INV_ITEM_BARCODE) LIKE :FIND OR UPPER(ii.DESCRIPTION) LIKE :FIND) ' +
        'ORDER BY ii.INV_ITEM_BARCODE';
      qryForSale.ParamByName('FIND').AsString := '%' + UpperCase(F) + '%';
    end;
  qryForSale.Filtered := False;
  qryForSale.Open;

  if qryForSale.FindField('UNIT_COST') is TNumericField then
    TNumericField(qryForSale.FieldByName('UNIT_COST')).DisplayFormat := '$,0.00';
  if qryForSale.FindField('UNIT_PRICE') is TNumericField then
    TNumericField(qryForSale.FieldByName('UNIT_PRICE')).DisplayFormat := '$,0.00';

  ApplyInSaleFilter(LocateItemNo);
end;

procedure TfrmSellItems.RefreshForSale;
begin
  OpenForSale(edFind.Text);
end;

procedure TfrmSellItems.qryForSaleFilterInSale(DataSet: TDataSet; var Accept: Boolean);
begin
  Accept := not FTicket.Contains(qryForSale.FieldByName('INV_ITEM_NO').AsInteger);
end;

{ What the list shows after the sale changed: an item added to the sale
  leaves it, one taken back out returns and is selected (LocateItemNo);
  otherwise the cursor stays near where it was. Nothing is written yet. }
procedure TfrmSellItems.ApplyInSaleFilter(LocateItemNo: integer);
var
  OldRecNo: integer;
begin
  if not qryForSale.Active then
    exit;

  OldRecNo := qryForSale.RecNo;
  qryForSale.DisableControls;
  try
    qryForSale.Filtered := False;
    qryForSale.Filtered := FTicket.HasOpenItems;

    if (LocateItemNo = 0) or not qryForSale.Locate('INV_ITEM_NO', LocateItemNo, []) then
      if (OldRecNo > 0) and not qryForSale.IsEmpty then
        if OldRecNo <= qryForSale.RecordCount then
          qryForSale.RecNo := OldRecNo
        else
          qryForSale.Last;
  finally
    qryForSale.EnableControls;
  end;
  lblForSaleCount.Caption := Format('%d item(s) For Sale', [qryForSale.RecordCount]);
  UpdateSaleButtons;
end;

{ ---- finding / adding ----------------------------------------------------- }

procedure TfrmSellItems.edFindKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
    begin
      Key := #0;
      btnFindClick(Sender);
    end;
end;

{ A scanned (or typed) exact barcode goes straight into this sale; anything
  else narrows the For Sale list. }
procedure TfrmSellItems.btnFindClick(Sender: TObject);
var
  Code: string;
  ItemNo: Variant;
  StatusDesc: string;
begin
  Code := Trim(edFind.Text);

  if Code <> '' then
    begin
      ItemNo := DM.ConnFB.ExecSQLScalar(
        'SELECT FIRST 1 INV_ITEM_NO FROM INVENTORY_ITEMS WHERE UPPER(INV_ITEM_BARCODE) = :CODE',
        [UpperCase(Code)]);
      if not VarIsNull(ItemNo) then
        begin
          if FTicket.Completed then
            PawnInfo('This sale is already completed. Press New Sale / Clear to start the next one.',
                     'Sell Items', Self)
          else if AddItemToSale(ItemNo) then
            begin
              edFind.Text := '';
              OpenForSale('');
            end
          else
            begin
              StatusDesc := VarToStr(DM.ConnFB.ExecSQLScalar(
                'SELECT COALESCE(ist.STATUS_DESC, ii.INV_ITEM_STATUS) FROM INVENTORY_ITEMS ii ' +
                'LEFT JOIN ITEM_STATUS ist ON ii.INV_ITEM_STATUS = ist.STATUS ' +
                'WHERE ii.INV_ITEM_NO = :N', [ItemNo]));
              PawnInfo(Format('Item %s is not For Sale (status: %s).', [Code, StatusDesc]), 'Sell Items', Self);
            end;
          edFind.SetFocus;
          edFind.SelectAll;
          exit;
        end;
    end;

  OpenForSale(Code);
  edFind.SetFocus;
  edFind.SelectAll;
end;

function TfrmSellItems.AddItemToSale(InvItemNo: integer): boolean;
begin
  if FTicket.Contains(InvItemNo) then
    begin
      clnSale.Locate('INV_ITEM_NO', InvItemNo, []);
      exit(True);   // already in this sale
    end;

  // Look it up in the full For Sale list, not just the narrowed view.
  if not qryForSale.Locate('INV_ITEM_NO', InvItemNo, []) then
    begin
      OpenForSale('');
      if not qryForSale.Locate('INV_ITEM_NO', InvItemNo, []) then
        exit(False);
    end;

  Result := AddCurrentForSaleItem;
end;

function TfrmSellItems.AddCurrentForSaleItem: boolean;
begin
  Result := False;
  if not qryForSale.Active or qryForSale.IsEmpty then
    exit;

  Result := FTicket.AddItem(
    qryForSale.FieldByName('INV_ITEM_NO').AsInteger,
    qryForSale.FieldByName('INV_ITEM_BARCODE').AsString,
    qryForSale.FieldByName('INV_ITEM_COUNT').AsInteger,
    TSaleTicket.ItemDescription(qryForSale.FieldByName('DESCRIPTION').AsString,
                                qryForSale.FieldByName('J_METAL_DESC').AsString,
                                qryForSale.FieldByName('J_TYPE_DESC').AsString),
    qryForSale.FieldByName('UNIT_COST').AsVariant,
    qryForSale.FieldByName('UNIT_PRICE').AsVariant);

  // The item moves: out of the list, into the sale.
  if Result then
    ApplyInSaleFilter;
end;

procedure TfrmSellItems.btnAddToSaleClick(Sender: TObject);
begin
  if FTicket.Completed then
    PawnInfo('This sale is already completed. Press New Sale / Clear to start the next one.',
             'Sell Items', Self)
  else if not AddCurrentForSaleItem then
    PawnInfo('Please select an item from the For Sale list.', 'Sell Items', Self);
end;

procedure TfrmSellItems.gridForSaleDblClick(Sender: TObject);
begin
  if not FTicket.Completed then
    AddCurrentForSaleItem;
end;

// Takes the selected line out of this sale; its item returns to the list.
procedure TfrmSellItems.btnRemoveFromSaleClick(Sender: TObject);
begin
  FTicket.RemoveCurrent;
end;

{ ---- prices and totals ---------------------------------------------------- }

{ Enter saves the typed price (TDBGrid would only post on a row change). Queued
  so the grid first writes the editor's text into the field. }
procedure TfrmSellItems.gridSaleKeyPress(Sender: TObject; var Key: Char);
begin
  // WParam 1: this Enter closes a price being edited (the grid has not yet
  // toggled its editor here), so after the post the cursor moves on.
  if Key = #13 then
    PostMessage(Handle, WM_POST_SALE_EDIT, Ord(gridSale.EditorMode), 0);
end;

{ Enter that finishes a price (typed, or an open editor closed) saves it and
  goes to the next item's Sale Price, ready to type; on the last item the
  cursor stays. A bad value stays in edit to be corrected. }
procedure TfrmSellItems.WMPostSaleEdit(var Msg: TMessage);
var
  WasEditing: boolean;
begin
  WasEditing := (Msg.WParam = 1) or (clnSale.State in dsEditModes);
  if not PostSaleEdit or not WasEditing or gridSale.ReadOnly then
    exit;
  if FTicket.NextLine and gridSale.Focused then
    begin
      gridSale.SelectedField := clnSale.FieldByName('SALE_PRICE');
      gridSale.EditorMode := True;
    end;
end;

// Leaving the grid (e.g. clicking the discount) also saves a price being typed.
{ Tab on the last line leaves the grid for the sold date (the grid's own Tab,
  dgTabs, would otherwise keep cycling through the columns). Leaving the grid
  saves a price being typed (gridSaleExit). Shift+Tab is left to the grid. }
procedure TfrmSellItems.gridSaleKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key <> VK_TAB) or (ssShift in Shift) then
    exit;
  if not clnSale.IsEmpty and (clnSale.RecNo < clnSale.RecordCount) then
    exit;   // not the last line: the grid moves on as usual
  Key := 0;
  if edSoldDate.CanFocus then
    edSoldDate.SetFocus
  else
    SelectNext(gridSale, True, True);
end;

procedure TfrmSellItems.gridSaleExit(Sender: TObject);
begin
  if gridSale.EditorMode then
    gridSale.EditorMode := False;
  PostSaleEdit;
end;

function TfrmSellItems.PostSaleEdit: boolean;
var
  Err: string;
begin
  Result := FTicket.PostPendingEdit(Err);
  if not Result then
    PawnWarn(Err, 'Sell Items', Self);
end;

// A price posted, a line added or removed: totals, and a removed item goes
// back into the list, selected.
procedure TfrmSellItems.SaleChanged(Sender: TObject);
var
  Removed: integer;
begin
  RecalcTotals;
  Removed := FTicket.TakeRemovedItemNo;
  if Removed <> 0 then
    ApplyInSaleFilter(Removed);
end;

procedure TfrmSellItems.DiscountChange(Sender: TObject);
begin
  RecalcTotals;
end;

{ ---- payment type ------------------------------------------------------------ }

{ PAYMENT_TYPES in the Paid by list, PAY_TYPE_NO in Objects; Cash selected. }
procedure TfrmSellItems.LoadPayTypes;
var
  Q: TFDQuery;
begin
  cbPaidBy.Items.Clear;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := DM.ConnFB;
    Q.SQL.Text := 'SELECT PAY_TYPE_NO, PAYMENT_TYPE FROM PAYMENT_TYPES ORDER BY PAY_TYPE_NO';
    Q.Open;
    while not Q.Eof do
      begin
        cbPaidBy.Items.AddObject(Trim(Q.FieldByName('PAYMENT_TYPE').AsString),
                                 TObject(NativeInt(Q.FieldByName('PAY_TYPE_NO').AsInteger)));
        Q.Next;
      end;
  finally
    Q.Free;
  end;
  if cbPaidBy.Items.Count = 0 then
    cbPaidBy.Items.AddObject('Cash', TObject(NativeInt(1)));   // no lookup rows: Cash only
  SelectCash;
end;

procedure TfrmSellItems.SelectCash;
var
  I: integer;
begin
  for I := 0 to cbPaidBy.Items.Count - 1 do
    if SameText(cbPaidBy.Items[I], 'Cash') then
      begin
        cbPaidBy.ItemIndex := I;
        exit;
      end;
  cbPaidBy.ItemIndex := cbPaidBy.Items.IndexOfObject(TObject(NativeInt(1)));
  if cbPaidBy.ItemIndex < 0 then
    cbPaidBy.ItemIndex := 0;
end;

function TfrmSellItems.PayTypeNo: integer;
begin
  if cbPaidBy.ItemIndex < 0 then
    Result := 1
  else
    Result := integer(NativeInt(cbPaidBy.Items.Objects[cbPaidBy.ItemIndex]));
end;

function TfrmSellItems.PaidInCash: boolean;
begin
  Result := (cbPaidBy.ItemIndex < 0) or SameText(cbPaidBy.Text, 'Cash');
end;

procedure TfrmSellItems.PaidByChange(Sender: TObject);
begin
  if not PaidInCash then
    edCashReceived.Value := 0;   // change applies to cash only
  UpdateChange;
end;

procedure TfrmSellItems.CashReceivedChange(Sender: TObject);
begin
  UpdateChange;
end;

{ Cash received / change: a counter aid only, nothing is saved. Usable while
  the sale has a total above zero (also on the completed ticket, while the
  customer is still at the counter). Not enough cash shows what is missing,
  in red. }
procedure TfrmSellItems.UpdateChange;
var
  HasTotal: boolean;
  Cash: Currency;
begin
  // Change is worked out only for a cash sale with a total.
  HasTotal := (FSaleTotal > 0) and PaidInCash;
  lblCashReceived.Enabled := HasTotal;
  edCashReceived.Enabled := HasTotal;
  lblChangeCaption.Enabled := HasTotal;

  Cash := edCashReceived.Value;
  if not HasTotal or (Cash <= 0) then
    lblChange.Caption := ''
  else if Cash >= FSaleTotal then
    begin
      lblChange.Font.Color := clGreen;
      lblChange.Caption := FormatCurr('$,0.00', Cash - FSaleTotal);
    end
  else
    begin
      lblChange.Font.Color := clRed;
      lblChange.Caption := 'Short ' + FormatCurr('$,0.00', FSaleTotal - Cash);
    end;
end;

{ Totals (rules in TSaleTicket.Totals). An out-of-range discount shows in red. }
procedure TfrmSellItems.RecalcTotals;
var
  T: TSaleTotals;
begin
  if FTicket = nil then
    exit;   // a discount control's OnChange while the form is still loading
  T := FTicket.Totals(cbDiscountType.ItemIndex = 1, edDiscount.Value);
  if T.DiscountInvalid then
    edDiscount.Font.Color := clRed
  else
    edDiscount.Font.Color := clWindowText;

  lblSubtotal.Caption := FormatCurr('$,0.00', T.Subtotal);
  if T.Discount = 0 then
    lblDiscountAmt.Caption := '$0.00'
  else
    lblDiscountAmt.Caption := FormatCurr('-$,0.00', T.Discount);
  lblTax.Caption := FormatCurr('$,0.00', T.Tax);
  lblTotal.Caption := FormatCurr('$,0.00', T.Total);
  FSaleTotal := T.Total;
  UpdateChange;
  lblSaleCount.Caption := IntToStr(FTicket.Count);
  btnCompleteSale.Enabled := not FTicket.Completed and (FTicket.Count > 0);
  UpdateSaleButtons;
end;

{ ---- complete / new sale -------------------------------------------------- }

{ Saves the ticket. The screen then stays on it, locked, with its receipt
  number, until New Sale / Clear. No receipt is printed yet (see
  btnPrintSalesReceiptClick). }
procedure TfrmSellItems.btnCompleteSaleClick(Sender: TObject);
var
  Msg: string;
begin
  PostSaleEdit;
  case FTicket.Validate(edSoldDate.Date, cbDiscountType.ItemIndex = 1, edDiscount.Value, Msg) of
    spNone: ;
    spEmpty: exit;
    spNoPrice:
      begin
        PawnInfo(Msg, 'Complete Sale', Self);
        gridSale.SetFocus;
        gridSale.SelectedField := clnSale.FieldByName('SALE_PRICE');
        exit;
      end;
    spDiscount:
      begin
        RecalcTotals;
        PawnInfo(Msg, 'Complete Sale', Self);
        edDiscount.SetFocus;
        exit;
      end;
    spFutureDate:
      begin
        PawnInfo(Msg, 'Complete Sale', Self);
        edSoldDate.SetFocus;
        exit;
      end;
  end;

  RecalcTotals;
  if not PawnConfirm(Format('Complete the sale of %d item(s) for %s (tax included), paid by %s?',
                            [FTicket.Count, lblTotal.Caption, cbPaidBy.Text]), 'Complete Sale', Self) then
    exit;

  Screen.Cursor := crHourGlass;
  try
    try
      FTicket.Complete(edSoldDate.Date, cbDiscountType.ItemIndex = 1, edDiscount.Value, PayTypeNo);
    except
      on E: Exception do
        begin
          Screen.Cursor := crDefault;
          PawnWarn(E.Message, 'Complete Sale', Self);
          RefreshForSale;
          exit;
        end;
    end;
  finally
    Screen.Cursor := crDefault;
  end;

  RefreshClientsAfterItemChange;
  // An open Items screen shows these items: keep it in step.
  if (frmInventory <> nil) and frmInventory.qryInvItems.Active then
    frmInventory.btnSearchClick(nil);
  // The other Sell Items copy (toolbar vs. the Items screen's) too.
  if frmSellItems <> Self then
    RefreshSellItemsScreen;
  RefreshSaleTicketsScreen;

  UpdateSaleLock;
  RefreshForSale;
end;

{ New Sale / Clear, always available: empties the screen and starts a new
  sale.
    - Completed ticket: just clears (the ticket is already saved).
    - Sale in progress (items in it): asks first; nothing is saved and the
      items stay For Sale.
    - Nothing in it: clears without asking. }
procedure TfrmSellItems.btnNewSaleClick(Sender: TObject);
begin
  if not FTicket.Completed and (FTicket.Count > 0) then
    if not PawnConfirm(Format('Clear this sale of %d item(s)?' + sLineBreak +
                              'Nothing is saved; the items stay For Sale.',
                              [FTicket.Count]), 'New Sale', Self) then
      exit;

  FTicket.Clear;
  edDiscount.Value := 0;
  edCashReceived.Value := 0;
  SelectCash;
  cbDiscountType.ItemIndex := 0;
  edSoldDate.Date := Date;
  edFind.Clear;
  OpenForSale('');
  UpdateSaleLock;
  edFind.SetFocus;
end;

{ Locks the screen on a saved ticket or opens it for a new sale, as
  FTicket.Completed says: while locked nothing can be added, removed or
  re-priced, and only New Sale / Clear (and Close) work. }
procedure TfrmSellItems.UpdateSaleLock;
var
  Locked: boolean;
begin
  Locked := FTicket.Completed;
  if Locked then
    lblRcptNo.Caption := Format('Receipt No. %d', [FTicket.TicketNo])
  else
    lblRcptNo.Caption := '';

  btnNewSale.Enabled := True;   // always: clears and starts a new sale
  gridSale.ReadOnly := Locked;
  edDiscount.Enabled := not Locked;
  cbDiscountType.Enabled := not Locked;
  edSoldDate.Enabled := not Locked;
  cbPaidBy.Enabled := not Locked;

  RecalcTotals;   // also the add / remove / print buttons
end;

{ The buttons that depend on the list's selection and the sale's lines. Add
  (both buttons): an item selected in the list and the sale still open.
  Remove (both): a line to remove and the sale still open. Print: only on a
  completed ticket (a reprint when the receipt did not come out right). }
procedure TfrmSellItems.UpdateSaleButtons;
var
  CanAdd, CanRemove: boolean;
begin
  if FTicket = nil then
    exit;   // the list's OnDataChange while the form is still loading

  CanAdd := not FTicket.Completed and qryForSale.Active and not qryForSale.IsEmpty;
  CanRemove := not FTicket.Completed and (FTicket.Count > 0);

  btnAddToSale.Enabled := CanAdd;
  btnSaleItem.Enabled := CanAdd;
  btnRemoveFromSale.Enabled := CanRemove;
  btnBackToStock.Enabled := CanRemove;
  btnPrintSalesReceipt.Enabled := FTicket.Completed;

  // VCL still shows hints on a disabled button, so say why it is greyed out.
  if FTicket.Completed then
    btnSaleItem.Hint := 'This sale is completed - press New Sale / Clear first'
  else if CanAdd then
    btnSaleItem.Hint := 'Add the selected item to this sale'
  else
    btnSaleItem.Hint := 'Select an item in the For Sale list to add it to this sale';
end;

procedure TfrmSellItems.dsForSaleDataChange(Sender: TObject; Field: TField);
begin
  if Field = nil then   // a row move or a reopen, not a single field change
    UpdateSaleButtons;
end;

{ No drawer on this screen (the sale is always shown): the strip's top button
  takes you to the sale's lines instead. }
procedure TfrmSellItems.btnToggleSaleClick(Sender: TObject);
begin
  if gridSale.CanFocus then
    gridSale.SetFocus;
end;

{ Prints the completed ticket's receipt again (out of paper, paper jam), in
  the version the store chose (Letter or 80 mm, Printer Settings). Both
  versions are still stubs that say so (TDMReports.PrintSaleReceipt). }
procedure TfrmSellItems.btnPrintSalesReceiptClick(Sender: TObject);
begin
  if FTicket.Completed then
    DMReports.PrintSaleReceipt(FTicket.TicketNo);
end;

end.
