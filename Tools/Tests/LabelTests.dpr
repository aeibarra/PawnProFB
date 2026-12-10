program LabelTests;

{ Price tags (Docs/PriceTags_Plan.md): the field list and value formatting
  (uLabelFields), designs and their JSON (uLabelDesign), the layout
  arithmetic and drawing (uLabelRender), and the designer's units, rulers and
  editor (uLabelUnits, uLabelRuler, uLabelEditor: label setup, then placing,
  selecting, moving, resizing and removing elements, fonts, alignment and
  fixed text), text too long for its box, the printer's page and fit
  warnings (uLabelPage), barcodes (uLabelBarcode: Code 128, checked
  against reportlab's tables; bars in whole printer dots), turned
  elements and no-print zones (2f), copy names (2g), missing fonts
  (step 3) and the tag queue's words and condition (step 4). Run after any change to the uLabel* units:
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
  uLabelEditor in '..\..\uLabelEditor.pas',
  uLabelPage in '..\..\uLabelPage.pas',
  uLabelBarcode in '..\..\uLabelBarcode.pas',
  uLabelQueue in '..\..\uLabelQueue.pas';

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
    Refused('{"format":1,"widthMM":50,"heightMM":20,"elements":[{"kind":"qrcode","widthMM":5,"heightMM":5}]}',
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

// 2g: a copy's name.
procedure CopyNames;
var
  Long, Name: string;
begin
  CheckText(CopyDesignName('Ring tag', [], 60), 'Ring tag copy', 'copy: "<name> copy"');
  CheckText(CopyDesignName('Ring tag', ['Ring tag', 'ring tag COPY'], 60), 'Ring tag copy 2',
            'copy: the next number, ignoring case');
  CheckText(CopyDesignName(' Ring tag ', [], 60), 'Ring tag copy', 'copy: trims');
  Long := StringOfChar('A', 58);
  Name := CopyDesignName(Long, [], 60);
  CheckText(Name, StringOfChar('A', 52) + ' copy', 'copy of a long name: cut to fit');
  Name := CopyDesignName(Long, [Name], 60);
  CheckText(Name, StringOfChar('A', 52) + ' copy 2', 'copy of a long name, numbered');
  Check(Length(StringOfChar('A', 52) + ' copy 99') <= 60, 'room kept for a number up to 99');
  CheckText(CopyDesignName(StringOfChar('A', 51) + ' B', [], 60), StringOfChar('A', 51) + ' copy',
            'copy: no space left before "copy" when cut');
end;

{ ---- designer: placing elements (2b) ---- }

procedure FieldCaptions;
begin
  CheckText(LabelFieldCaption(LabelFieldPrice), 'Price', 'price caption');
  CheckText(LabelFieldCaption('item_number'), 'Item number', 'caption ignores case');
  CheckText(LabelFieldCaption('NO_SUCH_FIELD'), 'NO_SUCH_FIELD', 'unknown field: its id');
end;

procedure ScaleBack;
var
  S: TLabelScale;
  MM: Double;
const
  Lengths: array[0..3] of Double = (0, 1.5, 12.7, 55.88);
begin
  S := LabelScale(96, 4, Point(34, 20));
  CheckNum(S.ToMMX(34), 0, 'origin x back to 0');
  CheckNum(S.ToMMY(20), 0, 'origin y back to 0');
  for MM in Lengths do
    begin
      Check(Abs(S.ToMMX(S.ToX(MM)) - MM) <= 0.5 / S.PixelsPerMM, Format('x %g mm there and back', [MM]));
      Check(Abs(S.ToMMY(S.ToY(MM)) - MM) <= 0.5 / S.PixelsPerMM, Format('y %g mm there and back', [MM]));
    end;
  Check(S.ToMMX(0) < 0, 'left of the label is negative');
end;

procedure HitTest;
var
  D: TLabelDesign;
begin
  D := CreateSampleLabelDesign;   // price, item number on the left; karat, weight on the right
  try
    CheckInt(D.ElementAt(5, 3, 0), 0, 'on the price');
    CheckInt(D.ElementAt(5, 9, 0), 1, 'on the item number');
    CheckInt(D.ElementAt(SampleTagWidthMM - 5, 9, 0), 3, 'on the weight');
    CheckInt(D.ElementAt(28, 6, 0), -1, 'on the blank tail');
    CheckInt(D.ElementAt(0.5, 3, 0), -1, 'just left of the price');
    CheckInt(D.ElementAt(0.5, 3, 0.5), 0, 'just left of the price, within the tolerance');
    D.AddText('Over', 0, 0, 20, 12.7);
    CheckInt(D.ElementAt(5, 3, 0), 4, 'the one on top wins');
    CheckInt(D.ElementAt(-1, -1, 0), -1, 'off the label');
  finally
    D.Free;
  end;
end;

procedure Snapping;
begin
  CheckNum(SnapToGrid(0), 0, 'snap 0');
  CheckNum(SnapToGrid(0.04), 0, 'snap 0.04');
  CheckNum(SnapToGrid(0.06), 0.1, 'snap 0.06');
  CheckNum(SnapToGrid(0.33), 0.3, 'snap 0.33');
  CheckNum(SnapToGrid(1.26), 1.3, 'snap 1.26');
  CheckNum(SnapToGrid(-0.07), -0.1, 'snap -0.07');
end;

procedure EditorElements;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E: TLabelElement;
  Raised: Boolean;
  i, Before: Integer;
begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    CheckInt(Ed.SelectedIndex, -1, 'no design: nothing selected');
    Check(Ed.Selected = nil, 'no design: no selected element');
    CheckInt(Ed.ElementAt(1, 1, 0), -1, 'no design: nothing to hit');
    Check(Ed.AddField(LabelFieldPrice, 1, 1, 5, 3) = nil, 'no design: nothing added');
    Ed.MoveSelectedBy(1, 1);
    Ed.DeleteSelected;
    CheckInt(Counter.Count, 0, 'no design: no events');

    Ed.Open(CreateSampleLabelDesign, 1);
    Counter.Count := 0;

    // Selecting is not a change to the design.
    Ed.Select(2);
    CheckInt(Ed.SelectedIndex, 2, 'select');
    Check(Ed.Selected = Ed.Design.Elements[2], 'selected element');
    Check(not Ed.Modified, 'select: nothing to save');
    CheckInt(Counter.Count, 1, 'select: one event');
    Ed.Select(2);
    CheckInt(Counter.Count, 1, 'same selection: no event');
    Ed.Select(99);
    CheckInt(Ed.SelectedIndex, -1, 'no such element: nothing selected');
    CheckInt(Counter.Count, 2, 'deselect: one event');
    Ed.Select(-1);
    CheckInt(Counter.Count, 2, 'still nothing: no event');

    // The selected element wins where elements overlap.
    Ed.Design.AddText('Over', 0, 0, 20, 12.7);     // index 4, over the price
    CheckInt(Ed.ElementAt(5, 3, 0), 4, 'nothing selected: the one on top');
    Ed.Select(0);
    CheckInt(Ed.ElementAt(5, 3, 0), 0, 'the selected one, though under');
    CheckInt(Ed.ElementAt(SampleTagWidthMM - 5, 9, 0), 3, 'elsewhere: what is there');
    Ed.Select(4);
    Ed.DeleteSelected;
    CheckInt(Ed.Design.Elements.Count, 4, 'delete: one fewer');
    CheckInt(Ed.SelectedIndex, -1, 'delete: nothing selected');
    Check(Ed.Modified, 'delete: to save');
    Ed.MarkSaved(1);
    Counter.Count := 0;
    Ed.DeleteSelected;
    CheckInt(Counter.Count, 0, 'delete with nothing selected: no event');

    // Adding a field.
    Raised := False;
    try
      Ed.AddField('NO_SUCH_FIELD', 10, 5, 5, 3);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, 'unknown field: refused');
    CheckInt(Ed.Design.Elements.Count, 4, 'unknown field: nothing added');
    CheckInt(Counter.Count, 0, 'unknown field: no event');
    Check(not Ed.Modified, 'unknown field: nothing to save');

    E := Ed.AddField('price', 20, 6, 10, 3.2);
    CheckText(E.FieldId, LabelFieldPrice, 'added: the field''s own id');
    Check(E.Kind = lekField, 'added: a field');
    CheckNum(E.WidthMM, 11, 'added: text width + room');
    CheckNum(E.HeightMM, 3.6, 'added: text height + room');
    CheckNum(E.LeftMM, 14.5, 'added: centred across');
    CheckNum(E.TopMM, 4.2, 'added: centred down');
    CheckText(E.FontName, DefaultLabelFontName, 'added: default font');
    Check(SameValue(E.FontSize, DefaultLabelFontSize), 'added: default size');
    CheckInt(Ed.SelectedIndex, 4, 'added: selected');
    Check(Ed.Modified, 'added: to save');
    CheckInt(Counter.Count, 1, 'added: one event');

    E := Ed.AddField(LabelFieldKarat, 10, 5, 10.01, 3.2);
    CheckNum(E.WidthMM, 11.1, 'sizes round up to a tenth');
    E := Ed.AddField(LabelFieldKarat, 0, 0, 10, 3.2);
    Check((E.LeftMM = 0) and (E.TopMM = 0), 'dropped on the corner: stays on the label');
    E := Ed.AddField(LabelFieldKarat, 100, 100, 10, 3.2);
    CheckNum(E.LeftMM, SampleTagWidthMM - 11, 'dropped past the edge: at the right edge');
    CheckNum(E.TopMM, SampleTagHeightMM - 3.6, 'dropped past the edge: at the bottom');
    E := Ed.AddField(LabelFieldDescription, 10, 5, 200, 50);
    CheckNum(E.WidthMM, SampleTagWidthMM, 'long text: no wider than the label');
    CheckNum(E.HeightMM, SampleTagHeightMM, 'tall text: no taller than the label');
    Check((E.LeftMM = 0) and (E.TopMM = 0), 'label-sized: at the corner');
    E := Ed.AddField(LabelFieldKarat, 10, 5, 0, 0);
    CheckNum(E.WidthMM, LabelMinElementSizeMM, 'empty text: smallest width');
    CheckNum(E.HeightMM, LabelMinElementSizeMM, 'empty text: smallest height');
    CheckInt(Ed.SelectedIndex, Ed.Design.Elements.Count - 1, 'the last added is selected');

    // Moving.
    E := Ed.AddField(LabelFieldWeight, 20, 6, 10, 3.2);    // 11 x 3.6
    Counter.Count := 0;
    Ed.MoveSelectedTo(1, 1);
    CheckNum(E.LeftMM, 1, 'moved across');
    CheckNum(E.TopMM, 1, 'moved down');
    CheckInt(Counter.Count, 1, 'move: one event');
    Ed.MoveSelectedTo(1, 1);
    CheckInt(Counter.Count, 1, 'same place: no event');
    Ed.MoveSelectedBy(LabelNudgeMM, 0);
    CheckNum(E.LeftMM, 1.1, 'nudged');
    for i := 1 to 10 do
      Ed.MoveSelectedBy(LabelNudgeMM, LabelNudgeMM);
    CheckNum(E.LeftMM, 2.1, 'ten nudges: no drift across');
    CheckNum(E.TopMM, 2, 'ten nudges: no drift down');
    Ed.MoveSelectedTo(-5, -5);
    Check((E.LeftMM = 0) and (E.TopMM = 0), 'not past the top-left corner');
    Ed.MoveSelectedTo(1000, 1000);
    CheckNum(E.LeftMM, SampleTagWidthMM - 11, 'not past the right edge');
    CheckNum(E.TopMM, SampleTagHeightMM - 3.6, 'not past the bottom');
    Before := Counter.Count;
    Ed.MoveSelectedBy(LabelBigNudgeMM, LabelBigNudgeMM);
    CheckInt(Counter.Count, Before, 'pushed against the corner: no event');

    Ed.Select(-1);
    Before := Counter.Count;
    Ed.MoveSelectedBy(1, 1);
    CheckInt(Counter.Count, Before, 'nothing selected: no move');

    // Opening and closing clear the selection.
    Ed.Select(0);
    Ed.Open(CreateSampleLabelDesign, 2);
    CheckInt(Ed.SelectedIndex, -1, 'open: nothing selected');
    Ed.Select(0);
    Ed.Close;
    CheckInt(Ed.SelectedIndex, -1, 'close: nothing selected');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

procedure Measuring;
var
  W1, H1, W2, H2: Double;
begin
  MeasureLabelText('Arial', 8, False, 'iiii', W1, H1);
  MeasureLabelText('Arial', 8, False, 'WWWW', W2, H2);
  Check(W2 > W1, 'wide letters measure wider');
  CheckNum(H1, H2, 'line height does not depend on the text');
  Check((H1 > 2.5) and (H1 < 4.5), Format('8 pt line is about 3 mm: %g', [H1]));
  MeasureLabelText('Arial', 16, False, 'WWWW', W1, H1);
  Check((H1 / H2 > 1.8) and (H1 / H2 < 2.2), 'twice the size, twice the height');
  Check((W1 / W2 > 1.8) and (W1 / W2 < 2.2), 'twice the size, twice the width');
  MeasureLabelText('Arial', 8, True, 'Price', W1, H1);
  MeasureLabelText('Arial', 8, False, 'Price', W2, H2);
  Check(W1 >= W2, 'bold is no narrower');
  MeasureLabelText('Arial', 8, False, '', W1, H1);
  CheckNum(W1, 0, 'no text, no width');
end;

// A field with no value is blank on paper; the designer can show its name.
procedure EmptyFieldNames;
const
  Back = clFuchsia;
var
  Bmp: TBitmap;
  D: TLabelDesign;
  Values: TLabelValues;
  S: TLabelScale;
  LabelR: TRect;

  function NonWhiteOnLabel: Integer;
  var
    X, Y: Integer;
  begin
    Result := 0;
    for Y := LabelR.Top to LabelR.Bottom - 1 do
      for X := LabelR.Left to LabelR.Right - 1 do
        if Bmp.Canvas.Pixels[X, Y] <> clWhite then
          Inc(Result);
  end;

begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  Values := TLabelValues.Create;       // no values at all
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.SetSize(300, 100);
    D.WidthMM := 30;                    // 227 x 76 pixels: fits the bitmap
    D.HeightMM := 10;
    D.AddField(LabelFieldBrand, 2, 2, 25, 6);
    S := LabelScale(96, 2, Point(10, 10));
    LabelR := LabelRect(S, D);

    DrawLabel(Bmp.Canvas, D, Values, S, []);
    CheckInt(NonWhiteOnLabel, 0, 'empty field: nothing printed');
    DrawLabel(Bmp.Canvas, D, Values, S, [ldoHints]);
    Check(NonWhiteOnLabel > 0, 'empty field: the designer shows its name');
  finally
    Values.Free;
    D.Free;
    Bmp.Free;
  end;
end;

procedure SelectionMark;
var
  Bmp: TBitmap;
  D: TLabelDesign;
  S: TLabelScale;
  R: TRect;
begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.SetSize(300, 100);
    Bmp.Canvas.Brush.Color := clWhite;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    S := LabelScale(96, 2, Point(10, 10));
    R := ElementRect(S, D.AddField(LabelFieldPrice, 5, 3, 20, 5));
    DrawSelection(Bmp.Canvas, S, D.Elements[0]);
    CheckInt(Bmp.Canvas.Pixels[R.Left - 1, R.Top + 5], ColorToRGB(clHighlight), 'mark just outside the box');
    CheckInt(Bmp.Canvas.Pixels[R.Left - 2, R.Top + 5], ColorToRGB(clHighlight), 'mark two pixels thick');
    CheckInt(Bmp.Canvas.Pixels[R.Left + 3, R.Top + 5], clWhite, 'inside the box is left alone');
  finally
    D.Free;
    Bmp.Free;
  end;
end;

{ ---- designer: resizing and exact boxes (2c) ---- }

procedure BoundsRecord;
var
  B: TLabelBounds;
  E: TLabelElement;
begin
  B := LabelBounds(10, 3, 11, 3.6);
  CheckNum(B.RightMM, 21, 'right edge');
  CheckNum(B.BottomMM, 6.6, 'bottom edge');
  E := TLabelElement.Create(lekField);
  try
    E.Bounds := B;
    CheckNum(E.LeftMM, 10, 'bounds set left');
    CheckNum(E.HeightMM, 3.6, 'bounds set height');
    E.TopMM := 4;
    CheckNum(E.Bounds.TopMM, 4, 'bounds read back');
    CheckNum(E.Bounds.WidthMM, 11, 'bounds read back width');
  finally
    E.Free;
  end;
end;

procedure Handles;
const
  Size = 7;
var
  D: TLabelDesign;
  E, Tiny: TLabelElement;
  S: TLabelScale;
  R, HR: TRect;
  H, Found: TLabelHandle;
begin
  D := TLabelDesign.Create;
  try
    S := LabelScale(96, 4, Point(34, 34));
    E := D.AddField(LabelFieldPrice, 10, 3, 11, 4);
    R := ElementRect(S, E);
    Check(HandleRect(S, E, lhTopLeft, Size) = Rect(R.Left - Size, R.Top - Size, R.Left, R.Top), 'top-left handle');
    Check(HandleRect(S, E, lhBottomRight, Size) = Rect(R.Right, R.Bottom, R.Right + Size, R.Bottom + Size),
          'bottom-right handle');
    HR := HandleRect(S, E, lhTop, Size);
    CheckInt(HR.Width, Size, 'side handle width');
    CheckInt(HR.Bottom, R.Top, 'top handle sits on the box');
    Check(Abs((HR.Left + HR.Right) div 2 - (R.Left + R.Right) div 2) <= 1, 'top handle centred');

    for H := Low(TLabelHandle) to High(TLabelHandle) do
      begin
        HR := HandleRect(S, E, H, Size);
        Check(not HR.IntersectsWith(R), 'handles leave the box free to grab');
        Check(HandleAt(S, E, HR.CenterPoint, Size, Found) and (Found = H), 'handle found at its centre');
      end;
    Check(not HandleAt(S, E, R.CenterPoint, Size, Found), 'inside the box: no handle');
    Check(not HandleAt(S, E, Point(R.Right + 50, R.Bottom + 50), Size, Found), 'far away: no handle');

    // A tiny element at 100 %: the side handles overlap the corners, which win.
    S := LabelScale(96, 1, Point(34, 34));
    Tiny := D.AddField(LabelFieldKarat, 10, 3, 1, 1);
    HR := HandleRect(S, Tiny, lhTopLeft, Size);
    Check(HandleAt(S, Tiny, Point(HR.Right - 1, HR.Bottom - 1), Size, Found) and (Found = lhTopLeft),
          'tiny element: the corner wins');

    Check(LabelHandleEdges[lhTopLeft] = [leLeft, leTop], 'top-left moves left and top');
    Check(LabelHandleEdges[lhBottomRight] = [leRight, leBottom], 'bottom-right moves right and bottom');
    Check(LabelHandleEdges[lhRight] = [leRight], 'right moves right');
    Check(LabelHandleEdges[lhTop] = [leTop], 'top moves top');
  finally
    D.Free;
  end;
end;

procedure EditorResize;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E, Other: TLabelElement;
  Start: TLabelBounds;

  procedure Resize(AEdges: TLabelEdges; const ADX, ADY, AL, AT, AW, AH: Double; const AName: string);
  begin
    Ed.ResizeSelected(Start, AEdges, ADX, ADY);
    CheckNum(E.LeftMM, AL, AName + ': left');
    CheckNum(E.TopMM, AT, AName + ': top');
    CheckNum(E.WidthMM, AW, AName + ': width');
    CheckNum(E.HeightMM, AH, AName + ': height');
  end;

begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Ed.ResizeSelected(LabelBounds(0, 0, 5, 5), [leRight], 1, 0);
    CheckInt(Counter.Count, 0, 'no design: nothing resized');

    Ed.Open(TLabelDesign.Create, 1);               // 55.88 x 12.7
    Other := Ed.Design.AddField(LabelFieldKarat, 30, 1, 5, 3);
    E := Ed.Design.AddField(LabelFieldPrice, 10, 3, 10, 4);
    Ed.Select(1);
    Start := E.Bounds;
    Counter.Count := 0;

    Ed.ResizeSelected(Start, [leRight], 0, 0);
    CheckInt(Counter.Count, 0, 'no movement: no event');

    Resize([leRight], 2, 0, 10, 3, 12, 4, 'wider to the right');
    Check(Ed.Modified, 'resize: to save');
    CheckInt(Counter.Count, 1, 'resize: one event');
    Resize([leRight], 2, 0, 10, 3, 12, 4, 'again from the same start');
    CheckInt(Counter.Count, 1, 'same result: no event');
    Resize([leLeft], -2, 0, 8, 3, 12, 4, 'wider to the left');
    Resize([leLeft, leTop], 1, 1, 11, 4, 9, 3, 'top-left corner inwards');
    Resize([leRight, leBottom], 1.5, 0.5, 10, 3, 11.5, 4.5, 'bottom-right corner outwards');
    Resize([leTop], 0, 2, 10, 5, 10, 2, 'top edge down');
    Resize([leRight], 0, 7, 10, 3, 10, 4, 'the right edge ignores up-down');

    // Stops at the label's edges.
    Resize([leRight], 100, 0, 10, 3, SampleTagWidthMM - 10, 4, 'right edge stops at the label');
    Resize([leBottom], 0, 100, 10, 3, 10, SampleTagHeightMM - 3, 'bottom stops at the label');
    Resize([leLeft], -100, 0, 0, 3, 20, 4, 'left edge stops at 0');
    Resize([leTop], 0, -100, 10, 0, 10, 7, 'top stops at 0');

    // Stops short of the opposite edge.
    Resize([leRight], -100, 0, 10, 3, LabelMinElementSizeMM, 4, 'right edge keeps the smallest width');
    Resize([leLeft], 100, 0, 20 - LabelMinElementSizeMM, 3, LabelMinElementSizeMM, 4,
           'left edge keeps the smallest width');
    Resize([leTop], 0, 100, 10, 7 - LabelMinElementSizeMM, 10, LabelMinElementSizeMM,
           'top keeps the smallest height');

    Check((Other.LeftMM = 30) and (Other.WidthMM = 5), 'other elements stay as they were');
    CheckInt(Ed.SelectedIndex, 1, 'still selected');

    Ed.Select(-1);
    Counter.Count := 0;
    Ed.ResizeSelected(Start, [leRight], 3, 0);
    CheckInt(Counter.Count, 0, 'nothing selected: nothing resized');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

procedure EditorTypedBounds;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E: TLabelElement;

  procedure Refused(const AL, AT, AW, AH: Double; const AName: string);
  var
    Raised: Boolean;
    Before: TLabelBounds;
    Events: Integer;
  begin
    Before := E.Bounds;
    Events := Counter.Count;
    Raised := False;
    try
      Ed.SetSelectedBounds(LabelBounds(AL, AT, AW, AH));
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, AName + ': refused');
    Check((E.LeftMM = Before.LeftMM) and (E.TopMM = Before.TopMM) and
          (E.WidthMM = Before.WidthMM) and (E.HeightMM = Before.HeightMM), AName + ': box unchanged');
    CheckInt(Counter.Count, Events, AName + ': no event');
  end;

var
  Msg: string;
begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Ed.Open(TLabelDesign.Create, 1);               // 55.88 x 12.7
    E := Ed.Design.AddField(LabelFieldPrice, 10, 3, 10, 4);
    Ed.SetSelectedBounds(LabelBounds(1, 1, 1, 1));
    CheckInt(Counter.Count, 1, 'nothing selected: only the open event');

    Ed.Select(0);
    Counter.Count := 0;
    Ed.SetSelectedBounds(LabelBounds(5, 2, 20, 5));
    Check((E.LeftMM = 5) and (E.TopMM = 2) and (E.WidthMM = 20) and (E.HeightMM = 5), 'typed box');
    Check(Ed.Modified, 'typed box: to save');
    CheckInt(Counter.Count, 1, 'typed box: one event');
    Ed.SetSelectedBounds(LabelBounds(5, 2, 20, 5));
    CheckInt(Counter.Count, 1, 'same box: no event');

    Refused(5, 2, 0.5, 5, 'too narrow');
    Refused(5, 2, 20, 0, 'no height');
    Refused(0, 2, 60, 5, 'wider than the label');
    Refused(0, 0, 20, 13, 'taller than the label');
    Refused(-1, 2, 20, 5, 'left below 0');
    Refused(5, -0.5, 20, 5, 'top below 0');
    Refused(40, 2, 20, 5, 'past the right edge');
    Refused(5, 10, 20, 5, 'past the bottom');

    Msg := '';
    try
      Ed.SetSelectedBounds(LabelBounds(5, 2, 0.5, 5));
    except
      on X: ELabelDesignError do
        Msg := X.Message;
    end;
    Check(Pos('1 mm (0.04 in)', Msg) > 0, 'the smallest size in mm and inches: ' + Msg);

    // A hair past the edge (a rounded inch value) is fitted exactly.
    Ed.SetSelectedBounds(LabelBounds(35.9, 2, 20, 5));
    CheckNum(E.LeftMM, SampleTagWidthMM - 20, 'a hair past the right edge: fitted');
    CheckNum(E.WidthMM, 20, 'a hair past the right edge: width kept');
    Ed.SetSelectedBounds(LabelBounds(5, 2, 0.98, 5));
    CheckNum(E.WidthMM, LabelMinElementSizeMM, 'a hair under the smallest width: fitted');
    // Inches typed to the label's edge: 1.7 in + 0.5 in on a 2.2 in label.
    Ed.SetSelectedBounds(LabelBounds(UnitToMM(1.7, luInch), 0, UnitToMM(0.5, luInch), UnitToMM(0.5, luInch)));
    CheckNum(E.Bounds.RightMM, SampleTagWidthMM, 'inches to the edge fit');
    CheckNum(E.HeightMM, SampleTagHeightMM, 'the label''s full height fits');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

procedure HandleDrawing;
const
  Back = clFuchsia;
  Size = 7;
var
  Bmp: TBitmap;
  D: TLabelDesign;
  S: TLabelScale;
  HR: TRect;
begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.SetSize(300, 100);
    S := LabelScale(96, 2, Point(20, 20));
    D.AddField(LabelFieldPrice, 5, 3, 20, 5);
    HR := HandleRect(S, D.Elements[0], lhTopLeft, Size);

    Bmp.Canvas.Brush.Color := Back;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    DrawSelection(Bmp.Canvas, S, D.Elements[0]);
    CheckInt(Bmp.Canvas.Pixels[HR.Left + 1, HR.Top + 1], Back, 'no handles asked: none drawn');

    DrawSelection(Bmp.Canvas, S, D.Elements[0], Size);
    CheckInt(Bmp.Canvas.Pixels[HR.Left + 3, HR.Top + 3], clWhite, 'handle filled white');
    CheckInt(Bmp.Canvas.Pixels[HR.Left, HR.Top + 3], ColorToRGB(clHighlight), 'handle edged in the highlight');
  finally
    D.Free;
    Bmp.Free;
  end;
end;

// Double-click: the box fits its text again, and the text stays put.
procedure EditorFit;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E: TLabelElement;
  D: TLabelDesign;

  procedure Fit(AAlign: TLabelTextAlign; const AL, AT, AW, AH, ATextW, ATextH,
    AExpL, AExpT, AExpW, AExpH: Double; const AName: string);
  begin
    E.Align := AAlign;
    E.Bounds := LabelBounds(AL, AT, AW, AH);
    Ed.FitSelectedToText(ATextW, ATextH);
    CheckNum(E.LeftMM, AExpL, AName + ': left');
    CheckNum(E.TopMM, AExpT, AName + ': top');
    CheckNum(E.WidthMM, AExpW, AName + ': width');
    CheckNum(E.HeightMM, AExpH, AName + ': height');
  end;

begin
  D := TLabelDesign.Create;
  try
    D.AddField(LabelFieldPrice, 0, 0, 5, 5);
    CheckText(ElementSampleText(D.Elements[0]), '$1,250', 'a field fits its sample value');
    CheckText(ElementSampleText(D.AddText('Thank you', 0, 0, 5, 5)), 'Thank you', 'a text fits itself');
    CheckText(ElementSampleText(D.AddField('NO_SUCH_FIELD', 0, 0, 5, 5)), 'NO_SUCH_FIELD',
              'an unknown field fits its name');
  finally
    D.Free;
  end;

  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Ed.FitSelectedToText(10, 3.2);
    CheckInt(Counter.Count, 0, 'no design: nothing fitted');

    Ed.Open(TLabelDesign.Create, 1);               // 55.88 x 12.7
    E := Ed.Design.AddField(LabelFieldDescription, 10, 3, 20, 6);
    Ed.FitSelectedToText(10, 3.2);
    CheckNum(E.WidthMM, 20, 'nothing selected: nothing fitted');
    Ed.Select(0);
    Counter.Count := 0;

    // Text 10 x 3.2 mm: the box is 11 x 3.6, as when a field is added.
    Fit(ltaLeft,   10, 3, 20, 6, 10, 3.2, 10,   4.2, 11, 3.6, 'left-aligned keeps its left edge');
    Check(Ed.Modified, 'fit: to save');
    CheckInt(Counter.Count, 1, 'fit: one event');
    Ed.FitSelectedToText(10, 3.2);
    CheckInt(Counter.Count, 1, 'already fitted: no event');
    Fit(ltaCenter, 10, 3, 20, 6, 10, 3.2, 14.5, 4.2, 11, 3.6, 'centred keeps its centre');
    Fit(ltaRight,  10, 3, 20, 6, 10, 3.2, 19,   4.2, 11, 3.6, 'right-aligned keeps its right edge');
    Fit(ltaLeft,   10, 3, 2, 1, 10, 3.2, 10,   1.7, 11, 3.6, 'a box too small grows');
    Fit(ltaLeft,   50, 3, 5, 3.6, 10, 3.2, SampleTagWidthMM - 11, 3, 11, 3.6,
        'growing past the right edge: kept on the label');
    Fit(ltaCenter, 0, 0, 3, 2, 10, 3.2, 0, 0, 11, 3.6, 'growing past the corner: kept on the label');
    Fit(ltaLeft,   10, 3, 20, 6, 200, 50, 0, 0, SampleTagWidthMM, SampleTagHeightMM,
        'a text bigger than the label: the whole label');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

{ ---- printing: the printer's page (uLabelPage) ---- }

function HasText(const AList: TArray<string>; const APart: string): Boolean;
var
  S: string;
begin
  for S in AList do
    if Pos(APart, S) > 0 then
      exit(True);
  Result := False;
end;

procedure PageFromCaps;
var
  P: TLabelPage;
begin
  // An 80 mm receipt printer at 203 dpi: 72 mm printable, 4 mm in from the left.
  P := LabelPageFromCaps('Epson', 203, 203, 640, 2374, 32, 0, 576, 2374);
  CheckText(P.PrinterName, 'Epson', 'printer name');
  Check(SameValue(P.PaperWidthMM, 80.08, 0.01), Format('paper width %g', [P.PaperWidthMM]));
  Check(SameValue(P.PaperHeightMM, 297.04, 0.01), Format('paper height %g', [P.PaperHeightMM]));
  Check(SameValue(P.PrintableLeftMM, 4.0, 0.01), Format('printable left %g', [P.PrintableLeftMM]));
  CheckNum(P.PrintableTopMM, 0, 'printable top');
  Check(SameValue(P.PrintableWidthMM, 72.07, 0.01), Format('printable width %g', [P.PrintableWidthMM]));
  CheckInt(P.OffsetXDots, 32, 'offset in dots');
  CheckText(DescribeLabelPage(P, luMM),
            '203 dpi, paper 80.08 x 297.04 mm, printing from 4 mm on the left and 0 mm at the top',
            'page described in mm');
  CheckText(DescribeLabelPage(LabelPageFromCaps('X', 300, 600, 300, 600, 0, 0, 300, 600), luInch),
            '300 x 600 dpi, paper 1 x 1 in, printing from 0 in on the left and 0 in at the top',
            'page described in inches, dots not square');
  P := LabelPageFromCaps('Broken', 0, 0, 100, 100, 0, 0, 100, 100);
  CheckNum(P.PaperWidthMM, 0, 'no dpi: no size, no crash');
end;

procedure FitWarnings;
var
  D: TLabelDesign;
  W: TArray<string>;
  TagDots, TagHDots: Integer;
begin
  D := CreateSampleLabelDesign;   // 2.2 x 0.5 in
  try
    // A tag printer with the label's size, reaching the whole label.
    TagDots := Round(SampleTagWidthMM / 25.4 * 203);
    TagHDots := Round(SampleTagHeightMM / 25.4 * 203);
    W := LabelFitWarnings(D, LabelPageFromCaps('Tag', 203, 203, TagDots, TagHDots, 0, 0, TagDots, TagHDots), luInch);
    CheckInt(Length(W), 0, 'the right tag printer: no warnings');

    // Paper a hair off (drivers round): still no warning.
    W := LabelFitWarnings(D, LabelPageFromCaps('Tag', 203, 203, TagDots + 2, TagHDots + 2, 0, 0,
                                               TagDots + 2, TagHDots + 2), luInch);
    CheckInt(Length(W), 0, 'paper within half a millimetre: no warning');

    // Print to PDF: Letter, reachable everywhere.
    W := LabelFitWarnings(D, LabelPageFromCaps('PDF', 600, 600, 5100, 6600, 0, 0, 5100, 6600), luInch);
    CheckInt(Length(W), 1, 'Letter paper: one warning');
    Check(HasText(W, 'The paper set in the printer is 8.5 x 11 in and the label 2.2 x 0.5 in'),
          'Letter paper: says both sizes');

    // The 80 mm receipt printer: other paper, and 4 mm on the left out of reach.
    W := LabelFitWarnings(D, LabelPageFromCaps('Epson', 203, 203, 640, 2374, 32, 0, 576, 2374), luMM);
    CheckInt(Length(W), 2, 'receipt printer: two warnings');
    Check(HasText(W, '4 mm on the left'), 'receipt printer: the left 4 mm');
    Check(not HasText(W, 'on the right'), 'receipt printer: nothing cut on the right');

    // A label wider than the reachable part, and margins all round.
    D.WidthMM := 100;
    D.HeightMM := 30;
    W := LabelFitWarnings(D, LabelPageFromCaps('Laser', 300, 300, 1181, 354, 50, 50, 1081, 254), luMM);
    Check(HasText(W, '4.23 mm on the left'), 'margins: left');
    Check(HasText(W, '4.23 mm at the top'), 'margins: top');
    Check(HasText(W, '4.24 mm on the right'), 'margins: right');
    Check(HasText(W, '4.26 mm at the bottom'), 'margins: bottom');
    Check(not HasText(W, 'The paper set'), 'paper of the label''s size: no paper warning');

    W := LabelFitWarnings(D, LabelPageFromCaps('Odd', 300, 150, 1181, 177, 0, 0, 1181, 177), luMM);
    Check(HasText(W, 'not square (300 x 150 dpi)'), 'dots not square');
  finally
    D.Free;
  end;
end;

// The test print's frame: black, inside the label's edge, as thick as asked.
procedure EdgeFrame;
var
  Bmp: TBitmap;
  D: TLabelDesign;
  S: TLabelScale;
  R: TRect;
  W: Integer;
begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  try
    D.WidthMM := 30;
    D.HeightMM := 10;
    Bmp.PixelFormat := pf24bit;
    Bmp.SetSize(300, 120);
    Bmp.Canvas.Brush.Color := clFuchsia;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    S := LabelScale(203, 1, Point(10, 10));     // a label printer's dots
    R := LabelRect(S, D);
    W := S.ToPixels(0.2);
    CheckInt(W, 2, '0.2 mm at 203 dpi is 2 dots');

    DrawLabel(Bmp.Canvas, D, nil, S, []);
    CheckInt(Bmp.Canvas.Pixels[R.Left, R.Top], clWhite, 'no frame asked: the corner is white');

    DrawLabel(Bmp.Canvas, D, nil, S, [ldoEdgeFrame]);
    CheckInt(Bmp.Canvas.Pixels[R.Left, R.Top], clBlack, 'frame: the corner');
    CheckInt(Bmp.Canvas.Pixels[R.Left + W - 1, R.Top + 20], clBlack, 'frame: the left side, full width');
    CheckInt(Bmp.Canvas.Pixels[R.Left + W, R.Top + 20], clWhite, 'frame: no thicker than asked');
    CheckInt(Bmp.Canvas.Pixels[R.Right - 1, R.Bottom - 1], clBlack, 'frame: the far corner, inside');
    CheckInt(Bmp.Canvas.Pixels[R.Right, R.Top + 20], clFuchsia, 'frame: nothing outside the label');
  finally
    D.Free;
    Bmp.Free;
  end;
end;

{ ---- 2d: fonts, alignment, fixed text, text too long for its box ---- }

procedure FontSizes;
var
  P: Double;
begin
  CheckText(FormatFontSize(8), '8', 'whole size');
  CheckText(FormatFontSize(7.5), '7.5', 'half size');
  Check(TryParseFontSize('8', P) and SameValue(P, 8), 'typed 8');
  Check(TryParseFontSize(' 7,5 ', P) and SameValue(P, 7.5), 'typed with a comma');
  Check(TryParseFontSize('9 pt', P) and SameValue(P, 9), 'typed with pt');
  Check(TryParseFontSize('10PT', P) and SameValue(P, 10), 'typed with PT');
  Check(not TryParseFontSize('', P), 'blank: refused');
  Check(not TryParseFontSize('big', P), 'not a number: refused');
  Check(not TryParseFontSize('0', P), 'zero: refused');
  Check(not TryParseFontSize('-3', P), 'negative: refused');

  CheckNum(TidyFontSize(8), 8, 'whole stays');
  CheckNum(TidyFontSize(7.3), 7.5, '7.3 to 7.5');
  CheckNum(TidyFontSize(7.2), 7, '7.2 to 7');
  CheckNum(TidyFontSize(7.25), 7.5, 'a quarter goes up');
  CheckNum(TidyFontSize(6.75), 7, 'three quarters go up');
end;

// The shrink rule alone, with made-up text widths.
procedure FitHeights;
var
  Cut: Boolean;
  Calls: Integer;
  Linear, Wide, Narrow: TFunc<Integer, Integer>;
begin
  Calls := 0;
  Linear := function(H: Integer): Integer begin Inc(Calls); Result := H * 10; end;
  Wide := function(H: Integer): Integer begin Result := H * 10 + 40; end;     // small sizes relatively wider
  Narrow := function(H: Integer): Integer begin Result := H * 10 - 40; end;

  CheckInt(FitTextHeight(20, 5, 300, Linear, Cut), 20, 'fits: own height');
  Check(not Cut, 'fits: not cut');
  CheckInt(Calls, 1, 'fits: measured once');
  CheckInt(FitTextHeight(20, 5, 200, Linear, Cut), 20, 'exactly fits: own height');
  CheckInt(FitTextHeight(20, 5, 150, Linear, Cut), 15, 'too wide: the largest that fits');
  Check(not Cut, 'shrunk: not cut');
  CheckInt(FitTextHeight(20, 5, 155, Linear, Cut), 15, 'between two heights: the smaller');
  CheckInt(FitTextHeight(20, 5, 150, Wide, Cut), 11, 'guess too big: steps down');
  CheckInt(FitTextHeight(20, 5, 150, Narrow, Cut), 19, 'guess too small: steps up');
  CheckInt(FitTextHeight(20, 18, 150, Linear, Cut), 18, 'not below the smallest');
  Check(Cut, 'too wide at the smallest: cut');
  CheckInt(FitTextHeight(20, 30, 150, Linear, Cut), 20, 'smallest above its own: no shrinking');
  Check(Cut, 'no shrinking and too wide: cut');
  CheckInt(FitTextHeight(20, 5, 0, Linear, Cut), 5, 'no room: the smallest');
  Check(Cut, 'no room: cut');
  CheckInt(FitTextHeight(20, 5, 100, function(H: Integer): Integer begin Result := 0; end, Cut),
           20, 'no text: own height');
  Check(not Cut, 'no text: not cut');
end;

// The real thing on a label printer's dots: a longer price gets smaller.
procedure Shrinking;
const
  Dpi = 203;
var
  Bmp: TBitmap;
  D: TLabelDesign;
  E: TLabelElement;
  S: TLabelScale;
  Own, Least, H: Integer;
  Cut: Boolean;
  W, Hgt: Double;
begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  try
    S := LabelScale(Dpi, 1, Point(0, 0));
    E := D.AddField(LabelFieldPrice, 0, 0, 10, 5);
    E.FontSize := 8;
    E.Bold := True;
    Own := FontHeightPixels(S, 8);
    Least := FontHeightPixels(S, LabelShrinkMinFontSize);

    // The box fits "$1,250" with room to spare.
    MeasureLabelText(E.FontName, E.FontSize, True, '$1,250', W, Hgt);
    E.WidthMM := W + 1;
    E.HeightMM := Hgt + 0.4;
    H := FitElementFont(Bmp.Canvas, E, '$1,250', S, Cut);
    CheckInt(H, Own, 'the sample fits: own size');
    Check(not Cut, 'the sample fits: not cut');
    CheckInt(-Bmp.Canvas.Font.Height, H, 'the canvas is left at that size');

    H := FitElementFont(Bmp.Canvas, E, '$12,500', S, Cut);
    Check((H < Own) and (H >= Least), Format('a bigger price is smaller: %d of %d', [H, Own]));
    Check(not Cut, 'a bigger price: not cut');
    Check(Bmp.Canvas.TextWidth('$12,500') <= ElementRect(S, E).Width, 'a bigger price fits its box');

    H := FitElementFont(Bmp.Canvas, E, 'Yellow Gold Diamond Tennis Bracelet', S, Cut);
    CheckInt(H, Least, 'far too long: the smallest size');
    Check(Cut, 'far too long: cut');

    E.FontSize := 3;
    H := FitElementFont(Bmp.Canvas, E, 'Yellow Gold Diamond Tennis Bracelet', S, Cut);
    CheckInt(H, FontHeightPixels(S, 3), 'already under the smallest: not shrunk');
    Check(Cut, 'already under the smallest: cut');
  finally
    D.Free;
    Bmp.Free;
  end;
end;

// One check per rule, not per font: the count of checks stays the same on
// every PC.
procedure FontNames;
var
  Names: TArray<string>;
  i: Integer;
  HasArial: Boolean;
  Sideways, Raster, Unsorted, TallLine: string;
begin
  // Line height and the room above the letters, measured at 100-pixel letters.
  Check(not FontLineTooTall(112, 12), 'Arial''s line (1.12 x its letters) is fine');
  Check(not FontLineTooTall(133, 33), 'Segoe UI''s line (1.33 x) is fine');
  Check(not FontLineTooTall(186, 86), 'Nirmala Text''s line (1.86 x) is fine');
  Check(not FontLineTooTall(200, 100), 'exactly twice its letters is still fine');
  Check(FontLineTooTall(201, 101), 'just over twice its letters is too tall');
  Check(FontLineTooTall(227, 127), 'Javanese Text''s line (2.27 x) is too tall');
  Check(FontLineTooTall(341, 241), 'Sans Serif Collection''s line (3.41 x) is too tall');
  Check(FontLineTooTall(558, 458), 'Cambria Math''s line (5.58 x) is too tall');
  Check(FontLineTooTall(100, 100), 'no room for letters: too tall');
  Check(FontLineTooTall(0, 0), 'no metrics: too tall');

  Names := LabelFontNames;
  Check(Length(Names) > 0, 'this PC has fonts');
  HasArial := False;
  for i := 0 to High(Names) do
    begin
      if SameText(Names[i], 'Arial') then
        HasArial := True;
      if Copy(Names[i], 1, 1) = '@' then
        Sideways := Names[i];
      // Raster fonts that every Windows has.
      if SameText(Names[i], 'Fixedsys') or SameText(Names[i], 'Terminal') then
        Raster := Names[i];
      if (i > 0) and (AnsiCompareText(Names[i - 1], Names[i]) >= 0) then
        Unsorted := Names[i];
      // Fonts with a line too tall for a tag (not on every PC: absent passes).
      if SameText(Names[i], 'Cambria Math') or SameText(Names[i], 'Sans Serif Collection') or
         SameText(Names[i], 'Javanese Text') then
        TallLine := Names[i];
    end;
  Check(HasArial, 'Arial, the default font, is there');
  CheckText(Sideways, '', 'no sideways fonts');
  CheckText(Raster, '', 'no raster fonts');
  CheckText(TallLine, '', 'no fonts with a line too tall for a tag');
  CheckText(Unsorted, '', 'sorted, each once');
end;

procedure EditorText;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E, F: TLabelElement;
  Raised: Boolean;
  Before: Integer;
begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Check(Ed.AddText('Thank you', 10, 5, 10, 3.2) = nil, 'no design: no text added');
    CheckInt(Counter.Count, 0, 'no design: no event');

    Ed.Open(TLabelDesign.Create, 1);               // 55.88 x 12.7
    Counter.Count := 0;
    Raised := False;
    try
      Ed.AddText('   ', 10, 5, 0, 3.2);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, 'blank text: refused');
    CheckInt(Ed.Design.Elements.Count, 0, 'blank text: nothing added');
    CheckInt(Counter.Count, 0, 'blank text: no event');

    E := Ed.AddText('  Thank you  ', 20, 6, 14, 3.2);
    Check(E.Kind = lekText, 'added: fixed text');
    CheckText(E.Text, 'Thank you', 'added: trimmed');
    CheckNum(E.WidthMM, 15, 'added: text width + room');
    CheckNum(E.HeightMM, 3.6, 'added: text height + room');
    CheckNum(E.LeftMM, 12.5, 'added: centred across');
    CheckNum(E.TopMM, 4.2, 'added: centred down');
    CheckInt(Ed.SelectedIndex, 0, 'added: selected');
    Check(Ed.Modified, 'added: to save');
    CheckInt(Counter.Count, 1, 'added: one event');

    // A shorter text: the box stays (double-click fits it).
    Ed.SetSelectedText('Thanks', 8, 3.2);
    CheckText(E.Text, 'Thanks', 'text changed');
    CheckNum(E.WidthMM, 15, 'shorter text: the box stays');
    CheckInt(Counter.Count, 2, 'text changed: one event');
    Ed.SetSelectedText(' Thanks ', 8, 3.2);
    CheckInt(Counter.Count, 2, 'same text: no event');

    // A longer text: the box grows, the text staying where it is.
    Ed.SetSelectedText('Thank you for shopping', 30, 3.2);
    CheckNum(E.LeftMM, 12.5, 'left-aligned grows to the right');
    CheckNum(E.WidthMM, 31, 'grown to the text');
    CheckNum(E.HeightMM, 3.6, 'height kept');
    CheckInt(Counter.Count, 3, 'text and box: one event');
    E.Align := ltaCenter;
    Ed.SetSelectedText('Thank you for shopping with us', 40, 3.2);
    CheckNum(E.LeftMM, 7.5, 'centred grows both ways');
    CheckNum(E.WidthMM, 41, 'centred: grown');
    E.Align := ltaRight;
    Ed.SetSelectedText('Thank you for shopping with us today', 50, 3.2);
    CheckNum(E.LeftMM, 0, 'right-aligned grows to the left, kept on the label');
    CheckNum(E.WidthMM, 51, 'right-aligned: grown');
    Ed.SetSelectedText('Big', 5, 6);
    CheckNum(E.HeightMM, 6.4, 'a taller text: the box grows down and up');
    CheckNum(E.TopMM, 2.8, 'a taller text: its middle stays');
    CheckNum(E.WidthMM, 51, 'a taller text: the width stays');

    Before := Counter.Count;
    Raised := False;
    try
      Ed.SetSelectedText('', 0, 3.2);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, 'emptied: refused');
    CheckText(E.Text, 'Big', 'emptied: the text stays');
    CheckInt(Counter.Count, Before, 'emptied: no event');

    // A field has no text of its own.
    F := Ed.AddField(LabelFieldPrice, 40, 6, 10, 3.2);
    Before := Counter.Count;
    Ed.SetSelectedText('$5', 4, 3.2);
    Check((F.Text = '') and (Counter.Count = Before), 'a field: no text to change');
    Ed.Select(-1);
    Ed.SetSelectedText('X', 4, 3.2);
    CheckInt(Counter.Count, Before + 1, 'nothing selected: only the deselect event');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

procedure EditorFont;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E: TLabelElement;
  Before: Integer;

  procedure Refused(const AName: string; const ASize: Double; const AWhat: string);
  var
    Raised: Boolean;
  begin
    Before := Counter.Count;
    Raised := False;
    try
      Ed.SetSelectedFont(AName, ASize, False, 5, 3.2);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, AWhat + ': refused');
    CheckInt(Counter.Count, Before, AWhat + ': no event');
    Check(SameValue(E.FontSize, 7.5) and E.Bold, AWhat + ': font unchanged');
  end;

begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Ed.Open(TLabelDesign.Create, 1);
    E := Ed.Design.AddField(LabelFieldPrice, 10, 4, 20, 4);
    Counter.Count := 0;
    Ed.SetSelectedFont('Arial Narrow', 9, True, 5, 3.2);
    Ed.SetSelectedAlign(ltaRight);
    CheckInt(Counter.Count, 0, 'nothing selected: nothing set');
    Check(E.FontName = DefaultLabelFontName, 'nothing selected: font unchanged');

    Ed.Select(0);
    Counter.Count := 0;
    Ed.SetSelectedFont(' Arial Narrow ', 7.3, True, 5, 3.2);
    CheckText(E.FontName, 'Arial Narrow', 'font name, trimmed');
    CheckNum(E.FontSize, 7.5, 'size to the half point');
    Check(E.Bold, 'bold');
    Check(Ed.Modified, 'font: to save');
    CheckInt(Counter.Count, 1, 'font: one event');
    CheckNum(E.WidthMM, 20, 'smaller text than the box: the box stays');
    CheckNum(E.HeightMM, 4, 'smaller text than the box: the height stays');
    Ed.SetSelectedFont('Arial Narrow', 7.5, True, 5, 3.2);
    CheckInt(Counter.Count, 1, 'same font: no event');

    Refused('', 8, 'no font name');
    Refused('Arial', 1.7, 'under 2 points');
    Refused('Arial', 250, 'over 200 points');
    Refused('Arial', 200.25, 'rounds to 200.5');
    Refused('Arial', 1E30, 'far too big to round');
    Refused('Arial', NaN, 'not a number');
    Ed.SetSelectedFont('Arial', 1.75, True, 5, 3.2);
    CheckNum(E.FontSize, 2, '1.75 rounds to 2: the smallest');
    Ed.SetSelectedFont('Arial', 200.2, True, 5, 3.2);
    CheckNum(E.FontSize, 200, '200.2 rounds to 200: the biggest');

    // A bigger font: the box grows to the text, the text staying put.
    Ed.SetSelectedFont('Arial Narrow', 12, True, 25, 5);
    CheckNum(E.LeftMM, 10, 'left-aligned: grows to the right');
    CheckNum(E.WidthMM, 26, 'grown across');
    CheckNum(E.HeightMM, 5.4, 'grown down and up');
    CheckNum(E.TopMM, 3.3, 'its middle stays');

    // Alignment: the text moves in its box; the box stays.
    Before := Counter.Count;
    Ed.SetSelectedAlign(ltaRight);
    Check(E.Align = ltaRight, 'aligned right');
    CheckInt(Counter.Count, Before + 1, 'align: one event');
    CheckNum(E.LeftMM, 10, 'align: the box stays');
    Ed.SetSelectedAlign(ltaRight);
    CheckInt(Counter.Count, Before + 1, 'same alignment: no event');
    Ed.SetSelectedFont('Arial', 7.5, True, 30, 5);
    CheckNum(E.Bounds.RightMM, 36, 'right-aligned grows to the left: its right edge stays');
    CheckNum(E.WidthMM, 31, 'right-aligned: grown');

    // All of it is saved.
    Ed.Design.LoadFromJSON(Ed.Design.ToJSON);
    E := Ed.Design.Elements[0];
    Check((E.FontName = 'Arial') and SameValue(E.FontSize, 7.5) and E.Bold and (E.Align = ltaRight),
          'font and alignment survive saving');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

{ ---- 2e: barcodes ---- }

// Modules as bar and space widths ('2112...'), as reportlab writes them.
function ModuleWidths(const AModules: TBarcodeModules): string;
var
  i, Run: Integer;
begin
  Result := '';
  i := 0;
  while i < Length(AModules) do
    begin
      Run := 0;
      while (i + Run < Length(AModules)) and (AModules[i + Run] = AModules[i]) do
        Inc(Run);
      Result := Result + IntToStr(Run);
      Inc(i, Run);
    end;
end;

function SymbolsText(const ASymbols: TArray<Integer>): string;
var
  S: Integer;
begin
  Result := '';
  for S in ASymbols do
    Result := Result + IntToStr(S) + ' ';
  Result := Trim(Result);
end;

procedure BarcodeEncoding;
var
  Sym, k, Bars, Spaces: Integer;
  P, Problem: string;
  Seen: TList<string>;
  Symbols: TArray<Integer>;
  Modules: TBarcodeModules;

  procedure CheckSymbols(const AValue, AExpected: string);
  begin
    Check(Code128Symbols(AValue, Symbols), AValue + ': can be a barcode');
    CheckText(SymbolsText(Symbols), AExpected, AValue + ': symbols');
  end;

  procedure CheckWidths(const AValue, AExpected: string);
  begin
    Check(Code128Modules(AValue, Modules), AValue + ': has modules');
    CheckText(ModuleWidths(Modules), AExpected, AValue + ': bars and spaces as reportlab draws them');
  end;

begin
  // The table: 107 different symbols, each 11 modules (the stop 13), bars
  // of an even total width and spaces of an odd one (the standard's own
  // check on every symbol). Compared one by one with reportlab's table when
  // written.
  Problem := '';
  Seen := TList<string>.Create;
  try
    for Sym := 0 to 106 do
      begin
        P := Code128Pattern(Sym);
        if Seen.Contains(P) then
          Problem := Problem + Format(' %d repeats', [Sym]);
        Seen.Add(P);
        Bars := 0;
        Spaces := 0;
        for k := 1 to Length(P) do
          if Odd(k) then
            Inc(Bars, Ord(P[k]) - Ord('0'))
          else
            Inc(Spaces, Ord(P[k]) - Ord('0'));
        if Sym < 106 then
          begin
            if (Length(P) <> 6) or (Bars + Spaces <> 11) or Odd(Bars) or not Odd(Spaces) then
              Problem := Problem + Format(' %d is %s', [Sym, P]);
          end
        else if (Length(P) <> 7) or (Bars + Spaces <> 13) then
          Problem := Problem + ' the stop is ' + P;
      end;
  finally
    Seen.Free;
  end;
  CheckText(Problem, '', 'the symbol table');
  CheckText(Code128Pattern(-1) + Code128Pattern(107), '', 'no symbol outside the table');

  // Symbols worked out by hand from the standard's annex E; reportlab
  // gives the same for all but 'A12345B' (it keeps a run of 5 digits in
  // the middle in set B: as wide, also valid).
  CheckSymbols('062086', '105 6 20 86 100 106');              // the item number: all set C
  CheckSymbols('PJJ123C', '104 48 42 42 17 18 19 35 55 106'); // 3 digits: set B
  CheckSymbols('12345', '105 12 34 100 21 54 106');           // odd digits: the last in set B
  CheckSymbols('AB1234', '104 33 34 99 12 34 102 106');       // 4 digits at the end: set C
  CheckSymbols('A12345B', '104 33 17 99 23 45 100 34 78 106');// odd run: set C after its first digit
  CheckSymbols('12', '105 12 14 106');                        // exactly two digits: set C
  CheckSymbols('1', '104 17 18 106');
  CheckSymbols('123', '104 17 18 19 8 106');

  // Whole barcodes as reportlab draws them.
  CheckWidths('062086', '2112321222132212314112121141312331112');
  CheckWidths('PJJ123C', '2112143131211121331121331232212232112211321313213113212331112');
  CheckWidths('12345', '2112321122321311231141312132123111232331112');
  CheckWidths('1', '2112141232212232112331112');
  CheckInt(Length(Modules), 11 * 3 + 13, '"1": three symbols and the stop');
  Check(Modules[0] and Modules[High(Modules)], 'starts and ends with a bar');

  Check(Code128Modules('062086', Modules), 'the sample item number');
  CheckInt(Length(Modules), 68, 'six digits: 68 modules');

  // What Code 128 set B can't hold.
  Check(not Code128Symbols('', Symbols) and (Symbols = nil), 'empty: no barcode');
  Check(not Code128Modules('', Modules) and (Modules = nil), 'empty: no modules');
  Check(not Code128Symbols('12'#9'34', Symbols), 'a tab: no barcode');
  Check(not Code128Symbols('Niño', Symbols), 'not ASCII: no barcode');
  Check(not Code128Symbols('A'#127, Symbols), 'DEL: no barcode');
  Check(Code128Symbols(' ~', Symbols), 'space and ~, the ends of set B');
end;

procedure BarcodeLayout;
const
  Dpis: array[0..2] of Integer = (203, 300, 600);
var
  Dpi, Dots: Integer;
  Wrong: string;
begin
  // 68 modules (the sample item number) + 2 x 10 quiet = 88.
  CheckNum(BarcodeWidthMM(68, 2, 203), 88 * 2 * MMPerInch / 203, 'two dots at 203 dpi');
  CheckNum(BarcodeWidthMM(68, 1, 0), 0, 'no printer, no width');
  CheckInt(BarcodeModuleDots(22.1, 203, 68), 2, '22.1 mm at 203 dpi: two dots');
  CheckInt(BarcodeModuleDots(22.0, 203, 68), 1, '22.0 mm: a hair short of two dots, so one');
  CheckInt(BarcodeModuleDots(12.4, 203, 68), 1, 'the sample tag''s wing, 203 dpi: one dot');
  CheckInt(BarcodeModuleDots(12.4, 300, 68), 1, 'the wing at 300 dpi: one dot');
  CheckInt(BarcodeModuleDots(12.4, 600, 68), 3, 'the wing at 600 dpi: three dots');
  CheckInt(BarcodeModuleDots(10.9, 203, 68), 0, '10.9 mm at 203 dpi: doesn''t fit');
  CheckInt(BarcodeModuleDots(11.1, 203, 68), 1, '11.1 mm at 203 dpi: fits');
  CheckInt(BarcodeModuleDots(0, 203, 68), 0, 'no box');
  CheckInt(BarcodeModuleDots(20, 0, 68), 0, 'no printer');
  CheckInt(BarcodeModuleDots(20, 203, 0), 0, 'no modules');

  // A box made exactly to measure gives back its dots, at every printer.
  Wrong := '';
  for Dpi in Dpis do
    for Dots := 1 to 12 do
      if BarcodeModuleDots(BarcodeWidthMM(68, Dots, Dpi), Dpi, 68) <> Dots then
        Wrong := Wrong + Format(' %d dots at %d dpi', [Dots, Dpi]);
  CheckText(Wrong, '', 'exact boxes give back their dots');
end;

// A barcode drawn at a printer's dots: every bar a whole number of dots,
// exactly as the symbols say, inside its box with the quiet zones blank.
procedure BarcodeDrawing;
const
  Reference = '2112321222132212314112121141312331112';   // '062086', reportlab
var
  Bmp: TBitmap;
  D: TLabelDesign;
  Values: TLabelValues;

  function RunsAt(const AScale: TLabelScale; AElement: TLabelElement;
    out AFirstBlack, ALastBlack: Integer): string;
  var
    R: TRect;
    X, Y, Run: Integer;
    Black: Boolean;
  begin
    R := ElementRect(AScale, AElement);
    Y := (R.Top + R.Bottom) div 2;
    AFirstBlack := -1;
    ALastBlack := -1;
    for X := R.Left to R.Right - 1 do
      if Bmp.Canvas.Pixels[X, Y] = clBlack then
        begin
          if AFirstBlack < 0 then
            AFirstBlack := X;
          ALastBlack := X;
        end;
    Result := '';
    X := AFirstBlack;
    while (X >= 0) and (X <= ALastBlack) do
      begin
        Black := Bmp.Canvas.Pixels[X, Y] = clBlack;
        Run := 0;
        while (X + Run <= ALastBlack) and ((Bmp.Canvas.Pixels[X + Run, Y] = clBlack) = Black) do
          Inc(Run);
        Result := Result + IntToStr(Run) + ' ';
        Inc(X, Run);
      end;
    Result := Trim(Result);
  end;

  function Scaled(const AWidths: string; ADots: Integer): string;
  var
    C: Char;
  begin
    Result := '';
    for C in AWidths do
      Result := Result + IntToStr((Ord(C) - Ord('0')) * ADots) + ' ';
    Result := Trim(Result);
  end;

  procedure AtPrinter(ADpi, AExpectedDots: Integer);
  var
    S: TLabelScale;
    E: TLabelElement;
    R: TRect;
    First, Last: Integer;
    Name: string;
  begin
    Name := Format('%d dpi: ', [ADpi]);
    S := LabelScale(ADpi, 1, Point(10, 10));
    E := D.Elements[0];
    R := ElementRect(S, E);
    Bmp.SetSize(LabelRect(S, D).Right + 10, LabelRect(S, D).Bottom + 10);
    Bmp.Canvas.Brush.Color := clFuchsia;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    DrawLabel(Bmp.Canvas, D, Values, S, []);

    CheckInt(BarcodeModuleDots(E.WidthMM, ADpi, 68), AExpectedDots, Name + 'dots per module');
    CheckText(RunsAt(S, E, First, Last), Scaled(Reference, AExpectedDots),
              Name + 'every bar and space exactly as many dots as the symbols say');
    Check(First - R.Left >= 10 * AExpectedDots, Name + 'quiet zone on the left, inside the box');
    Check(R.Right - 1 - Last >= 10 * AExpectedDots, Name + 'quiet zone on the right, inside the box');
    Check(Abs((First - R.Left) - (R.Right - 1 - Last)) <= 1, Name + 'centred in its box');
    CheckInt(Bmp.Canvas.Pixels[First, R.Top], clBlack, Name + 'a bar starts at the box''s top');
    CheckInt(Bmp.Canvas.Pixels[First, R.Bottom - 1], clBlack, Name + 'and reaches its bottom');
    CheckInt(Bmp.Canvas.Pixels[First, R.Top - 1], clWhite, Name + 'nothing above the box');
    CheckInt(Bmp.Canvas.Pixels[First, R.Bottom], clWhite, Name + 'nothing below the box');
  end;

var
  S: TLabelScale;
  First, Last: Integer;
  ModulePx: Double;
begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  Values := CreateSampleLabelValues;         // item number 062086
  try
    Bmp.PixelFormat := pf24bit;
    D.WidthMM := 30;
    D.HeightMM := 10;
    D.AddBarcode(2, 2, 26, 6);
    AtPrinter(203, 2);                         // 26 mm = 207 dots: 2 per module
    AtPrinter(300, 3);                         // 307 dots: 3
    AtPrinter(600, 6);                         // 614 dots: 6

    // On screen at 400 %, shown for a 203 dpi printer: the same bars, two
    // printer dots each, at the screen's scale.
    S := LabelScale(96, 4, Point(10, 10), 203);
    Bmp.SetSize(LabelRect(S, D).Right + 10, LabelRect(S, D).Bottom + 10);
    DrawLabel(Bmp.Canvas, D, Values, S, [ldoHints]);
    RunsAt(S, D.Elements[0], First, Last);
    ModulePx := 2 * 96 * 4 / 203;
    Check(Abs((Last + 1 - First) - 68 * ModulePx) <= 1, 'screen: as wide as the printer''s bars');
  finally
    Values.Free;
    D.Free;
    Bmp.Free;
  end;
end;

// A barcode that can't be drawn leaves the tag blank there; the designer
// says why.
procedure BarcodeHints;
var
  Bmp: TBitmap;
  D: TLabelDesign;
  Values: TLabelValues;
  S: TLabelScale;
  LabelR: TRect;

  function Count(AColor: TColor; ANotWhite: Boolean): Integer;
  var
    X, Y: Integer;
    C: TColor;
  begin
    Result := 0;
    for Y := LabelR.Top to LabelR.Bottom - 1 do
      for X := LabelR.Left to LabelR.Right - 1 do
        begin
          C := Bmp.Canvas.Pixels[X, Y];
          if (ANotWhite and (C <> clWhite)) or (not ANotWhite and (C = AColor)) then
            Inc(Result);
        end;
  end;

begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  Values := TLabelValues.Create;
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.SetSize(300, 120);
    D.WidthMM := 30;
    D.HeightMM := 10;
    D.AddBarcode(2, 2, 26, 6);
    S := LabelScale(203, 1, Point(10, 10));
    LabelR := LabelRect(S, D);

    // No item number.
    DrawLabel(Bmp.Canvas, D, Values, S, []);
    CheckInt(Count(clWhite, True), 0, 'no value: nothing printed');
    DrawLabel(Bmp.Canvas, D, Values, S, [ldoHints]);
    Check(Count(clWhite, True) > 0, 'no value: the designer shows "Item barcode"');
    CheckInt(Count(clBlack, False), 0, 'no value: no bars');

    // A value Code 128 can't hold.
    Values.SetValue(LabelFieldItemNumber, 'Niño');
    DrawLabel(Bmp.Canvas, D, Values, S, []);
    CheckInt(Count(clWhite, True), 0, 'can''t be a barcode: nothing printed');
    DrawLabel(Bmp.Canvas, D, Values, S, [ldoHints]);
    Check(Count(clWhite, True) > 0, 'can''t be a barcode: the designer says so');
    CheckInt(Count(clBlack, False), 0, 'can''t be a barcode: no bars');

    // A box too narrow for even one dot per module.
    Values.SetValue(LabelFieldItemNumber, '062086');
    D.Elements[0].WidthMM := 10.9;
    DrawLabel(Bmp.Canvas, D, Values, S, []);
    CheckInt(Count(clWhite, True), 0, 'too narrow: nothing printed, not squeezed bars');
    DrawLabel(Bmp.Canvas, D, Values, S, [ldoHints]);
    Check(Count(clWhite, True) > 0, 'too narrow: the designer says so');
    CheckInt(Count(clBlack, False), 0, 'too narrow: no bars');
  finally
    Values.Free;
    D.Free;
    Bmp.Free;
  end;
end;

procedure BarcodeDesign;
var
  A, B: TLabelDesign;
  E: TLabelElement;
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  Values: TLabelValues;
  Json: string;
begin
  // Saved and read back.
  A := TLabelDesign.Create;
  B := TLabelDesign.Create;
  try
    A.AddBarcode(3, 4.5, 22.1, 5);
    Json := A.ToJSON;
    Check(Pos('"kind":"barcode"', Json) > 0, 'saved as a barcode');
    B.LoadFromJSON(Json);
    CheckInt(B.Elements.Count, 1, 'read back: one element');
    Check(B.Elements[0].Kind = lekBarcode, 'read back: a barcode');
    CheckNum(B.Elements[0].WidthMM, 22.1, 'read back: its width');
    CheckText(B.ToJSON, Json, 'save, load, save: the same');

    // What it shows and how the designer calls it.
    Values := CreateSampleLabelValues;
    try
      Values.SetValue(LabelFieldItemNumber, '123456');
      CheckText(ElementText(B.Elements[0], Values), '123456', 'shows the item number');
      CheckText(ElementText(B.Elements[0], nil), '', 'no item: nothing');
    finally
      Values.Free;
    end;
    CheckText(ElementSampleText(B.Elements[0]), '062086', 'sample: the sample item number');
    CheckText(ElementCaption(B.Elements[0]), 'Item barcode', 'called "Item barcode"');
    B.AddText('Hi', 0, 0, 5, 3);
    CheckText(ElementCaption(B.Elements[1]), 'Fixed text', 'fixed text''s name');
    B.AddField(LabelFieldPrice, 0, 0, 5, 3);
    CheckText(ElementCaption(B.Elements[2]), 'Price', 'a field''s caption');
  finally
    B.Free;
    A.Free;
  end;

  // Added by the editor.
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Check(Ed.AddBarcode(10, 5, 20, 5) = nil, 'no design: no barcode added');
    Ed.Open(TLabelDesign.Create, 1);               // 55.88 x 12.7
    Counter.Count := 0;
    E := Ed.AddBarcode(20, 6, BarcodeWidthMM(68, 2, 203), 5);
    Check((E <> nil) and (E.Kind = lekBarcode), 'a barcode added');
    CheckInt(Ed.SelectedIndex, 0, 'and selected');
    CheckInt(Counter.Count, 1, 'one event');
    Check(Ed.Modified, 'the design changed');
    CheckNum(E.WidthMM, 22.1, 'width rounded up to a tenth');
    CheckInt(BarcodeModuleDots(E.WidthMM, 203, 68), 2, 'so the bars asked for still fit');
    CheckNum(E.HeightMM, 5, 'height');
    CheckNum(E.LeftMM, 8.95, 'centred across');
    CheckNum(E.TopMM, 3.5, 'centred up and down');

    E := Ed.AddBarcode(20, 6, 80, 30);
    CheckNum(E.WidthMM, 55.88, 'no wider than the label');
    CheckNum(E.HeightMM, 12.7, 'no taller than the label');
    CheckNum(E.LeftMM, 0, 'kept on the label');
    CheckNum(E.TopMM, 0, 'kept on the label, up and down');

    // A barcode has no text, font or alignment.
    Counter.Count := 0;
    Ed.SetSelectedFont('Tahoma', 12, True, 30, 6);
    Ed.SetSelectedAlign(ltaRight);
    Ed.FitSelectedToText(5, 3);
    Ed.SetSelectedText('Hello', 10, 3);
    CheckInt(Counter.Count, 0, 'font, align, fit and text: nothing happens to a barcode');
    CheckText(E.FontName, DefaultLabelFontName, 'its font is untouched');
    Check(E.Align = ltaLeft, 'its alignment is untouched');
    CheckNum(E.WidthMM, 55.88, 'its box is untouched');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

{ ---- 2f: turned elements ---- }

procedure RotationSaved;
var
  A, B: TLabelDesign;
  Json: string;
  R: TLabelRotation;

  procedure Refused(const AJson, AName: string);
  var
    Raised: Boolean;
  begin
    Raised := False;
    try
      B.LoadFromJSON(AJson);
    except
      on ELabelDesignError do
        Raised := True;
    end;
    Check(Raised, AName + ': refused');
  end;

begin
  A := TLabelDesign.Create;
  B := TLabelDesign.Create;
  try
    for R := Low(TLabelRotation) to High(TLabelRotation) do
      A.AddText('Hi', 1, 1, 5, 5).Rotation := R;
    A.AddBarcode(10, 1, 5, 11).Rotation := lr90;
    Json := A.ToJSON;
    Check(Pos('"rotation":270', Json) > 0, 'saved in degrees');
    B.LoadFromJSON(Json);
    for R := Low(TLabelRotation) to High(TLabelRotation) do
      Check(B.Elements[Ord(R)].Rotation = R, Format('turned %d: read back', [RotationDegrees(R)]));
    Check(B.Elements[4].Rotation = lr90, 'a turned barcode: read back');
    CheckText(B.ToJSON, Json, 'save, load, save: the same');

    B.LoadFromJSON('{"format":1,"widthMM":50,"heightMM":20,"elements":' +
                   '[{"kind":"text","text":"a","widthMM":5,"heightMM":5}]}');
    Check(B.Elements[0].Rotation = lr0, 'no rotation saved (older designs): upright');
    Refused('{"format":1,"widthMM":50,"heightMM":20,"elements":' +
            '[{"kind":"text","text":"a","widthMM":5,"heightMM":5,"rotation":45}]}', '45 degrees');
    Refused('{"format":1,"widthMM":50,"heightMM":20,"elements":' +
            '[{"kind":"text","text":"a","widthMM":5,"heightMM":5,"rotation":360}]}', '360 degrees');

    Check(not IsSideways(lr0) and IsSideways(lr90) and not IsSideways(lr180) and IsSideways(lr270),
          'sideways: 90 and 270');
    B.Elements[0].Bounds := LabelBounds(0, 0, 4, 9);
    B.Elements[0].Rotation := lr0;
    Check(SameValue(B.Elements[0].AlongMM, 4) and SameValue(B.Elements[0].AcrossMM, 9), 'upright: along the width');
    B.Elements[0].Rotation := lr270;
    Check(SameValue(B.Elements[0].AlongMM, 9) and SameValue(B.Elements[0].AcrossMM, 4), 'sideways: along the height');
  finally
    B.Free;
    A.Free;
  end;
end;

function ApplyXForm(const AX: TXForm; const AP: TPoint): TPoint;
begin
  Result := Point(Round(AX.eM11 * AP.X + AX.eM21 * AP.Y + AX.eDx),
                  Round(AX.eM12 * AP.X + AX.eM22 * AP.Y + AX.eDy));
end;

// Where the content's corners land on the box, turn by turn.
procedure RotationTransform;
var
  Box, C: TRect;
  X: TXForm;

  procedure Lands(const AContent, AExpected: TPoint; const AName: string);
  var
    P: TPoint;
  begin
    P := ApplyXForm(X, AContent);
    Check((P.X = AExpected.X) and (P.Y = AExpected.Y),
          Format('%s: (%d, %d) lands at (%d, %d), expected (%d, %d)',
                 [AName, AContent.X, AContent.Y, P.X, P.Y, AExpected.X, AExpected.Y]));
  end;

begin
  Box := Rect(100, 50, 130, 250);           // 30 wide, 200 tall

  C := ElementContentRect(Box, lr0);
  Check(C = Box, 'upright: the box itself');
  X := ElementTransform(Box, lr0);
  Lands(Point(117, 60), Point(117, 60), 'upright');

  C := ElementContentRect(Box, lr90);
  Check(C = Rect(0, 0, 200, 30), 'turned 90: as long as the box is tall');
  X := ElementTransform(Box, lr90);
  Lands(Point(0, 0), Point(130, 50), '90: the text''s start, at the top right');
  Lands(Point(200, 0), Point(130, 250), '90: its end, at the bottom right');
  Lands(Point(0, 30), Point(100, 50), '90: the foot of its start, at the top left');
  Lands(Point(200, 30), Point(100, 250), '90: the far corner');

  C := ElementContentRect(Box, lr180);
  Check(C = Rect(0, 0, 30, 200), 'upside down: the box''s size');
  X := ElementTransform(Box, lr180);
  Lands(Point(0, 0), Point(130, 250), '180: the start at the bottom right');
  Lands(Point(30, 200), Point(100, 50), '180: the far corner at the top left');

  C := ElementContentRect(Box, lr270);
  Check(C = Rect(0, 0, 200, 30), 'turned 270: as long as the box is tall');
  X := ElementTransform(Box, lr270);
  Lands(Point(0, 0), Point(100, 250), '270: the start at the bottom left');
  Lands(Point(200, 0), Point(100, 50), '270: its end at the top left');
  Lands(Point(200, 30), Point(130, 50), '270: the far corner');
end;

// Turned barcodes keep their exact dots; turned text stays in its box and
// is sized along it; an upright element drawn after a turned one is as
// before.
procedure RotationDrawing;
const
  Reference = '2112321222132212314112121141312331112';   // '062086', reportlab
var
  Bmp: TBitmap;
  D: TLabelDesign;
  Values: TLabelValues;
  S: TLabelScale;
  LabelR: TRect;

  // Black and white runs along a line, from its first black pixel to its last.
  function Runs(AX, AY, ADX, ADY, ACount: Integer; out AFirst, ALast: Integer): string;
  var
    i, Run: Integer;
    Black: Boolean;

    function IsBlack(AIndex: Integer): Boolean;
    begin
      Result := Bmp.Canvas.Pixels[AX + AIndex * ADX, AY + AIndex * ADY] = clBlack;
    end;

  begin
    AFirst := -1;
    ALast := -1;
    for i := 0 to ACount - 1 do
      if IsBlack(i) then
        begin
          if AFirst < 0 then
            AFirst := i;
          ALast := i;
        end;
    Result := '';
    i := AFirst;
    while (i >= 0) and (i <= ALast) do
      begin
        Black := IsBlack(i);
        Run := 0;
        while (i + Run <= ALast) and (IsBlack(i + Run) = Black) do
          Inc(Run);
        Result := Result + IntToStr(Run) + ' ';
        Inc(i, Run);
      end;
    Result := Trim(Result);
  end;

  function Scaled(const AWidths: string; ADots: Integer): string;
  var
    C: Char;
  begin
    Result := '';
    for C in AWidths do
      Result := Result + IntToStr((Ord(C) - Ord('0')) * ADots) + ' ';
    Result := Trim(Result);
  end;

  function Reversed(const AText: string): string;
  var
    i: Integer;
  begin
    Result := '';
    for i := Length(AText) downto 1 do
      Result := Result + AText[i];
  end;

  procedure Redraw;
  begin
    Bmp.Canvas.Brush.Color := clFuchsia;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    DrawLabel(Bmp.Canvas, D, Values, S, []);
  end;

  function InkOutside(const ABox: TRect): Integer;
  var
    X, Y: Integer;
  begin
    Result := 0;
    for Y := LabelR.Top to LabelR.Bottom - 1 do
      for X := LabelR.Left to LabelR.Right - 1 do
        if not ABox.Contains(Point(X, Y)) and (Bmp.Canvas.Pixels[X, Y] <> clWhite) then
          Inc(Result);
  end;

  function InkInside(const ABox: TRect): Integer;
  var
    X, Y: Integer;
  begin
    Result := 0;
    for Y := ABox.Top to ABox.Bottom - 1 do
      for X := ABox.Left to ABox.Right - 1 do
        if Bmp.Canvas.Pixels[X, Y] <> clWhite then
          Inc(Result);
  end;

var
  E, Upright: TLabelElement;
  R, UR: TRect;
  First, Last, Mid, HUpright, HTurned: Integer;
  Cut: Boolean;
  Rot: TLabelRotation;
begin
  Bmp := TBitmap.Create;
  D := TLabelDesign.Create;
  Values := CreateSampleLabelValues;         // item number 062086
  try
    Bmp.PixelFormat := pf24bit;
    D.WidthMM := 40;
    D.HeightMM := 30;
    S := LabelScale(203, 1, Point(10, 10));
    LabelR := LabelRect(S, D);
    Bmp.SetSize(LabelR.Right + 10, LabelR.Bottom + 10);
    E := D.AddBarcode(2, 2, 6, 26);           // tall and narrow: 26 mm along when sideways
    Upright := D.AddBarcode(10, 22, 28, 6);   // and an upright one after it
    R := ElementRect(S, E);
    UR := ElementRect(S, Upright);
    Mid := (R.Left + R.Right) div 2;

    E.Rotation := lr90;
    Redraw;
    CheckText(Runs(Mid, R.Top, 0, 1, R.Height, First, Last), Scaled(Reference, 2),
              '90: every bar exactly 2 dots, read from the top down');
    Check(First >= 20, '90: quiet zone at the top, inside the box');
    Check(R.Height - 1 - Last >= 20, '90: quiet zone at the bottom, inside the box');
    CheckInt(Bmp.Canvas.Pixels[R.Left, R.Top + First], clBlack, '90: a bar reaches the box''s left side');
    CheckInt(Bmp.Canvas.Pixels[R.Right - 1, R.Top + First], clBlack, '90: and its right side');
    CheckInt(Bmp.Canvas.Pixels[R.Left - 1, R.Top + First], clWhite, '90: nothing left of the box');
    CheckInt(Bmp.Canvas.Pixels[R.Right, R.Top + First], clWhite, '90: nothing right of the box');
    CheckText(Runs(UR.Left, (UR.Top + UR.Bottom) div 2, 1, 0, UR.Width, First, Last),
              Scaled(Reference, 2), 'an upright barcode drawn after a turned one: as before');

    E.Rotation := lr270;
    Redraw;
    CheckText(Runs(Mid, R.Top, 0, 1, R.Height, First, Last), Scaled(Reversed(Reference), 2),
              '270: the same bars, read from the bottom up');

    E.Rotation := lr180;
    E.Bounds := LabelBounds(2, 2, 26, 6);
    R := ElementRect(S, E);
    Redraw;
    CheckText(Runs(R.Left, (R.Top + R.Bottom) div 2, 1, 0, R.Width, First, Last),
              Scaled(Reversed(Reference), 2), '180: the same bars, right to left');

    // A text turned sideways in a tall, narrow box: inside the box, and
    // only as small as its length along the box needs.
    D.Elements.Clear;
    E := D.AddText('Thank you', 5, 2, 4, 25);
    R := ElementRect(S, E);
    HUpright := FitElementFont(Bmp.Canvas, E, E.Text, S, Cut);
    Check(Cut or (HUpright < FontHeightPixels(S, E.FontSize)), 'upright in 4 mm: it has to shrink');
    E.Rotation := lr90;
    HTurned := FitElementFont(Bmp.Canvas, E, E.Text, S, Cut);
    CheckInt(HTurned, FontHeightPixels(S, E.FontSize), 'turned, 25 mm along: its own size');
    Check(not Cut, 'turned: not cut');
    for Rot in [lr90, lr180, lr270] do
      begin
        E.Rotation := Rot;
        Redraw;
        Check(InkInside(R) > 0, Format('text turned %d: drawn', [RotationDegrees(E.Rotation)]));
        CheckInt(InkOutside(R), 0, Format('text turned %d: nothing outside its box',
                                          [RotationDegrees(E.Rotation)]));
      end;
  finally
    Values.Free;
    D.Free;
    Bmp.Free;
  end;
end;

procedure EditorRotation;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E: TLabelElement;

  procedure CheckBox(const ALeft, ATop, AWidth, AHeight: Double; const AName: string);
  begin
    Check(SameValue(E.LeftMM, ALeft, 1E-9) and SameValue(E.TopMM, ATop, 1E-9) and
          SameValue(E.WidthMM, AWidth, 1E-9) and SameValue(E.HeightMM, AHeight, 1E-9),
          Format('%s: got %g, %g, %g x %g; expected %g, %g, %g x %g',
                 [AName, E.LeftMM, E.TopMM, E.WidthMM, E.HeightMM, ALeft, ATop, AWidth, AHeight]));
  end;

begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Ed.Open(TLabelDesign.Create, 1);                 // 55.88 x 12.7
    E := Ed.AddText('Hello', 20, 6, 10, 3.2);        // box 11 x 3.6
    CheckBox(14.5, 4.2, 11, 3.6, 'upright text');

    Counter.Count := 0;
    Ed.SetSelectedRotation(lr90);
    Check(E.Rotation = lr90, 'turned 90');
    CheckInt(Counter.Count, 1, 'turning: one event');
    CheckBox(18.2, 0.5, 3.6, 11, 'a quarter turn turns the box around its middle');
    Ed.SetSelectedRotation(lr90);
    CheckInt(Counter.Count, 1, 'the same turn: nothing happens');
    Ed.SetSelectedRotation(lr270);
    CheckBox(18.2, 0.5, 3.6, 11, '90 to 270: still sideways, the same box');
    CheckInt(Counter.Count, 2, 'but turned: an event');
    Ed.SetSelectedRotation(lr0);
    CheckBox(14.5, 4.2, 11, 3.6, 'and back upright: the box it had');

    // Fit and grow along the text, keeping the side it starts from.
    Ed.SetSelectedRotation(lr90);
    Ed.FitSelectedToText(5, 3.2);                    // along 6, across 3.6
    CheckBox(18.2, 0.5, 3.6, 6, '90, left-aligned: fits, its top (the text''s start) stays');
    Ed.SetSelectedText('Hello there', 10, 3.2);      // grows to 11 along
    CheckBox(18.2, 0.5, 3.6, 11, '90: a longer text grows the box downwards');
    Ed.SetSelectedRotation(lr270);
    Ed.FitSelectedToText(5, 3.2);
    CheckBox(18.2, 5.5, 3.6, 6, '270, left-aligned: its bottom (the text''s start) stays');
    Ed.SetSelectedRotation(lr0);                     // 6 x 3.6 around the middle
    Ed.SetSelectedBounds(LabelBounds(14.5, 4.2, 11, 3.6));
    Ed.SetSelectedRotation(lr180);
    Ed.FitSelectedToText(5, 3.2);
    CheckBox(19.5, 4.2, 6, 3.6, '180, left-aligned: its right side (the text''s start) stays');
    Ed.SetSelectedAlign(ltaRight);
    Ed.SetSelectedBounds(LabelBounds(14.5, 4.2, 11, 3.6));
    Ed.FitSelectedToText(5, 3.2);
    CheckBox(14.5, 4.2, 6, 3.6, '180, right-aligned: its left side (the text''s end) stays');

    // A box longer than the label is high is made shorter when turned.
    E := Ed.AddText('A long line of text', 28, 6, 39, 3.2);   // 40 x 3.6
    CheckBox(8, 4.2, 40, 3.6, 'a long upright text');
    Ed.SetSelectedRotation(lr90);
    CheckBox(26.2, 0, 3.6, 12.7, 'turned: as tall as the label, and on it');

    // Barcodes turn too.
    E := Ed.AddBarcode(40, 6, 22.1, 5);
    Counter.Count := 0;
    Ed.SetSelectedRotation(lr270);
    Check(E.Rotation = lr270, 'a barcode turns');
    CheckInt(Counter.Count, 1, 'a barcode turning: one event');
    CheckNum(E.WidthMM, 5, 'its box turns: as wide as it was tall');
    CheckNum(E.HeightMM, 12.7, 'and no taller than the label');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

{ ---- 2f: no-print zones ---- }

procedure ZoneSaved;
var
  A, B: TLabelDesign;
  Z: TLabelElement;
  Json: string;
  Values: TLabelValues;
begin
  A := TLabelDesign.Create;
  B := TLabelDesign.Create;
  Values := CreateSampleLabelValues;
  try
    A.AddZone(40, 0, 10.5, 12.7);
    Json := A.ToJSON;
    Check(Pos('"kind":"zone"', Json) > 0, 'zone: saved as a zone');
    Check(Pos('"font"', Json) = 0, 'zone: no font saved');
    Check(Pos('"rotation"', Json) = 0, 'zone: no turn saved');
    B.LoadFromJSON(Json);
    CheckInt(B.Elements.Count, 1, 'zone: read back');
    Z := B.Elements[0];
    Check(Z.Kind = lekZone, 'zone: read back as a zone');
    Check(SameValue(Z.LeftMM, 40) and SameValue(Z.TopMM, 0) and
          SameValue(Z.WidthMM, 10.5) and SameValue(Z.HeightMM, 12.7), 'zone: its box read back');
    CheckText(B.ToJSON, Json, 'zone: save, load, save: the same');

    // What it is called and shows.
    Check(not Z.HasFont, 'zone: no font');
    CheckText(ElementCaption(Z), 'No-print zone', 'called "No-print zone"');
    CheckText(ElementText(Z, Values), '', 'zone: no value');
    CheckText(ElementSampleText(Z), '', 'zone: no sample');

    B.LoadFromJSON('{"format":1,"widthMM":50,"heightMM":20,"elements":' +
                   '[{"kind":"zone","widthMM":5,"heightMM":5,"rotation":90}]}');
    Check(B.Elements[0].Rotation = lr0, 'zone: a turn in the file is ignored');

    // Only fields and fixed text have a font, and only they save one.
    A.Elements.Clear;
    Check(A.AddField(LabelFieldPrice, 0, 0, 5, 3).HasFont, 'a field has a font');
    Check(A.AddText('Hi', 0, 0, 5, 3).HasFont, 'fixed text has a font');
    Check(not A.AddBarcode(0, 0, 20, 5).HasFont, 'a barcode has none');
    A.Elements.Delete(0);
    A.Elements.Delete(0);
    Json := A.ToJSON;
    Check(Pos('"font"', Json) = 0, 'a barcode: no font saved');
    Check(Pos('"rotation"', Json) > 0, 'a barcode: its turn saved');

    // A field over a zone is found first, wherever each is in the list.
    A.Elements.Clear;
    A.WidthMM := 50;
    A.HeightMM := 20;
    A.AddField(LabelFieldPrice, 5, 5, 20, 5);
    A.AddZone(15, 0, 10, 20);
    CheckInt(A.ElementAt(18, 7, 0), 0, 'a field over a zone: the field');
    CheckInt(A.ElementAt(18, 15, 0), 1, 'the zone alone: the zone');
    CheckInt(A.ElementAt(40, 15, 0), -1, 'neither: none');
    A.Elements.Move(1, 0);
    CheckInt(A.ElementAt(18, 7, 0), 1, 'the zone first in the list: still the field');
  finally
    Values.Free;
    B.Free;
    A.Free;
  end;
end;

procedure ZoneDrawing;
var
  Bmp, Before: TBitmap;
  D: TLabelDesign;
  Values: TLabelValues;
  S: TLabelScale;
  LabelR, ZoneR: TRect;
  Text, Zone: TLabelElement;

  procedure Redraw(AOptions: TLabelDrawOptions);
  begin
    Bmp.Canvas.Brush.Style := bsSolid;
    Bmp.Canvas.Brush.Color := clFuchsia;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    DrawLabel(Bmp.Canvas, D, Values, S, AOptions);
  end;

  function CountIn(const ABox: TRect; AColor: TColor): Integer;
  var
    X, Y: Integer;
  begin
    Result := 0;
    for Y := ABox.Top to ABox.Bottom - 1 do
      for X := ABox.Left to ABox.Right - 1 do
        if Bmp.Canvas.Pixels[X, Y] = AColor then
          Inc(Result);
  end;

  function InkIn(const ABox: TRect): Integer;
  begin
    Result := ABox.Width * ABox.Height - CountIn(ABox, clWhite);
  end;

  // Pixels of the label outside ABox that are not as they were Before.
  function ChangedOutside(const ABox: TRect): Integer;
  var
    X, Y: Integer;
  begin
    Result := 0;
    for Y := LabelR.Top to LabelR.Bottom - 1 do
      for X := LabelR.Left to LabelR.Right - 1 do
        if not ABox.Contains(Point(X, Y)) and
           (Bmp.Canvas.Pixels[X, Y] <> Before.Canvas.Pixels[X, Y]) then
          Inc(Result);
  end;

var
  X, Frame: Integer;
begin
  Bmp := TBitmap.Create;
  Before := TBitmap.Create;
  D := TLabelDesign.Create;
  Values := CreateSampleLabelValues;         // item number 062086
  try
    Bmp.PixelFormat := pf24bit;
    D.WidthMM := 40;
    D.HeightMM := 10;
    S := LabelScale(203, 1, Point(10, 10));
    LabelR := LabelRect(S, D);
    Bmp.SetSize(LabelR.Right + 10, LabelR.Bottom + 10);
    // A long text across the top, the barcode across the bottom: both pass
    // through 15 to 25 mm.
    Text := D.AddText('WWWWWWWWWWWWWWWWWWWWWWWW', 1, 0.5, 38, 4);
    D.AddBarcode(2, 5, 36, 4.5);
    ZoneR := Rect(S.ToX(15), S.ToY(0), S.ToX(25), S.ToY(10));

    Redraw([]);
    Check(InkIn(ZoneR) > 0, 'zone: without one, the text and bars pass there');
    Before.Assign(Bmp);

    Zone := D.AddZone(15, 0, 10, 10);
    Check(ElementRect(S, Zone) = ZoneR, 'zone: where expected');
    Redraw([]);
    CheckInt(InkIn(ZoneR), 0, 'zone: nothing printed inside it');
    CheckInt(ChangedOutside(ZoneR), 0, 'zone: everything else printed as before');

    D.Elements.Move(2, 0);
    Redraw([]);
    CheckInt(InkIn(ZoneR), 0, 'zone first in the list: still nothing inside it');
    CheckInt(ChangedOutside(ZoneR), 0, 'zone first in the list: the rest as before');

    Text.Rotation := lr180;
    Redraw([]);
    CheckInt(InkIn(ZoneR), 0, 'zone: a turned text is cut off too');
    Text.Rotation := lr0;

    Redraw([ldoEdgeFrame]);
    CheckInt(InkIn(ZoneR), 0, 'zone: a test print''s frame stops at it');
    CheckInt(Bmp.Canvas.Pixels[LabelR.Left, LabelR.Top], clBlack, 'zone: the frame is there elsewhere');

    // The designer shades it; still nothing of the tag inside it.
    Redraw([ldoZones]);
    Check(CountIn(ZoneR, $00EBEBEB) > ZoneR.Width * ZoneR.Height div 2,
          'zone: shaded light grey in the designer');
    Check(CountIn(ZoneR, $00A0A0A0) > 0, 'zone: and hatched');
    CheckInt(CountIn(ZoneR, clBlack), 0, 'zone: shaded, and nothing of the tag inside it');
    CheckInt(ChangedOutside(ZoneR), 0, 'zone: outside it, the designer shows what prints');

    // The designer's frames are not cut: the text's top edge crosses it.
    Redraw([ldoElementFrames]);
    Frame := 0;
    for X := ZoneR.Left + 2 to ZoneR.Right - 3 do
      if Bmp.Canvas.Pixels[X, S.ToY(0.5)] = clSilver then
        Inc(Frame);
    Check(Frame > 0, 'zone: the designer''s frames cross it');

    // The canvas's clipping is left as it was.
    Bmp.Canvas.Brush.Style := bsSolid;
    Bmp.Canvas.Brush.Color := clBlack;
    Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
    CheckInt(CountIn(ZoneR, clBlack), ZoneR.Width * ZoneR.Height, 'zone: clipping restored afterwards');
  finally
    Values.Free;
    D.Free;
    Before.Free;
    Bmp.Free;
  end;
end;

procedure EditorZones;
var
  Ed: TLabelDesignEditor;
  Counter: TChangeCounter;
  E: TLabelElement;
begin
  Ed := TLabelDesignEditor.Create;
  Counter := TChangeCounter.Create;
  try
    Ed.OnChange := Counter.Changed;
    Check(Ed.AddZone(10, 5, 10, 5) = nil, 'no design: no zone added');
    Ed.Open(TLabelDesign.Create, 1);                 // 55.88 x 12.7
    Counter.Count := 0;
    E := Ed.AddZone(50, 6, 10, 12.7);
    Check((E <> nil) and (E.Kind = lekZone), 'a zone added');
    CheckInt(Ed.SelectedIndex, 0, 'zone: selected');
    CheckInt(Counter.Count, 1, 'zone: one event');
    CheckNum(E.LeftMM, 45, 'zone: centred on the point');
    CheckNum(E.TopMM, 0, 'zone: as tall as the label');
    CheckNum(E.WidthMM, 10, 'zone: its width');
    CheckNum(E.HeightMM, 12.7, 'zone: its height');
    E := Ed.AddZone(55, 6, 10, 20);
    CheckNum(E.LeftMM, 45.88, 'zone: kept on the label');
    CheckNum(E.HeightMM, 12.7, 'zone: no taller than the label');

    Counter.Count := 0;
    Ed.SetSelectedFont('Tahoma', 12, True, 30, 6);
    Ed.SetSelectedAlign(ltaRight);
    Ed.FitSelectedToText(5, 3);
    Ed.SetSelectedText('Hello', 10, 3);
    Ed.SetSelectedRotation(lr90);
    CheckInt(Counter.Count, 0, 'font, align, fit, text and turning: nothing happens to a zone');
    Check(E.Rotation = lr0, 'a zone is not turned');
    CheckNum(E.WidthMM, 10, 'zone: its box untouched');

    Ed.MoveSelectedTo(0, 0);
    CheckNum(E.LeftMM, 0, 'zone: moved like a field');
    Ed.ResizeSelected(E.Bounds, [leRight], 5, 0);
    CheckNum(E.WidthMM, 15, 'zone: resized like a field');
    Ed.DeleteSelected;
    CheckInt(Ed.Design.Elements.Count, 1, 'zone: removed like a field');
  finally
    Ed.Free;
    Counter.Free;
  end;
end;

{ ---- step 3: printing ---- }

procedure MissingFonts;
var
  D: TLabelDesign;
  Names, Warnings: TArray<string>;
  Missing: TArray<string>;
  Installed: TFontInstalledFunc;
begin
  D := TLabelDesign.Create;
  try
    D.AddText('Hi', 0, 0, 5, 3).FontName := 'Arial';
    D.AddField(LabelFieldPrice, 0, 0, 5, 3).FontName := 'Tahoma';
    D.AddField(LabelFieldWeight, 0, 0, 5, 3).FontName := 'arial';
    D.AddBarcode(0, 0, 20, 5).FontName := 'Barcode Font';   // not used: not counted
    D.AddZone(0, 0, 5, 5);
    Names := D.FontNames;
    CheckInt(Length(Names), 2, 'font names: each once');
    Check((Names[0] = 'Arial') and (Names[1] = 'Tahoma'), 'font names: in the order they appear');

    Missing := nil;
    Installed :=
      function(const AName: string): Boolean
      var
        M: string;
      begin
        for M in Missing do
          if SameText(M, AName) then
            exit(False);
        Result := True;
      end;
    CheckInt(Length(MissingFontWarnings(D, Installed)), 0, 'every font here: no warning');
    Missing := ['Tahoma'];
    Warnings := MissingFontWarnings(D, Installed);
    CheckInt(Length(Warnings), 1, 'a font missing: one warning');
    Check(Pos('the font "Tahoma",', Warnings[0]) > 0, 'it names the font: ' + Warnings[0]);
    D.AddText('Ho', 0, 0, 5, 3).FontName := 'Brush Script';
    Missing := ['Tahoma', 'Brush Script', 'ARIAL'];
    Warnings := MissingFontWarnings(D, Installed);
    CheckInt(Length(Warnings), 1, 'three fonts missing: still one warning');
    Check(Pos('the fonts "Arial", "Tahoma" and "Brush Script",', Warnings[0]) > 0,
          'it names them all: ' + Warnings[0]);

    // This PC's own fonts.
    Check(LabelFontInstalled('Arial'), 'Arial is installed');
    Check(LabelFontInstalled('arial'), 'without case');
    Check(not LabelFontInstalled('No Such Font PawnPro'), 'a font that isn''t: not installed');
    Check(not LabelFontInstalled(''), 'no name: not installed');
    Check(not LabelFontInstalled(StringOfChar('A', 40)), 'a name too long for Windows: not installed');
  finally
    D.Free;
  end;
end;

{ ---- step 4: the tag queue ---- }

procedure TagQueue;
var
  Cond: string;
  Warnings, Lists: TArray<string>;
  Many: TArray<Integer>;
  i: Integer;
begin
  CheckInt(Length(NoPriceWarnings(0)), 0, 'every item has a price: no warning');
  Warnings := NoPriceWarnings(1);
  CheckInt(Length(Warnings), 1, 'one item without a price: one warning');
  CheckText(Warnings[0], '1 item has no price: its tag will show none.', 'one item: the words');
  CheckText(NoPriceWarnings(3)[0], '3 items have no price: their tags will show none.', 'three: the words');

  Cond := NeedsTagCondition('ii');
  Check(Pos('ii.INV_ITEM_STATUS = ''S''', Cond) > 0, 'needs a tag: For Sale');
  Check(Pos('tag_any.INV_ITEM_NO = ii.INV_ITEM_NO', Cond) > 0, 'needs a tag: its own latest tag');
  Check(Pos('COALESCE(ii.UNIT_PRICE, 0)', Cond) > 0, 'needs a tag: against its price now');
  Check((Pos('%', Cond) = 0) and (Cond[1] = '(') and (Cond[Length(Cond)] = ')'),
        'needs a tag: one bracketed condition, nothing left to fill in');
  Check(Pos('x.INV_ITEM_STATUS', NeedsTagCondition('x')) > 0, 'needs a tag: any alias');
  Check(Pos('AND NOT tag_last.TAGGED_HOW = ''U'' AND', Cond) > 0,
        'needs a tag: also when the last row says it needs a new one');

  // The Items list's Tag column: the same latest tag and price rule.
  Cond := TagStateColumn('ii');
  Check(Pos('CAST(CASE WHEN ii.INV_ITEM_STATUS = ''S''', Cond) = 1, 'tag state: For Sale items only');
  Check(Pos('tag_any.INV_ITEM_NO = ii.INV_ITEM_NO', Cond) > 0, 'tag state: its own latest tag');
  Check(Pos('COALESCE(tag_last.TAG_PRICE, 0) = COALESCE(ii.UNIT_PRICE, 0) THEN 1 ELSE 2', Cond) > 0,
        'tag state: 1 = its price now, 2 = an old price');
  Check(Pos('0) ELSE 0 END AS INTEGER)', Cond) > 0, 'tag state: 0 = no tag, or not For Sale');
  Check(Pos('CASE WHEN tag_last.TAGGED_HOW = ''U'' THEN 3 WHEN', Cond) > 0,
        'tag state: 3 when the last row says it needs a new tag, before the price');
  Check((TagHowPrinted <> TagHowMarked) and (TagHowNeedsNew <> TagHowAtStart) and
        (TagHowNeedsNew <> TagHowPrinted) and (TagHowNeedsNew <> TagHowMarked),
        'tag log: four different kinds of row');
  Check(Pos('%', Cond) = 0, 'tag state: nothing left to fill in');
  CheckInt(TagStateNone, 0, 'tag state: none is 0, as the DFM stands in');
  Check((TagStateCurrent <> TagStateNone) and (TagStateOldPrice <> TagStateNone) and
        (TagStateCurrent <> TagStateOldPrice) and (TagStateNeedsNew <> TagStateNone) and
        (TagStateNeedsNew <> TagStateCurrent) and (TagStateNeedsNew <> TagStateOldPrice),
        'tag state: four different values');
  CheckInt(TagStateNeedsNew, 3, 'tag state: needs a new tag is 3');

  // Item numbers for IN (...), shared by the tag loader and ItemsNeedingTags.
  CheckInt(Length(ItemNoLists(nil)), 0, 'IN lists: none for no items');
  Lists := ItemNoLists([7]);
  CheckInt(Length(Lists), 1, 'IN lists: one item, one list');
  CheckText(Lists[0], '7', 'IN lists: one item, the number');
  Lists := ItemNoLists([1, 2, 3, 4, 5], 2);
  CheckInt(Length(Lists), 3, 'IN lists: five items, two a list: three lists');
  CheckText(Lists[0], '1,2', 'IN lists: the first, in order');
  CheckText(Lists[2], '5', 'IN lists: the last one, alone');
  Lists := ItemNoLists([5, 3, 5, 3, 9], 2);
  CheckInt(Length(Lists), 2, 'IN lists: each number once');
  CheckText(Lists[0] + ';' + Lists[1], '5,3;9', 'IN lists: each once, where it first came');
  CheckText(ItemNoLists([4, 8], 0)[0], '4', 'IN lists: at least one a list');
  SetLength(Many, 1001);
  for i := 0 to High(Many) do
    Many[i] := i + 1;
  Lists := ItemNoLists(Many);
  CheckInt(Length(Lists), 3, 'IN lists: 1001 items, ItemNosPerList a list: three lists');
  CheckInt(Length(Lists[0].Split([','])), ItemNosPerList, 'IN lists: a full list');
  CheckText(Lists[2], '1001', 'IN lists: the one left over');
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
    CopyNames;
    FieldCaptions;
    ScaleBack;
    HitTest;
    Snapping;
    EditorElements;
    Measuring;
    EmptyFieldNames;
    SelectionMark;
    BoundsRecord;
    Handles;
    EditorResize;
    EditorTypedBounds;
    HandleDrawing;
    EditorFit;
    PageFromCaps;
    FitWarnings;
    EdgeFrame;
    FontSizes;
    FitHeights;
    Shrinking;
    FontNames;
    EditorText;
    EditorFont;
    BarcodeEncoding;
    BarcodeLayout;
    BarcodeDrawing;
    BarcodeHints;
    BarcodeDesign;
    RotationSaved;
    RotationTransform;
    RotationDrawing;
    EditorRotation;
    ZoneSaved;
    ZoneDrawing;
    EditorZones;
    MissingFonts;
    TagQueue;
    Writeln('PASS: ', Checks, ' checks');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
