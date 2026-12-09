unit LabelDesigner;

{ Price tags: the Label Designer screen (Docs/PriceTags_Plan.md).

  Step 1 shows a design: pick a saved design, type an item number and see the
  tag drawn at 100 % to 800 %. Step 2 adds editing to this same screen.

  The screen holds no label logic of its own: designs come from
  uLabelDesignStore, item values from uLabelItemData, and the drawing from
  uLabelRender, the same code that will print. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls,
  uLabelDesign, uLabelFields, uLabelDesignStore, uLabelRender;

type
  TfrmLabelDesigner = class(TForm)
    pnTop: TPanel;
    lblDesign: TLabel;
    cbDesign: TComboBox;
    btnAddSample: TButton;
    lblItem: TLabel;
    edItem: TEdit;
    btnShowItem: TButton;
    lblZoom: TLabel;
    cbZoom: TComboBox;
    pnBottom: TPanel;
    lblStatus: TLabel;
    btnClose: TButton;
    sbCanvas: TScrollBox;
    pbLabel: TPaintBox;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure cbDesignChange(Sender: TObject);
    procedure btnAddSampleClick(Sender: TObject);
    procedure btnShowItemClick(Sender: TObject);
    procedure edItemKeyPress(Sender: TObject; var Key: Char);
    procedure cbZoomChange(Sender: TObject);
    procedure pbLabelPaint(Sender: TObject);
  private
    FStore: TLabelDesignStore;
    FDesigns: TArray<TLabelDesignInfo>;
    FDesign: TLabelDesign;     // the design shown, or nil when there is none
    FValues: TLabelValues;     // the item shown, or the sample values
    FItemText: string;         // what the status line says about FValues
    FZoom: Double;
    procedure LoadDesignList(ASelectNo: Integer);
    procedure ShowDesign(ADesignNo: Integer);
    procedure SetValues(AValues: TLabelValues; const AItemText: string);
    procedure UpdateCanvas;
    procedure UpdateStatus;
    function CanvasScale: TLabelScale;
  end;

var
  frmLabelDesigner: TfrmLabelDesigner;

implementation

{$R *.dfm}

uses
  PawnDM, uPawnDialogs, uLabelItemData;

const
  CanvasMarginPx = 24;                          // grey space around the label
  ZoomFactors: array[0..3] of Double = (1, 2, 4, 8);
  DefaultZoomIndex = 2;                         // 400 %: tags are tiny
  SampleItemText = 'Sample values. Type an item number to see a real item.';

{ ---- setup ---- }

procedure TfrmLabelDesigner.FormCreate(Sender: TObject);
begin
  FStore := TLabelDesignStore.Create(DM.ConnFB);
  FValues := CreateSampleLabelValues;
  FItemText := SampleItemText;
  cbZoom.ItemIndex := DefaultZoomIndex;
  FZoom := ZoomFactors[DefaultZoomIndex];
  LoadDesignList(0);
end;

procedure TfrmLabelDesigner.FormDestroy(Sender: TObject);
begin
  FDesign.Free;
  FValues.Free;
  FStore.Free;
end;

{ ---- designs ---- }

// Fills the design list and shows ASelectNo, or the first design.
procedure TfrmLabelDesigner.LoadDesignList(ASelectNo: Integer);
var
  i, Index: Integer;
begin
  FDesigns := FStore.List;
  cbDesign.Items.Clear;
  Index := 0;
  for i := 0 to High(FDesigns) do
    begin
      cbDesign.Items.Add(FDesigns[i].Name);
      if FDesigns[i].DesignNo = ASelectNo then
        Index := i;
    end;

  if Length(FDesigns) = 0 then
    begin
      FreeAndNil(FDesign);
      UpdateCanvas;
      exit;
    end;

  cbDesign.ItemIndex := Index;
  ShowDesign(FDesigns[Index].DesignNo);
end;

procedure TfrmLabelDesigner.ShowDesign(ADesignNo: Integer);
var
  NewDesign: TLabelDesign;
begin
  try
    NewDesign := FStore.Load(ADesignNo);
  except
    on E: ELabelDesignError do
      begin
        PawnError(E.Message, 'Label Designer', Self);
        exit;
      end;
  end;
  FDesign.Free;
  FDesign := NewDesign;
  UpdateCanvas;
end;

procedure TfrmLabelDesigner.cbDesignChange(Sender: TObject);
begin
  if cbDesign.ItemIndex >= 0 then
    ShowDesign(FDesigns[cbDesign.ItemIndex].DesignNo);
end;

// Adds the sample barbell design, or just shows it when it is already saved.
procedure TfrmLabelDesigner.btnAddSampleClick(Sender: TObject);
var
  DesignNo: Integer;
  Sample: TLabelDesign;
begin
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
      PawnInfo(Format('No item has the number %s.', [Code]), 'Label Designer', Self);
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

{ ---- canvas ---- }

procedure TfrmLabelDesigner.cbZoomChange(Sender: TObject);
begin
  if cbZoom.ItemIndex >= 0 then
    FZoom := ZoomFactors[cbZoom.ItemIndex];
  UpdateCanvas;
end;

// Actual size on this monitor at 100 %.
function TfrmLabelDesigner.CanvasScale: TLabelScale;
begin
  Result := LabelScale(CurrentPPI, FZoom, Point(CanvasMarginPx, CanvasMarginPx));
end;

procedure TfrmLabelDesigner.UpdateCanvas;
var
  R: TRect;
begin
  if FDesign = nil then
    pbLabel.SetBounds(0, 0, 1, 1)
  else
    begin
      R := LabelRect(CanvasScale, FDesign);
      pbLabel.SetBounds(0, 0, R.Right + CanvasMarginPx, R.Bottom + CanvasMarginPx);
    end;
  pbLabel.Invalidate;
  UpdateStatus;
end;

procedure TfrmLabelDesigner.UpdateStatus;
begin
  if FDesign = nil then
    lblStatus.Caption := 'No label designs yet. Click "Add Sample Design" to add one.'
  else
    lblStatus.Caption := Format('%s x %s mm (%s x %s in).  %s',
      [FormatFloat('0.##', FDesign.WidthMM), FormatFloat('0.##', FDesign.HeightMM),
       FormatFloat('0.##', FDesign.WidthMM / 25.4), FormatFloat('0.##', FDesign.HeightMM / 25.4),
       FItemText]);
end;

procedure TfrmLabelDesigner.pbLabelPaint(Sender: TObject);
begin
  pbLabel.Canvas.Brush.Style := bsSolid;
  pbLabel.Canvas.Brush.Color := sbCanvas.Color;
  pbLabel.Canvas.FillRect(pbLabel.ClientRect);
  if FDesign <> nil then
    DrawLabel(pbLabel.Canvas, FDesign, FValues, CanvasScale, [ldoLabelOutline, ldoElementFrames]);
end;

end.
