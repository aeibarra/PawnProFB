unit ReportsDM;

interface

uses
  System.SysUtils, System.Classes, ppProd, ppClass, ppReport, ppComm, ppRelatv,
  ppDB, ppDBPipe, Data.DB, DateUtils, ppBands, ppCache, ppDesignLayer,
  ppParameter, ppPrnabl, ppCtrls, ppVar, ppStrtch, ppMemo, ppSubRpt,
  FireDAC.Comp.Client, FireDAC.Stan.Param, FireDAC.Stan.Intf,
  FireDAC.Stan.Option, FireDAC.Stan.Error, FireDAC.DatS, FireDAC.Phys.Intf,
  FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt, FireDAC.Comp.DataSet, uPrinting;

type
  TDMReports = class(TDataModule)
    qryPrnPayReceipt: TFDQuery;
    dsPrnPayReceipt: TDataSource;
    plPrnPayReceipt: TppDBPipeline;
    RepPrintPayReceipt: TppReport;
    ppParameterList1: TppParameterList;
    ppDesignLayers1: TppDesignLayers;
    ppDesignLayer1: TppDesignLayer;
    ppHeaderBand1: TppHeaderBand;
    ppDetailBand1: TppDetailBand;
    ppFooterBand1: TppFooterBand;
    ppDBText139: TppDBText;
    ppDBText140: TppDBText;
    ppDBText141: TppDBText;
    ppDBText142: TppDBText;
    ppDBText156: TppDBText;
    ppDBText1: TppDBText;
    DBPStoreInfo: TppDBPipeline;
    qryPrnPayReceiptTransactionNo: TIntegerField;
    qryPrnPayReceiptPayDate: TDateField;
    qryPrnPayReceiptPayInterest: TFloatField;
    qryPrnPayReceiptPayPrincipal: TFloatField;
    qryPrnPayReceiptTranDate: TDateField;
    qryPrnPayReceiptTranPawnAmount: TFloatField;
    qryPrnPayReceiptTranTicketNo: TWideStringField;
    qryPrnPayReceiptPrincBalance: TFloatField;
    qryPrnPayReceiptCustFirst: TWideStringField;
    qryPrnPayReceiptCustMid: TWideStringField;
    qryPrnPayReceiptCustLast: TWideStringField;
    qryPrnPayReceiptCustPhCell: TWideStringField;
    qryPrnPayReceiptCustPhHome: TWideStringField;
    qryPrnPayReceiptCustPhBussiness: TWideStringField;
    qryPrnPayReceiptcFullName: TWideStringField;
    ppDBText2: TppDBText;
    ppDBText3: TppDBText;
    ppLabel1: TppLabel;
    qryPrnPayReceiptcCustomerPhones: TWideStringField;
    qryPrnPayReceiptcCustId: TWideStringField;
    qryPrnPayReceiptCustFlDrvLic: TWideStringField;
    qryPrnPayReceiptCustIDType: TWideStringField;
    qryPrnPayReceiptCustID: TWideStringField;
    qryPrnPayReceiptCustIDAgencyState: TWideStringField;
    ppDBText4: TppDBText;
    qryTranItems: TFDQuery;
    dsTranItems: TDataSource;
    qryTranItemsDescription: TWideStringField;
    qryTranItemsKT: TFloatField;
    qryTranItemsWeight: TFloatField;
    qryTranItemsWUnit: TWideStringField;
    ppLine1: TppLine;
    qryTranItemsInvItemCount: TIntegerField;
    ppLabel2: TppLabel;
    ppDBText5: TppDBText;
    dbpTranItems: TppDBPipeline;
    ppLabel3: TppLabel;
    ppDBText6: TppDBText;
    ppLabel4: TppLabel;
    ppLabel5: TppLabel;
    ppDBText7: TppDBText;
    ppDBText8: TppDBText;
    ppDBText9: TppDBText;
    ppMemo1: TppMemo;
    ppMemo2: TppMemo;
    ppLine2: TppLine;
    ppLine3: TppLine;
    ppLabel6: TppLabel;
    ppLabel7: TppLabel;
    ppLabel8: TppLabel;
    ppDBText10: TppDBText;
    qryPrnPayReceiptPayAmount: TFloatField;
    ppLabel9: TppLabel;
    ppDBText11: TppDBText;
    ppDBText12: TppDBText;
    ppPageSummaryBand1: TppPageSummaryBand;
    qryPrnPayReceiptcDueDate: TDateTimeField;
    rptEnvelopeItemLabel: TppReport;
    dbpEnvelopeItemLabel: TppDBPipeline;
    qryInvItem: TFDQuery;
    dsInvItem: TDataSource;
    ppParameterList2: TppParameterList;
    ppDesignLayers2: TppDesignLayers;
    ppDesignLayer2: TppDesignLayer;
    qryInvItemDescription: TWideStringField;
    qryInvItemWeight: TFloatField;
    qryInvItemKT: TFloatField;
    qryInvItemSizeLength: TFloatField;
    qryInvItemTranDate: TDateField;
    qryInvItemTranTicketNo: TWideStringField;
    qryInvItemCustFirst: TWideStringField;
    qryInvItemCustMid: TWideStringField;
    qryInvItemCustLast: TWideStringField;
    qryInvItemcFullName: TWideStringField;
    ppDetailBand2: TppDetailBand;
    ppDBText13: TppDBText;
    ppDBText14: TppDBText;
    ppDBText15: TppDBText;
    ppDBText16: TppDBText;
    ppDBText17: TppDBText;
    ppDBText18: TppDBText;
    ppDBText19: TppDBText;
    ppDBText20: TppDBText;
    qryInvItemcKT: TWideStringField;
    qryInvItemTranType: TWideStringField;
    qryInvItemQty: TIntegerField;
    ppDBText21: TppDBText;
    ppLabel10: TppLabel;
    lblItemPos: TppLabel;
    dbpLayawayInfo: TppDBPipeline;
    RepLayawayRcpt: TppReport;
    dbpStore: TppDBPipeline;
    qryLayawayRcpt: TFDQuery;
    dsLayawayRcpt: TDataSource;
    ppHeaderBand2: TppHeaderBand;
    ppDetailBand3: TppDetailBand;
    ppLabel11: TppLabel;
    qryLayawayRcptCustNo: TIntegerField;
    qryLayawayRcptCustLast: TWideStringField;
    qryLayawayRcptCustFirst: TWideStringField;
    qryLayawayRcptCustMid: TWideStringField;
    qryLayawayRcptCustAddr: TWideStringField;
    qryLayawayRcptCustApt: TWideStringField;
    qryLayawayRcptCustCity: TWideStringField;
    qryLayawayRcptCustState: TWideStringField;
    qryLayawayRcptCustZip: TWideStringField;
    qryLayawayRcptCustPhoneNumber: TWideStringField;
    qryLayawayRcptItemDescription: TWideStringField;
    qryLayawayRcptWeight: TFloatField;
    qryLayawayRcptWeightUnit: TWideStringField;
    qryLayawayRcptTranDate: TDateField;
    qryLayawayRcptTranMaturity: TDateField;
    qryLayawayRcptTranPawnAmount: TFloatField;
    qryLayawayRcptTranSalesTax: TFloatField;
    qryLayawayRcptTotalAmount: TFloatField;
    qryLayawayRcptTranTicketNo: TWideStringField;
    ppDBText22: TppDBText;
    ppDBText23: TppDBText;
    ppLine4: TppLine;
    ppLabel12: TppLabel;
    ppLabel13: TppLabel;
    ppLine5: TppLine;
    ppDBText24: TppDBText;
    ppDBText25: TppDBText;
    ppDBText26: TppDBText;
    ppDBText27: TppDBText;
    ppLabel14: TppLabel;
    ppLabel15: TppLabel;
    ppLabel16: TppLabel;
    ppDBText28: TppDBText;
    ppDBText29: TppDBText;
    ppDBText30: TppDBText;
    ppDBText31: TppDBText;
    ppLabel17: TppLabel;
    ppLine6: TppLine;
    ppDBText32: TppDBText;
    ppDBText33: TppDBText;
    qryLayawayRcptUnitPrice: TFMTBCDField;
    ppDBText34: TppDBText;
    ppLabel18: TppLabel;
    ppLabel19: TppLabel;
    ppLabel20: TppLabel;
    qryLayawayRcptcCustName: TWideStringField;
    qryLayawayRcptcFPhone: TWideStringField;
    qryLayawayRcptcWeightUnit: TWideStringField;
    ppLabel21: TppLabel;
    ppLabel22: TppLabel;
    qryLayawayRcptcSalesTax: TCurrencyField;
    qryLayawayRcptcTotalItemCost: TCurrencyField;
    ppDBText35: TppDBText;
    ppDBText36: TppDBText;
    ppSummaryBand1: TppSummaryBand;
    ppLine7: TppLine;
    ppLine8: TppLine;
    ppLabel23: TppLabel;
    ppLabel24: TppLabel;
    ppLabel25: TppLabel;
    ppLabel26: TppLabel;
    lblLayawaySubTotal: TppLabel;
    ppLabel27: TppLabel;
    lblLayawayTotal: TppLabel;
    ppLabel28: TppLabel;
    lblLayawayBalance: TppLabel;
    ppSubReportPayments: TppSubReport;
    ppChildReport1: TppChildReport;
    ppDesignLayers4: TppDesignLayers;
    ppDesignLayer4: TppDesignLayer;
    ppDetailBand4: TppDetailBand;
    qryLayawayPayments: TFDQuery;
    dsLayawayPayments: TDataSource;
    dbpLayawayPayments: TppDBPipeline;
    ppLabel29: TppLabel;
    ppLabel30: TppLabel;
    ppDBText37: TppDBText;
    ppDBText38: TppDBText;
    ppLine9: TppLine;
    ppDBCalc1: TppDBCalc;
    ppTitleBand1: TppTitleBand;
    ppSummaryBand2: TppSummaryBand;
    qryLayawayPaymentsPaymentNo: TIntegerField;
    qryLayawayPaymentsPayDate: TDateField;
    qryLayawayPaymentsPayAmount: TFloatField;
    qryLayawayPaymentsPrincBalance: TFloatField;
    ppDBText39: TppDBText;
    ppLabel31: TppLabel;
    ppLine11: TppLine;
    ppFooterBand2: TppFooterBand;
    ppLabel32: TppLabel;
    ppLabel33: TppLabel;
    ppSystemVariable1: TppSystemVariable;
    ppLabel34: TppLabel;
    ppLine10: TppLine;
    ppLabel35: TppLabel;
    ppShape1: TppShape;
    ppLabel36: TppLabel;
    ppDBText40: TppDBText;
    lbPrnRcvDate: TppLabel;
    qryLayawayRcptTranStatus: TWideStringField;
    qryLayawayRcptDDate: TDateField;
    procedure qryPrnPayReceiptCalcFields(DataSet: TDataSet);
    procedure qryInvItemCalcFields(DataSet: TDataSet);
    procedure qryLayawayRcptCalcFields(DataSet: TDataSet);
    procedure lblLayawaySubTotalGetText(Sender: TObject; var Text: string);
    procedure ppLabel27GetText(Sender: TObject; var Text: string);
    procedure lblLayawayTotalGetText(Sender: TObject; var Text: string);
    procedure lblLayawayBalanceGetText(Sender: TObject; var Text: string);
    procedure lbPrnRcvDateGetText(Sender: TObject; var Text: string);
  private
    LayawayBalance: Currency;
    function CalcPaymentDueDate(const PawnDate, LastPaymentDate: TDateTime): TDateTime;
    { The receipt versions not designed yet (uPrinting.ReceiptVersionDesigned):
      each prints nothing and says so. When a layout is designed, its stub's
      body becomes the real print, to T.PrinterName (80 mm: no tray). }
    procedure ReceiptNotDesigned(const Version: string; const T: TPrintTarget);
    procedure PrintPaymentReceipt80mm(PaymentNo: integer; const T: TPrintTarget);
    procedure PrintLayawayReceipt80mm(TransactionNo: integer; const T: TPrintTarget);
    procedure PrintPurchasePayoutLetter(PaymentNo: integer; const T: TPrintTarget);
    procedure PrintPurchasePayout80mm(PaymentNo: integer; const T: TPrintTarget);
    procedure PrintSaleReceiptLetter(TicketNo: integer; const T: TPrintTarget; Reprint: boolean);
    procedure PrintSaleReceipt80mm(TicketNo: integer; const T: TPrintTarget; Reprint: boolean);
    procedure PrintSaleReceiptLines(TicketNo: integer; const T: TPrintTarget; Reprint: boolean);
  public
    procedure PrintToTray(const AReport: TppReport; const APrinterName, ATrayName: string);
    { Receipts find their printer themselves (uPrinting); nothing prints, after
      a message, when this PC has none set up for them. }
    procedure PrintPaymentReceipt(PaymentNo: integer);
    procedure PrintLAYAWAYReceipt(TransactionNo: integer);
    { Reprint: printed again later (Sale Tickets); the receipt then says
      REPRINT and the print date, so it can't pass for the original. }
    procedure PrintSaleReceipt(TicketNo: integer; Reprint: boolean = False);
    { The payout slip for a payment on a purchase (money paid to the seller). }
    procedure PrintPurchasePayoutReceipt(PaymentNo: integer);
    { One label; the caller resolves the envelope label printer once for all. }
    procedure PrintItemEnvelopeLable(InvItemNo: integer; ItemPos, TotalItems: integer;
      const LabelPrinter: string);
  end;

var
  DMReports: TDMReports;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

uses System.Math, PawnDM, PawnGlobal, uPawnDialogs;

{$R *.dfm}

procedure TDMReports.lblLayawayBalanceGetText(Sender: TObject;
  var Text: string);
begin
  Text := Format('%m', [LayawayBalance]);
end;

procedure TDMReports.lblLayawaySubTotalGetText(Sender: TObject;
  var Text: string);
begin
  Text := Format('%m', [DM.qryTransactionsTRAN_PAWN_AMOUNT.AsCurrency]);
end;

procedure TDMReports.lblLayawayTotalGetText(Sender: TObject; var Text: string);
begin
  Text := Format('%m', [DM.qryTransactionscTotalSalesAmount.AsCurrency]);
end;

procedure TDMReports.lbPrnRcvDateGetText(Sender: TObject; var Text: string);
begin
  if (qryLayawayRcptTranStatus.AsString = TranStatus_Inactive) and (qryLayawayRcptDDate.AsDateTime > 0) then
    begin
      Text := FormatDateTime('mm/dd/yyyy', qryLayawayRcptDDate.AsDateTime);
    end
  else
    begin
      Text := '';
    end;
end;

procedure TDMReports.ppLabel27GetText(Sender: TObject; var Text: string);
begin
  Text := Format('%m', [DM.qryTransactionsTRAN_SALES_TAX.AsCurrency]);
end;

procedure TDMReports.PrintItemEnvelopeLable(InvItemNo: integer; ItemPos, TotalItems: integer;
  const LabelPrinter: string);
begin

  if InvItemNo <= 0 then
    exit;

  qryInvItem.Close;
  qryInvItem.Params.ParamByName('INV_ITEM_NO').AsInteger := InvItemNo;
  qryInvItem.Open;

  with rptEnvelopeItemLabel.PrinterSetup do
  begin
      // The envelope label printer set for this PC (it was hardcoded to
      // 'Brother QL-820NWB', whatever the setting said).
      PrinterName := LabelPrinter;   // inside 'with PrinterSetup'

      // DK-1201 Label Size
      PaperName   := '1.1" x 3.5"';

      // Small safety margins for Brother printers
      MarginLeft   := 0.00;
      MarginRight  := 0.00;
      MarginTop    := 0.00;
      MarginBottom := 0.00;
  end;

  lblItemPos.Caption := Format('%d of %d', [ItemPos, TotalItems]);

  rptEnvelopeItemLabel.PrintReport;
end;

procedure TDMReports.PrintToTray(const AReport: TppReport; const APrinterName, ATrayName: string);
var
  Bins: TArray<string>;
  HasTray: Boolean;
  S: string;
begin
  // Get available trays
  Bins := GetPrinterBinNames(APrinterName);

  // Decide whether the requested tray exists (case-insensitive compare)
  HasTray := False;
  for S in Bins do
    if SameText(S, ATrayName) then
    begin
      HasTray := True;
      Break;
    end;

  // Configure ReportBuilder for direct printing
  AReport.DeviceType := 'Printer';
  AReport.ShowPrintDialog := False;
  AReport.PrinterSetup.PrinterName := APrinterName;

  if HasTray then
    AReport.PrinterSetup.BinName := ATrayName  // exact name from the driver
  else
    AReport.PrinterSetup.BinName := '';        // fall back to printer default bin

  // (Optional) set paper/duplex/etc. here as needed
  // AReport.PrinterSetup.PaperName := 'Letter';
  // AReport.PrinterSetup.Duplex := dpVertical;

  AReport.Print;
end;

function TDMReports.CalcPaymentDueDate(const PawnDate, LastPaymentDate: TDateTime): TDateTime;
var
  Y, M, D: Word;
  TargetDay: Word;
begin
  DecodeDate(PawnDate, Y, M, TargetDay);

  // Step 1: one month after last payment
  Result := IncMonth(LastPaymentDate, 1);

  // Step 2: force day-of-month to match PawnDate�s day
  DecodeDate(Result, Y, M, D);
  if not TryEncodeDate(Y, M, TargetDay, Result) then
    // If that day doesn�t exist (e.g. pawned 31st ? April)
    Result := EndOfAMonth(Y, M);
end;

procedure TDMReports.PrintPaymentReceipt(PaymentNo: integer);
var
  T: TPrintTarget;
begin
  if not GetPrintTarget(pdPawnPaymentRcpt, T) then
    exit;

  DM.RefreshStoreQry;

  qryPrnPayReceipt.Close;
  qryPrnPayReceipt.Params.ParamByName('PAYMENT_NO').AsInteger := PaymentNo;
  qryPrnPayReceipt.Open;

  qryTranItems.Close;
  qryTranItems.Params.ParamByName('PAYMENT_NO').AsInteger := PaymentNo;
  qryTranItems.Open;

  if T.Thermal then
    PrintPaymentReceipt80mm(PaymentNo, T)
  else
    PrintToTray(RepPrintPayReceipt, T.PrinterName, T.Bin);
end;

procedure TDMReports.qryInvItemCalcFields(DataSet: TDataSet);
begin
  qryInvItemcFullName.AsString := GetFullName(qryInvItemCustFirst.AsString, qryInvItemCustMid.AsString, qryInvItemCustLast.AsString);
  if qryInvItemKT.AsFloat > 0 then
    qryInvItemcKT.AsString := FloatToStr(qryInvItemKT.AsFloat) + ' KT'
  else
    qryInvItemcKT.AsString := '';
end;

procedure TDMReports.qryLayawayRcptCalcFields(DataSet: TDataSet);
var
  Tax, Total: Currency;
begin
  qryLayawayRcptcCustName.AsString := GetFullName(qryLayawayRcptCustFirst.AsString,
                                                  qryLayawayRcptCustMid.AsString,
                                                  qryLayawayRcptCustLast.AsString);

  qryLayawayRcptcFPhone.AsString := FormatPhoneUSA(qryLayawayRcptCustPhoneNumber.AsString);

  if DM.clnWeigthUnits.Locate('WeigthUnitValue', qryLayawayRcptWeightUnit.AsString, []) then
    qryLayawayRcptcWeightUnit.AsString := DM.clnWeigthUnitsWeightUnit.AsString;

  CalcTaxAndTotal(qryLayawayRcptUnitPrice.AsCurrency, DM.qryStoreSALES_TAX_PERC.AsCurrency, Tax, Total);

  qryLayawayRcptcSalesTax.AsCurrency := Tax;
  qryLayawayRcptcTotalItemCost.AsCurrency := Total;
end;

procedure TDMReports.qryPrnPayReceiptCalcFields(DataSet: TDataSet);
begin
  qryPrnPayReceiptcFullName.AsString := GetFullName(qryPrnPayReceiptCustFirst.AsString, qryPrnPayReceiptCustMid.AsString, qryPrnPayReceiptCustLast.AsString);

  qryPrnPayReceiptcCustomerPhones.AsString := CombinePhones(' / ',  [qryPrnPayReceiptCustPhCell.AsString,
                                                                     qryPrnPayReceiptCustPhHome.AsString,
                                                                     qryPrnPayReceiptCustPhBussiness.AsString]);

  if (trim(qryPrnPayReceiptCustIDType.AsString) <> '') and (trim(qryPrnPayReceiptCustID.AsString) <> '') and (trim(qryPrnPayReceiptCustIDAgencyState.AsString) <> '') then
    begin
      qryPrnPayReceiptcCustId.AsString := trim(qryPrnPayReceiptCustIDAgencyState.AsString) + ' / ' +
                                          MaskCustomerID(trim(qryPrnPayReceiptCustIDType.AsString), trim(qryPrnPayReceiptCustID.AsString));
    end
  else
    begin
      qryPrnPayReceiptcCustId.AsString := MaskCustomerID('Florida DL', qryPrnPayReceiptCustFlDrvLic.AsString);
    end;

  qryPrnPayReceiptcDueDate.AsDateTime := CalcPaymentDueDate(qryPrnPayReceiptTranDate.AsDateTime , DM.LastPaymentForTransaction(qryPrnPayReceiptTransactionNo.AsInteger));
end;

procedure TDMReports.PrintLAYAWAYReceipt(TransactionNo: integer);
var
  T: TPrintTarget;
begin
  if not GetPrintTarget(pdLayawayRcpt, T) then
    exit;

  qryLayawayRcpt.Close;
  qryLayawayRcpt.Params.ParamByName('TRANSACTION_NO').AsInteger := TransactionNo;
  qryLayawayRcpt.Open;

  LayawayBalance := OpenSQLStatementFB('select coalesce(SUM(PAY_AMOUNT), 0) as TotalPaid from PAYMENTS where TRANSACTION_NO = ' + DM.qryTransactionsTRANSACTION_NO.AsString);
  LayawayBalance := DM.qryTransactionscTotalSalesAmount.AsCurrency - LayawayBalance;

  qryLayawayPayments.Close;
  qryLayawayPayments.Params.ParamByName('TRANSACTION_NO').AsInteger := DM.qryTransactionsTRANSACTION_NO.AsInteger;
  qryLayawayPayments.Open;

  ppSubReportPayments.Visible := qryLayawayPayments.RecordCount > 0;

  if T.Thermal then
    PrintLayawayReceipt80mm(TransactionNo, T)
  else
    PrintToTray(RepLayawayRcpt, T.PrinterName, T.Bin);
end;

{ A sale ticket (SALES / SALE_LINES, SALE_TICKET_NO), Letter or 80 mm as the
  store chose. Both versions are still to be designed. }
procedure TDMReports.PrintSaleReceipt(TicketNo: integer; Reprint: boolean);
var
  T: TPrintTarget;
begin
  if not GetPrintTarget(pdSaleRcpt, T) then
    exit;
  if T.Thermal then
    PrintSaleReceipt80mm(TicketNo, T, Reprint)
  else
    PrintSaleReceiptLetter(TicketNo, T, Reprint);
end;

{ The payout slip of a purchase: customer, purchase ticket, items, amount
  paid out, signature line. Both versions are still to be designed. }
procedure TDMReports.PrintPurchasePayoutReceipt(PaymentNo: integer);
var
  T: TPrintTarget;
begin
  if not GetPrintTarget(pdPurchasePayoutRcpt, T) then
    exit;
  if T.Thermal then
    PrintPurchasePayout80mm(PaymentNo, T)
  else
    PrintPurchasePayoutLetter(PaymentNo, T);
end;

{ ---- receipt versions not designed yet ------------------------------------ }

procedure TDMReports.ReceiptNotDesigned(const Version: string; const T: TPrintTarget);
begin
  PawnInfo(Format('The %s is not designed yet, so nothing was printed.'#13#10#13#10 +
                  'When it is, it will print on "%s".', [Version, T.PrinterName]),
           'Print');
end;

{ ---- 80 mm receipts (PrintLines) ----------------------------------------- }

procedure AddLine(var Lines: TArray<TPrintLine>; Style: TPrintLineStyle; const Text: string;
  const Count: string = ''; const Amount: string = '');
var
  L: TPrintLine;
begin
  L.Style := Style;
  L.Text := Text;
  L.Count := Count;
  L.Amount := Amount;
  Lines := Lines + [L];
end;

function MoneyText(const C: Currency): string;
begin
  if C < 0 then
    Result := FormatCurr('-$,0.00', -C)
  else
    Result := FormatCurr('$,0.00', C);
end;

function DateText(F: TField): string;
begin
  if F.IsNull then
    Result := ''
  else
    Result := FormatDateTime('mm/dd/yyyy', F.AsDateTime);
end;

// Address and phone under the store name (PrintLines prints the name).
procedure AddStoreHeader(var Lines: TArray<TPrintLine>);
begin
  if Trim(DM.qryStoreSTORE_ADDR.AsString) <> '' then
    AddLine(Lines, plCenter, Trim(DM.qryStoreSTORE_ADDR.AsString));
  if Trim(DM.qryStoreSTORE_CITY_ST_ZIP.AsString) <> '' then
    AddLine(Lines, plCenter, Trim(DM.qryStoreSTORE_CITY_ST_ZIP.AsString));
  if Trim(DM.qryStoreSTORE_PHONE.AsString) <> '' then
    AddLine(Lines, plCenter, FormatPhoneUSA(DM.qryStoreSTORE_PHONE.AsString));
  AddLine(Lines, plCenter, '');
end;

{ The 80 mm pawn payment receipt: the same information as the Letter one
  (RepPrintPayReceipt), from the same queries, opened by PrintPaymentReceipt. }
procedure TDMReports.PrintPaymentReceipt80mm(PaymentNo: integer; const T: TPrintTarget);
var
  Lines: TArray<TPrintLine>;
  S: string;
begin
  Lines := nil;
  AddStoreHeader(Lines);
  AddLine(Lines, plCenterBold, 'PAWN PAYMENT RECEIPT');
  AddLine(Lines, plCenter, 'Ticket No. ' + qryPrnPayReceiptTranTicketNo.AsString);
  AddLine(Lines, plCenter, 'Payment date ' + DateText(qryPrnPayReceiptPayDate));

  AddLine(Lines, plHeading, 'Customer');
  AddLine(Lines, plNormal, qryPrnPayReceiptcFullName.AsString);
  if Trim(qryPrnPayReceiptcCustomerPhones.AsString) <> '' then
    AddLine(Lines, plNormal, qryPrnPayReceiptcCustomerPhones.AsString);
  if Trim(qryPrnPayReceiptcCustId.AsString) <> '' then
    AddLine(Lines, plNormal, 'ID ' + qryPrnPayReceiptcCustId.AsString);

  AddLine(Lines, plHeading, 'Pawn');
  AddLine(Lines, plNormal, 'Pawn date', '', DateText(qryPrnPayReceiptTranDate));
  AddLine(Lines, plNormal, 'Pawn amount', '', MoneyText(qryPrnPayReceiptTranPawnAmount.AsCurrency));
  if not qryTranItems.IsEmpty then
    begin
      AddLine(Lines, plHeading, 'Items', 'Qty');
      qryTranItems.First;
      while not qryTranItems.Eof do
        begin
          S := Trim(qryTranItemsDescription.AsString);
          if qryTranItemsKT.AsFloat > 0 then
            S := S + ' ' + FormatFloat('0.##', qryTranItemsKT.AsFloat) + 'K';
          if qryTranItemsWeight.AsFloat > 0 then
            S := S + ' ' + FormatFloat('0.##', qryTranItemsWeight.AsFloat) + qryTranItemsWUnit.AsString;
          AddLine(Lines, plNormal, S, IntToStr(qryTranItemsInvItemCount.AsInteger));
          qryTranItems.Next;
        end;
    end;

  AddLine(Lines, plHeading, 'Payment');
  AddLine(Lines, plNormal, 'Interest', '', MoneyText(qryPrnPayReceiptPayInterest.AsCurrency));
  AddLine(Lines, plNormal, 'Principal', '', MoneyText(qryPrnPayReceiptPayPrincipal.AsCurrency));
  AddLine(Lines, plTotal, 'AMOUNT PAID', '', MoneyText(qryPrnPayReceiptPayAmount.AsCurrency));
  AddLine(Lines, plNormal, 'Principal balance', '', MoneyText(qryPrnPayReceiptPrincBalance.AsCurrency));
  if qryPrnPayReceiptPrincBalance.AsCurrency > 0 then
    AddLine(Lines, plNormal, 'Next payment due', '', DateText(qryPrnPayReceiptcDueDate));
  AddLine(Lines, plCenter, '');
  AddLine(Lines, plCenter, 'Thank you!');

  PrintLines(T, 'Pawn Payment Receipt', [DM.qryStoreSTORE_NAME.AsString], Lines);
end;

{ The 80 mm layaway receipt: the same information as the Letter one
  (RepLayawayRcpt): items, tax and total, every payment so far, and the
  balance. Queries opened by PrintLAYAWAYReceipt; LayawayBalance set there. }
procedure TDMReports.PrintLayawayReceipt80mm(TransactionNo: integer; const T: TPrintTarget);
var
  Lines: TArray<TPrintLine>;
  Paid: Currency;
begin
  Lines := nil;
  qryLayawayRcpt.First;
  AddStoreHeader(Lines);
  AddLine(Lines, plCenterBold, 'LAYAWAY RECEIPT');
  AddLine(Lines, plCenter, 'Layaway No. ' + qryLayawayRcptTranTicketNo.AsString);
  AddLine(Lines, plCenter, 'Date ' + DateText(qryLayawayRcptTranDate));
  if LayawayBalance <= 0 then
    AddLine(Lines, plCenterBold, 'PAID IN FULL');

  AddLine(Lines, plHeading, 'Customer');
  AddLine(Lines, plNormal, qryLayawayRcptcCustName.AsString);
  if Trim(qryLayawayRcptcFPhone.AsString) <> '' then
    AddLine(Lines, plNormal, qryLayawayRcptcFPhone.AsString);

  AddLine(Lines, plHeading, 'Items', '', 'Price');
  while not qryLayawayRcpt.Eof do
    begin
      AddLine(Lines, plNormal, Trim(qryLayawayRcptItemDescription.AsString), '',
              MoneyText(qryLayawayRcptUnitPrice.AsCurrency));
      qryLayawayRcpt.Next;
    end;
  qryLayawayRcpt.First;
  AddLine(Lines, plHeading, 'Subtotal', '', MoneyText(qryLayawayRcptTranPawnAmount.AsCurrency));
  AddLine(Lines, plNormal, 'Tax', '', MoneyText(qryLayawayRcptTranSalesTax.AsCurrency));
  AddLine(Lines, plTotal, 'TOTAL', '', MoneyText(qryLayawayRcptTotalAmount.AsCurrency));

  Paid := 0;
  if not qryLayawayPayments.IsEmpty then
    begin
      AddLine(Lines, plHeading, 'Payments', '', 'Amount');
      qryLayawayPayments.First;
      while not qryLayawayPayments.Eof do
        begin
          AddLine(Lines, plNormal, DateText(qryLayawayPaymentsPayDate), '',
                  MoneyText(qryLayawayPaymentsPayAmount.AsCurrency));
          Paid := Paid + qryLayawayPaymentsPayAmount.AsCurrency;
          qryLayawayPayments.Next;
        end;
      AddLine(Lines, plNormal, 'Total paid', '', MoneyText(Paid));
    end;
  AddLine(Lines, plTotal, 'BALANCE', '', MoneyText(LayawayBalance));
  if (LayawayBalance > 0) and not qryLayawayRcptTranMaturity.IsNull then
    AddLine(Lines, plNormal, 'Pay in full by', '', DateText(qryLayawayRcptTranMaturity));
  AddLine(Lines, plCenter, '');
  AddLine(Lines, plCenter, 'Thank you!');

  PrintLines(T, 'Layaway Receipt', [DM.qryStoreSTORE_NAME.AsString], Lines);
end;

procedure TDMReports.PrintPurchasePayoutLetter(PaymentNo: integer; const T: TPrintTarget);
begin
  ReceiptNotDesigned('Letter purchase payout receipt', T);
end;

procedure TDMReports.PrintPurchasePayout80mm(PaymentNo: integer; const T: TPrintTarget);
begin
  ReceiptNotDesigned('80 mm purchase payout receipt', T);
end;

{ The sale receipt is a PrintLines listing (uPrinting), so Letter and 80 mm
  are the same lines; PrintLines lays them out for the paper. }
procedure TDMReports.PrintSaleReceiptLetter(TicketNo: integer; const T: TPrintTarget; Reprint: boolean);
begin
  PrintSaleReceiptLines(TicketNo, T, Reprint);
end;

procedure TDMReports.PrintSaleReceipt80mm(TicketNo: integer; const T: TPrintTarget; Reprint: boolean);
begin
  PrintSaleReceiptLines(TicketNo, T, Reprint);
end;

{ One sale ticket, from what was saved (SALES / SALE_LINES): store header,
  receipt number and date, each item (description, qty, price; its share of
  the discount when there is one), subtotal, discount, tax, total, paid by.
  A reprint says so, with the print date, so it can't pass for the original;
  a voided ticket says VOIDED. }
procedure TDMReports.PrintSaleReceiptLines(TicketNo: integer; const T: TPrintTarget; Reprint: boolean);
var
  Q: TFDQuery;
  Lines: TArray<TPrintLine>;
  SaleNo: integer;
  S: string;

  procedure Add(Style: TPrintLineStyle; const Text: string; const Count: string = '';
    const Amount: string = '');
  var
    L: TPrintLine;
  begin
    L.Style := Style;
    L.Text := Text;
    L.Count := Count;
    L.Amount := Amount;
    Lines := Lines + [L];
  end;

  function Money(const C: Currency): string;
  begin
    if C < 0 then
      Result := FormatCurr('-$,0.00', -C)
    else
      Result := FormatCurr('$,0.00', C);
  end;

begin
  Lines := nil;
  DM.RefreshStoreQry;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := DM.ConnFB;
    Q.SQL.Text :=
      'select s.SALE_NO, s.SALE_DATE, s.CREATED, s.SUBTOTAL, s.DISCOUNT_TYPE, s.DISCOUNT_VALUE, ' +
      '       s.DISCOUNT_AMOUNT, s.TAX_PERC, s.TAX_AMOUNT, s.TOTAL, s.SALE_STATUS, ' +
      '       COALESCE(pt.PAYMENT_TYPE, ''Cash'') as PAY_TYPE ' +
      'from SALES s left join PAYMENT_TYPES pt on pt.PAY_TYPE_NO = s.PAY_TYPE_NO ' +
      'where s.SALE_TICKET_NO = :T';
    Q.ParamByName('T').AsInteger := TicketNo;
    Q.Open;
    if Q.IsEmpty then
      begin
        PawnWarn(Format('Sale ticket %d was not found. Nothing was printed.', [TicketNo]), 'Print');
        exit;
      end;
    SaleNo := Q.FieldByName('SALE_NO').AsInteger;

    // Header
    if Trim(DM.qryStoreSTORE_ADDR.AsString) <> '' then
      Add(plCenter, Trim(DM.qryStoreSTORE_ADDR.AsString));
    if Trim(DM.qryStoreSTORE_CITY_ST_ZIP.AsString) <> '' then
      Add(plCenter, Trim(DM.qryStoreSTORE_CITY_ST_ZIP.AsString));
    if Trim(DM.qryStoreSTORE_PHONE.AsString) <> '' then
      Add(plCenter, FormatPhoneUSA(DM.qryStoreSTORE_PHONE.AsString));
    Add(plCenter, '');
    Add(plCenterBold, 'SALES RECEIPT');
    Add(plCenter, Format('Receipt No. %d', [TicketNo]));
    if Q.FieldByName('CREATED').IsNull then
      S := FormatDateTime('mm/dd/yyyy', Q.FieldByName('SALE_DATE').AsDateTime)
    else
      S := FormatDateTime('mm/dd/yyyy', Q.FieldByName('SALE_DATE').AsDateTime) +
           FormatDateTime('  hh:nn', Q.FieldByName('CREATED').AsDateTime);
    Add(plCenter, S);
    if Q.FieldByName('SALE_STATUS').AsString = SaleStatus_Voided then
      Add(plCenterBold, '*** VOIDED ***');
    if Reprint then
      Add(plCenterBold, 'REPRINT ' + FormatDateTime('mm/dd/yyyy hh:nn', Now));

    // Items
    Add(plHeading, 'Item', 'Qty', 'Price');
    with TFDQuery.Create(nil) do
      try
        Connection := DM.ConnFB;
        SQL.Text :=
          'select l.DESCRIPTION, l.ITEM_COUNT, l.SALE_PRICE, l.DISCOUNT_SHARE, i.INV_ITEM_BARCODE ' +
          'from SALE_LINES l left join INVENTORY_ITEMS i on i.INV_ITEM_NO = l.INV_ITEM_NO ' +
          'where l.SALE_NO = :S order by l.SALE_LINE_NO';
        ParamByName('S').AsInteger := SaleNo;
        Open;
        while not Eof do
          begin
            S := Trim(FieldByName('DESCRIPTION').AsString);
            if Trim(FieldByName('INV_ITEM_BARCODE').AsString) <> '' then
              S := Trim(FieldByName('INV_ITEM_BARCODE').AsString) + '  ' + S;
            Add(plNormal, S, IntToStr(Max(1, FieldByName('ITEM_COUNT').AsInteger)),
                Money(FieldByName('SALE_PRICE').AsCurrency));
            if FieldByName('DISCOUNT_SHARE').AsCurrency <> 0 then
              Add(plNote, '      discount', '', Money(-FieldByName('DISCOUNT_SHARE').AsCurrency));
            Next;
          end;
      finally
        Free;
      end;

    // Totals
    Add(plHeading, 'Subtotal', '', Money(Q.FieldByName('SUBTOTAL').AsCurrency));
    if Q.FieldByName('DISCOUNT_AMOUNT').AsCurrency <> 0 then
      begin
        if Q.FieldByName('DISCOUNT_TYPE').AsString = SaleDiscount_Percent then
          S := Format('Discount (%s%%)', [FormatFloat('0.##', Q.FieldByName('DISCOUNT_VALUE').AsFloat)])
        else
          S := 'Discount';
        Add(plNormal, S, '', Money(-Q.FieldByName('DISCOUNT_AMOUNT').AsCurrency));
      end;
    Add(plNormal, Format('Tax (%s%%)', [FormatFloat('0.##', Q.FieldByName('TAX_PERC').AsFloat)]), '',
        Money(Q.FieldByName('TAX_AMOUNT').AsCurrency));
    Add(plTotal, 'TOTAL', '', Money(Q.FieldByName('TOTAL').AsCurrency));
    Add(plNormal, 'Paid by ' + Q.FieldByName('PAY_TYPE').AsString);
    Add(plCenter, '');
    Add(plCenter, 'Thank you!');
  finally
    Q.Free;
  end;

  PrintLines(T, Format('Sales Receipt %d', [TicketNo]), [DM.qryStoreSTORE_NAME.AsString], Lines);
end;

end.
