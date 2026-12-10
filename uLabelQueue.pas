unit uLabelQueue;

{ Price tags: which items need a tag, and the tag log PRICE_TAG_LOG (schema
  v20; Docs/PriceTags_Plan.md, step 4). With uLabelDesignStore and
  uLabelItemData, the only label units with SQL.

  The log has a row for each tag an item got: printed by PawnPro ('P'),
  marked as tagged by hand ('M'), or already tagged when PawnPro's tags
  began ('S', written by the v20 migration). A 'U' row says the item needs a
  new tag (lost, damaged, or marked by mistake); nothing is ever deleted, so
  the log keeps the whole story. An item For Sale needs a tag when it has no
  row, its latest row is a 'U', or the price on its latest tag is not its
  price now: new stock, defaulted pawns and price changes all show,
  whichever screen made them. }

interface

uses
  FireDAC.Comp.Client;

const
  // PRICE_TAG_LOG.TAGGED_HOW
  TagHowPrinted = 'P';
  TagHowMarked  = 'M';
  TagHowAtStart = 'S';
  TagHowNeedsNew = 'U';

  // Item numbers in one IN (...) list: well inside Firebird's limit.
  ItemNosPerList = 500;

  // An item's tag, as TagStateColumn gives it.
  TagStateNone     = 0;   // never tagged, or not For Sale
  TagStateCurrent  = 1;   // its latest tag shows its price now
  TagStateOldPrice = 2;   // it has a tag, but the price changed since: it needs a new one
  TagStateNeedsNew = 3;   // its tag is lost or damaged, or was marked by mistake (a 'U' row)

type
  TPrintedTag = record
    ItemNo: Integer;
    Price: Currency;   // the price printed on the tag; 0 = none
  end;

{ An SQL condition on INVENTORY_ITEMS under the alias AItemAlias, true for
  the items that need a tag: For Sale, and no tag yet, or the last row says
  it needs a new one, or the last tag shows another price (no price and 0
  are the same: the tag shows none). }
function NeedsTagCondition(const AItemAlias: string): string;

{ An SQL INTEGER expression on INVENTORY_ITEMS under the alias AItemAlias:
  the item's TagState* value. Agrees with NeedsTagCondition: an item needs a
  tag when it is For Sale and its state is not TagStateCurrent. }
function TagStateColumn(const AItemAlias: string): string;

{ The item numbers as comma lists for an SQL IN (...), each number once, at
  most APerList in a list; none for none. }
function ItemNoLists(const AItemNos: TArray<Integer>;
  APerList: Integer = ItemNosPerList): TArray<string>;

{ Of these items, the ones that need a tag, in the order given, each once.
  ANotForSale counts the others that aren't For Sale, AAlreadyTagged those
  For Sale whose tag shows their price; an item that no longer exists is left
  out of all three. }
function ItemsNeedingTags(AConn: TFDConnection; const AItemNos: TArray<Integer>;
  out ANotForSale, AAlreadyTagged: Integer): TArray<Integer>;

{ Records these tags as printed with the design ADesignName, all in one
  transaction. }
procedure LogPrintedTags(AConn: TFDConnection; const ATags: TArray<TPrintedTag>;
  const ADesignName: string);

{ Records the item as tagged at its price now, without printing: it already
  has a good tag. }
procedure MarkItemTagged(AConn: TFDConnection; AItemNo: Integer);

{ Records that the item needs a new tag: its tag is lost or damaged, or it
  was marked as tagged by mistake. It needs a tag until one is printed or it
  is marked again. }
procedure MarkItemNeedsNewTag(AConn: TFDConnection; AItemNo: Integer);

implementation

uses
  System.SysUtils, System.Generics.Collections, Data.DB, FireDAC.Stan.Param;

const
  // The PC, as the delete logs record it.
  ThisPC = 'LEFT(COALESCE(RDB$GET_CONTEXT(''SYSTEM'', ''CLIENT_HOST''), ' +
           'RDB$GET_CONTEXT(''SYSTEM'', ''CLIENT_ADDRESS''), CURRENT_USER), 255)';

// Both rules below look at the item's latest tag, as tag_last.
function LatestTagIs(const AItemAlias: string): string;
begin
  Result := Format('tag_last.TAG_NO = (SELECT MAX(tag_any.TAG_NO) FROM PRICE_TAG_LOG tag_any ' +
                                      'WHERE tag_any.INV_ITEM_NO = %0:s.INV_ITEM_NO)',
                   [AItemAlias]);
end;

// The latest row says the item needs a new tag.
function TagNeedsNew: string;
begin
  Result := Format('tag_last.TAGGED_HOW = ''%s''', [TagHowNeedsNew]);
end;

// The latest tag shows the item's price now (no price and 0 are the same).
function TagPriceIsCurrent(const AItemAlias: string): string;
begin
  Result := Format('COALESCE(tag_last.TAG_PRICE, 0) = COALESCE(%0:s.UNIT_PRICE, 0)', [AItemAlias]);
end;

function NeedsTagCondition(const AItemAlias: string): string;
begin
  Result := Format('(%0:s.INV_ITEM_STATUS = ''S'' AND NOT EXISTS (', [AItemAlias]) +
              'SELECT 1 FROM PRICE_TAG_LOG tag_last ' +
              'WHERE ' + LatestTagIs(AItemAlias) + ' AND NOT ' + TagNeedsNew +
              ' AND ' + TagPriceIsCurrent(AItemAlias) + '))';
end;

function TagStateColumn(const AItemAlias: string): string;
begin
  Result := Format('CAST(CASE WHEN %0:s.INV_ITEM_STATUS = ''S'' THEN COALESCE((', [AItemAlias]) +
              Format('SELECT CASE WHEN %s THEN %d WHEN %s THEN %d ELSE %d END ',
                     [TagNeedsNew, TagStateNeedsNew, TagPriceIsCurrent(AItemAlias), TagStateCurrent,
                      TagStateOldPrice]) +
              'FROM PRICE_TAG_LOG tag_last WHERE ' + LatestTagIs(AItemAlias) + '), ' +
              Format('%0:d) ELSE %0:d END AS INTEGER)', [TagStateNone]);
end;

function ItemNoLists(const AItemNos: TArray<Integer>; APerList: Integer): TArray<string>;
var
  Seen: TDictionary<Integer, Boolean>;
  List: string;
  InList, ItemNo: Integer;
begin
  Result := nil;
  if APerList < 1 then
    APerList := 1;
  Seen := TDictionary<Integer, Boolean>.Create;
  try
    List := '';
    InList := 0;
    for ItemNo in AItemNos do
      if not Seen.ContainsKey(ItemNo) then
        begin
          Seen.Add(ItemNo, True);
          if InList = APerList then
            begin
              Result := Result + [List];
              List := '';
              InList := 0;
            end;
          if List <> '' then
            List := List + ',';
          List := List + IntToStr(ItemNo);
          Inc(InList);
        end;
    if List <> '' then
      Result := Result + [List];
  finally
    Seen.Free;
  end;
end;

function ItemsNeedingTags(AConn: TFDConnection; const AItemNos: TArray<Integer>;
  out ANotForSale, AAlreadyTagged: Integer): TArray<Integer>;
var
  Needing: TDictionary<Integer, Boolean>;
  Q: TFDQuery;
  List: string;
  ItemNo: Integer;
begin
  Result := nil;
  ANotForSale := 0;
  AAlreadyTagged := 0;
  Needing := TDictionary<Integer, Boolean>.Create;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := AConn;
    for List in ItemNoLists(AItemNos) do
      begin
        Q.SQL.Text := 'SELECT ii.INV_ITEM_NO, ii.INV_ITEM_STATUS, ' + TagStateColumn('ii') +
                      ' AS TAG_STATE FROM INVENTORY_ITEMS ii WHERE ii.INV_ITEM_NO IN (' + List + ')';
        Q.Open;
        while not Q.Eof do
          begin
            if Q.FieldByName('INV_ITEM_STATUS').AsString <> 'S' then
              Inc(ANotForSale)
            else if Q.FieldByName('TAG_STATE').AsInteger = TagStateCurrent then
              Inc(AAlreadyTagged)
            else
              Needing.Add(Q.FieldByName('INV_ITEM_NO').AsInteger, True);
            Q.Next;
          end;
        Q.Close;
      end;

    for ItemNo in AItemNos do
      if Needing.ContainsKey(ItemNo) then
        begin
          Result := Result + [ItemNo];
          Needing.Remove(ItemNo);
        end;
  finally
    Q.Free;
    Needing.Free;
  end;
end;

procedure LogPrintedTags(AConn: TFDConnection; const ATags: TArray<TPrintedTag>;
  const ADesignName: string);
var
  Q: TFDQuery;
  Tag: TPrintedTag;
begin
  if ATags = nil then
    exit;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := 'INSERT INTO PRICE_TAG_LOG (INV_ITEM_NO, TAGGED_HOW, TAG_PRICE, DESIGN_NAME, ' +
                  'TAGGED_ON_PC) VALUES (:I, ' + QuotedStr(TagHowPrinted) + ', :P, :D, ' + ThisPC + ')';
    AConn.StartTransaction;
    try
      for Tag in ATags do
        begin
          Q.ParamByName('I').AsInteger := Tag.ItemNo;
          Q.ParamByName('P').AsCurrency := Tag.Price;
          Q.ParamByName('D').AsString := ADesignName;
          Q.ExecSQL;
        end;
      AConn.Commit;
    except
      AConn.Rollback;
      raise;
    end;
  finally
    Q.Free;
  end;
end;

procedure MarkItemTagged(AConn: TFDConnection; AItemNo: Integer);
var
  Q: TFDQuery;
begin
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := 'INSERT INTO PRICE_TAG_LOG (INV_ITEM_NO, TAGGED_HOW, TAG_PRICE, TAGGED_ON_PC) ' +
                  'SELECT INV_ITEM_NO, ' + QuotedStr(TagHowMarked) + ', UNIT_PRICE, ' + ThisPC + ' ' +
                  'FROM INVENTORY_ITEMS WHERE INV_ITEM_NO = :I';
    Q.ParamByName('I').AsInteger := AItemNo;
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

procedure MarkItemNeedsNewTag(AConn: TFDConnection; AItemNo: Integer);
begin
  AConn.ExecSQL('INSERT INTO PRICE_TAG_LOG (INV_ITEM_NO, TAGGED_HOW, TAGGED_ON_PC) ' +
                'VALUES (:I, ' + QuotedStr(TagHowNeedsNew) + ', ' + ThisPC + ')', [AItemNo]);
end;

end.
