object frmStoreSettings: TfrmStoreSettings
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Store Settings'
  ClientHeight = 561
  ClientWidth = 520
  Color = clBtnFace
  Font.Charset = ANSI_CHARSET
  Font.Color = clWindowText
  Font.Height = -16
  Font.Name = 'Segoe UI'
  Font.Style = []
  PopupMode = pmAuto
  Position = poScreenCenter
  OnShow = FormShow
  TextHeight = 21
  object gbButtons: TGroupBox
    AlignWithMargins = True
    Left = 3
    Top = 489
    Width = 514
    Height = 69
    Align = alBottom
    TabOrder = 4
    object btnClose: TBitBtn
      Left = 290
      Top = 13
      Width = 95
      Height = 43
      Cancel = True
      Caption = '&Close'
      ImageIndex = 2
      ImageName = 'actExit'
      Images = DM.vilMain24
      TabOrder = 1
      OnClick = btnCloseClick
    end
    object btnSave: TRzBitBtn
      Left = 130
      Top = 13
      Width = 95
      Height = 43
      Default = True
      Caption = 'Save'
      TabOrder = 0
      OnClick = btnSaveClick
      ImageIndex = 19
      Images = DM.vilMain24
      Margin = 10
      Spacing = -2
    end
  end
  object gbPawns: TGroupBox
    AlignWithMargins = True
    Left = 3
    Top = 3
    Width = 514
    Height = 120
    Align = alTop
    Caption = 'Pawn Defaults'
    TabOrder = 0
    object lblMaturityMonths: TLabel
      Left = 24
      Top = 40
      Width = 119
      Height = 21
      Caption = 'Maturity months:'
    end
    object lblInterestRate: TLabel
      Left = 24
      Top = 79
      Width = 86
      Height = 21
      Caption = 'Interest rate:'
    end
    object lblInterestPerc: TLabel
      Left = 238
      Top = 79
      Width = 13
      Height = 21
      Caption = '%'
    end
    object edDefaultMaturityMonths: TEdit
      Left = 168
      Top = 37
      Width = 64
      Height = 29
      NumbersOnly = True
      TabOrder = 0
    end
    object edDefaultPawnInterestRate: TRzNumericEdit
      Left = 168
      Top = 76
      Width = 64
      Height = 29
      TabOrder = 1
      IntegersOnly = False
      DisplayFormat = ',0.00;(,0.00)'
    end
  end
  object gbPawnPeriods: TGroupBox
    AlignWithMargins = True
    Left = 3
    Top = 129
    Width = 514
    Height = 172
    Align = alTop
    Caption = 'Pawn Periods'
    TabOrder = 1
    ExplicitTop = 128
    object lblPeriodDays: TLabel
      Left = 46
      Top = 58
      Width = 450
      Height = 36
      AutoSize = False
      Caption = 
        'A new period, and its interest, starts every 30 days from the pa' +
        'wn date. Florida pawn law counts charges per 30-day period.'
      Font.Charset = ANSI_CHARSET
      Font.Color = clGrayText
      Font.Height = -13
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
      WordWrap = True
    end
    object lblPeriodMonth: TLabel
      Left = 46
      Top = 126
      Width = 450
      Height = 36
      AutoSize = False
      Caption = 
        'A new period starts on the pawn'#39's day each month (Feb 1, Mar 1, ' +
        'Apr 1...). February periods are shorter than 30 days.'
      Font.Charset = ANSI_CHARSET
      Font.Color = clGrayText
      Font.Height = -13
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
      WordWrap = True
    end
    object rbPeriodDays: TRadioButton
      Left = 24
      Top = 32
      Width = 300
      Height = 25
      Caption = 'Every 30 days (recommended)'
      TabOrder = 0
    end
    object rbPeriodMonth: TRadioButton
      Left = 24
      Top = 100
      Width = 300
      Height = 25
      Caption = 'Same day each month'
      TabOrder = 1
    end
  end
  object gbSalesTax: TGroupBox
    AlignWithMargins = True
    Left = 3
    Top = 307
    Width = 514
    Height = 82
    Align = alTop
    Caption = 'Sales Tax'
    TabOrder = 2
    object lblSalesTax: TLabel
      Left = 24
      Top = 40
      Width = 63
      Height = 21
      Caption = 'Sales tax:'
    end
    object lblSalesTaxPerc: TLabel
      Left = 238
      Top = 40
      Width = 13
      Height = 21
      Caption = '%'
    end
    object edSalesTaxPerc: TRzNumericEdit
      Left = 168
      Top = 37
      Width = 64
      Height = 29
      TabOrder = 0
      IntegersOnly = False
      DisplayFormat = ',0.00;(,0.00)'
    end
  end
  object gbWeightUnit: TGroupBox
    AlignWithMargins = True
    Left = 3
    Top = 395
    Width = 514
    Height = 88
    Align = alTop
    Caption = 'Default Weight Unit (new items)'
    TabOrder = 3
    object rbWeightPennyweight: TRadioButton
      Left = 24
      Top = 40
      Width = 150
      Height = 25
      Caption = 'Pennyweight (dwt)'
      TabOrder = 0
    end
    object rbWeightGrams: TRadioButton
      Left = 192
      Top = 40
      Width = 110
      Height = 25
      Caption = 'Grams (g)'
      TabOrder = 1
    end
  end
end
