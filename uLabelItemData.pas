unit uLabelItemData;

{ Price tags: the values a tag shows for an item, read from the database
  (Docs/PriceTags_Plan.md). With uLabelDesignStore, the only label units with
  SQL; the formatting itself is in uLabelFields.

  Descriptions come from the base lookup tables (J_TYPES, J_STYLES, ...) in
  English, never from the translated memtables: English is the language of
  record. }

interface

uses
  System.Generics.Collections, FireDAC.Comp.Client, uLabelFields;

type
  { One item's tag: what prints on it, and what the tag log records. }
  TLabelTagItem = class
  private
    FValues: TLabelValues;
  public
    ItemNo: Integer;
    ForSale: Boolean;
    Price: Currency;   // 0 when it has none
    constructor Create(AValues: TLabelValues);
    destructor Destroy; override;
    property Values: TLabelValues read FValues;   // owned
  end;

{ The tag values of the item with this barcode, as typed or scanned (the same
  exact match Sell Items uses), or nil when no item has it. The caller frees
  the result. }
function LoadLabelValuesByBarcode(AConn: TFDConnection; const ABarcode: string): TLabelValues;

{ The tags of these items, in the order given, each once; an item that no
  longer exists is left out. The caller frees the list, which frees its
  items. }
function LoadLabelTagItems(AConn: TFDConnection;
  const AItemNos: TArray<Integer>): TObjectList<TLabelTagItem>;

implementation

uses
  System.SysUtils, System.Math, System.Variants, Data.DB, FireDAC.Stan.Param, PawnDM, uSaleTicket;

const
  ItemColumns =
    'ii.INV_ITEM_NO, ii.INV_ITEM_STATUS, ii.INV_ITEM_BARCODE, ii.UNIT_PRICE, ' +
    'ii.DESCRIPTION, ii.KT, ii.WEIGHT, ii.WEIGHT_UNIT, ii.SIZE_LENGTH, ii.INV_ITEM_BRAND, ' +
    'ii.MODEL_NUMBER, ii.SERIAL_NUMBER, ii.FORSALE_DATE, ' +
    'jt.J_TYPE_DESC, js.J_STYLE_DESC, jm.J_METAL_DESC, jg.J_GENDER_DESC ';
  ItemFrom =
    'FROM INVENTORY_ITEMS ii ' +
    'LEFT JOIN J_TYPES jt ON jt.J_TYPE = ii.J_TYPE ' +
    'LEFT JOIN J_STYLES js ON js.J_STYLE = ii.J_STYLE ' +
    'LEFT JOIN J_METALS jm ON jm.J_METAL = ii.J_METAL ' +
    'LEFT JOIN J_GENDERS jg ON jg.J_GENDER = ii.GENDER ';
  ItemSQL =
    'SELECT FIRST 1 ' + ItemColumns + ItemFrom +
    'WHERE UPPER(ii.INV_ITEM_BARCODE) = :CODE ' +
    'ORDER BY ii.INV_ITEM_NO DESC';
  // Item numbers are integers, written into the list; a few hundred at a
  // time, well inside Firebird's limit on an IN list.
  ItemsSQL = 'SELECT ' + ItemColumns + ItemFrom + 'WHERE ii.INV_ITEM_NO IN (%s)';
  ItemsPerQuery = 500;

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

{ TLabelTagItem }

constructor TLabelTagItem.Create(AValues: TLabelValues);
begin
  inherited Create;
  FValues := AValues;
end;

destructor TLabelTagItem.Destroy;
begin
  FValues.Free;
  inherited;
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

function LoadLabelTagItems(AConn: TFDConnection;
  const AItemNos: TArray<Integer>): TObjectList<TLabelTagItem>;
var
  Found: TObjectDictionary<Integer, TLabelTagItem>;
  Q: TFDQuery;
  Store, List: string;
  First, i, ItemNo: Integer;
  Item: TLabelTagItem;
begin
  Result := TObjectList<TLabelTagItem>.Create(True);
  if AItemNos = nil then
    exit;
  Found := TObjectDictionary<Integer, TLabelTagItem>.Create([doOwnsValues]);
  Q := TFDQuery.Create(nil);
  try
    try
      Q.Connection := AConn;
      Store := StoreName(AConn);
      First := 0;
      while First <= High(AItemNos) do
        begin
          List := '';
          for i := First to Min(First + ItemsPerQuery, Length(AItemNos)) - 1 do
            begin
              if List <> '' then
                List := List + ',';
              List := List + IntToStr(AItemNos[i]);
            end;
          Inc(First, ItemsPerQuery);
          Q.SQL.Text := Format(ItemsSQL, [List]);
          Q.Open;
          while not Q.Eof do
            begin
              ItemNo := Q.FieldByName('INV_ITEM_NO').AsInteger;
              if not Found.ContainsKey(ItemNo) then
                begin
                  Item := TLabelTagItem.Create(ValuesFromRow(Q, Store));
                  Item.ItemNo := ItemNo;
                  Item.ForSale := Q.FieldByName('INV_ITEM_STATUS').AsString = 'S';
                  Item.Price := Q.FieldByName('UNIT_PRICE').AsCurrency;
                  Found.Add(ItemNo, Item);
                end;
              Q.Next;
            end;
          Q.Close;
        end;

      // In the order asked for, each once.
      for ItemNo in AItemNos do
        if Found.ContainsKey(ItemNo) then
          Result.Add(Found.ExtractPair(ItemNo).Value);
    except
      Result.Free;
      raise;
    end;
  finally
    Q.Free;
    Found.Free;
  end;
end;

end.
