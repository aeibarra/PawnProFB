unit uLabelPrint;

{ Price tags: printing labels through the Windows driver
  (Docs/PriceTags_Plan.md, step 3).

  A label prints with its top-left corner at the paper's top-left corner,
  drawn by uLabelRender at the printer's own dots per inch, so what the
  designer shows is what prints. The driver's default settings are used
  (uPrinting.SelectPrinter): on a tag printer the store sets its label stock
  there once, in Windows.

  Which printer is the caller's business, through uPrinting
  (GetPrintTarget(pdPriceTag)). Whether the label fits that printer's page is
  uLabelPage's. }

interface

uses
  uLabelDesign, uLabelFields, uLabelPage;

{ The printer's page, with its driver's default settings. False when the
  printer is not installed. }
function ReadLabelPage(const APrinterName: string; out APage: TLabelPage): Boolean;

{ Prints ADesign on APrinterName once for each of AValues (one item each),
  one label per page, in one print job. ATestFrame adds a thin frame on each
  label's edge, to measure the print and see where it lands. False when
  nothing printed: no values, the printer is not installed, or the print was
  cancelled (Microsoft Print to PDF asks for a file name). }
function PrintLabels(const APrinterName: string; ADesign: TLabelDesign;
  const AValues: TArray<TLabelValues>; ATestFrame: Boolean): Boolean;
{ One label: PrintLabels with one item's values. }
function PrintLabel(const APrinterName: string; ADesign: TLabelDesign; AValues: TLabelValues;
  ATestFrame: Boolean): Boolean;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Types, Vcl.Printers, uLabelRender, uPrinting;

function PageOfDC(const APrinterName: string; ADC: HDC): TLabelPage;
begin
  Result := LabelPageFromCaps(APrinterName,
    GetDeviceCaps(ADC, LOGPIXELSX), GetDeviceCaps(ADC, LOGPIXELSY),
    GetDeviceCaps(ADC, PHYSICALWIDTH), GetDeviceCaps(ADC, PHYSICALHEIGHT),
    GetDeviceCaps(ADC, PHYSICALOFFSETX), GetDeviceCaps(ADC, PHYSICALOFFSETY),
    GetDeviceCaps(ADC, HORZRES), GetDeviceCaps(ADC, VERTRES));
end;

function ReadLabelPage(const APrinterName: string; out APage: TLabelPage): Boolean;
var
  OldIdx: Integer;
begin
  APage := Default(TLabelPage);
  OldIdx := Printer.PrinterIndex;
  Result := SelectPrinter(APrinterName, '');
  if not Result then
    exit;
  try
    APage := PageOfDC(APrinterName, Printer.Handle);   // an information context: nothing prints
  finally
    Printer.PrinterIndex := OldIdx;
  end;
end;

function PrintLabels(const APrinterName: string; ADesign: TLabelDesign;
  const AValues: TArray<TLabelValues>; ATestFrame: Boolean): Boolean;
var
  OldIdx, i: Integer;
  Page: TLabelPage;
  Scale: TLabelScale;
  Options: TLabelDrawOptions;
begin
  if AValues = nil then
    exit(False);
  OldIdx := Printer.PrinterIndex;
  Result := SelectPrinter(APrinterName, '');
  if not Result then
    exit;
  try
    if Length(AValues) = 1 then
      Printer.Title := 'PawnPro price tag'
    else
      Printer.Title := Format('PawnPro price tags (%d)', [Length(AValues)]);
    Printer.BeginDoc;
    // A cancelled Save As (Print to PDF) leaves no print job, and no error.
    if not Printer.Printing then
      exit(False);
    try
      Page := PageOfDC(APrinterName, Printer.Canvas.Handle);
      // Drawing is measured from the reachable part's corner: the paper's
      // corner is up and to the left of it.
      Scale := LabelScale(Page.DpiX, 1, Point(-Page.OffsetXDots, -Page.OffsetYDots));
      Options := [];
      if ATestFrame then
        Include(Options, ldoEdgeFrame);
      for i := 0 to High(AValues) do
        begin
          if i > 0 then
            Printer.NewPage;
          DrawLabel(Printer.Canvas, ADesign, AValues[i], Scale, Options);
        end;
    except
      Printer.Abort;
      raise;
    end;
    Printer.EndDoc;
  finally
    Printer.PrinterIndex := OldIdx;
  end;
end;

function PrintLabel(const APrinterName: string; ADesign: TLabelDesign; AValues: TLabelValues;
  ATestFrame: Boolean): Boolean;
begin
  Result := PrintLabels(APrinterName, ADesign, [AValues], ATestFrame);
end;

end.
