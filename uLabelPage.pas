unit uLabelPage;

{ Price tags: the printer's page, and whether a label fits it
  (Docs/PriceTags_Plan.md, step 3).

  A label prints with its top-left corner at the paper's top-left corner, at
  the printer's own dots per inch (uLabelPrint). Whether that comes out right
  depends on the paper size set in the printer's driver and on the part of
  the paper the printer can reach. This unit describes both and lists what
  will go wrong, in words for the store.

  Plain arithmetic: no VCL, no printer. The console tests check it. }

interface

uses
  System.SysUtils, uLabelDesign, uLabelUnits;

type
  { A printer's page as its driver reports it. Millimetres from the paper's
    top-left corner. }
  TLabelPage = record
    PrinterName: string;
    DpiX: Integer;
    DpiY: Integer;
    PaperWidthMM: Double;
    PaperHeightMM: Double;
    // The part of the paper the printer can reach.
    PrintableLeftMM: Double;
    PrintableTopMM: Double;
    PrintableWidthMM: Double;
    PrintableHeightMM: Double;
    // The reachable part's corner in printer dots: drawing is measured from
    // there, so the paper's corner is at minus these.
    OffsetXDots: Integer;
    OffsetYDots: Integer;
  end;

  { Whether this PC has a font (uLabelRender.LabelFontInstalled; the tests
    pass their own). }
  TFontInstalledFunc = reference to function(const AFontName: string): Boolean;

{ A page from what the printer's driver reports, in dots (GetDeviceCaps:
  LOGPIXELSX/Y, PHYSICALWIDTH/HEIGHT, PHYSICALOFFSETX/Y, HORZRES/VERTRES). }
function LabelPageFromCaps(const APrinterName: string; ADpiX, ADpiY,
  APaperWidthDots, APaperHeightDots, AOffsetXDots, AOffsetYDots,
  APrintableWidthDots, APrintableHeightDots: Integer): TLabelPage;

{ The page in a line, in AUnit: "203 dpi, paper 3.15 x 11.69 in, printing
  from 0.157 in on the left and 0 in at the top". }
function DescribeLabelPage(const APage: TLabelPage; AUnit: TLabelUnit): string;

{ What will go wrong printing ADesign on APage, one sentence each, in AUnit:
  paper of another size than the label, parts of the label the printer can't
  reach, dots that aren't square. Empty when the label fits. }
function LabelFitWarnings(ADesign: TLabelDesign; const APage: TLabelPage;
  AUnit: TLabelUnit): TArray<string>;

{ The fonts ADesign uses that this PC hasn't got (AFontInstalled says
  which it has), as one sentence: their text would print in a font Windows
  picks instead, which may not fit its box. Empty when every font is here. }
function MissingFontWarnings(ADesign: TLabelDesign;
  const AFontInstalled: TFontInstalledFunc): TArray<string>;

{ Tags about to print for items with no price, as one sentence: their tags
  will show none. Empty when ACount is 0. }
function NoPriceWarnings(ACount: Integer): TArray<string>;

{ "2.2 x 0.5 in" }
function LabelSizeText(const AWidthMM, AHeightMM: Double; AUnit: TLabelUnit): string;

implementation

uses
  System.Math;

const
  // Label stock and drivers round paper sizes: closer than this is the same.
  PaperToleranceMM = 0.5;
  // Less than this out of reach is less than a dot or two: not worth a word.
  CutToleranceMM = 0.1;

function DotsToMM(ADots, ADpi: Integer): Double;
begin
  if ADpi <= 0 then
    Result := 0
  else
    Result := ADots * MMPerInch / ADpi;
end;

function LengthText(const AMM: Double; AUnit: TLabelUnit): string;
begin
  Result := FormatLength(AMM, AUnit) + ' ' + LabelUnitAbbr[AUnit];
end;

function LabelSizeText(const AWidthMM, AHeightMM: Double; AUnit: TLabelUnit): string;
begin
  Result := Format('%s x %s %s', [FormatLength(AWidthMM, AUnit), FormatLength(AHeightMM, AUnit),
                                  LabelUnitAbbr[AUnit]]);
end;

function LabelPageFromCaps(const APrinterName: string; ADpiX, ADpiY,
  APaperWidthDots, APaperHeightDots, AOffsetXDots, AOffsetYDots,
  APrintableWidthDots, APrintableHeightDots: Integer): TLabelPage;
begin
  Result := Default(TLabelPage);
  Result.PrinterName := APrinterName;
  Result.DpiX := ADpiX;
  Result.DpiY := ADpiY;
  Result.PaperWidthMM := DotsToMM(APaperWidthDots, ADpiX);
  Result.PaperHeightMM := DotsToMM(APaperHeightDots, ADpiY);
  Result.PrintableLeftMM := DotsToMM(AOffsetXDots, ADpiX);
  Result.PrintableTopMM := DotsToMM(AOffsetYDots, ADpiY);
  Result.PrintableWidthMM := DotsToMM(APrintableWidthDots, ADpiX);
  Result.PrintableHeightMM := DotsToMM(APrintableHeightDots, ADpiY);
  Result.OffsetXDots := AOffsetXDots;
  Result.OffsetYDots := AOffsetYDots;
end;

function DescribeLabelPage(const APage: TLabelPage; AUnit: TLabelUnit): string;
var
  Dpi: string;
begin
  if APage.DpiX = APage.DpiY then
    Dpi := Format('%d dpi', [APage.DpiX])
  else
    Dpi := Format('%d x %d dpi', [APage.DpiX, APage.DpiY]);
  Result := Format('%s, paper %s, printing from %s on the left and %s at the top',
    [Dpi, LabelSizeText(APage.PaperWidthMM, APage.PaperHeightMM, AUnit),
     LengthText(APage.PrintableLeftMM, AUnit), LengthText(APage.PrintableTopMM, AUnit)]);
end;

function MissingFontWarnings(ADesign: TLabelDesign;
  const AFontInstalled: TFontInstalledFunc): TArray<string>;
var
  Missing: TArray<string>;
  Name, Names: string;
  i: Integer;
begin
  Missing := nil;
  for Name in ADesign.FontNames do
    if not AFontInstalled(Name) then
      Missing := Missing + ['"' + Name + '"'];
  if Missing = nil then
    exit(nil);

  // "A"; "A" and "B"; "A", "B" and "C"
  Names := Missing[0];
  for i := 1 to High(Missing) do
    if i = High(Missing) then
      Names := Names + ' and ' + Missing[i]
    else
      Names := Names + ', ' + Missing[i];
  if Length(Missing) = 1 then
    Names := 'the font ' + Names
  else
    Names := 'the fonts ' + Names;
  Result := [Format('This PC hasn''t got %s, so that text will print in another font, ' +
                    'which may not fit its box. Install the font on this PC, or pick ' +
                    'another one in the designer.', [Names])];
end;

function NoPriceWarnings(ACount: Integer): TArray<string>;
begin
  if ACount <= 0 then
    Result := nil
  else if ACount = 1 then
    Result := ['1 item has no price: its tag will show none.']
  else
    Result := [Format('%d items have no price: their tags will show none.', [ACount])];
end;

function LabelFitWarnings(ADesign: TLabelDesign; const APage: TLabelPage;
  AUnit: TLabelUnit): TArray<string>;
var
  Warnings, Parts: TArray<string>;

  procedure Cut(const AMM, AMaxMM: Double; const AWhere: string);
  begin
    if AMM > CutToleranceMM then
      Parts := Parts + [Format('%s %s', [LengthText(Min(AMM, AMaxMM), AUnit), AWhere])];
  end;

begin
  Warnings := nil;
  Parts := nil;

  if (Abs(APage.PaperWidthMM - ADesign.WidthMM) > PaperToleranceMM) or
     (Abs(APage.PaperHeightMM - ADesign.HeightMM) > PaperToleranceMM) then
    Warnings := Warnings + [Format(
      'The paper set in the printer is %s and the label %s. A tag printer''s ' +
      'paper size must be the label''s (in Windows: the printer''s Printing Preferences).',
      [LabelSizeText(APage.PaperWidthMM, APage.PaperHeightMM, AUnit),
       LabelSizeText(ADesign.WidthMM, ADesign.HeightMM, AUnit)])];

  // The label covers 0..Width x 0..Height from the paper's corner.
  Cut(APage.PrintableLeftMM, ADesign.WidthMM, 'on the left');
  Cut(ADesign.WidthMM - (APage.PrintableLeftMM + APage.PrintableWidthMM), ADesign.WidthMM, 'on the right');
  Cut(APage.PrintableTopMM, ADesign.HeightMM, 'at the top');
  Cut(ADesign.HeightMM - (APage.PrintableTopMM + APage.PrintableHeightMM), ADesign.HeightMM, 'at the bottom');
  if Parts <> nil then
    Warnings := Warnings + ['Part of the label is where this printer can''t print, so it won''t show: ' +
                            string.Join(', ', Parts) + '.'];

  if APage.DpiX <> APage.DpiY then
    Warnings := Warnings + [Format(
      'This printer''s dots are not square (%d x %d dpi): the label would print stretched.',
      [APage.DpiX, APage.DpiY])];

  Result := Warnings;
end;

end.
