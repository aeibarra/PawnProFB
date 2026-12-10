unit uLabelUnits;

{ Price tags: the units the designer shows lengths in (Docs/PriceTags_Plan.md).

  Designs are always stored in millimetres (uLabelDesign). The designer shows
  and accepts inches or millimetres, as the store prefers: label packaging in
  the US usually gives inches, some gives millimetres. Conversions, display
  and typed-length parsing live here so the console tests can check them;
  font sizes (points) too.

  No VCL, no database. }

interface

uses
  System.SysUtils;

type
  TLabelUnit = (luInch, luMM);

const
  MMPerInch = 25.4;
  LabelUnitAbbr: array[TLabelUnit] of string = ('in', 'mm');
  // The per-user setting (the local PawnPro.ini): inches or millimetres, for
  // the designer and for the warnings before printing tags.
  LabelUnitsIniSection = 'LabelDesigner';
  LabelUnitsIniKey = 'Units';

function MMToUnit(const AMM: Double; AUnit: TLabelUnit): Double;
function UnitToMM(const AValue: Double; AUnit: TLabelUnit): Double;

{ A length for an edit box, without the unit: inches to 3 decimals (2.2),
  millimetres to 2 (55.88). }
function FormatLength(const AMM: Double; AUnit: TLabelUnit): string;

{ A typed length in millimetres. Accepts 2.2 and 2,2, and a unit after the
  number that overrides AUnit: 56 mm, 2.2 in, or 2.2 followed by an inch
  mark ("). False for anything else, or for a negative number. }
function TryParseLength(const AText: string; AUnit: TLabelUnit; out AMM: Double): Boolean;

{ For the per-user setting: 'in' / 'mm'. Anything else reads as inches. }
function LabelUnitFromText(const AText: string): TLabelUnit;

{ Font sizes are points, whatever the unit of lengths. For a box: 8, 7.5. }
function FormatFontSize(const APoints: Double): string;

{ A typed font size in points: 8, 7.5, 7,5, "8 pt". False for anything else,
  or for 0 or less. The range is the editor's to check. }
function TryParseFontSize(const AText: string; out APoints: Double): Boolean;

implementation

var
  Invariant: TFormatSettings;

function MMToUnit(const AMM: Double; AUnit: TLabelUnit): Double;
begin
  if AUnit = luInch then
    Result := AMM / MMPerInch
  else
    Result := AMM;
end;

function UnitToMM(const AValue: Double; AUnit: TLabelUnit): Double;
begin
  if AUnit = luInch then
    Result := AValue * MMPerInch
  else
    Result := AValue;
end;

function FormatLength(const AMM: Double; AUnit: TLabelUnit): string;
begin
  if AUnit = luInch then
    Result := FormatFloat('0.###', MMToUnit(AMM, AUnit), Invariant)
  else
    Result := FormatFloat('0.##', AMM, Invariant);
end;

function TryParseLength(const AText: string; AUnit: TLabelUnit; out AMM: Double): Boolean;
var
  S: string;
  Value: Double;
begin
  S := LowerCase(Trim(AText));
  if S.EndsWith('mm') then
    begin
      AUnit := luMM;
      S := Trim(Copy(S, 1, Length(S) - 2));
    end
  else if S.EndsWith('in') then
    begin
      AUnit := luInch;
      S := Trim(Copy(S, 1, Length(S) - 2));
    end
  else if S.EndsWith('"') then
    begin
      AUnit := luInch;
      S := Trim(Copy(S, 1, Length(S) - 1));
    end;

  S := StringReplace(S, ',', '.', [rfReplaceAll]);
  Result := (S <> '') and TryStrToFloat(S, Value, Invariant) and (Value >= 0);
  if Result then
    AMM := UnitToMM(Value, AUnit);
end;

function LabelUnitFromText(const AText: string): TLabelUnit;
begin
  if SameText(Trim(AText), LabelUnitAbbr[luMM]) then
    Result := luMM
  else
    Result := luInch;
end;

function FormatFontSize(const APoints: Double): string;
begin
  Result := FormatFloat('0.#', APoints, Invariant);
end;

function TryParseFontSize(const AText: string; out APoints: Double): Boolean;
var
  S: string;
begin
  S := LowerCase(Trim(AText));
  if S.EndsWith('pt') then
    S := Trim(Copy(S, 1, Length(S) - 2));
  S := StringReplace(S, ',', '.', [rfReplaceAll]);
  Result := (S <> '') and TryStrToFloat(S, APoints, Invariant) and (APoints > 0);
end;

initialization
  Invariant := TFormatSettings.Invariant;

end.
