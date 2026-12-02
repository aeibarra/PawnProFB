program RBReceiptTest;

uses
  Winapi.Windows,
  Vcl.Forms,
  RBReceiptTestMain in 'RBReceiptTestMain.pas' {frmRBReceiptTest};

begin
  // PawnPro runs per-monitor DPI aware: print in the same mode.
  SetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfrmRBReceiptTest, frmRBReceiptTest);
  Application.Run;
end.
