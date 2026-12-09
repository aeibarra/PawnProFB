unit uLabelDesignStore;

{ Price tags: reads and saves the store's designs in LABEL_DESIGNS (schema
  v19, Docs/PriceTags_Plan.md). With uLabelItemData, the only label units with
  SQL.

  DESIGN_NAME is the design's name (unique; FindByName compares names the
  way that key does) and LAYOUT its JSON from uLabelDesign. A
  design's number is the table's key; the design itself doesn't carry it, so
  the model stays free of the database. }

interface

uses
  FireDAC.Comp.Client, uLabelDesign;

const
  LabelDesignNameMaxLength = 60;   // LABEL_DESIGNS.DESIGN_NAME

type
  TLabelDesignInfo = record
    DesignNo: Integer;
    Name: string;
  end;

  TLabelDesignStore = class
  private
    FConn: TFDConnection;
    function NewQuery(const ASQL: string): TFDQuery;
  public
    constructor Create(AConn: TFDConnection);
    { Every design, by name. }
    function List: TArray<TLabelDesignInfo>;
    { The design with this number. The caller frees it. Raises
      ELabelDesignError when it is gone or its layout can't be read. }
    function Load(ADesignNo: Integer): TLabelDesign;
    { The number of the design with this name, or 0. }
    function FindByName(const AName: string): Integer;
    { Saves ADesign as design ADesignNo, or as a new design when ADesignNo is
      0, and returns its number. Raises ELabelDesignError when the name is
      blank, too long or already used by another design. }
    function Save(ADesign: TLabelDesign; ADesignNo: Integer): Integer;
    { Deletes the design. Nothing happens when it is already gone. }
    procedure Delete(ADesignNo: Integer);
  end;

implementation

uses
  System.SysUtils, Data.DB, FireDAC.Stan.Param;

constructor TLabelDesignStore.Create(AConn: TFDConnection);
begin
  inherited Create;
  FConn := AConn;
end;

function TLabelDesignStore.NewQuery(const ASQL: string): TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  Result.Connection := FConn;
  Result.SQL.Text := ASQL;
end;

function TLabelDesignStore.List: TArray<TLabelDesignInfo>;
var
  Q: TFDQuery;
  Info: TLabelDesignInfo;
  Items: TArray<TLabelDesignInfo>;
begin
  Items := nil;
  Q := NewQuery('SELECT DESIGN_NO, DESIGN_NAME FROM LABEL_DESIGNS ORDER BY DESIGN_NAME');
  try
    Q.Open;
    while not Q.Eof do
      begin
        Info.DesignNo := Q.FieldByName('DESIGN_NO').AsInteger;
        Info.Name := Q.FieldByName('DESIGN_NAME').AsString;
        Items := Items + [Info];
        Q.Next;
      end;
  finally
    Q.Free;
  end;
  Result := Items;
end;

function TLabelDesignStore.Load(ADesignNo: Integer): TLabelDesign;
var
  Q: TFDQuery;
begin
  Q := NewQuery('SELECT DESIGN_NAME, LAYOUT FROM LABEL_DESIGNS WHERE DESIGN_NO = :D');
  try
    Q.ParamByName('D').AsInteger := ADesignNo;
    Q.Open;
    if Q.IsEmpty then
      raise ELabelDesignError.Create(
        'This label design no longer exists. It may have been deleted on another PC.');
    Result := TLabelDesign.Create;
    try
      Result.Name := Q.FieldByName('DESIGN_NAME').AsString;
      Result.LoadFromJSON(Q.FieldByName('LAYOUT').AsString);
    except
      Result.Free;
      raise;
    end;
  finally
    Q.Free;
  end;
end;

function TLabelDesignStore.FindByName(const AName: string): Integer;
var
  Q: TFDQuery;
begin
  // A plain '=' compares with the column's collation, exactly as the unique
  // key does (case and accents ignored on a UNICODE_CI_AI database).
  Q := NewQuery('SELECT DESIGN_NO FROM LABEL_DESIGNS WHERE DESIGN_NAME = :N');
  try
    Q.ParamByName('N').AsString := Trim(AName);
    Q.Open;
    if Q.IsEmpty then
      Result := 0
    else
      Result := Q.FieldByName('DESIGN_NO').AsInteger;
  finally
    Q.Free;
  end;
end;

function TLabelDesignStore.Save(ADesign: TLabelDesign; ADesignNo: Integer): Integer;
var
  Name: string;
  SameName: Integer;
  Q: TFDQuery;
begin
  Name := Trim(ADesign.Name);
  if Name = '' then
    raise ELabelDesignError.Create('Give the label design a name.');
  if Length(Name) > LabelDesignNameMaxLength then
    raise ELabelDesignError.CreateFmt('A label design name can have up to %d characters.',
                                      [LabelDesignNameMaxLength]);
  SameName := FindByName(Name);
  if (SameName <> 0) and (SameName <> ADesignNo) then
    raise ELabelDesignError.CreateFmt('There is already a label design named "%s".', [Name]);

  if ADesignNo = 0 then
    Q := NewQuery('INSERT INTO LABEL_DESIGNS (DESIGN_NAME, LAYOUT) VALUES (:N, :L)')
  else
    Q := NewQuery('UPDATE LABEL_DESIGNS SET DESIGN_NAME = :N, LAYOUT = :L, ' +
                  'MODIFIED = CURRENT_TIMESTAMP WHERE DESIGN_NO = :D');
  try
    Q.ParamByName('N').AsString := Name;
    Q.ParamByName('L').AsWideMemo := ADesign.ToJSON;
    if ADesignNo <> 0 then
      Q.ParamByName('D').AsInteger := ADesignNo;
    Q.ExecSQL;
    if (ADesignNo <> 0) and (Q.RowsAffected = 0) then
      raise ELabelDesignError.Create(
        'This label design no longer exists. It may have been deleted on another PC.');
  finally
    Q.Free;
  end;

  if ADesignNo = 0 then
    Result := FindByName(Name)
  else
    Result := ADesignNo;
end;

procedure TLabelDesignStore.Delete(ADesignNo: Integer);
var
  Q: TFDQuery;
begin
  Q := NewQuery('DELETE FROM LABEL_DESIGNS WHERE DESIGN_NO = :D');
  try
    Q.ParamByName('D').AsInteger := ADesignNo;
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

end.
