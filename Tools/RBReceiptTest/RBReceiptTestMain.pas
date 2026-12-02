unit RBReceiptTestMain;

{ Test only, not part of PawnPro: an 80 mm receipt made in ReportBuilder and
  printed through the Windows driver, to compare with PawnPro's raw ESC/POS
  receipts. The data is made up; open RepReceipt in the designer to change it. }

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.Printers,
  Vcl.Dialogs, ppComm, ppRelatv, ppProd, ppClass, ppReport, ppBands, ppCache, ppPrnabl,
  ppCtrls, ppDesignLayer, ppParameter, ppTypes;

type
  TfrmRBReceiptTest = class(TForm)
    lblPrinter: TLabel;
    cbPrinter: TComboBox;
    btnPreview: TButton;
    btnPrint: TButton;
    RepReceipt: TppReport;
    ppDetailBand1: TppDetailBand;
    ppDesignLayers1: TppDesignLayers;
    ppDesignLayer1: TppDesignLayer;
    ppParameterList1: TppParameterList;
    lbl1: TppLabel;
    lbl2: TppLabel;
    lbl3: TppLabel;
    lbl4: TppLabel;
    lbl5: TppLabel;
    lbl6: TppLabel;
    lbl7: TppLabel;
    lin8: TppLine;
    lbl9: TppLabel;
    lbl10: TppLabel;
    lbl11: TppLabel;
    lin12: TppLine;
    lbl13: TppLabel;
    lbl14: TppLabel;
    lbl15: TppLabel;
    lbl16: TppLabel;
    lbl17: TppLabel;
    lin18: TppLine;
    lbl19: TppLabel;
    lbl20: TppLabel;
    lbl21: TppLabel;
    lbl22: TppLabel;
    lbl23: TppLabel;
    lbl24: TppLabel;
    lin25: TppLine;
    lbl26: TppLabel;
    lbl27: TppLabel;
    lbl28: TppLabel;
    lbl29: TppLabel;
    lbl30: TppLabel;
    lin31: TppLine;
    lbl32: TppLabel;
    lbl33: TppLabel;
    lbl34: TppLabel;
    lbl35: TppLabel;
    lbl36: TppLabel;
    lbl37: TppLabel;
    lbl38: TppLabel;
    lbl39: TppLabel;
    procedure FormCreate(Sender: TObject);
    procedure btnPreviewClick(Sender: TObject);
    procedure btnPrintClick(Sender: TObject);
  private
    procedure Run(const Device: string);
  end;

var
  frmRBReceiptTest: TfrmRBReceiptTest;

implementation

{$R *.dfm}

const
  RollPaper = 'Roll Paper 80 x 297 mm';

procedure TfrmRBReceiptTest.FormCreate(Sender: TObject);
var
  I: integer;
begin
  cbPrinter.Items.Assign(Printer.Printers);
  for I := 0 to cbPrinter.Items.Count - 1 do
    if Pos('TM-T20', cbPrinter.Items[I]) > 0 then
      cbPrinter.ItemIndex := I;
end;

procedure TfrmRBReceiptTest.Run(const Device: string);
begin
  if cbPrinter.ItemIndex < 0 then
    begin
      ShowMessage('Choose a printer first.');
      exit;
    end;
  RepReceipt.PrinterSetup.PrinterName := cbPrinter.Text;
  if RepReceipt.PrinterSetup.PaperNames.IndexOf(RollPaper) >= 0 then
    RepReceipt.PrinterSetup.PaperName := RollPaper;
  RepReceipt.DeviceType := Device;
  RepReceipt.ShowPrintDialog := False;
  RepReceipt.Print;
end;

procedure TfrmRBReceiptTest.btnPreviewClick(Sender: TObject);
begin
  Run(dtScreen);
end;

procedure TfrmRBReceiptTest.btnPrintClick(Sender: TObject);
begin
  Run(dtPrinter);
end;

end.
