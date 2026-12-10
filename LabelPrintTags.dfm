object frmPrintTags: TfrmPrintTags
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Print Price Tags'
  ClientHeight = 392
  ClientWidth = 580
  Color = clBtnFace
  Font.Charset = ANSI_CHARSET
  Font.Color = clWindowText
  Font.Height = -15
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  OnDestroy = FormDestroy
  TextHeight = 20
  object lblCount: TLabel
    Left = 20
    Top = 16
    Width = 540
    Height = 20
    AutoSize = False
    Caption = 'Print 1 price tag.'
    Font.Charset = ANSI_CHARSET
    Font.Color = clWindowText
    Font.Height = -15
    Font.Name = 'Segoe UI'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object lblLeftOut: TLabel
    Left = 20
    Top = 42
    Width = 540
    Height = 20
    AutoSize = False
    Caption = 'Left out: 1 already has a tag with its price, 1 isn'#39't For Sale.'
  end
  object lblDesign: TLabel
    Left = 20
    Top = 82
    Width = 48
    Height = 20
    Caption = 'Design:'
  end
  object lblPrinter: TLabel
    Left = 20
    Top = 120
    Width = 540
    Height = 20
    AutoSize = False
    Caption = 'Printer:'
  end
  object lblWarnings: TLabel
    Left = 20
    Top = 154
    Width = 71
    Height = 20
    Caption = 'Watch out:'
  end
  object cbDesign: TComboBox
    Left = 84
    Top = 78
    Width = 476
    Height = 28
    Style = csDropDownList
    TabOrder = 0
    OnChange = cbDesignChange
  end
  object memWarnings: TMemo
    Left = 20
    Top = 178
    Width = 540
    Height = 150
    ParentColor = True
    ReadOnly = True
    ScrollBars = ssVertical
    TabOrder = 3
    TabStop = False
  end
  object btnPrint: TButton
    Left = 360
    Top = 344
    Width = 96
    Height = 32
    Caption = 'Print'
    Default = True
    ModalResult = 1
    TabOrder = 1
  end
  object btnCancel: TButton
    Left = 464
    Top = 344
    Width = 96
    Height = 32
    Cancel = True
    Caption = 'Cancel'
    ModalResult = 2
    TabOrder = 2
  end
end
