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
  System.SysUtils, Vcl.Controls, uReceiptReport;

type
  TPrintDoc = (pdPoliceForm, pdPawnPaymentRcpt, pdLayawayRcpt,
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

const
  // Which receipt versions have a real layout; the others are stubs in
  // TDMReports that print nothing and say so. Shown in Printer Settings.
  // Flip an entry when its layout is designed.
  ReceiptVersionDesigned: array[TReceiptDoc, TReceiptPaper] of boolean =
    ((True,  True),     // pawn payment: Letter, 80 mm (80 mm: PrintLines)
     (True,  True),     // layaway (80 mm: PrintLines)
     (True,  True),     // sale (PrintLines)
     (True,  True));    // end of day (PrintLines, no ReportBuilder layout)

  // The documents listed in Printer Settings' "What prints where".
  PrintDocsListed: array[0..6] of TPrintDoc =
    (pdPoliceForm, pdPawnPaymentRcpt, pdLayawayRcpt, pdSaleRcpt,
     pdEndOfDay, pdEnvelopeLabel, pdPriceTag);

  // The price tag printer can be set up already; printing the tags (the
  // Items screen's Print Labels / Print One Label buttons, hidden in
  // Inventory.dfm until then: set Visible back to True when built) is not
  // built yet.
  PriceTagDesigned = False;

var
  // Loaded at startup (TDM), when the Clients screen opens, and after
  // Printer Settings.
  AppPrinterSettings: TPrinterSettings;
  AppStorePrintOptions: TStorePrintOptions;

function PrintDocName(Doc: TPrintDoc): string;
function IsReceiptDoc(Doc: TPrintDoc): boolean;

{ The receipt the Clients screen's Payments tab prints for a payment of this
  transaction type (TranPawn / TranLayaway). False for any other type; a
  purchase has no receipt, its paper is the police report. The one place that maps a transaction to its payment receipt. }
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

{ The receipt buttons show where they print: the Letter printer icon, or the
  ticket printer icon when that receipt prints 80 mm on this PC (an image of
  DM.vilMain24). }
function ReceiptButtonImage(Doc: TPrintDoc): integer;

{ Where Doc prints on this PC. False, after telling the user what to set up,
  when no printer is set or the one set is not installed here: nothing must
  silently go to whatever printer Windows or ReportBuilder falls back to. }
function GetPrintTarget(Doc: TPrintDoc; out T: TPrintTarget; Parent: TWinControl = nil): boolean;

{ Makes PrinterName the VCL Printer with the driver's default settings (so no
  tray or paper is left over from an earlier print), then picks BinName's
  tray when given. False when the printer is not installed. }
function SelectPrinter(const PrinterName, BinName: string): boolean;

{ A one-page test print naming the printer and what it is used for, on its
  default tray (never a tray of pre-printed forms). }
procedure PrintTestPage(const PrinterName, UsedFor: string; Parent: TWinControl = nil);

{ Prints a simple listing (title lines, then label / count / amount lines) to
  T: on an 80 mm roll (T.Thermal) with the
  shared ReportBuilder receipt (uReceiptReport), on Letter with margins, on
  T.Bin's tray. }
procedure PrintLines(const T: TPrintTarget; const DocTitle: string;
  const Header: array of string; const Lines: array of TPrintLine);

implementation

uses
  Winapi.Windows, Winapi.WinSpool, System.IniFiles, System.Math, Vcl.Printers, Vcl.Graphics,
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
    ('RCPT_PAPER_PAYMENT', 'RCPT_PAPER_LAYAWAY', 'RCPT_PAPER_SALE',
     'RCPT_PAPER_EOD');
  PaperStateValue: array[TReceiptPaper] of string = ('LETTER', '80MM');

function PrintDocName(Doc: TPrintDoc): string;
begin
  case Doc of
    pdPoliceForm:      Result := 'Police form';
    pdPawnPaymentRcpt: Result := 'Pawn payment receipt';
    pdLayawayRcpt:     Result := 'Layaway receipt';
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

function ReceiptButtonImage(Doc: TPrintDoc): integer;
const
  ImgLetterPrinter = 3;    // DM.vilMain24
  ImgTicketPrinter = 65;   // DM.vilMain24: ReceiptPrinter
begin
  if PrintsThermal(Doc) then
    Result := ImgTicketPrinter
  else
    Result := ImgLetterPrinter;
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

procedure PrintLines(const T: TPrintTarget; const DocTitle: string;
  const Header: array of string; const Lines: array of TPrintLine);
var
  OldIdx, DpiX, DpiY, Margin, Left, Right, CountRight, Y, LineH, BaseSize, PageH: integer;
  L: TPrintLine;
  C: TCanvas;

  function MM(const Millimeters: Double; Dpi: integer): integer;
  begin
    Result := Round(Millimeters / 25.4 * Dpi);
  end;

  procedure NeedRoom(Height: integer);
  begin
    if Y + Height > PageH - Margin then
      begin
        Printer.NewPage;
        Y := Margin;
      end;
  end;

  procedure SetFont(Size: integer; Style: TFontStyles);
  begin
    // Height in printer dots, so the size never depends on PixelsPerInch.
    C.Font.Height := -MulDiv(Size, DpiY, 72);
    C.Font.Style := Style;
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

  // The first line of S; the rest, for the next lines, goes in Rest.
  function SplitFirst(S: string; MaxWidth: integer; var Rest: string): string;
  var
    I, Cut: integer;
  begin
    Result := S;
    Rest := '';
    if C.TextWidth(S) <= MaxWidth then
      exit;
    Cut := 0;
    for I := 2 to Length(S) do
      if (S[I] = ' ') and (Trim(Copy(S, 1, I)) <> '') then
        begin
          if C.TextWidth(Copy(S, 1, I - 1)) > MaxWidth then
            break;
          Cut := I;
        end;
    if Cut > 0 then
      begin
        Result := TrimRight(Copy(S, 1, Cut - 1));
        Rest := Trim(Copy(S, Cut, MaxInt));
      end;
  end;

  procedure DrawLines;
  var
    I, Indent, TextW: integer;
    S, Rest: string;
  begin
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
    Inc(Y, LineH div 2);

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
          begin
            TextCenter(Fit(L.Text, Right - Left));
            TextW := Right - Left;
          end
        else if (L.Count <> '') and (L.Amount = '') then
          // a count with no amount (pawn items, Qty): count at the right edge,
          // so the description gets the room
          TextW := Right - Left - MM(12, DpiX)
        else if L.Count <> '' then
          TextW := CountRight - Left - MM(12, DpiX)
        else if L.Amount <> '' then
          TextW := Right - Left - MM(22, DpiX)
        else
          TextW := Right - Left;

        Rest := '';
        if not (L.Style in [plCenter, plCenterBold]) then
          begin
            S := L.Text;
            if L.Style in [plNormal, plNote] then
              S := SplitFirst(L.Text, TextW, Rest);   // long texts wrap
            C.TextOut(Left, Y, Fit(S, TextW));
          end;
        if (L.Count <> '') and (L.Amount = '') then
          TextRight(Right, L.Count)
        else if L.Count <> '' then
          TextRight(CountRight, L.Count);
        if L.Amount <> '' then
          TextRight(Right, L.Amount);
        Inc(Y, LineH);

        // the rest of a long text; items are a little indented
        Indent := 0;
        if L.Style = plNormal then
          Indent := MM(4, DpiX);
        while Rest <> '' do
          begin
            NeedRoom(LineH);
            S := SplitFirst(Rest, TextW - Indent, Rest);
            C.TextOut(Left + Indent, Y, Fit(S, TextW - Indent));
            Inc(Y, LineH);
          end;
      end;
  end;

begin
  if T.Thermal then
    begin
      try
        PrintReceiptReport(T.PrinterName, DocTitle, Header, Lines);
      except
        on E: Exception do
          PawnWarn('The receipt was not printed.' + sLineBreak + sLineBreak + E.Message,
                   'Print ' + DocTitle, nil);
      end;
      exit;
    end;

  // Letter: drawn on the printer's canvas.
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
