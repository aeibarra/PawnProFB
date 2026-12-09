unit uLabelFields;

{ Price tags: the item information a tag can show (Docs/PriceTags_Plan.md).

  Each field has an id, a caption for the designer and a sample value used
  when designing without an item. The id is saved inside every design that
  uses the field, so an id is never renamed or reused; captions can change.

  TLabelValues holds the text of each field for one item (uLabelItemData
  fills it from the database) or the samples. The formatting functions are
  here, not in the database unit, so the console tests can check them. Tags
  are in US English on every PC, whatever the Windows language: English is
  the language of record.

  No VCL, no database. }

interface

uses
  System.SysUtils, System.Generics.Collections;

const
  LabelFieldItemNumber  = 'ITEM_NUMBER';
  LabelFieldPrice       = 'PRICE';
  LabelFieldDescription = 'DESCRIPTION';
  LabelFieldType        = 'TYPE';
  LabelFieldStyle       = 'STYLE';
  LabelFieldMetal       = 'METAL';
  LabelFieldGender      = 'GENDER';
  LabelFieldKarat       = 'KARAT';
  LabelFieldWeight      = 'WEIGHT';
  LabelFieldSize        = 'SIZE';
  LabelFieldBrand       = 'BRAND';
  LabelFieldModel       = 'MODEL';
  LabelFieldSerial      = 'SERIAL';
  LabelFieldStoreName   = 'STORE_NAME';
  LabelFieldForSaleDate = 'FORSALE_DATE';

type
  TLabelFieldInfo = record
    Id: string;
    Caption: string;
    Sample: string;
  end;

{ Every field, in the order the designer lists them. }
function LabelFields: TArray<TLabelFieldInfo>;

{ The field with this id (ids are compared without case). }
function FindLabelField(const AId: string; out AInfo: TLabelFieldInfo): Boolean;

{ The field's caption for the designer; the id itself for an unknown field. }
function LabelFieldCaption(const AId: string): string;

type
  { The text of each field for one item. A field with no value is ''. }
  TLabelValues = class
  private
    FValues: TDictionary<string, string>;
  public
    constructor Create;
    destructor Destroy; override;
    function ValueOf(const AFieldId: string): string;
    procedure SetValue(const AFieldId, AValue: string);
  end;

{ Every field's sample value. The caller frees the result. }
function CreateSampleLabelValues: TLabelValues;

{ How values look on a tag. Zero means "not entered" and gives ''. }
function FormatLabelPrice(const APrice: Currency): string;   // $1,250 or $1,249.99
function FormatLabelKarat(const AKarat: Double): string;     // 14K
function FormatLabelWeight(const AWeight: Double; const AUnitAbbr: string): string;  // 3.5 g
function FormatLabelNumber(const AValue: Double): string;    // 7.25
function FormatLabelDate(const ADate: TDateTime): string;    // 12/09/2026

implementation

const
  FieldList: array[0..14] of TLabelFieldInfo = (
    (Id: LabelFieldItemNumber;  Caption: 'Item number';   Sample: '062086'),
    (Id: LabelFieldPrice;       Caption: 'Price';         Sample: '$1,250'),
    (Id: LabelFieldDescription; Caption: 'Description';   Sample: 'Yellow Gold Ring'),
    (Id: LabelFieldType;        Caption: 'Type';          Sample: 'Ring'),
    (Id: LabelFieldStyle;       Caption: 'Style';         Sample: 'Solitaire'),
    (Id: LabelFieldMetal;       Caption: 'Metal';         Sample: 'Yellow Gold'),
    (Id: LabelFieldGender;      Caption: 'Gender';        Sample: 'Ladies'),
    (Id: LabelFieldKarat;       Caption: 'Karat';         Sample: '14K'),
    (Id: LabelFieldWeight;      Caption: 'Weight';        Sample: '3.5 g'),
    (Id: LabelFieldSize;        Caption: 'Size / length'; Sample: '7'),
    (Id: LabelFieldBrand;       Caption: 'Brand';         Sample: 'Brand'),
    (Id: LabelFieldModel;       Caption: 'Model';         Sample: 'M-100'),
    (Id: LabelFieldSerial;      Caption: 'Serial number'; Sample: 'SN12345'),
    (Id: LabelFieldStoreName;   Caption: 'Store name';    Sample: 'Your Store Name'),
    (Id: LabelFieldForSaleDate; Caption: 'For sale date'; Sample: '12/09/2026'));

var
  // Built once: US English on every PC (see the unit header).
  TagFormat: TFormatSettings;

function LabelFields: TArray<TLabelFieldInfo>;
var
  i: Integer;
begin
  SetLength(Result, Length(FieldList));
  for i := Low(FieldList) to High(FieldList) do
    Result[i] := FieldList[i];
end;

function FindLabelField(const AId: string; out AInfo: TLabelFieldInfo): Boolean;
var
  Info: TLabelFieldInfo;
begin
  for Info in FieldList do
    if SameText(Info.Id, AId) then
      begin
        AInfo := Info;
        exit(True);
      end;
  Result := False;
end;

function LabelFieldCaption(const AId: string): string;
var
  Info: TLabelFieldInfo;
begin
  if FindLabelField(AId, Info) then
    Result := Info.Caption
  else
    Result := AId;
end;

{ TLabelValues }

constructor TLabelValues.Create;
begin
  inherited Create;
  FValues := TDictionary<string, string>.Create;
end;

destructor TLabelValues.Destroy;
begin
  FValues.Free;
  inherited;
end;

function TLabelValues.ValueOf(const AFieldId: string): string;
begin
  if not FValues.TryGetValue(UpperCase(AFieldId), Result) then
    Result := '';
end;

procedure TLabelValues.SetValue(const AFieldId, AValue: string);
begin
  FValues.AddOrSetValue(UpperCase(AFieldId), AValue);
end;

function CreateSampleLabelValues: TLabelValues;
var
  Info: TLabelFieldInfo;
begin
  Result := TLabelValues.Create;
  for Info in FieldList do
    Result.SetValue(Info.Id, Info.Sample);
end;

{ Formatting }

// Whole dollars print without cents: a tag has little room.
function FormatLabelPrice(const APrice: Currency): string;
begin
  if APrice = 0 then
    Result := ''
  else if Frac(APrice) = 0 then
    Result := '$' + FormatFloat('#,##0', APrice, TagFormat)
  else
    Result := '$' + FormatFloat('#,##0.00', APrice, TagFormat);
end;

function FormatLabelKarat(const AKarat: Double): string;
begin
  if AKarat = 0 then
    Result := ''
  else
    Result := FormatFloat('0.##', AKarat, TagFormat) + 'K';
end;

function FormatLabelWeight(const AWeight: Double; const AUnitAbbr: string): string;
begin
  if AWeight = 0 then
    Result := ''
  else
    Result := Trim(FormatFloat('0.##', AWeight, TagFormat) + ' ' + AUnitAbbr);
end;

function FormatLabelNumber(const AValue: Double): string;
begin
  if AValue = 0 then
    Result := ''
  else
    Result := FormatFloat('0.##', AValue, TagFormat);
end;

function FormatLabelDate(const ADate: TDateTime): string;
begin
  if ADate = 0 then
    Result := ''
  else
    Result := FormatDateTime('mm/dd/yyyy', ADate, TagFormat);
end;

initialization
  TagFormat := TFormatSettings.Create('en-US');
  TagFormat.DateSeparator := '/';

end.
