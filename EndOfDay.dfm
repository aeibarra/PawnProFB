object frmEndOfDay: TfrmEndOfDay
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMaximize]
  Caption = 'End of Day'
  ClientHeight = 640
  ClientWidth = 760
  Color = clBtnFace
  Font.Charset = ANSI_CHARSET
  Font.Color = clWindowText
  Font.Height = -15
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 20
  object pnTop: TPanel
    Left = 0
    Top = 0
    Width = 760
    Height = 60
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    DesignSize = (
      760
      60)
    object lblDate: TLabel
      Left = 16
      Top = 20
      Width = 34
      Height = 20
      Caption = 'Date:'
    end
    object edDate: TRzDateTimeEdit
      Left = 60
      Top = 16
      Width = 130
      Height = 28
      EditType = etDate
      TabOrder = 0
      OnChange = edDateChange
    end
    object btnRefresh: TRzBitBtn
      Left = 202
      Top = 10
      Width = 120
      Height = 40
      Caption = 'Refresh'
      TabOrder = 1
      OnClick = btnRefreshClick
      ImageIndex = 5
      Images = DM.vilMain24
      Margin = 8
    end
    object btnPrint: TRzBitBtn
      Left = 498
      Top = 10
      Width = 120
      Height = 40
      Anchors = [akTop, akRight]
      Caption = 'Print'
      TabOrder = 2
      OnClick = btnPrintClick
      ImageIndex = 0
      Images = DM.vilMain24
      Margin = 8
    end
    object btnClose: TBitBtn
      Left = 628
      Top = 10
      Width = 120
      Height = 40
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Close'
      ImageIndex = 2
      ImageName = 'actExit'
      Images = DM.vilMain24
      TabOrder = 3
      OnClick = btnCloseClick
    end
  end
  object lvLines: TListView
    AlignWithMargins = True
    Left = 8
    Top = 63
    Width = 744
    Height = 569
    Margins.Left = 8
    Margins.Right = 8
    Margins.Bottom = 8
    Align = alClient
    Columns = <
      item
        Caption = 'End of Day'
        Width = 440
      end
      item
        Alignment = taRightJustify
        Caption = 'Count'
        Width = 90
      end
      item
        Alignment = taRightJustify
        Caption = 'Amount'
        Width = 170
      end>
    ReadOnly = True
    RowSelect = True
    TabOrder = 1
    ViewStyle = vsReport
    OnCustomDrawItem = lvLinesCustomDrawItem
    OnCustomDrawSubItem = lvLinesCustomDrawSubItem
  end
end
