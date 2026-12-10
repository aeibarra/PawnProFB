unit LabelPrintTags;

{ Price tags: printing tags for items (Docs/PriceTags_Plan.md, step 4), the
  same from every screen that prints them: PrintPriceTags.

  One confirmation says how many tags, with which design (the store's
  default first; the clerk may pick another) on which printer, and warns
  about what won't come out right. The tags print in one job, one label per
  page. Then the clerk is asked once whether they came out: only then are
  they written to the tag log, so a jam or an empty roll leaves the items
  still needing tags. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls,
  uLabelDesign, uLabelDesignStore, uLabelPage, uLabelUnits;

type
  TfrmPrintTags = class(TForm)
    lblCount: TLabel;
    lblLeftOut: TLabel;
    lblDesign: TLabel;
    cbDesign: TComboBox;
    lblPrinter: TLabel;
    lblWarnings: TLabel;
    memWarnings: TMemo;
    btnPrint: TButton;
    btnCancel: TButton;
    procedure cbDesignChange(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    FStore: TLabelDesignStore;            // the caller's
    FDesigns: TArray<TLabelDesignInfo>;
    FDesign: TLabelDesign;                // the one picked, loaded; nil when it can't be
    FPage: TLabelPage;
    FUnit: TLabelUnit;
    FNoPrice: Integer;
    procedure Setup(AStore: TLabelDesignStore; const APrinterName: string;
      ATags, ANotForSale, AAlreadyTagged, ANoPrice: Integer);
    procedure LoadPickedDesign;
  end;

{ Prints a price tag for each of AItemNos that is For Sale, on this PC's item
  tag printer, after the confirmation, and records them in the tag log when
  the clerk says they printed. ANotForSale and AAlreadyTagged: items the
  caller has already left out, and why, for the confirmation to mention.
  True when tags were recorded. }
function PrintPriceTags(AOwner: TComponent; const AItemNos: TArray<Integer>;
  ANotForSale: Integer; AAlreadyTagged: Integer = 0): Boolean;

{ The store uses price tags: it has a tag design. Until then the screens
  show none of the tag controls. }
function PriceTagsInUse: Boolean;

implementation

{$R *.dfm}

uses
  System.UITypes, System.Generics.Collections, PawnDM, uPawnDialogs, uPrinting, uLabelFields,
  uLabelItemData, uLabelPrint, uLabelQueue, uLabelRender;

const
  DialogTitle = 'Print Price Tags';

function Plural(ACount: Integer; const AOne, AMany: string): string;
begin
  if ACount = 1 then
    Result := AOne
  else
    Result := Format(AMany, [ACount]);
end;

function PriceTagsInUse: Boolean;
var
  Store: TLabelDesignStore;
begin
  Store := TLabelDesignStore.Create(DM.ConnFB);
  try
    Result := Length(Store.List) > 0;
  finally
    Store.Free;
  end;
end;

function PrintPriceTags(AOwner: TComponent; const AItemNos: TArray<Integer>;
  ANotForSale: Integer; AAlreadyTagged: Integer = 0): Boolean;
var
  Parent: TWinControl;
  Target: TPrintTarget;
  Store: TLabelDesignStore;
  Items: TObjectList<TLabelTagItem>;
  Item: TLabelTagItem;
  Values: TArray<TLabelValues>;
  Tags: TArray<TPrintedTag>;
  Tag: TPrintedTag;
  NotForSale, NoPrice: Integer;
  Dlg: TfrmPrintTags;
begin
  Result := False;
  if AOwner is TWinControl then
    Parent := TWinControl(AOwner)
  else
    Parent := nil;
  if not GetPrintTarget(pdPriceTag, Target, Parent) then
    exit;   // it said what to set up

  Store := TLabelDesignStore.Create(DM.ConnFB);
  Items := nil;
  Dlg := nil;
  try
    if Length(Store.List) = 0 then
      begin
        PawnWarn('There is no price tag design yet. Make one first: Settings, Label Designer.',
                 DialogTitle, Parent);
        exit;
      end;

    Screen.Cursor := crHourGlass;
    try
      Items := LoadLabelTagItems(DM.ConnFB, AItemNos);
    finally
      Screen.Cursor := crDefault;
    end;

    // Only For Sale items get a tag; one sold or deleted meanwhile is left
    // out too.
    NotForSale := ANotForSale + Length(AItemNos) - Items.Count;
    NoPrice := 0;
    Values := nil;
    Tags := nil;
    for Item in Items do
      if not Item.ForSale then
        Inc(NotForSale)
      else
        begin
          Values := Values + [Item.Values];
          Tag.ItemNo := Item.ItemNo;
          Tag.Price := Item.Price;
          Tags := Tags + [Tag];
          if Item.Price = 0 then
            Inc(NoPrice);
        end;
    if Values = nil then
      begin
        PawnInfo('Price tags are for For Sale items, and none of these is For Sale.',
                 DialogTitle, Parent);
        exit;
      end;

    Dlg := TfrmPrintTags.Create(AOwner);
    Dlg.Setup(Store, Target.PrinterName, Length(Values), NotForSale, AAlreadyTagged, NoPrice);
    if (Dlg.ShowModal <> mrOk) or (Dlg.FDesign = nil) then
      exit;

    Screen.Cursor := crHourGlass;
    try
      if not PrintLabels(Target.PrinterName, Dlg.FDesign, Values, False) then
        exit;   // cancelled (Print to PDF's Save As)
    finally
      Screen.Cursor := crDefault;
    end;

    if PawnConfirm(Plural(Length(Tags), 'Did the price tag print OK?',
                          'Did the %d price tags print OK?') + #13#10#13#10 +
                   'Yes: they are recorded as tagged.'#13#10 +
                   'No: the items still need tags. Print them again when the printer is ready.',
                   DialogTitle, Parent) then
      begin
        LogPrintedTags(DM.ConnFB, Tags, Dlg.FDesign.Name);
        Result := True;
      end;
  finally
    Dlg.Free;
    Items.Free;
    Store.Free;
  end;
end;

{ TfrmPrintTags }

procedure TfrmPrintTags.Setup(AStore: TLabelDesignStore; const APrinterName: string;
  ATags, ANotForSale, AAlreadyTagged, ANoPrice: Integer);
var
  Info: TLabelDesignInfo;
  DefaultNo, Pick: Integer;
  LeftOut: string;

  procedure AddLeftOut(ACount: Integer; const AOne, AMany: string);
  begin
    if ACount = 0 then
      exit;
    if LeftOut <> '' then
      LeftOut := LeftOut + ', ';
    LeftOut := LeftOut + Plural(ACount, AOne, AMany);
  end;

begin
  FStore := AStore;
  FNoPrice := ANoPrice;
  FUnit := LabelUnitFromText(DM.RegIniFile.ReadString(LabelUnitsIniSection, LabelUnitsIniKey,
                                                      LabelUnitAbbr[luInch]));
  if not ReadLabelPage(APrinterName, FPage) then
    FPage := Default(TLabelPage);   // not installed: GetPrintTarget has said so

  lblCount.Caption := Plural(ATags, 'Print 1 price tag.', 'Print %d price tags.');
  LeftOut := '';
  AddLeftOut(AAlreadyTagged, '1 already has a tag with its price',
             '%d already have a tag with their price');
  AddLeftOut(ANotForSale, '1 isn''t For Sale', '%d aren''t For Sale');
  lblLeftOut.Caption := 'Left out: ' + LeftOut + '.';
  lblLeftOut.Visible := LeftOut <> '';
  lblPrinter.Caption := 'Printer: ' + APrinterName;

  // The store's default first; without one, the first design.
  FDesigns := FStore.List;
  DefaultNo := FStore.DefaultDesignNo;
  Pick := 0;
  for Info in FDesigns do
    if Info.DesignNo = DefaultNo then
      begin
        Pick := cbDesign.Items.Count;
        cbDesign.Items.Add(Info.Name + ' (default)');
      end
    else
      cbDesign.Items.Add(Info.Name);
  cbDesign.ItemIndex := Pick;
  LoadPickedDesign;
end;

procedure TfrmPrintTags.cbDesignChange(Sender: TObject);
begin
  LoadPickedDesign;
end;

// The picked design, and what to watch out for with it.
procedure TfrmPrintTags.LoadPickedDesign;
var
  Warnings: TArray<string>;
begin
  FreeAndNil(FDesign);
  memWarnings.Lines.Clear;
  if cbDesign.ItemIndex >= 0 then
    try
      FDesign := FStore.Load(FDesigns[cbDesign.ItemIndex].DesignNo);
    except
      on E: ELabelDesignError do
        memWarnings.Lines.Add(E.Message);
    end;
  btnPrint.Enabled := FDesign <> nil;
  if FDesign = nil then
    exit;

  Warnings := LabelFitWarnings(FDesign, FPage, FUnit) +
              MissingFontWarnings(FDesign, LabelFontInstalled) +
              NoPriceWarnings(FNoPrice);
  if Warnings = nil then
    memWarnings.Lines.Add('Nothing.')
  else
    memWarnings.Lines.AddStrings(Warnings);
end;

procedure TfrmPrintTags.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FDesign);
end;

end.
