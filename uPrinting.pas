unit uPrinting;

{ Where every printed document goes.

  A store sets up a few PHYSICAL printers per PC (PawnPro.ini [PRINTERS],
  per PC because each PC can see the same network printer under a different
  name), and every document is routed to one of them here. Screens never
  read printer names themselves: they ask CanPrint (show the button?) and
  GetPrintTarget (where, and is it there?).

    Printer            Documents
    -----------------  -----------------------------------------------------
    Page printer       police form (laser or dot-matrix: the store picks the
                       printer that matches its form type); Letter receipts
    Letter receipts    optional: another printer and/or tray for the Letter
                       receipts ("same as page printer" by default)
    Receipt (80 mm)    the receipts the store prints on 80 mm paper
    Envelope label     envelope item labels (1.1" x 3.5"), stuck on the pawn
                       envelope; used by one store
    Item tag           jewelry price tags (barbell labels), a label printer
                       such as a Zebra; the tag printing is not built yet

  Receipts (pawn payment, layaway, purchase payout, sale) each have two
  versions, Letter and 80 mm.
  The STORE chooses per receipt which one it uses (APP_STATE RCPT_PAPER_*,
  all PCs), because some stores keep their regular printers. A receipt set
  to 80 mm prints on this PC's receipt printer; a PC without one prints the
  Letter version instead, so no PC is left unable to print a receipt.
  Not designed yet (stubs in TDMReports that print nothing and say so): the
  three 80 mm versions and the Letter sale receipt.

  Lists and reports are not routed: they open in preview and print through
  the preview's print dialog, as before.

  Settings before 2026-11 were per document (POLICEREP, PAYRECEIPTPRN,
  LAYAWAYRCPTPRN, EnvelopeLabelPrinterName + Use* flags). They are read once
  to fill the new keys while SettingsVersion is missing, and never written
  again, so an upgrading PC keeps printing where it did. }

interface

uses
  System.SysUtils, Vcl.Controls;

type
  TPrintDoc = (pdPoliceForm, pdPawnPaymentRcpt, pdLayawayRcpt, pdPurchasePayoutRcpt,
               pdSaleRcpt, pdEndOfDay, pdEnvelopeLabel, pdPriceTag);
  // Receipt-like documents: a Letter and an 80 mm version, the store picks one.
  TReceiptDoc = pdPawnPaymentRcpt..pdEndOfDay;
  TReceiptPaper = (rpLetter, rp80mm);

  // This PC's printers (PawnPro.ini).
  TPrinterSettings = record
    PagePrinter, PagePrinterBin: string;
    LetterRcptPrinter: string;   // '' = same as the page printer
    LetterRcptBin: string;       // '' = the printer's default tray
    ReceiptPrinter: string;      // 80 mm
    EnvelopeLabelPrinter: string;
    TagPrinter: string;          // jewelry price tags (label printer, e.g. Zebra)
  end;

  // The store's choices, the same on every PC (APP_STATE).
  TStorePrintOptions = record
    Paper: array[TReceiptDoc] of TReceiptPaper; // APP_STATE RCPT_PAPER_*
  end;

  TPrintTarget = record
    PrinterName: string;
    Bin: string;            // '' = the printer's default tray
    Thermal: boolean;       // print the 80 mm version (else Letter / the only one)
    Why: string;            // when not resolved: what is missing, for the user
  end;

  // One line of a simple listing printed by PrintLines (End of Day).
  // plCenter / plCenterBold: a centered line (receipt header).
  TPrintLineStyle = (plNormal, plHeading, plTotal, plNote, plCenter, plCenterBold);
  TPrintLine = record
    Style: TPrintLineStyle;
    Text: string;
    Count: string;     // '' = none
    Amount: string;    // '' = none
  end;

const
  // Which receipt versions have a real layout; the others are stubs in
  // TDMReports that print nothing and say so. Shown in Printer Settings.
  // Flip an entry when its layout is designed.
  ReceiptVersionDesigned: array[TReceiptDoc, TReceiptPaper] of boolean =
    ((True,  True),     // pawn payment: Letter, 80 mm (80 mm: PrintLines, to check on the TM-T20IV)
     (True,  True),     // layaway (80 mm: PrintLines, to check on the TM-T20IV)
     (False, False),    // purchase payout
     (True,  True),     // sale (PrintLines; 80 mm still to check on the TM-T20IV)
     (True,  True));    // end of day (PrintLines, no ReportBuilder layout)

  // The documents listed in Printer Settings' "What prints where".
  PrintDocsListed: array[0..7] of TPrintDoc =
    (pdPoliceForm, pdPawnPaymentRcpt, pdLayawayRcpt, pdPurchasePayoutRcpt, pdSaleRcpt,
     pdEndOfDay, pdEnvelopeLabel, pdPriceTag);

  // The price tag printer can be set up already; printing the tags (the
  // Items screen's Print Labels buttons) is not built yet.
  PriceTagDesigned = False;

var
  // Loaded at startup (TDM), when the Clients screen opens, and after
  // Printer Settings.
  AppPrinterSettings: TPrinterSettings;
  AppStorePrintOptions: TStorePrintOptions;

function PrintDocName(Doc: TPrintDoc): string;
function IsReceiptDoc(Doc: TPrintDoc): boolean;

{ The receipt the Clients screen's Payments tab prints for a payment of this
  transaction type (TranPawn / TranPurchase / TranLayaway). False for any
  other type. The one place that maps a transaction to its payment receipt. }
function PaymentReceiptDoc(const TranType: string; out Doc: TPrintDoc): boolean;
function IsDotMatrixPoliceForm(PoliceFormType: integer): boolean;
function PrinterInstalled(const PrinterName: string): boolean;

{ This PC's printers from PawnPro.ini, and the store's choices from the DB. }
procedure ReloadPrinterSettings;
procedure SavePrinterSettings(const S: TPrinterSettings);
{ The receipt papers (APP_STATE). The police form type is saved by the
  caller with the rest of STORE. }
procedure SaveStorePrintOptions(const O: TStorePrintOptions);

{ The routing rules, on any settings (Printer Settings shows its unsaved
  choices with it). False when no printer is set for Doc; T.Why says why. }
function ResolvePrintTarget(const S: TPrinterSettings; const O: TStorePrintOptions;
  Doc: TPrintDoc; out T: TPrintTarget): boolean;

{ This PC has a printer set for Doc (drives the print buttons' visibility). }
function CanPrint(Doc: TPrintDoc): boolean;

{ Doc would print its 80 mm version on this PC (the store chose 80 mm and
  this PC has a receipt printer). Lets a button show which printer it uses. }
function PrintsThermal(Doc: TPrintDoc): boolean;

{ Where Doc prints on this PC. False, after telling the user what to set up,
  when no printer is set or the one set is not installed here: nothing must
  silently go to whatever printer Windows or ReportBuilder falls back to. }
function GetPrintTarget(Doc: TPrintDoc; out T: TPrintTarget; Parent: TWinControl = nil): boolean;

{ A one-page test print naming the printer and what it is used for, on its
  default tray (never a tray of pre-printed forms). }
procedure PrintTestPage(const PrinterName, UsedFor: string; Parent: TWinControl = nil);

{ Prints a simple listing (title lines, then label / count / amount lines) to
  T straight through the Windows driver, without a ReportBuilder layout:
  narrow on an 80 mm roll (T.Thermal), with margins on Letter, on T.Bin's
  tray. Used by the End of Day report. }
procedure PrintLines(const T: TPrintTarget; const DocTitle: string;
  const Header: array of string; const Lines: array of TPrintLine);

implementation

uses
  Winapi.Windows, Winapi.WinSpool, System.Types, System.Classes, System.IniFiles, System.Math, Vcl.Printers, Vcl.Graphics,
  PawnGlobal, PawnDM, uPawnDialogs;

const
  SEC = 'PRINTERS';
  KEY_VERSION        = 'SettingsVersion';
  KEY_PAGE           = 'PagePrinter';
  KEY_PAGE_BIN       = 'PagePrinterBin';
  KEY_LETTER_RCPT    = 'LetterReceiptPrinter';
  KEY_LETTER_RCPT_BIN = 'LetterReceiptPrinterBin';
  KEY_RECEIPT        = 'ReceiptPrinter';
  KEY_ENVELOPE       = 'EnvelopeLabelPrinter';
  KEY_TAG            = 'TagPrinter';
  SETTINGS_VERSION   = 2;

  // APP_STATE, text values (one type per key).
  PaperStateKey: array[TReceiptDoc] of string =
    ('RCPT_PAPER_PAYMENT', 'RCPT_PAPER_LAYAWAY', 'RCPT_PAPER_PURCHASE', 'RCPT_PAPER_SALE',
     'RCPT_PAPER_EOD');
  PaperStateValue: array[TReceiptPaper] of string = ('LETTER', '80MM');

function PrintDocName(Doc: TPrintDoc): string;
begin
  case Doc of
    pdPoliceForm:      Result := 'Police form';
    pdPawnPaymentRcpt: Result := 'Pawn payment receipt';
    pdLayawayRcpt:     Result := 'Layaway receipt';
    pdPurchasePayoutRcpt: Result := 'Purchase payout receipt';
    pdSaleRcpt:        Result := 'Sale receipt';
    pdEndOfDay:        Result := 'End of Day report';
    pdEnvelopeLabel:   Result := 'Envelope label';
    pdPriceTag:        Result := 'Item price tag';
  else
    Result := '';
  end;
end;

function IsReceiptDoc(Doc: TPrintDoc): boolean;
begin
  Result := Doc in [Low(TReceiptDoc)..High(TReceiptDoc)];
end;

function PaymentReceiptDoc(const TranType: string; out Doc: TPrintDoc): boolean;
begin
  Result := True;
  if TranType = TranPawn then
    Doc := pdPawnPaymentRcpt
  else if TranType = TranPurchase then
    Doc := pdPurchasePayoutRcpt
  else if TranType = TranLayaway then
    Doc := pdLayawayRcpt
  else
    begin
      Doc := pdPawnPaymentRcpt;
      Result := False;
    end;
end;

function IsDotMatrixPoliceForm(PoliceFormType: integer): boolean;
begin
  Result := PoliceFormType in [1, 4];
end;

function PrinterInstalled(const PrinterName: string): boolean;
begin
  Result := (PrinterName <> '') and (Printer.Printers.IndexOf(PrinterName) >= 0);
end;

{ ---- settings ------------------------------------------------------------- }

function YN(const S: string): boolean;
begin
  Result := SameText(Trim(S), 'Y') or SameText(Trim(S), 'YES') or (Trim(S) = '1');
end;

{ First load on a PC set up with the per-document keys: map them onto the
  printers. The police printer (laser or dot-matrix) is the page printer; the
  receipt printer and tray of the Letter receipts are kept as the "Letter
  receipts" choice. }
procedure MigrateOldKeys(Ini: TIniFile; var S: TPrinterSettings);
var
  Police, PoliceBin, Pay, PayBin, Lay, LayBin, Rcpt, RcptBin: string;
  UsePay, UseLay: boolean;
begin
  Police    := Ini.ReadString(SEC, 'POLICEREP', '');
  PoliceBin := Ini.ReadString(SEC, 'POLICEREPBIN', '');

  UsePay := YN(Ini.ReadString(SEC, 'UsePaymentReceiptPrinter', 'N'));
  Pay    := Ini.ReadString(SEC, 'PAYRECEIPTPRN', '');
  PayBin := Ini.ReadString(SEC, 'PAYRECEIPTPRNBIN', '');
  // The layaway receipt used to borrow the payment receipt's settings.
  UseLay := YN(Ini.ReadString(SEC, 'UseLayawayReceiptPrinter', YesNo[UsePay]));
  Lay    := Ini.ReadString(SEC, 'LAYAWAYRCPTPRN', Pay);
  LayBin := Ini.ReadString(SEC, 'LAYAWAYRCPTPRNBIN', PayBin);

  Rcpt := '';
  RcptBin := '';
  if UsePay and (Pay <> '') then
    begin
      Rcpt := Pay;
      RcptBin := PayBin;
    end
  else if UseLay and (Lay <> '') then
    begin
      Rcpt := Lay;
      RcptBin := LayBin;
    end;

  S.PagePrinter := Police;
  S.PagePrinterBin := PoliceBin;
  if S.PagePrinter = '' then
    S.PagePrinter := Rcpt;

  if SameText(Rcpt, S.PagePrinter) then
    S.LetterRcptPrinter := ''          // same printer: only the tray may differ
  else
    S.LetterRcptPrinter := Rcpt;
  S.LetterRcptBin := RcptBin;

  if YN(Ini.ReadString(SEC, 'UseEnvelopeLabelPrinter', 'N')) then
    S.EnvelopeLabelPrinter := Ini.ReadString(SEC, 'EnvelopeLabelPrinterName', '');
end;

procedure LoadStorePrintOptions;
var
  O: TStorePrintOptions;
  D: TReceiptDoc;
begin
  O := Default(TStorePrintOptions);   // every receipt Letter
  if DM <> nil then
    for D := Low(TReceiptDoc) to High(TReceiptDoc) do
      if SameText(DM.GetAppStateText(PaperStateKey[D], ''), PaperStateValue[rp80mm]) then
        O.Paper[D] := rp80mm;
  AppStorePrintOptions := O;
end;

procedure ReloadPrinterSettings;
var
  Ini: TIniFile;
  S: TPrinterSettings;
begin
  S := Default(TPrinterSettings);
  Ini := TIniFile.Create(GlobalIniFile);
  try
    if Ini.ReadInteger(SEC, KEY_VERSION, 0) < SETTINGS_VERSION then
      MigrateOldKeys(Ini, S)
    else
      begin
        S.PagePrinter          := Ini.ReadString(SEC, KEY_PAGE, '');
        S.PagePrinterBin       := Ini.ReadString(SEC, KEY_PAGE_BIN, '');
        S.LetterRcptPrinter    := Ini.ReadString(SEC, KEY_LETTER_RCPT, '');
        S.LetterRcptBin        := Ini.ReadString(SEC, KEY_LETTER_RCPT_BIN, '');
        S.ReceiptPrinter       := Ini.ReadString(SEC, KEY_RECEIPT, '');
        S.EnvelopeLabelPrinter := Ini.ReadString(SEC, KEY_ENVELOPE, '');
        S.TagPrinter           := Ini.ReadString(SEC, KEY_TAG, '');
      end;
  finally
    Ini.Free;
  end;
  AppPrinterSettings := S;
  LoadStorePrintOptions;
end;

procedure SavePrinterSettings(const S: TPrinterSettings);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(GlobalIniFile);
  try
    Ini.WriteString(SEC, KEY_PAGE,            S.PagePrinter);
    Ini.WriteString(SEC, KEY_PAGE_BIN,        S.PagePrinterBin);
    Ini.WriteString(SEC, KEY_LETTER_RCPT,     S.LetterRcptPrinter);
    Ini.WriteString(SEC, KEY_LETTER_RCPT_BIN, S.LetterRcptBin);
    Ini.WriteString(SEC, KEY_RECEIPT,         S.ReceiptPrinter);
    Ini.WriteString(SEC, KEY_ENVELOPE,        S.EnvelopeLabelPrinter);
    Ini.WriteString(SEC, KEY_TAG,             S.TagPrinter);
    // Last: from now on the old per-document keys are not read.
    Ini.WriteInteger(SEC, KEY_VERSION, SETTINGS_VERSION);
  finally
    Ini.Free;
  end;
  AppPrinterSettings := S;
end;

procedure SaveStorePrintOptions(const O: TStorePrintOptions);
var
  D: TReceiptDoc;
begin
  for D := Low(TReceiptDoc) to High(TReceiptDoc) do
    DM.SetAppStateText(PaperStateKey[D], PaperStateValue[O.Paper[D]]);
  AppStorePrintOptions := O;
end;

{ ---- routing -------------------------------------------------------------- }

function ResolvePrintTarget(const S: TPrinterSettings; const O: TStorePrintOptions;
  Doc: TPrintDoc; out T: TPrintTarget): boolean;
begin
  T := Default(TPrintTarget);

  if IsReceiptDoc(Doc) then
    begin
      if (O.Paper[TReceiptDoc(Doc)] = rp80mm) and (S.ReceiptPrinter <> '') then
        begin
          T.PrinterName := S.ReceiptPrinter;
          T.Thermal := True;
        end
      else
        begin
          // Letter: chosen by the store, or this PC has no receipt printer.
          if S.LetterRcptPrinter <> '' then
            T.PrinterName := S.LetterRcptPrinter
          else
            T.PrinterName := S.PagePrinter;
          T.Bin := S.LetterRcptBin;
          if T.PrinterName = '' then
            T.Why := 'No page printer is set up on this PC.';
        end;
    end
  else
    case Doc of
      pdPoliceForm:
        begin
          T.PrinterName := S.PagePrinter;
          T.Bin := S.PagePrinterBin;
          if T.PrinterName = '' then
            T.Why := 'No page printer is set up on this PC.';
        end;
      pdEnvelopeLabel:
        begin
          T.PrinterName := S.EnvelopeLabelPrinter;
          if T.PrinterName = '' then
            T.Why := 'No envelope label printer is set up on this PC.';
        end;
      pdPriceTag:
        begin
          T.PrinterName := S.TagPrinter;
          if T.PrinterName = '' then
            T.Why := 'No item tag printer is set up on this PC.';
        end;
    end;

  Result := T.PrinterName <> '';
end;

function PrintsThermal(Doc: TPrintDoc): boolean;
var
  T: TPrintTarget;
begin
  Result := ResolvePrintTarget(AppPrinterSettings, AppStorePrintOptions, Doc, T) and T.Thermal;
end;

function CanPrint(Doc: TPrintDoc): boolean;
var
  T: TPrintTarget;
begin
  Result := ResolvePrintTarget(AppPrinterSettings, AppStorePrintOptions, Doc, T);
end;

function GetPrintTarget(Doc: TPrintDoc; out T: TPrintTarget; Parent: TWinControl): boolean;
begin
  Result := ResolvePrintTarget(AppPrinterSettings, AppStorePrintOptions, Doc, T);
  if not Result then
    begin
      PawnWarn(Format('%s: nothing was printed.'#13#10#13#10'%s'#13#10 +
                      'Set it up in Settings > Printer Settings.',
                      [PrintDocName(Doc), T.Why]), 'Print', Parent);
      exit;
    end;

  if not PrinterInstalled(T.PrinterName) then
    begin
      PawnWarn(Format('%s: nothing was printed.'#13#10#13#10 +
                      'The printer "%s" is not installed on this PC (renamed, ' +
                      'removed, or the network printer is not reachable).'#13#10 +
                      'Check it in Windows, or choose another one in Settings > Printer Settings.',
                      [PrintDocName(Doc), T.PrinterName]), 'Print', Parent);
      Result := False;
    end;
end;

{ Makes PrinterName the VCL Printer with the driver's default settings (so no
  tray is left over from an earlier print), then picks BinName's tray when
  given. False when the printer is not installed. }
function SelectPrinter(const PrinterName, BinName: string): boolean;
var
  Idx, I, Count: integer;
  Dev, Drv, Port: string;
  hDM: THandle;
  pDM: PDeviceMode;
  Names: TArray<string>;
  Bins: array of Word;
begin
  Idx := Printer.Printers.IndexOf(PrinterName);
  Result := Idx >= 0;
  if not Result then
    exit;

  Printer.PrinterIndex := Idx;
  Printer.GetPrinter(Dev, Drv, Port, hDM);
  Printer.SetPrinter(Dev, Drv, Port, 0);   // 0: a fresh default device mode
  if BinName = '' then
    exit;

  Names := GetPrinterBinNames(PrinterName);
  Count := DeviceCapabilities(PChar(Dev), PChar(Port), DC_BINS, nil, nil);
  if (Count <= 0) or (Count <> Length(Names)) then
    exit;   // tray list unreadable: the printer's default tray
  SetLength(Bins, Count);
  DeviceCapabilities(PChar(Dev), PChar(Port), DC_BINS, PChar(@Bins[0]), nil);

  for I := 0 to Count - 1 do
    if SameText(Names[I], BinName) then
      begin
        Printer.GetPrinter(Dev, Drv, Port, hDM);
        if hDM = 0 then
          exit;
        pDM := GlobalLock(hDM);
        try
          pDM^.dmFields := pDM^.dmFields or DM_DEFAULTSOURCE;
          pDM^.dmDefaultSource := Bins[I];
        finally
          GlobalUnlock(hDM);
        end;
        exit;
      end;
end;

procedure PrintTestPage(const PrinterName, UsedFor: string; Parent: TWinControl);
var
  Idx, OldIdx, X, Y, LineH: integer;

  procedure Line(const S: string);
  begin
    Printer.Canvas.TextOut(X, Y, S);
    Inc(Y, LineH);
  end;

begin
  Idx := Printer.Printers.IndexOf(PrinterName);
  if Idx < 0 then
    begin
      PawnWarn(Format('The printer "%s" is not installed on this PC.', [PrinterName]),
               'Test Print', Parent);
      exit;
    end;

  OldIdx := Printer.PrinterIndex;
  SelectPrinter(PrinterName, '');   // default tray, fresh settings
  try
    Printer.Title := 'PawnPro test page';
    Printer.BeginDoc;
    try
      Printer.Canvas.Font.Name := 'Segoe UI';
      Printer.Canvas.Font.Size := 10;
      LineH := Round(Printer.Canvas.TextHeight('Xg') * 1.3);
      // A small margin that also suits an 80 mm roll.
      X := Round(Printer.PageWidth * 0.04);
      Y := LineH;
      Printer.Canvas.Font.Style := [fsBold];
      Line('PawnPro test page');
      Printer.Canvas.Font.Style := [];
      Line('Printer: ' + PrinterName);
      Line('Used for: ' + UsedFor);
      Line(FormatDateTime('mm/dd/yyyy hh:nn', Now));
    finally
      Printer.EndDoc;
    end;
  finally
    Printer.PrinterIndex := OldIdx;
  end;
end;

{ Sends Bmp rows 0..Height-1 to an ESC/POS receipt printer as raw raster data
  (GS v 0), then feeds and cuts. The Windows driver is bypassed: the TM-T20IV
  driver shifted some rows sideways - text and even a driver-printed image -
  by a different amount on each print, while raw raster prints every dot where
  it was drawn. }
function SendEscPosRaster(const PrinterName, DocTitle: string; Bmp: TBitmap;
  Height, WidthDots: integer): boolean;
const
  BandRows = 256;
var
  Data: TBytesStream;
  WBytes, X, Y, Y0, H, Bit, Dot: integer;
  Row: PByte;
  B: Byte;
  hPrn: THandle;
  DI: TDocInfo1;
  Written: DWORD;

  procedure Put(const A: array of Byte);
  begin
    Data.WriteBuffer(A[0], Length(A));
  end;

begin
  Result := False;
  WBytes := WidthDots div 8;
  Data := TBytesStream.Create;
  try
    Put([$1B, $40]);                                    // ESC @: initialize
    Y0 := 0;
    while Y0 < Height do
      begin
        H := Min(BandRows, Height - Y0);
        Put([$1D, $76, $30, 0, WBytes and $FF, WBytes shr 8, H and $FF, H shr 8]);  // GS v 0
        for Y := Y0 to Y0 + H - 1 do
          begin
            Row := Bmp.ScanLine[Y];                     // pf24bit: B,G,R per dot
            for X := 0 to WBytes - 1 do
              begin
                B := 0;
                for Bit := 0 to 7 do
                  begin
                    Dot := X * 8 + Bit;
                    if (Dot < Bmp.Width) and
                       (Row[Dot * 3] + Row[Dot * 3 + 1] + Row[Dot * 3 + 2] < 384) then
                      B := B or ($80 shr Bit);
                  end;
                Data.WriteBuffer(B, 1);
              end;
          end;
        Inc(Y0, H);
      end;
    Put([$1B, $64, 4]);                                 // ESC d 4: feed past the cutter
    Put([$1D, $56, 66, 0]);                             // GS V 66 0: cut

    if not OpenPrinter(PChar(PrinterName), hPrn, nil) then
      exit;
    try
      DI.pDocName := PChar('PawnPro ' + DocTitle);
      DI.pOutputFile := nil;
      DI.pDatatype := 'RAW';
      if StartDocPrinter(hPrn, 1, @DI) = 0 then
        exit;
      try
        StartPagePrinter(hPrn);
        Result := WritePrinter(hPrn, Data.Memory, Data.Size, Written) and (Written = DWORD(Data.Size));
        EndPagePrinter(hPrn);
      finally
        EndDocPrinter(hPrn);
      end;
    finally
      ClosePrinter(hPrn);
    end;
  finally
    Data.Free;
  end;
end;

procedure PrintLines(const T: TPrintTarget; const DocTitle: string;
  const Header: array of string; const Lines: array of TPrintLine);
var
  OldIdx, DpiX, DpiY, Margin, Left, Right, CountRight, Y, LineH, BaseSize, PageH, WidthDots: integer;
  L: TPrintLine;
  Bmp: TBitmap;     // 80 mm: the whole receipt is drawn here, then sent raw
  C: TCanvas;       // where the lines are drawn: Bmp.Canvas or Printer.Canvas
  IC: HDC;

  function MM(const Millimeters: Double; Dpi: integer): integer;
  begin
    Result := Round(Millimeters / 25.4 * Dpi);
  end;

  procedure ClearRows(FromRow: integer);
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := clWhite;
    C.FillRect(Rect(0, FromRow, Bmp.Width, Bmp.Height));
    C.Brush.Style := bsClear;
  end;

  procedure NeedRoom(Height: integer);
  var
    OldH: integer;
  begin
    if Assigned(Bmp) then
      begin
        // a roll has no pages: just make the picture longer
        if Y + Height + Margin > Bmp.Height then
          begin
            OldH := Bmp.Height;
            Bmp.Height := OldH + MM(150, DpiY);
            ClearRows(OldH);
          end;
      end
    else if Y + Height > PageH - Margin then
      begin
        Printer.NewPage;
        Y := Margin;
      end;
  end;

  procedure SetFont(Size: integer; Style: TFontStyles);
  begin
    // Height in printer dots, so the size never depends on the canvas'
    // PixelsPerInch (the bitmap's is the screen's).
    C.Font.Height := -MulDiv(Size, DpiY, 72);
    C.Font.Style := Style;
    // Segoe UI's text height already has some space in it: none added on the
    // 80 mm roll (keeps the receipt short), a little on Letter.
    if Assigned(Bmp) then
      LineH := C.TextHeight('Xg')
    else
      LineH := Round(C.TextHeight('Xg') * 1.25);
  end;

  procedure TextCenter(const S: string);
  begin
    C.TextOut((Left + Right - C.TextWidth(S)) div 2, Y, S);
  end;

  procedure TextRight(X: integer; const S: string);
  begin
    C.TextOut(X - C.TextWidth(S), Y, S);
  end;

  // Cut S (with '...') to fit MaxWidth, so it never runs into the columns.
  function Fit(const S: string; MaxWidth: integer): string;
  begin
    Result := S;
    if C.TextWidth(Result) <= MaxWidth then
      exit;
    while (Length(Result) > 1) and (C.TextWidth(Result + '...') > MaxWidth) do
      SetLength(Result, Length(Result) - 1);
    Result := TrimRight(Result) + '...';
  end;

  procedure DrawLines;
  var
    I: integer;
  begin
    // 80 mm: Arial, whose regular strokes are heavier than Segoe UI's and
    // print darker on thermal paper (as the Cashdirect 3" receipt did).
    if Assigned(Bmp) then
      C.Font.Name := 'Arial'
    else
      C.Font.Name := 'Segoe UI';
    CountRight := Right - (Right - Left) * 30 div 100;
    Y := Margin;

    for I := Low(Header) to High(Header) do
      begin
        SetFont(BaseSize + 1, [fsBold]);
        NeedRoom(LineH);
        TextCenter(Fit(Header[I], Right - Left));
        Inc(Y, LineH);
      end;
    if not Assigned(Bmp) then
      Inc(Y, LineH div 2);   // 80 mm: the address follows the store name directly

    for I := Low(Lines) to High(Lines) do
      begin
        L := Lines[I];
        case L.Style of
          plHeading:
            begin
              SetFont(BaseSize, [fsBold]);
              Inc(Y, LineH div 2);
            end;
          plTotal:
            begin
              SetFont(BaseSize + 2, [fsBold]);
              Inc(Y, LineH div 3);
            end;
          plNote:
            SetFont(BaseSize - 2, [fsItalic]);
          plCenterBold:
            SetFont(BaseSize + 1, [fsBold]);
        else
          SetFont(BaseSize, []);
        end;
        NeedRoom(LineH);
        if L.Style in [plHeading, plTotal] then
          begin
            // a rule above, so the sections read as blocks
            C.Pen.Width := Max(1, DpiY div 150);
            C.MoveTo(Left, Y);
            C.LineTo(Right, Y);
            Inc(Y, LineH div 6);
          end;
        if L.Style in [plCenter, plCenterBold] then
          TextCenter(Fit(L.Text, Right - Left))
        else if (L.Count <> '') and (L.Amount = '') then
          // a count with no amount (pawn items, Qty): count at the right edge,
          // so the description gets the room
          C.TextOut(Left, Y, Fit(L.Text, Right - Left - MM(12, DpiX)))
        else if L.Count <> '' then
          C.TextOut(Left, Y, Fit(L.Text, CountRight - Left - MM(12, DpiX)))
        else if L.Amount <> '' then
          C.TextOut(Left, Y, Fit(L.Text, Right - Left - MM(22, DpiX)))
        else
          C.TextOut(Left, Y, Fit(L.Text, Right - Left));
        if (L.Count <> '') and (L.Amount = '') then
          TextRight(Right, L.Count)
        else if L.Count <> '' then
          TextRight(CountRight, L.Count);
        if L.Amount <> '' then
          TextRight(Right, L.Amount);
        Inc(Y, LineH);
      end;
  end;

begin
  if T.Thermal then
    begin
      // 80 mm roll: draw at the printer's own resolution, then send raw ESC/POS.
      DpiX := 203;
      DpiY := 203;
      WidthDots := 576;                                // 72 mm at 203 dpi
      IC := CreateIC('WINSPOOL', PChar(T.PrinterName), nil, nil);
      if IC <> 0 then
        try
          if GetDeviceCaps(IC, LOGPIXELSX) > 0 then
            begin
              DpiX := GetDeviceCaps(IC, LOGPIXELSX);
              DpiY := GetDeviceCaps(IC, LOGPIXELSY);
              WidthDots := (GetDeviceCaps(IC, HORZRES) div 8) * 8;   // whole bytes
            end;
        finally
          DeleteDC(IC);
        end;
      BaseSize := 9;
      Margin := MM(2, DpiY);
      Left := MM(1, DpiX);
      Right := WidthDots - MM(1, DpiX);
      Bmp := TBitmap.Create;
      try
        Bmp.PixelFormat := pf24bit;
        Bmp.SetSize(WidthDots, MM(150, DpiY));
        C := Bmp.Canvas;
        C.Font.Quality := fqNonAntialiased;            // pure black: no grey edges
        C.Font.Color := clBlack;
        C.Pen.Color := clBlack;
        ClearRows(0);
        DrawLines;
        if not SendEscPosRaster(T.PrinterName, DocTitle, Bmp, Min(Y + Margin, Bmp.Height), WidthDots) then
          PawnWarn(Format('Could not send the receipt to "%s" (Windows error %d). Nothing was printed.',
                          [T.PrinterName, GetLastError]), 'Print ' + DocTitle, nil);
      finally
        Bmp.Free;
      end;
      exit;
    end;

  // Letter: through the Windows driver.
  Bmp := nil;
  OldIdx := Printer.PrinterIndex;
  if not SelectPrinter(T.PrinterName, T.Bin) then
    begin
      PawnWarn(Format('Could not select the printer "%s". Nothing was printed.', [T.PrinterName]),
               'Print ' + DocTitle, nil);
      exit;
    end;
  try
    Printer.Title := 'PawnPro ' + DocTitle;
    Printer.BeginDoc;
    try
      DpiX := GetDeviceCaps(Printer.Handle, LOGPIXELSX);
      DpiY := GetDeviceCaps(Printer.Handle, LOGPIXELSY);
      PageH := Printer.PageHeight;
      C := Printer.Canvas;
      // a readable column, not stretched across the page
      BaseSize := 11;
      Margin := MM(15, DpiY);
      Left := MM(20, DpiX);
      Right := Min(Printer.PageWidth - MM(20, DpiX), Left + MM(150, DpiX));
      DrawLines;
    finally
      Printer.EndDoc;
    end;
  finally
    Printer.PrinterIndex := OldIdx;
  end;
end;

end.
