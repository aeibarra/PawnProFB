unit uLabelDesign;

{ Price tags: a design, as data only (Docs/PriceTags_Plan.md).

  A design is the label's size and the elements placed on it. Every
  measurement is in millimetres from the label's top-left corner; pixels and
  printer dots exist only in uLabelRender. Elements are drawn in list order,
  so a later element is drawn over an earlier one.

  The layout is saved as JSON (ToJSON / LoadFromJSON) with a format number.
  The design's name is not in the JSON: uLabelDesignStore keeps it in its own
  column, so there is only one copy of it.
    - A key added later must have a default, so an older layout still loads.
    - A layout with a newer format, or an element kind this build doesn't
      know, is refused rather than half-read.

  No VCL, no database: the console tests use this unit
  (Tools\Tests\RunLabelTests.ps1). }

interface

uses
  System.SysUtils, System.Generics.Collections;

const
  // The JSON format this build writes and the newest it reads. Raise it when
  // an older PawnPro could no longer read a design correctly.
  LabelDesignFormat = 1;

  LabelMinSizeMM = 5;       // label side
  LabelMaxSizeMM = 300;
  LabelMinElementSizeMM = 1;  // element side, when the designer makes one
  LabelMinFontSize = 2;     // points
  LabelMaxFontSize = 200;

  DefaultLabelFontName = 'Arial';
  DefaultLabelFontSize = 8;

  // A common barbell jewelry tag, 2.2" x 0.5" (the sample design).
  SampleTagWidthMM  = 55.88;
  SampleTagHeightMM = 12.7;
  SampleDesignName  = 'Sample tag 2.2 x 0.5 in';

type
  ELabelDesignError = class(Exception);

  // lekBarcode: the item's barcode (its item number, as the sale screens
  // read it), drawn by uLabelRender; its font is not used.
  // lekZone: a no-print zone. Nothing prints inside it, whatever is placed
  // there (the tail of a barbell tag, say); the designer shows it hatched.
  // Not drawn itself, not turned; no font.
  TLabelElementKind = (lekField, lekText, lekBarcode, lekZone);
  TLabelTextAlign = (ltaLeft, ltaCenter, ltaRight);
  // How an element is turned on the label, clockwise: lr90 reads downwards,
  // lr180 upside down (the back wing of a fold-over tag), lr270 upwards.
  TLabelRotation = (lr0, lr90, lr180, lr270);

  { A box on the label, in millimetres from its top-left corner. }
  TLabelBounds = record
    LeftMM: Double;
    TopMM: Double;
    WidthMM: Double;
    HeightMM: Double;
    function RightMM: Double;
    function BottomMM: Double;
  end;

  { The sides of a box (which ones a resize handle moves). }
  TLabelEdge = (leLeft, leTop, leRight, leBottom);
  TLabelEdges = set of TLabelEdge;

  { One thing printed on the label, in a box: an item field, fixed text, or
    the item's barcode. A text is one line, centred vertically in the box.
    Too long for the box, it is drawn smaller, then cut (uLabelRender).
    The box is where the element is on the label, as seen there. A turned
    element is drawn turned inside it: turned sideways, its text runs along
    the box's height (AlongMM / AcrossMM). }
  TLabelElement = class
  private
    FKind: TLabelElementKind;
    FFieldId: string;
    FText: string;
    FLeftMM: Double;
    FTopMM: Double;
    FWidthMM: Double;
    FHeightMM: Double;
    FFontName: string;
    FFontSize: Double;
    FBold: Boolean;
    FAlign: TLabelTextAlign;
    FRotation: TLabelRotation;
    function GetBounds: TLabelBounds;
    procedure SetBounds(const AValue: TLabelBounds);
  public
    constructor Create(AKind: TLabelElementKind);
    procedure Assign(Source: TLabelElement);
    property Kind: TLabelElementKind read FKind write FKind;
    property FieldId: string read FFieldId write FFieldId;   // lekField: an id from uLabelFields
    property Text: string read FText write FText;            // lekText: the text itself
    property LeftMM: Double read FLeftMM write FLeftMM;
    property TopMM: Double read FTopMM write FTopMM;
    property WidthMM: Double read FWidthMM write FWidthMM;
    property HeightMM: Double read FHeightMM write FHeightMM;
    property Bounds: TLabelBounds read GetBounds write SetBounds;   // the four above together
    property FontName: string read FFontName write FFontName;
    property FontSize: Double read FFontSize write FFontSize; // points
    property Bold: Boolean read FBold write FBold;
    property Align: TLabelTextAlign read FAlign write FAlign;
    property Rotation: TLabelRotation read FRotation write FRotation;
    { The box as the text or the bars see it: its length along them (the
      width, or the height when turned sideways), and across them. }
    function AlongMM: Double;
    function AcrossMM: Double;
    { Fields and fixed text: a font, a size, bold and alignment apply. A
      barcode and a zone have none. }
    function HasFont: Boolean;
  end;

  TLabelDesign = class
  private
    FName: string;
    FWidthMM: Double;
    FHeightMM: Double;
    FElements: TObjectList<TLabelElement>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Assign(Source: TLabelDesign);
    function AddField(const AFieldId: string;
      const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
    function AddText(const AText: string;
      const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
    function AddBarcode(const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
    function AddZone(const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
    { The index of the element at a point (millimetres from the label's
      top-left corner), counting AToleranceMM around each element; the one
      drawn on top when several are there. No-print zones count last, so a
      field over a zone is found before the zone. -1 when none is. }
    function ElementAt(const AXMM, AYMM, AToleranceMM: Double): Integer;
    { The fonts the design's fields and fixed text use, each once (compared
      without case), in the order they first appear. }
    function FontNames: TArray<string>;
    { The layout (size and elements) as JSON, without the name. }
    function ToJSON: string;
    { Replaces the layout with the one in AJSON; the name is kept. Raises
      ELabelDesignError when the text is not a layout this build can read,
      and then leaves the design unchanged. }
    procedure LoadFromJSON(const AJSON: string);
    property Name: string read FName write FName;
    property WidthMM: Double read FWidthMM write FWidthMM;
    property HeightMM: Double read FHeightMM write FHeightMM;
    property Elements: TObjectList<TLabelElement> read FElements;
  end;

function LabelBounds(const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelBounds;

{ True for a quarter turn (90 or 270 degrees): the element's text runs up or
  down the label. }
function IsSideways(ARotation: TLabelRotation): Boolean;

{ 0, 90, 180 or 270. }
function RotationDegrees(ARotation: TLabelRotation): Integer;

{ A starting design for a barbell tag: price and item number on the left
  wing, karat and weight on the right one. The caller frees the result. }
function CreateSampleLabelDesign: TLabelDesign;

{ True when a label of this size can be made (LabelMinSizeMM to
  LabelMaxSizeMM on each side). }
function LabelSizeInRange(const AWidthMM, AHeightMM: Double): Boolean;

{ Raises ELabelDesignError, with the allowed range, when LabelSizeInRange is
  False. }
procedure CheckLabelSize(const AWidthMM, AHeightMM: Double);

implementation

uses
  System.Math, System.JSON, uLabelFields, uLabelUnits;

const
  KindNames: array[TLabelElementKind] of string = ('field', 'text', 'barcode', 'zone');
  AlignNames: array[TLabelTextAlign] of string = ('left', 'center', 'right');
  Degrees: array[TLabelRotation] of Integer = (0, 90, 180, 270);

{ TLabelBounds }

function LabelBounds(const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelBounds;
begin
  Result.LeftMM := ALeftMM;
  Result.TopMM := ATopMM;
  Result.WidthMM := AWidthMM;
  Result.HeightMM := AHeightMM;
end;

function IsSideways(ARotation: TLabelRotation): Boolean;
begin
  Result := ARotation in [lr90, lr270];
end;

function RotationDegrees(ARotation: TLabelRotation): Integer;
begin
  Result := Degrees[ARotation];
end;

function TLabelBounds.RightMM: Double;
begin
  Result := LeftMM + WidthMM;
end;

function TLabelBounds.BottomMM: Double;
begin
  Result := TopMM + HeightMM;
end;

{ TLabelElement }

constructor TLabelElement.Create(AKind: TLabelElementKind);
begin
  inherited Create;
  FKind := AKind;
  FFontName := DefaultLabelFontName;
  FFontSize := DefaultLabelFontSize;
  FAlign := ltaLeft;
end;

procedure TLabelElement.Assign(Source: TLabelElement);
begin
  FKind := Source.FKind;
  FFieldId := Source.FFieldId;
  FText := Source.FText;
  FLeftMM := Source.FLeftMM;
  FTopMM := Source.FTopMM;
  FWidthMM := Source.FWidthMM;
  FHeightMM := Source.FHeightMM;
  FFontName := Source.FFontName;
  FFontSize := Source.FFontSize;
  FBold := Source.FBold;
  FAlign := Source.FAlign;
  FRotation := Source.FRotation;
end;

function TLabelElement.AlongMM: Double;
begin
  if IsSideways(FRotation) then
    Result := FHeightMM
  else
    Result := FWidthMM;
end;

function TLabelElement.AcrossMM: Double;
begin
  if IsSideways(FRotation) then
    Result := FWidthMM
  else
    Result := FHeightMM;
end;

function TLabelElement.HasFont: Boolean;
begin
  Result := FKind in [lekField, lekText];
end;

function TLabelElement.GetBounds: TLabelBounds;
begin
  Result := LabelBounds(FLeftMM, FTopMM, FWidthMM, FHeightMM);
end;

procedure TLabelElement.SetBounds(const AValue: TLabelBounds);
begin
  FLeftMM := AValue.LeftMM;
  FTopMM := AValue.TopMM;
  FWidthMM := AValue.WidthMM;
  FHeightMM := AValue.HeightMM;
end;

{ TLabelDesign }

constructor TLabelDesign.Create;
begin
  inherited Create;
  FElements := TObjectList<TLabelElement>.Create(True);
  FWidthMM := SampleTagWidthMM;
  FHeightMM := SampleTagHeightMM;
end;

destructor TLabelDesign.Destroy;
begin
  FElements.Free;
  inherited;
end;

procedure TLabelDesign.Clear;
begin
  FElements.Clear;
end;

procedure TLabelDesign.Assign(Source: TLabelDesign);
var
  E, Copy: TLabelElement;
begin
  FName := Source.FName;
  FWidthMM := Source.FWidthMM;
  FHeightMM := Source.FHeightMM;
  FElements.Clear;
  for E in Source.FElements do
    begin
      Copy := TLabelElement.Create(E.Kind);
      Copy.Assign(E);
      FElements.Add(Copy);
    end;
end;

function TLabelDesign.AddField(const AFieldId: string;
  const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
begin
  Result := TLabelElement.Create(lekField);
  Result.FieldId := AFieldId;
  Result.LeftMM := ALeftMM;
  Result.TopMM := ATopMM;
  Result.WidthMM := AWidthMM;
  Result.HeightMM := AHeightMM;
  FElements.Add(Result);
end;

function TLabelDesign.AddText(const AText: string;
  const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
begin
  Result := TLabelElement.Create(lekText);
  Result.Text := AText;
  Result.LeftMM := ALeftMM;
  Result.TopMM := ATopMM;
  Result.WidthMM := AWidthMM;
  Result.HeightMM := AHeightMM;
  FElements.Add(Result);
end;

function TLabelDesign.AddBarcode(const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
begin
  Result := TLabelElement.Create(lekBarcode);
  Result.Bounds := LabelBounds(ALeftMM, ATopMM, AWidthMM, AHeightMM);
  FElements.Add(Result);
end;

function TLabelDesign.AddZone(const ALeftMM, ATopMM, AWidthMM, AHeightMM: Double): TLabelElement;
begin
  Result := TLabelElement.Create(lekZone);
  Result.Bounds := LabelBounds(ALeftMM, ATopMM, AWidthMM, AHeightMM);
  FElements.Add(Result);
end;

function TLabelDesign.ElementAt(const AXMM, AYMM, AToleranceMM: Double): Integer;
var
  i: Integer;
  E: TLabelElement;
  Zones: Boolean;
begin
  // Elements are drawn in list order, so the last one is on top. Zones are
  // looked at only after everything else.
  for Zones in [False, True] do
    for i := FElements.Count - 1 downto 0 do
      begin
        E := FElements[i];
        if ((E.Kind = lekZone) = Zones) and
           (AXMM >= E.LeftMM - AToleranceMM) and (AXMM <= E.LeftMM + E.WidthMM + AToleranceMM) and
           (AYMM >= E.TopMM - AToleranceMM) and (AYMM <= E.TopMM + E.HeightMM + AToleranceMM) then
          exit(i);
      end;
  Result := -1;
end;

{ JSON }

// Thousandths of a millimetre are far finer than any printer dot, and
// rounding keeps save -> load -> save byte-identical.
function MMNumber(const AValue: Double): TJSONNumber;
begin
  Result := TJSONNumber.Create(SimpleRoundTo(AValue, -3));
end;

function TLabelDesign.FontNames: TArray<string>;
var
  E: TLabelElement;
  Name: string;
  Seen: Boolean;
begin
  Result := nil;
  for E in FElements do
    if E.HasFont then
      begin
        Seen := False;
        for Name in Result do
          if SameText(Name, E.FontName) then
            Seen := True;
        if not Seen then
          Result := Result + [E.FontName];
      end;
end;

function TLabelDesign.ToJSON: string;
var
  Root, Item: TJSONObject;
  List: TJSONArray;
  E: TLabelElement;
begin
  Root := TJSONObject.Create;
  try
    Root.AddPair('format', TJSONNumber.Create(LabelDesignFormat));
    Root.AddPair('widthMM', MMNumber(FWidthMM));
    Root.AddPair('heightMM', MMNumber(FHeightMM));
    List := TJSONArray.Create;
    Root.AddPair('elements', List);
    for E in FElements do
      begin
        Item := TJSONObject.Create;
        List.AddElement(Item);
        Item.AddPair('kind', KindNames[E.Kind]);
        case E.Kind of
          lekField: Item.AddPair('field', E.FieldId);
          lekText:  Item.AddPair('text', E.Text);
        end;
        Item.AddPair('leftMM', MMNumber(E.LeftMM));
        Item.AddPair('topMM', MMNumber(E.TopMM));
        Item.AddPair('widthMM', MMNumber(E.WidthMM));
        Item.AddPair('heightMM', MMNumber(E.HeightMM));
        if E.HasFont then
          begin
            Item.AddPair('font', E.FontName);
            Item.AddPair('sizePt', MMNumber(E.FontSize));
            Item.AddPair('bold', TJSONBool.Create(E.Bold));
            Item.AddPair('align', AlignNames[E.Align]);
          end;
        if E.Kind <> lekZone then
          Item.AddPair('rotation', TJSONNumber.Create(Degrees[E.Rotation]));
      end;
    Result := Root.ToJSON;
  finally
    Root.Free;
  end;
end;

procedure Fail(const AMessage: string);
begin
  raise ELabelDesignError.Create('This label design can''t be opened: ' + AMessage);
end;

function ReadNumber(AObj: TJSONObject; const AKey: string; const ADefault: Double): Double;
begin
  if not AObj.TryGetValue<Double>(AKey, Result) then
    Result := ADefault;
end;

function ReadText(AObj: TJSONObject; const AKey, ADefault: string): string;
begin
  if not AObj.TryGetValue<string>(AKey, Result) then
    Result := ADefault;
end;

function ReadBool(AObj: TJSONObject; const AKey: string; const ADefault: Boolean): Boolean;
begin
  if not AObj.TryGetValue<Boolean>(AKey, Result) then
    Result := ADefault;
end;

function TryKindFromName(const AName: string; out AKind: TLabelElementKind): Boolean;
var
  K: TLabelElementKind;
begin
  for K := Low(TLabelElementKind) to High(TLabelElementKind) do
    if SameText(KindNames[K], AName) then
      begin
        AKind := K;
        exit(True);
      end;
  Result := False;
end;

// Only quarter turns are possible; anything else is refused (a wrong turn
// would put the element somewhere else on the label).
function RotationFromDegrees(const ADegrees: Double): TLabelRotation;
var
  R: TLabelRotation;
begin
  for R := Low(TLabelRotation) to High(TLabelRotation) do
    if SameValue(ADegrees, Degrees[R]) then
      exit(R);
  Fail(Format('an element is turned %g degrees; only 0, 90, 180 and 270 are possible.',
              [ADegrees]));
  Result := lr0;   // not reached
end;

// An unknown alignment is not worth refusing a design for: left.
function AlignFromName(const AName: string): TLabelTextAlign;
var
  A: TLabelTextAlign;
begin
  for A := Low(TLabelTextAlign) to High(TLabelTextAlign) do
    if SameText(AlignNames[A], AName) then
      exit(A);
  Result := ltaLeft;
end;

function ReadElement(AObj: TJSONObject): TLabelElement;
var
  KindName: string;
  Kind: TLabelElementKind;
begin
  KindName := ReadText(AObj, 'kind', '');
  if not TryKindFromName(KindName, Kind) then
    Fail(Format('it has a "%s" element, which this version of PawnPro doesn''t know. ' +
                'Update PawnPro on this PC.', [KindName]));

  Result := TLabelElement.Create(Kind);
  try
    Result.FieldId := ReadText(AObj, 'field', '');
    Result.Text := ReadText(AObj, 'text', '');
    Result.LeftMM := ReadNumber(AObj, 'leftMM', 0);
    Result.TopMM := ReadNumber(AObj, 'topMM', 0);
    Result.WidthMM := ReadNumber(AObj, 'widthMM', 0);
    Result.HeightMM := ReadNumber(AObj, 'heightMM', 0);
    Result.FontName := ReadText(AObj, 'font', DefaultLabelFontName);
    Result.FontSize := ReadNumber(AObj, 'sizePt', DefaultLabelFontSize);
    Result.Bold := ReadBool(AObj, 'bold', False);
    Result.Align := AlignFromName(ReadText(AObj, 'align', AlignNames[ltaLeft]));
    if Kind <> lekZone then   // a zone is never turned
      Result.Rotation := RotationFromDegrees(ReadNumber(AObj, 'rotation', 0));

    if (Result.WidthMM <= 0) or (Result.HeightMM <= 0) then
      Fail('an element has no width or height.');
    if (Result.FontSize < LabelMinFontSize) or (Result.FontSize > LabelMaxFontSize) then
      Fail(Format('a font size of %g points is out of range.', [Result.FontSize]));
    if Trim(Result.FontName) = '' then
      Result.FontName := DefaultLabelFontName;
  except
    Result.Free;
    raise;
  end;
end;

procedure TLabelDesign.LoadFromJSON(const AJSON: string);
var
  Value: TJSONValue;
  Root: TJSONObject;
  List: TJSONArray;
  Item: TJSONValue;
  FormatNo: Integer;
  NewWidth, NewHeight: Double;
  NewElements: TObjectList<TLabelElement>;
begin
  Value := TJSONObject.ParseJSONValue(AJSON);
  try
    if not (Value is TJSONObject) then
      Fail('the saved layout is damaged.');
    Root := TJSONObject(Value);

    if not Root.TryGetValue<Integer>('format', FormatNo) then
      Fail('the saved layout has no format number.');
    if FormatNo > LabelDesignFormat then
      Fail('it was made by a newer version of PawnPro. Update PawnPro on this PC.');

    NewWidth := ReadNumber(Root, 'widthMM', 0);
    NewHeight := ReadNumber(Root, 'heightMM', 0);
    if not LabelSizeInRange(NewWidth, NewHeight) then
      Fail(Format('a label of %g x %g mm is out of range.', [NewWidth, NewHeight]));

    // Read everything first: a bad element must leave the design unchanged.
    NewElements := TObjectList<TLabelElement>.Create(True);
    try
      if Root.TryGetValue<TJSONArray>('elements', List) then
        for Item in List do
          begin
            if not (Item is TJSONObject) then
              Fail('an element is damaged.');
            NewElements.Add(ReadElement(TJSONObject(Item)));
          end;

      FWidthMM := NewWidth;
      FHeightMM := NewHeight;
      FElements.Clear;
      NewElements.OwnsObjects := False;
      FElements.AddRange(NewElements);
    finally
      NewElements.Free;
    end;
  finally
    Value.Free;
  end;
end;

function LabelSizeInRange(const AWidthMM, AHeightMM: Double): Boolean;
begin
  Result := InRange(AWidthMM, LabelMinSizeMM, LabelMaxSizeMM) and
            InRange(AHeightMM, LabelMinSizeMM, LabelMaxSizeMM);
end;

procedure CheckLabelSize(const AWidthMM, AHeightMM: Double);
begin
  if not LabelSizeInRange(AWidthMM, AHeightMM) then
    raise ELabelDesignError.CreateFmt(
      'A label can be from %d mm to %d mm (%s in to %s in) on each side.',
      [LabelMinSizeMM, LabelMaxSizeMM,
       FormatFloat('0.##', LabelMinSizeMM / MMPerInch), FormatFloat('0.##', LabelMaxSizeMM / MMPerInch)]);
end;

function CreateSampleLabelDesign: TLabelDesign;
const
  WingMM = 14;     // each wing of the barbell; the tail between them is blank
  Margin = 0.8;
var
  RightWing, BoxWidth: Double;

  procedure AddCentred(ADesign: TLabelDesign; const AFieldId: string;
    const ALeftMM, ATopMM, AHeightMM, AFontSize: Double; ABold: Boolean);
  var
    E: TLabelElement;
  begin
    E := ADesign.AddField(AFieldId, ALeftMM, ATopMM, BoxWidth, AHeightMM);
    E.FontSize := AFontSize;
    E.Bold := ABold;
    E.Align := ltaCenter;
  end;

begin
  Result := TLabelDesign.Create;
  Result.Name := SampleDesignName;
  Result.WidthMM := SampleTagWidthMM;
  Result.HeightMM := SampleTagHeightMM;
  RightWing := SampleTagWidthMM - WingMM;
  BoxWidth := WingMM - 2 * Margin;

  AddCentred(Result, LabelFieldPrice,      Margin,             0.8, 5.8, 8, True);
  AddCentred(Result, LabelFieldItemNumber, Margin,             6.6, 5.2, 7, False);
  AddCentred(Result, LabelFieldKarat,      RightWing + Margin, 0.8, 5.8, 7, True);
  AddCentred(Result, LabelFieldWeight,     RightWing + Margin, 6.6, 5.2, 7, False);
end;

end.
