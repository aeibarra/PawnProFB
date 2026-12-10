object frmLabelDesigner: TfrmLabelDesigner
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMaximize]
  Caption = 'Label Designer'
  ClientHeight = 640
  ClientWidth = 1240
  Color = clBtnFace
  Constraints.MinHeight = 480
  Constraints.MinWidth = 1120
  Font.Charset = ANSI_CHARSET
  Font.Color = clWindowText
  Font.Height = -15
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  Position = poScreenCenter
  WindowState = wsMaximized
  OnCloseQuery = FormCloseQuery
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnKeyDown = FormKeyDown
  TextHeight = 20
  object pnTop: TPanel
    Left = 0
    Top = 0
    Width = 1240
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
    object cbDesign: TComboBox
      Left = 76
      Top = 14
      Width = 260
      Height = 28
      Style = csDropDownList
      TabOrder = 0
      OnChange = cbDesignChange
    end
    object btnNew: TButton
      Left = 348
      Top = 12
      Width = 76
      Height = 32
      Caption = 'New'
      TabOrder = 1
      OnClick = btnNewClick
    end
    object btnCopy: TButton
      Left = 430
      Top = 12
      Width = 76
      Height = 32
      Caption = 'Copy'
      TabOrder = 2
      OnClick = btnCopyClick
    end
    object btnSave: TButton
      Left = 512
      Top = 12
      Width = 76
      Height = 32
      Caption = 'Save'
      TabOrder = 3
      OnClick = btnSaveClick
    end
    object btnDelete: TButton
      Left = 594
      Top = 12
      Width = 76
      Height = 32
      Caption = 'Delete'
      TabOrder = 4
      OnClick = btnDeleteClick
    end
    object btnDefault: TButton
      Left = 676
      Top = 12
      Width = 124
      Height = 32
      Caption = 'Set as Default'
      TabOrder = 5
      OnClick = btnDefaultClick
    end
    object btnTestPrint: TButton
      Left = 814
      Top = 12
      Width = 100
      Height = 32
      Caption = 'Test Print'
      TabOrder = 6
      OnClick = btnTestPrintClick
    end
    object btnAddSample: TButton
      Left = 928
      Top = 12
      Width = 170
      Height = 32
      Caption = 'Add Sample Design'
      TabOrder = 7
      OnClick = btnAddSampleClick
    end
  end
  object pnFields: TPanel
    Left = 0
    Top = 56
    Width = 180
    Height = 536
    Align = alLeft
    BevelOuter = bvNone
    TabOrder = 1
    object lblFieldsHint: TLabel
      AlignWithMargins = True
      Left = 12
      Top = 4
      Width = 160
      Height = 136
      Margins.Left = 12
      Margins.Top = 4
      Margins.Right = 8
      Margins.Bottom = 6
      Align = alTop
      Caption =
        'Drag an entry onto the label, or double-click it. Fixed text is ' +
        'the same on every tag. The barcode is the item number, for the s' +
        'canner. Nothing prints in a no-print zone.'
      WordWrap = True
    end
    object lblCanvasHint: TLabel
      AlignWithMargins = True
      Left = 12
      Top = 408
      Width = 160
      Height = 120
      Margins.Left = 12
      Margins.Top = 0
      Margins.Right = 8
      Margins.Bottom = 8
      Align = alBottom
      Caption =
        'On the label, drag a field or text to move it, or a handle to re' +
        'size it. Double-click it to fit its box to its text. The arrow k' +
        'eys move it 0.1 mm, with Shift 1 mm; Delete removes it.'
      Font.Charset = ANSI_CHARSET
      Font.Color = clGrayText
      Font.Height = -13
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
      WordWrap = True
    end
    object lbFields: TListBox
      AlignWithMargins = True
      Left = 12
      Top = 146
      Width = 160
      Height = 254
      Margins.Left = 12
      Margins.Top = 0
      Margins.Right = 8
      Margins.Bottom = 8
      Align = alClient
      DragMode = dmAutomatic
      ItemHeight = 20
      TabOrder = 0
      OnDblClick = lbFieldsDblClick
    end
  end
  object pnProps: TPanel
    Left = 970
    Top = 56
    Width = 270
    Height = 536
    Align = alRight
    BevelOuter = bvNone
    TabOrder = 3
    object gbLabel: TGroupBox
      Left = 8
      Top = 4
      Width = 252
      Height = 166
      Caption = ' Label '
      TabOrder = 0
      object lblName: TLabel
        Left = 12
        Top = 28
        Width = 41
        Height = 20
        Caption = 'Name:'
      end
      object lblWidth: TLabel
        Left = 12
        Top = 62
        Width = 44
        Height = 20
        Caption = 'Width:'
      end
      object lblWidthUnit: TLabel
        Left = 178
        Top = 62
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblHeight: TLabel
        Left = 12
        Top = 96
        Width = 49
        Height = 20
        Caption = 'Height:'
      end
      object lblHeightUnit: TLabel
        Left = 178
        Top = 96
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblUnits: TLabel
        Left = 12
        Top = 130
        Width = 38
        Height = 20
        Caption = 'Units:'
      end
      object edName: TEdit
        Left = 80
        Top = 24
        Width = 160
        Height = 28
        MaxLength = 60
        TabOrder = 0
        OnExit = edNameExit
        OnKeyPress = PropertyKeyPress
      end
      object edWidth: TEdit
        Left = 80
        Top = 58
        Width = 90
        Height = 28
        TabOrder = 1
        OnExit = edSizeExit
        OnKeyPress = PropertyKeyPress
      end
      object edHeight: TEdit
        Left = 80
        Top = 92
        Width = 90
        Height = 28
        TabOrder = 2
        OnExit = edSizeExit
        OnKeyPress = PropertyKeyPress
      end
      object cbUnits: TComboBox
        Left = 80
        Top = 126
        Width = 130
        Height = 28
        Style = csDropDownList
        TabOrder = 3
        OnChange = cbUnitsChange
        Items.Strings = (
          'Inches'
          'Millimeters')
      end
    end
    object gbElement: TGroupBox
      Left = 8
      Top = 176
      Width = 252
      Height = 262
      Caption = ' Selected '
      TabOrder = 1
      object lblSelected: TLabel
        Left = 12
        Top = 24
        Width = 140
        Height = 20
        AutoSize = False
        Caption = 'Nothing selected'
        EllipsisPosition = epEndEllipsis
        Font.Charset = ANSI_CHARSET
        Font.Color = clWindowText
        Font.Height = -15
        Font.Name = 'Segoe UI'
        Font.Style = [fsBold]
        ParentFont = False
      end
      object lblElemText: TLabel
        Left = 12
        Top = 54
        Width = 31
        Height = 20
        Caption = 'Text:'
      end
      object lblElemLeft: TLabel
        Left = 12
        Top = 88
        Width = 29
        Height = 20
        Caption = 'Left:'
      end
      object lblElemLeftUnit: TLabel
        Left = 178
        Top = 88
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblElemTop: TLabel
        Left = 12
        Top = 122
        Width = 28
        Height = 20
        Caption = 'Top:'
      end
      object lblElemTopUnit: TLabel
        Left = 178
        Top = 122
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblElemWidth: TLabel
        Left = 12
        Top = 156
        Width = 44
        Height = 20
        Caption = 'Width:'
      end
      object lblElemWidthUnit: TLabel
        Left = 178
        Top = 156
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblElemHeight: TLabel
        Left = 12
        Top = 190
        Width = 49
        Height = 20
        Caption = 'Height:'
      end
      object lblElemHeightUnit: TLabel
        Left = 178
        Top = 190
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblTurn: TLabel
        Left = 12
        Top = 224
        Width = 33
        Height = 20
        Caption = 'Turn:'
      end
      object edElemText: TEdit
        Left = 80
        Top = 50
        Width = 160
        Height = 28
        Enabled = False
        MaxLength = 100
        TabOrder = 0
        OnExit = edTextExit
        OnKeyPress = PropertyKeyPress
      end
      object edElemLeft: TEdit
        Left = 80
        Top = 84
        Width = 90
        Height = 28
        Enabled = False
        TabOrder = 1
        OnExit = edElementExit
        OnKeyPress = PropertyKeyPress
      end
      object edElemTop: TEdit
        Left = 80
        Top = 118
        Width = 90
        Height = 28
        Enabled = False
        TabOrder = 2
        OnExit = edElementExit
        OnKeyPress = PropertyKeyPress
      end
      object edElemWidth: TEdit
        Left = 80
        Top = 152
        Width = 90
        Height = 28
        Enabled = False
        TabOrder = 3
        OnExit = edElementExit
        OnKeyPress = PropertyKeyPress
      end
      object edElemHeight: TEdit
        Left = 80
        Top = 186
        Width = 90
        Height = 28
        Enabled = False
        TabOrder = 4
        OnExit = edElementExit
        OnKeyPress = PropertyKeyPress
      end
      object cbTurn: TComboBox
        Left = 80
        Top = 220
        Width = 160
        Height = 28
        Style = csDropDownList
        Enabled = False
        TabOrder = 5
        OnSelect = cbTurnSelect
        Items.Strings = (
          '0'#176' (upright)'
          '90'#176' (reads down)'
          '180'#176' (upside down)'
          '270'#176' (reads up)')
      end
      object btnRemove: TButton
        Left = 160
        Top = 18
        Width = 80
        Height = 30
        Caption = 'Remove'
        Enabled = False
        TabOrder = 6
        OnClick = btnRemoveClick
      end
    end
    object gbItem: TGroupBox
      Left = 8
      Top = 444
      Width = 252
      Height = 92
      Caption = ' Show an item '
      TabOrder = 2
      object lblItem: TLabel
        Left = 12
        Top = 24
        Width = 90
        Height = 20
        Caption = 'Item number:'
      end
      object edItem: TEdit
        Left = 12
        Top = 50
        Width = 140
        Height = 28
        TabOrder = 0
        OnKeyPress = edItemKeyPress
      end
      object btnShowItem: TButton
        Left = 160
        Top = 48
        Width = 80
        Height = 32
        Caption = 'Show'
        TabOrder = 1
        OnClick = btnShowItemClick
      end
    end
  end
  object pnBottom: TPanel
    Left = 0
    Top = 592
    Width = 1240
    Height = 48
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 4
    DesignSize = (
      1240
      48)
    object lblStatus: TLabel
      Left = 16
      Top = 14
      Width = 4
      Height = 20
    end
    object lblZoom: TLabel
      Left = 993
      Top = 14
      Width = 39
      Height = 20
      Anchors = [akTop, akRight]
      Caption = 'Zoom:'
    end
    object cbZoom: TComboBox
      Left = 1040
      Top = 10
      Width = 84
      Height = 28
      Anchors = [akTop, akRight]
      Style = csDropDownList
      TabOrder = 0
      OnChange = cbZoomChange
      Items.Strings = (
        '100 %'
        '200 %'
        '400 %'
        '800 %')
    end
    object btnClose: TButton
      Left = 1136
      Top = 8
      Width = 90
      Height = 32
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Close'
      ModalResult = 2
      TabOrder = 1
    end
  end
  object pnCenter: TPanel
    Left = 180
    Top = 56
    Width = 790
    Height = 536
    Align = alClient
    BevelOuter = bvNone
    TabOrder = 2
    object pnFormat: TPanel
      Left = 0
      Top = 0
      Width = 790
      Height = 48
      Align = alTop
      BevelOuter = bvNone
      TabOrder = 0
      object lblFont: TLabel
        Left = 8
        Top = 14
        Width = 33
        Height = 20
        Caption = 'Font:'
      end
      object lblSize: TLabel
        Left = 271
        Top = 14
        Width = 30
        Height = 20
        Caption = 'Size:'
      end
      object lblAlign: TLabel
        Left = 422
        Top = 14
        Width = 40
        Height = 20
        Caption = 'Align:'
      end
      object btnBold: TSpeedButton
        Left = 376
        Top = 9
        Width = 34
        Height = 30
        Hint = 'Bold'
        AllowAllUp = True
        GroupIndex = 1
        Caption = 'B'
        Enabled = False
        Font.Charset = ANSI_CHARSET
        Font.Color = clWindowText
        Font.Height = -15
        Font.Name = 'Segoe UI'
        Font.Style = [fsBold]
        ParentFont = False
        ParentShowHint = False
        ShowHint = True
        OnClick = btnBoldClick
      end
      object btnAlignLeft: TSpeedButton
        Left = 466
        Top = 9
        Width = 60
        Height = 30
        GroupIndex = 2
        Down = True
        Caption = 'Left'
        Enabled = False
        OnClick = AlignClick
      end
      object btnAlignCenter: TSpeedButton
        Left = 528
        Top = 9
        Width = 60
        Height = 30
        GroupIndex = 2
        Caption = 'Center'
        Enabled = False
        OnClick = AlignClick
      end
      object btnAlignRight: TSpeedButton
        Left = 590
        Top = 9
        Width = 60
        Height = 30
        GroupIndex = 2
        Caption = 'Right'
        Enabled = False
        OnClick = AlignClick
      end
      object cbFont: TComboBox
        Left = 46
        Top = 10
        Width = 215
        Height = 28
        AutoComplete = False
        DropDownCount = 20
        Enabled = False
        Sorted = True
        TabOrder = 0
        OnEnter = FormatEnter
        OnExit = FormatExit
        OnKeyPress = cbFontKeyPress
        OnSelect = FormatSelect
      end
      object cbSize: TComboBox
        Left = 306
        Top = 10
        Width = 62
        Height = 28
        AutoComplete = False
        DropDownCount = 16
        Enabled = False
        TabOrder = 1
        OnEnter = FormatEnter
        OnExit = FormatExit
        OnKeyPress = FormatKeyPress
        OnSelect = FormatSelect
        Items.Strings = (
          '5'
          '6'
          '7'
          '8'
          '9'
          '10'
          '11'
          '12'
          '14'
          '16'
          '18'
          '20'
          '24'
          '28'
          '36')
      end
    end
    object sbCanvas: TScrollBox
      Left = 0
      Top = 48
      Width = 790
      Height = 488
      Align = alClient
      BorderStyle = bsNone
      Color = 14211288
      DoubleBuffered = True
      ParentColor = False
      ParentDoubleBuffered = False
      TabOrder = 1
      TabStop = True
      object pbLabel: TPaintBox
        Left = 0
        Top = 0
        Width = 100
        Height = 50
        OnDragDrop = pbLabelDragDrop
        OnDragOver = pbLabelDragOver
        OnMouseDown = pbLabelMouseDown
        OnMouseMove = pbLabelMouseMove
        OnMouseUp = pbLabelMouseUp
        OnPaint = pbLabelPaint
      end
    end
  end
end
