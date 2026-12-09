unit uLabelRender;

{ Price tags: draws a design for one item (Docs/PriceTags_Plan.md).

  This is the only code that draws a label. The designer, the preview and the
  printer (step 3) all call DrawLabel with their own scale, so what the screen
  shows is what prints: only the dots per inch and the zoom change.

  Two halves:
    - Layout: TLabelScale, LabelRect, ElementRect, ElementText,
      FontHeightPixels, FitTextHeight, FontLineTooTall, and the designer's resize handles
      (HandleRect, HandleAt). Plain arithmetic, checked by the console tests.
    - Painting: DrawLabel, FitElementFont, and for the designer
      DrawSelection, MeasureLabelText and LabelFontNames. GDI calls.

  Fonts are sized with Font.Height in the surface's own pixels, never with
  Font.Size, which assumes the screen's dots per inch and would be wrong on a
  printer.

  Text too long for its box gets smaller until it fits (FitTextHeight), down
  to LabelShrinkMinFontSize; past that it is cut, ending in "...". A value is
  never cut silently: "$12,500" cut to "$12,50" would mislead a customer. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Types, Vcl.Graphics, uLabelDesign, uLabelFields;

const
  // Text too long for its box is drawn smaller, but not below this (points).
  LabelShrinkMinFontSize = 4;
  // A font whose line is more than this many times the size of its letters
  // is not offered for labels (FontLineTooTall).
  LabelMaxLineToLetterRatio = 2;

type
  { How millimetres become pixels on one surface. }
  TLabelScale = record
    Dpi: Double;      // the surface's dots per inch: about 96 on screen, 203 or 300 on a label printer
    Zoom: Double;     // 1 = actual size
    Origin: TPoint;   // where the label's top-left corner goes, in pixels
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

function LabelScale(const ADpi, AZoom: Double; const AOrigin: TPoint): TLabelScale;

{ Where the label and its elements go on the surface. Edges are rounded from
  millimetres one by one, so two elements that touch in the design touch in
  pixels too, at every zoom. }
function LabelRect(const AScale: TLabelScale; ADesign: TLabelDesign): TRect;
function ElementRect(const AScale: TLabelScale; AElement: TLabelElement): TRect;

{ What an element shows: the item's value of its field, or its fixed text. }
function ElementText(AElement: TLabelElement; AValues: TLabelValues): string;

{ What the designer fits an element's box to: a field's sample value (the
  name, for an unknown field), or a text's own text. }
function ElementSampleText(AElement: TLabelElement): string;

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
    ldoEmptyFieldNames,  // a field with no value shows its name in grey (designer only)
    ldoEdgeFrame);       // a thin black frame just inside the label's edge (test prints)
  TLabelDrawOptions = set of TLabelDrawOption;

{ Draws ADesign with AValues. The label is filled white and nothing is drawn
  outside it. The canvas's clipping is left as it was; its font, pen and
  brush are changed, so a caller sets its own before drawing anything else. }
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
  box (FitTextHeight, from its own size down to LabelShrinkMinFontSize), and
  returns that height in pixels. ACut: too long even then. }
function FitElementFont(ACanvas: TCanvas; AElement: TLabelElement; const AText: string;
  const AScale: TLabelScale; out ACut: Boolean): Integer;

{ The fonts a label can use on this PC, sorted: the scalable ones. Raster
  fonts are left out (they can't be sized to a printer's dots), and so are
  the sideways '@' fonts and the ones whose line is too tall for a tag
  (FontLineTooTall). A design that already has one keeps it. }
function LabelFontNames: TArray<string>;

implementation

uses
  System.Math, System.Classes, uLabelUnits;

const
  PointsPerInch = 72;

{ TLabelScale }

function LabelScale(const ADpi, AZoom: Double; const AOrigin: TPoint): TLabelScale;
begin
  Result.Dpi := ADpi;
  Result.Zoom := AZoom;
  Result.Origin := AOrigin;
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
  else
    Result := '';
  end;
end;

function ElementSampleText(AElement: TLabelElement): string;
var
  Info: TLabelFieldInfo;
begin
  if AElement.Kind = lekText then
    Result := AElement.Text
  else if FindLabelField(AElement.FieldId, Info) then
    Result := Info.Sample
  else
    Result := LabelFieldCaption(AElement.FieldId);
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
    ElementRect(AScale, AElement).Width,
    function(AHeight: Integer): Integer
    begin
      Canvas.Font.Height := -AHeight;
      Result := Canvas.TextWidth(Text);
    end,
    ACut);
  ACanvas.Font.Height := -Result;
end;

procedure DrawElementText(ACanvas: TCanvas; AElement: TLabelElement; const AText: string;
  const AScale: TLabelScale; AColor: TColor);
var
  R: TRect;
  Cut: Boolean;
  Flags: Cardinal;
begin
  R := ElementRect(AScale, AElement);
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
  LabelR: TRect;
  SavedDC: Integer;
  E: TLabelElement;
  Text: string;
begin
  LabelR := LabelRect(AScale, ADesign);
  SavedDC := SaveDC(ACanvas.Handle);
  try
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := clWhite;
    ACanvas.FillRect(LabelR);

    // Nothing is drawn outside the label, as on the paper.
    IntersectClipRect(ACanvas.Handle, LabelR.Left, LabelR.Top, LabelR.Right, LabelR.Bottom);

    for E in ADesign.Elements do
      begin
        Text := ElementText(E, AValues);
        if Text <> '' then
          DrawElementText(ACanvas, E, Text, AScale, clBlack)
        else if (ldoEmptyFieldNames in AOptions) and (E.Kind = lekField) then
          DrawElementText(ACanvas, E, LabelFieldCaption(E.FieldId), AScale, clGray);
      end;

    if ldoElementFrames in AOptions then
      for E in ADesign.Elements do
        DrawElementFrame(ACanvas, E, AScale);

    if ldoEdgeFrame in AOptions then
      DrawEdgeFrame(ACanvas, LabelR, AScale);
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

end.
