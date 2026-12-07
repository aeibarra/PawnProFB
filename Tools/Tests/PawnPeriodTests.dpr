program PawnPeriodTests;

{ Pawn periods and interest (uPawnPeriods): exact cases for both store
  settings, the 29th-31st, Feb 29 2028, payments inside a period, principal
  paid down, the receipt's due date, and a sweep of every pawn date
  2026-2028. Run after every change to the interest code:
    .\Tools\Tests\RunPawnPeriodTests.ps1
  No database needed: payments are an in-memory dataset. }

{$APPTYPE CONSOLE}
{$RANGECHECKS ON}
{$OVERFLOWCHECKS ON}

uses
  System.SysUtils, System.DateUtils, Data.DB, Datasnap.DBClient, MidasLib,
  uPawnPeriods in '..\..\uPawnPeriods.pas';

const
  D = PawnDateCalcByDays;
  M = PawnDateCalcByMonth;

var
  Checks: Integer;

procedure Check(Value: Boolean; const Name: string);
begin
  Inc(Checks);
  if not Value then
    raise Exception.Create('FAILED: ' + Name);
end;

function Dt(Y, Mo, Dy: Word): TDateTime;
begin
  Result := EncodeDate(Y, Mo, Dy);
end;

function DS(Value: TDateTime): string;
begin
  Result := FormatDateTime('yyyy-mm-dd', Value);
end;

procedure CheckDate(Actual, Expected: TDateTime; const Name: string);
begin
  Check(Trunc(Actual) = Trunc(Expected), Format('%s: got %s, expected %s', [Name, DS(Actual), DS(Expected)]));
end;

procedure CheckMoney(Actual, Expected: Currency; const Name: string);
begin
  Check(Abs(Actual - Expected) < 0.005, Format('%s: got %.2f, expected %.2f', [Name, Double(Actual), Double(Expected)]));
end;

function NewPayments: TClientDataSet;
begin
  Result := TClientDataSet.Create(nil);
  Result.FieldDefs.Add('PAY_DATE', ftDate);
  Result.FieldDefs.Add('PAY_INTEREST', ftCurrency);
  Result.FieldDefs.Add('PRINC_BALANCE', ftCurrency);
  Result.CreateDataSet;
end;

// Payments must be added in date order (the app reads them ordered by
// PAY_DATE, PAYMENT_NO). Balance = principal after the payment.
procedure AddPay(P: TClientDataSet; PayDate: TDateTime; Interest, Balance: Currency);
begin
  P.Append;
  P.FieldByName('PAY_DATE').AsDateTime := PayDate;
  P.FieldByName('PAY_INTEREST').AsCurrency := Interest;
  P.FieldByName('PRINC_BALANCE').AsCurrency := Balance;
  P.Post;
end;

// The payment screen's four figures for a pawn.
procedure CheckScreen(const Name, Method: string; AsOf, PawnDate: TDateTime;
  Amount, Rate: Currency; P: TDataSet;
  RedeemInterest, PastDue: Currency; NextDate: TDateTime; AddedAtNext: Currency);
var
  Bal, Owed, AtNext: Currency;
  Next: TDateTime;
begin
  PawnInterestAndNextPayment(AsOf, PawnDate, Amount, Rate, P, Method, Bal, Owed, Next, AtNext);
  CheckMoney(Bal, RedeemInterest, Name + ' interest to redeem');
  CheckMoney(Owed, PastDue, Name + ' past due');
  CheckDate(Next, NextDate, Name + ' next date');
  CheckMoney(AtNext, AddedAtNext, Name + ' added at next');
  CheckMoney(PawnInterestBalance(AsOf, PawnDate, Amount, Rate, P, Method), RedeemInterest, Name + ' balance function');
end;

procedure PeriodStarts;
begin
  // The table in Docs/BetaReview_Triage.md, "Item 3 fix".
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 0, D), Dt(2026, 2, 1), 'D Feb 1 first period');
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 1, D), Dt(2026, 3, 3), 'D Feb 1 #2');
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 2, D), Dt(2026, 4, 2), 'D Feb 1 #3');
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 3, D), Dt(2026, 5, 2), 'D Feb 1 #4');
  CheckDate(PawnPeriodStart(Dt(2026, 1, 31), 1, D), Dt(2026, 3, 2), 'D Jan 31 #2');
  CheckDate(PawnPeriodStart(Dt(2026, 1, 31), 2, D), Dt(2026, 4, 1), 'D Jan 31 #3');
  CheckDate(PawnPeriodStart(Dt(2026, 1, 31), 3, D), Dt(2026, 5, 1), 'D Jan 31 #4');
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 1, M), Dt(2026, 3, 1), 'M Feb 1 #2');
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 2, M), Dt(2026, 4, 1), 'M Feb 1 #3');
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 3, M), Dt(2026, 5, 1), 'M Feb 1 #4');
  CheckDate(PawnPeriodStart(Dt(2026, 1, 31), 1, M), Dt(2026, 2, 28), 'M Jan 31 #2');
  CheckDate(PawnPeriodStart(Dt(2026, 1, 31), 2, M), Dt(2026, 3, 31), 'M Jan 31 #3');
  CheckDate(PawnPeriodStart(Dt(2026, 1, 31), 3, M), Dt(2026, 4, 30), 'M Jan 31 #4');

  // Leap year 2028
  CheckDate(PawnPeriodStart(Dt(2028, 1, 31), 1, M), Dt(2028, 2, 29), 'M Jan 31 2028 #2');
  CheckDate(PawnPeriodStart(Dt(2028, 1, 30), 1, D), Dt(2028, 2, 29), 'D Jan 30 2028 #2');
  CheckDate(PawnPeriodStart(Dt(2028, 2, 29), 1, M), Dt(2028, 3, 29), 'M Feb 29 2028 #2');
  CheckDate(PawnPeriodStart(Dt(2028, 2, 29), 12, M), Dt(2029, 2, 28), 'M Feb 29 2028 a year on');
  CheckDate(PawnPeriodStart(Dt(2028, 2, 29), 1, D), Dt(2028, 3, 30), 'D Feb 29 2028 #2');
  CheckDate(PawnPeriodStart(Dt(2028, 2, 29), 0, M), Dt(2028, 2, 29), 'M Feb 29 2028 first');

  // Anything but M is every 30 days (as at startup).
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 1, ''), Dt(2026, 3, 3), 'blank setting = D');
  CheckDate(PawnPeriodStart(Dt(2026, 2, 1), 1, 'm'), Dt(2026, 3, 1), 'lower-case m = M');

  // Period count: a new period starts ON its date.
  Check(PawnPeriodsStarted(Dt(2026, 2, 1), Dt(2026, 1, 31), D) = 0, 'before the pawn: 0');
  Check(PawnPeriodsStarted(Dt(2026, 2, 1), Dt(2026, 2, 1), D) = 1, 'pawn date: 1');
  Check(PawnPeriodsStarted(Dt(2026, 2, 1), Dt(2026, 3, 2), D) = 1, 'D day 29: 1');
  Check(PawnPeriodsStarted(Dt(2026, 2, 1), Dt(2026, 3, 3), D) = 2, 'D day 30: 2');
  Check(PawnPeriodsStarted(Dt(2026, 1, 31), Dt(2026, 2, 27), M) = 1, 'M Jan 31, Feb 27: 1');
  Check(PawnPeriodsStarted(Dt(2026, 1, 31), Dt(2026, 2, 28), M) = 2, 'M Jan 31, Feb 28: 2');
  Check(PawnPeriodsStarted(Dt(2026, 1, 31), Dt(2026, 3, 30), M) = 2, 'M Jan 31, Mar 30: 2');
  Check(PawnPeriodsStarted(Dt(2026, 1, 31), Dt(2026, 3, 31), M) = 3, 'M Jan 31, Mar 31: 3');
  Check(PawnPeriodsStarted(Dt(2026, 1, 29), Dt(2026, 2, 28), M) = 2, 'M Jan 29, Feb 28: 2 (Feb has no 29th)');
  Check(PawnPeriodsStarted(Dt(2028, 1, 29), Dt(2028, 2, 28), M) = 1, 'M Jan 29 2028, Feb 28: 1');
  Check(PawnPeriodsStarted(Dt(2028, 1, 29), Dt(2028, 2, 29), M) = 2, 'M Jan 29 2028, Feb 29: 2');
  Check(PawnPeriodsStarted(Dt(2026, 12, 15), Dt(2027, 1, 15), M) = 2, 'M across the year end');
  Check(PawnPeriodsStarted(Dt(2026, 12, 15), Dt(2027, 1, 14), M) = 1, 'M across the year end, day before');
end;

// Every pawn date 2026-2028, both settings, every day from 3 days before to
// 400 days after: the count must agree with walking the period starts, and a
// pawn with no payments must owe one period per started period.
procedure Sweep;
var
  Method: string;
  Pawn, AsOf, Next: TDateTime;
  Offset, Expected, Got, I: Integer;
  Bal, Owed, AtNext: Currency;
begin
  for Method in TArray<string>.Create(D, M) do
  begin
    Pawn := Dt(2026, 1, 1);
    while Pawn <= Dt(2028, 12, 31) do
    begin
      for Offset := -3 to 400 do
      begin
        AsOf := Pawn + Offset;
        Expected := 0;
        I := 0;
        while PawnPeriodStart(Pawn, I, Method) <= AsOf do
        begin
          Inc(Expected);
          Inc(I);
        end;
        Got := PawnPeriodsStarted(Pawn, AsOf, Method);
        if Got <> Expected then
          Check(False, Format('%s pawn %s as of %s: %d periods, expected %d', [Method, DS(Pawn), DS(AsOf), Got, Expected]));
        if (Method = D) and (Offset >= 0) and (Got <> Offset div 30 + 1) then
          Check(False, Format('D pawn %s as of %s: not every 30 days', [DS(Pawn), DS(AsOf)]));

        if Offset >= 0 then
        begin
          // $100 at 10%: $10 a period, nothing paid.
          PawnInterestAndNextPayment(AsOf, Pawn, 100, 10, nil, Method, Bal, Owed, Next, AtNext);
          if (Abs(Bal - Got * 10) > 0.005) or (Abs(Owed - (Got - 1) * 10) > 0.005) or
             (Trunc(Next) <> Trunc(PawnPeriodStart(Pawn, Got, Method))) or (Abs(AtNext - 10) > 0.005) or
             not (Next > AsOf) then
            Check(False, Format('%s pawn %s as of %s: owed %.2f, past due %.2f, next %s',
              [Method, DS(Pawn), DS(AsOf), Double(Bal), Double(Owed), DS(Next)]));
        end;
        Inc(Checks);
      end;
      Pawn := Pawn + 1;
    end;
  end;
end;

// Docs/BetaReview_Triage.md, item 3 tests: $100.00 at 10%, T = Mar 15 2026.
procedure TriageCases;
var
  T: TDateTime;
  P: TClientDataSet;
begin
  T := Dt(2026, 3, 15);

  // Every 30 days
  CheckScreen('3.1', D, T, T - 29, 100, 10, nil, 10, 0, T + 1, 10);
  CheckScreen('3.2', D, T, T - 30, 100, 10, nil, 20, 10, T + 30, 10);
  CheckScreen('3.3', D, T, T - 59, 100, 10, nil, 20, 10, T + 1, 10);
  CheckScreen('3.4', D, T, T - 60, 100, 10, nil, 30, 20, T + 30, 10);

  // Redeemed the day after the pawn (or the same day): principal plus the
  // first period's whole interest, $100 + $10, with either setting.
  CheckScreen('next day D', D, T, T - 1, 100, 10, nil, 10, 0, T + 29, 10);
  CheckScreen('same day D', D, T, T, 100, 10, nil, 10, 0, T + 30, 10);
  CheckScreen('next day M', M, T, T - 1, 100, 10, nil, 10, 0, Dt(2026, 4, 14), 10);

  P := NewPayments;
  try
    AddPay(P, T, 20, 100);  // 3.5: $20 all interest
    CheckScreen('3.5', D, T, T - 45, 100, 10, P, 0, 0, T + 15, 10);
    CheckDate(PawnDueDate(T, T - 45, 100, 10, P, D), T + 45, '3.5 receipt due date');
  finally
    P.Free;
  end;

  P := NewPayments;
  try
    AddPay(P, T, 20, 50);   // 3.6: $70 = $20 interest + $50 principal
    CheckScreen('3.6', D, T, T - 45, 100, 10, P, 0, 0, T + 15, 5);
  finally
    P.Free;
  end;

  // Same day each month
  CheckScreen('3.7', M, T, Dt(2026, 2, 15), 100, 10, nil, 20, 10, Dt(2026, 4, 15), 10);
  CheckScreen('3.8', M, T, Dt(2026, 2, 16), 100, 10, nil, 10, 0, Dt(2026, 3, 16), 10);
  CheckScreen('3.9', M, T, Dt(2026, 1, 15), 100, 10, nil, 30, 20, Dt(2026, 4, 15), 10);
end;

procedure PrincipalPaidDown;
var
  P: TClientDataSet;
begin
  // A principal payment inside a period counts from the next period.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 1, 10), 10, 50);  // $10 interest + $50 principal on day 9
    // Periods: Jan 1 ($100 -> $10), Jan 31 ($50 -> $5). Paid $10.
    CheckScreen('principal mid-period', D, Dt(2026, 2, 5), Dt(2026, 1, 1), 100, 10, P, 5, 0, Dt(2026, 3, 2), 5);
  finally
    P.Free;
  end;

  // Paid ON a period's start date: that period is still on the old principal.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 1, 31), 10, 50);
    CheckScreen('principal on period start', D, Dt(2026, 2, 5), Dt(2026, 1, 1), 100, 10, P, 10, 0, Dt(2026, 3, 2), 5);
  finally
    P.Free;
  end;

  // Two payments the same day: the later one's balance counts.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 1, 10), 10, 80);
    AddPay(P, Dt(2026, 1, 10), 0, 60);
    CheckScreen('two payments one day', D, Dt(2026, 2, 5), Dt(2026, 1, 1), 100, 10, P, 6, 0, Dt(2026, 3, 2), 6);
  finally
    P.Free;
  end;

  // A payment after AsOfDate is not counted as paid.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 2, 10), 10, 100);
    CheckMoney(PawnInterestBalance(Dt(2026, 2, 5), Dt(2026, 1, 1), 100, 10, P, D), 20, 'later payment not counted');
  finally
    P.Free;
  end;
end;

procedure Prepaid;
var
  P: TClientDataSet;
begin
  // $25 paid in the first period: two periods covered, $5 toward the third.
  // The next period still adds its whole $10 to the interest to redeem
  // (-15 -> -5); what is paid ahead is already in the -15.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 1, 5), 25, 100);
    CheckScreen('prepaid', D, Dt(2026, 1, 5), Dt(2026, 1, 1), 100, 10, P, -15, 0, Dt(2026, 1, 31), 10);
    CheckDate(PawnDueDate(Dt(2026, 1, 5), Dt(2026, 1, 1), 100, 10, P, D), Dt(2026, 4, 1), 'prepaid due date (3rd period)');
  finally
    P.Free;
  end;

  // Item 21 (AJ copy, pawn 14912): 10/01 pawn, three periods started, $15
  // interest paid on 12/05. The $5 above one whole period goes to a period
  // already past due, not ahead: the next period adds $10, not $5.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 12, 5), 15, 100);
    CheckScreen('partly paid past due', D, Dt(2026, 12, 5), Dt(2026, 10, 1), 100, 10, P, 15, 5, Dt(2026, 12, 30), 10);
  finally
    P.Free;
  end;

  // Paid ahead by part of a period: -5 today, +10 at the next date -> 5.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 1, 1), 15, 100);
    CheckScreen('part of a period ahead', D, Dt(2026, 1, 1), Dt(2026, 1, 1), 100, 10, P, -5, 0, Dt(2026, 1, 31), 10);
  finally
    P.Free;
  end;
end;

procedure DueDates;
var
  P: TClientDataSet;
begin
  // Nothing paid: due when the first period ends (= maturity of 1 period).
  CheckDate(PawnDueDate(Dt(2026, 6, 20), Dt(2026, 6, 15), 690, 10, nil, M), Dt(2026, 7, 15), 'M nothing paid');
  CheckDate(PawnDueDate(Dt(2026, 6, 20), Dt(2026, 6, 15), 690, 10, nil, D), Dt(2026, 7, 15), 'D nothing paid');

  // One period paid early, on the day, or late: due one period on, on the
  // pawn's day (what the old receipt printed for these).
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 7, 12), 69, 690);
    CheckDate(PawnDueDate(Dt(2026, 7, 12), Dt(2026, 6, 15), 690, 10, P, M), Dt(2026, 8, 15), 'M paid 3 days early');
  finally
    P.Free;
  end;
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 7, 15), 69, 690);
    CheckDate(PawnDueDate(Dt(2026, 7, 15), Dt(2026, 6, 15), 690, 10, P, M), Dt(2026, 8, 15), 'M paid on the day');
  finally
    P.Free;
  end;
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 7, 20), 69, 690);
    CheckDate(PawnDueDate(Dt(2026, 7, 20), Dt(2026, 6, 15), 690, 10, P, M), Dt(2026, 8, 15), 'M paid 5 days late');
  finally
    P.Free;
  end;

  // Two periods at once: due one period later.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 7, 20), 138, 690);
    CheckDate(PawnDueDate(Dt(2026, 7, 20), Dt(2026, 6, 15), 690, 10, P, M), Dt(2026, 9, 15), 'M two periods paid');
  finally
    P.Free;
  end;

  // Less than a period: still due when the unpaid period ends.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 6, 20), 30, 690);
    CheckDate(PawnDueDate(Dt(2026, 6, 20), Dt(2026, 6, 15), 690, 10, P, D), Dt(2026, 7, 15), 'D part of a period');
  finally
    P.Free;
  end;

  // Every 30 days: one period paid -> pawn date + 60.
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 7, 12), 69, 690);
    CheckDate(PawnDueDate(Dt(2026, 7, 12), Dt(2026, 6, 15), 690, 10, P, D), Dt(2026, 8, 14), 'D one period paid');
  finally
    P.Free;
  end;
end;

// AJ ticket 14805 (test 2.22): $6,900 at 10% from 06/15/2026, payments
// $450 / $1,000 / $1,600 / $1 interest, principal never paid; as of 12/04/2026.
procedure Ticket14805;
var
  P: TClientDataSet;
begin
  P := NewPayments;
  try
    AddPay(P, Dt(2026, 6, 23), 450, 6900);
    AddPay(P, Dt(2026, 9, 25), 1000, 6900);
    AddPay(P, Dt(2026, 12, 2), 1600, 6900);
    AddPay(P, Dt(2026, 12, 4), 1, 6900);
    // Same day each month, as in test 2.22. The next period adds its whole
    // $690 (1,089 -> 1,779); test 2.22 showed $399 = $690 less the $291 paid
    // toward the 5th period, which is past due, not ahead (item 21).
    CheckScreen('14805 M', M, Dt(2026, 12, 4), Dt(2026, 6, 15), 6900, 10, P, 1089, 399, Dt(2026, 12, 15), 690);
    // Every 30 days (AJ's setting): the 7th period starts 12/12, not 12/15.
    CheckScreen('14805 D', D, Dt(2026, 12, 4), Dt(2026, 6, 15), 6900, 10, P, 1089, 399, Dt(2026, 12, 12), 690);
    // $3,051 paid covers 4 periods: due when the 5th ends.
    CheckDate(PawnDueDate(Dt(2026, 12, 4), Dt(2026, 6, 15), 6900, 10, P, M), Dt(2026, 11, 15), '14805 M due date');
    CheckDate(PawnDueDate(Dt(2026, 12, 4), Dt(2026, 6, 15), 6900, 10, P, D), Dt(2026, 11, 12), '14805 D due date');
  finally
    P.Free;
  end;
end;

procedure NoInterest;
var
  Bal, Owed, AtNext: Currency;
  Next: TDateTime;
begin
  PawnInterestAndNextPayment(Dt(2026, 3, 1), Dt(2026, 1, 1), 100, 0, nil, D, Bal, Owed, Next, AtNext);
  CheckMoney(Bal, 0, '0% balance');
  CheckMoney(Owed, 0, '0% past due');
  Check(Next = 0, '0% no next date');
  CheckDate(PawnDueDate(Dt(2026, 3, 1), Dt(2026, 1, 1), 100, 0, nil, D), Dt(2026, 1, 31), '0% due date');
  CheckMoney(PawnInterestBalance(Dt(2025, 12, 1), Dt(2026, 1, 1), 100, 10, nil, D), 0, 'before the pawn date');
end;

begin
  try
    PeriodStarts;
    TriageCases;
    PrincipalPaidDown;
    Prepaid;
    DueDates;
    Ticket14805;
    NoInterest;
    Sweep;
    Writeln('PASS: ', Checks, ' checks');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
