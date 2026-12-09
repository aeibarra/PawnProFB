unit LabelDesigner;

{ Price tags: the Label Designer screen (Docs/PriceTags_Plan.md).

  Step 2a: the store's designs can be created, renamed, resized, saved and
  deleted; the label is drawn with rulers in inches or millimetres; an item
  number shows that item's values on the tag.
  Step 2b: fields are placed on the label from the list on the left (drag
  one onto the label, or double-click it), selected with a click, moved with
  the mouse or the arrow keys, and removed.
  Step 2c: the selected element is resized with its handles, and its exact
  position and size can be typed in the Selected box; a double-click fits
  its box to its text again.
  Early print test (step 3's start): Test Print prints the label to this
  PC's item tag printer, with a thin frame on its edge to measure it.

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
  // What a mouse drag on the label is doing.
  TCanvasDrag = (cdNone, cdMove, cdResize);

  TfrmLabelDesigner = class(TForm)
    pnTop: TPanel;
    lblDesign: TLabel;
    cbDesign: TComboBox;
    btnNew: TButton;
    btnSave: TButton;
    btnDelete: TButton;
    btnTestPrint: TButton;
    btnAddSample: TButton;
    lblZoom: TLabel;
    cbZoom: TComboBox;
    pnFields: TPanel;
    lblFieldsHint: TLabel;
    lbFields: TListBox;
    lblCanvasHint: TLabel;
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
    gbElement: TGroupBox;
    lblSelected: TLabel;
    lblElemLeft: TLabel;
    edElemLeft: TEdit;
    lblElemLeftUnit: TLabel;
    lblElemTop: TLabel;
    edElemTop: TEdit;
    lblElemTopUnit: TLabel;
    lblElemWidth: TLabel;
    edElemWidth: TEdit;
    lblElemWidthUnit: TLabel;
    lblElemHeight: TLabel;
    edElemHeight: TEdit;
    lblElemHeightUnit: TLabel;
    btnRemove: TButton;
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
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure cbDesignChange(Sender: TObject);
    procedure btnNewClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnTestPrintClick(Sender: TObject);
    procedure btnAddSampleClick(Sender: TObject);
    procedure edNameExit(Sender: TObject);
    procedure edSizeExit(Sender: TObject);
    procedure edElementExit(Sender: TObject);
    procedure PropertyKeyPress(Sender: TObject; var Key: Char);
    procedure cbUnitsChange(Sender: TObject);
    procedure lbFieldsDblClick(Sender: TObject);
    procedure btnRemoveClick(Sender: TObject);
    procedure btnShowItemClick(Sender: TObject);
    procedure edItemKeyPress(Sender: TObject; var Key: Char);
    procedure cbZoomChange(Sender: TObject);
    procedure pbLabelPaint(Sender: TObject);
    procedure pbLabelMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer);
    procedure pbLabelMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure pbLabelMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer);
    procedure pbLabelDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState;
      var Accept: Boolean);
    procedure pbLabelDragDrop(Sender, Source: TObject; X, Y: Integer);
  private
    FStore: TLabelDesignStore;
    FEditor: TLabelDesignEditor;
    FDesigns: TArray<TLabelDesignInfo>;
    FFields: TArray<TLabelFieldInfo>;   // the field list, in lbFields' order
    FValues: TLabelValues;     // the item shown, or the sample values
    FItemText: string;         // what the status line says about FValues
    FItemCode: string;         // the item shown; '' = the sample values
    FZoom: Double;
    FUnit: TLabelUnit;
    // A mouse drag on the label.
    FDrag: TCanvasDrag;
    FDragHandle: TLabelHandle;         // cdResize: the handle held
    FDragMoved: Boolean;               // past the few pixels a click may wobble
    FDragStart: TPoint;
    FDragStartBounds: TLabelBounds;    // the element's box when the drag began
    procedure CMDialogKey(var Message: TCMDialogKey); message CM_DIALOGKEY;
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
    // typed values
    function ReadLength(AEdit: TEdit; const ACurrentMM: Double; out AMM: Double): Boolean;
    function ApplyName: Boolean;
    function ApplySize: Boolean;
    function ApplyElementBounds: Boolean;
    function ApplyPendingEdits: Boolean;
    procedure ShowProperties;
    procedure ShowSelection;
    // elements
    procedure AddFieldAt(AFieldIndex: Integer; const AXMM, AYMM: Double);
    procedure NudgeSelected(AKey: Word);
    procedure FitSelected;
    procedure StartDrag(ADrag: TCanvasDrag; X, Y: Integer);
    procedure UpdateCanvasCursor(const AScale: TLabelScale; X, Y: Integer);
    function CanvasHasFocus: Boolean;
    procedure FocusCanvas;
    function HitToleranceMM(const AScale: TLabelScale): Double;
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
  PawnDM, uPawnDialogs, uPrinting, uLabelItemData, uLabelRuler, uLabelPage, uLabelPrint;

const
  IniSection = 'LabelDesigner';                 // per-user settings
  IniKeyUnits = 'Units';
  DialogTitle = 'Label Designer';
  NewDesignBaseName = 'New label';

  RulerBandAt96 = 20;                           // ruler thickness
  RulerFontAt96 = 11;
  CanvasGapAt96 = 14;                           // grey space around the label
  HitToleranceAt96 = 3;                         // a click this close to an element hits it
  DragStartAt96 = 3;                            // the mouse must move this far to drag
  HandleSizeAt96 = 7;                           // resize handles

  HandleCursors: array[TLabelHandle] of TCursor = (
    crSizeNWSE, crSizeNESW, crSizeNWSE, crSizeNESW,   // corners
    crSizeNS, crSizeWE, crSizeNS, crSizeWE);         // sides

  ZoomFactors: array[0..3] of Double = (1, 2, 4, 8);
  DefaultZoomIndex = 2;                         // 400 %: tags are tiny
  SampleItemText = 'Sample values. Type an item number to see a real item.';

// What the Selected box calls an element.
function ElementCaption(AElement: TLabelElement): string;
begin
  if AElement.Kind = lekField then
    Result := LabelFieldCaption(AElement.FieldId)
  else
    Result := Format('Text "%s"', [AElement.Text]);
end;

{ ---- setup ---- }

procedure TfrmLabelDesigner.FormCreate(Sender: TObject);
var
  Info: TLabelFieldInfo;
begin
  FStore := TLabelDesignStore.Create(DM.ConnFB);
  FEditor := TLabelDesignEditor.Create;
  FEditor.OnChange := EditorChanged;
  FValues := CreateSampleLabelValues;
  FItemText := SampleItemText;

  FFields := LabelFields;
  for Info in FFields do
    lbFields.Items.Add(Info.Caption);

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

// Every change to the design, and to the selection, comes through here.
procedure TfrmLabelDesigner.EditorChanged(Sender: TObject);
begin
  ShowProperties;
  ShowSelection;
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

{ ---- printing ---- }

{ One label, with the values on screen, on this PC's item tag printer. The
  confirmation says what the printer offers and warns about what won't work
  (another paper size, parts it can't reach) before a label is used. }
procedure TfrmLabelDesigner.btnTestPrintClick(Sender: TObject);
var
  Target: TPrintTarget;
  Page: TLabelPage;
  Msg, Values, Warning: string;
  Warnings: TArray<string>;
begin
  if not FEditor.HasDesign or not ApplyPendingEdits then
    exit;
  if not GetPrintTarget(pdPriceTag, Target, Self) then
    exit;   // it said what to set up
  if not ReadLabelPage(Target.PrinterName, Page) then
    begin
      PawnWarn(Format('The printer "%s" is not installed on this PC.', [Target.PrinterName]),
               'Test Print', Self);
      exit;
    end;

  if FItemCode = '' then
    Values := 'the sample values'
  else
    Values := Format('item %s', [FItemCode]);
  Msg := Format('Print a test label of "%s" with %s on "%s"?'#13#10#13#10 +
                'It has a thin frame on the label''s edge: it should measure %s, ' +
                'with its top-left corner at the paper''s top-left corner.'#13#10#13#10 +
                'The printer: %s.',
                [FEditor.Design.Name, Values, Target.PrinterName,
                 LabelSizeText(FEditor.Design.WidthMM, FEditor.Design.HeightMM, FUnit),
                 DescribeLabelPage(Page, FUnit)]);
  Warnings := LabelFitWarnings(FEditor.Design, Page, FUnit);
  if Warnings <> nil then
    begin
      Msg := Msg + #13#10#13#10'Watch out:';
      for Warning in Warnings do
        Msg := Msg + #13#10'- ' + Warning;
    end;
  if not PawnConfirm(Msg, 'Test Print', Self) then
    exit;

  Screen.Cursor := crHourGlass;
  try
    PrintLabel(Target.PrinterName, FEditor.Design, FValues, True);
  finally
    Screen.Cursor := crDefault;
  end;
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

{ ---- typed values ---- }

{ Typed values reach the design when their box is left or Enter is pressed,
  and before any save. A bad value is refused with a message and the boxes go
  back to the design's values. }

{ A length typed in a box. An untouched box keeps the design's exact value:
  re-reading the rounded text would change it by a hair and mark the design
  changed. }
function TfrmLabelDesigner.ReadLength(AEdit: TEdit; const ACurrentMM: Double;
  out AMM: Double): Boolean;
begin
  AMM := ACurrentMM;
  Result := (AEdit.Text = FormatLength(ACurrentMM, FUnit)) or
            TryParseLength(AEdit.Text, FUnit, AMM);
end;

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

{ The Selected box: the element's position and size. Untouched boxes are
  not checked at all: an element left partly off the label (the label was
  made smaller) must not block saving or switching designs. }
function TfrmLabelDesigner.ApplyElementBounds: Boolean;
var
  Elem: TLabelElement;
  B: TLabelBounds;
begin
  Result := True;
  Elem := FEditor.Selected;
  if Elem = nil then
    exit;
  if (edElemLeft.Text = FormatLength(Elem.LeftMM, FUnit)) and
     (edElemTop.Text = FormatLength(Elem.TopMM, FUnit)) and
     (edElemWidth.Text = FormatLength(Elem.WidthMM, FUnit)) and
     (edElemHeight.Text = FormatLength(Elem.HeightMM, FUnit)) then
    exit;
  if not ReadLength(edElemLeft, Elem.LeftMM, B.LeftMM) or
     not ReadLength(edElemTop, Elem.TopMM, B.TopMM) or
     not ReadLength(edElemWidth, Elem.WidthMM, B.WidthMM) or
     not ReadLength(edElemHeight, Elem.HeightMM, B.HeightMM) then
    begin
      PawnWarn(Format('Type the position and size as numbers of %s, for example %s.',
                      [LabelUnitAbbr[FUnit], FormatLength(SampleTagHeightMM, FUnit)]),
               DialogTitle, Self);
      ShowSelection;
      exit(False);
    end;
  try
    FEditor.SetSelectedBounds(B);
  except
    on E: ELabelDesignError do
      begin
        PawnWarn(E.Message, DialogTitle, Self);
        ShowSelection;
        Result := False;
      end;
  end;
end;

function TfrmLabelDesigner.ApplyPendingEdits: Boolean;
begin
  Result := ApplyName and ApplySize and ApplyElementBounds;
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

procedure TfrmLabelDesigner.edElementExit(Sender: TObject);
begin
  if FEditor <> nil then
    ApplyElementBounds;
end;

// Enter in a typed box applies the value.
procedure TfrmLabelDesigner.PropertyKeyPress(Sender: TObject; var Key: Char);
begin
  if Key <> #13 then
    exit;
  Key := #0;
  if Sender = edName then
    ApplyName
  else if (Sender = edWidth) or (Sender = edHeight) then
    ApplySize
  else
    ApplyElementBounds;
  (Sender as TEdit).SelectAll;
end;

procedure TfrmLabelDesigner.cbUnitsChange(Sender: TObject);
begin
  if cbUnits.ItemIndex < 0 then
    exit;
  FUnit := TLabelUnit(cbUnits.ItemIndex);
  DM.RegIniFile.WriteString(IniSection, IniKeyUnits, LabelUnitAbbr[FUnit]);
  ShowProperties;
  ShowSelection;
  UpdateCanvas;
end;

procedure TfrmLabelDesigner.ShowProperties;
var
  Has: Boolean;
  UnitLabel: TLabel;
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
  for UnitLabel in [lblWidthUnit, lblHeightUnit, lblElemLeftUnit, lblElemTopUnit,
                    lblElemWidthUnit, lblElemHeightUnit] do
    UnitLabel.Caption := LabelUnitAbbr[FUnit];
end;

procedure TfrmLabelDesigner.ShowSelection;
var
  Elem: TLabelElement;
  Edit: TEdit;
begin
  Elem := FEditor.Selected;
  for Edit in [edElemLeft, edElemTop, edElemWidth, edElemHeight] do
    Edit.Enabled := Elem <> nil;
  btnRemove.Enabled := Elem <> nil;
  if Elem = nil then
    begin
      lblSelected.Caption := 'Nothing selected';
      for Edit in [edElemLeft, edElemTop, edElemWidth, edElemHeight] do
        Edit.Text := '';
    end
  else
    begin
      lblSelected.Caption := ElementCaption(Elem);
      edElemLeft.Text := FormatLength(Elem.LeftMM, FUnit);
      edElemTop.Text := FormatLength(Elem.TopMM, FUnit);
      edElemWidth.Text := FormatLength(Elem.WidthMM, FUnit);
      edElemHeight.Text := FormatLength(Elem.HeightMM, FUnit);
    end;
end;

{ ---- elements ---- }

// A new field is sized to its sample value in the default font.
procedure TfrmLabelDesigner.AddFieldAt(AFieldIndex: Integer; const AXMM, AYMM: Double);
var
  Info: TLabelFieldInfo;
  TextW, TextH: Double;
begin
  if not FEditor.HasDesign or (AFieldIndex < 0) or (AFieldIndex > High(FFields)) then
    exit;
  Info := FFields[AFieldIndex];
  MeasureLabelText(DefaultLabelFontName, DefaultLabelFontSize, False, Info.Sample, TextW, TextH);
  FEditor.AddField(Info.Id, AXMM, AYMM, TextW, TextH);
  FocusCanvas;   // so the arrow keys move it straight away
end;

// Double-click: the field goes in the middle of the label.
procedure TfrmLabelDesigner.lbFieldsDblClick(Sender: TObject);
begin
  if FEditor.HasDesign then
    AddFieldAt(lbFields.ItemIndex, FEditor.Design.WidthMM / 2, FEditor.Design.HeightMM / 2);
end;

procedure TfrmLabelDesigner.pbLabelDragOver(Sender, Source: TObject; X, Y: Integer;
  State: TDragState; var Accept: Boolean);
begin
  Accept := (Source = lbFields) and FEditor.HasDesign and (lbFields.ItemIndex >= 0);
end;

// Dropped: the field is centred where it was let go.
procedure TfrmLabelDesigner.pbLabelDragDrop(Sender, Source: TObject; X, Y: Integer);
var
  Scale: TLabelScale;
begin
  if Source <> lbFields then
    exit;
  Scale := CanvasScale;
  AddFieldAt(lbFields.ItemIndex, Scale.ToMMX(X), Scale.ToMMY(Y));
end;

procedure TfrmLabelDesigner.btnRemoveClick(Sender: TObject);
begin
  FEditor.DeleteSelected;
end;

function TfrmLabelDesigner.HitToleranceMM(const AScale: TLabelScale): Double;
begin
  Result := ScreenPx(HitToleranceAt96) / AScale.PixelsPerMM;
end;

procedure TfrmLabelDesigner.StartDrag(ADrag: TCanvasDrag; X, Y: Integer);
begin
  FDrag := ADrag;
  FDragMoved := False;
  FDragStart := Point(X, Y);
  FDragStartBounds := FEditor.Selected.Bounds;
end;

{ A click on a handle of the selected element starts resizing it; anywhere
  else it selects the element under the mouse (or nothing) and may start
  moving it. A double-click on an element or its handles fits its box to its
  text (the first click has already selected it). }
procedure TfrmLabelDesigner.pbLabelMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Scale: TLabelScale;
  Handle: TLabelHandle;
  OnHandle: Boolean;
begin
  FocusCanvas;
  FDrag := cdNone;
  if (Button <> mbLeft) or not FEditor.HasDesign then
    exit;
  Scale := CanvasScale;
  OnHandle := (FEditor.Selected <> nil) and
              HandleAt(Scale, FEditor.Selected, Point(X, Y), ScreenPx(HandleSizeAt96), Handle);
  if not OnHandle then
    FEditor.Select(FEditor.ElementAt(Scale.ToMMX(X), Scale.ToMMY(Y), HitToleranceMM(Scale)));
  if FEditor.Selected = nil then
    exit;

  if ssDouble in Shift then
    FitSelected
  else if OnHandle then
    begin
      FDragHandle := Handle;
      StartDrag(cdResize, X, Y);
    end
  else
    StartDrag(cdMove, X, Y);
end;

// The box fits the element's sample text in its own font, as when it was added.
procedure TfrmLabelDesigner.FitSelected;
var
  Elem: TLabelElement;
  TextW, TextH: Double;
begin
  Elem := FEditor.Selected;
  if Elem = nil then
    exit;
  MeasureLabelText(Elem.FontName, Elem.FontSize, Elem.Bold, ElementSampleText(Elem), TextW, TextH);
  FEditor.FitSelectedToText(TextW, TextH);
end;

{ A drag moves the element, or the sides its handle holds, by whole grid
  steps from where they were, so a click that wobbles a pixel, or a drag back
  to the start, changes nothing. }
procedure TfrmLabelDesigner.pbLabelMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  Scale: TLabelScale;
  DX, DY: Double;
begin
  // The button was let go where we didn't see it (a message box, say).
  if (FDrag <> cdNone) and not (ssLeft in Shift) then
    FDrag := cdNone;

  Scale := CanvasScale;
  if FDrag = cdNone then
    begin
      UpdateCanvasCursor(Scale, X, Y);
      exit;
    end;

  if not FDragMoved and (Abs(X - FDragStart.X) < ScreenPx(DragStartAt96)) and
     (Abs(Y - FDragStart.Y) < ScreenPx(DragStartAt96)) then
    exit;
  FDragMoved := True;
  DX := SnapToGrid((X - FDragStart.X) / Scale.PixelsPerMM);
  DY := SnapToGrid((Y - FDragStart.Y) / Scale.PixelsPerMM);
  if FDrag = cdMove then
    FEditor.MoveSelectedTo(FDragStartBounds.LeftMM + DX, FDragStartBounds.TopMM + DY)
  else
    FEditor.ResizeSelected(FDragStartBounds, LabelHandleEdges[FDragHandle], DX, DY);
end;

procedure TfrmLabelDesigner.pbLabelMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
    FDrag := cdNone;
end;

// The cursor tells what a drag from here would do.
procedure TfrmLabelDesigner.UpdateCanvasCursor(const AScale: TLabelScale; X, Y: Integer);
var
  Handle: TLabelHandle;
begin
  if not FEditor.HasDesign then
    pbLabel.Cursor := crDefault
  else if (FEditor.Selected <> nil) and
          HandleAt(AScale, FEditor.Selected, Point(X, Y), ScreenPx(HandleSizeAt96), Handle) then
    pbLabel.Cursor := HandleCursors[Handle]
  else if FEditor.ElementAt(AScale.ToMMX(X), AScale.ToMMY(Y), HitToleranceMM(AScale)) >= 0 then
    pbLabel.Cursor := crSizeAll
  else
    pbLabel.Cursor := crDefault;
end;

procedure TfrmLabelDesigner.NudgeSelected(AKey: Word);
var
  Step: Double;
begin
  if GetKeyState(VK_SHIFT) < 0 then
    Step := LabelBigNudgeMM
  else
    Step := LabelNudgeMM;
  case AKey of
    VK_LEFT:  FEditor.MoveSelectedBy(-Step, 0);
    VK_RIGHT: FEditor.MoveSelectedBy(Step, 0);
    VK_UP:    FEditor.MoveSelectedBy(0, -Step);
    VK_DOWN:  FEditor.MoveSelectedBy(0, Step);
  end;
end;

{ The arrow keys normally move the focus between controls (the form gets them
  as dialog keys before any KeyDown). While the label has the focus they move
  the selected element instead. }
procedure TfrmLabelDesigner.CMDialogKey(var Message: TCMDialogKey);
begin
  if CanvasHasFocus and
     ((Message.CharCode = VK_LEFT) or (Message.CharCode = VK_RIGHT) or
      (Message.CharCode = VK_UP) or (Message.CharCode = VK_DOWN)) then
    begin
      NudgeSelected(Message.CharCode);
      Message.Result := 1;
    end
  else
    inherited;
end;

// KeyPreview is on: Delete removes the selected element while the label has
// the focus (in a box it deletes text, as usual).
procedure TfrmLabelDesigner.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_DELETE) and CanvasHasFocus then
    begin
      FEditor.DeleteSelected;
      Key := 0;
    end;
end;

function TfrmLabelDesigner.CanvasHasFocus: Boolean;
begin
  Result := ActiveControl = sbCanvas;
end;

// Leaving a box this way applies what was typed in it (its OnExit).
procedure TfrmLabelDesigner.FocusCanvas;
begin
  if not CanvasHasFocus and sbCanvas.CanFocus then
    sbCanvas.SetFocus;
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
      FItemCode := '';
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
  FItemCode := Code;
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
  btnTestPrint.Enabled := FEditor.HasDesign;
  lbFields.Enabled := FEditor.HasDesign;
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

// Only the size changes: the paint box's place is the scroll position.
procedure TfrmLabelDesigner.UpdateCanvas;
var
  R: TRect;
begin
  if not FEditor.HasDesign then
    pbLabel.SetBounds(pbLabel.Left, pbLabel.Top, 1, 1)
  else
    begin
      R := LabelRect(CanvasScale, FEditor.Design);
      pbLabel.SetBounds(pbLabel.Left, pbLabel.Top,
                        R.Right + ScreenPx(CanvasGapAt96), R.Bottom + ScreenPx(CanvasGapAt96));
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
  DrawLabel(pbLabel.Canvas, FEditor.Design, FValues, Scale,
            [ldoLabelOutline, ldoElementFrames, ldoEmptyFieldNames]);
  if FEditor.Selected <> nil then
    DrawSelection(pbLabel.Canvas, Scale, FEditor.Selected, ScreenPx(HandleSizeAt96));
end;

end.
