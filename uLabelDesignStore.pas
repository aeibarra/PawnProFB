unit uLabelDesignStore;

{ Price tags: reads and saves the store's designs in LABEL_DESIGNS (schema
  v19, Docs/PriceTags_Plan.md). With uLabelItemData, the only label units with
  SQL.

  DESIGN_NAME is the design's name (unique; FindByName compares names the
  way that key does) and LAYOUT its JSON from uLabelDesign. A
  design's number is the table's key; the design itself doesn't carry it, so
  the model stays free of the database.

  The store's default design is APP_STATE LabelDefaultDesignKey (VALUE_INT,
  the design's number), read and written through SPS_APP_STATE and
  SPU_APP_STATE as DM.GetAppStateInt / SetAppStateInt do, but on this
  store's connection, so deleting the default design and clearing it are one
  transaction. }

interface

uses
  FireDAC.Comp.Client, uLabelDesign;

const
  LabelDesignNameMaxLength = 60;   // LABEL_DESIGNS.DESIGN_NAME
  LabelDefaultDesignKey = 'LABEL_DEFAULT_DESIGN';

type
  TLabelDesignInfo = record
    DesignNo: Integer;
    Name: string;
  end;

  TLabelDesignStore = class
  private
    FConn: TFDConnection;
    function NewQuery(const ASQL: string): TFDQuery;
    function CheckedName(const AName: string; ADesignNo: Integer): string;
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
    { Copies design ADesignNo, as it is saved, under the name ANewName and
      returns the copy's number. Raises ELabelDesignError when the name is
      blank, too long or already used, or the design is gone. }
    function CopyDesign(ADesignNo: Integer; const ANewName: string): Integer;
    { Deletes the design. When it was the default there is no default any
      more. Nothing happens when it is already gone. }
    procedure Delete(ADesignNo: Integer);
    { The store's default design: the one its tags print with unless the
      clerk picks another. 0 when none is set or it no longer exists. }
    function DefaultDesignNo: Integer;
    { Makes ADesignNo the default design; 0 clears it. }
    procedure SetDefaultDesignNo(ADesignNo: Integer);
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

// The name, trimmed, when design ADesignNo (0: a new one) may have it.
function TLabelDesignStore.CheckedName(const AName: string; ADesignNo: Integer): string;
var
  SameName: Integer;
begin
  Result := Trim(AName);
  if Result = '' then
    raise ELabelDesignError.Create('Give the label design a name.');
  if Length(Result) > LabelDesignNameMaxLength then
    raise ELabelDesignError.CreateFmt('A label design name can have up to %d characters.',
                                      [LabelDesignNameMaxLength]);
  SameName := FindByName(Result);
  if (SameName <> 0) and (SameName <> ADesignNo) then
    raise ELabelDesignError.CreateFmt('There is already a label design named "%s".', [Result]);
end;

function TLabelDesignStore.Save(ADesign: TLabelDesign; ADesignNo: Integer): Integer;
var
  Name: string;
  Q: TFDQuery;
begin
  Name := CheckedName(ADesign.Name, ADesignNo);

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

function TLabelDesignStore.CopyDesign(ADesignNo: Integer; const ANewName: string): Integer;
var
  Name: string;
  Q: TFDQuery;
begin
  Name := CheckedName(ANewName, 0);
  // The saved layout as it is, without reading it here.
  Q := NewQuery('INSERT INTO LABEL_DESIGNS (DESIGN_NAME, LAYOUT) ' +
                'SELECT :N, LAYOUT FROM LABEL_DESIGNS WHERE DESIGN_NO = :D');
  try
    Q.ParamByName('N').AsString := Name;
    Q.ParamByName('D').AsInteger := ADesignNo;
    Q.ExecSQL;
    if Q.RowsAffected = 0 then
      raise ELabelDesignError.Create(
        'This label design no longer exists. It may have been deleted on another PC.');
  finally
    Q.Free;
  end;
  Result := FindByName(Name);
end;

procedure TLabelDesignStore.Delete(ADesignNo: Integer);
var
  Q: TFDQuery;
begin
  FConn.StartTransaction;
  try
    if DefaultDesignNo = ADesignNo then
      SetDefaultDesignNo(0);
    Q := NewQuery('DELETE FROM LABEL_DESIGNS WHERE DESIGN_NO = :D');
    try
      Q.ParamByName('D').AsInteger := ADesignNo;
      Q.ExecSQL;
    finally
      Q.Free;
    end;
    FConn.Commit;
  except
    FConn.Rollback;
    raise;
  end;
end;

function TLabelDesignStore.DefaultDesignNo: Integer;
var
  Q: TFDQuery;
begin
  // Joined with the designs: a default deleted some other way is none.
  Q := NewQuery('SELECT D.DESIGN_NO FROM SPS_APP_STATE(:K) S ' +
                'JOIN LABEL_DESIGNS D ON D.DESIGN_NO = S.VALUE_INT');
  try
    Q.ParamByName('K').AsString := LabelDefaultDesignKey;
    Q.Open;
    if Q.IsEmpty then
      Result := 0
    else
      Result := Q.FieldByName('DESIGN_NO').AsInteger;
  finally
    Q.Free;
  end;
end;

procedure TLabelDesignStore.SetDefaultDesignNo(ADesignNo: Integer);
var
  Q: TFDQuery;
  P: TFDParam;
begin
  // An integer key: the other three values stay empty (one type per key).
  Q := NewQuery('EXECUTE PROCEDURE SPU_APP_STATE(:K, NULL, :I, NULL, NULL)');
  try
    Q.ParamByName('K').AsString := LabelDefaultDesignKey;
    P := Q.ParamByName('I');
    P.DataType := ftInteger;
    if ADesignNo = 0 then
      P.Clear
    else
      P.AsInteger := ADesignNo;
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

end.
