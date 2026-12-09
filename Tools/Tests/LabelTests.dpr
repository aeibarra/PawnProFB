program LabelTests;

{ Price tags (Docs/PriceTags_Plan.md): the field list and value formatting
  (uLabelFields), designs and their JSON (uLabelDesign), the layout
  arithmetic and drawing (uLabelRender), and the designer's units, rulers and
  editor (uLabelUnits, uLabelRuler, uLabelEditor). Run after any change to
  the uLabel* units:
    .\Tools\Tests\RunLabelTests.ps1
  No database needed. }

{$APPTYPE CONSOLE}
{$RANGECHECKS ON}
{$OVERFLOWCHECKS ON}

uses
  Winapi.Windows, System.SysUtils, System.Types, System.Math, System.Generics.Collections,
  Vcl.Graphics,
  uLabelFields in '..\..\uLabelFields.pas',
  uLabelDesign in '..\..\uLabelDesign.pas',
  uLabelRender in '..\..\uLabelRender.pas',
  uLabelUnits in '..\..\uLabelUnits.pas',
  uLabelRuler in '..\..\uLabelRuler.pas',
  uLabelEditor in '..\..\uLabelEditor.pas';

var
  Checks: Integer;

procedure Check(Value: Boolean; const Name: string);
begin
  Inc(Checks);
  if not Value then
    raise Exception.Create('FAILED: ' + Name);
end;

procedure CheckText(const Actual, Expected, Name: string);
begin
  Check(Actual = Expected, Format('%s: got "%s", expected "%s"', [Name, Actual, Expected]));
end;

procedure CheckInt(Actual, Expected: Integer; const Name: string);
begin
  Check(Actual = Expected, Format('%s: got %d, expected %d', [Name, Actual, Expected]));
end;

procedure CheckNum(const Actual, Expected: Double; const Name: string);
begin
  Check(SameValue(Actual, Expected, 1E-9), Format('%s: got %g, expected %g', [Name, Actual, Expected]));
end;

{ ---- fields and formatting ---- }

procedure FieldList;
var
  Fields: TArray<TLabelFieldInfo>;
  Info, Found: TLabelFieldInfo;
  Ids: TList<string>;
  Values: TLabelValues;
begin
  Fields := LabelFields;
  Check(Length(Fields) > 0, 'field list is not empty');
  Ids := TList<string>.Create;
  Values := CreateSampleLabelValues;
  try
    for Info in Fields do
      begin
        Check(Info.Id = UpperCase(Info.Id), Info.Id + ': id is upper case');
        Check(not Ids.Contains(Info.Id), Info.Id + ': id is unique');
        Ids.Add(Info.Id);
        Check(Info.Caption <> '', Info.Id + ': has a caption');
        Check(Info.Sample <> '', Info.Id + ': has a sample');
        CheckText(Values.ValueOf(Info.Id), Info.Sample, Info.Id + ': sample value');
      end;
    Check(FindLabelField('price', Found) and (Found.Id = LabelFieldPrice), 'find ignores case');
    Check(not FindLabelField('NO_SUCH_FIELD', Found), 'unknown field not found');
    CheckText(Values.ValueOf('NO_SUCH_FIELD'), '', 'unknown field has no value');
    Values.SetValue('price', '$5');
    CheckText(Values.ValueOf(LabelFieldPrice), '$5', 'values ignore case');
  finally
    Values.Free;
    Ids.Free;
  end;
end;

procedure Formatting;
begin
  CheckText(FormatLabelPrice(1250), '$1,250', 'whole price');
  CheckText(FormatLabelPrice(1249.99), '$1,249.99', 'price with cents');
  CheckText(FormatLabelPrice(1234567.5), '$1,234,567.50', 'big price');
  CheckText(FormatLabelPrice(0), '', 'no price');
  CheckText(FormatLabelKarat(14), '14K', 'karat');
  CheckText(FormatLabelKarat(10.5), '10.5K', 'half karat');
  CheckText(FormatLabelKarat(0), '', 'no karat');
  CheckText(FormatLabelWeight(3.5, 'g'), '3.5 g', 'grams');
  CheckText(FormatLabelWeight(2, 'dwt'), '2 dwt', 'pennyweight');
  CheckText(FormatLabelWeight(3.456, 'g'), '3.46 g', 'weight rounded');
  CheckText(FormatLabelWeight(3.5, ''), '3.5', 'weight with no unit');
  CheckText(FormatLabelWeight(0, 'g'), '', 'no weight');
  CheckText(FormatLabelNumber(7.25), '7.25', 'size');
  CheckText(FormatLabelNumber(0), '', 'no size');
  CheckText(FormatLabelDate(EncodeDate(2026, 12, 9)), '12/09/2026', 'date');
  CheckText(FormatLabelDate(0), '', 'no date');
end;

{ ---- designs and JSON ---- }

procedure RoundTrip;
var
  A, B: TLabelDesign;
  E: TLabelElement;
  Json1, Json2: string;
const
  Tricky = 'Niño "14K" & más \ / {}';
begin
  A := CreateSampleLabelDesign;
  B := TLabelDesign.Create;
  try
    E := A.AddText(Tricky, 20, 2.25, 15.125, 4);
    E.FontName := 'Courier New';
    E.FontSize := 6.5;
    E.Align := ltaRight;

    Json1 := A.ToJSON;
    Check(Pos(SampleDesignName, Json1) = 0, 'the name is not in the layout');

    B.Name := 'Kept';
    B.LoadFromJSON(Json1);
    Json2 := B.ToJSON;
    CheckText(Json2, Json1, 'save, load, save gives the same JSON');
    CheckText(B.Name, 'Kept', 'loading keeps the name');

    CheckInt(B.Elements.Count, 5, 'element count');
    Check(SameValue(B.WidthMM, SampleTagWidthMM), 'label width');
    Check(SameValue(B.HeightMM, SampleTagHeightMM), 'label height');
    Check(B.Elements[0].Kind = lekField, 'first is a field');
    CheckText(B.Elements[0].FieldId, LabelFieldPrice, 'first is the price');
    Check(B.Elements[0].Bold, 'price is bold');
    Check(B.Elements[0].Align = ltaCenter, 'price is centred');
    Check(B.Elements[4].Kind = lekText, 'last is text');
    CheckText(B.Elements[4].Text, Tricky, 'odd characters survive');
    CheckText(B.Elements[4].FontName, 'Courier New', 'font name');
    Check(SameValue(B.Elements[4].FontSize, 6.5), 'font size');
    Check(SameValue(B.Elements[4].TopMM, 2.25), 'top');
    Check(SameValue(B.Elements[4].WidthMM, 15.125), 'width');
    Check(B.Elements[4].Align = ltaRight, 'right aligned');

    // Assign copies everything, the name too.
    B.Assign(A);
    CheckText(B.ToJSON, Json1, 'Assign copies the layout');
    CheckText(B.Name, SampleDesignName, 'Assign copies the name');
  finally
    B.Free;
    A.Free;
  end;
end;

procedure Defaults;
var
  D: TLabelDesign;
  E: TLabelElement;
begin
  D := TLabelDesign.Create;
  try
    D.LoadFromJSON('{"format":1,"widthMM":50,"heightMM":20,' +
                   '"elements":[{"kind":"text","text":"A","widthMM":10,"heightMM":5,"align":"middle"}]}');
    CheckInt(D.Elements.Count, 1, 'one element');
    E := D.Elements[0];
    CheckText(E.FontName, DefaultLabelFontName, 'default font');
    Check(SameValue(E.FontSize, DefaultLabelFontSize), 'default size');
    Check(not E.Bold, 'default not bold');
    Check(E.Align = ltaLeft, 'unknown alignment reads as left');
    Check((E.LeftMM = 0) and (E.TopMM = 0), 'default position');

    D.LoadFromJSON('{"format":1,"widthMM":50,"heightMM":20}');
    CheckInt(D.Elements.Count, 0, 'no elements key: empty label');
  finally
    D.Free;
  end;
end;

procedure Refusals;
var
  D: TLabelDesign;
  Before: string;

  procedure Refused(const AJson, AName: string);
  var
    Raised: Boolean;
  begin
    Raised := False;
    try
      D.LoadFromJSON(AJson);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, AName + ': refused');
    CheckText(D.ToJSON, Before, AName + ': design unchanged');
  end;

begin
  D := CreateSampleLabelDesign;
  try
    Before := D.ToJSON;
    Refused('not json', 'garbage');
    Refused('', 'empty');
    Refused('[1,2]', 'an array');
    Refused('{"widthMM":50,"heightMM":20}', 'no format');
    Refused('{"format":2,"widthMM":50,"heightMM":20}', 'newer format');
    Refused('{"format":1,"widthMM":0,"heightMM":20}', 'zero width');
    Refused('{"format":1,"widthMM":400,"heightMM":20}', 'too wide');
    Refused('{"format":1,"widthMM":50,"heightMM":20,"elements":[{"kind":"barcode","widthMM":5,"heightMM":5}]}',
            'unknown kind');
    Refused('{"format":1,"widthMM":50,"heightMM":20,"elements":[{"kind":"text","widthMM":0,"heightMM":5}]}',
            'element with no width');
    Refused('{"format":1,"widthMM":50,"heightMM":20,"elements":[{"kind":"text","widthMM":5,"heightMM":5,"sizePt":1}]}',
            'font too small');
    Refused('{"format":1,"widthMM":50,"heightMM":20,"elements":[{"kind":"text","widthMM":5,"heightMM":5},7]}',
            'a damaged element after a good one');
  finally
    D.Free;
  end;
end;

{ ---- layout ---- }

procedure Scale;
var
  S: TLabelScale;
  D: TLabelDesign;
  R: TRect;
begin
  S := LabelScale(96, 1, Point(0, 0));
  CheckInt(S.ToPixels(25.4), 96, 'an inch at 96 dpi');
  CheckInt(LabelScale(203, 1, Point(0, 0)).ToPixels(25.4), 203, 'an inch at 203 dpi');
  CheckInt(LabelScale(300, 1, Point(0, 0)).ToPixels(25.4), 300, 'an inch at 300 dpi');
  CheckInt(S.ToPixels(SampleTagWidthMM), 211, '2.2 in at 96 dpi');
  CheckInt(LabelScale(203, 1, Point(0, 0)).ToPixels(SampleTagWidthMM), 447, '2.2 in at 203 dpi');
  CheckInt(LabelScale(300, 1, Point(0, 0)).ToPixels(SampleTagWidthMM), 660, '2.2 in at 300 dpi');
  CheckInt(LabelScale(96, 2, Point(0, 0)).ToPixels(SampleTagWidthMM), 422, '2.2 in at 200 %');

  S := LabelScale(96, 4, Point(10, 20));
  CheckInt(S.ToX(0), 10, 'origin x');
  CheckInt(S.ToY(0), 20, 'origin y');
  D := CreateSampleLabelDesign;
  try
    R := LabelRect(S, D);
    Check(R = Rect(10, 20, 10 + 845, 20 + 192), Format('label rect at 400 %%: %d,%d,%d,%d',
          [R.Left, R.Top, R.Right, R.Bottom]));
  finally
    D.Free;
  end;
end;

procedure SharedEdges;
const
  Dpis: array[0..2] of Double = (96, 203, 300);
  Zooms: array[0..4] of Double = (1, 1.5, 2, 3, 4);
var
  D: TLabelDesign;
  A, B, E: TLabelElement;
  Dpi, Zoom: Double;
  S: TLabelScale;
  LabelR, ER: TRect;
begin
  D := CreateSampleLabelDesign;
  try
    A := D.AddText('A', 0.37, 3.1, 10.33, 2.71);
    B := D.AddText('B', 10.7, 5.81, 4.9, 3);
    for Dpi in Dpis do
      for Zoom in Zooms do
        begin
          S := LabelScale(Dpi, Zoom, Point(7, 3));
          CheckInt(ElementRect(S, A).Right, ElementRect(S, B).Left,
                   Format('touching elements touch at %g dpi x %g', [Dpi, Zoom]));
          CheckInt(ElementRect(S, A).Bottom, ElementRect(S, B).Top,
                   Format('stacked elements touch at %g dpi x %g', [Dpi, Zoom]));
          LabelR := LabelRect(S, D);
          for E in D.Elements do
            begin
              ER := ElementRect(S, E);
              Check((ER.Left >= LabelR.Left) and (ER.Top >= LabelR.Top) and
                    (ER.Right <= LabelR.Right) and (ER.Bottom <= LabelR.Bottom),
                    Format('elements stay on the label at %g dpi x %g', [Dpi, Zoom]));
            end;
        end;
  finally
    D.Free;
  end;
end;

procedure Fonts;
begin
  CheckInt(FontHeightPixels(LabelScale(96, 1, Point(0, 0)), 72), 96, '72 pt = 1 in at 96 dpi');
  CheckInt(FontHeightPixels(LabelScale(203, 1, Point(0, 0)), 8), 23, '8 pt at 203 dpi');
  CheckInt(FontHeightPixels(LabelScale(300, 1, Point(0, 0)), 8), 33, '8 pt at 300 dpi');
  CheckInt(FontHeightPixels(LabelScale(96, 2, Point(0, 0)), 8), 21, '8 pt at 200 %');
  CheckInt(FontHeightPixels(LabelScale(96, 1, Point(0, 0)), 0.1), 1, 'never under a pixel');
end;

procedure Texts;
var
  D: TLabelDesign;
  Values: TLabelValues;
  Odd: TLabelElement;
begin
  D := CreateSampleLabelDesign;
  Values := CreateSampleLabelValues;
  try
    CheckText(ElementText(D.Elements[0], Values), '$1,250', 'price shows its value');
    CheckText(ElementText(D.Elements[0], nil), '', 'no values: field is blank');
    Odd := D.AddField('NO_SUCH_FIELD', 0, 0, 5, 5);
    CheckText(ElementText(Odd, Values), '', 'unknown field is blank');
    CheckText(ElementText(D.AddText('Thank you', 0, 0, 5, 5), nil), 'Thank you', 'text shows itself');
  finally
    Values.Free;
    D.Free;
  end;
end;

{ ---- drawing ---- }

// Draws on a bitmap: text appears on the label, and nothing outside it
// changes, even for an element that runs off the label.
procedure Drawing;
const
  Back = clFuchsia;
var
  Bmp: TBitmap;
  D: TLabelDesign;
  Values: TLabelValues;
  S: TLabelScale;
  LabelR: TRect;
  E: TLabelElement;
  X, Y, Dark, Outside: Integer;
  C: TColor;
begin
  Bmp := TBitmap.Create;
  D := CreateSampleLabelDesign;
  Values := CreateSampleLabelValues;
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.SetSize(500, 150);
    Bmp.Canvas.Brush.Color := Back;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));

    E := D.AddText('WWWWWWWWWWWWWWWWWWWWWWWW', -5, -2, 80, 20);
    E.FontSize := 30;

    S := LabelScale(96, 2, Point(40, 20));
    LabelR := LabelRect(S, D);
    DrawLabel(Bmp.Canvas, D, Values, S, []);

    Dark := 0;
    Outside := 0;
    for Y := 0 to Bmp.Height - 1 do
      for X := 0 to Bmp.Width - 1 do
        begin
          C := Bmp.Canvas.Pixels[X, Y];
          if LabelR.Contains(Point(X, Y)) then
            begin
              if (GetRValue(C) < 128) and (GetGValue(C) < 128) and (GetBValue(C) < 128) then
                Inc(Dark);
            end
          else if C <> Back then
            Inc(Outside);
        end;
    Check(Dark > 0, 'text is drawn on the label');
    CheckInt(Outside, 0, 'nothing is drawn outside the label');
  finally
    Values.Free;
    D.Free;
    Bmp.Free;
  end;
end;

{ ---- designer: units ---- }

procedure Units;

  procedure Parses(const AText: string; AUnit: TLabelUnit; const AExpectedMM: Double);
  var
    MM: Double;
  begin
    Check(TryParseLength(AText, AUnit, MM), Format('"%s" is a length', [AText]));
    CheckNum(MM, AExpectedMM, Format('"%s" in %s', [AText, LabelUnitAbbr[AUnit]]));
  end;

  procedure Refuses(const AText: string);
  var
    MM: Double;
  begin
    Check(not TryParseLength(AText, luInch, MM), Format('"%s" is not a length', [AText]));
  end;

var
  MM: Double;
begin
  CheckNum(MMToUnit(25.4, luInch), 1, 'an inch');
  CheckNum(UnitToMM(2.2, luInch), 55.88, '2.2 in');
  CheckNum(MMToUnit(12.7, luMM), 12.7, 'mm stay mm');
  CheckNum(UnitToMM(12.7, luMM), 12.7, 'mm stay mm back');

  CheckText(FormatLength(SampleTagWidthMM, luInch), '2.2', 'sample width in inches');
  CheckText(FormatLength(SampleTagHeightMM, luInch), '0.5', 'sample height in inches');
  CheckText(FormatLength(SampleTagWidthMM, luMM), '55.88', 'sample width in mm');
  CheckText(FormatLength(50, luMM), '50', 'whole mm');
  CheckText(FormatLength(1, luInch), '0.039', 'inches to 3 decimals');
  CheckText(FormatLength(12.345, luMM), '12.35', 'mm to 2 decimals');

  Parses('2.2', luInch, 55.88);
  Parses('2,2', luInch, 55.88);
  Parses(' 0.5 ', luInch, 12.7);
  Parses('56', luMM, 56);
  Parses('56 mm', luInch, 56);
  Parses('56MM', luInch, 56);
  Parses('2.2 in', luMM, 55.88);
  Parses('2.2IN', luMM, 55.88);
  Parses('2.2"', luMM, 55.88);
  Parses('2.2 "', luMM, 55.88);
  Parses('0', luMM, 0);
  Refuses('');
  Refuses('   ');
  Refuses('abc');
  Refuses('mm');
  Refuses('-1');
  Refuses('1.2.3');
  Refuses('2 cm');

  // What the edit box shows reads back as the same length, to its rounding.
  Check(TryParseLength(FormatLength(SampleTagWidthMM, luInch), luInch, MM) and
        SameValue(MM, SampleTagWidthMM, 0.001), 'inch text reads back');
  Check(TryParseLength(FormatLength(SampleTagWidthMM, luMM), luMM, MM) and
        SameValue(MM, SampleTagWidthMM, 0.001), 'mm text reads back');

  Check(LabelUnitFromText('mm') = luMM, 'mm setting');
  Check(LabelUnitFromText(' MM ') = luMM, 'mm setting ignores case');
  Check(LabelUnitFromText('in') = luInch, 'inch setting');
  Check(LabelUnitFromText('') = luInch, 'no setting: inches');
  Check(LabelUnitFromText('cm') = luInch, 'unknown setting: inches');
end;

{ ---- designer: rulers ---- }

procedure Rulers;
const
  PxPerMM400 = 96 / 25.4 * 4;      // a 96 dpi screen at 400 %
var
  T: TArray<TRulerTick>;
  U: TLabelUnit;
  Px: Double;
  i: Integer;
const
  Scales: array[0..6] of Double = (0.05, 0.5, 1, 3.78, 7.56, 15.12, 30.24);
begin
  // Inches at 400 %: sixteenths, a number at each inch.
  T := RulerTicks(SampleTagWidthMM, luInch, PxPerMM400);
  CheckInt(Length(T), 36, 'sixteenths along 2.2 in');
  Check((T[0].Size = rtsMajor) and (T[0].Caption = '0'), 'starts at 0');
  CheckNum(T[1].PosMM, MMPerInch / 16, 'a sixteenth');
  Check((T[1].Size = rtsMinor) and (T[1].Caption = ''), 'sixteenths are minor');
  Check(T[8].Size = rtsMedium, 'half inch is medium');
  Check((T[16].Size = rtsMajor) and (T[16].Caption = '1'), 'one inch');
  Check((T[32].Size = rtsMajor) and (T[32].Caption = '2'), 'two inches');
  Check(T[35].PosMM <= SampleTagWidthMM, 'no tick past the label');

  // An exact inch still gets its last tick.
  T := RulerTicks(MMPerInch, luInch, PxPerMM400);
  Check((Length(T) = 17) and (T[16].Caption = '1'), 'tick at the end of an exact inch');

  // Coarser when ticks would crowd.
  T := RulerTicks(MMPerInch, luInch, 1);
  CheckInt(Length(T), 5, 'quarter inches at 1 px/mm');
  Check(T[2].Size = rtsMedium, 'half inch at quarters');
  T := RulerTicks(10 * MMPerInch, luInch, 0.1);
  CheckInt(Length(T), 11, 'whole inches when tiny');
  Check((T[10].Size = rtsMajor) and (T[10].Caption = '10'), 'ten inches');

  // Millimetres.
  T := RulerTicks(SampleTagHeightMM, luMM, PxPerMM400);
  CheckInt(Length(T), 13, 'mm along 12.7 mm');
  Check((T[5].Size = rtsMedium) and (T[5].Caption = ''), '5 mm is medium');
  Check((T[10].Size = rtsMajor) and (T[10].Caption = '10'), '10 mm is numbered');
  T := RulerTicks(SampleTagWidthMM, luMM, 1);
  CheckInt(Length(T), 12, '5 mm steps at 1 px/mm');
  CheckNum(T[11].PosMM, 55, 'last 5 mm step');
  Check(T[1].Size = rtsMedium, '5 mm step is medium');
  Check((T[2].Size = rtsMajor) and (T[2].Caption = '10'), '10 mm step is numbered');
  T := RulerTicks(120, luMM, 0.1);
  CheckInt(Length(T), 3, '50 mm steps when tiny');
  Check((T[1].Caption = '50') and (T[2].Caption = '100'), 'numbered every step');

  CheckInt(Length(RulerTicks(-1, luMM, 1)), 0, 'no ticks for a negative length');
  CheckInt(Length(RulerTicks(10, luMM, 0)), 0, 'no ticks at no scale');

  // At any zoom: in order, from 0, never past the end, never crowded unless
  // already at the coarsest step.
  for U := Low(TLabelUnit) to High(TLabelUnit) do
    for Px in Scales do
      begin
        T := RulerTicks(SampleTagWidthMM, U, Px);
        Check(Length(T) > 0, Format('%s at %g: has ticks', [LabelUnitAbbr[U], Px]));
        CheckNum(T[0].PosMM, 0, Format('%s at %g: from 0', [LabelUnitAbbr[U], Px]));
        Check(T[High(T)].PosMM <= SampleTagWidthMM + 1E-6, Format('%s at %g: within', [LabelUnitAbbr[U], Px]));
        for i := 1 to High(T) do
          begin
            Check(T[i].PosMM > T[i - 1].PosMM, Format('%s at %g: in order', [LabelUnitAbbr[U], Px]));
            Check(((T[i].PosMM - T[i - 1].PosMM) * Px >= RulerMinTickSpacingPx - 1E-6) or
                  (Px < 0.1), Format('%s at %g: not crowded', [LabelUnitAbbr[U], Px]));
          end;
      end;
end;

// The rulers are drawn in their bands and leave the label area alone.
procedure RulerDrawing;
const
  Back = clFuchsia;
var
  Bmp: TBitmap;
  S: TLabelScale;
begin
  Bmp := TBitmap.Create;
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.SetSize(400, 150);
    Bmp.Canvas.Brush.Color := Back;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    S := LabelScale(96, 1, Point(34, 34));
    DrawLabelRulers(Bmp.Canvas, Rect(0, 0, Bmp.Width, Bmp.Height), S,
                    SampleTagWidthMM, SampleTagHeightMM, luInch, 20, 11);
    Check(Bmp.Canvas.Pixels[300, 5] <> Back, 'top ruler is drawn');
    Check(Bmp.Canvas.Pixels[5, 120] <> Back, 'left ruler is drawn');
    Check(Bmp.Canvas.Pixels[200, 60] = Back, 'label area is left alone');
  finally
    Bmp.Free;
  end;
end;

{ ---- designer: editor ---- }

type
  TChangeCounter = class
    Count: Integer;
    procedure Changed(Sender: TObject);
  end;

procedure TChangeCounter.Changed(Sender: TObject);
begin
  Inc(Count);
end;

procedure SizeRange;

  procedure Raises(const AW, AH: Double);
  var
    Raised: Boolean;
  begin
    Raised := False;
    try
      CheckLabelSize(AW, AH);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, Format('%g x %g is refused', [AW, AH]));
  end;

begin
  Check(LabelSizeInRange(LabelMinSizeMM, LabelMinSizeMM), 'smallest label');
  Check(LabelSizeInRange(LabelMaxSizeMM, LabelMaxSizeMM), 'largest label');
  Check(LabelSizeInRange(SampleTagWidthMM, SampleTagHeightMM), 'sample label');
  Check(not LabelSizeInRange(4.99, 10), 'too narrow');
  Check(not LabelSizeInRange(10, 300.01), 'too tall');
  Check(not LabelSizeInRange(0, 0), 'no size');
  CheckLabelSize(SampleTagWidthMM, SampleTagHeightMM);
  Raises(4, 10);
  Raises(10, 301);
  Raises(-10, 10);
end;

procedure Editor;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  Kept: TLabelDesign;
  Raised: Boolean;
begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Check(not Ed.HasDesign and (Ed.Design = nil), 'starts with no design');
    CheckInt(Ed.DesignNo, 0, 'no design number');
    Check(not Ed.Modified, 'nothing to save');
    Ed.SetName('X');
    Ed.SetSize(50, 20);
    CheckInt(Counter.Count, 0, 'no design: operations do nothing');

    Ed.Open(CreateSampleLabelDesign, 7);
    Check(Ed.HasDesign, 'open: has a design');
    CheckInt(Ed.DesignNo, 7, 'open: design number');
    Check(not Ed.Modified, 'open: nothing to save');
    CheckInt(Counter.Count, 1, 'open: one change event');

    Ed.SetName('  Rings  ');
    CheckText(Ed.Design.Name, 'Rings', 'rename trims');
    Check(Ed.Modified, 'rename: to save');
    CheckInt(Counter.Count, 2, 'rename: one event');
    Ed.SetName('Rings ');
    CheckInt(Counter.Count, 2, 'same name: no event');

    Ed.MarkSaved(9);
    CheckInt(Ed.DesignNo, 9, 'saved: new number');
    Check(not Ed.Modified, 'saved: nothing to save');
    CheckInt(Counter.Count, 3, 'saved: one event');

    Ed.SetSize(SampleTagWidthMM, SampleTagHeightMM);
    Ed.SetSize(SampleTagWidthMM + 0.0004, SampleTagHeightMM);
    CheckInt(Counter.Count, 3, 'same size: no event');
    Check(not Ed.Modified, 'same size: nothing to save');

    Ed.SetSize(50, 25);
    CheckNum(Ed.Design.WidthMM, 50, 'resized width');
    CheckNum(Ed.Design.HeightMM, 25, 'resized height');
    CheckInt(Ed.Design.Elements.Count, 4, 'resize keeps the elements');
    Check(Ed.Modified, 'resize: to save');
    CheckInt(Counter.Count, 4, 'resize: one event');

    Raised := False;
    try
      Ed.SetSize(4, 25);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, 'too small: refused');
    CheckNum(Ed.Design.WidthMM, 50, 'too small: width unchanged');
    CheckNum(Ed.Design.HeightMM, 25, 'too small: height unchanged');
    CheckInt(Counter.Count, 4, 'too small: no event');

    Ed.SetSize(LabelMinSizeMM, LabelMaxSizeMM);
    CheckInt(Counter.Count, 5, 'limits are allowed');

    // Opening the design already open keeps it.
    Kept := Ed.Design;
    Ed.Open(Kept, 3);
    Check(Ed.Design = Kept, 'reopen keeps the design');
    CheckInt(Ed.DesignNo, 3, 'reopen: number');
    Check(not Ed.Modified, 'reopen: nothing to save');

    Ed.Open(TLabelDesign.Create, 0);
    CheckInt(Ed.DesignNo, 0, 'unsaved design: no number');
    CheckNum(Ed.Design.WidthMM, SampleTagWidthMM, 'new design: sample size');
    CheckInt(Counter.Count, 7, 'open again: one event');

    Ed.SetName('Bracelets');
    Ed.Close;
    Check(not Ed.HasDesign, 'closed: no design');
    CheckInt(Ed.DesignNo, 0, 'closed: no number');
    Check(not Ed.Modified, 'closed: nothing to save');
    CheckInt(Counter.Count, 9, 'close: one event');

    Ed.Open(CreateSampleLabelDesign, 1);   // freed by the editor below
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

procedure DesignNames;
begin
  CheckText(UniqueDesignName('New label', []), 'New label', 'free name');
  CheckText(UniqueDesignName('New label', ['New label']), 'New label 2', 'second');
  CheckText(UniqueDesignName('New label', ['new label', 'NEW LABEL 2']), 'New label 3', 'ignores case');
  CheckText(UniqueDesignName('New label', ['New label 2']), 'New label', 'base is free');
  CheckText(UniqueDesignName(' New label ', ['New label ']), 'New label 2', 'trims');
end;

begin
  try
    FieldList;
    Formatting;
    RoundTrip;
    Defaults;
    Refusals;
    Scale;
    SharedEdges;
    Fonts;
    Texts;
    Drawing;
    Units;
    Rulers;
    RulerDrawing;
    SizeRange;
    Editor;
    DesignNames;
    Writeln('PASS: ', Checks, ' checks');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
