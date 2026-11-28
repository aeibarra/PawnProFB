object frmSaleTickets: TfrmSaleTickets
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMaximize]
  Caption = 'Sale Tickets'
  ClientHeight = 700
  ClientWidth = 1180
  Color = clBtnFace
  Font.Charset = ANSI_CHARSET
  Font.Color = clWindowText
  Font.Height = -15
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnClose = FormClose
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnShow = FormShow
  TextHeight = 20
  object Splitter1: TSplitter
    Left = 0
    Top = 395
    Width = 1180
    Height = 6
    Cursor = crVSplit
    Align = alBottom
    ExplicitTop = 404
  end
  object pnTop: TPanel
    Left = 0
    Top = 0
    Width = 1180
    Height = 71
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    ExplicitTop = -3
    DesignSize = (
      1180
      71)
    object lblFrom: TLabel
      Left = 65
      Top = 18
      Width = 37
      Height = 20
      Caption = 'From:'
    end
    object lblTo: TLabel
      Left = 201
      Top = 18
      Width = 19
      Height = 20
      Caption = 'To:'
    end
    object lblShow: TLabel
      Left = 367
      Top = 18
      Width = 39
      Height = 20
      Caption = 'Show:'
    end
    object lblFind: TLabel
      Left = 563
      Top = 18
      Width = 146
      Height = 20
      Caption = 'Ticket No. or barcode:'
    end
    object edFrom: TRzDateTimeEdit
      Left = 65
      Top = 40
      Width = 120
      Height = 28
      EditType = etDate
      TabOrder = 0
      OnChange = FilterChange
    end
    object edTo: TRzDateTimeEdit
      Left = 201
      Top = 40
      Width = 120
      Height = 28
      EditType = etDate
      TabOrder = 1
      OnChange = FilterChange
    end
    object cbShow: TComboBox
      Left = 367
      Top = 40
      Width = 130
      Height = 28
      Style = csDropDownList
      ItemIndex = 0
      TabOrder = 2
      Text = 'All'
      OnChange = FilterChange
      Items.Strings = (
        'All'
        'Completed'
        'Voided')
    end
    object edFind: TEdit
      Left = 563
      Top = 40
      Width = 150
      Height = 28
      Hint = 
        'A ticket number, or an item'#39's barcode (every ticket it was on). ' +
        'Empty: the dates above.'
      ParentShowHint = False
      ShowHint = True
      TabOrder = 3
      OnKeyPress = edFindKeyPress
    end
    object btnFind: TRzBitBtn
      Left = 739
      Top = 22
      Width = 105
      Height = 46
      Caption = '&Find'
      TabOrder = 4
      OnClick = btnFindClick
      ImageIndex = 5
      Images = DM.vilMain24
      Margin = 5
    end
    object btnClose: TBitBtn
      Left = 1060
      Top = 17
      Width = 92
      Height = 50
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Exit'
      ImageIndex = 2
      ImageName = 'actExit'
      Images = DM.vilMain24
      TabOrder = 5
      TabStop = False
      OnClick = btnCloseClick
    end
  end
  object pnBottom: TPanel
    AlignWithMargins = True
    Left = 3
    Top = 637
    Width = 1174
    Height = 60
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 3
    ExplicitLeft = 6
    DesignSize = (
      1174
      60)
    object lblSummary: TLabel
      Left = 14
      Top = 20
      Width = 600
      Height = 21
      AutoSize = False
      Font.Charset = ANSI_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Segoe UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object btnReprint: TRzBitBtn
      Left = 794
      Top = 5
      Width = 167
      Height = 46
      Hint = 'Print the selected ticket'#39's receipt again (marked REPRINT)'
      Anchors = [akTop, akRight]
      Caption = 'Reprint Receipt'
      ParentShowHint = False
      ShowHint = True
      TabOrder = 0
      OnClick = btnReprintClick
      ImageIndex = 0
      Images = DM.vilMain24
      Margin = 8
    end
    object btnVoid: TRzBitBtn
      Left = 1011
      Top = 5
      Width = 138
      Height = 46
      Hint = 'Void the whole ticket: its items go back to For Sale'
      Anchors = [akTop, akRight]
      Caption = 'Void Ticket'
      ParentShowHint = False
      ShowHint = True
      TabOrder = 1
      OnClick = btnVoidClick
      ImageIndex = 63
      Images = DM.vilMain24
      Margin = 8
    end
  end
  object gbLines: TGroupBox
    AlignWithMargins = True
    Left = 6
    Top = 404
    Width = 1168
    Height = 227
    Margins.Left = 6
    Margins.Right = 6
    Align = alBottom
    Caption = ' Lines '
    TabOrder = 2
    ExplicitTop = 410
    object gridLines: TDBGrid
      AlignWithMargins = True
      Left = 5
      Top = 25
      Width = 1158
      Height = 197
      Align = alClient
      DataSource = dsLines
      Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit]
      ReadOnly = True
      TabOrder = 0
      TitleFont.Charset = ANSI_CHARSET
      TitleFont.Color = clWindowText
      TitleFont.Height = -15
      TitleFont.Name = 'Segoe UI'
      TitleFont.Style = []
      Columns = <
        item
          Expanded = False
          FieldName = 'INV_ITEM_BARCODE'
          Title.Caption = 'Barcode'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'DESCRIPTION'
          Title.Caption = 'Description'
          Width = 420
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'ITEM_COUNT'
          Title.Caption = 'Qty'
          Width = 50
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'LIST_PRICE'
          Title.Caption = 'List price'
          Width = 110
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'SALE_PRICE'
          Title.Caption = 'Sale price'
          Width = 110
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'DISCOUNT_SHARE'
          Title.Caption = 'Discount'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'NET_PRICE'
          Title.Caption = 'Net'
          Width = 110
          Visible = True
        end>
    end
  end
  object gbTickets: TGroupBox
    AlignWithMargins = True
    Left = 6
    Top = 74
    Width = 1168
    Height = 318
    Margins.Left = 6
    Margins.Right = 6
    Align = alClient
    Caption = ' Tickets '
    TabOrder = 1
    ExplicitTop = 63
    ExplicitHeight = 335
    object gridTickets: TDBGrid
      AlignWithMargins = True
      Left = 5
      Top = 25
      Width = 1158
      Height = 288
      Align = alClient
      DataSource = dsTickets
      Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit]
      ReadOnly = True
      TabOrder = 0
      TitleFont.Charset = ANSI_CHARSET
      TitleFont.Color = clWindowText
      TitleFont.Height = -15
      TitleFont.Name = 'Segoe UI'
      TitleFont.Style = []
      OnDrawColumnCell = gridTicketsDrawColumnCell
      Columns = <
        item
          Expanded = False
          FieldName = 'SALE_TICKET_NO'
          Title.Caption = 'Ticket #'
          Width = 80
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'SALE_DATE'
          Title.Caption = 'Date'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'LINE_COUNT'
          Title.Caption = 'Items'
          Width = 55
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'SUBTOTAL'
          Title.Caption = 'Subtotal'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'DISCOUNT_AMOUNT'
          Title.Caption = 'Discount'
          Width = 90
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'TAX_AMOUNT'
          Title.Caption = 'Tax'
          Width = 85
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'TOTAL'
          Title.Caption = 'Total'
          Width = 105
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'PAY_TYPE'
          Title.Caption = 'Paid by'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'STATUS_TEXT'
          Title.Caption = 'Status'
          Width = 90
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'VOID_DATE'
          Title.Caption = 'Voided'
          Width = 150
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'VOID_REASON'
          Title.Caption = 'Void reason'
          Width = 200
          Visible = True
        end>
    end
  end
  object qryTickets: TFDQuery
    Connection = DM.ConnFB
    FetchOptions.AssignedValues = [evMode]
    FetchOptions.Mode = fmAll
    Left = 96
    Top = 180
  end
  object dsTickets: TDataSource
    DataSet = qryTickets
    OnDataChange = dsTicketsDataChange
    Left = 176
    Top = 180
  end
  object qryLines: TFDQuery
    Connection = DM.ConnFB
    FetchOptions.AssignedValues = [evMode]
    FetchOptions.Mode = fmAll
    SQL.Strings = (
      
        'select l.SALE_LINE_NO, i.INV_ITEM_BARCODE, l.DESCRIPTION, l.ITEM' +
        '_COUNT,'
      '       l.LIST_PRICE, l.SALE_PRICE, l.DISCOUNT_SHARE, l.NET_PRICE'
      'from SALE_LINES l'
      '  left join INVENTORY_ITEMS i on i.INV_ITEM_NO = l.INV_ITEM_NO'
      'where l.SALE_NO = :SALE_NO'
      'order by l.SALE_LINE_NO')
    Left = 96
    Top = 470
    ParamData = <
      item
        Name = 'SALE_NO'
        DataType = ftInteger
        ParamType = ptInput
      end>
  end
  object dsLines: TDataSource
    DataSet = qryLines
    Left = 176
    Top = 470
  end
end
