unit uLabelRender;

{ Price tags: draws a design for one item (Docs/PriceTags_Plan.md).

  This is the only code that draws a label. The designer, the preview and the
  printer (step 3) all call DrawLabel with their own scale, so what the screen
  shows is what prints: only the dots per inch and the zoom change.

  Two halves:
    - Layout: TLabelScale, LabelRect, ElementRect, ElementText,
      FontHeightPixels, and the designer's resize handles (HandleRect,
      HandleAt). Plain arithmetic, checked by the console tests.
    - Painting: DrawLabel, and for the designer DrawSelection and
      MeasureLabelText. GDI calls on a TCanvas.

  Fonts are sized with Font.Height in the surface's own pixels, never with
  Font.Size, which assumes the screen's dots per inch and would be wrong on a
  printer. }

interface

uses
  Winapi.Windows, System.Types, Vcl.Graphics, uLabelDesign, uLabelFields;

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

implementation

uses
  System.Math, System.SysUtils, uLabelUnits;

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

procedure DrawElementText(ACanvas: TCanvas; AElement: TLabelElement; const AText: string;
  const AScale: TLabelScale; AColor: TColor);
var
  R: TRect;
begin
  R := ElementRect(AScale, AElement);
  SetElementFont(ACanvas.Font, AElement.FontName, AElement.FontSize, AElement.Bold, AScale);
  ACanvas.Font.Color := AColor;
  ACanvas.Brush.Style := bsClear;
  // DT_NOPREFIX: an '&' in a description is printed, not taken as a shortcut.
  // Without DT_NOCLIP the text is cut at the element's edges.
  DrawText(ACanvas.Handle, PChar(AText), Length(AText), R,
           DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or AlignFlags[AElement.Align]);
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

end.
