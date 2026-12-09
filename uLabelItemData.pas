unit uLabelItemData;

{ Price tags: the values a tag shows for an item, read from the database
  (Docs/PriceTags_Plan.md). With uLabelDesignStore, the only label units with
  SQL; the formatting itself is in uLabelFields.

  Descriptions come from the base lookup tables (J_TYPES, J_STYLES, ...) in
  English, never from the translated memtables: English is the language of
  record. }

interface

uses
  FireDAC.Comp.Client, uLabelFields;

{ The tag values of the item with this barcode, as typed or scanned (the same
  exact match Sell Items uses), or nil when no item has it. The caller frees
  the result. }
function LoadLabelValuesByBarcode(AConn: TFDConnection; const ABarcode: string): TLabelValues;

implementation

uses
  System.SysUtils, System.Variants, Data.DB, FireDAC.Stan.Param, PawnDM, uSaleTicket;

const
  ItemSQL =
    'SELECT FIRST 1 ii.INV_ITEM_BARCODE, ii.UNIT_PRICE, ii.DESCRIPTION, ii.KT, ' +
    '       ii.WEIGHT, ii.WEIGHT_UNIT, ii.SIZE_LENGTH, ii.INV_ITEM_BRAND, ' +
    '       ii.MODEL_NUMBER, ii.SERIAL_NUMBER, ii.FORSALE_DATE, ' +
    '       jt.J_TYPE_DESC, js.J_STYLE_DESC, jm.J_METAL_DESC, jg.J_GENDER_DESC ' +
    'FROM INVENTORY_ITEMS ii ' +
    'LEFT JOIN J_TYPES jt ON jt.J_TYPE = ii.J_TYPE ' +
    'LEFT JOIN J_STYLES js ON js.J_STYLE = ii.J_STYLE ' +
    'LEFT JOIN J_METALS jm ON jm.J_METAL = ii.J_METAL ' +
    'LEFT JOIN J_GENDERS jg ON jg.J_GENDER = ii.GENDER ' +
    'WHERE UPPER(ii.INV_ITEM_BARCODE) = :CODE ' +
    'ORDER BY ii.INV_ITEM_NO DESC';

function StoreName(AConn: TFDConnection): string;
begin
  Result := Trim(VarToStr(AConn.ExecSQLScalar('SELECT FIRST 1 STORE_NAME FROM STORE')));
end;

function ValuesFromRow(Q: TFDQuery; const AStoreName: string): TLabelValues;

  function Text(const AFieldName: string): string;
  begin
    Result := Trim(Q.FieldByName(AFieldName).AsString);
  end;

begin
  Result := TLabelValues.Create;
  Result.SetValue(LabelFieldItemNumber, Text('INV_ITEM_BARCODE'));
  Result.SetValue(LabelFieldPrice, FormatLabelPrice(Q.FieldByName('UNIT_PRICE').AsCurrency));
  Result.SetValue(LabelFieldDescription,
    TSaleTicket.ItemDescription(Text('DESCRIPTION'), Text('J_METAL_DESC'), Text('J_TYPE_DESC')));
  Result.SetValue(LabelFieldType, Text('J_TYPE_DESC'));
  Result.SetValue(LabelFieldStyle, Text('J_STYLE_DESC'));
  Result.SetValue(LabelFieldMetal, Text('J_METAL_DESC'));
  Result.SetValue(LabelFieldGender, Text('J_GENDER_DESC'));
  Result.SetValue(LabelFieldKarat, FormatLabelKarat(Q.FieldByName('KT').AsFloat));
  Result.SetValue(LabelFieldWeight, FormatLabelWeight(Q.FieldByName('WEIGHT').AsFloat,
    DM.GetWeightUnitAbbr(Text('WEIGHT_UNIT'))));
  Result.SetValue(LabelFieldSize, FormatLabelNumber(Q.FieldByName('SIZE_LENGTH').AsFloat));
  Result.SetValue(LabelFieldBrand, Text('INV_ITEM_BRAND'));
  Result.SetValue(LabelFieldModel, Text('MODEL_NUMBER'));
  Result.SetValue(LabelFieldSerial, Text('SERIAL_NUMBER'));
  Result.SetValue(LabelFieldStoreName, AStoreName);
  Result.SetValue(LabelFieldForSaleDate, FormatLabelDate(Q.FieldByName('FORSALE_DATE').AsDateTime));
end;

function LoadLabelValuesByBarcode(AConn: TFDConnection; const ABarcode: string): TLabelValues;
var
  Q: TFDQuery;
begin
  Result := nil;
  if Trim(ABarcode) = '' then
    exit;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := ItemSQL;
    Q.ParamByName('CODE').AsString := UpperCase(Trim(ABarcode));
    Q.Open;
    if not Q.IsEmpty then
      Result := ValuesFromRow(Q, StoreName(AConn));
  finally
    Q.Free;
  end;
end;

end.
