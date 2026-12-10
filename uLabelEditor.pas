unit uLabelEditor;

{ Price tags: the design being edited in the Label Designer
  (Docs/PriceTags_Plan.md).

  TLabelDesignEditor owns the working copy of one design, knows whether it
  has unsaved changes, which element is selected, and is the only thing that
  changes it: the screen calls an operation here (rename, resize, add, move
  or remove an element, set its font, ...) and redraws on OnChange. Keeping
  every change in one place keeps the screen thin and leaves room for undo
  later.

  Text is measured by the screen (it needs GDI) and handed in, in
  millimetres: AddField, AddText, FitSelectedToText, SetSelectedText and
  SetSelectedFont take the size of the element's text in its font.

  Saving and loading are the screen's job, through uLabelDesignStore: this
  unit knows nothing about the database, so the console tests can drive it.
  No VCL. }

interface

uses
  System.SysUtils, System.Classes, uLabelDesign;

const
  LabelNudgeMM = 0.1;       // an arrow key
  LabelBigNudgeMM = 1;      // Shift + an arrow key
  LabelGridMM = 0.1;        // dragging moves in steps of this
  ElementPaddingXMM = 1;    // a new element: room beside its text (both sides together)
  ElementPaddingYMM = 0.4;  // and above and below it

type
  TLabelDesignEditor = class
  private
    FDesign: TLabelDesign;
    FDesignNo: Integer;
    FModified: Boolean;
    FSelectedIndex: Integer;
    FOnChange: TNotifyEvent;
    procedure Changed(AModified: Boolean);
    function GetHasDesign: Boolean;
    function GetSelected: TLabelElement;
    function PlaceSelected(const ABounds: TLabelBounds): Boolean;
    procedure ApplySelectedBounds(const ABounds: TLabelBounds);
    procedure SizeForText(const ATextWidthMM, ATextHeightMM: Double; ARotation: TLabelRotation;
      out AWidthMM, AHeightMM: Double);
    function NewElementBounds(const ACentreXMM, ACentreYMM, ATextWidthMM, ATextHeightMM: Double): TLabelBounds;
    function CentredOnLabel(const ACentreXMM, ACentreYMM, AWidthMM, AHeightMM: Double): TLabelBounds;
    function NewBoxBounds(const ACentreXMM, ACentreYMM, AWidthMM, AHeightMM: Double): TLabelBounds;
    procedure SelectAdded;
    function BoxAroundText(AElement: TLabelElement; const AWidthMM, AHeightMM: Double): TLabelBounds;
    procedure GrowSelectedToText(const ATextWidthMM, ATextHeightMM: Double);
  public
    constructor Create;
    destructor Destroy; override;
    { Starts editing ADesign, which the editor now owns, saved as ADesignNo
      (0 = not saved yet). No unsaved changes, nothing selected. }
    procedure Open(ADesign: TLabelDesign; ADesignNo: Integer);
    { Stops editing; there is no design afterwards. }
    procedure Close;
    { The design was saved as ADesignNo: no unsaved changes any more. }
    procedure MarkSaved(ADesignNo: Integer);

    { Operations. Each one that changes something marks the design modified
      and fires OnChange; one that changes nothing does neither. }
    procedure SetName(const AName: string);
    { Raises ELabelDesignError, and changes nothing, when the size is out of
      range. Elements keep their places; any part off the label is cut. }
    procedure SetSize(const AWidthMM, AHeightMM: Double);

    { Selects the element at AIndex in Design.Elements; -1, or any index that
      is not there, selects nothing. Not a change to the design: OnChange
      fires (to redraw) but Modified stays as it is. }
    procedure Select(AIndex: Integer);
    { The element at a point, in millimetres from the label's corner: the
      selected one when the point is on it (so it can be dragged even under
      another), otherwise the one on top. -1 when none. }
    function ElementAt(const AXMM, AYMM, AToleranceMM: Double): Integer;

    { Adds a field and selects it. Its box fits a text of ATextWidthMM x
      ATextHeightMM (measured in the default font) plus some room, but no
      more than the label; it is centred on the point and kept on the label.
      Raises ELabelDesignError, and changes nothing, for an unknown field. }
    function AddField(const AFieldId: string; const ACentreXMM, ACentreYMM,
      ATextWidthMM, ATextHeightMM: Double): TLabelElement;
    { Adds fixed text, the same on every tag, as AddField adds a field.
      Raises ELabelDesignError, and changes nothing, for a blank text. }
    function AddText(const AText: string; const ACentreXMM, ACentreYMM,
      ATextWidthMM, ATextHeightMM: Double): TLabelElement;
    { Adds the item's barcode and selects it, in a box of AWidthMM x AHeightMM
      (the caller sizes it for the bars it wants: BarcodeWidthMM in
      uLabelRender), rounded up to a tenth of a millimetre so those bars
      still fit, but no more than the label; centred on the point and kept
      on the label. }
    function AddBarcode(const ACentreXMM, ACentreYMM, AWidthMM, AHeightMM: Double): TLabelElement;
    { Adds a no-print zone and selects it, sized and placed as AddBarcode
      places a barcode. }
    function AddZone(const ACentreXMM, ACentreYMM, AWidthMM, AHeightMM: Double): TLabelElement;
    { Moves the selected element; it stays on the label (at its top-left
      corner if it is bigger than the label). Nothing selected: nothing. }
    procedure MoveSelectedTo(const ALeftMM, ATopMM: Double);
    procedure MoveSelectedBy(const ADXMM, ADYMM: Double);
    { Resizing with the mouse: AEdges of AStart (the box when the drag began)
      move by ADXMM across and ADYMM down; the other edges stay. An edge
      stops at the label's edge, and short of the opposite edge so the box
      keeps LabelMinElementSizeMM. }
    procedure ResizeSelected(const AStart: TLabelBounds; AEdges: TLabelEdges;
      const ADXMM, ADYMM: Double);
    { Puts the selected element in a box typed by the store. Raises
      ELabelDesignError, and changes nothing, when the box is smaller than
      LabelMinElementSizeMM or does not fit on the label. A box that misses
      by less than a typed inch's rounding is fitted exactly. }
    procedure SetSelectedBounds(const ABounds: TLabelBounds);
    { Fits the selected element's box to a text of ATextWidthMM x
      ATextHeightMM (measured in its font: along the text, and a line's
      height), by the same rule as AddField; turned sideways, the box is as
      tall as the text is long. The text stays where it is on the label: the
      box keeps the side the text starts from, its middle or the side it
      ends at, as the text is aligned, and its middle across the text; it is
      kept on the label. A barcode or a zone has no text: nothing happens. }
    procedure FitSelectedToText(const ATextWidthMM, ATextHeightMM: Double);

    { Changes the selected fixed text (a field has none: nothing happens).
      ATextWidthMM x ATextHeightMM is the new text measured in the element's
      font: the box grows to fit it if need be, the text staying where it is
      as in FitSelectedToText; it never shrinks (double-click does that).
      Raises ELabelDesignError, and changes nothing, for a blank text. }
    procedure SetSelectedText(const AText: string; const ATextWidthMM, ATextHeightMM: Double);
    { Sets the selected element's font: name, size in points (to the nearest
      half point) and bold. ATextWidthMM x ATextHeightMM is its text measured
      in the new font; the box grows to fit it as in SetSelectedText. Raises
      ELabelDesignError, and changes nothing, for a blank name or a size out
      of range. A barcode or a zone has no font: nothing happens. }
    procedure SetSelectedFont(const AFontName: string; const AFontSize: Double; ABold: Boolean;
      const ATextWidthMM, ATextHeightMM: Double);
    { Where the text sits across its box; the box stays. A barcode is
      always centred, a zone has no text: nothing happens. }
    procedure SetSelectedAlign(AAlign: TLabelTextAlign);
    { Turns the selected element (a barcode too). A quarter turn more or
      less turns its box with it, around the box's middle: width and height
      swap, but no more than the label (a box longer than the label is high
      gets shorter), and the box stays on the label. A zone is not turned:
      nothing happens. }
    procedure SetSelectedRotation(ARotation: TLabelRotation);

    { Removes the selected element; nothing is selected afterwards. }
    procedure DeleteSelected;

    property Design: TLabelDesign read FDesign;      // nil when none is open
    property DesignNo: Integer read FDesignNo;
    property HasDesign: Boolean read GetHasDesign;
    property Modified: Boolean read FModified;
    property SelectedIndex: Integer read FSelectedIndex;   // -1 when none
    property Selected: TLabelElement read GetSelected;     // nil when none
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

{ A distance rounded to whole steps of LabelGridMM (how far a drag moves). }
function SnapToGrid(const AMM: Double): Double;

{ A font size rounded to the nearest half point (7.3 -> 7.5, 7.2 -> 7). }
function TidyFontSize(const APoints: Double): Double;

{ ABase, or ABase followed by 2, 3, ... : the first that is not in ATaken
  (compared without case). }
function UniqueDesignName(const ABase: string; const ATaken: TArray<string>): string;
{ A copy's name: "<name> copy", then "<name> copy 2" and so on, not in
  ATaken. A long name is cut so that the copy's name, with a number up to
  99, still has at most AMaxLength characters. }
function CopyDesignName(const AName: string; const ATaken: TArray<string>;
  AMaxLength: Integer): string;

implementation

uses
  System.Math, uLabelFields, uLabelUnits;

const
  // Sizes closer than this are the same size (far finer than a printer dot).
  SameSizeMM = 0.0005;
  // A typed box may miss the label by this much and still fit: inches are
  // shown to 0.001 in (0.0254 mm), so a box typed to the label's edge in
  // inches can land a hair past it.
  FitToleranceMM = 0.03;
  BlankTextMessage = 'Type the text. To have none, remove it from the label.';

// Positions are kept to a thousandth of a millimetre, as the JSON stores
// them: 0.8 + 0.1 is 0.9, not 0.9000000000000001.
function TidyMM(const AMM: Double): Double;
begin
  Result := SimpleRoundTo(AMM, -3);
end;

// A size rounded up to whole tenths of a millimetre.
function RoundUpToTenth(const AMM: Double): Double;
begin
  Result := Ceil(AMM * 10 - 1E-6) / 10;
end;

type
  // Which part of a side stays put when its length changes.
  TSideKeep = (skStart, skMiddle, skEnd);

// Where a side that starts at AStartMM and is AOldMM long starts when it
// becomes ANewMM long, keeping its start, middle or end where it is.
function KeepSide(const AStartMM, AOldMM, ANewMM: Double; AKeep: TSideKeep): Double;
begin
  case AKeep of
    skMiddle: Result := AStartMM + (AOldMM - ANewMM) / 2;
    skEnd:    Result := AStartMM + AOldMM - ANewMM;
  else
    Result := AStartMM;
  end;
end;

// A position along one side that keeps a length on a side of ALabelMM.
function KeepOnLabel(const APosMM, ALengthMM, ALabelMM: Double): Double;
begin
  Result := EnsureRange(APosMM, 0, Max(0, ALabelMM - ALengthMM));
end;

function SnapToGrid(const AMM: Double): Double;
begin
  Result := TidyMM(Round(AMM / LabelGridMM) * LabelGridMM);
end;

function TidyFontSize(const APoints: Double): Double;
begin
  // Floor(x + 0.5), not Round: Round takes halves to the even number.
  Result := Floor(APoints * 2 + 0.5) / 2;
end;

constructor TLabelDesignEditor.Create;
begin
  inherited Create;
  FSelectedIndex := -1;
end;

destructor TLabelDesignEditor.Destroy;
begin
  FDesign.Free;
  inherited;
end;

function TLabelDesignEditor.GetHasDesign: Boolean;
begin
  Result := FDesign <> nil;
end;

function TLabelDesignEditor.GetSelected: TLabelElement;
begin
  if FSelectedIndex < 0 then
    Result := nil
  else
    Result := FDesign.Elements[FSelectedIndex];
end;

procedure TLabelDesignEditor.Changed(AModified: Boolean);
begin
  if AModified then
    FModified := True;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TLabelDesignEditor.Open(ADesign: TLabelDesign; ADesignNo: Integer);
begin
  if ADesign <> FDesign then
    FDesign.Free;
  FDesign := ADesign;
  FDesignNo := ADesignNo;
  FModified := False;
  FSelectedIndex := -1;
  Changed(False);
end;

procedure TLabelDesignEditor.Close;
begin
  FreeAndNil(FDesign);
  FDesignNo := 0;
  FModified := False;
  FSelectedIndex := -1;
  Changed(False);
end;

procedure TLabelDesignEditor.MarkSaved(ADesignNo: Integer);
begin
  FDesignNo := ADesignNo;
  FModified := False;
  Changed(False);
end;

procedure TLabelDesignEditor.SetName(const AName: string);
var
  NewName: string;
begin
  if FDesign = nil then
    exit;
  NewName := Trim(AName);
  if NewName = FDesign.Name then
    exit;
  FDesign.Name := NewName;
  Changed(True);
end;

procedure TLabelDesignEditor.SetSize(const AWidthMM, AHeightMM: Double);
begin
  if FDesign = nil then
    exit;
  if SameValue(AWidthMM, FDesign.WidthMM, SameSizeMM) and
     SameValue(AHeightMM, FDesign.HeightMM, SameSizeMM) then
    exit;
  CheckLabelSize(AWidthMM, AHeightMM);
  FDesign.WidthMM := AWidthMM;
  FDesign.HeightMM := AHeightMM;
  Changed(True);
end;

procedure TLabelDesignEditor.Select(AIndex: Integer);
begin
  if (FDesign = nil) or (AIndex < 0) or (AIndex >= FDesign.Elements.Count) then
    AIndex := -1;
  if AIndex = FSelectedIndex then
    exit;
  FSelectedIndex := AIndex;
  Changed(False);
end;

function TLabelDesignEditor.ElementAt(const AXMM, AYMM, AToleranceMM: Double): Integer;
var
  E: TLabelElement;
begin
  if FDesign = nil then
    exit(-1);
  E := Selected;
  if (E <> nil) and
     (AXMM >= E.LeftMM - AToleranceMM) and (AXMM <= E.LeftMM + E.WidthMM + AToleranceMM) and
     (AYMM >= E.TopMM - AToleranceMM) and (AYMM <= E.TopMM + E.HeightMM + AToleranceMM) then
    exit(FSelectedIndex);
  Result := FDesign.ElementAt(AXMM, AYMM, AToleranceMM);
end;

function TLabelDesignEditor.AddField(const AFieldId: string; const ACentreXMM, ACentreYMM,
  ATextWidthMM, ATextHeightMM: Double): TLabelElement;
var
  Info: TLabelFieldInfo;
  B: TLabelBounds;
begin
  if FDesign = nil then
    exit(nil);
  if not FindLabelField(AFieldId, Info) then
    raise ELabelDesignError.CreateFmt('There is no field "%s".', [AFieldId]);

  B := NewElementBounds(ACentreXMM, ACentreYMM, ATextWidthMM, ATextHeightMM);
  Result := FDesign.AddField(Info.Id, B.LeftMM, B.TopMM, B.WidthMM, B.HeightMM);
  SelectAdded;
end;

function TLabelDesignEditor.AddText(const AText: string; const ACentreXMM, ACentreYMM,
  ATextWidthMM, ATextHeightMM: Double): TLabelElement;
var
  Text: string;
  B: TLabelBounds;
begin
  if FDesign = nil then
    exit(nil);
  Text := Trim(AText);
  if Text = '' then
    raise ELabelDesignError.Create(BlankTextMessage);

  B := NewElementBounds(ACentreXMM, ACentreYMM, ATextWidthMM, ATextHeightMM);
  Result := FDesign.AddText(Text, B.LeftMM, B.TopMM, B.WidthMM, B.HeightMM);
  SelectAdded;
end;

function TLabelDesignEditor.AddBarcode(const ACentreXMM, ACentreYMM,
  AWidthMM, AHeightMM: Double): TLabelElement;
var
  B: TLabelBounds;
begin
  if FDesign = nil then
    exit(nil);
  B := NewBoxBounds(ACentreXMM, ACentreYMM, AWidthMM, AHeightMM);
  Result := FDesign.AddBarcode(B.LeftMM, B.TopMM, B.WidthMM, B.HeightMM);
  SelectAdded;
end;

function TLabelDesignEditor.AddZone(const ACentreXMM, ACentreYMM,
  AWidthMM, AHeightMM: Double): TLabelElement;
var
  B: TLabelBounds;
begin
  if FDesign = nil then
    exit(nil);
  B := NewBoxBounds(ACentreXMM, ACentreYMM, AWidthMM, AHeightMM);
  Result := FDesign.AddZone(B.LeftMM, B.TopMM, B.WidthMM, B.HeightMM);
  SelectAdded;
end;

// A new box of a size the caller chose: rounded up to a tenth of a
// millimetre, at least the smallest box and at most the label, centred on
// the point, on the label.
function TLabelDesignEditor.NewBoxBounds(const ACentreXMM, ACentreYMM,
  AWidthMM, AHeightMM: Double): TLabelBounds;
begin
  Result := CentredOnLabel(ACentreXMM, ACentreYMM,
                           Min(Max(RoundUpToTenth(AWidthMM), LabelMinElementSizeMM), FDesign.WidthMM),
                           Min(Max(RoundUpToTenth(AHeightMM), LabelMinElementSizeMM), FDesign.HeightMM));
end;

// A new element's box: its text plus some room, centred on the point, on
// the label.
function TLabelDesignEditor.NewElementBounds(const ACentreXMM, ACentreYMM,
  ATextWidthMM, ATextHeightMM: Double): TLabelBounds;
var
  W, H: Double;
begin
  SizeForText(ATextWidthMM, ATextHeightMM, lr0, W, H);   // a new element is upright
  Result := CentredOnLabel(ACentreXMM, ACentreYMM, W, H);
end;

// A box of this size centred on the point, kept on the label.
function TLabelDesignEditor.CentredOnLabel(const ACentreXMM, ACentreYMM,
  AWidthMM, AHeightMM: Double): TLabelBounds;
begin
  Result := LabelBounds(TidyMM(KeepOnLabel(ACentreXMM - AWidthMM / 2, AWidthMM, FDesign.WidthMM)),
                        TidyMM(KeepOnLabel(ACentreYMM - AHeightMM / 2, AHeightMM, FDesign.HeightMM)),
                        AWidthMM, AHeightMM);
end;

// The element just added is selected.
procedure TLabelDesignEditor.SelectAdded;
begin
  FSelectedIndex := FDesign.Elements.Count - 1;
  Changed(True);
end;

// Sets the selected element's box, tidied, without telling anyone. False
// when it was already that box.
function TLabelDesignEditor.PlaceSelected(const ABounds: TLabelBounds): Boolean;
var
  E: TLabelElement;
  B: TLabelBounds;
begin
  E := Selected;
  if E = nil then
    exit(False);
  B := LabelBounds(TidyMM(ABounds.LeftMM), TidyMM(ABounds.TopMM),
                   TidyMM(ABounds.WidthMM), TidyMM(ABounds.HeightMM));
  if SameValue(B.LeftMM, E.LeftMM, SameSizeMM) and SameValue(B.TopMM, E.TopMM, SameSizeMM) and
     SameValue(B.WidthMM, E.WidthMM, SameSizeMM) and SameValue(B.HeightMM, E.HeightMM, SameSizeMM) then
    exit(False);
  E.Bounds := B;
  Result := True;
end;

// Sets the selected element's box; nothing happens when it is the same box.
procedure TLabelDesignEditor.ApplySelectedBounds(const ABounds: TLabelBounds);
begin
  if PlaceSelected(ABounds) then
    Changed(True);
end;

// The box on the label for a text turned ARotation: the text plus some room,
// rounded up to a tenth of a millimetre, at least the smallest size and at
// most the label.
procedure TLabelDesignEditor.SizeForText(const ATextWidthMM, ATextHeightMM: Double;
  ARotation: TLabelRotation; out AWidthMM, AHeightMM: Double);
var
  Along, Across: Double;
begin
  Along := Max(RoundUpToTenth(ATextWidthMM + ElementPaddingXMM), LabelMinElementSizeMM);
  Across := Max(RoundUpToTenth(ATextHeightMM + ElementPaddingYMM), LabelMinElementSizeMM);
  if IsSideways(ARotation) then
    begin
      AWidthMM := Across;
      AHeightMM := Along;
    end
  else
    begin
      AWidthMM := Along;
      AHeightMM := Across;
    end;
  AWidthMM := Min(AWidthMM, FDesign.WidthMM);
  AHeightMM := Min(AHeightMM, FDesign.HeightMM);
end;

procedure TLabelDesignEditor.MoveSelectedTo(const ALeftMM, ATopMM: Double);
var
  E: TLabelElement;
begin
  E := Selected;
  if E = nil then
    exit;
  ApplySelectedBounds(LabelBounds(KeepOnLabel(ALeftMM, E.WidthMM, FDesign.WidthMM),
                                  KeepOnLabel(ATopMM, E.HeightMM, FDesign.HeightMM),
                                  E.WidthMM, E.HeightMM));
end;

procedure TLabelDesignEditor.MoveSelectedBy(const ADXMM, ADYMM: Double);
var
  E: TLabelElement;
begin
  E := Selected;
  if E <> nil then
    MoveSelectedTo(E.LeftMM + ADXMM, E.TopMM + ADYMM);
end;

procedure TLabelDesignEditor.ResizeSelected(const AStart: TLabelBounds; AEdges: TLabelEdges;
  const ADXMM, ADYMM: Double);
var
  L, T, R, B: Double;
begin
  if Selected = nil then
    exit;
  L := AStart.LeftMM;
  T := AStart.TopMM;
  R := AStart.RightMM;
  B := AStart.BottomMM;
  if leLeft in AEdges then
    L := Min(Max(L + ADXMM, 0), R - LabelMinElementSizeMM);
  if leRight in AEdges then
    R := Max(Min(R + ADXMM, FDesign.WidthMM), L + LabelMinElementSizeMM);
  if leTop in AEdges then
    T := Min(Max(T + ADYMM, 0), B - LabelMinElementSizeMM);
  if leBottom in AEdges then
    B := Max(Min(B + ADYMM, FDesign.HeightMM), T + LabelMinElementSizeMM);
  ApplySelectedBounds(LabelBounds(L, T, R - L, B - T));
end;

procedure TLabelDesignEditor.SetSelectedBounds(const ABounds: TLabelBounds);
var
  B: TLabelBounds;
begin
  if Selected = nil then
    exit;
  B := ABounds;
  if (B.WidthMM < LabelMinElementSizeMM - FitToleranceMM) or
     (B.HeightMM < LabelMinElementSizeMM - FitToleranceMM) then
    raise ELabelDesignError.CreateFmt('A box must be at least %g mm (%s in) wide and high.',
      [Double(LabelMinElementSizeMM), FormatFloat('0.##', LabelMinElementSizeMM / MMPerInch)]);
  if (B.WidthMM > FDesign.WidthMM + FitToleranceMM) or
     (B.HeightMM > FDesign.HeightMM + FitToleranceMM) then
    raise ELabelDesignError.Create('The box can''t be bigger than the label.');
  if (B.LeftMM < -FitToleranceMM) or (B.TopMM < -FitToleranceMM) then
    raise ELabelDesignError.Create(
      'Left and top are measured from the label''s top-left corner: they can''t be below 0.');
  if B.RightMM > FDesign.WidthMM + FitToleranceMM then
    raise ELabelDesignError.Create('The box would go past the right edge of the label.');
  if B.BottomMM > FDesign.HeightMM + FitToleranceMM then
    raise ELabelDesignError.Create('The box would go past the bottom of the label.');

  // Within the tolerance: fitted exactly.
  B.WidthMM := EnsureRange(B.WidthMM, LabelMinElementSizeMM, FDesign.WidthMM);
  B.HeightMM := EnsureRange(B.HeightMM, LabelMinElementSizeMM, FDesign.HeightMM);
  B.LeftMM := KeepOnLabel(B.LeftMM, B.WidthMM, FDesign.WidthMM);
  B.TopMM := KeepOnLabel(B.TopMM, B.HeightMM, FDesign.HeightMM);
  ApplySelectedBounds(B);
end;

// A box of AWidthMM x AHeightMM for AElement's text, where the text is now:
// it keeps its left edge, centre or right edge as the text is aligned, and
// its middle up and down. Kept on the label.
function TLabelDesignEditor.BoxAroundText(AElement: TLabelElement;
  const AWidthMM, AHeightMM: Double): TLabelBounds;
var
  Keep: TSideKeep;
  L, T: Double;
begin
  // Along the text: the side it starts from stays for left-aligned text,
  // the middle for centred, the side it ends at for right-aligned.
  case AElement.Align of
    ltaCenter: Keep := skMiddle;
    ltaRight:  Keep := skEnd;
  else
    Keep := skStart;
  end;
  // Upside down the text starts at the box's right side; reading up, at its
  // bottom.
  if AElement.Rotation in [lr180, lr270] then
    case Keep of
      skStart: Keep := skEnd;
      skEnd:   Keep := skStart;
    end;
  // Across the text: its middle, as the text is centred there.
  if IsSideways(AElement.Rotation) then
    begin
      L := KeepSide(AElement.LeftMM, AElement.WidthMM, AWidthMM, skMiddle);
      T := KeepSide(AElement.TopMM, AElement.HeightMM, AHeightMM, Keep);
    end
  else
    begin
      L := KeepSide(AElement.LeftMM, AElement.WidthMM, AWidthMM, Keep);
      T := KeepSide(AElement.TopMM, AElement.HeightMM, AHeightMM, skMiddle);
    end;
  Result := LabelBounds(KeepOnLabel(L, AWidthMM, FDesign.WidthMM),
                        KeepOnLabel(T, AHeightMM, FDesign.HeightMM), AWidthMM, AHeightMM);
end;

procedure TLabelDesignEditor.FitSelectedToText(const ATextWidthMM, ATextHeightMM: Double);
var
  E: TLabelElement;
  W, H: Double;
begin
  E := Selected;
  if (E = nil) or not E.HasFont then
    exit;
  SizeForText(ATextWidthMM, ATextHeightMM, E.Rotation, W, H);
  ApplySelectedBounds(BoxAroundText(E, W, H));
end;

// The selected box grows, if it must, to fit a text of this size; without
// telling anyone (the caller has changed more).
procedure TLabelDesignEditor.GrowSelectedToText(const ATextWidthMM, ATextHeightMM: Double);
var
  E: TLabelElement;
  W, H: Double;
begin
  E := Selected;
  SizeForText(ATextWidthMM, ATextHeightMM, E.Rotation, W, H);
  if (W > E.WidthMM + SameSizeMM) or (H > E.HeightMM + SameSizeMM) then
    PlaceSelected(BoxAroundText(E, Max(W, E.WidthMM), Max(H, E.HeightMM)));
end;

procedure TLabelDesignEditor.SetSelectedText(const AText: string;
  const ATextWidthMM, ATextHeightMM: Double);
var
  E: TLabelElement;
  Text: string;
begin
  E := Selected;
  if (E = nil) or (E.Kind <> lekText) then
    exit;
  Text := Trim(AText);
  if Text = '' then
    raise ELabelDesignError.Create(BlankTextMessage);
  if Text = E.Text then
    exit;
  E.Text := Text;
  GrowSelectedToText(ATextWidthMM, ATextHeightMM);
  Changed(True);
end;

procedure TLabelDesignEditor.SetSelectedFont(const AFontName: string; const AFontSize: Double;
  ABold: Boolean; const ATextWidthMM, ATextHeightMM: Double);
var
  E: TLabelElement;
  Name: string;
  Size: Double;
begin
  E := Selected;
  if (E = nil) or not E.HasFont then
    exit;
  Name := Trim(AFontName);
  if Name = '' then
    raise ELabelDesignError.Create('Pick a font from the list.');
  // The sizes that round to LabelMinFontSize .. LabelMaxFontSize, checked
  // before rounding: a size like 1e30 can't be rounded.
  if IsNan(AFontSize) or (AFontSize < LabelMinFontSize - 0.25) or
     (AFontSize >= LabelMaxFontSize + 0.25) then
    raise ELabelDesignError.CreateFmt('A font size can be from %d to %d points.',
                                      [LabelMinFontSize, LabelMaxFontSize]);
  Size := TidyFontSize(AFontSize);
  if (Name = E.FontName) and SameValue(Size, E.FontSize) and (ABold = E.Bold) then
    exit;
  E.FontName := Name;
  E.FontSize := Size;
  E.Bold := ABold;
  GrowSelectedToText(ATextWidthMM, ATextHeightMM);
  Changed(True);
end;

procedure TLabelDesignEditor.SetSelectedAlign(AAlign: TLabelTextAlign);
var
  E: TLabelElement;
begin
  E := Selected;
  if (E = nil) or not E.HasFont or (E.Align = AAlign) then
    exit;
  E.Align := AAlign;
  Changed(True);
end;

procedure TLabelDesignEditor.SetSelectedRotation(ARotation: TLabelRotation);
var
  E: TLabelElement;
  W, H: Double;
begin
  E := Selected;
  if (E = nil) or (E.Kind = lekZone) or (E.Rotation = ARotation) then
    exit;
  if IsSideways(ARotation) <> IsSideways(E.Rotation) then
    begin
      W := Min(E.HeightMM, FDesign.WidthMM);
      H := Min(E.WidthMM, FDesign.HeightMM);
      PlaceSelected(LabelBounds(KeepOnLabel(E.LeftMM + (E.WidthMM - W) / 2, W, FDesign.WidthMM),
                                KeepOnLabel(E.TopMM + (E.HeightMM - H) / 2, H, FDesign.HeightMM),
                                W, H));
    end;
  E.Rotation := ARotation;
  Changed(True);
end;

procedure TLabelDesignEditor.DeleteSelected;
begin
  if FSelectedIndex < 0 then
    exit;
  FDesign.Elements.Delete(FSelectedIndex);   // the list owns and frees it
  FSelectedIndex := -1;
  Changed(True);
end;

function UniqueDesignName(const ABase: string; const ATaken: TArray<string>): string;

  function Taken(const AName: string): Boolean;
  var
    S: string;
  begin
    for S in ATaken do
      if SameText(Trim(S), AName) then
        exit(True);
    Result := False;
  end;

var
  N: Integer;
begin
  Result := Trim(ABase);
  N := 1;
  while Taken(Result) do
    begin
      Inc(N);
      Result := Format('%s %d', [Trim(ABase), N]);
    end;
end;

function CopyDesignName(const AName: string; const ATaken: TArray<string>;
  AMaxLength: Integer): string;
const
  Suffix = ' copy';
  NumberRoom = 3;   // " 99"
var
  Name: string;
  Room: Integer;
begin
  Name := Trim(AName);
  Room := AMaxLength - Length(Suffix) - NumberRoom;
  if Length(Name) > Room then
    Name := TrimRight(Copy(Name, 1, Room));
  Result := UniqueDesignName(Name + Suffix, ATaken);
end;

end.
