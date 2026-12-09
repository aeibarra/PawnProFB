object frmLabelDesigner: TfrmLabelDesigner
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMaximize]
  Caption = 'Label Designer'
  ClientHeight = 420
  ClientWidth = 1000
  Color = clBtnFace
  Constraints.MinHeight = 300
  Constraints.MinWidth = 1016
  Font.Charset = ANSI_CHARSET
  Font.Color = clWindowText
  Font.Height = -15
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 20
  object pnTop: TPanel
    Left = 0
    Top = 0
    Width = 1000
    Height = 56
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object lblDesign: TLabel
      Left = 16
      Top = 18
      Width = 48
      Height = 20
      Caption = 'Design:'
    end
    object lblItem: TLabel
      Left = 548
      Top = 18
      Width = 90
      Height = 20
      Caption = 'Item number:'
    end
    object lblZoom: TLabel
      Left = 852
      Top = 18
      Width = 39
      Height = 20
      Caption = 'Zoom:'
    end
    object cbDesign: TComboBox
      Left = 76
      Top = 14
      Width = 280
      Height = 28
      Style = csDropDownList
      TabOrder = 0
      OnChange = cbDesignChange
    end
    object btnAddSample: TButton
      Left = 366
      Top = 12
      Width = 160
      Height = 32
      Caption = 'Add Sample Design'
      TabOrder = 1
      OnClick = btnAddSampleClick
    end
    object edItem: TEdit
      Left = 644
      Top = 14
      Width = 110
      Height = 28
      TabOrder = 2
      OnKeyPress = edItemKeyPress
    end
    object btnShowItem: TButton
      Left = 762
      Top = 12
      Width = 70
      Height = 32
      Caption = 'Show'
      TabOrder = 3
      OnClick = btnShowItemClick
    end
    object cbZoom: TComboBox
      Left = 900
      Top = 14
      Width = 84
      Height = 28
      Style = csDropDownList
      TabOrder = 4
      OnChange = cbZoomChange
      Items.Strings = (
        '100 %'
        '200 %'
        '400 %'
        '800 %')
    end
  end
  object pnBottom: TPanel
    Left = 0
    Top = 372
    Width = 1000
    Height = 48
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 2
    DesignSize = (
      1000
      48)
    object lblStatus: TLabel
      Left = 16
      Top = 14
      Width = 4
      Height = 20
    end
    object btnClose: TButton
      Left = 896
      Top = 8
      Width = 90
      Height = 32
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Close'
      ModalResult = 2
      TabOrder = 0
    end
  end
  object sbCanvas: TScrollBox
    Left = 0
    Top = 56
    Width = 1000
    Height = 316
    Align = alClient
    BorderStyle = bsNone
    Color = 14211288
    DoubleBuffered = True
    ParentColor = False
    ParentDoubleBuffered = False
    TabOrder = 1
    object pbLabel: TPaintBox
      Left = 0
      Top = 0
      Width = 100
      Height = 50
      OnPaint = pbLabelPaint
    end
  end
end
