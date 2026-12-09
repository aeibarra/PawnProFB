unit LabelDesigner;

{ Price tags: the Label Designer screen (Docs/PriceTags_Plan.md).

  Step 2a: the store's designs can be created, renamed, resized, saved and
  deleted; the label is drawn with rulers in inches or millimetres; an item
  number shows that item's values on the tag. Placing fields comes in 2b.

  The screen holds no label logic of its own:
    - uLabelEditor owns the design being edited and makes every change;
    - uLabelDesignStore saves and loads designs; uLabelItemData reads items;
    - uLabelRender draws the label (the same code will print it) and
      uLabelRuler the rulers. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls,
  uLabelDesign, uLabelFields, uLabelDesignStore, uLabelRender, uLabelUnits,
  uLabelEditor;

type
  TfrmLabelDesigner = class(TForm)
    pnTop: TPanel;
    lblDesign: TLabel;
    cbDesign: TComboBox;
    btnNew: TButton;
    btnSave: TButton;
    btnDelete: TButton;
    btnAddSample: TButton;
    lblZoom: TLabel;
    cbZoom: TComboBox;
    pnProps: TPanel;
    gbLabel: TGroupBox;
    lblName: TLabel;
    edName: TEdit;
    lblWidth: TLabel;
    edWidth: TEdit;
    lblWidthUnit: TLabel;
    lblHeight: TLabel;
    edHeight: TEdit;
    lblHeightUnit: TLabel;
    lblUnits: TLabel;
    cbUnits: TComboBox;
    gbItem: TGroupBox;
    lblItem: TLabel;
    edItem: TEdit;
    btnShowItem: TButton;
    pnBottom: TPanel;
    lblStatus: TLabel;
    btnClose: TButton;
    sbCanvas: TScrollBox;
    pbLabel: TPaintBox;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure cbDesignChange(Sender: TObject);
    procedure btnNewClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnAddSampleClick(Sender: TObject);
    procedure edNameExit(Sender: TObject);
    procedure edSizeExit(Sender: TObject);
    procedure PropertyKeyPress(Sender: TObject; var Key: Char);
    procedure cbUnitsChange(Sender: TObject);
    procedure btnShowItemClick(Sender: TObject);
    procedure edItemKeyPress(Sender: TObject; var Key: Char);
    procedure cbZoomChange(Sender: TObject);
    procedure pbLabelPaint(Sender: TObject);
  private
    FStore: TLabelDesignStore;
    FEditor: TLabelDesignEditor;
    FDesigns: TArray<TLabelDesignInfo>;
    FValues: TLabelValues;     // the item shown, or the sample values
    FItemText: string;         // what the status line says about FValues
    FZoom: Double;
    FUnit: TLabelUnit;
    procedure EditorChanged(Sender: TObject);
    // design list
    procedure FillDesignList;
    procedure SyncDesignList;
    procedure LoadDesignList(ASelectNo: Integer);
    procedure OpenDesign(ADesignNo: Integer);
    function DesignNames: TArray<string>;
    // saving
    function SaveDesign: Boolean;
    function ConfirmLeaveDesign: Boolean;
    // the Label box
    function ApplyName: Boolean;
    function ApplySize: Boolean;
    function ApplyPendingEdits: Boolean;
    procedure ShowProperties;
    // item
    procedure SetValues(AValues: TLabelValues; const AItemText: string);
    // display
    procedure UpdateButtons;
    procedure UpdateCanvas;
    procedure UpdateStatus;
    function ScreenPx(APixelsAt96: Integer): Integer;
    function CanvasScale: TLabelScale;
  end;

var
  frmLabelDesigner: TfrmLabelDesigner;

implementation

{$R *.dfm}

uses
  PawnDM, uPawnDialogs, uLabelItemData, uLabelRuler;

const
  IniSection = 'LabelDesigner';                 // per-user settings
  IniKeyUnits = 'Units';
  DialogTitle = 'Label Designer';
  NewDesignBaseName = 'New label';

  RulerBandAt96 = 20;                           // ruler thickness
  RulerFontAt96 = 11;
  CanvasGapAt96 = 14;                           // grey space around the label

  ZoomFactors: array[0..3] of Double = (1, 2, 4, 8);
  DefaultZoomIndex = 2;                         // 400 %: tags are tiny
  SampleItemText = 'Sample values. Type an item number to see a real item.';

{ ---- setup ---- }

procedure TfrmLabelDesigner.FormCreate(Sender: TObject);
begin
  FStore := TLabelDesignStore.Create(DM.ConnFB);
  FEditor := TLabelDesignEditor.Create;
  FEditor.OnChange := EditorChanged;
  FValues := CreateSampleLabelValues;
  FItemText := SampleItemText;

  FUnit := LabelUnitFromText(DM.RegIniFile.ReadString(IniSection, IniKeyUnits, LabelUnitAbbr[luInch]));
  cbUnits.ItemIndex := Ord(FUnit);
  cbZoom.ItemIndex := DefaultZoomIndex;
  FZoom := ZoomFactors[DefaultZoomIndex];

  LoadDesignList(0);
end;

procedure TfrmLabelDesigner.FormDestroy(Sender: TObject);
begin
  if FEditor <> nil then
    FEditor.OnChange := nil;
  FreeAndNil(FEditor);
  FreeAndNil(FValues);
  FreeAndNil(FStore);
end;

procedure TfrmLabelDesigner.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := ConfirmLeaveDesign;
end;

// Every change to the design comes through here.
procedure TfrmLabelDesigner.EditorChanged(Sender: TObject);
begin
  ShowProperties;
  UpdateButtons;
  UpdateCanvas;
end;

{ ---- design list ---- }

procedure TfrmLabelDesigner.FillDesignList;
var
  Info: TLabelDesignInfo;
begin
  FDesigns := FStore.List;
  cbDesign.Items.BeginUpdate;
  try
    cbDesign.Items.Clear;
    for Info in FDesigns do
      cbDesign.Items.Add(Info.Name);
  finally
    cbDesign.Items.EndUpdate;
  end;
  SyncDesignList;
end;

// Selects the open design in the list.
procedure TfrmLabelDesigner.SyncDesignList;
var
  i: Integer;
begin
  cbDesign.ItemIndex := -1;
  for i := 0 to High(FDesigns) do
    if FDesigns[i].DesignNo = FEditor.DesignNo then
      cbDesign.ItemIndex := i;
end;

// Fills the list and opens ASelectNo, or the first design, or none.
procedure TfrmLabelDesigner.LoadDesignList(ASelectNo: Integer);
var
  Info: TLabelDesignInfo;
  OpenNo: Integer;
begin
  FDesigns := FStore.List;
  OpenNo := 0;
  for Info in FDesigns do
    if Info.DesignNo = ASelectNo then
      OpenNo := ASelectNo;
  if (OpenNo = 0) and (Length(FDesigns) > 0) then
    OpenNo := FDesigns[0].DesignNo;

  if OpenNo = 0 then
    FEditor.Close
  else
    OpenDesign(OpenNo);
  FillDesignList;
end;

procedure TfrmLabelDesigner.OpenDesign(ADesignNo: Integer);
var
  Design: TLabelDesign;
begin
  try
    Design := FStore.Load(ADesignNo);
  except
    on E: ELabelDesignError do
      begin
        PawnError(E.Message, DialogTitle, Self);
        exit;
      end;
  end;
  FEditor.Open(Design, ADesignNo);
end;

function TfrmLabelDesigner.DesignNames: TArray<string>;
var
  i: Integer;
begin
  SetLength(Result, Length(FDesigns));
  for i := 0 to High(FDesigns) do
    Result[i] := FDesigns[i].Name;
end;

procedure TfrmLabelDesigner.cbDesignChange(Sender: TObject);
var
  NewNo: Integer;
begin
  if cbDesign.ItemIndex < 0 then
    exit;
  NewNo := FDesigns[cbDesign.ItemIndex].DesignNo;
  if NewNo = FEditor.DesignNo then
    exit;
  if ConfirmLeaveDesign then
    OpenDesign(NewNo);
  SyncDesignList;
end;

// A new design is saved at once, with a name like "New label 2" and the size
// of the design on screen, so it is in the list; the store renames it.
procedure TfrmLabelDesigner.btnNewClick(Sender: TObject);
var
  Design: TLabelDesign;
  DesignNo: Integer;
begin
  if not ConfirmLeaveDesign then
    exit;
  Design := TLabelDesign.Create;
  try
    Design.Name := UniqueDesignName(NewDesignBaseName, DesignNames);
    if FEditor.HasDesign then
      begin
        Design.WidthMM := FEditor.Design.WidthMM;
        Design.HeightMM := FEditor.Design.HeightMM;
      end;
    DesignNo := FStore.Save(Design, 0);
  except
    on E: ELabelDesignError do
      begin
        Design.Free;
        PawnWarn(E.Message, DialogTitle, Self);
        exit;
      end;
    on Exception do
      begin
        Design.Free;
        raise;
      end;
  end;
  FEditor.Open(Design, DesignNo);
  FillDesignList;
  edName.SetFocus;
  edName.SelectAll;
end;

procedure TfrmLabelDesigner.btnDeleteClick(Sender: TObject);
begin
  if not FEditor.HasDesign then
    exit;
  if not PawnConfirm(Format('Delete the label design "%s"? This can''t be undone.',
                            [FEditor.Design.Name]), DialogTitle, Self) then
    exit;
  if FEditor.DesignNo <> 0 then
    FStore.Delete(FEditor.DesignNo);
  FEditor.Close;
  LoadDesignList(0);
end;

// Adds the sample barbell design, or just opens it when it is already saved.
procedure TfrmLabelDesigner.btnAddSampleClick(Sender: TObject);
var
  DesignNo: Integer;
  Sample: TLabelDesign;
begin
  if not ConfirmLeaveDesign then
    exit;
  DesignNo := FStore.FindByName(SampleDesignName);
  if DesignNo = 0 then
    begin
      Sample := CreateSampleLabelDesign;
      try
        DesignNo := FStore.Save(Sample, 0);
      finally
        Sample.Free;
      end;
    end;
  LoadDesignList(DesignNo);
end;

{ ---- saving ---- }

procedure TfrmLabelDesigner.btnSaveClick(Sender: TObject);
begin
  SaveDesign;
end;

function TfrmLabelDesigner.SaveDesign: Boolean;
var
  DesignNo: Integer;
begin
  if not FEditor.HasDesign then
    exit(True);
  if not ApplyPendingEdits then
    exit(False);
  try
    DesignNo := FStore.Save(FEditor.Design, FEditor.DesignNo);
  except
    on E: ELabelDesignError do
      begin
        PawnWarn(E.Message, DialogTitle, Self);
        exit(False);
      end;
  end;
  FEditor.MarkSaved(DesignNo);
  FillDesignList;   // the name may have changed
  Result := True;
end;

{ Before another design replaces this one, or the screen closes: True when
  it may go (saved, unchanged, or the changes dropped), False to stay. }
function TfrmLabelDesigner.ConfirmLeaveDesign: Boolean;
begin
  if not FEditor.HasDesign then
    exit(True);
  if not ApplyPendingEdits then
    exit(False);
  if not FEditor.Modified then
    exit(True);
  case PawnYesNoCancel(Format('Save the changes to the label design "%s"?',
                              [FEditor.Design.Name]), DialogTitle, Self) of
    mrYes: Result := SaveDesign;
    mrNo:  Result := True;
  else
    Result := False;
  end;
end;

{ ---- the Label box ---- }

{ Typed values reach the design when their box is left or Enter is pressed,
  and before any save. A bad value is refused with a message and the box goes
  back to the design's value. }

function TfrmLabelDesigner.ApplyName: Boolean;
begin
  Result := True;
  if not FEditor.HasDesign or (edName.Text = FEditor.Design.Name) then
    exit;
  if Trim(edName.Text) = '' then
    begin
      PawnWarn('Give the label design a name.', DialogTitle, Self);
      ShowProperties;
      exit(False);
    end;
  FEditor.SetName(edName.Text);
end;

function TfrmLabelDesigner.ApplySize: Boolean;

  // An untouched box keeps the design's exact value: re-reading the rounded
  // text would change the size by a hair and mark the design changed.
  function ReadLength(AEdit: TEdit; const ACurrentMM: Double; out AMM: Double): Boolean;
  begin
    AMM := ACurrentMM;
    Result := (AEdit.Text = FormatLength(ACurrentMM, FUnit)) or
              TryParseLength(AEdit.Text, FUnit, AMM);
  end;

var
  W, H: Double;
begin
  Result := True;
  if not FEditor.HasDesign then
    exit;
  if not ReadLength(edWidth, FEditor.Design.WidthMM, W) or
     not ReadLength(edHeight, FEditor.Design.HeightMM, H) then
    begin
      PawnWarn(Format('Type the size as a number of %s, for example %s.',
                      [LabelUnitAbbr[FUnit], FormatLength(SampleTagWidthMM, FUnit)]),
               DialogTitle, Self);
      ShowProperties;
      exit(False);
    end;
  try
    FEditor.SetSize(W, H);
  except
    on E: ELabelDesignError do
      begin
        PawnWarn(E.Message, DialogTitle, Self);
        ShowProperties;
        Result := False;
      end;
  end;
end;

function TfrmLabelDesigner.ApplyPendingEdits: Boolean;
begin
  Result := ApplyName and ApplySize;
end;

procedure TfrmLabelDesigner.edNameExit(Sender: TObject);
begin
  if FEditor <> nil then
    ApplyName;
end;

procedure TfrmLabelDesigner.edSizeExit(Sender: TObject);
begin
  if FEditor <> nil then
    ApplySize;
end;

// Enter in the name or size boxes applies the value.
procedure TfrmLabelDesigner.PropertyKeyPress(Sender: TObject; var Key: Char);
begin
  if Key <> #13 then
    exit;
  Key := #0;
  if Sender = edName then
    ApplyName
  else
    ApplySize;
  (Sender as TEdit).SelectAll;
end;

procedure TfrmLabelDesigner.cbUnitsChange(Sender: TObject);
begin
  if cbUnits.ItemIndex < 0 then
    exit;
  FUnit := TLabelUnit(cbUnits.ItemIndex);
  DM.RegIniFile.WriteString(IniSection, IniKeyUnits, LabelUnitAbbr[FUnit]);
  ShowProperties;
  UpdateCanvas;
end;

procedure TfrmLabelDesigner.ShowProperties;
var
  Has: Boolean;
begin
  Has := FEditor.HasDesign;
  edName.Enabled := Has;
  edWidth.Enabled := Has;
  edHeight.Enabled := Has;
  if Has then
    begin
      edName.Text := FEditor.Design.Name;
      edWidth.Text := FormatLength(FEditor.Design.WidthMM, FUnit);
      edHeight.Text := FormatLength(FEditor.Design.HeightMM, FUnit);
    end
  else
    begin
      edName.Text := '';
      edWidth.Text := '';
      edHeight.Text := '';
    end;
  lblWidthUnit.Caption := LabelUnitAbbr[FUnit];
  lblHeightUnit.Caption := LabelUnitAbbr[FUnit];
end;

{ ---- item ---- }

procedure TfrmLabelDesigner.SetValues(AValues: TLabelValues; const AItemText: string);
begin
  FValues.Free;
  FValues := AValues;
  FItemText := AItemText;
  UpdateCanvas;
end;

// A blank number goes back to the sample values.
procedure TfrmLabelDesigner.btnShowItemClick(Sender: TObject);
var
  Code: string;
  Values: TLabelValues;
begin
  Code := Trim(edItem.Text);
  if Code = '' then
    begin
      SetValues(CreateSampleLabelValues, SampleItemText);
      exit;
    end;

  Values := LoadLabelValuesByBarcode(DM.ConnFB, Code);
  if Values = nil then
    begin
      PawnInfo(Format('No item has the number %s.', [Code]), DialogTitle, Self);
      edItem.SetFocus;
      edItem.SelectAll;
      exit;
    end;
  SetValues(Values, Format('Item %s.', [Code]));
end;

procedure TfrmLabelDesigner.edItemKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
    begin
      Key := #0;
      btnShowItemClick(Sender);
    end;
end;

{ ---- display ---- }

procedure TfrmLabelDesigner.UpdateButtons;
begin
  btnSave.Enabled := FEditor.HasDesign and FEditor.Modified;
  btnDelete.Enabled := FEditor.HasDesign;
  if not FEditor.HasDesign then
    Caption := DialogTitle
  else if FEditor.Modified then
    Caption := Format('%s - %s *', [DialogTitle, FEditor.Design.Name])
  else
    Caption := Format('%s - %s', [DialogTitle, FEditor.Design.Name]);
end;

procedure TfrmLabelDesigner.cbZoomChange(Sender: TObject);
begin
  if cbZoom.ItemIndex >= 0 then
    FZoom := ZoomFactors[cbZoom.ItemIndex];
  UpdateCanvas;
end;

function TfrmLabelDesigner.ScreenPx(APixelsAt96: Integer): Integer;
begin
  Result := MulDiv(APixelsAt96, CurrentPPI, 96);
end;

// Actual size on this monitor at 100 %; the label starts past the rulers.
function TfrmLabelDesigner.CanvasScale: TLabelScale;
var
  Origin: Integer;
begin
  Origin := ScreenPx(RulerBandAt96 + CanvasGapAt96);
  Result := LabelScale(CurrentPPI, FZoom, Point(Origin, Origin));
end;

procedure TfrmLabelDesigner.UpdateCanvas;
var
  R: TRect;
begin
  if not FEditor.HasDesign then
    pbLabel.SetBounds(0, 0, 1, 1)
  else
    begin
      R := LabelRect(CanvasScale, FEditor.Design);
      pbLabel.SetBounds(0, 0, R.Right + ScreenPx(CanvasGapAt96), R.Bottom + ScreenPx(CanvasGapAt96));
    end;
  pbLabel.Invalidate;
  UpdateStatus;
end;

procedure TfrmLabelDesigner.UpdateStatus;
var
  NotSaved: string;
begin
  if not FEditor.HasDesign then
    begin
      lblStatus.Caption := 'No label designs yet. Click New, or Add Sample Design.';
      exit;
    end;
  if FEditor.Modified then
    NotSaved := '   Not saved.'
  else
    NotSaved := '';
  lblStatus.Caption := Format('%s x %s %s.   %s%s',
    [FormatLength(FEditor.Design.WidthMM, FUnit), FormatLength(FEditor.Design.HeightMM, FUnit),
     LabelUnitAbbr[FUnit], FItemText, NotSaved]);
end;

procedure TfrmLabelDesigner.pbLabelPaint(Sender: TObject);
var
  Scale: TLabelScale;
begin
  pbLabel.Canvas.Brush.Style := bsSolid;
  pbLabel.Canvas.Brush.Color := sbCanvas.Color;
  pbLabel.Canvas.FillRect(pbLabel.ClientRect);
  if not FEditor.HasDesign then
    exit;
  Scale := CanvasScale;
  DrawLabelRulers(pbLabel.Canvas, pbLabel.ClientRect, Scale,
                  FEditor.Design.WidthMM, FEditor.Design.HeightMM, FUnit,
                  ScreenPx(RulerBandAt96), ScreenPx(RulerFontAt96));
  DrawLabel(pbLabel.Canvas, FEditor.Design, FValues, Scale, [ldoLabelOutline, ldoElementFrames]);
end;

end.
