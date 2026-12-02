unit EndOfDay;

{ End of Day: the day's cash drawer close (a "Z report"), on screen and
  printed (Letter or 80 mm, Printer Settings > Receipt paper > End of Day).

  For one date:
    Sales            tickets dated that day (completed or voided later), by
                     payment type, with subtotal / discounts / tax
    Refunds          tickets VOIDED that day (whatever day they were sold)
    Payments in      pawn payments (interest / principal), layaway payments
    Money out        new pawn loans, purchases (not voided)
    Expected cash    cash sales - cash refunds + pawn and layaway payments
                     - new loans - purchases

  A report only: nothing is counted or saved. The clerk counts the drawer
  against Expected cash. Pawn and layaway payments count as cash (no screen
  records a payment method). Purchase money is TRAN_PAWN_AMOUNT, as in the
  Purchases report; payments recorded on a purchase are only noted. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  System.UITypes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  Vcl.Buttons, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Mask, Data.DB,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.DApt,
  FireDAC.Comp.Client, RzEdit, RzButton, uPrinting, uReceiptReport;

type
  TfrmEndOfDay = class(TForm)
    pnTop: TPanel;
    lblDate: TLabel;
    edDate: TRzDateTimeEdit;
    btnRefresh: TRzBitBtn;
    btnPrint: TRzBitBtn;
    btnClose: TBitBtn;
    lvLines: TListView;
    procedure FormCreate(Sender: TObject);
    procedure btnRefreshClick(Sender: TObject);
    procedure btnPrintClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure edDateChange(Sender: TObject);
    procedure lvLinesCustomDrawItem(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure lvLinesCustomDrawSubItem(Sender: TCustomListView; Item: TListItem;
      SubItem: Integer; State: TCustomDrawState; var DefaultDraw: Boolean);
  private
    FLines: TArray<TPrintLine>;
    FDate: TDate;
    procedure BuildLines(D: TDate);
    procedure ShowLines;
    procedure SetLineFont(Canvas: TCanvas; Item: TListItem);
  end;

var
  frmEndOfDay: TfrmEndOfDay;

implementation

{$R *.dfm}

uses PawnDM, PawnGlobal, uPawnDialogs;

const
  NotVoidedTran =
    ' and COALESCE(t.TRAN_STATUS, ''A'') <> ''V'' and COALESCE(t.TRAN_CLOSE_REASON, 0) <> 1' +
    ' and t.TRAN_VOID_DATE IS NULL';

function Money(const C: Currency): string;
begin
  if C < 0 then
    Result := FormatCurr('-$,0.00', -C)
  else
    Result := FormatCurr('$,0.00', C);
end;

function OpenForDate(const SQL: string; D: TDate): TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  try
    Result.Connection := DM.ConnFB;
    Result.FetchOptions.Mode := fmAll;
    Result.SQL.Text := SQL;
    Result.ParamByName('D').DataType := ftDate;
    Result.ParamByName('D').AsDate := D;
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

{ ---- the figures ----------------------------------------------------------- }

procedure TfrmEndOfDay.BuildLines(D: TDate);
var
  Lines: TArray<TPrintLine>;
  Q: TFDQuery;
  SaleCount, RefundCount, N: integer;
  SalesTotal, Subtotal, Discount, Tax, CashSales, NonCashSales: Currency;
  RefundTotal, CashRefunds: Currency;
  PawnPay, PawnInt, PawnPrinc, LayPay, PurchPay: Currency;
  PawnPayCount, LayPayCount, PurchPayCount, LoanCount, PurchCount: integer;
  Loans, Purchases, Expected: Currency;
  ByType: TArray<TPrintLine>;

  procedure Add(Style: TPrintLineStyle; const Text: string; Count: integer = -1;
    const Amount: string = '');
  var
    L: TPrintLine;
  begin
    L.Style := Style;
    L.Text := Text;
    if Count >= 0 then
      L.Count := IntToStr(Count)
    else
      L.Count := '';
    L.Amount := Amount;
    Lines := Lines + [L];
  end;

  function IsCash(const PayType: string): boolean;
  begin
    Result := SameText(Trim(PayType), 'Cash');
  end;

begin
  Lines := nil;
  ByType := nil;

  // Sales: every ticket dated D (also one voided later: it was sold that day).
  SaleCount := 0; SalesTotal := 0; Subtotal := 0; Discount := 0; Tax := 0;
  CashSales := 0; NonCashSales := 0;
  Q := OpenForDate(
    'select COALESCE(pt.PAYMENT_TYPE, ''Cash'') as PAY_TYPE, COALESCE(s.PAY_TYPE_NO, 1) as PAY_TYPE_NO, ' +
    '       count(*) as CNT, COALESCE(sum(s.SUBTOTAL), 0) as SUBTOTAL, ' +
    '       COALESCE(sum(s.DISCOUNT_AMOUNT), 0) as DISCOUNT, COALESCE(sum(s.TAX_AMOUNT), 0) as TAX, ' +
    '       COALESCE(sum(s.TOTAL), 0) as TOTAL ' +
    'from SALES s left join PAYMENT_TYPES pt on pt.PAY_TYPE_NO = s.PAY_TYPE_NO ' +
    'where s.SALE_DATE = :D ' +
    'group by 1, 2 order by 2', D);
  try
    while not Q.Eof do
      begin
        N := Q.FieldByName('CNT').AsInteger;
        Inc(SaleCount, N);
        Subtotal := Subtotal + Q.FieldByName('SUBTOTAL').AsCurrency;
        Discount := Discount + Q.FieldByName('DISCOUNT').AsCurrency;
        Tax := Tax + Q.FieldByName('TAX').AsCurrency;
        SalesTotal := SalesTotal + Q.FieldByName('TOTAL').AsCurrency;
        if IsCash(Q.FieldByName('PAY_TYPE').AsString) then
          CashSales := CashSales + Q.FieldByName('TOTAL').AsCurrency
        else
          NonCashSales := NonCashSales + Q.FieldByName('TOTAL').AsCurrency;
        SetLength(ByType, Length(ByType) + 1);
        ByType[High(ByType)].Style := plNormal;
        ByType[High(ByType)].Text := '   Paid by ' + Q.FieldByName('PAY_TYPE').AsString;
        ByType[High(ByType)].Count := IntToStr(N);
        ByType[High(ByType)].Amount := Money(Q.FieldByName('TOTAL').AsCurrency);
        Q.Next;
      end;
  finally
    Q.Free;
  end;

  // Refunds: tickets voided on D, whatever day they were sold.
  RefundCount := 0; RefundTotal := 0; CashRefunds := 0;
  Q := OpenForDate(
    'select COALESCE(pt.PAYMENT_TYPE, ''Cash'') as PAY_TYPE, count(*) as CNT, ' +
    '       COALESCE(sum(s.TOTAL), 0) as TOTAL ' +
    'from SALES s left join PAYMENT_TYPES pt on pt.PAY_TYPE_NO = s.PAY_TYPE_NO ' +
    'where s.SALE_STATUS = ''V'' and CAST(s.VOID_DATE AS DATE) = :D ' +
    'group by 1', D);
  try
    while not Q.Eof do
      begin
        Inc(RefundCount, Q.FieldByName('CNT').AsInteger);
        RefundTotal := RefundTotal + Q.FieldByName('TOTAL').AsCurrency;
        if IsCash(Q.FieldByName('PAY_TYPE').AsString) then
          CashRefunds := CashRefunds + Q.FieldByName('TOTAL').AsCurrency;
        Q.Next;
      end;
  finally
    Q.Free;
  end;

  // Payments received on D, by transaction type.
  PawnPay := 0; PawnInt := 0; PawnPrinc := 0; LayPay := 0; PurchPay := 0;
  PawnPayCount := 0; LayPayCount := 0; PurchPayCount := 0;
  Q := OpenForDate(
    'select t.TRAN_TYPE, count(*) as CNT, COALESCE(sum(p.PAY_AMOUNT), 0) as TOTAL, ' +
    '       COALESCE(sum(p.PAY_INTEREST), 0) as INTEREST, COALESCE(sum(p.PAY_PRINCIPAL), 0) as PRINCIPAL ' +
    'from PAYMENTS p join TRANSACTIONS t on t.TRANSACTION_NO = p.TRANSACTION_NO ' +
    'where p.PAY_DATE = :D ' +
    'group by 1', D);
  try
    while not Q.Eof do
      begin
        if Q.FieldByName('TRAN_TYPE').AsString = TranPawn then
          begin
            PawnPayCount := Q.FieldByName('CNT').AsInteger;
            PawnPay := Q.FieldByName('TOTAL').AsCurrency;
            PawnInt := Q.FieldByName('INTEREST').AsCurrency;
            PawnPrinc := Q.FieldByName('PRINCIPAL').AsCurrency;
          end
        else if Q.FieldByName('TRAN_TYPE').AsString = TranLayaway then
          begin
            LayPayCount := Q.FieldByName('CNT').AsInteger;
            LayPay := Q.FieldByName('TOTAL').AsCurrency;
          end
        else if Q.FieldByName('TRAN_TYPE').AsString = TranPurchase then
          begin
            PurchPayCount := Q.FieldByName('CNT').AsInteger;
            PurchPay := Q.FieldByName('TOTAL').AsCurrency;
          end;
        Q.Next;
      end;
  finally
    Q.Free;
  end;

  // Money out on D: new pawn loans and purchases, not voided.
  LoanCount := 0; Loans := 0; PurchCount := 0; Purchases := 0;
  Q := OpenForDate(
    'select t.TRAN_TYPE, count(*) as CNT, COALESCE(sum(t.TRAN_PAWN_AMOUNT), 0) as TOTAL ' +
    'from TRANSACTIONS t ' +
    'where t.TRAN_DATE = :D and t.TRAN_TYPE in (''P'', ''U'')' + NotVoidedTran + ' ' +
    'group by 1', D);
  try
    while not Q.Eof do
      begin
        if Q.FieldByName('TRAN_TYPE').AsString = TranPawn then
          begin
            LoanCount := Q.FieldByName('CNT').AsInteger;
            Loans := Q.FieldByName('TOTAL').AsCurrency;
          end
        else
          begin
            PurchCount := Q.FieldByName('CNT').AsInteger;
            Purchases := Q.FieldByName('TOTAL').AsCurrency;
          end;
        Q.Next;
      end;
  finally
    Q.Free;
  end;

  Expected := CashSales - CashRefunds + PawnPay + LayPay - Loans - Purchases;

  // ---- the lines (screen and print) ----
  Add(plHeading, 'SALES');
  Add(plNormal, 'Sale tickets', SaleCount, Money(SalesTotal));
  Add(plNormal, '   Subtotal', -1, Money(Subtotal));
  Add(plNormal, '   Discounts', -1, Money(-Discount));
  Add(plNormal, '   Tax', -1, Money(Tax));
  Lines := Lines + ByType;
  Add(plNormal, 'Voided tickets (refunds)', RefundCount, Money(-RefundTotal));

  Add(plHeading, 'PAYMENTS RECEIVED');
  Add(plNormal, 'Pawn payments', PawnPayCount, Money(PawnPay));
  Add(plNormal, '   Interest', -1, Money(PawnInt));
  Add(plNormal, '   Principal', -1, Money(PawnPrinc));
  Add(plNormal, 'Layaway payments', LayPayCount, Money(LayPay));

  Add(plHeading, 'MONEY OUT');
  Add(plNormal, 'New pawn loans', LoanCount, Money(-Loans));
  Add(plNormal, 'Purchases', PurchCount, Money(-Purchases));

  Add(plTotal, 'EXPECTED CASH', -1, Money(Expected));

  Add(plNote, 'Cash in: cash sales, pawn and layaway payments. Cash out: cash refunds, new loans, purchases.');
  Add(plNote, 'Pawn and layaway payments are counted as cash.');
  if NonCashSales <> 0 then
    Add(plNote, Format('Non-cash sales (%s) are not in expected cash.', [Money(NonCashSales)]));
  if PurchPayCount > 0 then
    Add(plNote, Format('%d payment(s) recorded on purchases (%s) are not counted; the purchase amount is.',
                       [PurchPayCount, Money(PurchPay)]));

  FLines := Lines;
  FDate := D;
end;

{ ---- screen ---------------------------------------------------------------- }

procedure TfrmEndOfDay.FormCreate(Sender: TObject);
begin
  edDate.Date := Date;
  btnPrint.ImageIndex := ReceiptButtonImage(pdEndOfDay);
  btnRefreshClick(nil);
end;

procedure TfrmEndOfDay.btnRefreshClick(Sender: TObject);
begin
  Screen.Cursor := crHourGlass;
  try
    BuildLines(Trunc(edDate.Date));
    ShowLines;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TfrmEndOfDay.edDateChange(Sender: TObject);
begin
  if (edDate.Date > 0) and (Trunc(edDate.Date) <> FDate) and Visible then
    btnRefreshClick(nil);
end;

procedure TfrmEndOfDay.ShowLines;
var
  I: integer;
  Item: TListItem;
begin
  lvLines.Items.BeginUpdate;
  try
    lvLines.Items.Clear;
    for I := 0 to High(FLines) do
      begin
        Item := lvLines.Items.Add;
        Item.Caption := FLines[I].Text;
        Item.SubItems.Add(FLines[I].Count);
        Item.SubItems.Add(FLines[I].Amount);
        Item.Data := Pointer(NativeInt(Ord(FLines[I].Style)));
      end;
  finally
    lvLines.Items.EndUpdate;
  end;
  Caption := 'End of Day - ' + FormatDateTime('dddd, mmmm d, yyyy', FDate);
end;

procedure TfrmEndOfDay.SetLineFont(Canvas: TCanvas; Item: TListItem);
begin
  case TPrintLineStyle(NativeInt(Item.Data)) of
    plHeading:
      Canvas.Font.Style := [fsBold];
    plTotal:
      begin
        Canvas.Font.Style := [fsBold];
        Canvas.Font.Size := Canvas.Font.Size + 2;
      end;
    plNote:
      begin
        Canvas.Font.Style := [fsItalic];
        Canvas.Font.Color := clGrayText;
      end;
  end;
end;

procedure TfrmEndOfDay.lvLinesCustomDrawItem(Sender: TCustomListView; Item: TListItem;
  State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  SetLineFont(Sender.Canvas, Item);
end;

procedure TfrmEndOfDay.lvLinesCustomDrawSubItem(Sender: TCustomListView; Item: TListItem;
  SubItem: Integer; State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  SetLineFont(Sender.Canvas, Item);
end;

{ ---- print ----------------------------------------------------------------- }

procedure TfrmEndOfDay.btnPrintClick(Sender: TObject);
var
  T: TPrintTarget;
begin
  if Length(FLines) = 0 then
    exit;
  if not GetPrintTarget(pdEndOfDay, T, Self) then
    exit;
  Screen.Cursor := crHourGlass;
  try
    PrintLines(T, 'End of Day',
      [DM.qryStoreSTORE_NAME.AsString,
       'END OF DAY',
       FormatDateTime('dddd, mmmm d, yyyy', FDate),
       'Printed ' + FormatDateTime('mm/dd/yyyy hh:nn', Now)],
      FLines);
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TfrmEndOfDay.btnCloseClick(Sender: TObject);
begin
  Close;
end;

end.
