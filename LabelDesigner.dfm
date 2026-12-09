object frmLabelDesigner: TfrmLabelDesigner
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMaximize]
  Caption = 'Label Designer'
  ClientHeight = 580
  ClientWidth = 1240
  Color = clBtnFace
  Constraints.MinHeight = 480
  Constraints.MinWidth = 1016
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
    object lblZoom: TLabel
      Left = 832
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
    object btnNew: TButton
      Left = 368
      Top = 12
      Width = 80
      Height = 32
      Caption = 'New'
      TabOrder = 1
      OnClick = btnNewClick
    end
    object btnSave: TButton
      Left = 454
      Top = 12
      Width = 80
      Height = 32
      Caption = 'Save'
      TabOrder = 2
      OnClick = btnSaveClick
    end
    object btnDelete: TButton
      Left = 540
      Top = 12
      Width = 80
      Height = 32
      Caption = 'Delete'
      TabOrder = 3
      OnClick = btnDeleteClick
    end
    object btnAddSample: TButton
      Left = 640
      Top = 12
      Width = 170
      Height = 32
      Caption = 'Add Sample Design'
      TabOrder = 4
      OnClick = btnAddSampleClick
    end
    object cbZoom: TComboBox
      Left = 880
      Top = 14
      Width = 84
      Height = 28
      Style = csDropDownList
      TabOrder = 5
      OnChange = cbZoomChange
      Items.Strings = (
        '100 %'
        '200 %'
        '400 %'
        '800 %')
    end
  end
  object pnFields: TPanel
    Left = 0
    Top = 56
    Width = 180
    Height = 476
    Align = alLeft
    BevelOuter = bvNone
    TabOrder = 1
    object lblFieldsHint: TLabel
      AlignWithMargins = True
      Left = 12
      Top = 4
      Width = 160
      Height = 40
      Margins.Left = 12
      Margins.Top = 4
      Margins.Right = 8
      Margins.Bottom = 6
      Align = alTop
      Caption = 'Drag a field onto the label, or double-click it.'
      WordWrap = True
    end
    object lbFields: TListBox
      AlignWithMargins = True
      Left = 12
      Top = 50
      Width = 160
      Height = 418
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
    Height = 476
    Align = alRight
    BevelOuter = bvNone
    TabOrder = 3
    object gbLabel: TGroupBox
      Left = 8
      Top = 4
      Width = 252
      Height = 208
      Caption = ' Label '
      TabOrder = 0
      object lblName: TLabel
        Left = 12
        Top = 26
        Width = 41
        Height = 20
        Caption = 'Name:'
      end
      object lblWidth: TLabel
        Left = 12
        Top = 96
        Width = 44
        Height = 20
        Caption = 'Width:'
      end
      object lblWidthUnit: TLabel
        Left = 178
        Top = 96
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblHeight: TLabel
        Left = 12
        Top = 132
        Width = 49
        Height = 20
        Caption = 'Height:'
      end
      object lblHeightUnit: TLabel
        Left = 178
        Top = 132
        Width = 12
        Height = 20
        Caption = 'in'
      end
      object lblUnits: TLabel
        Left = 12
        Top = 168
        Width = 38
        Height = 20
        Caption = 'Units:'
      end
      object edName: TEdit
        Left = 12
        Top = 50
        Width = 228
        Height = 28
        MaxLength = 60
        TabOrder = 0
        OnExit = edNameExit
        OnKeyPress = PropertyKeyPress
      end
      object edWidth: TEdit
        Left = 80
        Top = 92
        Width = 90
        Height = 28
        TabOrder = 1
        OnExit = edSizeExit
        OnKeyPress = PropertyKeyPress
      end
      object edHeight: TEdit
        Left = 80
        Top = 128
        Width = 90
        Height = 28
        TabOrder = 2
        OnExit = edSizeExit
        OnKeyPress = PropertyKeyPress
      end
      object cbUnits: TComboBox
        Left = 80
        Top = 164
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
      Top = 218
      Width = 252
      Height = 142
      Caption = ' Selected '
      TabOrder = 1
      object lblSelected: TLabel
        Left = 12
        Top = 26
        Width = 228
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
      object lblSelectedHint: TLabel
        Left = 12
        Top = 50
        Width = 228
        Height = 40
        AutoSize = False
        Caption = 'Click a field on the label to select it.'
        WordWrap = True
      end
      object btnRemove: TButton
        Left = 12
        Top = 98
        Width = 90
        Height = 32
        Caption = 'Remove'
        Enabled = False
        TabOrder = 0
        OnClick = btnRemoveClick
      end
    end
    object gbItem: TGroupBox
      Left = 8
      Top = 366
      Width = 252
      Height = 100
      Caption = ' Show an item '
      TabOrder = 2
      object lblItem: TLabel
        Left = 12
        Top = 26
        Width = 90
        Height = 20
        Caption = 'Item number:'
      end
      object edItem: TEdit
        Left = 12
        Top = 52
        Width = 140
        Height = 28
        TabOrder = 0
        OnKeyPress = edItemKeyPress
      end
      object btnShowItem: TButton
        Left = 160
        Top = 50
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
    Top = 532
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
    object btnClose: TButton
      Left = 1136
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
    Left = 180
    Top = 56
    Width = 790
    Height = 476
    Align = alClient
    BorderStyle = bsNone
    Color = 14211288
    DoubleBuffered = True
    ParentColor = False
    ParentDoubleBuffered = False
    TabOrder = 2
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
