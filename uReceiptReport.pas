unit uReceiptReport;

{ The 80 mm receipt: one ReportBuilder layout shared by every receipt (pawn
  payment, layaway, sale, End of Day), printed through the Windows driver, so
  it works on any receipt printer with a driver (Epson TM-T20, Star TSP100).

  The paper, the cut and the cash drawer are the driver's: each PC sets them
  in the printer's Printing preferences. The receipt uses the driver's default
  paper and fits its printable width, up to 72 mm. }

interface

uses
  System.SysUtils;

type
  // One line of a listing (uPrinting.PrintLines).
  // plCenter / plCenterBold: a centered line (receipt header).
  TPrintLineStyle = (plNormal, plHeading, plTotal, plNote, plCenter, plCenterBold);
  TPrintLine = record
    Style: TPrintLineStyle;
    Text: string;
    Count: string;     // '' = none
    Amount: string;    // '' = none
  end;

{ Prints on PrinterName, or to PdfFile (layout checks) when it is given.
  Raises an exception when it cannot. }
procedure PrintReceiptReport(const PrinterName, DocTitle: string;
  const Header: array of string; const Lines: array of TPrintLine;
  const PdfFile: string = '');

implementation

uses
  Winapi.Windows, Winapi.WinSpool, System.Classes, System.Math, Vcl.Graphics,
  ppTypes, ppClass, ppReport, ppBands, ppCtrls, ppPrnabl, ppDB, ppDBJIT, ppPDFDevice;

const
  MaxContentMM = 72.0;   // what an 80 mm printer prints
  SideMM = 0.5;          // kept free inside the printable width
  CountMM = 8.0;
  TextSize = 10;         // nothing smaller: it prints grainy
  BigSize = 11;          // store name, titles, totals
  NoteSize = TextSize;
  NoteStyle = [fsBold, fsItalic];
  EndLines = 2;
  MeasureDpi = 1200;     // text is measured finely, whatever the printer

type
  { Lays out one line per detail band. }
  TReceiptReport = class
  private
    FReport: TppReport;
    FData: TppJITPipeline;
    FBand: TppDetailBand;
    FRule: TppLine;
    FText, FCount, FAmount: TppLabel;
    FLines: TArray<TPrintLine>;
    FWidth: Double;
    FAmountW: Double;      // the amount column of the lines that also have a count
    FMeasure: TBitmap;
    function TextMM(const S: string; Size: integer; Style: TFontStyles): Double;
    function Fit(const S: string; Size: integer; Style: TFontStyles; MaxMM: Double): string;
    procedure WrapTexts;
    procedure BandBeforePrint(Sender: TObject);
    function NewLabel(Align: TppTextAlignment): TppLabel;
  public
    constructor Create(const ALines: TArray<TPrintLine>);
    destructor Destroy; override;
    procedure Print(const PrinterName, DocTitle, PdfFile: string);
  end;

{ The driver's default paper (the user's Printing preferences), and where on
  it the printer can print, in mm. False: unknown. }
function GetDefaultPaper(const PrinterName: string; out PaperName: string;
  out OffsetMM, WidthMM: Double): boolean;
const
  NameLen = 64;
var
  hPrn: THandle;
  Size, N, I, Dpi: integer;
  DM: PDeviceMode;
  Ids: TArray<Word>;
  Names: TArray<Char>;
  IC: HDC;
  P: PChar;
begin
  Result := False;
  PaperName := '';
  OffsetMM := 0;
  WidthMM := 0;
  if not OpenPrinter(PChar(PrinterName), hPrn, nil) then
    exit;
  try
    Size := DocumentProperties(0, hPrn, PChar(PrinterName), nil, nil, 0);
    if Size <= 0 then
      exit;
    DM := AllocMem(Size);
    try
      if DocumentProperties(0, hPrn, PChar(PrinterName), DM, nil, DM_OUT_BUFFER) <> IDOK then
        exit;

      N := DeviceCapabilities(PChar(PrinterName), nil, DC_PAPERS, nil, nil);
      if N > 0 then
        begin
          SetLength(Ids, N);
          SetLength(Names, N * NameLen);
          DeviceCapabilities(PChar(PrinterName), nil, DC_PAPERS, PChar(@Ids[0]), nil);
          DeviceCapabilities(PChar(PrinterName), nil, DC_PAPERNAMES, PChar(@Names[0]), nil);
          for I := 0 to N - 1 do
            if SmallInt(Ids[I]) = DM^.dmPaperSize then
              begin
                P := @Names[I * NameLen];
                SetString(PaperName, P, StrLen(P));
                break;
              end;
        end;

      IC := CreateIC('WINSPOOL', PChar(PrinterName), nil, DM);
      if IC <> 0 then
        try
          Dpi := GetDeviceCaps(IC, LOGPIXELSX);
          if Dpi > 0 then
            begin
              OffsetMM := GetDeviceCaps(IC, PHYSICALOFFSETX) / Dpi * 25.4;
              WidthMM := GetDeviceCaps(IC, HORZRES) / Dpi * 25.4;
              Result := WidthMM > 0;
            end;
        finally
          DeleteDC(IC);
        end;
    finally
      FreeMem(DM);
    end;
  finally
    ClosePrinter(hPrn);
  end;
end;

{ ---- TReceiptReport --------------------------------------------------------- }

constructor TReceiptReport.Create(const ALines: TArray<TPrintLine>);
begin
  inherited Create;
  FLines := ALines;
  FMeasure := TBitmap.Create;
  FReport := TppReport.Create(nil);
  FData := TppJITPipeline.Create(FReport);
end;

destructor TReceiptReport.Destroy;
begin
  FReport.Free;     // and what it owns
  FMeasure.Free;
  inherited;
end;

function TReceiptReport.TextMM(const S: string; Size: integer; Style: TFontStyles): Double;
begin
  FMeasure.Canvas.Font.Name := 'Arial';
  FMeasure.Canvas.Font.Height := -MulDiv(Size, MeasureDpi, 72);
  FMeasure.Canvas.Font.Style := Style;
  Result := FMeasure.Canvas.TextWidth(S) / MeasureDpi * 25.4 + 0.5;   // +0.5: driver rounding
end;

// Cut S (with '...') to fit, so it never runs into the columns.
function TReceiptReport.Fit(const S: string; Size: integer; Style: TFontStyles; MaxMM: Double): string;
begin
  Result := S;
  if TextMM(Result, Size, Style) <= MaxMM then
    exit;
  while (Length(Result) > 1) and (TextMM(Result + '...', Size, Style) > MaxMM) do
    SetLength(Result, Length(Result) - 1);
  Result := TrimRight(Result) + '...';
end;

{ Long texts are not cut: notes and normal lines (items, names) go on as many
  lines as they need. The Qty and the price stay on the first line. }
procedure TReceiptReport.WrapTexts;
var
  All: TArray<TPrintLine>;
  L, Part: TPrintLine;
  W: string;
  Size: integer;
  Style: TFontStyles;
  MaxMM: Double;
begin
  All := nil;
  for L in FLines do
    begin
      Size := TextSize;
      Style := [fsBold];
      MaxMM := FWidth;
      if (L.Style = plNote) and (L.Count = '') and (L.Amount = '') then
        begin
          Size := NoteSize;
          Style := NoteStyle;
        end
      else if L.Style = plNormal then
        begin
          // the same widths as BandBeforePrint
          if L.Count <> '' then
            MaxMM := MaxMM - CountMM;
          if (L.Count <> '') and (L.Amount <> '') then
            MaxMM := MaxMM - FAmountW
          else if L.Amount <> '' then
            MaxMM := MaxMM - (TextMM(L.Amount, Size, Style) + 1);
        end
      else
        MaxMM := 0;

      if (MaxMM <= 0) or (TextMM(L.Text, Size, Style) <= MaxMM) then
        begin
          All := All + [L];
          continue;
        end;

      Part := L;
      Part.Text := '';
      for W in L.Text.Split([' ']) do
        if Part.Text = '' then
          Part.Text := W
        else if TextMM(Part.Text + ' ' + W, Size, Style) <= MaxMM then
          Part.Text := Part.Text + ' ' + W
        else
          begin
            All := All + [Part];
            Part.Count := '';
            Part.Amount := '';
            if L.Style = plNormal then
              Part.Text := '  ' + W      // the rest of it, a little indented
            else
              Part.Text := W;
          end;
      All := All + [Part];
    end;
  FLines := All;
end;

function TReceiptReport.NewLabel(Align: TppTextAlignment): TppLabel;
begin
  Result := TppLabel.Create(FReport);
  Result.Band := FBand;
  Result.AutoSize := False;
  Result.WordWrap := False;
  Result.Transparent := True;
  Result.Font.Name := 'Arial';
  Result.Font.Color := clBlack;
  Result.TextAlignment := Align;
end;

{ Places the current line; the band is as tall as the line needs. }
procedure TReceiptReport.BandBeforePrint(Sender: TObject);
var
  L: TPrintLine;
  Size: integer;
  Style: TFontStyles;
  Y, H, TextW, CountRight, AmountW: Double;
  Ruled: boolean;

  procedure Place(Lbl: TppLabel; const S: string; ALeft, AWidth: Double);
  begin
    Lbl.Visible := S <> '';
    Lbl.Font.Size := Size;
    Lbl.Font.Style := Style;
    Lbl.Caption := S;
    Lbl.Left := ALeft;
    Lbl.Top := Y;
    Lbl.Width := AWidth;
    Lbl.Height := H;
  end;

begin
  L := FLines[EnsureRange(FData.RecordIndex, 0, High(FLines))];
  // All bold: the regular weight prints too light on thermal paper (a 5 could
  // pass for a 6). Headings and totals stand out by their rule and size.
  Size := TextSize;
  Style := [fsBold];
  Y := 0;
  Ruled := L.Style in [plHeading, plTotal];
  case L.Style of
    plTotal, plCenterBold:
      Size := BigSize;
    plNote:
      begin
        Size := NoteSize;
        Style := NoteStyle;
      end;
  end;
  H := Size * 0.415;     // the text's own height: no space added between lines

  FRule.Visible := Ruled;
  FRule.Left := 0;
  FRule.Width := FWidth;
  if FData.RecordIndex >= High(FLines) then
    begin
      // The driver cuts after the last thing printed: a tiny dot under the
      // blank lines, so that they are not trimmed.
      FRule.Visible := True;
      FRule.Left := FWidth / 2;
      FRule.Width := 0.3;
      FRule.Top := H - 0.6;
    end
  else if Ruled then
    begin
      FRule.Top := H * 0.45;
      Y := H * 0.45 + H / 5;   // a rule above, so the sections read as blocks
    end;

  // the amount takes only the room it needs, the description gets the rest
  if L.Count <> '' then
    AmountW := FAmountW
  else
    AmountW := TextMM(L.Amount, Size, Style) + 1;
  CountRight := FWidth - AmountW;
  if L.Style in [plCenter, plCenterBold] then
    TextW := FWidth
  else if (L.Count <> '') and (L.Amount = '') then
    TextW := FWidth - CountMM     // Qty at the right edge: room for the text
  else if L.Count <> '' then
    TextW := CountRight - CountMM
  else if L.Amount <> '' then
    TextW := FWidth - AmountW
  else
    TextW := FWidth;

  if L.Style in [plCenter, plCenterBold] then
    FText.TextAlignment := taCentered
  else
    FText.TextAlignment := taLeftJustified;
  Place(FText, Fit(L.Text, Size, Style, TextW), 0, TextW);
  if L.Amount = '' then
    Place(FCount, L.Count, FWidth - CountMM, CountMM)
  else
    Place(FCount, L.Count, CountRight - CountMM, CountMM);
  Place(FAmount, L.Amount, FWidth - AmountW, AmountW);
  FBand.Height := Y + H;
end;

procedure TReceiptReport.Print(const PrinterName, DocTitle, PdfFile: string);
var
  PaperName: string;
  OffsetMM, PrintableMM: Double;
  L: TPrintLine;
begin
  FReport.Units := utMillimeters;
  FReport.PrinterSetup.DocumentName := 'PawnPro ' + DocTitle;
  FReport.PrinterSetup.PrinterName := PrinterName;
  if not SameText(FReport.PrinterSetup.PrinterName, PrinterName) then
    raise Exception.CreateFmt('The printer "%s" could not be selected.', [PrinterName]);

  if not GetDefaultPaper(PrinterName, PaperName, OffsetMM, PrintableMM) then
    begin
      OffsetMM := 4;
      PrintableMM := MaxContentMM;
    end;
  if (PaperName <> '') and (FReport.PrinterSetup.PaperNames.IndexOf(PaperName) >= 0) then
    FReport.PrinterSetup.PaperName := PaperName;

  FWidth := Min(PrintableMM, MaxContentMM) - 2 * SideMM;
  FReport.PrinterSetup.MarginTop := 1;
  FReport.PrinterSetup.MarginBottom := 1;
  FReport.PrinterSetup.MarginLeft := OffsetMM + SideMM;
  FReport.PrinterSetup.MarginRight :=
    Max(0, FReport.PrinterSetup.PaperWidth - FReport.PrinterSetup.MarginLeft - FWidth - 0.2);

  FReport.CreateDefaultBands;
  FReport.HeaderBand.Visible := False;
  FReport.HeaderBand.Height := 0;
  FReport.FooterBand.Visible := False;
  FReport.FooterBand.Height := 0;
  FBand := FReport.DetailBand as TppDetailBand;
  FBand.PrintHeight := phStatic;
  FBand.BeforePrint := BandBeforePrint;

  FText := NewLabel(taLeftJustified);
  FCount := NewLabel(taRightJustified);
  FAmount := NewLabel(taRightJustified);
  FRule := TppLine.Create(FReport);
  FRule.Band := FBand;
  FRule.Height := 0.5;
  FRule.Weight := 0.75;

  FAmountW := 0;
  for L in FLines do
    if (L.Count <> '') and (L.Amount <> '') then
      FAmountW := Max(FAmountW, TextMM(L.Amount, TextSize, [fsBold]) + 1);
  WrapTexts;     // needs FAmountW
  FData.InitialIndex := 0;
  FData.RecordCount := Length(FLines);
  FReport.DataPipeline := FData;

  FReport.ShowPrintDialog := False;
  FReport.ShowCancelDialog := False;
  if PdfFile <> '' then
    begin
      FReport.AllowPrintToFile := True;
      FReport.DeviceType := dtPDF;
      FReport.TextFileName := PdfFile;
      FReport.OpenFile := False;
    end
  else
    FReport.DeviceType := dtPrinter;
  FReport.Print;
end;

procedure PrintReceiptReport(const PrinterName, DocTitle: string;
  const Header: array of string; const Lines: array of TPrintLine;
  const PdfFile: string);
var
  All: TArray<TPrintLine>;
  I: integer;
  R: TReceiptReport;
begin
  if Length(Header) + Length(Lines) = 0 then
    exit;
  // EndLines blank lines at the end, for looks
  SetLength(All, Length(Header) + Length(Lines) + EndLines);
  for I := 0 to High(Header) do
    begin
      All[I].Style := plCenterBold;
      All[I].Text := Header[I];
    end;
  for I := 0 to High(Lines) do
    All[Length(Header) + I] := Lines[I];

  R := TReceiptReport.Create(All);
  try
    R.Print(PrinterName, DocTitle, PdfFile);
  finally
    R.Free;
  end;
end;

end.
