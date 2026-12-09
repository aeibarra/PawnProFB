unit uLabelRuler;

{ Price tags: the designer's rulers (Docs/PriceTags_Plan.md).

  A ruler along the top and the left of the label, in inches or millimetres,
  with 0 at the label's top-left corner. Rulers are drawn on screen only;
  they are never printed.

  Two halves, as in uLabelRender:
    - RulerTicks: where the ticks go and which carry a number. Plain
      arithmetic, checked by the console tests.
    - DrawLabelRulers: GDI calls on a TCanvas. }

interface

uses
  System.Types, Vcl.Graphics, uLabelUnits, uLabelRender;

type
  TRulerTickSize = (rtsMinor, rtsMedium, rtsMajor);

  TRulerTick = record
    PosMM: Double;
    Size: TRulerTickSize;
    Caption: string;    // only major ticks carry a number
  end;

const
  // Ticks closer than this, in pixels, would blur: the next coarser step is used.
  RulerMinTickSpacingPx = 4;

{ The ticks from 0 to ALengthMM, for a ruler drawn at APixelsPerMM.
    Inches: the finest of 1/16, 1/8, 1/4, 1/2 or 1 in that fits; a number
      at every inch, a medium tick at every half inch.
    Millimetres: the finest of 1, 2, 5, 10, 20 or 50 mm that fits; a number
      every 10 mm (or every step, when the step is 10 mm or more), a medium
      tick every 5 mm. }
function RulerTicks(const ALengthMM: Double; AUnit: TLabelUnit;
  const APixelsPerMM: Double): TArray<TRulerTick>;

{ Draws both rulers: a band ABandPx thick along the top and the left of
  AClientRect, measuring a label of AWidthMM x AHeightMM placed by AScale.
  Captions use AFontHeightPx (screen pixels). }
procedure DrawLabelRulers(ACanvas: TCanvas; const AClientRect: TRect;
  const AScale: TLabelScale; const AWidthMM, AHeightMM: Double;
  AUnit: TLabelUnit; ABandPx, AFontHeightPx: Integer);

implementation

uses
  Winapi.Windows, System.SysUtils, System.Math;

const
  InchSteps: array[0..4] of Integer = (16, 8, 4, 2, 1);   // ticks per inch
  MMSteps: array[0..5] of Integer = (1, 2, 5, 10, 20, 50);
  Tolerance = 1E-6;

function Tick(const APosMM: Double; ASize: TRulerTickSize; const ACaption: string): TRulerTick;
begin
  Result.PosMM := APosMM;
  Result.Size := ASize;
  Result.Caption := ACaption;
end;

function InchTicks(const ALengthMM, APixelsPerMM: Double): TArray<TRulerTick>;
var
  PerInch, i, Count: Integer;
  StepMM: Double;
  Ticks: TArray<TRulerTick>;
begin
  PerInch := InchSteps[High(InchSteps)];
  for i := Low(InchSteps) to High(InchSteps) do
    if MMPerInch / InchSteps[i] * APixelsPerMM >= RulerMinTickSpacingPx then
      begin
        PerInch := InchSteps[i];
        Break;
      end;
  StepMM := MMPerInch / PerInch;
  Count := Floor(ALengthMM / StepMM + Tolerance);
  SetLength(Ticks, Count + 1);
  for i := 0 to Count do
    if i mod PerInch = 0 then
      Ticks[i] := Tick(i * StepMM, rtsMajor, IntToStr(i div PerInch))
    else if (PerInch >= 2) and (i mod (PerInch div 2) = 0) then
      Ticks[i] := Tick(i * StepMM, rtsMedium, '')
    else
      Ticks[i] := Tick(i * StepMM, rtsMinor, '');
  Result := Ticks;
end;

function MMTicks(const ALengthMM, APixelsPerMM: Double): TArray<TRulerTick>;
var
  StepMM, i, Count, Pos, NumberEvery: Integer;
  Ticks: TArray<TRulerTick>;
begin
  StepMM := MMSteps[High(MMSteps)];
  for i := Low(MMSteps) to High(MMSteps) do
    if MMSteps[i] * APixelsPerMM >= RulerMinTickSpacingPx then
      begin
        StepMM := MMSteps[i];
        Break;
      end;
  NumberEvery := Max(10, StepMM);
  Count := Floor(ALengthMM / StepMM + Tolerance);
  SetLength(Ticks, Count + 1);
  for i := 0 to Count do
    begin
      Pos := i * StepMM;
      if Pos mod NumberEvery = 0 then
        Ticks[i] := Tick(Pos, rtsMajor, IntToStr(Pos))
      else if Pos mod 5 = 0 then
        Ticks[i] := Tick(Pos, rtsMedium, '')
      else
        Ticks[i] := Tick(Pos, rtsMinor, '');
    end;
  Result := Ticks;
end;

function RulerTicks(const ALengthMM: Double; AUnit: TLabelUnit;
  const APixelsPerMM: Double): TArray<TRulerTick>;
begin
  if (ALengthMM < 0) or (APixelsPerMM <= 0) then
    exit(nil);
  if AUnit = luInch then
    Result := InchTicks(ALengthMM, APixelsPerMM)
  else
    Result := MMTicks(ALengthMM, APixelsPerMM);
end;

{ Painting }

const
  TickLengths: array[TRulerTickSize] of Double = (0.25, 0.5, 0.8);   // of the band

procedure DrawRuler(ACanvas: TCanvas; const ABand: TRect; AHorizontal: Boolean;
  const AScale: TLabelScale; const ALengthMM: Double; AUnit: TLabelUnit);
var
  T: TRulerTick;
  P, Len, Thickness: Integer;
begin
  if AHorizontal then
    Thickness := ABand.Height
  else
    Thickness := ABand.Width;

  for T in RulerTicks(ALengthMM, AUnit, AScale.PixelsPerMM) do
    begin
      Len := Max(2, Round(Thickness * TickLengths[T.Size]));
      if AHorizontal then
        begin
          P := AScale.ToX(T.PosMM);
          ACanvas.MoveTo(P, ABand.Bottom - 1);
          ACanvas.LineTo(P, ABand.Bottom - 1 - Len);
          if T.Caption <> '' then
            ACanvas.TextOut(P + 2, ABand.Top + 1, T.Caption);
        end
      else
        begin
          P := AScale.ToY(T.PosMM);
          ACanvas.MoveTo(ABand.Right - 1, P);
          ACanvas.LineTo(ABand.Right - 1 - Len, P);
          if T.Caption <> '' then
            ACanvas.TextOut(ABand.Left + 2, P + 1, T.Caption);
        end;
    end;
end;

procedure DrawLabelRulers(ACanvas: TCanvas; const AClientRect: TRect;
  const AScale: TLabelScale; const AWidthMM, AHeightMM: Double;
  AUnit: TLabelUnit; ABandPx, AFontHeightPx: Integer);
var
  TopBand, LeftBand: TRect;
begin
  TopBand := Rect(AClientRect.Left, AClientRect.Top, AClientRect.Right, AClientRect.Top + ABandPx);
  LeftBand := Rect(AClientRect.Left, AClientRect.Top, AClientRect.Left + ABandPx, AClientRect.Bottom);

  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := clBtnFace;
  ACanvas.FillRect(TopBand);
  ACanvas.FillRect(LeftBand);

  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := 1;
  ACanvas.Pen.Color := clGrayText;
  // The edges that face the label.
  ACanvas.MoveTo(TopBand.Left, TopBand.Bottom - 1);
  ACanvas.LineTo(TopBand.Right, TopBand.Bottom - 1);
  ACanvas.MoveTo(LeftBand.Right - 1, LeftBand.Top);
  ACanvas.LineTo(LeftBand.Right - 1, LeftBand.Bottom);

  ACanvas.Font.Name := 'Segoe UI';
  ACanvas.Font.Height := -AFontHeightPx;
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := clGrayText;
  ACanvas.Brush.Style := bsClear;
  DrawRuler(ACanvas, TopBand, True, AScale, AWidthMM, AUnit);
  DrawRuler(ACanvas, LeftBand, False, AScale, AHeightMM, AUnit);

  // The corner where the two bands meet.
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := clBtnFace;
  ACanvas.FillRect(Rect(LeftBand.Left, TopBand.Top, LeftBand.Right - 1, TopBand.Bottom - 1));
  ACanvas.TextOut(LeftBand.Left + 2, TopBand.Top + 1, LabelUnitAbbr[AUnit]);
end;

end.
