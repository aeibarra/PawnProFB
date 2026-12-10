unit uLabelRender;

{ Price tags: draws a design for one item (Docs/PriceTags_Plan.md).

  This is the only code that draws a label. The designer, the preview and the
  printer (step 3) all call DrawLabel with their own scale, so what the screen
  shows is what prints: only the dots per inch and the zoom change.

  Two halves:
    - Layout: TLabelScale, LabelRect, ElementRect, ElementText,
      FontHeightPixels, FitTextHeight, FontLineTooTall, BarcodeModuleDots,
      BarcodeWidthMM, ElementContentRect, ElementTransform, and the
      designer's resize handles
      (HandleRect, HandleAt). Plain arithmetic, checked by the console tests.
    - Painting: DrawLabel, FitElementFont, and for the designer
      DrawSelection, MeasureLabelText and LabelFontNames. GDI calls.

  Fonts are sized with Font.Height in the surface's own pixels, never with
  Font.Size, which assumes the screen's dots per inch and would be wrong on a
  printer.

  Text too long for its box gets smaller until it fits (FitTextHeight), down
  to LabelShrinkMinFontSize; past that it is cut, ending in "...". A value is
  never cut silently: "$12,500" cut to "$12,50" would mislead a customer.

  A barcode's bars are whole dots of the printer (BarcodeModuleDots): as
  wide as fit in its box, never stretched, never cut. The screen shows them
  as the PC's tag printer will print them (TLabelScale.BarDpi).

  A turned element is drawn upright and turned into its box by a quarter-turn
  world transform (ElementTransform), so the rules above hold turned too. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Types, Vcl.Graphics, uLabelDesign, uLabelFields;

const
  // Text too long for its box is drawn smaller, but not below this (points).
  LabelShrinkMinFontSize = 4;
  // A font whose line is more than this many times the size of its letters
  // is not offered for labels (FontLineTooTall).
  LabelMaxLineToLetterRatio = 2;
  // The usual label printer's dots per inch. On a PC with no item tag
  // printer the designer shows barcodes as one of these prints them: the
  // coarsest common printer, so what fits there fits on the others.
  CommonTagPrinterDpi = 203;

  // What the designer calls the elements that are not item fields.
  LabelFixedTextCaption = 'Fixed text';
  LabelBarcodeCaption = 'Item barcode';
  LabelZoneCaption = 'No-print zone';

type
  { How millimetres become pixels on one surface. }
  TLabelScale = record
    Dpi: Double;      // the surface's dots per inch: about 96 on screen, 203 or 300 on a label printer
    Zoom: Double;     // 1 = actual size
    Origin: TPoint;   // where the label's top-left corner goes, in pixels
    // The printer whose dots a barcode's bars are made of: the surface
    // itself when printing; on screen, the printer the label is shown for,
    // so the bars look as they will print.
    BarDpi: Double;
    function PixelsPerMM: Double;
    { A length in pixels. }
    function ToPixels(const AMM: Double): Integer;
    { A position in pixels, from the surface's corner. }
    function ToX(const AMM: Double): Integer;
    function ToY(const AMM: Double): Integer;
    { Back from a pixel on the surface to millimetres from the label's
      corner (the mouse on the designer). }
    function ToMMX(AX: Integer): Double;
    function ToMMY(AY: Integer): Double;
  end;

{ ABarDpi 0: the surface's own dots per inch (a printer). }
function LabelScale(const ADpi, AZoom: Double; const AOrigin: TPoint;
  const ABarDpi: Double = 0): TLabelScale;

{ Where the label and its elements go on the surface. Edges are rounded from
  millimetres one by one, so two elements that touch in the design touch in
  pixels too, at every zoom. }
function LabelRect(const AScale: TLabelScale; ADesign: TLabelDesign): TRect;
function ElementRect(const AScale: TLabelScale; AElement: TLabelElement): TRect;

{ What an element shows: the item's value of its field, its fixed text, or
  for a barcode the item number it holds. }
function ElementText(AElement: TLabelElement; AValues: TLabelValues): string;

{ What the designer fits an element's box to: a field's sample value (the
  name, for an unknown field), or a text's own text. A barcode: the sample
  item number. }
function ElementSampleText(AElement: TLabelElement): string;

{ What the designer calls an element: its field's caption, "Fixed text" or
  "Item barcode". }
function ElementCaption(AElement: TLabelElement): string;

{ A barcode of AModules modules (uLabelBarcode) in a box ABoxWidthMM wide:
  how many dots of an ABarDpi printer each module is. As many whole dots as
  fit with the quiet zones (BarcodeQuietModules on each side) inside the
  box; 0 when not even one dot does. Whole dots, never stretched: bars of
  uneven width don't scan. }
function BarcodeModuleDots(const ABoxWidthMM, ABarDpi: Double; AModules: Integer): Integer;

{ The box width, quiet zones included, for a barcode of AModules modules of
  ADots dots of an ABarDpi printer. }
function BarcodeWidthMM(AModules, ADots: Integer; const ABarDpi: Double): Double;

{ A font size in points as a character height in the surface's pixels. }
function FontHeightPixels(const AScale: TLabelScale; const ASizePt: Double): Integer;

{ The character height, in pixels, a line of text is drawn at in a box
  ABoxWidthPx wide: AHeightPx when it fits; otherwise the largest height that
  fits, but not below AMinHeightPx. ATextWidthAt gives the text's width at a
  character height. ACut is True when the text is too wide even at the
  smallest height.
  Only the width counts. It changes with the item (a longer description, a
  bigger price); the height is the same for every item, so the designer
  shows it as it prints. }
function FitTextHeight(AHeightPx, AMinHeightPx, ABoxWidthPx: Integer;
  const ATextWidthAt: TFunc<Integer, Integer>; out ACut: Boolean): Integer;

{ True for a font whose line is more than LabelMaxLineToLetterRatio times the
  size of its letters, from its metrics: ALineHeight (tmHeight) and the room
  above the letters inside it (tmInternalLeading); the letters' size is the
  difference. Most fonts' line is 1.1 to 1.4 times the letters. A few fonts
  made for many scripts or for maths reserve 2.3 to 5.6 times
  (Javanese Text, Sans Serif Collection, Cambria Math): in a box sized for
  their letters they land high and are cut, and a box sized for their line
  takes the whole label. }
function FontLineTooTall(ALineHeight, AInternalLeading: Integer): Boolean;

{ Where an element's text or bars are drawn, its box on the surface being
  ABox. Upright: ABox itself, and the identity transform. Turned: a box at
  (0, 0), as long as the box is along the text (ABox's height, when turned
  sideways) and as wide as it is across, which ElementTransform turns into
  ABox. A quarter turn and whole-pixel offsets: every pixel lands on one
  pixel, so a barcode's bars keep their exact dots. }
function ElementContentRect(const ABox: TRect; ARotation: TLabelRotation): TRect;
function ElementTransform(const ABox: TRect; ARotation: TLabelRotation): TXForm;

type
  { The designer's resize handles on the selected element: four corners,
    then the middle of each side. }
  TLabelHandle = (lhTopLeft, lhTopRight, lhBottomRight, lhBottomLeft,
                  lhTop, lhRight, lhBottom, lhLeft);

const
  // The sides of the box each handle moves.
  LabelHandleEdges: array[TLabelHandle] of TLabelEdges = (
    [leLeft, leTop], [leRight, leTop], [leRight, leBottom], [leLeft, leBottom],
    [leTop], [leRight], [leBottom], [leLeft]);

{ A handle's square, ASizePx across, just outside the element's box at its
  corner or the middle of its side. Outside, so the whole box is left free to
  grab and move, however small it is. }
function HandleRect(const AScale: TLabelScale; AElement: TLabelElement;
  AHandle: TLabelHandle; ASizePx: Integer): TRect;

{ The handle under APoint, give or take a pixel; corners win where handles
  overlap. False when there is none. }
function HandleAt(const AScale: TLabelScale; AElement: TLabelElement; const APoint: TPoint;
  ASizePx: Integer; out AHandle: TLabelHandle): Boolean;

type
  TLabelDrawOption = (
    ldoLabelOutline,     // the label's edge (screen only: paper has its own)
    ldoElementFrames,    // a dotted box around each element (designer only)
    ldoHints,            // what a tag would leave blank says why (designer only): a field
                         // with no value shows its name in grey, a barcode that can't be
                         // drawn says why in red
    ldoEdgeFrame,        // a thin black frame just inside the label's edge (test prints)
    ldoZones);           // no-print zones shown shaded and hatched (designer only)
  TLabelDrawOptions = set of TLabelDrawOption;

{ Draws ADesign with AValues. The label is filled white and nothing is drawn
  outside it, nor inside a no-print zone: whatever reaches into a zone is cut
  off there, on screen as on paper (the edge frame too). The canvas's
  clipping is left as it was; its font, pen and brush are changed, so a
  caller sets its own before drawing anything else. }
procedure DrawLabel(ACanvas: TCanvas; ADesign: TLabelDesign; AValues: TLabelValues;
  const AScale: TLabelScale; AOptions: TLabelDrawOptions);

{ The designer's mark on the selected element: a solid frame just outside
  its box and, when AHandleSizePx > 0, its resize handles; drawn over the
  label's edge if need be. Never printed. }
procedure DrawSelection(ACanvas: TCanvas; const AScale: TLabelScale; AElement: TLabelElement;
  AHandleSizePx: Integer = 0);

{ How much room AText takes in this font, in millimetres: its width, and the
  height of a line. Used to size a new element to its text. }
procedure MeasureLabelText(const AFontName: string; const AFontSize: Double; ABold: Boolean;
  const AText: string; out AWidthMM, AHeightMM: Double);

{ Sets ACanvas's font to AElement's, at the height AText fits the element's
  box along the text (FitTextHeight, from its own size down to
  LabelShrinkMinFontSize), and returns that height in pixels. ACut: too
  long even then. }
function FitElementFont(ACanvas: TCanvas; AElement: TLabelElement; const AText: string;
  const AScale: TLabelScale; out ACut: Boolean): Integer;

{ The fonts a label can use on this PC, sorted: the scalable ones. Raster
  fonts are left out (they can't be sized to a printer's dots), and so are
  the sideways '@' fonts and the ones whose line is too tall for a tag
  (FontLineTooTall). A design that already has one keeps it. }
function LabelFontNames: TArray<string>;

{ Whether this PC has the font, under that name (without case), in any
  form; a design made on another PC may use one it hasn't got. }
function LabelFontInstalled(const AFontName: string): Boolean;

implementation

uses
  System.Math, System.Classes, uLabelUnits, uLabelBarcode;

const
  PointsPerInch = 72;

{ TLabelScale }

function LabelScale(const ADpi, AZoom: Double; const AOrigin: TPoint;
  const ABarDpi: Double): TLabelScale;
begin
  Result.Dpi := ADpi;
  Result.Zoom := AZoom;
  Result.Origin := AOrigin;
  if ABarDpi > 0 then
    Result.BarDpi := ABarDpi
  else
    Result.BarDpi := ADpi;
end;

function TLabelScale.PixelsPerMM: Double;
begin
  Result := Dpi * Zoom / MMPerInch;
end;

function TLabelScale.ToPixels(const AMM: Double): Integer;
begin
  Result := Round(AMM * PixelsPerMM);
end;

function TLabelScale.ToX(const AMM: Double): Integer;
begin
  Result := Origin.X + ToPixels(AMM);
end;

function TLabelScale.ToY(const AMM: Double): Integer;
begin
  Result := Origin.Y + ToPixels(AMM);
end;

function TLabelScale.ToMMX(AX: Integer): Double;
begin
  Result := (AX - Origin.X) / PixelsPerMM;
end;

function TLabelScale.ToMMY(AY: Integer): Double;
begin
  Result := (AY - Origin.Y) / PixelsPerMM;
end;

{ Layout }

function LabelRect(const AScale: TLabelScale; ADesign: TLabelDesign): TRect;
begin
  Result := Rect(AScale.ToX(0), AScale.ToY(0),
                 AScale.ToX(ADesign.WidthMM), AScale.ToY(ADesign.HeightMM));
end;

function ElementRect(const AScale: TLabelScale; AElement: TLabelElement): TRect;
begin
  Result := Rect(AScale.ToX(AElement.LeftMM), AScale.ToY(AElement.TopMM),
                 AScale.ToX(AElement.LeftMM + AElement.WidthMM),
                 AScale.ToY(AElement.TopMM + AElement.HeightMM));
end;

function ElementText(AElement: TLabelElement; AValues: TLabelValues): string;
begin
  case AElement.Kind of
    lekField:
      if AValues = nil then
        Result := ''
      else
        Result := AValues.ValueOf(AElement.FieldId);
    lekText:
      Result := AElement.Text;
    lekBarcode:
      if AValues = nil then
        Result := ''
      else
        Result := AValues.ValueOf(LabelFieldItemNumber);
  else
    Result := '';
  end;
end;

function ElementSampleText(AElement: TLabelElement): string;
var
  Info: TLabelFieldInfo;
  FieldId: string;
begin
  case AElement.Kind of
    lekText:
      exit(AElement.Text);
    lekBarcode:
      FieldId := LabelFieldItemNumber;
    lekZone:
      exit('');
  else
    FieldId := AElement.FieldId;
  end;
  if FindLabelField(FieldId, Info) then
    Result := Info.Sample
  else
    Result := LabelFieldCaption(FieldId);
end;

function ElementCaption(AElement: TLabelElement): string;
begin
  case AElement.Kind of
    lekText:    Result := LabelFixedTextCaption;
    lekBarcode: Result := LabelBarcodeCaption;
    lekZone:    Result := LabelZoneCaption;
  else
    Result := LabelFieldCaption(AElement.FieldId);
  end;
end;

function BarcodeModuleDots(const ABoxWidthMM, ABarDpi: Double; AModules: Integer): Integer;
const
  // A box made exactly to measure (BarcodeWidthMM) may come back a hair
  // short of it in floating point.
  Slack = 1E-6;
begin
  if (AModules <= 0) or (ABarDpi <= 0) or (ABoxWidthMM <= 0) then
    exit(0);
  Result := Floor(ABoxWidthMM * ABarDpi / MMPerInch / (AModules + 2 * BarcodeQuietModules) + Slack);
end;

function BarcodeWidthMM(AModules, ADots: Integer; const ABarDpi: Double): Double;
begin
  if ABarDpi <= 0 then
    exit(0);
  Result := (AModules + 2 * BarcodeQuietModules) * ADots * MMPerInch / ABarDpi;
end;

function FontHeightPixels(const AScale: TLabelScale; const ASizePt: Double): Integer;
begin
  Result := Max(1, Round(ASizePt * AScale.Dpi * AScale.Zoom / PointsPerInch));
end;

function FitTextHeight(AHeightPx, AMinHeightPx, ABoxWidthPx: Integer;
  const ATextWidthAt: TFunc<Integer, Integer>; out ACut: Boolean): Integer;
var
  Width: Integer;
begin
  ACut := False;
  Result := AHeightPx;
  Width := ATextWidthAt(Result);
  if (Width <= ABoxWidthPx) or (Width <= 0) then
    exit;

  AMinHeightPx := EnsureRange(AMinHeightPx, 1, AHeightPx);   // never bigger, never under a pixel
  // A text's width grows about in step with its height: start from that
  // guess, then step to the exact fit (hinting makes small sizes wider).
  Result := EnsureRange(Trunc(AHeightPx * ABoxWidthPx / Width), AMinHeightPx, AHeightPx);
  if ATextWidthAt(Result) > ABoxWidthPx then
    while (Result > AMinHeightPx) and (ATextWidthAt(Result) > ABoxWidthPx) do
      Dec(Result)
  else
    while (Result + 1 < AHeightPx) and (ATextWidthAt(Result + 1) <= ABoxWidthPx) do
      Inc(Result);
  ACut := ATextWidthAt(Result) > ABoxWidthPx;
end;

function FontLineTooTall(ALineHeight, AInternalLeading: Integer): Boolean;
var
  LetterHeight: Integer;
begin
  LetterHeight := ALineHeight - AInternalLeading;
  Result := (LetterHeight <= 0) or (ALineHeight > LabelMaxLineToLetterRatio * LetterHeight);
end;

function ElementContentRect(const ABox: TRect; ARotation: TLabelRotation): TRect;
begin
  case ARotation of
    lr0:   Result := ABox;
    lr180: Result := Rect(0, 0, ABox.Width, ABox.Height);
  else
    Result := Rect(0, 0, ABox.Height, ABox.Width);   // sideways
  end;
end;

// GDI maps (x, y) to (eM11 x + eM21 y + eDx, eM12 x + eM22 y + eDy).
function ElementTransform(const ABox: TRect; ARotation: TLabelRotation): TXForm;
begin
  FillChar(Result, SizeOf(Result), 0);
  case ARotation of
    lr0:   // as it is
      begin
        Result.eM11 := 1;
        Result.eM22 := 1;
      end;
    lr90:  // the text's start at the box's top, reading down: (x, y) -> (Right - y, Top + x)
      begin
        Result.eM12 := 1;
        Result.eM21 := -1;
        Result.eDx := ABox.Right;
        Result.eDy := ABox.Top;
      end;
    lr180: // upside down: (x, y) -> (Right - x, Bottom - y)
      begin
        Result.eM11 := -1;
        Result.eM22 := -1;
        Result.eDx := ABox.Right;
        Result.eDy := ABox.Bottom;
      end;
    lr270: // the text's start at the box's bottom, reading up: (x, y) -> (Left + y, Bottom - x)
      begin
        Result.eM12 := -1;
        Result.eM21 := 1;
        Result.eDx := ABox.Left;
        Result.eDy := ABox.Bottom;
      end;
  end;
end;

function HandleRect(const AScale: TLabelScale; AElement: TLabelElement;
  AHandle: TLabelHandle; ASizePx: Integer): TRect;
var
  R: TRect;
  MidX, MidY, Half: Integer;
begin
  R := ElementRect(AScale, AElement);
  MidX := (R.Left + R.Right) div 2;
  MidY := (R.Top + R.Bottom) div 2;
  Half := ASizePx div 2;
  case AHandle of
    lhTopLeft:     Result := Rect(R.Left - ASizePx, R.Top - ASizePx, R.Left, R.Top);
    lhTopRight:    Result := Rect(R.Right, R.Top - ASizePx, R.Right + ASizePx, R.Top);
    lhBottomRight: Result := Rect(R.Right, R.Bottom, R.Right + ASizePx, R.Bottom + ASizePx);
    lhBottomLeft:  Result := Rect(R.Left - ASizePx, R.Bottom, R.Left, R.Bottom + ASizePx);
    lhTop:         Result := Rect(MidX - Half, R.Top - ASizePx, MidX - Half + ASizePx, R.Top);
    lhRight:       Result := Rect(R.Right, MidY - Half, R.Right + ASizePx, MidY - Half + ASizePx);
    lhBottom:      Result := Rect(MidX - Half, R.Bottom, MidX - Half + ASizePx, R.Bottom + ASizePx);
    lhLeft:        Result := Rect(R.Left - ASizePx, MidY - Half, R.Left, MidY - Half + ASizePx);
  end;
end;

function HandleAt(const AScale: TLabelScale; AElement: TLabelElement; const APoint: TPoint;
  ASizePx: Integer; out AHandle: TLabelHandle): Boolean;
var
  H: TLabelHandle;
  R: TRect;
begin
  // In declaration order: the corners first.
  for H := Low(TLabelHandle) to High(TLabelHandle) do
    begin
      R := HandleRect(AScale, AElement, H, ASizePx);
      InflateRect(R, 1, 1);
      if R.Contains(APoint) then
        begin
          AHandle := H;
          exit(True);
        end;
    end;
  Result := False;
end;

{ Painting }

const
  AlignFlags: array[TLabelTextAlign] of Cardinal = (DT_LEFT, DT_CENTER, DT_RIGHT);

procedure SetElementFont(AFont: TFont; const AFontName: string; const AFontSize: Double;
  ABold: Boolean; const AScale: TLabelScale);
begin
  AFont.Name := AFontName;
  AFont.Height := -FontHeightPixels(AScale, AFontSize);
  if ABold then
    AFont.Style := [fsBold]
  else
    AFont.Style := [];
end;

function FitElementFont(ACanvas: TCanvas; AElement: TLabelElement; const AText: string;
  const AScale: TLabelScale; out ACut: Boolean): Integer;
var
  Canvas: TCanvas;
  Text: string;
begin
  Canvas := ACanvas;   // the measuring function below captures these
  Text := AText;
  SetElementFont(ACanvas.Font, AElement.FontName, AElement.FontSize, AElement.Bold, AScale);
  Result := FitTextHeight(
    FontHeightPixels(AScale, AElement.FontSize),
    FontHeightPixels(AScale, Min(LabelShrinkMinFontSize, AElement.FontSize)),
    ElementContentRect(ElementRect(AScale, AElement), AElement.Rotation).Width,
    function(AHeight: Integer): Integer
    begin
      Canvas.Font.Height := -AHeight;
      Result := Canvas.TextWidth(Text);
    end,
    ACut);
  ACanvas.Font.Height := -Result;
end;

// AText in ARect, where the element's content goes (ElementContentRect).
procedure DrawElementText(ACanvas: TCanvas; AElement: TLabelElement; const AText: string;
  const ARect: TRect; const AScale: TLabelScale; AColor: TColor);
var
  R: TRect;
  Cut: Boolean;
  Flags: Cardinal;
begin
  R := ARect;
  FitElementFont(ACanvas, AElement, AText, AScale, Cut);
  ACanvas.Font.Color := AColor;
  ACanvas.Brush.Style := bsClear;
  // DT_NOPREFIX: an '&' in a description is printed, not taken as a shortcut.
  // Without DT_NOCLIP the text is cut at the element's edges.
  Flags := DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or AlignFlags[AElement.Align];
  if Cut then
    Flags := Flags or DT_END_ELLIPSIS;   // shows that something is missing
  DrawText(ACanvas.Handle, PChar(AText), Length(AText), R, Flags);
end;

{ AValue's barcode in ARect, where the element's content goes
  (ElementContentRect): centred along it with its quiet zones inside, as
  tall as it is across. Each module is BarcodeModuleDots dots of
  AScale.BarDpi: on a printer, whole dots of its own; on screen, those dots
  at the screen's scale, each bar at least a pixel so none vanishes when
  zoomed out.
  A value Code 128 can't hold, or a box too narrow, prints nothing: a broken
  barcode is worse than none. With AHints the designer says why instead. }
procedure DrawElementBarcode(ACanvas: TCanvas; AElement: TLabelElement; const AValue: string;
  const ARect: TRect; const AScale: TLabelScale; AHints: Boolean);
var
  Modules: TBarcodeModules;
  Dots, First, Last, X0, BarLeft, BarRight: Integer;
  BarsMM, ModulePx: Double;
  R: TRect;
begin
  if not Code128Modules(AValue, Modules) then
    begin
      if AHints then
        DrawElementText(ACanvas, AElement, Format('Can''t make a barcode of "%s"', [AValue]),
                        ARect, AScale, clRed);
      exit;
    end;
  Dots := BarcodeModuleDots(AElement.AlongMM, AScale.BarDpi, Length(Modules));
  if Dots = 0 then
    begin
      if AHints then
        DrawElementText(ACanvas, AElement, 'Barcode doesn''t fit: make the box wider',
                        ARect, AScale, clRed);
      exit;
    end;

  R := ARect;
  BarsMM := Length(Modules) * Dots * MMPerInch / AScale.BarDpi;
  X0 := R.Left + Round((AElement.AlongMM - BarsMM) / 2 * AScale.PixelsPerMM);
  // Exactly Dots on the printer, where BarDpi is its own dots per inch.
  ModulePx := Dots * AScale.Dpi * AScale.Zoom / AScale.BarDpi;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := clBlack;
  First := 0;
  while First < Length(Modules) do
    if not Modules[First] then
      Inc(First)
    else
      begin
        Last := First;
        while (Last + 1 < Length(Modules)) and Modules[Last + 1] do
          Inc(Last);
        // Each edge from the barcode's start, so the bars never drift.
        BarLeft := X0 + Round(First * ModulePx);
        BarRight := Max(X0 + Round((Last + 1) * ModulePx), BarLeft + 1);
        ACanvas.FillRect(Rect(BarLeft, R.Top, BarRight, R.Bottom));
        First := Last + 1;
      end;
end;

{ One element with its item value. Upright, it is drawn straight into its
  box. Turned, its content is drawn upright in ElementContentRect while the
  world transform (advanced graphics mode, set for this element only) turns
  it into the box; so text, its shrinking and "...", and barcodes all work
  the same turned or not. }
procedure DrawElement(ACanvas: TCanvas; AElement: TLabelElement; AValues: TLabelValues;
  const AScale: TLabelScale; AOptions: TLabelDrawOptions);
var
  Box, R: TRect;
  Text: string;
  Turned: Boolean;
  XForm: TXForm;
  DC: HDC;
begin
  if AElement.Kind = lekZone then
    exit;   // never drawn: DrawLabel keeps everything else out of it
  Text := ElementText(AElement, AValues);
  if (Text = '') and not ((ldoHints in AOptions) and (AElement.Kind in [lekField, lekBarcode])) then
    exit;   // nothing on the tag

  Box := ElementRect(AScale, AElement);
  R := ElementContentRect(Box, AElement.Rotation);
  DC := ACanvas.Handle;
  Turned := AElement.Rotation <> lr0;
  if Turned then
    begin
      XForm := ElementTransform(Box, AElement.Rotation);
      SetGraphicsMode(DC, GM_ADVANCED);
      SetWorldTransform(DC, XForm);
    end;
  try
    if Text = '' then
      DrawElementText(ACanvas, AElement, ElementCaption(AElement), R, AScale, clGray)
    else if AElement.Kind = lekBarcode then
      DrawElementBarcode(ACanvas, AElement, Text, R, AScale, ldoHints in AOptions)
    else
      DrawElementText(ACanvas, AElement, Text, R, AScale, clBlack);
  finally
    if Turned then
      begin
        // The plain mode can only come back once the transform is gone.
        ModifyWorldTransform(DC, XForm, MWT_IDENTITY);
        SetGraphicsMode(DC, GM_COMPATIBLE);
      end;
  end;
end;

procedure DrawElementFrame(ACanvas: TCanvas; AElement: TLabelElement; const AScale: TLabelScale);
var
  R: TRect;
begin
  R := ElementRect(AScale, AElement);
  ACanvas.Pen.Color := clSilver;
  ACanvas.Pen.Style := psDot;
  ACanvas.Pen.Width := 1;
  ACanvas.Brush.Style := bsClear;
  ACanvas.Rectangle(R);
end;

// A no-print zone as the designer shows it: shaded and hatched, so it can't
// be taken for part of the tag. Never on paper.
procedure DrawZone(ACanvas: TCanvas; AElement: TLabelElement; const AScale: TLabelScale);
const
  ZoneShade = $00EBEBEB;
  ZoneHatch = $00A0A0A0;
var
  R: TRect;
  DC: HDC;
  Hatch: HBRUSH;
begin
  R := ElementRect(AScale, AElement);
  // Straight to GDI: a hatched brush fills the gaps between its lines with
  // the background colour, which TCanvas would set to its own.
  DC := ACanvas.Handle;
  Hatch := CreateHatchBrush(HS_BDIAGONAL, ZoneHatch);
  try
    SetBkMode(DC, OPAQUE);
    SetBkColor(DC, ZoneShade);
    Winapi.Windows.FillRect(DC, R, Hatch);
  finally
    DeleteObject(Hatch);
  end;
end;

// Four bars inside the label's edge, filled, so the line is exactly as thick
// as asked and never outside the label.
procedure DrawEdgeFrame(ACanvas: TCanvas; const ALabelR: TRect; const AScale: TLabelScale);
const
  EdgeFrameMM = 0.2;
var
  W: Integer;
begin
  W := Max(1, AScale.ToPixels(EdgeFrameMM));
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := clBlack;
  ACanvas.FillRect(Rect(ALabelR.Left, ALabelR.Top, ALabelR.Right, ALabelR.Top + W));
  ACanvas.FillRect(Rect(ALabelR.Left, ALabelR.Bottom - W, ALabelR.Right, ALabelR.Bottom));
  ACanvas.FillRect(Rect(ALabelR.Left, ALabelR.Top, ALabelR.Left + W, ALabelR.Bottom));
  ACanvas.FillRect(Rect(ALabelR.Right - W, ALabelR.Top, ALabelR.Right, ALabelR.Bottom));
end;

procedure DrawLabel(ACanvas: TCanvas; ADesign: TLabelDesign; AValues: TLabelValues;
  const AScale: TLabelScale; AOptions: TLabelDrawOptions);
var
  LabelR, ZoneR: TRect;
  SavedDC, PrintedDC: Integer;
  E: TLabelElement;
begin
  LabelR := LabelRect(AScale, ADesign);
  SavedDC := SaveDC(ACanvas.Handle);
  try
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := clWhite;
    ACanvas.FillRect(LabelR);

    // Nothing is drawn outside the label, as on the paper.
    IntersectClipRect(ACanvas.Handle, LabelR.Left, LabelR.Top, LabelR.Right, LabelR.Bottom);

    if ldoZones in AOptions then
      for E in ADesign.Elements do
        if E.Kind = lekZone then
          DrawZone(ACanvas, E, AScale);

    // Nor inside a no-print zone: everything that would print is cut off at
    // its edge. The designer's frames, after, are not.
    PrintedDC := SaveDC(ACanvas.Handle);
    try
      for E in ADesign.Elements do
        if E.Kind = lekZone then
          begin
            ZoneR := ElementRect(AScale, E);
            ExcludeClipRect(ACanvas.Handle, ZoneR.Left, ZoneR.Top, ZoneR.Right, ZoneR.Bottom);
          end;

      for E in ADesign.Elements do
        DrawElement(ACanvas, E, AValues, AScale, AOptions);

      if ldoEdgeFrame in AOptions then
        DrawEdgeFrame(ACanvas, LabelR, AScale);
    finally
      RestoreDC(ACanvas.Handle, PrintedDC);
      ACanvas.Refresh;   // as below
    end;

    if ldoElementFrames in AOptions then
      for E in ADesign.Elements do
        DrawElementFrame(ACanvas, E, AScale);
  finally
    RestoreDC(ACanvas.Handle, SavedDC);
    // RestoreDC put the old GDI objects back behind TCanvas's back: make it
    // select its own again on next use.
    ACanvas.Refresh;
  end;

  if ldoLabelOutline in AOptions then
    begin
      ACanvas.Pen.Color := clGray;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Width := 1;
      ACanvas.Brush.Style := bsClear;
      ACanvas.Rectangle(LabelR.Left - 1, LabelR.Top - 1, LabelR.Right + 1, LabelR.Bottom + 1);
    end;
end;

procedure DrawSelection(ACanvas: TCanvas; const AScale: TLabelScale; AElement: TLabelElement;
  AHandleSizePx: Integer);
var
  R: TRect;
  H: TLabelHandle;
begin
  R := ElementRect(AScale, AElement);
  ACanvas.Pen.Color := clHighlight;
  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := 1;
  ACanvas.Brush.Style := bsClear;
  // Two one-pixel frames: crisper than one two-pixel pen.
  InflateRect(R, 1, 1);
  ACanvas.Rectangle(R);
  InflateRect(R, 1, 1);
  ACanvas.Rectangle(R);

  if AHandleSizePx > 0 then
    begin
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := clWhite;
      for H := Low(TLabelHandle) to High(TLabelHandle) do
        ACanvas.Rectangle(HandleRect(AScale, AElement, H, AHandleSizePx));
    end;
end;

procedure MeasureLabelText(const AFontName: string; const AFontSize: Double; ABold: Boolean;
  const AText: string; out AWidthMM, AHeightMM: Double);
const
  // Measured large, so rounding to whole pixels hardly matters.
  MeasureDpi = 600;
var
  Bmp: TBitmap;
  Scale: TLabelScale;
begin
  Scale := LabelScale(MeasureDpi, 1, Point(0, 0));
  Bmp := TBitmap.Create;
  try
    SetElementFont(Bmp.Canvas.Font, AFontName, AFontSize, ABold, Scale);
    AWidthMM := Bmp.Canvas.TextWidth(AText) / Scale.PixelsPerMM;
    // The height of a line, whatever the text: 'Ag' has a cap and a descender.
    AHeightMM := Bmp.Canvas.TextHeight('Ag') / Scale.PixelsPerMM;
  finally
    Bmp.Free;
  end;
end;

// EnumFontFamiliesEx calls this once per font and script. AMetric is a
// NEWTEXTMETRICEX for a TrueType font and a plain TEXTMETRIC otherwise; both
// begin with the TEXTMETRIC fields, the only ones read here.
function AddLabelFont(ALogFont: PEnumLogFontEx; AMetric: PNewTextMetricEx; AFontType: DWORD;
  AList: LPARAM): Integer; stdcall;
var
  Name: string;
begin
  Name := ALogFont.elfLogFont.lfFaceName;
  if (Name <> '') and (Name[1] <> '@') and ((AFontType and RASTER_FONTTYPE) = 0) and
     not FontLineTooTall(AMetric.ntmTm.tmHeight, AMetric.ntmTm.tmInternalLeading) then
    TStringList(AList).Add(Name);
  Result := 1;   // go on
end;

function LabelFontNames: TArray<string>;
var
  List: TStringList;
  LogFont: TLogFont;
  DC: HDC;
begin
  List := TStringList.Create;
  try
    List.CaseSensitive := False;
    List.Sorted := True;
    List.Duplicates := dupIgnore;
    FillChar(LogFont, SizeOf(LogFont), 0);
    LogFont.lfCharSet := DEFAULT_CHARSET;   // every font, once per script it covers
    DC := GetDC(0);
    try
      EnumFontFamiliesEx(DC, LogFont, @AddLabelFont, LPARAM(List), 0);
    finally
      ReleaseDC(0, DC);
    end;
    Result := List.ToStringArray;
  finally
    List.Free;
  end;
end;

function FoundFont(ALogFont: PEnumLogFontEx; AMetric: PNewTextMetricEx; AFontType: DWORD;
  AFound: LPARAM): Integer; stdcall;
begin
  PBoolean(AFound)^ := True;
  Result := 0;   // one is enough
end;

function LabelFontInstalled(const AFontName: string): Boolean;
var
  LogFont: TLogFont;
  DC: HDC;
  Name: string;
begin
  Result := False;
  Name := Trim(AFontName);
  if (Name = '') or (Length(Name) >= Length(LogFont.lfFaceName)) then
    exit;
  FillChar(LogFont, SizeOf(LogFont), 0);
  LogFont.lfCharSet := DEFAULT_CHARSET;
  StrPLCopy(LogFont.lfFaceName, Name, Length(LogFont.lfFaceName) - 1);
  DC := GetDC(0);
  try
    EnumFontFamiliesEx(DC, LogFont, @FoundFont, LPARAM(@Result), 0);
  finally
    ReleaseDC(0, DC);
  end;
end;

end.
