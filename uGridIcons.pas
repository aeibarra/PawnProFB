unit uGridIcons;

{ Icons in DB grid cells, shown in place of a field's text: the Pics columns
  on the Items and Search Customer screens, and the Tag columns on the Items
  and Receive Stock screens.

  The field shows no text (HideFieldDisplayText), so the grid paints the cell
  itself, the themed selection included, and DrawGridCellIcon puts the icon
  on top from OnDrawColumnCell. Painting over a number doesn't work: on the
  selected row the grid writes its text with a see-through brush.

  The icons come from DM.svgMain by name, in its light-blue style. }

interface

uses
  System.Types, Data.DB, Vcl.DBGrids;

const
  GridIconPicture     = 'CameraColor';   // the item or customer has pictures
  GridIconTag         = 'actlabels1';    // a price tag with the item's price now
  GridIconTagOldPrice = 'TagOldPrice';   // a price tag to replace: an old price, lost or damaged

{ AField shows no text where it is displayed; its value reads as before. }
procedure HideFieldDisplayText(AField: TField);

{ Draws the icon AIconName centred in ARect: as big as the row allows, up to
  20 pixels at 100% scaling. Nothing when the collection hasn't got it. }
procedure DrawGridCellIcon(AGrid: TDBGrid; const ARect: TRect; const AIconName: string);

{ Draws an item's tag, a uLabelQueue.TagState* value: the tag icon when it
  shows the item's price now, the red one when it must be replaced (an old
  price, lost or damaged), nothing when there is none. }
procedure DrawTagStateIcon(AGrid: TDBGrid; const ARect: TRect; ATagState: Integer);

{ The grid's column showing AFieldName; an exception when it has none. }
function GridColumnByField(AGrid: TDBGrid; const AFieldName: string): TColumn;

implementation

uses
  System.SysUtils, System.Classes, System.Math, PawnDM, uLabelQueue;

type
  // A class method, so the handler belongs to no form or data module that
  // could be freed while the field still uses it.
  TFieldTextHider = class
    class procedure GetText(Sender: TField; var Text: string; DisplayText: Boolean);
  end;

class procedure TFieldTextHider.GetText(Sender: TField; var Text: string; DisplayText: Boolean);
begin
  if DisplayText then
    Text := ''
  else
    Text := Sender.AsString;
end;

procedure HideFieldDisplayText(AField: TField);
begin
  AField.OnGetText := TFieldTextHider.GetText;
end;

procedure DrawGridCellIcon(AGrid: TDBGrid; const ARect: TRect; const AIconName: string);
var
  Icon, Size: Integer;
  R: TRect;
begin
  Icon := DM.svgMain.GetIndexByName(AIconName);
  if Icon < 0 then
    exit;
  Size := Min(ARect.Height - 4, AGrid.ScaleValue(20));
  if Size < 8 then
    exit;
  R := Bounds(ARect.Left + (ARect.Width - Size) div 2, ARect.Top + (ARect.Height - Size) div 2,
              Size, Size);
  DM.svgMain.Draw(AGrid.Canvas, R, Icon, True);
end;

procedure DrawTagStateIcon(AGrid: TDBGrid; const ARect: TRect; ATagState: Integer);
begin
  case ATagState of
    TagStateCurrent:                    DrawGridCellIcon(AGrid, ARect, GridIconTag);
    TagStateOldPrice, TagStateNeedsNew: DrawGridCellIcon(AGrid, ARect, GridIconTagOldPrice);
  end;
end;

function GridColumnByField(AGrid: TDBGrid; const AFieldName: string): TColumn;
var
  I: Integer;
begin
  for I := 0 to AGrid.Columns.Count - 1 do
    if SameText(AGrid.Columns[I].FieldName, AFieldName) then
      exit(AGrid.Columns[I]);
  raise Exception.CreateFmt('%s: no column shows %s.', [AGrid.Name, AFieldName]);
end;

end.
