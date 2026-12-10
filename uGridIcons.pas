unit uGridIcons;

{ Icons in DB grid cells, shown in place of a field's text: the Pics columns
  on the Items and Search Customer screens, and the Items screen's Tag column.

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

implementation

uses
  System.Math, PawnDM;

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

end.
