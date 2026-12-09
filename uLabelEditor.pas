unit uLabelEditor;

{ Price tags: the design being edited in the Label Designer
  (Docs/PriceTags_Plan.md).

  TLabelDesignEditor owns the working copy of one design, knows whether it
  has unsaved changes, and is the only thing that changes it: the screen
  calls an operation here (rename, resize, and later move an element, ...)
  and redraws on OnChange. Keeping every change in one place keeps the
  screen thin and leaves room for undo later.

  Saving and loading are the screen's job, through uLabelDesignStore: this
  unit knows nothing about the database, so the console tests can drive it.
  No VCL. }

interface

uses
  System.SysUtils, System.Classes, uLabelDesign;

type
  TLabelDesignEditor = class
  private
    FDesign: TLabelDesign;
    FDesignNo: Integer;
    FModified: Boolean;
    FOnChange: TNotifyEvent;
    procedure Changed(AModified: Boolean);
    function GetHasDesign: Boolean;
  public
    destructor Destroy; override;
    { Starts editing ADesign, which the editor now owns, saved as ADesignNo
      (0 = not saved yet). No unsaved changes. }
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

    property Design: TLabelDesign read FDesign;      // nil when none is open
    property DesignNo: Integer read FDesignNo;
    property HasDesign: Boolean read GetHasDesign;
    property Modified: Boolean read FModified;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

{ ABase, or ABase followed by 2, 3, ... : the first that is not in ATaken
  (compared without case). }
function UniqueDesignName(const ABase: string; const ATaken: TArray<string>): string;

implementation

uses
  System.Math;

const
  // Sizes closer than this are the same size (far finer than a printer dot).
  SameSizeMM = 0.0005;

destructor TLabelDesignEditor.Destroy;
begin
  FDesign.Free;
  inherited;
end;

function TLabelDesignEditor.GetHasDesign: Boolean;
begin
  Result := FDesign <> nil;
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
  Changed(False);
end;

procedure TLabelDesignEditor.Close;
begin
  FreeAndNil(FDesign);
  FDesignNo := 0;
  FModified := False;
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
