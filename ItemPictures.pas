unit ItemPictures;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.Buttons, PNGImage, JPEG,
  Vcl.DBCtrls, Data.DB, Vcl.Grids, Vcl.DBGrids, RzButton,
  RzForms, Vcl.ExtCtrls, FireDAC.Comp.Client, FireDAC.Stan.Intf,
  FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error, FireDAC.DatS,
  FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  FireDAC.Comp.DataSet;

type
  TfrmItemPictures = class(TForm)
    gbFooter: TGroupBox;
    btnExit: TBitBtn;
    gbImageList: TGroupBox;
    qryItemImages: TFDQuery;
    qryItemImagesIMAGE_DESC: TWideStringField;
    qryItemImagesCREATED: TSQLTimeStampField;
    dsItemImages: TDataSource;
    DBGrid1: TDBGrid;
    btnTakeNewPic: TRzBitBtn;
    btnReTakePic: TRzBitBtn;
    qryItemImagesIMAGE_TYPE_NO: TIntegerField;
    qryItemImagesIMAG_REF_TO_ROW_NO: TIntegerField;
    FormState: TRzFormState;
    qryItemImagesIMAGES_DATA_NO: TIntegerField;
    qryItemImagesIMAGE_DATA: TBlobField;
    Panel1: TPanel;
    ImageJewelrySet: TImage;
    pnImgTop: TPanel;
    sbImage: TScrollBox;
    lblZoom: TLabel;
    btnZoomOut: TButton;
    btnZoomIn: TButton;
    btnZoomFit: TButton;
    btnZoom100: TButton;
    procedure btnExitClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure btnTakeNewPicClick(Sender: TObject);
    procedure qryItemImagesNewRecord(DataSet: TDataSet);
    procedure btnReTakePicClick(Sender: TObject);
    procedure qryItemImagesAfterScroll(DataSet: TDataSet);
    procedure btnZoomInClick(Sender: TObject);
    procedure btnZoomOutClick(Sender: TObject);
    procedure btnZoomFitClick(Sender: TObject);
    procedure btnZoom100Click(Sender: TObject);
    procedure ImageJewelrySetMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure ImageJewelrySetMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: Integer);
    procedure ImageJewelrySetMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  private
    DoNoLoadImage: boolean;
    FZoomFactor: Double;
    FPanning: boolean;
    FPanMouseStart: TPoint;
    FPanScrollStartX, FPanScrollStartY: integer;
    procedure AdEditPicture(NewPic: boolean);
    procedure DisplayImage(ImagesDataNo: integer);
    procedure ApplyZoom;
    procedure FitToWindow;
    procedure SetZoom(AFactor: Double);
    function CanPan: boolean;
  public
    ImagRefToRowNo, ItemCountInTran: integer;
    ImageTypeNo: integer;     // ImageType_ItemPicture (default) or ImageType_CustomerID
    TicketNo: string;
    PictureTaken: boolean;
  end;

var
  frmItemPictures: TfrmItemPictures;

{ True when pictures can be kept: always in DATABASE mode, in FILE mode only
  with an image folder set. }
function ItemPicturesAvailable: boolean;

{ Item Pictures for one item, from a screen that doesn't list it by ticket
  (Items, Receive Stock). True when a picture was taken. }
function ShowItemPicturesForItem(AOwner: TComponent; InvItemNo: integer): boolean;

implementation

{$R *.dfm}

uses PawnDM, CapturePicFromCamera, PawnGlobal, uImageMaintenanceGate,
  uPawnDialogs;

function ItemPicturesAvailable: boolean;
begin
  Result := (ImageStorageMode <> ImageStorageMode_File) or (Trim(ImagesStoragePath) <> '');
end;

{ An item on a ticket names new pictures after the ticket and its place on it,
  as the client screen does; one with no ticket (received stock) after the
  item (see qryItemImagesNewRecord). }
function ShowItemPicturesForItem(AOwner: TComponent; InvItemNo: integer): boolean;
var
  PicForm: TfrmItemPictures;
  TranNo: Variant;
begin
  PicForm := TfrmItemPictures.Create(AOwner);
  try
    PicForm.ImageTypeNo := ImageType_ItemPicture;
    PicForm.ImagRefToRowNo := InvItemNo;
    TranNo := DM.ConnFB.ExecSQLScalar(
      'SELECT TRANSACTION_NO FROM INVENTORY_ITEMS WHERE INV_ITEM_NO = :I', [InvItemNo]);
    if not (VarIsNull(TranNo) or VarIsEmpty(TranNo)) then
      begin
        PicForm.TicketNo := VarToStr(DM.ConnFB.ExecSQLScalar(
          'SELECT TRAN_TICKET_NO FROM TRANSACTIONS WHERE TRANSACTION_NO = :T', [TranNo]));
        // Counted as the client screen lists a ticket's items: by item number.
        PicForm.ItemCountInTran := DM.ConnFB.ExecSQLScalar(
          'SELECT COUNT(*) FROM INVENTORY_ITEMS WHERE TRANSACTION_NO = :T AND INV_ITEM_NO <= :I',
          [TranNo, InvItemNo]);
      end;
    PicForm.ShowModal;
    Result := PicForm.PictureTaken;
  finally
    PicForm.Free;
  end;
end;

const
  { Custom cursor slots for the PDF-viewer style pan hand. }
  crPanOpen = 2101;   // open hand: image can be grabbed
  crPanGrab = 2102;   // closed fist: currently dragging

  { How long a camera capture waits for the image gate. Long enough to ride out
    a running audit standing down, short enough that a clerk blocked by a real
    backup gets a clear message instead of a frozen window. }
  CaptureGateWaitMs = 3000;

var
  PanCursorsRegistered: Boolean = False;

{ Draws a simple open-hand / closed-fist glyph (white fill, black outline) into
  a 32x32 color bitmap over a magenta key color, derives a transparency mask
  from that key, and turns the pair into a color cursor. No resource files. }
function BuildHandCursor(Grabbing: Boolean): HCURSOR;
const
  BackColor = clFuchsia;
var
  ColorBmp, MaskBmp: TBitmap;
  IconInfo: TIconInfo;
  x, y: Integer;
begin
  ColorBmp := TBitmap.Create;
  MaskBmp := TBitmap.Create;
  try
    ColorBmp.PixelFormat := pf24bit;
    ColorBmp.SetSize(32, 32);
    with ColorBmp.Canvas do
      begin
        Brush.Color := BackColor;
        Brush.Style := bsSolid;
        FillRect(Rect(0, 0, 32, 32));

        Pen.Color := clBlack;
        Pen.Width := 1;
        Brush.Color := clWhite;

        if not Grabbing then
          begin
            RoundRect(9, 13, 24, 27, 6, 6);   // palm
            RoundRect(10, 5, 13, 17, 3, 3);   // four fingers, extended
            RoundRect(13, 3, 16, 17, 3, 3);
            RoundRect(16, 4, 19, 17, 3, 3);
            RoundRect(19, 6, 22, 17, 3, 3);
            RoundRect(6, 14, 11, 23, 3, 3);   // thumb
          end
        else
          begin
            RoundRect(9, 12, 24, 27, 7, 7);   // fist / palm
            RoundRect(10, 9, 13, 15, 2, 2);   // curled-finger knuckles
            RoundRect(13, 8, 16, 15, 2, 2);
            RoundRect(16, 9, 19, 15, 2, 2);
            RoundRect(19, 10, 22, 15, 2, 2);
            RoundRect(7, 15, 12, 21, 2, 2);   // thumb wrapped over
          end;
      end;

    MaskBmp.PixelFormat := pf1bit;
    MaskBmp.SetSize(32, 32);
    for y := 0 to 31 do
      for x := 0 to 31 do
        if ColorBmp.Canvas.Pixels[x, y] = BackColor then
          begin
            MaskBmp.Canvas.Pixels[x, y] := clWhite;   // 1 = transparent
            { For a COLOR cursor, transparent pixels are XORed onto the screen,
              so the key color must become black (screen XOR 0 = unchanged),
              otherwise the whole 32x32 shows as a colored square. }
            ColorBmp.Canvas.Pixels[x, y] := clBlack;
          end
        else
          MaskBmp.Canvas.Pixels[x, y] := clBlack;     // 0 = opaque (draw color)

    FillChar(IconInfo, SizeOf(IconInfo), 0);
    IconInfo.fIcon := False;        // False => build a cursor, not an icon
    IconInfo.xHotspot := 13;
    IconInfo.yHotspot := 13;
    IconInfo.hbmMask := MaskBmp.Handle;
    IconInfo.hbmColor := ColorBmp.Handle;
    Result := CreateIconIndirect(IconInfo);   // copies the bitmaps
  finally
    ColorBmp.Free;
    MaskBmp.Free;
  end;
end;

procedure EnsurePanCursors;
var
  H: HCURSOR;
begin
  if PanCursorsRegistered then
    Exit;

  H := BuildHandCursor(False);
  if H <> 0 then
    Screen.Cursors[crPanOpen] := H;

  H := BuildHandCursor(True);
  if H <> 0 then
    Screen.Cursors[crPanGrab] := H;

  PanCursorsRegistered := True;
end;

procedure TfrmItemPictures.btnExitClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmItemPictures.FormCreate(Sender: TObject);
begin
  EnsurePanCursors;
end;

procedure TfrmItemPictures.btnReTakePicClick(Sender: TObject);
begin
  if not DoNoLoadImage and (qryItemImages.RecordCount > 0)  then
    AdEditPicture(false);
end;

{ The camera form is deliberately created with a nil owner (see AdEditPicture),
  which means the DFM's Position = poOwnerFormCenter cannot do what it says: with
  no owning TCustomForm the VCL quietly falls back to screen centre, and on a
  multi-monitor till that can put the capture window on a different screen from
  the one the clerk is working on. Place it over the calling form explicitly,
  clamped to that form's monitor so it can never open partly off-screen. }
procedure CenterOverForm(AForm: TForm; AOverForm: TForm);
var
  WorkArea: TRect;
  L, T: Integer;
begin
  if not Assigned(AForm) or not Assigned(AOverForm) then
    Exit;
  AForm.Position := poDesigned;
  L := AOverForm.Left + (AOverForm.Width  - AForm.Width)  div 2;
  T := AOverForm.Top  + (AOverForm.Height - AForm.Height) div 2;

  WorkArea := AOverForm.Monitor.WorkareaRect;
  if L + AForm.Width  > WorkArea.Right  then L := WorkArea.Right  - AForm.Width;
  if T + AForm.Height > WorkArea.Bottom then T := WorkArea.Bottom - AForm.Height;
  // Applied last so a window larger than the work area still shows its
  // top-left corner (and therefore its title bar) rather than its middle.
  if L < WorkArea.Left then L := WorkArea.Left;
  if T < WorkArea.Top  then T := WorkArea.Top;

  AForm.Left := L;
  AForm.Top  := T;
end;

procedure TfrmItemPictures.AdEditPicture(NewPic: boolean);
var
  CaptureForm: TfrmCapturePicFromCamera;
begin
  // Camera capture and the subsequent source-image write are one protected
  // operation. The background audit and image backup cannot start until this
  // finally block releases the gate.
  //
  // The clerk always wins: a running audit is asked to stand down and normally
  // releases within a slice or two, so this wait is imperceptible. The timeout
  // only matters against a backup, which is not interruptible -- an audit will
  // never hold the register up for the minutes a full run can take.
  Screen.Cursor := crHourGlass;
  try
    if not TryBeginImageMaintenance(imoImageCapture, CaptureGateWaitMs) then
    begin
      if CurrentImageMaintenanceOperation = imoBackup then
        PawnWarn(
          'An image backup is currently running. Please try taking the picture again shortly.',
          'Capture Picture', Self)
      else
        PawnWarn(
          'Image maintenance is finishing up. Please try taking the picture again in a moment.',
          'Capture Picture', Self);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;

  { Create with no owner (not Self): if the camera teardown ever faults inside
    Free, an owned form would be left registered under this one and the next
    open would raise "A component named ... already exists". A nil owner + local
    var keeps the failure contained to this call. }
  try
    CaptureForm := TfrmCapturePicFromCamera.Create(nil);
    try
      { Owner is nil, so poOwnerFormCenter in the DFM would land it on the
        screen centre instead of over this form. Do it explicitly. }
      CenterOverForm(CaptureForm, Self);

      DoNoLoadImage := true;
      if NewPic then
        qryItemImages.Append
      else
        qryItemImages.Edit;

      CaptureForm.ImageDesc := qryItemImagesIMAGE_DESC.AsString;
      Screen.Cursor := crHourGlass;
      if CaptureForm.ShowModal = mrOk then
        begin
          qryItemImagesIMAGE_DESC.AsString := CaptureForm.ImageDesc;
          // FILE mode keeps the picture only on disk (SaveImageProc below). It
          // used to go into the database too, so every picture was stored
          // twice (beta review item 25); a retake also drops the old copy.
          if ImageStorageMode = ImageStorageMode_File then
            qryItemImagesIMAGE_DATA.Clear
          else
            qryItemImagesIMAGE_DATA.LoadFromFile(CaptureForm.SavePicFileName);
          qryItemImages.Post;
          PictureTaken := true;

          if NewPic then
            begin
              qryItemImages.DisableControls;
              try
                qryItemImages.Close;
                qryItemImages.Open;
                qryItemImages.Last;
              finally
                qryItemImages.EnableControls;
              end;
            end;

          SaveImageProc(qryItemImagesIMAGES_DATA_NO.AsInteger,
            CaptureForm.SavePicFileName, qryItemImagesCREATED.AsDateTime);

          DeleteFile(CaptureForm.SavePicFileName);

          DoNoLoadImage := false;
          DisplayImage(qryItemImagesIMAGES_DATA_NO.AsInteger);
        end
      else
        qryItemImages.Cancel;
    finally
      DoNoLoadImage := false;
      CaptureForm.Free;
    end;
  finally
    EndImageMaintenance(imoImageCapture);
  end;
end;

procedure TfrmItemPictures.btnTakeNewPicClick(Sender: TObject);
begin
  AdEditPicture(true);
end;

procedure TfrmItemPictures.FormShow(Sender: TObject);
begin
  { The form serves both item pictures and customer ID pictures; callers that
    don't set ImageTypeNo get the historical item-picture behavior. }
  if ImageTypeNo = 0 then
    ImageTypeNo := ImageType_ItemPicture;

  if ImageTypeNo = ImageType_CustomerID then
    Caption := 'Customer Pictures'
  else
    Caption := 'Item Pictures';

  FZoomFactor := 1;

  qryItemImages.Close;
  qryItemImages.Params.ParamByName('IMAGE_TYPE_NO').AsInteger := ImageTypeNo;
  qryItemImages.Params.ParamByName('REF_ROW_NO').AsInteger := ImagRefToRowNo;
  qryItemImages.Open;
end;

procedure TfrmItemPictures.qryItemImagesAfterScroll(DataSet: TDataSet);
begin
  DisplayImage(qryItemImagesIMAGES_DATA_NO.AsInteger);
end;

procedure TfrmItemPictures.qryItemImagesNewRecord(DataSet: TDataSet);
var
  EmptyImageData: TMemoryStream;
begin
  qryItemImagesIMAGE_TYPE_NO.AsInteger := ImageTypeNo;
  qryItemImagesIMAG_REF_TO_ROW_NO.AsInteger := ImagRefToRowNo;
  if ImageTypeNo = ImageType_CustomerID then
    qryItemImagesIMAGE_DESC.AsString := Format('CUST_%.6d_%.2d', [ImagRefToRowNo, GetRecNo(qryItemImages.RecordCount+1)])
  else if Trim(TicketNo) = '' then
    // An item with no ticket (received stock, from the Items screen).
    qryItemImagesIMAGE_DESC.AsString := Format('ITEM_%.6d_%.2d', [ImagRefToRowNo, GetRecNo(qryItemImages.RecordCount+1)])
  else
    qryItemImagesIMAGE_DESC.AsString := Format('%s_%.2d_%.2d', [trim(TicketNo), ItemCountInTran, GetRecNo(qryItemImages.RecordCount+1)]);

  EmptyImageData := TMemoryStream.Create;
  try
    qryItemImagesIMAGE_DATA.LoadFromStream(EmptyImageData);
  finally
    EmptyImageData.Free;
  end;
end;

procedure TfrmItemPictures.DisplayImage(ImagesDataNo: integer);
begin
  { Single entry point for showing an image: clear, load through the pluggable
    storage backend, then size it to the current zoom (fit-to-window on load). }
  ImageJewelrySet.Picture.Assign(nil);

  if ImagesDataNo > 0 then
    GetImageProc(ImagesDataNo, ImageJewelrySet);

  FitToWindow;
end;

procedure TfrmItemPictures.ApplyZoom;
var
  pw, ph, nw, nh: integer;
begin
  pw := ImageJewelrySet.Picture.Width;
  ph := ImageJewelrySet.Picture.Height;

  if (pw = 0) or (ph = 0) then
    begin
      ImageJewelrySet.SetBounds(0, 0, 0, 0);
      ImageJewelrySet.Cursor := crDefault;
      lblZoom.Caption := '--';
      Exit;
    end;

  nw := Round(pw * FZoomFactor);
  nh := Round(ph * FZoomFactor);

  { Reset any prior scroll offset so Fit / 100% land predictably. }
  sbImage.HorzScrollBar.Position := 0;
  sbImage.VertScrollBar.Position := 0;

  ImageJewelrySet.SetBounds(0, 0, nw, nh);

  { Center the image inside the viewport when it is smaller than the view;
    otherwise pin to the top-left and let the scroll box handle panning. }
  if nw < sbImage.ClientWidth then
    ImageJewelrySet.Left := (sbImage.ClientWidth - nw) div 2
  else
    ImageJewelrySet.Left := 0;

  if nh < sbImage.ClientHeight then
    ImageJewelrySet.Top := (sbImage.ClientHeight - nh) div 2
  else
    ImageJewelrySet.Top := 0;

  lblZoom.Caption := Format('%d%%', [Round(FZoomFactor * 100)]);

  { An open hand hints the image can be dragged to pan when it's bigger than
    the view; the drag handlers swap in the closed fist while grabbing. }
  if CanPan then
    ImageJewelrySet.Cursor := crPanOpen
  else
    ImageJewelrySet.Cursor := crDefault;
end;

function TfrmItemPictures.CanPan: boolean;
begin
  Result := (ImageJewelrySet.Width > sbImage.ClientWidth) or
            (ImageJewelrySet.Height > sbImage.ClientHeight);
end;

procedure TfrmItemPictures.ImageJewelrySetMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button <> mbLeft) or not CanPan then
    Exit;

  FPanning := true;
  ImageJewelrySet.Cursor := crPanGrab;   // closed fist while dragging
  { Track in screen coordinates: as we scroll, the image shifts under the
    cursor, so client X/Y would feed back on themselves. }
  FPanMouseStart := Mouse.CursorPos;
  FPanScrollStartX := sbImage.HorzScrollBar.Position;
  FPanScrollStartY := sbImage.VertScrollBar.Position;
end;

procedure TfrmItemPictures.ImageJewelrySetMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
var
  Cur: TPoint;
begin
  if not FPanning then
    Exit;

  { A TImage can't capture the mouse, so a release outside its bounds can be
    missed -- if the button is no longer down, stop panning. }
  if not (ssLeft in Shift) then
    begin
      FPanning := false;
      ImageJewelrySet.Cursor := crPanOpen;
      Exit;
    end;

  Cur := Mouse.CursorPos;
  { Drag the image with the mouse: moving right reveals content to the left,
    i.e. the scroll position decreases. Positions clamp to range automatically. }
  sbImage.HorzScrollBar.Position := FPanScrollStartX + (FPanMouseStart.X - Cur.X);
  sbImage.VertScrollBar.Position := FPanScrollStartY + (FPanMouseStart.Y - Cur.Y);
end;

procedure TfrmItemPictures.ImageJewelrySetMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if not FPanning then
    Exit;

  FPanning := false;
  { Back to the open hand if still zoomed past the viewport, else no hand. }
  if CanPan then
    ImageJewelrySet.Cursor := crPanOpen
  else
    ImageJewelrySet.Cursor := crDefault;
end;

procedure TfrmItemPictures.SetZoom(AFactor: Double);
begin
  if AFactor < 0.05 then
    AFactor := 0.05;
  if AFactor > 10 then
    AFactor := 10;

  FZoomFactor := AFactor;
  ApplyZoom;
end;

procedure TfrmItemPictures.FitToWindow;
var
  fw, fh, factor: Double;
  pw, ph: integer;
begin
  pw := ImageJewelrySet.Picture.Width;
  ph := ImageJewelrySet.Picture.Height;

  if (pw = 0) or (ph = 0) then
    begin
      SetZoom(1);
      Exit;
    end;

  fw := sbImage.ClientWidth / pw;
  fh := sbImage.ClientHeight / ph;

  { Fit-to-window: scale so the whole image fills the viewport, enlarging small
    photos and shrinking large ones. (100% always shows native pixels, so the
    two are now visibly different.) }
  if fw < fh then
    factor := fw
  else
    factor := fh;

  SetZoom(factor);
end;

procedure TfrmItemPictures.btnZoomInClick(Sender: TObject);
begin
  SetZoom(FZoomFactor * 1.25);
end;

procedure TfrmItemPictures.btnZoomOutClick(Sender: TObject);
begin
  SetZoom(FZoomFactor / 1.25);
end;

procedure TfrmItemPictures.btnZoomFitClick(Sender: TObject);
begin
  FitToWindow;
end;

procedure TfrmItemPictures.btnZoom100Click(Sender: TObject);
begin
  SetZoom(1);
end;

end.
