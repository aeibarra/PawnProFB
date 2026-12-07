unit uPawnPeriods;

{ Pawn periods and the pawn interest engine.

  One rule decides when each pawn period starts, from the store setting
  STORE.PAWN_DATE_CALCULATION_BASE (global PawnDatesCalcMethod):

    'D'  every 30 days: pawn date + 30, + 60, + 90 ...
         The default: Florida pawn law counts charges per 30-day period.
    'M'  same day each month, always counted from the pawn date
         (pawn Jan 31 -> Feb 28, Mar 31, Apr 30).

  The first period is charged on the pawn date. A new period starts ON its
  date. Interest, past due, the next date, the period number on a payment,
  the receipt's due date and the maturity date all go through
  PawnPeriodStart / PawnPeriodsStarted, so they can never disagree.

  Kept free of the data module (no database, no globals) so the automated test
  Tools\Tests\PawnPeriodTests.dpr can run it. TDM wraps these with the store
  setting. Payments datasets need PAY_DATE, PAY_INTEREST and PRINC_BALANCE
  (principal after that payment), sorted by PAY_DATE, then PAYMENT_NO. }

interface

uses
  System.SysUtils, System.DateUtils, Data.DB;

const
  PawnDateCalcByDays  = 'D';   // STORE.PAWN_DATE_CALCULATION_BASE
  PawnDateCalcByMonth = 'M';
  PawnPeriodDays = 30;

// Start of period PeriodIndex (0 = the pawn date itself).
function PawnPeriodStart(PawnDate: TDateTime; PeriodIndex: Integer; const Method: string): TDateTime;

// Periods started on or before AsOfDate, counting the first: 0 before the
// pawn date, 1 on the pawn date. Also the period number of a payment.
function PawnPeriodsStarted(PawnDate, AsOfDate: TDateTime; const Method: string): Integer;

// Interest required to redeem as of AsOfDate: every started period's interest
// (on the principal at that period's start) minus interest paid up to AsOfDate.
// > 0 owed, < 0 prepaid.
function PawnInterestBalance(AsOfDate, PawnDate: TDateTime; PawnAmount, InterestRate: Currency;
  Payments: TDataSet; const Method: string): Currency;

// The payment screen's figures: interest to redeem today, interest past due
// today (all but the current period), when the next period starts and what it
// will add to the interest to redeem: that period's interest on the principal
// at its start (payments lower what is owed, not what a period adds).
procedure PawnInterestAndNextPayment(AsOfDate, PawnDate: TDateTime;
  PawnAmount, InterestRate: Currency; Payments: TDataSet; const Method: string;
  out InterestBalanceAsOf: Currency; out InterestOwedToday: Currency;
  out NextPaymentDate: TDateTime; out InterestDueAtNext: Currency);

// The receipt's due date: when the first period not covered by the interest
// paid up to AsOfDate must be paid -- the start of the period after it, as the
// maturity date is for the first period. Paying one period at a time this is
// the pawn's day one period after the payment; prepaying moves it later.
function PawnDueDate(AsOfDate, PawnDate: TDateTime; PawnAmount, InterestRate: Currency;
  Payments: TDataSet; const Method: string): TDateTime;

implementation

function IsByMonth(const Method: string): Boolean;
begin
  // Anything but 'M' is 30 days, as at startup.
  Result := SameText(Trim(Method), PawnDateCalcByMonth);
end;

function PawnPeriodStart(PawnDate: TDateTime; PeriodIndex: Integer; const Method: string): TDateTime;
begin
  if IsByMonth(Method) then
    Result := IncMonth(Trunc(PawnDate), PeriodIndex)
  else
    Result := Trunc(PawnDate) + PeriodIndex * PawnPeriodDays;
end;

function PawnPeriodsStarted(PawnDate, AsOfDate: TDateTime; const Method: string): Integer;
var
  Days: Int64;
begin
  PawnDate := Trunc(PawnDate);
  AsOfDate := Trunc(AsOfDate);
  if AsOfDate < PawnDate then
    Exit(0);

  if IsByMonth(Method) then
  begin
    // Whole months by the calendar; one less if this month's anniversary
    // hasn't come yet (it is never more than one month off).
    Result := (YearOf(AsOfDate) - YearOf(PawnDate)) * 12 + MonthOf(AsOfDate) - MonthOf(PawnDate);
    if PawnPeriodStart(PawnDate, Result, Method) > AsOfDate then
      Dec(Result);
    Inc(Result);
  end
  else
  begin
    Days := Trunc(AsOfDate) - Trunc(PawnDate);
    Result := Integer(Days div PawnPeriodDays) + 1;
  end;
end;

// Principal at PeriodStart: the balance after the last payment made before it.
// A principal change inside a period counts from the next period. Payments is
// read from its current record on, so a caller walking the periods in order
// keeps its place; call Payments.First before a fresh walk.
function PrincipalBefore(PeriodStart: TDateTime; Current: Currency; Payments: TDataSet): Currency;
begin
  Result := Current;
  if not (Assigned(Payments) and Payments.Active) then
    Exit;
  while not Payments.Eof do
  begin
    if Trunc(Payments.FieldByName('PAY_DATE').AsDateTime) < PeriodStart then
    begin
      Result := Payments.FieldByName('PRINC_BALANCE').AsCurrency;
      Payments.Next;
    end
    else
      Break;
  end;
end;

function InterestPaidUpTo(AsOfDate: TDateTime; Payments: TDataSet): Currency;
begin
  Result := 0;
  if not (Assigned(Payments) and Payments.Active) then
    Exit;
  Payments.First;
  while not Payments.Eof do
  begin
    if Trunc(Payments.FieldByName('PAY_DATE').AsDateTime) <= AsOfDate then
      Result := Result + Payments.FieldByName('PAY_INTEREST').AsCurrency
    else
      Break;
    Payments.Next;
  end;
end;

// Whole periods, from the first, that InterestPaid covers, each on the
// principal at its start. CoveredInterest is what those periods cost.
function CoveredPeriods(PawnDate: TDateTime; PawnAmount: Currency; MonthlyRate: Double;
  InterestPaid: Currency; Payments: TDataSet; const Method: string;
  out CoveredInterest: Currency): Integer;
var
  Principal: Currency;
  PeriodInterest: Currency;
begin
  Result := 0;
  CoveredInterest := 0;
  if (InterestPaid <= 0) or (MonthlyRate <= 0) or not (Assigned(Payments) and Payments.Active) then
    Exit;

  Principal := PawnAmount;
  Payments.First;
  while CoveredInterest + 0.000001 < InterestPaid do
  begin
    Principal := PrincipalBefore(PawnPeriodStart(PawnDate, Result, Method), Principal, Payments);
    if Principal <= 0 then
      Break;

    PeriodInterest := Principal * MonthlyRate;
    if CoveredInterest + PeriodInterest <= InterestPaid + 0.000001 then
    begin
      CoveredInterest := CoveredInterest + PeriodInterest;
      Inc(Result);
    end
    else
      Break; // partly paid: the rest is prepaid toward this period
  end;
end;

function PawnInterestBalance(AsOfDate, PawnDate: TDateTime; PawnAmount, InterestRate: Currency;
  Payments: TDataSet; const Method: string): Currency;
var
  DuePeriods, PeriodIndex: Integer;
  TotalAccrued: Currency;
  MonthlyRate: Double;
  Principal: Currency;
begin
  AsOfDate := Trunc(AsOfDate);
  PawnDate := Trunc(PawnDate);

  // Before the pawn exists nothing is due.
  if AsOfDate < PawnDate then
    Exit(0);

  // FRONT-LOADED: the first period is due on the pawn date, then one more for
  // each period started by AsOfDate.
  DuePeriods := PawnPeriodsStarted(PawnDate, AsOfDate, Method);
  MonthlyRate := InterestRate / 100.0;
  TotalAccrued := 0;

  if (DuePeriods > 0) and (MonthlyRate > 0) and (PawnAmount > 0) then
  begin
    Principal := PawnAmount;
    if Assigned(Payments) and Payments.Active then
      Payments.First;

    for PeriodIndex := 0 to DuePeriods - 1 do
    begin
      Principal := PrincipalBefore(PawnPeriodStart(PawnDate, PeriodIndex, Method), Principal, Payments);
      if Principal < 0 then
        Principal := 0;
      TotalAccrued := TotalAccrued + (Principal * MonthlyRate);
    end;
  end;

  // > 0 owed, < 0 prepaid
  Result := TotalAccrued - InterestPaidUpTo(AsOfDate, Payments);
end;

procedure PawnInterestAndNextPayment(AsOfDate, PawnDate: TDateTime;
  PawnAmount, InterestRate: Currency; Payments: TDataSet; const Method: string;
  out InterestBalanceAsOf: Currency; out InterestOwedToday: Currency;
  out NextPaymentDate: TDateTime; out InterestDueAtNext: Currency);
var
  MonthlyRate: Double;
  ElapsedPeriods: Integer;
  PeriodStart: TDateTime;
  PrincipalCurrent, PrincipalNext: Currency;
  MonthInterestCurrent, MonthInterestNext: Currency;
begin
  AsOfDate := Trunc(AsOfDate);
  PawnDate := Trunc(PawnDate);

  // 1) Interest to redeem as of AsOfDate (>0 owed, <0 prepaid)
  InterestBalanceAsOf := PawnInterestBalance(AsOfDate, PawnDate, PawnAmount, InterestRate, Payments, Method);

  MonthlyRate := InterestRate / 100.0;
  if (MonthlyRate <= 0) or (PawnAmount <= 0) then
  begin
    InterestOwedToday := 0;
    NextPaymentDate   := 0;
    InterestDueAtNext := 0;
    Exit;
  end;

  // 2) The current period and the next one
  ElapsedPeriods := PawnPeriodsStarted(PawnDate, AsOfDate, Method) - 1;
  if ElapsedPeriods < 0 then
    ElapsedPeriods := 0;
  PeriodStart     := PawnPeriodStart(PawnDate, ElapsedPeriods, Method);
  NextPaymentDate := PawnPeriodStart(PawnDate, ElapsedPeriods + 1, Method);

  if Assigned(Payments) and Payments.Active then
    Payments.First;
  PrincipalCurrent := PrincipalBefore(PeriodStart, PawnAmount, Payments);
  if PrincipalCurrent < 0 then
    PrincipalCurrent := 0;
  MonthInterestCurrent := PrincipalCurrent * MonthlyRate;

  if Assigned(Payments) and Payments.Active then
    Payments.First;
  PrincipalNext := PrincipalBefore(NextPaymentDate, PawnAmount, Payments);
  if PrincipalNext < 0 then
    PrincipalNext := 0;
  MonthInterestNext := PrincipalNext * MonthlyRate;

  // 3) Added to the interest to redeem when the next period starts: its whole
  //    interest. Not less interest paid beyond whole periods: that money is
  //    already in InterestBalanceAsOf, and when a started period is only partly
  //    paid it is not ahead at all (pawn 14912: $15 paid on $30 due showed
  //    "another $5.00" for a $10.00 period).
  InterestDueAtNext := MonthInterestNext;

  // 4) Past due today: everything owed except the current period's interest
  InterestOwedToday := InterestBalanceAsOf - MonthInterestCurrent;
  if InterestOwedToday < 0 then
    InterestOwedToday := 0;
end;

function PawnDueDate(AsOfDate, PawnDate: TDateTime; PawnAmount, InterestRate: Currency;
  Payments: TDataSet; const Method: string): TDateTime;
var
  Covered: Integer;
  CoveredInterest: Currency;
begin
  AsOfDate := Trunc(AsOfDate);
  PawnDate := Trunc(PawnDate);
  Covered := CoveredPeriods(PawnDate, PawnAmount, InterestRate / 100.0,
                            InterestPaidUpTo(AsOfDate, Payments), Payments, Method, CoveredInterest);
  Result := PawnPeriodStart(PawnDate, Covered + 1, Method);
end;

end.
