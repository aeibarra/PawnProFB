unit uLabelBarcode;

{ Price tags: barcodes as bars (Docs/PriceTags_Plan.md, step 2e).

  A barcode here is a row of modules, all the same width, each dark (part of
  a bar) or light. How wide a module is, and so how wide the barcode is, is
  the drawing's business (uLabelRender): it makes each module a whole number
  of printer dots.

  Code 128 (ISO/IEC 15417), which every barcode scanner reads:
    - set B holds the printable ASCII characters, one symbol each;
    - set C holds two digits in one symbol, so digits take half the room.
  The sets are chosen as the standard's annex E recommends, which gives the
  shortest barcode for values like the item numbers: "062086" is all set C.
  Set A (control characters) is not used: an item number has none.

  A 2D code (QR, DataMatrix) would be a grid of modules, not a row; if the
  stores need one, it is added here as its own function.

  No VCL, no database: the console tests use this unit. }

interface

const
  // Blank modules on each side of the bars, so the scanner can find where
  // they start and end (the standard's quiet zone).
  BarcodeQuietModules = 10;

type
  TBarcodeModules = TArray<Boolean>;   // True = dark

{ The Code 128 symbol values for AValue: the start, the data (with any
  change of set), the check symbol and the stop. False, with no symbols,
  when AValue is empty or has a character Code 128 set B can't hold (only
  ASCII 32 to 126 can). }
function Code128Symbols(const AValue: string; out ASymbols: TArray<Integer>): Boolean;

{ AValue as Code 128 modules, quiet zones not included. False as for
  Code128Symbols. }
function Code128Modules(const AValue: string; out AModules: TBarcodeModules): Boolean;

{ A symbol's bars and spaces as module widths, bar first: '212222' is a
  bar 2 wide, a space 1 wide, and so on. '' for a value that is not a
  symbol. }
function Code128Pattern(ASymbol: Integer): string;

implementation

uses
  System.SysUtils;

const
  Code128CodeC = 99;    // in set B: the next symbols are set C
  Code128CodeB = 100;   // in set C: the next symbols are set B
  Code128StartB = 104;
  Code128StartC = 105;
  Code128Stop = 106;

  // Every symbol's bars and spaces (ISO/IEC 15417, table 1). Each is 11
  // modules wide; the stop is 13, its last bar ending the barcode.
  Code128Patterns: array[0..106] of string = (
    '212222', '222122', '222221', '121223', '121322', '131222', '122213', '122312',
    '132212', '221213', '221312', '231212', '112232', '122132', '122231', '113222',
    '123122', '123221', '223211', '221132', '221231', '213212', '223112', '312131',
    '311222', '321122', '321221', '312212', '322112', '322211', '212123', '212321',
    '232121', '111323', '131123', '131321', '112313', '132113', '132311', '211313',
    '231113', '231311', '112133', '112331', '132131', '113123', '113321', '133121',
    '313121', '211331', '231131', '213113', '213311', '213131', '311123', '311321',
    '331121', '312113', '312311', '332111', '314111', '221411', '431111', '111224',
    '111422', '121124', '121421', '141122', '141221', '112214', '112412', '122114',
    '122411', '142112', '142211', '241211', '221114', '413111', '241112', '134111',
    '111242', '121142', '121241', '114212', '124112', '124211', '411212', '421112',
    '421211', '212141', '214121', '412121', '111143', '111341', '131141', '114113',
    '114311', '411113', '411311', '113141', '114131', '311141', '411131', '211412',
    '211214', '211232', '2331112');

function IsDigitChar(C: Char): Boolean;
begin
  Result := (C >= '0') and (C <= '9');
end;

// How many digits in a row from AFrom.
function DigitRun(const AValue: string; AFrom: Integer): Integer;
begin
  Result := 0;
  while (AFrom + Result <= Length(AValue)) and IsDigitChar(AValue[AFrom + Result]) do
    Inc(Result);
end;

function Code128Symbols(const AValue: string; out ASymbols: TArray<Integer>): Boolean;
var
  Count: Integer;

  procedure Add(ASymbol: Integer);
  begin
    if Count = Length(ASymbols) then
      SetLength(ASymbols, Count * 2 + 4);
    ASymbols[Count] := ASymbol;
    Inc(Count);
  end;

var
  C: Char;
  i, Run, Sum: Integer;
  InSetC: Boolean;
begin
  ASymbols := nil;
  if AValue = '' then
    exit(False);
  for C in AValue do
    if (Ord(C) < 32) or (Ord(C) > 126) then
      exit(False);

  Count := 0;
  // Annex E: start in set C for exactly two digits, or for four or more
  // digits at the start; otherwise in set B.
  Run := DigitRun(AValue, 1);
  InSetC := ((Run = 2) and (Length(AValue) = 2)) or (Run >= 4);
  if InSetC then
    Add(Code128StartC)
  else
    Add(Code128StartB);

  i := 1;
  while i <= Length(AValue) do
    if InSetC then
      begin
        if DigitRun(AValue, i) >= 2 then
          begin
            Add((Ord(AValue[i]) - Ord('0')) * 10 + Ord(AValue[i + 1]) - Ord('0'));
            Inc(i, 2);
          end
        else
          begin
            // Not a pair of digits any more (an odd one is left, or a letter).
            Add(Code128CodeB);
            InSetC := False;
          end;
      end
    else
      begin
        Run := DigitRun(AValue, i);
        if Run >= 4 then
          begin
            // Four or more digits: set C, after the first digit if there is
            // an odd number of them.
            if Odd(Run) then
              begin
                Add(Ord(AValue[i]) - 32);
                Inc(i);
              end;
            Add(Code128CodeC);
            InSetC := True;
          end
        else
          begin
            Add(Ord(AValue[i]) - 32);
            Inc(i);
          end;
      end;

  // The check symbol: the start's value plus each symbol's value times its
  // place, modulo 103.
  Sum := ASymbols[0];
  for i := 1 to Count - 1 do
    Inc(Sum, i * ASymbols[i]);
  Add(Sum mod 103);
  Add(Code128Stop);
  SetLength(ASymbols, Count);
  Result := True;
end;

function Code128Modules(const AValue: string; out AModules: TBarcodeModules): Boolean;
var
  Symbols: TArray<Integer>;
  Symbol, Count, k: Integer;
  Width: Char;
  Dark: Boolean;
begin
  AModules := nil;
  if not Code128Symbols(AValue, Symbols) then
    exit(False);
  SetLength(AModules, 11 * (Length(Symbols) - 1) + 13);
  Count := 0;
  for Symbol in Symbols do
    begin
      Dark := True;
      for Width in Code128Patterns[Symbol] do
        begin
          for k := 1 to Ord(Width) - Ord('0') do
            begin
              AModules[Count] := Dark;
              Inc(Count);
            end;
          Dark := not Dark;
        end;
    end;
  Result := True;
end;

function Code128Pattern(ASymbol: Integer): string;
begin
  if (ASymbol < Low(Code128Patterns)) or (ASymbol > High(Code128Patterns)) then
    Result := ''
  else
    Result := Code128Patterns[ASymbol];
end;

end.
