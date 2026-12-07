unit LeadsOnlineSoapExport;

{
  LeadsOnline SOAP export -- the per-ticket channel.

  This is the second of two export channels and is selected per store by
  STORE.LEADS_ONLINE_EXPORT_METHOD. The CSV+FTP screen
  (TfrmExportPoliceInformation) is untouched and remains the default.

  Why this is a separate screen rather than a tab on the CSV one: the unit of
  work is different. CSV exports a whole batch as one file and reports
  "exported 42 transactions". SOAP submits ONE TICKET PER CALL, so some succeed
  and some fail, and the operator has to see 42 individual outcomes and be able
  to act on just the failures.

  RETRY SEMANTICS -- the non-obvious part. Per the vendor spec, re-submitting a
  ticket whose key LeadsOnline already holds is normally an error; the error is
  suppressed ONLY when the ticket matches "the last successful ticket
  submitted". So a lost response can be recovered by resending immediately, but
  NOT by sweeping up failures at the end of the run: by then other tickets have
  been sent and the exemption is gone. Hence:
    - the retry is inline, inside TLeadsOnlineClient.Execute, same ticket,
      before the loop advances;
    - and a duplicate error (6 or 13) is read as "already accepted", not as a
      failure, so a row that really did land is never left looking unsent.
}

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.Buttons, Vcl.ComCtrls,
  Vcl.ExtCtrls, Vcl.Grids, Vcl.DBGrids, Vcl.Mask, Data.DB,
  RzEdit, RzRadChk, RzPanel, RzButton, RzForms,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Comp.DataSet,
  FireDAC.Comp.Client,
  // TLeadsOnlineClient and TicketKey both appear in method signatures below.
  uLeadsOnlineClient, LeadsOnlineWS, Vcl.Menus;

type
  /// What happened to one ticket. "Unreachable" is kept separate from
  /// "Rejected" on purpose: a rejection tells you nothing about the next
  /// ticket, but repeated unreachables mean the line is down and there is no
  /// point working through the rest one 30-second timeout at a time.
  TSubmitOutcome = (soAccepted, soRejected, soUnreachable, soSkipped);

  TfrmLeadsOnlineSoapExport = class(TForm)
    GroupBox2: TGroupBox;
    btnExit: TBitBtn;
    GroupBox1: TGroupBox;
    lblProgress: TLabel;
    pbSubmit: TProgressBar;
    lblSandbox: TLabel;
    lblCount: TLabel;
    btnRefresh: TBitBtn;
    grdTickets: TDBGrid;
    clnTickets: TFDMemTable;
    dsTickets: TDataSource;
    /// Saves and restores this window's size and position per user, through
    /// DM.RegIniFile -- the same mechanism Inventory and the client screens
    /// use. State lands in %LOCALAPPDATA%\PawnPro\PawnPro.ini, keyed by form
    /// name, so it is per workstation and never touches the shared database.
    FormState: TRzFormState;
    gbExportTranSelection: TGroupBox;
    rbSendDateRange: TRzRadioButton;
    rbSendAllNotSentYet: TRzRadioButton;
    pnDateRange: TRzPanel;
    Label1: TLabel;
    Label3: TLabel;
    edFDate: TRzDateTimeEdit;
    edTDate: TRzDateTimeEdit;
    GroupBox3: TGroupBox;
    btnCheckAll: TButton;
    btnClearAll: TButton;
    btnSubmit: TRzBitBtn;
    popMnuGrid: TPopupMenu;
    ExcludeSelected1: TMenuItem;
    bnViewSentTickets: TRzToolButton;
    btnNotifyNoTransactions: TRzToolButton;
    procedure btnExitClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure btnRefreshClick(Sender: TObject);
    procedure bnViewSentTicketsClick(Sender: TObject);
    procedure btnNotifyNoTransactionsClick(Sender: TObject);
    procedure btnSubmitClick(Sender: TObject);
    procedure ScopeChanged(Sender: TObject);
    procedure DateRangeChanged(Sender: TObject);
    procedure btnCheckAllClick(Sender: TObject);
    procedure btnClearAllClick(Sender: TObject);
    procedure grdTicketsCellClick(Column: TColumn);
    procedure grdTicketsDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure ExcludeSelected1Click(Sender: TObject);
    procedure popMnuGridPopup(Sender: TObject);
  private
    FRunning: Boolean;
    FCancelled: Boolean;
    /// The current run goes to the LeadsOnline SANDBOX. Read once per run and
    /// used both to pick the endpoint and to skip the history, so the two can
    /// never disagree. A sandbox send saves NO history (tickets or photos):
    /// a row saying "accepted" would take the ticket off the list and it would
    /// never reach the real system. Beta review item 7.
    FSandboxRun: Boolean;
    /// While set, the grid shows only the ticked rows. Turned on when a run
    /// starts so the operator watches exactly what is being sent, rather than
    /// the worked rows scrolling away among thousands of untouched ones.
    FShowOnlySelected: Boolean;
    /// The CSV-skip warning is shown once per visit, not once per Refresh.
    /// Repeating it on every reload would train the operator to dismiss it
    /// unread, which is the failure it exists to prevent.
    FWarnedCsvSkipOff: Boolean;
    procedure ShowOnlySelected(AValue: Boolean);
    procedure clnTicketsFilterRecord(DataSet: TDataSet; var Accept: Boolean);
    procedure BuildGridStructure;
    procedure LoadCandidates;
    /// Says so when the store is listing transactions the CSV export already
    /// reported, because the option that hides them is off.
    procedure WarnIfCsvSkipOff;
    function StoreIdOrComplain(out AStoreId: Integer): Boolean;
    function CredentialsConfigured: Boolean;
    /// Number of rows currently ticked. Walks the memtable rather than keeping
    /// a running count -- rows change from several places (load, tick, check
    /// all, clear all) and a counter that drifts would be worse than useless
    /// on a screen whose whole job is "send exactly these".
    /// The column genuinely under the pointer, which is not the one OnCellClick
    /// reports while the grid is in dgRowSelect mode.
    function ClickedColumn: TColumn;
    function SelectedCount: Integer;
    /// How many ticked rows are newer than RecentExclusionMonths. Excluding old
    /// history is housekeeping; excluding a recent pawn means a transaction that
    /// never reaches law enforcement, so the confirmation has to separate them.
    function SelectedRecentCount: Integer;
    procedure UpdateCountLabel;
    procedure SetAllSelected(AValue: Boolean);
    procedure SetRunning(AValue: Boolean);
    procedure SetRowOutcome(const AOutcome, ADetail: string);
    /// Added to the end-of-run message when the run went to the sandbox.
    function SandboxNote: string;
    procedure RecordSubmission(ATransactionNo: Integer; const ATicketType, ATicketNumber, ATicketDateTime: string; AErrorCode: Integer; const AErrorResponse: string; AIsVoid: Boolean);
    /// One ticket. AClient is owned by the caller and reused across the whole
    /// run -- building one per ticket would open a fresh connection per row.
    function SubmitOne(AClient: TLeadsOnlineClient; ATransactionNo: Integer; out ATransportError: string): TSubmitOutcome;
    /// A ticket LeadsOnline already holds: uploads only its photos that have
    /// not gone, with the key it was sent with. Beta review item 8.
    function SubmitPhotosOnly(AClient: TLeadsOnlineClient; ATransactionNo: Integer;
      AHeldKey: TDataSet; out ATransportError: string): TSubmitOutcome;
    /// Uploads this ticket's photos immediately after it is accepted, using the
    /// key that was actually sent. An image failure never turns an accepted
    /// ticket into a failed one: the transaction is reported either way, and
    /// that is the part that matters legally.
    /// ATransportError: the last upload that never reached LeadsOnline ('' if
    /// every one got an answer).
    procedure UploadImagesFor(AClient: TLeadsOnlineClient; ATransactionNo: Integer;
      AKey: TicketKey; out ASent, AFailed: Integer; out ATransportError: string);
    procedure RecordImageSent(ATransactionNo, AImagesDataNo: Integer;
      const ACategory: string; AItemIndex: Integer; AItemIndexNull: Boolean;
      const AServerFilename: string; AErrorCode: Integer; const AErrorResponse: string);
  public
    { Public declarations }
  end;

var
  frmLeadsOnlineSoapExport: TfrmLeadsOnlineSoapExport;

implementation

{$R *.dfm}

uses
  System.StrUtils, System.DateUtils,
  PawnDM, LeadsOnlineDM, PawnGlobal, uPawnDialogs, CheckBoxDrawer,
  uLeadsOnlineTicketMap, ViewSentTickets, NotifyNoTransactions;

const
  ColSelected   = 'SELECTED';
  ColOutcome    = 'OUTCOME';
  ColDetail     = 'DETAIL';
  ColItemImages = 'ITEM_IMAGE_COUNT';
  ColIdImages   = 'ID_IMAGE_COUNT';

  OutcomePending  = '';
  OutcomeSent     = 'Sent';
  OutcomeAlready  = 'Already sent';
  OutcomeFailed   = 'Failed';
  OutcomeSkipped  = 'Skipped';
  OutcomeTooOld   = 'Too old';
  /// A ticket LeadsOnline already holds, listed again because some of its
  /// photos never went (a failed or cancelled upload, or a photo taken after
  /// the ticket was sent). Shown as "Photos pending (n)". Beta review item 8.
  OutcomePhotosPending = 'Photos pending';
  OutcomePhotosSent    = 'Photos sent';

  /// LeadsOnline error 7 -- ticketDateTime outside the window they keep.
  LeadsErrTicketDateOutOfRange = 7;

  /// How many tickets in a row may fail to reach LeadsOnline before the run
  /// gives up. Three is enough to rule out one unlucky ticket while capping the
  /// wasted wait at about three minutes rather than one per remaining row.
  MaxConsecutiveUnreachable = 3;

  /// The same idea inside one ticket's images. Lower than the ticket limit
  /// because by this point a ticket has already been accepted: the cost of
  /// stopping early is only that its photos are offered again next run, while
  /// the cost of carrying on is a timeout per remaining photo.
  MaxConsecutiveImageFailures = 2;

  { Candidates: pawns and buys LeadsOnline has not accepted yet.

    The ('P','U') filter is the SAME one the CSV export applies (LeadsOnlineDM
    qryGetDataToExp), so both channels report an identical set of transactions
    and can be compared during the parallel run.

    VOIDED TRANSACTIONS ARE EXCLUDED. A ticket that was voided before it was
    ever sent is not something LeadsOnline needs to hear about -- reporting a
    transaction and its cancellation at once adds noise, not information. (The
    mapper still sets isVoid, which is what a future UpdateTransaction path will
    need for a ticket voided AFTER it was accepted.)

    SETTLED outcomes are excluded; retryable failures are kept so they can be
    tried again. An outcome is settled when asking again cannot change it:

      0       accepted.
      6, 13   LeadsOnline already hold this ticket -- see ResultIsAlreadyAccepted.
      7       the ticket date is outside the window LeadsOnline keep. For a past
              date this is permanent: the transaction will never get younger, so
              re-offering it every run would fill the list with work that can
              never be done. (Code 7 also covers FUTURE dates, which usually
              means a data-entry error and would be fixable -- those get settled
              too. Rare enough to accept; revisit if it ever bites.)

    Everything else -- a bad field, a timeout that got as far as a Response --
    stays a candidate.

    A HELD ticket (0, 6, 13) comes back while any of its photos has not gone
    -- an upload that failed, was cancelled or cut off, or a photo taken after
    the ticket was sent -- and is then sent as photos only (SubmitPhotosOnly).
    A photo LeadsOnline keep refusing keeps the ticket listed; the store can
    exclude it. Beta review item 8.

    The date predicate is appended only for the date-range scope -- see
    LoadCandidates. Everyday use is "everything not sent yet", with no date
    filter at all; the range exists for a store coming onto LeadsOnline with
    years of history that should not all be sent. }
  SQLCandidatesBase =
    'SELECT T1.TRANSACTION_NO, T1.TRAN_TYPE, T1.TRAN_TICKET_NO, T1.TRAN_DATE,' +
    '       COALESCE(T2.CUST_LAST, '''') || '', '' || COALESCE(T2.CUST_FIRST, '''') AS CUSTOMER,' +
    '       (SELECT COUNT(*) FROM INVENTORY_ITEMS I' +
    '         WHERE I.TRANSACTION_NO = T1.TRANSACTION_NO) AS ITEM_COUNT,' +
    // Item photos hang off the items (IMAGE_TYPE_NO 2, keyed by INV_ITEM_NO);
    // ID photos hang off the customer (type 1, keyed by CUST_NO). Both are
    // shown so the operator can see what is about to go with the ticket -- and
    // notice when something is missing BEFORE sending rather than afterwards.
    //
    // These count what WILL BE SENT, not what exists, so they must apply the
    // same two rules as SQLTicketImages: already-uploaded images are excluded,
    // and only the newest customer ID photo counts. A column that says "3" and
    // then sends one teaches the operator to distrust the column.
    '       (SELECT COUNT(*) FROM IMAGES_DATA IM' +
    '         JOIN INVENTORY_ITEMS I2 ON I2.INV_ITEM_NO = IM.IMAG_REF_TO_ROW_NO' +
    '        WHERE IM.IMAGE_TYPE_NO = 2' +
    '          AND I2.TRANSACTION_NO = T1.TRANSACTION_NO' +
    '          AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_IMAGE_SENT SI' +
    '                           WHERE SI.TRANSACTION_NO = T1.TRANSACTION_NO' +
    '                             AND SI.IMAGES_DATA_NO = IM.IMAGES_DATA_NO' +
    '                             AND SI.ERROR_CODE = 0)) AS ITEM_IMAGE_COUNT,' +
    // 0 or 1. A customer photographed several times over the years has several
    // rows, but only the most recent is ever sent. For a ticket LeadsOnline
    // already holds, "most recent" means as of when it was sent: an ID photo
    // taken later belongs to the customer's later tickets, and counting it here
    // would bring every old ticket of theirs back onto the list.
    '       (SELECT COUNT(*) FROM IMAGES_DATA IM2' +
    '        WHERE IM2.IMAGE_TYPE_NO = 1' +
    '          AND IM2.IMAG_REF_TO_ROW_NO = T1.CUST_NO' +
    '          AND IM2.IMAGES_DATA_NO = (SELECT MAX(IM4.IMAGES_DATA_NO) FROM IMAGES_DATA IM4' +
    '                                     WHERE IM4.IMAGE_TYPE_NO = 1' +
    '                                       AND IM4.IMAG_REF_TO_ROW_NO = T1.CUST_NO' +
    '                                       AND (S.ERROR_CODE IS NULL OR S.ERROR_CODE NOT IN (0, 6, 13)' +
    '                                            OR IM4.CREATED <= S.SUBMITTED_AT))' +
    '          AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_IMAGE_SENT SI2' +
    '                           WHERE SI2.TRANSACTION_NO = T1.TRANSACTION_NO' +
    '                             AND SI2.IMAGES_DATA_NO = IM2.IMAGES_DATA_NO' +
    '                             AND SI2.ERROR_CODE = 0)) AS ID_IMAGE_COUNT,' +
    '       S.ERROR_CODE AS LAST_ERROR_CODE, S.ERROR_RESPONSE AS LAST_ERROR_RESPONSE' +
    '  FROM TRANSACTIONS T1' +
    '  JOIN CUSTOMER T2 ON T2.CUST_NO = T1.CUST_NO' +
    '  LEFT JOIN LEADS_SOAP_SUBMISSION S ON S.TRANSACTION_NO = T1.TRANSACTION_NO' +
    ' WHERE T1.TRAN_TYPE IN (''P'', ''U'')' +
    '   AND COALESCE(T1.TRAN_CLOSE_REASON, 0) <> 1' +
    // Excluded by the store, permanently. See SQLExcludeTransaction.
    '   AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_EXCLUDED X' +
    '                    WHERE X.TRANSACTION_NO = T1.TRANSACTION_NO)' +
    '   AND (S.ID IS NULL OR S.ERROR_CODE IS NULL' +
    '        OR S.ERROR_CODE NOT IN (0, 6, 7, 13)' +
    // Held by LeadsOnline, but a photo has not gone: listed again until it
    // has (beta review item 8). The same two rules as the counts above.
    '        OR (S.ERROR_CODE IN (0, 6, 13) AND (' +
    '             EXISTS (SELECT 1 FROM IMAGES_DATA IMP' +
    '                       JOIN INVENTORY_ITEMS IP ON IP.INV_ITEM_NO = IMP.IMAG_REF_TO_ROW_NO' +
    '                      WHERE IMP.IMAGE_TYPE_NO = 2' +
    '                        AND IP.TRANSACTION_NO = T1.TRANSACTION_NO' +
    '                        AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_IMAGE_SENT SP' +
    '                                         WHERE SP.TRANSACTION_NO = T1.TRANSACTION_NO' +
    '                                           AND SP.IMAGES_DATA_NO = IMP.IMAGES_DATA_NO' +
    '                                           AND SP.ERROR_CODE = 0))' +
    '          OR EXISTS (SELECT 1 FROM IMAGES_DATA IDP' +
    '                      WHERE IDP.IMAGE_TYPE_NO = 1' +
    '                        AND IDP.IMAG_REF_TO_ROW_NO = T1.CUST_NO' +
    '                        AND IDP.IMAGES_DATA_NO = (SELECT MAX(IDQ.IMAGES_DATA_NO) FROM IMAGES_DATA IDQ' +
    '                                                   WHERE IDQ.IMAGE_TYPE_NO = 1' +
    '                                                     AND IDQ.IMAG_REF_TO_ROW_NO = T1.CUST_NO' +
    '                                                     AND IDQ.CREATED <= S.SUBMITTED_AT)' +
    '                        AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_IMAGE_SENT SQ' +
    '                                         WHERE SQ.TRANSACTION_NO = T1.TRANSACTION_NO' +
    '                                           AND SQ.IMAGES_DATA_NO = IDP.IMAGES_DATA_NO' +
    '                                           AND SQ.ERROR_CODE = 0)))))';

  { Marks one transaction as never-to-be-sent.

    UPDATE OR INSERT rather than INSERT so that re-excluding an already-excluded
    row is harmless -- the operator cannot see the exclusion list, so they have
    no way of knowing what is already on it.

    The table carries no EXCLUDED_BY because PawnPro has no application login,
    so there is no user to name. EXCLUDED_AT answers the question anyone
    actually asks later: when was this decided. }
  SQLExcludeTransaction =
    'UPDATE OR INSERT INTO LEADS_SOAP_EXCLUDED' +
    '  (TRANSACTION_NO, EXCLUDED_AT, REASON)' +
    '  VALUES (:TransactionNo, CURRENT_TIMESTAMP, :Reason)' +
    '  MATCHING (TRANSACTION_NO)';

  /// Reason written for every exclusion made from this screen. A column rather
  /// than a constant string in case a future screen excludes for another cause.
  ExcludeReasonOperator = 'Excluded on the LeadsOnline export screen';

  /// A transaction younger than this is not old history, and excluding it means
  /// a pawn that never reaches law enforcement. The confirmation calls those
  /// out separately -- see ExcludeSelected1Click.
  RecentExclusionMonths = 12;

  { Every image belonging to one ticket, in one pass.

    ITEM_INDEX is computed here, not in Pascal, and it is the whole reason this
    query exists in this shape: LeadsOnline address an item photo by the item's
    0-BASED POSITION WITHIN THE TICKET AS SENT. The mapper builds its items with
    ORDER BY INV_ITEM_NO, so ROW_NUMBER() over that same ordering reproduces the
    index exactly. Deriving it any other way would eventually put a photo on the
    wrong item.

    Customer ID photos take the LAST one on file (highest IMAGES_DATA_NO): a
    customer photographed again over the years has several, and the current one
    is the one worth reporting. NULL item index -- it does not apply to them.

    Already-uploaded images are excluded by LEADS_SOAP_IMAGE_SENT, per
    transaction, because one customer ID photo is shared across all of that
    customer's tickets. }
  SQLTicketImages =
    'SELECT IM.IMAGES_DATA_NO, ''Item'' AS IMAGE_CATEGORY,' +
    '       (SELECT COUNT(*) FROM INVENTORY_ITEMS I3' +
    '         WHERE I3.TRANSACTION_NO = I2.TRANSACTION_NO' +
    '           AND I3.INV_ITEM_NO < I2.INV_ITEM_NO) AS ITEM_INDEX' +
    '  FROM IMAGES_DATA IM' +
    '  JOIN INVENTORY_ITEMS I2 ON I2.INV_ITEM_NO = IM.IMAG_REF_TO_ROW_NO' +
    ' WHERE IM.IMAGE_TYPE_NO = 2' +
    '   AND I2.TRANSACTION_NO = :TransactionNo' +
    '   AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_IMAGE_SENT S' +
    '                    WHERE S.TRANSACTION_NO = :TransactionNo' +
    '                      AND S.IMAGES_DATA_NO = IM.IMAGES_DATA_NO' +
    '                      AND S.ERROR_CODE = 0)' +
    ' UNION ALL ' +
    'SELECT IM2.IMAGES_DATA_NO, ''CustomerID'' AS IMAGE_CATEGORY, NULL AS ITEM_INDEX' +
    '  FROM IMAGES_DATA IM2' +
    ' WHERE IM2.IMAGE_TYPE_NO = 1' +
    '   AND IM2.IMAG_REF_TO_ROW_NO = (SELECT T.CUST_NO FROM TRANSACTIONS T' +
    '                                  WHERE T.TRANSACTION_NO = :TransactionNo)' +
    '   AND IM2.IMAGES_DATA_NO = (SELECT MAX(IM3.IMAGES_DATA_NO) FROM IMAGES_DATA IM3' +
    '                              WHERE IM3.IMAGE_TYPE_NO = 1' +
    '                                AND IM3.IMAG_REF_TO_ROW_NO = IM2.IMAG_REF_TO_ROW_NO' +
    // As of the accepted send, as in the candidate list. On a first send the
    // submission row was written a moment ago, so this is simply the newest.
    '                                AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_SUBMISSION SC' +
    '                                                 WHERE SC.TRANSACTION_NO = :TransactionNo' +
    '                                                   AND SC.ERROR_CODE IN (0, 6, 13)' +
    '                                                   AND IM3.CREATED > SC.SUBMITTED_AT))' +
    '   AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_IMAGE_SENT S2' +
    '                    WHERE S2.TRANSACTION_NO = :TransactionNo' +
    '                      AND S2.IMAGES_DATA_NO = IM2.IMAGES_DATA_NO' +
    '                      AND S2.ERROR_CODE = 0)';

  SQLRecordImageSent =
    'UPDATE OR INSERT INTO LEADS_SOAP_IMAGE_SENT' +
    '  (TRANSACTION_NO, IMAGES_DATA_NO, IMAGE_CATEGORY, ITEM_INDEX,' +
    '   SERVER_FILENAME, UPLOADED_AT, ERROR_CODE, ERROR_RESPONSE)' +
    '  VALUES (:TransactionNo, :ImagesDataNo, :ImageCategory, :ItemIndex,' +
    '          :ServerFilename, CURRENT_TIMESTAMP, :ErrorCode, :ErrorResponse)' +
    '  MATCHING (TRANSACTION_NO, IMAGES_DATA_NO)';

  { The key a held ticket was sent with -- the only handle on it at LeadsOnline
    (see SQLRecordSubmission). Read for a photos-only send. }
  SQLHeldTicketKey =
    'SELECT TICKET_TYPE, TICKET_NUMBER, TICKET_DATETIME FROM LEADS_SOAP_SUBMISSION' +
    ' WHERE TRANSACTION_NO = :TransactionNo' +
    '   AND ERROR_CODE IN (0, 6, 13)';

  SQLCandidatesDateFilter = '   AND T1.TRAN_DATE BETWEEN :DateFrom AND :DateTo';

  { Appended when STORE.LEADS_ONLINE_SKIP_CSV_SENT is set. The CSV export logs
    every transaction it wrote into an export file, so this leaves out anything
    the store has already reported through that channel -- which on a store with
    history is the difference between offering ~29,000 transactions and ~550.

    Deliberately a per-transaction test rather than a "start reporting from"
    date: gaps in the middle of the history stay visible, where a date cutoff
    would silently abandon them. }
  SQLCandidatesSkipCsvSent =
    '   AND NOT EXISTS (SELECT 1 FROM EXPORT_LOG_FILE_DETAIL D' +
    '                    WHERE D.TRANSACTION_NO = T1.TRANSACTION_NO)';


  { How many of the rows CURRENTLY LISTED were already reported by the CSV
    export -- i.e. exactly how many would vanish if the store turned the
    skip-CSV-sent option on. Deliberately not a plain count of
    EXPORT_LOG_FILE_DETAIL: that number includes transactions long since
    excluded or submitted, so it would overstate what the operator is looking
    at and read as scaremongering.

    Only consulted when the option is OFF -- see WarnIfCsvSkipOff. }
  SQLCandidatesCsvAlreadyReported =
    'SELECT COUNT(*) FROM TRANSACTIONS T1' +
    ' WHERE T1.TRAN_TYPE IN (''P'', ''U'')' +
    '   AND COALESCE(T1.TRAN_CLOSE_REASON, 0) <> 1' +
    '   AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_EXCLUDED X' +
    '                    WHERE X.TRANSACTION_NO = T1.TRANSACTION_NO)' +
    '   AND EXISTS (SELECT 1 FROM EXPORT_LOG_FILE_DETAIL D' +
    '                WHERE D.TRANSACTION_NO = T1.TRANSACTION_NO)' +
    '   AND NOT EXISTS (SELECT 1 FROM LEADS_SOAP_SUBMISSION S' +
    '                    WHERE S.TRANSACTION_NO = T1.TRANSACTION_NO' +
    '                      AND S.ERROR_CODE IN (0, 6, 7, 13))';

  SQLCandidatesOrder      = ' ORDER BY T1.TRAN_DATE, T1.TRANSACTION_NO';

  { One row per transaction, rewritten on every attempt. The key columns hold
    what was actually TRANSMITTED -- never recompute them from current data, or
    an edited ticket number leaves us addressing a ticket LeadsOnline has never
    seen and UpdateTransaction can never find it again. }
  SQLRecordSubmission =
    'UPDATE OR INSERT INTO LEADS_SOAP_SUBMISSION' +
    '  (TRANSACTION_NO, TICKET_TYPE, TICKET_NUMBER, TICKET_DATETIME,' +
    '   SUBMITTED_AT, ERROR_CODE, ERROR_RESPONSE, IS_VOID)' +
    '  VALUES (:TransactionNo, :TicketType, :TicketNumber, :TicketDateTime,' +
    '          CURRENT_TIMESTAMP, :ErrorCode, :ErrorResponse, :IsVoid)' +
    '  MATCHING (TRANSACTION_NO)';

{ ---- helpers ------------------------------------------------------------- }

{ Parameters are bound through STATICALLY TYPED helpers, never through a
  Variant. An earlier version took `array of Variant` and assigned P.Value,
  leaving FireDAC to infer each type: that works for integers and dies on dates
  with "[FireDAC][Stan]-19 Data type conversion is not supported". Trying to
  fix it by switching on VarType did not help either, because what a control's
  Date property boxes into is not something the caller can see -- Raize ships
  as DCUs, so the declared type is not even readable here.

  With typed parameters there is nothing to infer and nothing to guess: if a
  value cannot be a TDateTime the COMPILER says so, instead of a customer
  finding out. }

function NewQuery(const ASQL: string): TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  Result.Connection := DM.ConnFB;
  Result.SQL.Text := ASQL;
end;

/// Row detail for an accepted ticket: says what happened to its photos, because
/// "Sent" alone leaves the operator unable to tell a ticket with no images from
/// one whose images silently failed.
function DescribeImages(ASent, AFailed: Integer; const APrefix: string): string;
begin
  Result := APrefix;
  if (ASent = 0) and (AFailed = 0) then
    Exit;

  if Result <> '' then
    Result := Result + ' — ';
  if AFailed = 0 then
    Result := Result + Format('%d image(s) sent', [ASent])
  else
    Result := Result + Format('%d image(s) sent, %d failed', [ASent, AFailed]);
end;

/// LeadsOnline hold the ticket: accepted (0), or already there from another
/// source (6) or an earlier submit (13). See ResultIsAlreadyAccepted.
function IsHeldCode(ACode: Integer): Boolean;
begin
  Result := (ACode = 0) or (ACode = 6) or (ACode = 13);
end;

function OpenSQL(const ASQL: string): TFDQuery;
begin
  Result := NewQuery(ASQL);
  try
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

function OpenForTransaction(const ASQL: string; ATransactionNo: Integer): TFDQuery;
begin
  Result := NewQuery(ASQL);
  try
    Result.ParamByName('TransactionNo').DataType := ftInteger;
    Result.ParamByName('TransactionNo').AsInteger := ATransactionNo;
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

function OpenForDateRange(const ASQL: string; AFrom, ATo: TDateTime): TFDQuery;
begin
  Result := NewQuery(ASQL);
  try
    // TRAN_DATE is a DATE column with no time part, so both bounds are
    // truncated: a stray time on the "to" bound would push same-day rows
    // outside the BETWEEN and silently hide the newest transactions.
    Result.ParamByName('DateFrom').DataType := ftDate;
    Result.ParamByName('DateFrom').AsDateTime := Trunc(AFrom);
    Result.ParamByName('DateTo').DataType := ftDate;
    Result.ParamByName('DateTo').AsDateTime := Trunc(ATo);
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

{ ---- form ---------------------------------------------------------------- }

procedure TfrmLeadsOnlineSoapExport.FormShow(Sender: TObject);
begin
  lblProgress.Caption := '';
  Caption := 'LeadsOnline Export (Web Service)';

  // Unmissable when pointed at the sandbox. A store that believes it has
  // reported to law enforcement but has been talking to the test system is the
  // worst outcome this screen can produce, and it is otherwise silent.
  lblSandbox.Visible := DM.qryStoreLEADS_ONLINE_USE_SANDBOX.AsBoolean;

  // Range defaults to this year: the only reason to use it is a store coming
  // onto LeadsOnline that wants the current year rather than all its history.
  edFDate.Date := EncodeDate(YearOf(Date), 1, 1);
  edTDate.Date := Date;

  BuildGridStructure;
  rbSendAllNotSentYet.Checked := True;   // the daily workflow
  ScopeChanged(nil);                     // applies the enable state AND loads

  if not CredentialsConfigured then
    clnTickets.EmptyDataSet;
end;

procedure TfrmLeadsOnlineSoapExport.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // Closing mid-run would leave the loop writing to a dying form.
  CanClose := not FRunning;
  if not CanClose then
    PawnWarn('A submission is still running. Use Cancel first.');
end;

{ The send list only shows what is still OUTSTANDING: a ticket that settles
  leaves it and never comes back. So once the day's work has gone the screen is
  empty -- correct, and indistinguishable from nothing ever having happened.
  This is where an operator goes to see that it did. }
procedure TfrmLeadsOnlineSoapExport.bnViewSentTicketsClick(Sender: TObject);
begin
  frmViewSentTickets := TfrmViewSentTickets.Create(Self);
  try
    frmViewSentTickets.ShowModal;
  finally
    frmViewSentTickets.Free;
    frmViewSentTickets := nil;
  end;
end;

{ Tells LeadsOnline a day had NO pawn activity, so the police are told rather
  than left to infer it from silence. Without this the store has to log into
  the LeadsOnline website by hand.

  The form does the checking -- see NotifyNoTransactions. }
procedure TfrmLeadsOnlineSoapExport.btnNotifyNoTransactionsClick(Sender: TObject);
begin
  frmNotifyNoTransactions := TfrmNotifyNoTransactions.Create(Self);
  try
    frmNotifyNoTransactions.ShowModal;
  finally
    frmNotifyNoTransactions.Free;
    frmNotifyNoTransactions := nil;
  end;
end;

procedure TfrmLeadsOnlineSoapExport.btnExitClick(Sender: TObject);
begin
  if FRunning then
    FCancelled := True     // the button doubles as Cancel while running
  else
    Close;
end;

procedure TfrmLeadsOnlineSoapExport.DateRangeChanged(Sender: TObject);
begin
  if (not FRunning) and rbSendDateRange.Checked then
    LoadCandidates;
end;

procedure TfrmLeadsOnlineSoapExport.ScopeChanged(Sender: TObject);
begin
  // Enabling the panel cascades to the labels and both date edits, which is how
  // the CSV export screen does it (pnDateRange.Enabled := rb...Checked).
  pnDateRange.Enabled := rbSendDateRange.Checked;
  Label1.Enabled := pnDateRange.Enabled;
  Label3.Enabled := pnDateRange.Enabled;
  edFDate.Enabled := pnDateRange.Enabled;
  edTDate.Enabled := pnDateRange.Enabled;
  if not FRunning then
    LoadCandidates;
end;

procedure TfrmLeadsOnlineSoapExport.btnRefreshClick(Sender: TObject);
begin
  LoadCandidates;
end;

function TfrmLeadsOnlineSoapExport.CredentialsConfigured: Boolean;
begin
  Result := (Trim(DM.qryStoreLEADS_STORE_ID.AsString) <> '') and
            (Trim(DM.qryStoreLEADS_ONLINE_API_USER.AsString) <> '') and
            (Trim(DM.qryStoreLEADS_ONLINE_API_PASSWORD.AsString) <> '');
  if not Result then
    PawnWarn('This store has no LeadsOnline web-service credentials yet.' + sLineBreak + sLineBreak +
             'Enter the Store ID, API user name and API password in ' +
             'LeadsOnline Settings, and use Test Connection to check them.');
end;

function TfrmLeadsOnlineSoapExport.StoreIdOrComplain(out AStoreId: Integer): Boolean;
begin
  Result := TryStrToInt(Trim(DM.qryStoreLEADS_STORE_ID.AsString), AStoreId);
  if not Result then
    PawnError('The LeadsOnline Store ID must be numeric. It is currently ' +
              AnsiQuotedStr(Trim(DM.qryStoreLEADS_STORE_ID.AsString), '"') + '.');
end;

procedure TfrmLeadsOnlineSoapExport.BuildGridStructure;
begin
  clnTickets.Close;
  clnTickets.FieldDefs.Clear;
  clnTickets.FieldDefs.Add(ColSelected, ftBoolean);
  clnTickets.FieldDefs.Add('TRANSACTION_NO', ftInteger);
  clnTickets.FieldDefs.Add('TRAN_DATE', ftDate);
  clnTickets.FieldDefs.Add('TRAN_TYPE', ftString, 1);
  clnTickets.FieldDefs.Add('TRAN_TICKET_NO', ftString, 30);
  clnTickets.FieldDefs.Add('CUSTOMER', ftString, 80);
  clnTickets.FieldDefs.Add('ITEM_COUNT', ftInteger);
  clnTickets.FieldDefs.Add(ColItemImages, ftInteger);
  clnTickets.FieldDefs.Add(ColIdImages, ftInteger);
  clnTickets.FieldDefs.Add(ColOutcome, ftString, 20);
  clnTickets.FieldDefs.Add(ColDetail, ftString, 250);
  clnTickets.CreateDataSet;
  clnTickets.OnFilterRecord := clnTicketsFilterRecord;
end;

{ Announces a silent misconfiguration that costs an operator real work.

  A store moving off the CSV export almost always wants
  STORE.LEADS_ONLINE_SKIP_CSV_SENT on: without it the screen offers every
  transaction ever written, including the years already reported through the
  file feed. Submitting those is not harmful -- LeadsOnline answer "Transaction
  already exists" (error 13) and the rows settle correctly -- but it is a long
  list and a great many pointless round trips.

  This happened at Lucky Jewelry: the option was on after the upgrade and off
  by the time the first export ran, so 1,232 rows were offered where a handful
  were due, and 25 of the 26 sent came back as duplicates. Nothing was
  double-reported, and nothing in the log said why.

  Deliberately a notice rather than a question, and deliberately silent when
  there is nothing to say: it appears only when the option is off AND the store
  actually has CSV history to hide. A store that never used the file feed never
  sees it. }
procedure TfrmLeadsOnlineSoapExport.WarnIfCsvSkipOff;
var
  Q: TFDQuery;
  N: Integer;
begin
  if FWarnedCsvSkipOff or DM.qryStoreLEADS_ONLINE_SKIP_CSV_SENT.AsBoolean then
    Exit;

  N := 0;
  try
    Q := OpenSQL(SQLCandidatesCsvAlreadyReported);
    try
      if not Q.Eof then
        N := Q.Fields[0].AsInteger;
    finally
      Q.Free;
    end;
  except
    // A diagnostic must never be the thing that stops the export screen
    // opening. If the count cannot be taken, say nothing.
    Exit;
  end;

  if N = 0 then
    Exit;

  FWarnedCsvSkipOff := True;
  PawnWarn(Format('This list includes %d transaction(s) that the CSV export ' +
                  'has already reported to LeadsOnline.', [N]) + sLineBreak + sLineBreak +
           'They are shown because "Do not resend what the CSV export already ' +
           'sent" is switched OFF for this store.' + sLineBreak + sLineBreak +
           'Sending them again does no harm — LeadsOnline will answer that it ' +
           'already has them — but it is a great deal of waiting for nothing.' +
           sLineBreak + sLineBreak +
           'To hide them, switch that option on in LeadsOnline Settings and ' +
           'press Refresh.');
end;

procedure TfrmLeadsOnlineSoapExport.LoadCandidates;
var
  Q: TFDQuery;
  Prev, SkipCsv: string;
begin
  // Self-sufficient on purpose. This used to rely on FormShow having run first,
  // and when OnShow was not wired in the .dfm every path through here died with
  // "cannot perform this operation on a closed dataset" -- a confusing symptom
  // a long way from its cause. Building the structure on demand costs nothing
  // and removes the ordering dependency entirely.
  if not clnTickets.Active then
    BuildGridStructure;

  // A reload always shows the whole list again -- leaving the post-run filter
  // on would make a fresh Refresh look like it found almost nothing.
  ShowOnlySelected(False);

  Screen.Cursor := crHourGlass;
  try
    // The CSV-already-sent exclusion is a stored per-store setting rather than
    // a control on this screen: it is decided once when a store moves onto the
    // web service, and an operator running the daily export has no way to judge
    // it. Configured in LeadsOnline Settings.
    SkipCsv := '';
    if DM.qryStoreLEADS_ONLINE_SKIP_CSV_SENT.AsBoolean then
      SkipCsv := SQLCandidatesSkipCsvSent;

    if rbSendDateRange.Checked then
      Q := OpenForDateRange(SQLCandidatesBase + SkipCsv + SQLCandidatesDateFilter + SQLCandidatesOrder,
                            edFDate.Date, edTDate.Date)
    else
      Q := OpenSQL(SQLCandidatesBase + SkipCsv + SQLCandidatesOrder);
    try
      clnTickets.DisableControls;
      try
        clnTickets.EmptyDataSet;
        while not Q.Eof do
        begin
          clnTickets.Append;
          clnTickets.FieldByName(ColSelected).AsBoolean := True;
          clnTickets.FieldByName('TRANSACTION_NO').AsInteger := Q.FieldByName('TRANSACTION_NO').AsInteger;
          clnTickets.FieldByName('TRAN_DATE').AsDateTime := Q.FieldByName('TRAN_DATE').AsDateTime;
          clnTickets.FieldByName('TRAN_TYPE').AsString := Q.FieldByName('TRAN_TYPE').AsString;
          clnTickets.FieldByName('TRAN_TICKET_NO').AsString := Q.FieldByName('TRAN_TICKET_NO').AsString;
          clnTickets.FieldByName('CUSTOMER').AsString := Q.FieldByName('CUSTOMER').AsString;
          clnTickets.FieldByName('ITEM_COUNT').AsInteger := Q.FieldByName('ITEM_COUNT').AsInteger;
          clnTickets.FieldByName(ColItemImages).AsInteger := Q.FieldByName(ColItemImages).AsInteger;
          clnTickets.FieldByName(ColIdImages).AsInteger := Q.FieldByName(ColIdImages).AsInteger;

          // Carry a previous failure forward so the operator can see WHY this
          // row is still here rather than having to submit it to find out.
          if (not Q.FieldByName('LAST_ERROR_CODE').IsNull) and
             IsHeldCode(Q.FieldByName('LAST_ERROR_CODE').AsInteger) then
          begin
            clnTickets.FieldByName(ColOutcome).AsString := Format('%s (%d)',
              [OutcomePhotosPending, Q.FieldByName(ColItemImages).AsInteger +
                                     Q.FieldByName(ColIdImages).AsInteger]);
            clnTickets.FieldByName(ColDetail).AsString :=
              'LeadsOnline already has this ticket. Only its photos will be sent.';
          end
          else if not Q.FieldByName('LAST_ERROR_CODE').IsNull then
          begin
            Prev := Trim(Q.FieldByName('LAST_ERROR_RESPONSE').AsString);
            clnTickets.FieldByName(ColOutcome).AsString := OutcomeFailed;
            clnTickets.FieldByName(ColDetail).AsString :=
              'Previous attempt: ' + LeadsOnlineErrorText(
                Q.FieldByName('LAST_ERROR_CODE').AsInteger, Prev);
          end;
          clnTickets.Post;
          Q.Next;
        end;
        clnTickets.First;
      finally
        clnTickets.EnableControls;
      end;
    finally
      Q.Free;
    end;

    UpdateCountLabel;
  finally
    Screen.Cursor := crDefault;
  end;

  // After the cursor is restored and the list is on screen, so the notice
  // appears over something the operator can already see and act on.
  WarnIfCsvSkipOff;
end;

{ Which column was actually clicked.

  The Column passed to OnCellClick cannot be trusted here, because the grid runs
  with dgRowSelect: in row-select mode TDBGrid keeps no current column, so it
  reports the FIRST one for a click anywhere on the row -- and the first one is
  the tick box. Every click therefore toggled the row, which is precisely the
  bug this exists to fix.

  Hit-testing the live cursor position is reliable at this moment because the
  event is raised from the grid's own mouse handling, with the pointer still
  where the operator put it. Returns nil if the click landed on the indicator
  strip, a title, or past the last column. }
function TfrmLeadsOnlineSoapExport.ClickedColumn: TColumn;
var
  Pt: TPoint;
  Cell: TGridCoord;
  Idx: Integer;
begin
  Result := nil;
  Pt := grdTickets.ScreenToClient(Mouse.CursorPos);
  Cell := grdTickets.MouseCoord(Pt.X, Pt.Y);

  Idx := Cell.X;
  if dgIndicator in grdTickets.Options then
    Dec(Idx);

  if (Cell.Y > 0) and (Idx >= 0) and (Idx < grdTickets.Columns.Count) then
    Result := grdTickets.Columns[Idx];
end;

procedure TfrmLeadsOnlineSoapExport.grdTicketsCellClick(Column: TColumn);
var
  Clicked: TColumn;
begin
  // Click the tick column to include/exclude a row.
  //
  // Not while the post-run filter is showing only the selected rows: unticking
  // would fail the filter and the row would vanish from the results the
  // operator is reading. Refresh (or Check all / Clear all) brings the whole
  // list back and re-enables ticking.
  if FRunning or FShowOnlySelected then
    Exit;

  // Column is ignored on purpose -- see ClickedColumn.
  Clicked := ClickedColumn;
  if (Clicked = nil) or (not SameText(Clicked.FieldName, ColSelected)) then
    Exit;

  clnTickets.Edit;
  clnTickets.FieldByName(ColSelected).AsBoolean := not clnTickets.FieldByName(ColSelected).AsBoolean;
  clnTickets.Post;
  UpdateCountLabel;
end;

procedure TfrmLeadsOnlineSoapExport.grdTicketsDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  Outcome: string;
begin
  // The tick column is a boolean; drawn as a box it reads at a glance, where
  // "True"/"False" text does not.
  if SameText(Column.FieldName, ColSelected) then
  begin
    // Greyed while the results filter is on, because ticking is disabled there
    // -- a box that looks clickable but ignores clicks is worse than one that
    // plainly is not.
    if FShowOnlySelected then
      grdTickets.Canvas.Brush.Color := clBtnFace;
    grdTickets.Canvas.FillRect(Rect);
    DrawCheckBox(grdTickets.Canvas, Rect, 0.6,
                 clnTickets.FieldByName(ColSelected).AsBoolean,
                 (gdSelected in State) and (not FShowOnlySelected));
    Exit;
  end;

  if SameText(Column.FieldName, ColOutcome) then
  begin
    Outcome := clnTickets.FieldByName(ColOutcome).AsString;
    if Outcome = OutcomeFailed then
      grdTickets.Canvas.Font.Color := clRed
    else if (Outcome = OutcomeSent) or (Outcome = OutcomeAlready) or
            (Outcome = OutcomePhotosSent) then
      grdTickets.Canvas.Font.Color := clGreen
    else if (Outcome = OutcomeTooOld) or (Outcome = OutcomeSkipped) then
      // Settled, but nothing was reported -- neither success nor a problem to
      // chase, so it should not read as either.
      grdTickets.Canvas.Font.Color := clGrayText;
  end;
  grdTickets.DefaultDrawColumnCell(Rect, DataCol, Column, State);
end;

procedure TfrmLeadsOnlineSoapExport.clnTicketsFilterRecord(DataSet: TDataSet;
  var Accept: Boolean);
begin
  // A Pascal filter rather than a Filter expression string: the field is a
  // boolean in a memtable, and expression-parser behaviour for booleans varies
  // enough that this is one less thing to be wrong at a customer site.
  Accept := (not FShowOnlySelected) or
            DataSet.FieldByName(ColSelected).AsBoolean;
end;

procedure TfrmLeadsOnlineSoapExport.ShowOnlySelected(AValue: Boolean);
begin
  if FShowOnlySelected = AValue then
    Exit;
  FShowOnlySelected := AValue;
  if clnTickets.Active then
  begin
    clnTickets.Filtered := AValue;
    clnTickets.First;
  end;
  UpdateCountLabel;
end;

function TfrmLeadsOnlineSoapExport.SelectedCount: Integer;
var
  BM: TBookmark;
begin
  Result := 0;
  if (not clnTickets.Active) or clnTickets.IsEmpty then
    Exit;

  BM := clnTickets.GetBookmark;
  clnTickets.DisableControls;
  try
    clnTickets.First;
    while not clnTickets.Eof do
    begin
      if clnTickets.FieldByName(ColSelected).AsBoolean then
        Inc(Result);
      clnTickets.Next;
    end;
    if clnTickets.BookmarkValid(BM) then
      clnTickets.GotoBookmark(BM);
  finally
    clnTickets.EnableControls;
    clnTickets.FreeBookmark(BM);
  end;
end;

function TfrmLeadsOnlineSoapExport.SelectedRecentCount: Integer;
var
  BM: TBookmark;
  Cutoff: TDateTime;
begin
  Result := 0;
  if (not clnTickets.Active) or clnTickets.IsEmpty then
    Exit;

  Cutoff := IncMonth(Date, -RecentExclusionMonths);

  BM := clnTickets.GetBookmark;
  clnTickets.DisableControls;
  try
    clnTickets.First;
    while not clnTickets.Eof do
    begin
      if clnTickets.FieldByName(ColSelected).AsBoolean and
         (not clnTickets.FieldByName('TRAN_DATE').IsNull) and
         (clnTickets.FieldByName('TRAN_DATE').AsDateTime >= Cutoff) then
        Inc(Result);
      clnTickets.Next;
    end;
    if clnTickets.BookmarkValid(BM) then
      clnTickets.GotoBookmark(BM);
  finally
    clnTickets.EnableControls;
    clnTickets.FreeBookmark(BM);
  end;
end;

procedure TfrmLeadsOnlineSoapExport.UpdateCountLabel;
begin
  // "3 of 214 ticked" rather than a bare total: with Check all / Clear all the
  // number that matters is how many are about to be SENT, and on a store with
  // years of history those two numbers are wildly different.
  //
  // While the run filter is on, "of N" would compare the list against itself
  // and always read "3 of 3", which says nothing -- so say what is on screen
  // instead.
  if FShowOnlySelected then
    lblCount.Caption := Format('showing %d selected', [clnTickets.RecordCount])
  else
    lblCount.Caption := Format('%d of %d ticked',
      [SelectedCount, clnTickets.RecordCount]);
  lblCount.Left := lblCount.Parent.ClientWidth - lblCount.Width - 24;
end;

procedure TfrmLeadsOnlineSoapExport.SetAllSelected(AValue: Boolean);
var
  BM: TBookmark;
begin
  if not clnTickets.Active then
    Exit;

  // Re-selecting is a whole-list operation, so bring the whole list back first.
  // Otherwise "Clear all" while the post-run filter is on would empty the grid
  // in front of the operator -- technically correct, alarming in practice.
  ShowOnlySelected(False);

  if clnTickets.IsEmpty then
    Exit;

  // Keep the row the operator was looking at, and do the whole sweep with the
  // grid detached so it repaints once instead of once per row.
  BM := clnTickets.GetBookmark;
  clnTickets.DisableControls;
  try
    clnTickets.First;
    while not clnTickets.Eof do
    begin
      if clnTickets.FieldByName(ColSelected).AsBoolean <> AValue then
      begin
        clnTickets.Edit;
        clnTickets.FieldByName(ColSelected).AsBoolean := AValue;
        clnTickets.Post;
      end;
      clnTickets.Next;
    end;
    if clnTickets.BookmarkValid(BM) then
      clnTickets.GotoBookmark(BM);
  finally
    clnTickets.EnableControls;
    clnTickets.FreeBookmark(BM);
  end;
  UpdateCountLabel;
end;

procedure TfrmLeadsOnlineSoapExport.btnCheckAllClick(Sender: TObject);
begin
  SetAllSelected(True);
end;

procedure TfrmLeadsOnlineSoapExport.btnClearAllClick(Sender: TObject);
begin
  SetAllSelected(False);
end;

// Greyed out rather than hidden while a run is in progress or nothing is
// ticked, so the item's existence is discoverable but it cannot fire at a
// moment when "the selection" is ambiguous.
procedure TfrmLeadsOnlineSoapExport.popMnuGridPopup(Sender: TObject);
begin
  ExcludeSelected1.Enabled := (not FRunning) and (SelectedCount > 0);
end;

{ Marks the ticked transactions as never-to-be-sent.

  This is the answer to a store joining the web service with decades of history:
  most of it is far older than LeadsOnline will accept, and nothing removes a
  transaction from the candidate list until the service has answered about it,
  so without this the genuinely-unsent rows stay buried under thousands that can
  never succeed.

  The confirmation counts RECENT transactions separately and on purpose. This
  one menu item does two very different things: excluding a 2001 pawn is
  housekeeping, while excluding last week's means a transaction that never
  reaches law enforcement. A single "are you sure?" for both teaches people to
  click through the one that matters. }
procedure TfrmLeadsOnlineSoapExport.ExcludeSelected1Click(Sender: TObject);
var
  Total, Recent, Done: Integer;
  Msg: string;
  Qry: TFDQuery;
  BM: TBookmark;
begin
  if FRunning then
    Exit;

  Total := SelectedCount;
  if Total = 0 then
  begin
    PawnInfo('Tick the transactions to exclude first.');
    Exit;
  end;

  Recent := SelectedRecentCount;

  Msg := Format('Never send %d transaction(s) to LeadsOnline?', [Total]) +
         sLineBreak + sLineBreak +
         'They will stop appearing in this list and will not be sent, now or later.';

  if Recent > 0 then
    Msg := Msg + sLineBreak + sLineBreak +
           Format('WARNING: %d of them %s from the last %d months.',
                  [Recent, IfThen(Recent = 1, 'is', 'are'), RecentExclusionMonths]) +
           sLineBreak +
           'Recent transactions are normally reportable. Excluding one means it ' +
           'is never reported to law enforcement.';

  if not PawnConfirm(Msg) then
    Exit;

  Done := 0;
  Qry := NewQuery(SQLExcludeTransaction);
  try
    Qry.ParamByName('TransactionNo').DataType := ftInteger;
    Qry.ParamByName('Reason').DataType := ftString;
    Qry.ParamByName('Reason').AsString := ExcludeReasonOperator;

    BM := clnTickets.GetBookmark;
    clnTickets.DisableControls;
    try
      clnTickets.First;
      while not clnTickets.Eof do
        begin
          if clnTickets.FieldByName(ColSelected).AsBoolean then
            begin
              Qry.ParamByName('TransactionNo').AsInteger := clnTickets.FieldByName('TRANSACTION_NO').AsInteger;
              Qry.ExecSQL;
              Inc(Done);
            end;
          clnTickets.Next;
        end;
      if clnTickets.BookmarkValid(BM) then
        clnTickets.GotoBookmark(BM);
    finally
      clnTickets.EnableControls;
      clnTickets.FreeBookmark(BM);
    end;
  finally
    Qry.Free;
  end;

  // Reload rather than delete the rows in place: the candidate query is the one
  // definition of what is still sendable, and re-running it proves the
  // exclusions took rather than merely assuming they did.
  LoadCandidates;

  PawnInfo(Format('%d transaction(s) will no longer be sent to LeadsOnline.', [Done]));
end;

procedure TfrmLeadsOnlineSoapExport.SetRunning(AValue: Boolean);
begin
  FRunning := AValue;
  btnSubmit.Enabled := not AValue;
  btnRefresh.Enabled := not AValue;
  btnCheckAll.Enabled := not AValue;
  btnClearAll.Enabled := not AValue;
  // Freeze the whole scope group while sending -- changing the selection
  // mid-run would reload the grid out from under the loop.
  gbExportTranSelection.Enabled := not AValue;
  // The window answers clicks in the middle of a ticket, so Cancel works
  // between photos (beta review item 26). The grid takes none: a click on
  // another row would move the row the result is written to. Nor do the
  // buttons that open other screens.
  grdTickets.Enabled := not AValue;
  bnViewSentTickets.Enabled := not AValue;
  btnNotifyNoTransactions.Enabled := not AValue;
  pbSubmit.Visible := AValue;
  // The icon changes with the caption: a Cancel with the exit door icon was
  // easy to take for Close (user request, beta review item 26).
  if AValue then
  begin
    btnExit.Caption := ' &Cancel';
    btnExit.ImageName := 'Cancel3';
  end
  else
  begin
    btnExit.Caption := ' &Close';
    btnExit.ImageName := 'actExit';
    lblProgress.Caption := '';
  end;
end;

procedure TfrmLeadsOnlineSoapExport.SetRowOutcome(const AOutcome, ADetail: string);
begin
  clnTickets.Edit;
  clnTickets.FieldByName(ColOutcome).AsString := AOutcome;
  clnTickets.FieldByName(ColDetail).AsString := Copy(ADetail, 1, 250);
  clnTickets.Post;
end;

procedure TfrmLeadsOnlineSoapExport.RecordSubmission(ATransactionNo: Integer;
  const ATicketType, ATicketNumber, ATicketDateTime: string; AErrorCode: Integer;
  const AErrorResponse: string; AIsVoid: Boolean);
var
  Q: TFDQuery;
begin
  if FSandboxRun then
    Exit;   // a test send: nothing saved, the ticket stays listed for the real send
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := DM.ConnFB;
    Q.SQL.Text := SQLRecordSubmission;
    Q.ParamByName('TransactionNo').AsInteger := ATransactionNo;
    Q.ParamByName('TicketType').AsString := ATicketType;
    Q.ParamByName('TicketNumber').AsString := ATicketNumber;
    Q.ParamByName('TicketDateTime').AsString := ATicketDateTime;
    Q.ParamByName('ErrorCode').AsInteger := AErrorCode;
    Q.ParamByName('ErrorResponse').AsString := Copy(Trim(AErrorResponse), 1, 500);
    Q.ParamByName('IsVoid').AsBoolean := AIsVoid;
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

procedure TfrmLeadsOnlineSoapExport.RecordImageSent(ATransactionNo, AImagesDataNo: Integer;
  const ACategory: string; AItemIndex: Integer; AItemIndexNull: Boolean;
  const AServerFilename: string; AErrorCode: Integer; const AErrorResponse: string);
var
  Q: TFDQuery;
begin
  if FSandboxRun then
    Exit;   // a test send: the photos go again on the real send
  Q := NewQuery(SQLRecordImageSent);
  try
    Q.ParamByName('TransactionNo').AsInteger := ATransactionNo;
    Q.ParamByName('ImagesDataNo').AsInteger := AImagesDataNo;
    Q.ParamByName('ImageCategory').AsString := ACategory;
    if AItemIndexNull then
      Q.ParamByName('ItemIndex').Clear
    else
      Q.ParamByName('ItemIndex').AsInteger := AItemIndex;
    Q.ParamByName('ServerFilename').AsString := Copy(Trim(AServerFilename), 1, 255);
    Q.ParamByName('ErrorCode').AsInteger := AErrorCode;
    Q.ParamByName('ErrorResponse').AsString := Copy(Trim(AErrorResponse), 1, 500);
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

procedure TfrmLeadsOnlineSoapExport.UploadImagesFor(AClient: TLeadsOnlineClient;
  ATransactionNo: Integer; AKey: TicketKey; out ASent, AFailed: Integer;
  out ATransportError: string);
var
  Q: TFDQuery;
  Bytes: TBytes;
  Category: string;
  Cat: ImageCategory;
  ItemIndex, SentIndex, ImagesDataNo: Integer;
  IndexIsNull: Boolean;
  Res: TLeadsOnlineResult;
  Err: string;
  ConsecutiveFail: Integer;
begin
  ASent := 0;
  AFailed := 0;
  ATransportError := '';
  ConsecutiveFail := 0;

  if not Assigned(GetImageBytesProc) then
    Exit;   // storage layer not bound; nothing sensible to do

  Q := NewQuery(SQLTicketImages);
  try
    Q.ParamByName('TransactionNo').DataType := ftInteger;
    Q.ParamByName('TransactionNo').AsInteger := ATransactionNo;
    Q.Open;

    // Cancel is honoured BETWEEN images, not just between tickets. Each upload
    // carries the client's own retry, so a ticket with several photos on a dead
    // line would otherwise ignore the button for minutes and read as a hang.
    // A click only reaches FCancelled when messages are let through: here (a
    // click during the ticket itself) and after each photo below. Until beta
    // review item 26 neither was, and Cancel waited for the whole ticket.
    Application.ProcessMessages;
    while (not Q.Eof) and (not FCancelled) and
          (ConsecutiveFail < MaxConsecutiveImageFailures) do
    begin
      ImagesDataNo := Q.FieldByName('IMAGES_DATA_NO').AsInteger;
      Category := Q.FieldByName('IMAGE_CATEGORY').AsString;
      IndexIsNull := Q.FieldByName('ITEM_INDEX').IsNull;
      ItemIndex := Q.FieldByName('ITEM_INDEX').AsInteger;
      // itemIndex is meaningless for a customer photo; their spec says it
      // applies only to ImageCategory.Item, so send a definite 0 rather than
      // whatever a NULL field happens to read back as.
      if IndexIsNull then
        SentIndex := 0
      else
        SentIndex := ItemIndex;

      if SameText(Category, 'CustomerID') then
        Cat := ImageCategory.CustomerID
      else
        Cat := ImageCategory.Item;

      // Original bytes through the pluggable layer, so this works the same
      // whether the store keeps images in the database or on disk -- and
      // without re-encoding what the camera produced.
      Bytes := GetImageBytesProc(ImagesDataNo);

      if Length(Bytes) = 0 then
      begin
        // The row exists but the file does not. Recorded so it is visible
        // rather than silently skipped on every future run. A missing file says
        // nothing about the line, so it does not count toward the give-up rule.
        Inc(AFailed);
        RecordImageSent(ATransactionNo, ImagesDataNo, Category, ItemIndex, IndexIsNull,
                        '', -1, 'The image file could not be found or is empty.');
      end
      else if AClient.TryUploadImage(AKey, Bytes, Cat, SentIndex, Res, Err) then
      begin
        // Reached the service, whatever it said -- so the line is up and any
        // earlier transport failure was a one-off.
        ConsecutiveFail := 0;
        if Res.Succeeded then
        begin
          // On success their errorResponse carries the server's filename for
          // the image -- the only handle DeleteImage will accept later.
          Inc(ASent);
          RecordImageSent(ATransactionNo, ImagesDataNo, Category, ItemIndex, IndexIsNull,
                          Res.ErrorResponse, 0, '');
        end
        else
        begin
          Inc(AFailed);
          RecordImageSent(ATransactionNo, ImagesDataNo, Category, ItemIndex, IndexIsNull,
                          '', Res.ErrorCode, Res.Text);
        end;
      end
      else
      begin
        // Never reached the service. Nothing recorded, for the same reason a
        // ticket is not: we do not know whether they got it, and leaving no row
        // means the next run offers it again (as Photos pending).
        Inc(AFailed);
        Inc(ConsecutiveFail);
        ATransportError := Err;
      end;

      Application.ProcessMessages;   // a Cancel click, between photos
      Q.Next;
    end;

    // Photos not tried (Cancel, or the line went down) count as failed, so the
    // row does not read "sent" while some are still to go. They go next run.
    while not Q.Eof do
    begin
      Inc(AFailed);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function TfrmLeadsOnlineSoapExport.SubmitOne(AClient: TLeadsOnlineClient;
  ATransactionNo: Integer; out ATransportError: string): TSubmitOutcome;
var
  Header, Items, Stones, Held: TFDQuery;
  T: Ticket;
  Res: TLeadsOnlineResult;
  Err, TicketTypeName, TicketNumber, TicketDateTime, ImgTransportErr: string;
  Reached, IsVoid: Boolean;
  ImgSent, ImgFailed: Integer;
begin
  ATransportError := '';

  // Already held by LeadsOnline (decided from the history, not the grid): the
  // ticket is not sent again, only the photos that have not gone.
  Held := OpenForTransaction(SQLHeldTicketKey, ATransactionNo);
  try
    if not Held.IsEmpty then
      Exit(SubmitPhotosOnly(AClient, ATransactionNo, Held, ATransportError));
  finally
    Held.Free;
  end;

  Header := nil; Items := nil; Stones := nil; T := nil;
  try
    Header := OpenForTransaction(SQLTicketHeader, ATransactionNo);
    if Header.IsEmpty then
    begin
      // Not an error: the selection filter allows only P and U, so an empty
      // header means the row changed underneath us.
      SetRowOutcome(OutcomeSkipped, 'Transaction is no longer a pawn or purchase.');
      Exit(soSkipped);
    end;

    Items := OpenForTransaction(SQLTicketItems, ATransactionNo);
    Stones := OpenForTransaction(SQLTicketStones, ATransactionNo);

    try
      T := TLeadsOnlineTicketMapper.BuildTicket(Header, Items, Stones);
    except
      on E: ELeadsOnlineMapping do
      begin
        SetRowOutcome(OutcomeSkipped, E.Message);
        Exit(soSkipped);
      end;
    end;

    // Capture the key EXACTLY as built, before sending: this is what goes in
    // the log, and it is the only handle on the ticket afterwards.
    // Spelled out rather than taken from RTTI: this string is persisted as half
    // the ticket key and must keep meaning exactly what was sent, independent of
    // how the generated proxy happens to name its enum members.
    case T.key.ticketType of
      TicketType.Pawn: TicketTypeName := 'Pawn';
      TicketType.Buy:  TicketTypeName := 'Buy';
    else
      TicketTypeName := '';
    end;
    TicketNumber := T.key.ticketnumber;
    TicketDateTime := T.key.ticketDateTime;
    IsVoid := T.isVoid;

    // TrySubmitTransaction retries transport failures INLINE (same ticket,
    // nothing else sent in between), which is the only retry the vendor's
    // duplicate-suppression rule makes safe.
    Reached := AClient.TrySubmitTransaction(T, Res, Err);

    if not Reached then
    begin
      // Never got a Response. Deliberately NOT logged as an attempt: we do not
      // know whether LeadsOnline saw it, and writing a failure row would make
      // the next run resend it -- which is correct -- while writing a success
      // row would lose it forever. Because nothing is recorded, this row simply
      // reappears in the candidate list next time: the selection query IS the
      // retry queue, which is why there is no pending table.
      SetRowOutcome(OutcomeFailed, Err);
      ATransportError := Err;
      Exit(soUnreachable);
    end;

    RecordSubmission(ATransactionNo, TicketTypeName, TicketNumber, TicketDateTime,
                     Res.ErrorCode, Res.ErrorResponse, IsVoid);

    if Res.Succeeded or ResultIsAlreadyAccepted(Res) then
    begin
      // Images go up in the same run, immediately, using the key just sent --
      // one operator action for the whole job. They are attempted for an
      // already-held ticket too: the ticket exists on their side either way,
      // and its photos may never have made it.
      // A photo that did not go keeps the ticket listed as Photos pending.
      UploadImagesFor(AClient, ATransactionNo, T.key, ImgSent, ImgFailed, ImgTransportErr);

      if ResultIsAlreadyAccepted(Res) then
        SetRowOutcome(OutcomeAlready, DescribeImages(ImgSent, ImgFailed, Res.Text))
      else
        SetRowOutcome(OutcomeSent, DescribeImages(ImgSent, ImgFailed, ''));
      Result := soAccepted;
    end
    else if Res.ErrorCode = LeadsErrTicketDateOutOfRange then
    begin
      // Settled, not failed: the transaction will never get younger. Shown as a
      // decision rather than in red, and filtered out of the candidate list from
      // here on so it stops presenting itself as work to do.
      SetRowOutcome(OutcomeTooOld, Res.Text);
      Result := soRejected;
    end
    else
    begin
      // A rejection is about THIS ticket (a bad field, a missing value). It says
      // nothing about the next one, so the run carries on.
      SetRowOutcome(OutcomeFailed, Res.Text);
      Result := soRejected;
    end;
  finally
    T.Free;
    Stones.Free;
    Items.Free;
    Header.Free;
  end;
end;

function TfrmLeadsOnlineSoapExport.SubmitPhotosOnly(AClient: TLeadsOnlineClient;
  ATransactionNo: Integer; AHeldKey: TDataSet; out ATransportError: string): TSubmitOutcome;
var
  Key: TicketKey;
  TypeName: string;
  ImgSent, ImgFailed: Integer;
const
  HeldPrefix = 'Ticket already sent';
begin
  ATransportError := '';
  // The key exactly as it was sent (see SQLRecordSubmission), never rebuilt
  // from the transaction: an edited ticket number would address a ticket
  // LeadsOnline never saw.
  Key := TicketKey.Create;
  try
    TypeName := Trim(AHeldKey.FieldByName('TICKET_TYPE').AsString);
    if SameText(TypeName, 'Pawn') then
      Key.ticketType := TicketType.Pawn
    else if SameText(TypeName, 'Buy') then
      Key.ticketType := TicketType.Buy
    else
    begin
      SetRowOutcome(OutcomeSkipped, 'The saved ticket type "' + TypeName + '" is not known.');
      Exit(soSkipped);
    end;
    Key.ticketnumber := AHeldKey.FieldByName('TICKET_NUMBER').AsString;
    Key.ticketDateTime := AHeldKey.FieldByName('TICKET_DATETIME').AsString;

    UploadImagesFor(AClient, ATransactionNo, Key, ImgSent, ImgFailed, ATransportError);
  finally
    Key.Free;
  end;

  if (ImgSent = 0) and (ImgFailed = 0) then
  begin
    // Another PC sent them since the list was loaded.
    SetRowOutcome(OutcomeAlready, HeldPrefix + ' — no photos left to send');
    Result := soSkipped;
  end
  else if ImgFailed = 0 then
  begin
    SetRowOutcome(OutcomePhotosSent, DescribeImages(ImgSent, 0, HeldPrefix));
    Result := soAccepted;
  end
  else
  begin
    // Stays listed as Photos pending for the next run.
    SetRowOutcome(OutcomeFailed, DescribeImages(ImgSent, ImgFailed, HeldPrefix));
    if (ImgSent = 0) and (ATransportError <> '') then
      Result := soUnreachable   // counts toward stopping the run when the line is down
    else
      Result := soRejected;
  end;
end;

procedure TfrmLeadsOnlineSoapExport.btnSubmitClick(Sender: TObject);
var
  Total, Done, Ok, Failed: Integer;
  TranNo, StoreId, ConsecutiveUnreachable: Integer;
  BM: TBookmark;
  Client: TLeadsOnlineClient;
  Unreachable: Boolean;
  TransportErr, LastTransportErr: string;
begin
  if clnTickets.IsEmpty then
  begin
    PawnInfo('There is nothing to submit for this date range.');
    Exit;
  end;
  if not CredentialsConfigured then
    Exit;
  // Validated once, before the loop. Doing it per ticket would put one modal
  // dialog in front of the operator for every row in the run.
  if not StoreIdOrComplain(StoreId) then
    Exit;

  Total := SelectedCount;
  if Total = 0 then
  begin
    PawnInfo('No transactions are ticked.');
    Exit;
  end;

  // No "are you sure" here on purpose. Ticking the rows is the confirmation --
  // the operator has already said which transactions go, and lblSandbox states
  // which endpoint they go to for as long as the form is open. A second prompt
  // in front of a deliberate act only teaches people to dismiss prompts.

  // Narrow the grid to exactly what is going out, before the first call. The
  // rows being worked stay on screen instead of scrolling away among the
  // thousands that were not ticked.
  ShowOnlySelected(True);

  FCancelled := False;
  SetRunning(True);
  Done := 0; Ok := 0; Failed := 0;
  ConsecutiveUnreachable := 0;
  Unreachable := False;
  LastTransportErr := '';
  pbSubmit.Position := 0;
  pbSubmit.Max := Total;
  // One client for the whole run: one connection, and the endpoint/credentials
  // are resolved once rather than per ticket.
  FSandboxRun := DM.qryStoreLEADS_ONLINE_USE_SANDBOX.AsBoolean;
  Client := TLeadsOnlineClient.Create(StoreId,
              Trim(DM.qryStoreLEADS_ONLINE_API_USER.AsString),
              DM.qryStoreLEADS_ONLINE_API_PASSWORD.AsString,
              FSandboxRun);
  try
    clnTickets.DisableControls;
    try
      clnTickets.First;
      while (not clnTickets.Eof) and (not FCancelled) do
      begin
        if clnTickets.FieldByName(ColSelected).AsBoolean then
        begin
          TranNo := clnTickets.FieldByName('TRANSACTION_NO').AsInteger;
          Inc(Done);
          lblProgress.Caption := Format('Submitting %d of %d  (ticket %s)',
            [Done, Total, clnTickets.FieldByName('TRAN_TICKET_NO').AsString]);
          pbSubmit.Position := Done;
          // Paint the progress -- and, on the first ticket, the Cancel caption --
          // before the call below holds the window. It used to show only after
          // the first ticket, so with one ticket there was never a Cancel
          // (beta review item 26).
          Application.ProcessMessages;

          BM := clnTickets.GetBookmark;
          try
            clnTickets.EnableControls;   // let the row repaint as it is worked
            try
              case SubmitOne(Client, TranNo, TransportErr) of
                soAccepted:
                  begin
                    Inc(Ok);
                    ConsecutiveUnreachable := 0;
                  end;
                soUnreachable:
                  begin
                    Inc(Failed);
                    Inc(ConsecutiveUnreachable);
                    LastTransportErr := TransportErr;
                  end;
                soSkipped:
                  ConsecutiveUnreachable := 0;
              else
                // soRejected
                Inc(Failed);
                ConsecutiveUnreachable := 0;
              end;
            finally
              clnTickets.DisableControls;
            end;
            if clnTickets.BookmarkValid(BM) then
              clnTickets.GotoBookmark(BM);
          finally
            clnTickets.FreeBookmark(BM);
          end;
          Application.ProcessMessages;   // keeps Cancel responsive

          // The line is down. Stop rather than spend 30 seconds per remaining
          // ticket discovering the same thing: with 40 tickets left that is
          // twenty minutes of a frozen-looking window, and nothing is gained --
          // none of them were recorded, so they all stay listed for next time.
          if ConsecutiveUnreachable >= MaxConsecutiveUnreachable then
          begin
            Unreachable := True;
            Break;
          end;
        end;
        clnTickets.Next;
      end;
    finally
      clnTickets.EnableControls;
    end;
  finally
    Client.Free;
    SetRunning(False);
    // Back to the top: the loop ends on the last row, which leaves the grid
    // scrolled to the bottom with the results the operator wants to read now
    // sitting off-screen above.
    if clnTickets.Active and (not clnTickets.IsEmpty) then
      clnTickets.First;
  end;

  if Unreachable then
  begin
    // Diagnose only now, once, when it actually matters -- and say plainly that
    // nothing was lost, because "Failed" on 30 rows looks alarming otherwise.
    Screen.Cursor := crHourGlass;
    try
      TransportErr := DiagnoseEndpoint(
        IfThen(FSandboxRun, LeadsOnlineSandboxURL, LeadsOnlineProductionURL));
    finally
      Screen.Cursor := crDefault;
    end;
    PawnError(
      'Stopped: LeadsOnline could not be reached.' + sLineBreak + sLineBreak +
      TransportErr + sLineBreak + sLineBreak +
      Format('%d transaction(s) were accepted before the connection failed. ' +
             'Nothing else was sent and nothing was lost — every remaining ' +
             'transaction is still listed here and will be sent next time you ' +
             'run this. There is no need to send today; run it again when the ' +
             'connection is working.', [Ok]) +
      IfThen(LastTransportErr = '', '',
             sLineBreak + sLineBreak + 'First error: ' + LastTransportErr));
  end
  else if FCancelled then
    PawnWarn(Format('Cancelled after %d of %d.%s%s accepted, %s failed.',
      [Done, Total, sLineBreak, Ok.ToString, Failed.ToString]) + SandboxNote)
  else if Failed = 0 then
    PawnInfo(Format('All %d transaction(s) accepted by LeadsOnline.', [Ok]) + SandboxNote)
  else
    PawnWarn(Format('%d accepted, %d failed.%s%s',
      [Ok, Failed, sLineBreak + sLineBreak,
       'Failed rows keep their reason in the grid and stay selectable for a retry.']) +
      SandboxNote);
end;

function TfrmLeadsOnlineSoapExport.SandboxNote: string;
begin
  if FSandboxRun then
    Result := sLineBreak + sLineBreak +
      'SANDBOX: this was the LeadsOnline test system. Nothing was reported to ' +
      'law enforcement and nothing was saved here, so these transactions stay ' +
      'on the list for the real send.'
  else
    Result := '';
end;

end.
