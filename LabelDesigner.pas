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
  Step 2d: the bar above the label sets the selected element's font, size,
  bold and alignment; "Fixed text" at the top of the field list adds text
  the store types, in the Selected box.
  Step 2e: "Item barcode" in the field list (Code 128 of the item number).
  Step 2f: Turn in the Selected box; "No-print zone" in the field list.
  Step 2g: Copy and Set as Default; the default design is marked in the list
  and opens first.

  The screen holds no label logic of its own:
    - uLabelEditor owns the design being edited and makes every change;
    - uLabelDesignStore saves and loads designs; uLabelItemData reads items;
    - uLabelRender draws the label (the same code will print it) and
      uLabelRuler the rulers. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Buttons,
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
    btnCopy: TButton;
    btnSave: TButton;
    btnDelete: TButton;
    btnDefault: TButton;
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
    lblElemText: TLabel;
    edElemText: TEdit;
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
    lblTurn: TLabel;
    cbTurn: TComboBox;
    btnRemove: TButton;
    gbItem: TGroupBox;
    lblItem: TLabel;
    edItem: TEdit;
    btnShowItem: TButton;
    pnBottom: TPanel;
    lblStatus: TLabel;
    btnClose: TButton;
    pnCenter: TPanel;
    pnFormat: TPanel;
    lblFont: TLabel;
    cbFont: TComboBox;
    lblSize: TLabel;
    cbSize: TComboBox;
    btnBold: TSpeedButton;
    lblAlign: TLabel;
    btnAlignLeft: TSpeedButton;
    btnAlignCenter: TSpeedButton;
    btnAlignRight: TSpeedButton;
    sbCanvas: TScrollBox;
    pbLabel: TPaintBox;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure cbDesignChange(Sender: TObject);
    procedure btnNewClick(Sender: TObject);
    procedure btnCopyClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnDefaultClick(Sender: TObject);
    procedure btnTestPrintClick(Sender: TObject);
    procedure btnAddSampleClick(Sender: TObject);
    procedure edNameExit(Sender: TObject);
    procedure edSizeExit(Sender: TObject);
    procedure edElementExit(Sender: TObject);
    procedure edTextExit(Sender: TObject);
    procedure PropertyKeyPress(Sender: TObject; var Key: Char);
    procedure FormatSelect(Sender: TObject);
    procedure FormatEnter(Sender: TObject);
    procedure FormatExit(Sender: TObject);
    procedure FormatKeyPress(Sender: TObject; var Key: Char);
    procedure cbFontKeyPress(Sender: TObject; var Key: Char);
    procedure btnBoldClick(Sender: TObject);
    procedure AlignClick(Sender: TObject);
    procedure cbUnitsChange(Sender: TObject);
    procedure lbFieldsDblClick(Sender: TObject);
    procedure btnRemoveClick(Sender: TObject);
    procedure cbTurnSelect(Sender: TObject);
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
    FDefaultNo: Integer;                // the store's default design; 0 = none
    FFields: TArray<TLabelFieldInfo>;   // lbFields shows "Fixed text", "Item barcode", then these in order
    FBarDpi: Double;                    // barcodes show as this PC's tag printer prints them
    FFontNames: TArray<string>;         // the fonts on this PC (cbFont's list)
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
    procedure ReadDesignList;
    procedure ShowDesignList;
    procedure FillDesignList;
    procedure SyncDesignList;
    procedure LoadDesignList(ASelectNo: Integer);
    function DesignIndex(ADesignNo: Integer): Integer;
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
    function ApplyText: Boolean;
    function ApplyFont: Boolean;
    function ApplyPendingEdits: Boolean;
    function FindFontName(const AText: string; out AName: string): Boolean;
    procedure ShowProperties;
    procedure ShowSelection;
    // elements
    procedure AddListItemAt(AListIndex: Integer; const AXMM, AYMM: Double);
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
  System.Math, System.StrUtils, PawnDM, uPawnDialogs, uPrinting, uLabelItemData, uLabelRuler, uLabelPage,
  uLabelPrint, uLabelBarcode;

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

  // The field list: fixed text (starting as NewTextDefault), the barcode,
  // a no-print zone, then the item fields.
  FixedTextIndex = 0;
  BarcodeIndex = 1;
  ZoneIndex = 2;
  FirstFieldIndex = 3;
  NewTextDefault = 'Text';
  // A new barcode's box: bars of about this width (in whole dots of the
  // tag printer), and this tall.
  NewBarcodeBarMM = 0.25;
  NewBarcodeHeightMM = 5;
  // A new no-print zone: a strip this wide, as tall as the label (a tag's
  // tail, say).
  NewZoneWidthMM = 10;

{ The dots per inch barcodes are shown with: this PC's item tag printer's,
  or a common tag printer's when it has none, it is not installed, or its
  driver fails (only the preview depends on it: designing must still work). }
function TagPrinterDpi: Double;
var
  Page: TLabelPage;
begin
  Result := CommonTagPrinterDpi;
  if (AppPrinterSettings.TagPrinter = '') or not PrinterInstalled(AppPrinterSettings.TagPrinter) then
    exit;
  try
    if ReadLabelPage(AppPrinterSettings.TagPrinter, Page) and (Page.DpiX > 0) then
      Result := Page.DpiX;
  except
    on Exception do
      Result := CommonTagPrinterDpi;
  end;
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
  lbFields.Items.Add(LabelFixedTextCaption);
  lbFields.Items.Add(LabelBarcodeCaption);
  lbFields.Items.Add(LabelZoneCaption);
  for Info in FFields do
    lbFields.Items.Add(Info.Caption);
  FFontNames := LabelFontNames;
  cbFont.Items.AddStrings(FFontNames);
  FBarDpi := TagPrinterDpi;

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

// The designs and the default, from the database.
procedure TfrmLabelDesigner.ReadDesignList;
begin
  FDesigns := FStore.List;
  FDefaultNo := FStore.DefaultDesignNo;
end;

// The list as read, the default marked, the open design selected.
procedure TfrmLabelDesigner.ShowDesignList;
var
  Info: TLabelDesignInfo;
begin
  cbDesign.Items.BeginUpdate;
  try
    cbDesign.Items.Clear;
    for Info in FDesigns do
      if Info.DesignNo = FDefaultNo then
        cbDesign.Items.Add(Info.Name + ' (default)')
      else
        cbDesign.Items.Add(Info.Name);
  finally
    cbDesign.Items.EndUpdate;
  end;
  SyncDesignList;
  UpdateButtons;
end;

procedure TfrmLabelDesigner.FillDesignList;
begin
  ReadDesignList;
  ShowDesignList;
end;

// Selects the open design in the list.
procedure TfrmLabelDesigner.SyncDesignList;
begin
  if FEditor.HasDesign then
    cbDesign.ItemIndex := DesignIndex(FEditor.DesignNo)
  else
    cbDesign.ItemIndex := -1;
end;

// Where the design is in FDesigns (and the list), or -1.
function TfrmLabelDesigner.DesignIndex(ADesignNo: Integer): Integer;
var
  i: Integer;
begin
  for i := 0 to High(FDesigns) do
    if FDesigns[i].DesignNo = ADesignNo then
      exit(i);
  Result := -1;
end;

// Fills the list and opens ASelectNo, or the default design, or the first,
// or none.
procedure TfrmLabelDesigner.LoadDesignList(ASelectNo: Integer);
var
  OpenNo: Integer;
begin
  ReadDesignList;
  if DesignIndex(ASelectNo) >= 0 then
    OpenNo := ASelectNo
  else if DesignIndex(FDefaultNo) >= 0 then
    OpenNo := FDefaultNo
  else if Length(FDesigns) > 0 then
    OpenNo := FDesigns[0].DesignNo
  else
    OpenNo := 0;

  if OpenNo = 0 then
    FEditor.Close
  else
    OpenDesign(OpenNo);
  ShowDesignList;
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

{ A copy of the open design as it is saved (changes not saved yet are saved
  first, or left out, as the store answers), named "<name> copy"; the copy is
  opened with its name selected, for the store to type a new one. }
procedure TfrmLabelDesigner.btnCopyClick(Sender: TObject);
var
  SourceNo, CopyNo, i: Integer;
  SourceName: string;
begin
  if not FEditor.HasDesign or (FEditor.DesignNo = 0) or not ConfirmLeaveDesign then
    exit;
  SourceNo := FEditor.DesignNo;
  SourceName := FEditor.Design.Name;
  ReadDesignList;
  i := DesignIndex(SourceNo);
  if i >= 0 then
    SourceName := FDesigns[i].Name;   // the saved name, if a new one was left unsaved
  try
    CopyNo := FStore.CopyDesign(SourceNo,
                                CopyDesignName(SourceName, DesignNames, LabelDesignNameMaxLength));
  except
    on E: ELabelDesignError do
      begin
        PawnWarn(E.Message, DialogTitle, Self);
        exit;
      end;
  end;
  LoadDesignList(CopyNo);
  edName.SetFocus;
  edName.SelectAll;
end;

// The open design becomes the store's default (its tags print with it
// unless the clerk picks another). Unsaved changes stay as they are.
procedure TfrmLabelDesigner.btnDefaultClick(Sender: TObject);
begin
  if not FEditor.HasDesign or (FEditor.DesignNo = 0) then
    exit;
  FStore.SetDefaultDesignNo(FEditor.DesignNo);
  FillDesignList;
end;

procedure TfrmLabelDesigner.btnDeleteClick(Sender: TObject);
var
  Msg: string;
begin
  if not FEditor.HasDesign then
    exit;
  Msg := Format('Delete the label design "%s"?', [FEditor.Design.Name]);
  if (FEditor.DesignNo <> 0) and (FEditor.DesignNo = FDefaultNo) then
    Msg := Msg + ' It is the default design: there will be no default until you set another.';
  if not PawnConfirm(Msg + ' This can''t be undone.', DialogTitle, Self) then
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
  Warnings := LabelFitWarnings(FEditor.Design, Page, FUnit) +
              MissingFontWarnings(FEditor.Design, LabelFontInstalled);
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

// A fixed text's text. Its box grows if the new text needs more room.
function TfrmLabelDesigner.ApplyText: Boolean;
var
  Elem: TLabelElement;
  TextW, TextH: Double;
begin
  Result := True;
  Elem := FEditor.Selected;
  if (Elem = nil) or (Elem.Kind <> lekText) or (edElemText.Text = Elem.Text) then
    exit;
  MeasureLabelText(Elem.FontName, Elem.FontSize, Elem.Bold, Trim(edElemText.Text), TextW, TextH);
  try
    FEditor.SetSelectedText(edElemText.Text, TextW, TextH);
  except
    on E: ELabelDesignError do
      begin
        PawnWarn(E.Message, DialogTitle, Self);
        ShowSelection;
        Result := False;
      end;
  end;
end;

{ The bar above the label: font, size and bold together. The box grows if
  the text needs more room in the new font. A design made on another PC may
  use a font this PC hasn't got: it is kept until another is picked. }
function TfrmLabelDesigner.ApplyFont: Boolean;
var
  Elem: TLabelElement;
  FontName: string;
  Size, TextW, TextH: Double;
begin
  Result := True;
  Elem := FEditor.Selected;
  if (Elem = nil) or not Elem.HasFont then   // a barcode or a zone has no font
    exit;

  if not FindFontName(cbFont.Text, FontName) then
    if SameText(Trim(cbFont.Text), Elem.FontName) then
      FontName := Elem.FontName
    else
      begin
        PawnWarn(Format('There is no font "%s" on this PC. Pick one from the list.',
                        [Trim(cbFont.Text)]), DialogTitle, Self);
        ShowSelection;
        exit(False);
      end;

  if cbSize.Text = FormatFontSize(Elem.FontSize) then
    Size := Elem.FontSize
  else if not TryParseFontSize(cbSize.Text, Size) then
    begin
      PawnWarn('Type the font size as a number of points, for example 8 or 7.5.', DialogTitle, Self);
      ShowSelection;
      exit(False);
    end;

  // Measured within the allowed sizes: the editor refuses the rest with the
  // reason, and a size like 1e30 can't be measured at all.
  MeasureLabelText(FontName, EnsureRange(Size, LabelMinFontSize, LabelMaxFontSize), btnBold.Down,
                   ElementSampleText(Elem), TextW, TextH);
  try
    FEditor.SetSelectedFont(FontName, Size, btnBold.Down, TextW, TextH);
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
  Result := ApplyName and ApplySize and ApplyElementBounds and ApplyText and ApplyFont;
end;

// A font on this PC, by its name typed in any case.
function TfrmLabelDesigner.FindFontName(const AText: string; out AName: string): Boolean;
var
  S: string;
begin
  for S in FFontNames do
    if SameText(S, Trim(AText)) then
      begin
        AName := S;
        exit(True);
      end;
  Result := False;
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

procedure TfrmLabelDesigner.edTextExit(Sender: TObject);
begin
  if FEditor <> nil then
    ApplyText;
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
  else if Sender = edElemText then
    ApplyText
  else
    ApplyElementBounds;
  (Sender as TEdit).SelectAll;
end;

// A font or size picked from a list applies at once.
procedure TfrmLabelDesigner.FormatSelect(Sender: TObject);
begin
  ApplyFont;
end;

procedure TfrmLabelDesigner.FormatExit(Sender: TObject);
begin
  if FEditor <> nil then
    ApplyFont;
end;

// Entering the Font or Size box selects its value, so what is typed
// replaces it.
procedure TfrmLabelDesigner.FormatEnter(Sender: TObject);
begin
  // Posted: when a click brought the focus, the click places the caret
  // after this runs.
  PostMessage((Sender as TComboBox).Handle, CB_SETEDITSEL, 0, MakeLParam(0, $FFFF));
end;

procedure TfrmLabelDesigner.FormatKeyPress(Sender: TObject; var Key: Char);
begin
  if Key <> #13 then
    exit;
  Key := #0;
  ApplyFont;
  (Sender as TComboBox).SelectAll;
end;

{ Typing in the Font box completes the name: what was typed, counted from
  the start of the name, followed by the rest of the first font that begins
  with it, selected, so the next key goes on narrowing it down. Nothing is
  applied until Enter, leaving the box, or a pick from the list.
  The VCL's own AutoComplete is off: it added the key to the end of the
  whole text whatever the caret ("Tahoma" + "a"), and applied each
  completion as a pick (OnSelect). }
procedure TfrmLabelDesigner.cbFontKeyPress(Sender: TObject; var Key: Char);
var
  Typed: string;
  i, Found: Integer;
begin
  if Key = #13 then
    begin
      FormatKeyPress(Sender, Key);
      exit;
    end;
  if Key < ' ' then
    exit;   // Backspace, Ctrl+V, ...: ordinary editing

  // Before the caret, or before the selection (the completed part).
  Typed := Copy(cbFont.Text, 1, cbFont.SelStart) + Key;
  Key := #0;
  Found := -1;
  for i := 0 to cbFont.Items.Count - 1 do
    if StartsText(Typed, cbFont.Items[i]) then
      begin
        Found := i;
        break;
      end;

  if Found >= 0 then
    begin
      // Highlighted in the list if it is open, and the name shown in its own
      // case. Set in code: no OnSelect. (ItemIndex alone does nothing when
      // the index is unchanged but the text was edited.)
      cbFont.ItemIndex := Found;
      cbFont.Text := cbFont.Items[Found];
      cbFont.SelStart := Length(Typed);
      cbFont.SelLength := Length(cbFont.Text) - Length(Typed);
    end
  else
    begin
      cbFont.ItemIndex := -1;
      cbFont.Text := Typed;        // no such font: Enter will say so
      cbFont.SelStart := Length(Typed);
    end;
end;

{ The bar's buttons take no focus, so a value typed in a box (its OnExit)
  hasn't been applied yet: it is applied first. Applying it redraws the bar
  from the element, so the button's new state is noted before. }
procedure TfrmLabelDesigner.btnBoldClick(Sender: TObject);
var
  Bold: Boolean;
begin
  Bold := btnBold.Down;
  if ApplyPendingEdits then
    begin
      btnBold.Down := Bold;
      ApplyFont;
    end;
  ShowSelection;
end;

procedure TfrmLabelDesigner.AlignClick(Sender: TObject);
var
  Align: TLabelTextAlign;
begin
  if Sender = btnAlignCenter then
    Align := ltaCenter
  else if Sender = btnAlignRight then
    Align := ltaRight
  else
    Align := ltaLeft;
  if ApplyPendingEdits then
    FEditor.SetSelectedAlign(Align);
  ShowSelection;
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

// The Selected box and the bar above the label show the selected element.
procedure TfrmLabelDesigner.ShowSelection;
var
  Elem: TLabelElement;
  Edit: TEdit;
  Control: TControl;
  Has, HasFont: Boolean;
begin
  Elem := FEditor.Selected;
  Has := Elem <> nil;
  HasFont := Has and Elem.HasFont;
  for Control in TArray<TControl>.Create(edElemLeft, edElemTop, edElemWidth, edElemHeight,
                                         btnRemove) do
    Control.Enabled := Has;
  cbTurn.Enabled := Has and (Elem.Kind <> lekZone);   // a zone is not turned
  for Control in TArray<TControl>.Create(cbFont, cbSize, btnBold, btnAlignLeft, btnAlignCenter,
                                         btnAlignRight) do
    Control.Enabled := HasFont;
  edElemText.Enabled := Has and (Elem.Kind = lekText);
  if not Has then
    begin
      lblSelected.Caption := 'Nothing selected';
      for Edit in [edElemText, edElemLeft, edElemTop, edElemWidth, edElemHeight] do
        Edit.Text := '';
      cbFont.Text := '';
      cbSize.Text := '';
      btnBold.Down := False;
      btnAlignLeft.Down := True;
      cbTurn.ItemIndex := -1;
      exit;
    end;

  lblSelected.Caption := ElementCaption(Elem);
  if cbTurn.Enabled then
    cbTurn.ItemIndex := Ord(Elem.Rotation)
  else
    cbTurn.ItemIndex := -1;
  if Elem.Kind = lekText then
    edElemText.Text := Elem.Text
  else
    edElemText.Text := '';
  edElemLeft.Text := FormatLength(Elem.LeftMM, FUnit);
  edElemTop.Text := FormatLength(Elem.TopMM, FUnit);
  edElemWidth.Text := FormatLength(Elem.WidthMM, FUnit);
  edElemHeight.Text := FormatLength(Elem.HeightMM, FUnit);
  if not HasFont then
    begin
      // A barcode (always centred) or a zone: no font.
      cbFont.Text := '';
      cbSize.Text := '';
      btnBold.Down := False;
      btnAlignCenter.Down := True;
      exit;
    end;
  cbFont.Text := Elem.FontName;
  cbSize.Text := FormatFontSize(Elem.FontSize);
  btnBold.Down := Elem.Bold;
  case Elem.Align of
    ltaCenter: btnAlignCenter.Down := True;
    ltaRight:  btnAlignRight.Down := True;
  else
    btnAlignLeft.Down := True;
  end;
end;

{ ---- elements ---- }

{ The field list's entry AListIndex goes on the label, centred on the point.
  A field is sized to its sample value in the default font, and the arrow
  keys move it straight away. Fixed text starts as "Text", selected in the
  Text box for the store to type over. A barcode is sized for the sample
  item number in bars of about NewBarcodeBarMM. A no-print zone is a strip
  NewZoneWidthMM wide, the label's height. }
procedure TfrmLabelDesigner.AddListItemAt(AListIndex: Integer; const AXMM, AYMM: Double);
var
  Info: TLabelFieldInfo;
  TextW, TextH: Double;
  Modules: TBarcodeModules;
  Dots: Integer;
begin
  if not FEditor.HasDesign or (AListIndex < 0) or (AListIndex >= FirstFieldIndex + Length(FFields)) then
    exit;
  case AListIndex of
    FixedTextIndex:
      begin
        MeasureLabelText(DefaultLabelFontName, DefaultLabelFontSize, False, NewTextDefault, TextW, TextH);
        FEditor.AddText(NewTextDefault, AXMM, AYMM, TextW, TextH);
        edElemText.SetFocus;
        edElemText.SelectAll;
      end;
    BarcodeIndex:
      begin
        FindLabelField(LabelFieldItemNumber, Info);
        Code128Modules(Info.Sample, Modules);
        Dots := Max(1, Round(NewBarcodeBarMM * FBarDpi / MMPerInch));
        FEditor.AddBarcode(AXMM, AYMM, BarcodeWidthMM(Length(Modules), Dots, FBarDpi),
                           NewBarcodeHeightMM);
        FocusCanvas;
      end;
    ZoneIndex:
      begin
        FEditor.AddZone(AXMM, AYMM, NewZoneWidthMM, FEditor.Design.HeightMM);
        FocusCanvas;
      end;
  else
    Info := FFields[AListIndex - FirstFieldIndex];
    MeasureLabelText(DefaultLabelFontName, DefaultLabelFontSize, False, Info.Sample, TextW, TextH);
    FEditor.AddField(Info.Id, AXMM, AYMM, TextW, TextH);
    FocusCanvas;
  end;
end;

// Double-click: it goes in the middle of the label.
procedure TfrmLabelDesigner.lbFieldsDblClick(Sender: TObject);
begin
  if FEditor.HasDesign then
    AddListItemAt(lbFields.ItemIndex, FEditor.Design.WidthMM / 2, FEditor.Design.HeightMM / 2);
end;

procedure TfrmLabelDesigner.pbLabelDragOver(Sender, Source: TObject; X, Y: Integer;
  State: TDragState; var Accept: Boolean);
begin
  Accept := (Source = lbFields) and FEditor.HasDesign and (lbFields.ItemIndex >= 0);
end;

// Dropped: it is centred where it was let go.
procedure TfrmLabelDesigner.pbLabelDragDrop(Sender, Source: TObject; X, Y: Integer);
var
  Scale: TLabelScale;
begin
  if Source <> lbFields then
    exit;
  Scale := CanvasScale;
  AddListItemAt(lbFields.ItemIndex, Scale.ToMMX(X), Scale.ToMMY(Y));
end;

procedure TfrmLabelDesigner.btnRemoveClick(Sender: TObject);
begin
  FEditor.DeleteSelected;
end;

// The Turn list's entries are the rotations in order: 0, 90, 180, 270.
procedure TfrmLabelDesigner.cbTurnSelect(Sender: TObject);
begin
  if (cbTurn.ItemIndex >= 0) and ApplyPendingEdits then
    FEditor.SetSelectedRotation(TLabelRotation(cbTurn.ItemIndex));
  ShowSelection;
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

// The box fits the element's sample text in its own font, as when it was
// added. A barcode or a zone keeps its box.
procedure TfrmLabelDesigner.FitSelected;
var
  Elem: TLabelElement;
  TextW, TextH: Double;
begin
  Elem := FEditor.Selected;
  if (Elem = nil) or not Elem.HasFont then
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
  btnCopy.Enabled := FEditor.HasDesign and (FEditor.DesignNo <> 0);
  btnDelete.Enabled := FEditor.HasDesign;
  btnDefault.Enabled := FEditor.HasDesign and (FEditor.DesignNo <> 0) and
                        (FEditor.DesignNo <> FDefaultNo);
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
// Barcodes as the tag printer will print them.
function TfrmLabelDesigner.CanvasScale: TLabelScale;
var
  Origin: Integer;
begin
  Origin := ScreenPx(RulerBandAt96 + CanvasGapAt96);
  Result := LabelScale(CurrentPPI, FZoom, Point(Origin, Origin), FBarDpi);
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
            [ldoLabelOutline, ldoElementFrames, ldoHints, ldoZones]);
  if FEditor.Selected <> nil then
    DrawSelection(pbLabel.Canvas, Scale, FEditor.Selected, ScreenPx(HandleSizeAt96));
end;

end.
