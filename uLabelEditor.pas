unit uLabelEditor;

{ Price tags: the design being edited in the Label Designer
  (Docs/PriceTags_Plan.md).

  TLabelDesignEditor owns the working copy of one design, knows whether it
  has unsaved changes, which element is selected, and is the only thing that
  changes it: the screen calls an operation here (rename, resize, add, move
  or remove an element, ...) and redraws on OnChange. Keeping every change in one place keeps the
  screen thin and leaves room for undo later.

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
    { Moves the selected element; it stays on the label (at its top-left
      corner if it is bigger than the label). Nothing selected: nothing. }
    procedure MoveSelectedTo(const ALeftMM, ATopMM: Double);
    procedure MoveSelectedBy(const ADXMM, ADYMM: Double);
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

{ ABase, or ABase followed by 2, 3, ... : the first that is not in ATaken
  (compared without case). }
function UniqueDesignName(const ABase: string; const ATaken: TArray<string>): string;

implementation

uses
  System.Math, uLabelFields;

const
  // Sizes closer than this are the same size (far finer than a printer dot).
  SameSizeMM = 0.0005;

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

// A position along one side that keeps a length on a side of ALabelMM.
function KeepOnLabel(const APosMM, ALengthMM, ALabelMM: Double): Double;
begin
  Result := EnsureRange(APosMM, 0, Max(0, ALabelMM - ALengthMM));
end;

function SnapToGrid(const AMM: Double): Double;
begin
  Result := TidyMM(Round(AMM / LabelGridMM) * LabelGridMM);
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
  W, H: Double;
begin
  if FDesign = nil then
    exit(nil);
  if not FindLabelField(AFieldId, Info) then
    raise ELabelDesignError.CreateFmt('There is no field "%s".', [AFieldId]);

  W := Min(Max(RoundUpToTenth(ATextWidthMM + ElementPaddingXMM), LabelMinElementSizeMM), FDesign.WidthMM);
  H := Min(Max(RoundUpToTenth(ATextHeightMM + ElementPaddingYMM), LabelMinElementSizeMM), FDesign.HeightMM);
  Result := FDesign.AddField(Info.Id,
    TidyMM(KeepOnLabel(ACentreXMM - W / 2, W, FDesign.WidthMM)),
    TidyMM(KeepOnLabel(ACentreYMM - H / 2, H, FDesign.HeightMM)),
    W, H);
  FSelectedIndex := FDesign.Elements.Count - 1;
  Changed(True);
end;

procedure TLabelDesignEditor.MoveSelectedTo(const ALeftMM, ATopMM: Double);
var
  E: TLabelElement;
  NewLeft, NewTop: Double;
begin
  E := Selected;
  if E = nil then
    exit;
  NewLeft := TidyMM(KeepOnLabel(ALeftMM, E.WidthMM, FDesign.WidthMM));
  NewTop := TidyMM(KeepOnLabel(ATopMM, E.HeightMM, FDesign.HeightMM));
  if SameValue(NewLeft, E.LeftMM, SameSizeMM) and SameValue(NewTop, E.TopMM, SameSizeMM) then
    exit;
  E.LeftMM := NewLeft;
  E.TopMM := NewTop;
  Changed(True);
end;

procedure TLabelDesignEditor.MoveSelectedBy(const ADXMM, ADYMM: Double);
var
  E: TLabelElement;
begin
  E := Selected;
  if E <> nil then
    MoveSelectedTo(E.LeftMM + ADXMM, E.TopMM + ADYMM);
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

end.
