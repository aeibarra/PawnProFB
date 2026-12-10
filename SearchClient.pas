unit SearchClient;

interface

uses
  Windows, Messages, SysUtils, Classes, Controls, Forms, Vcl.Graphics, Vcl.Dialogs,
  ExtCtrls, Grids, DBGrids, StdCtrls, Buttons, ComCtrls, DBCtrls, Mask, ActnList, DB,
  ppRelatv, ppDB, ppDBPipe, ppProd, ppClass, ppReport, ppPrnabl, ppCtrls, StrUtils,
  ppBands, ppCache, ppVar, IniFiles, Menus, System.UITypes, Variants,
  myChkBox, ppParameter, ppDesignLayer, RzForms, RzCommon, System.Actions, PawnGlobal,
  Datasnap.Provider, Datasnap.DBClient, RzButton, FireDAC.Stan.Param,
  ppStrtch, ppRegion, DrvLic_PDF417Parsing, RzTabs, uPawnPhoneEdit, RzLabel,
  RzDBLbl, RzEdit, JvExControls, JvLinkLabel, JvExStdCtrls, JvHtControls,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Error, FireDAC.DatS,
  FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client, ppComm, AdditionalFilters;

const
  sx_ProcessCardScanning = wm_User + 100;
  sx_RefreshPaymentDueDateMesg = wm_User + 101;
  { Posted, not called, after a NEW layaway is saved. By then the layaway form
    has closed and this one still has to settle; posting lets that finish before
    the items dialog opens on top of it. }
  sx_StartAddingLayawayItems   = wm_User + 102;

  { Shortest gap, in ms, that still counts as a person pressing a key.
    A PDF417 reader types its whole payload as a burst a few ms apart; nobody
    reaches for Enter that fast after the previous keystroke. }
  ScannerBurstGapMs = 40;

type
  TfrmClients = class(TForm)
    ActionListKeys: TActionList;
    ActionAddClient: TAction;
    ActionEditClient: TAction;
    ActionAddTran: TAction;
    ActionEditTran: TAction;
    ActionAddPay: TAction;
    ActionEditPay: TAction;
    ActionPrintPoliceRpt: TAction;
    ActionScanCard: TAction;
    dsInvItems: TDataSource;
    pnTop: TPanel;
    PanelClientInfo: TPanel;
    gridClients: TDBGrid;
    Panel12: TPanel;
    btnClientDelete: TBitBtn;
    btnClientAdd: TBitBtn;
    btnClientEdit: TBitBtn;
    btnPrintPolRpt: TBitBtn;
    PanelDetail: TPanel;
    SplitterBottom: TSplitter;
    Splitter1: TSplitter;
    PDBPoliceRep: TppDBPipeline;
    dsPoliceRepCust: TDataSource;
    DBPStoreInfo: TppDBPipeline;
    DBPTransaction: TppDBPipeline;
    PopMnuTransactions: TPopupMenu;
    DBPPawnItems: TppDBPipeline;
    dsPawnItems: TDataSource;
    ActionAddPurchase: TAction;
    ActionEditPurchase: TAction;
    qryPoliceRepCust: TFDQuery;
    qryPawnItems: TFDQuery;
    qryPawnStones: TFDQuery;
    qryPoliceRepCustCustno: TIntegerField;
    qryPoliceRepCustCustTicketNo: TWideStringField;
    qryPoliceRepCustCustLast: TWideStringField;
    qryPoliceRepCustCustFirst: TWideStringField;
    qryPoliceRepCustCustMid: TWideStringField;
    qryPoliceRepCustCustDOB: TDateField;
    qryPoliceRepCustCustGender: TWideStringField;
    qryPoliceRepCustCustRace: TWideStringField;
    qryPoliceRepCustCustHair: TWideStringField;
    qryPoliceRepCustCustEyes: TWideStringField;
    qryPoliceRepCustCustMark: TWideStringField;
    qryPoliceRepCustCustWeight: TFloatField;
    qryPoliceRepCustCustHeight: TWideStringField;
    qryPoliceRepCustCustAddr: TWideStringField;
    qryPoliceRepCustCustApt: TWideStringField;
    qryPoliceRepCustCustCity: TWideStringField;
    qryPoliceRepCustCustState: TWideStringField;
    qryPoliceRepCustCustZip: TWideStringField;
    qryPoliceRepCustCustPlaceEmply: TWideStringField;
    qryPoliceRepCustCustFlDrvLic: TWideStringField;
    qryPoliceRepCustCustID: TWideStringField;
    qryPoliceRepCustCustIDType: TWideStringField;
    qryPoliceRepCustCustIDAgencyState: TWideStringField;
    qryPoliceRepCustCustPhHome: TWideStringField;
    qryPoliceRepCustCustPhBussiness: TWideStringField;
    qryPoliceRepCustCustPhBeep: TWideStringField;
    qryPoliceRepCustCustPhCell: TWideStringField;
    qryPoliceRepCustCustComment: TMemoField;
    qryPawnItemsInvItemNo: TIntegerField;
    qryPawnItemsInvItemBarcode: TWideStringField;
    qryPawnItemsInvCatNo: TIntegerField;
    qryPawnItemsJType: TWideStringField;
    qryPawnItemsJStyle: TWideStringField;
    qryPawnItemsJMetal: TWideStringField;
    qryPawnItemsInvItemCount: TIntegerField;
    qryPawnItemsNote: TWideStringField;
    qryPawnItemsSizeLength: TFloatField;
    qryPawnItemsWeight: TFloatField;
    qryPawnItemsKT: TFloatField;
    qryPawnItemsCreated: TSQLTimeStampField;
    qryPawnItemsUnitCost: TFMTBCDField;
    qryPawnItemsUnitPrice: TFMTBCDField;
    qryPawnItemsInvItemStatus: TWideStringField;
    qryPawnItemsTransactionNo: TIntegerField;
    qryPawnItemsInvOriginalItemNo: TIntegerField;
    qryPawnItemsInvItemBrand: TWideStringField;
    qryPawnItemsOwnerAppNumber: TWideStringField;
    qryPawnItemsModelNumber: TWideStringField;
    qryPawnItemsSerialNumber: TWideStringField;
    qryPawnItemsGender: TWideStringField;
    qryPawnStonesStoneNo: TIntegerField;
    qryPawnStonesInvItemNo: TIntegerField;
    qryPawnStonesStoneNumber: TIntegerField;
    qryPawnStonesStoneShape: TWideStringField;
    qryPawnStonesStoneColor: TWideStringField;
    qryPawnStonesCT: TFloatField;
    qryPawnStonesWT: TFloatField;
    qryPawnStonesStoneType: TWideStringField;
    qryPawnItemscStone1Shape: TWideStringField;
    qryPawnItemscStone1Color: TWideStringField;
    qryPawnItemscStone1CT: TFloatField;
    qryPawnItemscStone1Qty: TIntegerField;
    qryPawnItemscStone2Shape: TWideStringField;
    qryPawnItemscStone2Color: TWideStringField;
    qryPawnItemscStone2CT: TFloatField;
    qryPawnItemscStone2Qty: TIntegerField;
    qryPawnItemsDescription: TWideStringField;
    mnuPawnStatusActive: TMenuItem;
    mnuPawnStatusInactive: TMenuItem;
    FormState: TRzFormState;
    PropertyStore: TRzPropertyStore;
    TimerScanningTimeOut: TTimer;
    RepPoliceLaser: TppReport;
    ppHeaderBand2: TppHeaderBand;
    ppDBText10: TppDBText;
    ppDBText21: TppDBText;
    ppDBText22: TppDBText;
    ppDBText23: TppDBText;
    ppDBText24: TppDBText;
    ppDBText52: TppDBText;
    ppDBText53: TppDBText;
    ppDBText54: TppDBText;
    ppDBText55: TppDBText;
    ppDBText56: TppDBText;
    ppLabel10: TppLabel;
    ppDBText57: TppDBText;
    ppDBText58: TppDBText;
    ppLabel11: TppLabel;
    ppLabel12: TppLabel;
    ppLabel13: TppLabel;
    ppDBText59: TppDBText;
    ppDBText60: TppDBText;
    ppDBText61: TppDBText;
    ppDBText62: TppDBText;
    ppDBText63: TppDBText;
    ppLabel14: TppLabel;
    ppDBText64: TppDBText;
    ppDBText65: TppDBText;
    ppChkPawnLetter: TmyCheckBox;
    chkChkPurchase: TmyCheckBox;
    ppDBText66: TppDBText;
    ppDBText67: TppDBText;
    ppDetailBand1: TppDetailBand;
    ppDBText68: TppDBText;
    ppDBText69: TppDBText;
    ppDBText70: TppDBText;
    ppDBText71: TppDBText;
    ppDBText72: TppDBText;
    ppDBText73: TppDBText;
    ppDBText74: TppDBText;
    ppDBText75: TppDBText;
    ppDBText76: TppDBText;
    ppDBText77: TppDBText;
    ppDBText78: TppDBText;
    ppDBText79: TppDBText;
    ppDBText80: TppDBText;
    ppDBText81: TppDBText;
    ppDBText82: TppDBText;
    ppDBText83: TppDBText;
    ppDBText84: TppDBText;
    ppDBText85: TppDBText;
    ppDBText86: TppDBText;
    ppDBText87: TppDBText;
    ppDBText88: TppDBText;
    ppDBText89: TppDBText;
    ppDBText90: TppDBText;
    ppDBText91: TppDBText;
    ppDBText92: TppDBText;
    ppFooterBand1: TppFooterBand;
    ppLabel15: TppLabel;
    ppLabel16: TppLabel;
    ppLabel17: TppLabel;
    ppLabel18: TppLabel;
    ppLabel19: TppLabel;
    ppLabel20: TppLabel;
    ppLabel21: TppLabel;
    ppLabel22: TppLabel;
    ppLabel23: TppLabel;
    ppLabel24: TppLabel;
    ppDesignLayers2: TppDesignLayers;
    ppDesignLayer2: TppDesignLayer;
    ppParameterList2: TppParameterList;
    ppLabel25: TppLabel;
    ppShape1: TppShape;
    ppLabel26: TppLabel;
    ppLabel27: TppLabel;
    ppLabel28: TppLabel;
    ppLabel29: TppLabel;
    ppLabel30: TppLabel;
    ppLabel31: TppLabel;
    ppLabel32: TppLabel;
    ppLabel33: TppLabel;
    gbSearch: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    edFirst: TEdit;
    edLast: TEdit;
    btnExit: TBitBtn;
    edTicketNo: TEdit;
    ppLabel34: TppLabel;
    ppShape2: TppShape;
    ppLine1: TppLine;
    ppLine2: TppLine;
    ppLabel35: TppLabel;
    ppLabel36: TppLabel;
    ppLabel37: TppLabel;
    ppLabel38: TppLabel;
    ppLabel39: TppLabel;
    ppLabel40: TppLabel;
    ppLine3: TppLine;
    ppLine4: TppLine;
    ppLine5: TppLine;
    ppLine6: TppLine;
    ppLine7: TppLine;
    ppLabel41: TppLabel;
    ppLabel42: TppLabel;
    ppLabel43: TppLabel;
    ppLabel44: TppLabel;
    ppLabel45: TppLabel;
    ppLine8: TppLine;
    ppLine9: TppLine;
    ppLine10: TppLine;
    ppLabel46: TppLabel;
    ppLabel47: TppLabel;
    ppLabel48: TppLabel;
    ppLabel49: TppLabel;
    ppLabel50: TppLabel;
    ppLabel51: TppLabel;
    ppLabel52: TppLabel;
    ppLabel53: TppLabel;
    ppLabel54: TppLabel;
    ppLabel55: TppLabel;
    ppLabel56: TppLabel;
    ppLabel57: TppLabel;
    ppShape3: TppShape;
    ppLabel58: TppLabel;
    ppShape4: TppShape;
    ppLabel59: TppLabel;
    ppLabel60: TppLabel;
    ppLabel61: TppLabel;
    ppLabel62: TppLabel;
    ppLabel63: TppLabel;
    ppLabel64: TppLabel;
    ppLabel65: TppLabel;
    ppLabel66: TppLabel;
    ppLabel67: TppLabel;
    ppLabel68: TppLabel;
    ppLabel69: TppLabel;
    ppLabel70: TppLabel;
    ppLabel71: TppLabel;
    ppLabel72: TppLabel;
    ppLabel73: TppLabel;
    ppLabel74: TppLabel;
    ppLabel75: TppLabel;
    ppLabel76: TppLabel;
    ppLabel77: TppLabel;
    ppLabel78: TppLabel;
    ppLabel79: TppLabel;
    ppLabel80: TppLabel;
    ppLabel81: TppLabel;
    ppLabel82: TppLabel;
    ppLabel83: TppLabel;
    ppLabel84: TppLabel;
    ppLabel85: TppLabel;
    ppLabel86: TppLabel;
    ppLabel87: TppLabel;
    ppLabel88: TppLabel;
    ppLabel89: TppLabel;
    ppLabel90: TppLabel;
    ppLabel91: TppLabel;
    ppLabel92: TppLabel;
    ppLabel93: TppLabel;
    ppLabel94: TppLabel;
    ppLabel95: TppLabel;
    ppLabel96: TppLabel;
    ppLabel97: TppLabel;
    ppLabel98: TppLabel;
    ppLabel101: TppLabel;
    ppLabel107: TppLabel;
    ppLabel113: TppLabel;
    ppLabel119: TppLabel;
    ppLabel120: TppLabel;
    ppLabel121: TppLabel;
    ppLabel122: TppLabel;
    ppLabel123: TppLabel;
    ppLabel99: TppLabel;
    ppLabel100: TppLabel;
    ppLabel108: TppLabel;
    ppLabel109: TppLabel;
    ppLabel110: TppLabel;
    ppLabel111: TppLabel;
    ppLabel112: TppLabel;
    ppLabel114: TppLabel;
    ppLabel115: TppLabel;
    ppLabel116: TppLabel;
    ppLabel117: TppLabel;
    ppLabel118: TppLabel;
    ppLabel124: TppLabel;
    ppLabel125: TppLabel;
    ppLabel126: TppLabel;
    ppLabel127: TppLabel;
    ppLabel128: TppLabel;
    ppLabel130: TppLabel;
    ppLabel131: TppLabel;
    ppLabel132: TppLabel;
    ppLabel133: TppLabel;
    ppLabel134: TppLabel;
    ppLabel135: TppLabel;
    ppLabel136: TppLabel;
    ppLabel137: TppLabel;
    ppLabel138: TppLabel;
    ppLabel139: TppLabel;
    ppLabel102: TppLabel;
    ppLabel103: TppLabel;
    ppLabel104: TppLabel;
    ppLine11: TppLine;
    ppLabel105: TppLabel;
    ppLabel106: TppLabel;
    ppLabel129: TppLabel;
    ppLine15: TppLine;
    ppLabel140: TppLabel;
    ppLabel141: TppLabel;
    ppLabel142: TppLabel;
    ppLine16: TppLine;
    ppLabel143: TppLabel;
    ppLabel144: TppLabel;
    ppLine17: TppLine;
    ppLabel145: TppLabel;
    ppLine18: TppLine;
    ppLabel147: TppLabel;
    ppLabel148: TppLabel;
    ppLabel149: TppLabel;
    ppLabel150: TppLabel;
    ppLabel151: TppLabel;
    ppLabel152: TppLabel;
    ppLine19: TppLine;
    ppLine20: TppLine;
    ppLabel146: TppLabel;
    ppLabel153: TppLabel;
    ppLine21: TppLine;
    ppLine22: TppLine;
    ppLabel154: TppLabel;
    ppShape5: TppShape;
    ppLine24: TppLine;
    ppLabel155: TppLabel;
    ppLabel156: TppLabel;
    ppLabel157: TppLabel;
    ppShape6: TppShape;
    ppLabel158: TppLabel;
    ppLine25: TppLine;
    ppLabel159: TppLabel;
    ppLine26: TppLine;
    ppLine27: TppLine;
    ppLine28: TppLine;
    ppLine30: TppLine;
    ppLine31: TppLine;
    ppLabel160: TppLabel;
    ppLabel161: TppLabel;
    ppLabel162: TppLabel;
    ppLabel163: TppLabel;
    ppLabel164: TppLabel;
    ppLabel165: TppLabel;
    ppLabel167: TppLabel;
    ppLabel168: TppLabel;
    ppLabel169: TppLabel;
    ppLabel170: TppLabel;
    ppLabel172: TppLabel;
    ppLabel173: TppLabel;
    ppLabel174: TppLabel;
    ppLabel175: TppLabel;
    ppLine34: TppLine;
    ppLine35: TppLine;
    ppLabel176: TppLabel;
    ppLine36: TppLine;
    ppLine37: TppLine;
    ppLabel177: TppLabel;
    ppLabel178: TppLabel;
    ppLabel179: TppLabel;
    ppLabel180: TppLabel;
    ppLabel181: TppLabel;
    ppLine38: TppLine;
    ppLabel182: TppLabel;
    ppLabel183: TppLabel;
    ppLabel184: TppLabel;
    ppLabel185: TppLabel;
    ppLabel186: TppLabel;
    ppLabel187: TppLabel;
    ppLabel188: TppLabel;
    ppLine39: TppLine;
    ppLabel189: TppLabel;
    ppLabel190: TppLabel;
    ppLabel191: TppLabel;
    ppLabel192: TppLabel;
    ppLabel193: TppLabel;
    ppLabel194: TppLabel;
    ppLabel195: TppLabel;
    ppShape7: TppShape;
    ppLabel196: TppLabel;
    ppLabel197: TppLabel;
    ppLabel198: TppLabel;
    ppLabel199: TppLabel;
    ppLabel200: TppLabel;
    ppLabel201: TppLabel;
    ppLabel202: TppLabel;
    ppLine40: TppLine;
    ppLine42: TppLine;
    ppShape8: TppShape;
    ppLabel203: TppLabel;
    ppLabel204: TppLabel;
    ppLabel205: TppLabel;
    ppLabel206: TppLabel;
    ppLabel207: TppLabel;
    ppLabel208: TppLabel;
    ppLabel209: TppLabel;
    ppLine23: TppLine;
    ppLine29: TppLine;
    calcItem: TppDBCalc;
    ppLine12: TppLine;
    clnPawnItems: TClientDataSet;
    dsPawnItemsLaser: TDataSource;
    prvPawnItems: TDataSetProvider;
    DBPPawnItemsLaser: TppDBPipeline;
    clnPawnItemscStone1Shape: TWideStringField;
    clnPawnItemscStone1Color: TWideStringField;
    clnPawnItemsInvItemNo: TIntegerField;
    clnPawnItemsInvItemBarcode: TWideStringField;
    clnPawnItemsInvCatNo: TIntegerField;
    clnPawnItemsJType: TWideStringField;
    clnPawnItemsJStyle: TWideStringField;
    clnPawnItemsJMetal: TWideStringField;
    clnPawnItemsInvItemCount: TIntegerField;
    clnPawnItemsNote: TWideStringField;
    clnPawnItemsSizeLength: TFloatField;
    clnPawnItemsWeight: TFloatField;
    clnPawnItemsKT: TFloatField;
    clnPawnItemsCreated: TSQLTimeStampField;
    clnPawnItemsUnitCost: TFMTBCDField;
    clnPawnItemsUnitPrice: TFMTBCDField;
    clnPawnItemsInvItemStatus: TWideStringField;
    clnPawnItemsTransactionNo: TIntegerField;
    clnPawnItemsInvOriginalItemNo: TIntegerField;
    clnPawnItemsInvItemBrand: TWideStringField;
    clnPawnItemsOwnerAppNumber: TWideStringField;
    clnPawnItemsModelNumber: TWideStringField;
    clnPawnItemsSerialNumber: TWideStringField;
    clnPawnItemsGender: TWideStringField;
    clnPawnItemsDescription: TWideStringField;
    clnPawnItemscStone1CT: TFloatField;
    clnPawnItemscStone1Qty: TIntegerField;
    clnPawnItemscStone2Shape: TWideStringField;
    clnPawnItemscStone2Color: TWideStringField;
    clnPawnItemscStone2CT: TFloatField;
    clnPawnItemscStone2Qty: TIntegerField;
    ppLine13: TppLine;
    ppLine14: TppLine;
    ppLine32: TppLine;
    ppLine33: TppLine;
    ppLine43: TppLine;
    ppLine44: TppLine;
    ppLine45: TppLine;
    ppLine46: TppLine;
    ppLine47: TppLine;
    ppLine49: TppLine;
    ppLine50: TppLine;
    ppLine51: TppLine;
    ppLine52: TppLine;
    ppLine53: TppLine;
    ppLine54: TppLine;
    ppLine55: TppLine;
    ppLine56: TppLine;
    ppLine57: TppLine;
    ppLine58: TppLine;
    ppLine59: TppLine;
    ppLine60: TppLine;
    ppLine41: TppLine;
    ppLine61: TppLine;
    ppLine62: TppLine;
    ppLine63: TppLine;
    btnClearSearchFields: TSpeedButton;
    ActionClearSearchFields: TAction;
    Action1: TAction;
    btnSearch: TRzBitBtn;
    qryPoliceRepCustCCustPhHome: TWideStringField;
    qryPoliceRepCustCCustPhBussiness: TWideStringField;
    qryPoliceRepCustCCustPhBeep: TWideStringField;
    qryPoliceRepCustcCustPhCell: TWideStringField;
    qryPoliceRepCustcCustFlDrvLic: TWideStringField;
    Label5: TLabel;
    RptPoliceLaserPrePrinted: TppReport;
    ppHeaderBand3: TppHeaderBand;
    ppDBText93: TppDBText;
    ppDBText94: TppDBText;
    ppDBText95: TppDBText;
    ppDBText96: TppDBText;
    ppDBText97: TppDBText;
    ppDBText98: TppDBText;
    ppDBText99: TppDBText;
    ppDBText100: TppDBText;
    ppDBText101: TppDBText;
    ppDBText102: TppDBText;
    ppLabel6: TppLabel;
    ppDBText103: TppDBText;
    ppDBText104: TppDBText;
    ppLabel166: TppLabel;
    ppLabel171: TppLabel;
    ppLabel210: TppLabel;
    ppDBText105: TppDBText;
    ppDBText106: TppDBText;
    ppDBText107: TppDBText;
    ppDBText108: TppDBText;
    ppDBText109: TppDBText;
    ppLabel211: TppLabel;
    ppDBText110: TppDBText;
    ppDBText111: TppDBText;
    ppChkPawnLetterPrePrinted: TmyCheckBox;
    chkChkPurchaseLetterPrePrinted: TmyCheckBox;
    ppDBText112: TppDBText;
    ppDBText113: TppDBText;
    DetailBandpPreLaser2: TppDetailBand;
    ppDBText114: TppDBText;
    ppDBText115: TppDBText;
    ppDBText116: TppDBText;
    ppDBText117: TppDBText;
    ppDBText118: TppDBText;
    ppDBText119: TppDBText;
    ppDBText120: TppDBText;
    ppDBText121: TppDBText;
    ppDBText122: TppDBText;
    ppDBText123: TppDBText;
    ppDBText124: TppDBText;
    ppDBText125: TppDBText;
    ppDBText126: TppDBText;
    ppDBText127: TppDBText;
    ppDBText128: TppDBText;
    ppDBText129: TppDBText;
    ppDBText130: TppDBText;
    ppDBText131: TppDBText;
    ppDBText132: TppDBText;
    ppDBText133: TppDBText;
    ppDBText134: TppDBText;
    ppDBText135: TppDBText;
    ppDBText136: TppDBText;
    ppDBText137: TppDBText;
    ppDBText138: TppDBText;
    ppFooterBand2: TppFooterBand;
    ppLabel212: TppLabel;
    ppLabel213: TppLabel;
    ppLabel214: TppLabel;
    ppLabel215: TppLabel;
    ppLabel216: TppLabel;
    ppLabel217: TppLabel;
    ppLabel218: TppLabel;
    ppLabel219: TppLabel;
    ppLabel220: TppLabel;
    ppLabel221: TppLabel;
    ppDesignLayers3: TppDesignLayers;
    ppDesignLayer3: TppDesignLayer;
    ppParameterList3: TppParameterList;
    RptDotMatrix0924: TppReport;
    ppHeaderBand4: TppHeaderBand;
    ppDBText139: TppDBText;
    ppDBText140: TppDBText;
    ppDBText141: TppDBText;
    ppDBText142: TppDBText;
    ppDBText143: TppDBText;
    ppDBText144: TppDBText;
    ppDBText145: TppDBText;
    ppDBText146: TppDBText;
    ppDBText147: TppDBText;
    ppDBText148: TppDBText;
    ppLabel223: TppLabel;
    ppDBText149: TppDBText;
    ppDBText150: TppDBText;
    ppLabel224: TppLabel;
    ppLabel225: TppLabel;
    ppLabel226: TppLabel;
    ppDBText151: TppDBText;
    ppDBText152: TppDBText;
    ppDBText153: TppDBText;
    ppDBText154: TppDBText;
    ppDBText155: TppDBText;
    ppLabel227: TppLabel;
    ppDBText156: TppDBText;
    ppDBText157: TppDBText;
    ppChkPawn0924: TmyCheckBox;
    ppChkPurchase0924: TmyCheckBox;
    ppDBText158: TppDBText;
    ppDBText159: TppDBText;
    ppDetailBand3: TppDetailBand;
    ppDBText160: TppDBText;
    ppDBText161: TppDBText;
    ppDBText162: TppDBText;
    ppDBText163: TppDBText;
    ppDBText164: TppDBText;
    ppDBText165: TppDBText;
    ppDBText166: TppDBText;
    ppDBText167: TppDBText;
    ppDBText168: TppDBText;
    ppDBText169: TppDBText;
    ppDBText170: TppDBText;
    ppDBText171: TppDBText;
    ppDBText172: TppDBText;
    ppDBText173: TppDBText;
    ppDBText174: TppDBText;
    ppDBText175: TppDBText;
    ppDBText176: TppDBText;
    ppDBText177: TppDBText;
    ppDBText178: TppDBText;
    ppDBText179: TppDBText;
    ppDBText180: TppDBText;
    ppDBText181: TppDBText;
    ppDBText182: TppDBText;
    ppDBText183: TppDBText;
    ppDBText184: TppDBText;
    ppFooterBand3: TppFooterBand;
    ppLabel228: TppLabel;
    ppLabel229: TppLabel;
    ppLabel230: TppLabel;
    ppLabel231: TppLabel;
    ppLabel232: TppLabel;
    ppLabel233: TppLabel;
    ppLabel234: TppLabel;
    ppLabel235: TppLabel;
    ppLabel236: TppLabel;
    ppLabel237: TppLabel;
    ppDesignLayers4: TppDesignLayers;
    ppDesignLayer4: TppDesignLayer;
    ppParameterList4: TppParameterList;
    RptPoliceRep: TppReport;
    ppHeaderBand1: TppHeaderBand;
    ppDBText1: TppDBText;
    ppDBText2: TppDBText;
    ppDBText3: TppDBText;
    ppDBText4: TppDBText;
    ppDBText5: TppDBText;
    ppDBText6: TppDBText;
    ppDBText7: TppDBText;
    ppDBText11: TppDBText;
    ppDBText12: TppDBText;
    ppDBText13: TppDBText;
    ppLabel1: TppLabel;
    ppDBText14: TppDBText;
    ppDBText15: TppDBText;
    ppLabel2: TppLabel;
    ppLabel3: TppLabel;
    ppLabel4: TppLabel;
    ppDBText16: TppDBText;
    ppDBText17: TppDBText;
    ppDBText18: TppDBText;
    ppDBText19: TppDBText;
    ppDBText20: TppDBText;
    ppLabel5: TppLabel;
    ppDBText50: TppDBText;
    ppDBText51: TppDBText;
    ppChkPawn: TmyCheckBox;
    ppChkPurchase: TmyCheckBox;
    ppDBText8: TppDBText;
    ppDBText9: TppDBText;
    DetailBand: TppDetailBand;
    ppDBText25: TppDBText;
    ppDBText26: TppDBText;
    ppDBText27: TppDBText;
    ppDBText28: TppDBText;
    ppDBText29: TppDBText;
    ppDBText30: TppDBText;
    ppDBText32: TppDBText;
    ppDBText33: TppDBText;
    ppDBText34: TppDBText;
    ppDBText35: TppDBText;
    ppDBText36: TppDBText;
    ppDBText37: TppDBText;
    ppDBText38: TppDBText;
    ppDBText39: TppDBText;
    ppDBText40: TppDBText;
    ppDBText41: TppDBText;
    ppDBText43: TppDBText;
    ppDBText44: TppDBText;
    ppDBText42: TppDBText;
    ppDBText45: TppDBText;
    ppDBText46: TppDBText;
    ppDBText47: TppDBText;
    ppDBText48: TppDBText;
    ppDBText49: TppDBText;
    ppDBText31: TppDBText;
    FooterBand: TppFooterBand;
    lblAmount: TppLabel;
    ppLabel7: TppLabel;
    lblTranInterestAtMaturity: TppLabel;
    lblTotalAmountAtMaturity: TppLabel;
    lblAnnualPercRate: TppLabel;
    lblTranMaturity: TppLabel;
    lblPawnDefaultDate: TppLabel;
    lblTAmountRedeemDefaultDate: TppLabel;
    ppLabel8: TppLabel;
    ppLabel9: TppLabel;
    ppDesignLayers1: TppDesignLayers;
    ppDesignLayer1: TppDesignLayer;
    ppParameterList1: TppParameterList;
    lblPrePrintedLaserPageType: TppLabel;
    lblPageTypeInitial: TppLabel;
    rgStoreName: TppRegion;
    ppRegion2: TppRegion;
    lblStoreName2: TppLabel;
    TimerForScan: TTimer;
    qryPoliceRepCustcPrnHPhone: TWideStringField;
    qryPawnItemsWeightUnit: TWideStringField;
    clnPawnItemsWeightUnit: TWideStringField;
    qryPawnItemscWeightToPrint: TWideStringField;
    clnPawnItemscWeightToPrint: TWideStringField;
    qryPawnItemscStone1WT: TWideStringField;
    qryPawnItemscStone2WT: TWideStringField;
    clnPawnItemscStone1WT: TWideStringField;
    clnPawnItemscStone2WT: TWideStringField;
    qryPawnStonesStoneWeightUnit: TWideStringField;
    pgTransactions: TRzPageControl;
    TabPawnTran: TRzTabSheet;
    TabPurchaseTran: TRzTabSheet;
    gridPawn: TDBGrid;
    Panel4: TPanel;
    btnDelPawn: TBitBtn;
    btnNewPathWithItems: TRzBitBtn;
    DBGrid6: TDBGrid;
    Panel5: TPanel;
    btnNewPurchase: TBitBtn;
    btnEditPurchase: TBitBtn;
    btnDeletePurchase: TBitBtn;
    pgTransDetail: TRzPageControl;
    TabPayment: TRzTabSheet;
    TabItems: TRzTabSheet;
    gridItems: TDBGrid;
    Panel7: TPanel;
    bntCalcUnitcost: TRzToolButton;
    btnAddInvItems: TBitBtn;
    btnEditInvItems: TBitBtn;
    btnDeleteItem: TBitBtn;
    btnItemPictures: TRzBitBtn;
    gridPayments: TDBGrid;
    Panel3: TPanel;
    btnPayAdd: TBitBtn;
    btnPayEdit: TBitBtn;
    btnPayDelete: TBitBtn;
    PopMnuPawnItems: TPopupMenu;
    popItemSell: TMenuItem;
    popItemQuickSale: TMenuItem;
    popmnuItemRedeemed: TMenuItem;
    popmnuItemDefaulted: TMenuItem;
    N1: TMenuItem;
    popmnuItemMeltedScrap: TMenuItem;
    popmnuItemForSale: TMenuItem;
    popmnuItemUndecided: TMenuItem;
    popmnuItemPawned: TMenuItem;
    N2: TMenuItem;
    btnPrintPayReceipt: TRzToolButton;
    btnPrintEnvLabel: TRzToolButton;
    edPhone: TPawnPhoneEdit;
    pnPawnPayBalance: TPanel;
    pnPawnItemBalance: TPanel;
    lblNextPaymentInfoItems: TJvLinkLabel;
    lblNextPaymentInfo: TJvLinkLabel;
    TabLayawayTran: TRzTabSheet;
    DBGrid1: TDBGrid;
    Panel6: TPanel;
    btnNewLayaway: TBitBtn;
    btnEditLayaway: TBitBtn;
    btnDeleteLayaway: TBitBtn;
    btnLayawayRcpt: TRzToolButton;
    PopMnuLayaway: TPopupMenu;
    mnuCloseLayaway: TMenuItem;
    N3: TMenuItem;
    mnuReOpenLayaway: TMenuItem;
    btnCloseLayaway: TBitBtn;
    btnAdjPoliceReport: TRzToolButton;
    qryInvItems: TFDQuery;
    qryInvItemsHAS_PICS: TBooleanField;
    qryInvItemsINV_ITEM_NO: TIntegerField;
    qryInvItemsINV_ITEM_BARCODE: TWideStringField;
    qryInvItemsINV_CAT_NO: TIntegerField;
    qryInvItemsJ_TYPE: TWideStringField;
    qryInvItemsJ_STYLE: TWideStringField;
    qryInvItemsJ_METAL: TWideStringField;
    qryInvItemsINV_ITEM_COUNT: TIntegerField;
    qryInvItemsNOTE: TWideStringField;
    qryInvItemsSIZE_LENGTH: TFloatField;
    qryInvItemsWEIGHT: TFloatField;
    qryInvItemsKT: TFloatField;
    qryInvItemsCREATED: TSQLTimeStampField;
    qryInvItemsUNIT_COST: TFMTBCDField;
    qryInvItemsUNIT_PRICE: TFMTBCDField;
    qryInvItemsINV_ITEM_STATUS: TWideStringField;
    qryInvItemsTRANSACTION_NO: TIntegerField;
    qryInvItemsINV_ORIGINAL_ITEM_NO: TIntegerField;
    qryInvItemsINV_ITEM_BRAND: TWideStringField;
    qryInvItemsSERIAL_NUMBER: TWideStringField;
    qryInvItemsOWNER_APP_NUMBER: TWideStringField;
    qryInvItemsMODEL_NUMBER: TWideStringField;
    qryInvItemsGENDER: TWideStringField;
    qryInvItemsDESCRIPTION: TWideStringField;
    qryInvItemsWEIGHT_UNIT: TWideStringField;
    qryInvItemsPAWNED_DATE: TDateField;
    qryInvItemsPURCHASE_DATE: TDateField;
    qryInvItemsREDEEMED_DATE: TDateField;
    qryInvItemsDEFAULTED_DATE: TDateField;
    qryInvItemsMELTED_DATE: TDateField;
    qryInvItemsFORSALE_DATE: TDateField;
    qryInvItemsSOLD_DATE: TDateField;
    qryInvItemsLAYAWAY_DATE: TDateField;
    qryInvItemscType: TWideStringField;
    qryInvItemscStyle: TWideStringField;
    qryInvItemscMetal: TWideStringField;
    qryInvItemscTotalWeight: TFloatField;
    qryInvItemscStatus: TWideStringField;
    qryInvItemscStatusDate: TDateField;
    qryInvItemscHasPics: TWideStringField;
    qryStyles: TFDMemTable;
    qryTypes: TFDMemTable;
    qryMetal: TFDMemTable;
    qryStylesJ_STYLE: TWideStringField;
    qryStylesJ_STYLE_DESC: TWideStringField;
    qryTypesJ_TYPE: TWideStringField;
    qryTypesJ_TYPE_DESC: TWideStringField;
    qryMetalJ_METAL: TWideStringField;
    qryMetalJ_METAL_DESC: TWideStringField;
    btnCustPicID: TBitBtn;
    btnReactivate: TBitBtn;
    btnChangePawnStatus: TBitBtn;
    btnReactivatePurchase: TBitBtn;
    btnChangePurchaseStatus: TBitBtn;
    N4: TMenuItem;
    popItemHistory: TMenuItem;
    btnAddFilters: TRzToolButton;
    lblAddFilters: TRzLabel;
    btnNewPawn: TBitBtn;
    btnEditPawn: TBitBtn;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure btnSearchClick(Sender: TObject);
    procedure btnClientEditClick(Sender: TObject);
    procedure btnClientAddClick(Sender: TObject);
    procedure btnClientDeleteClick(Sender: TObject);
    procedure btnTranEditClick(Sender: TObject);
    procedure btnTranAddClick(Sender: TObject);
    procedure btnTranDeleteClick(Sender: TObject);
    procedure btnPayEditClick(Sender: TObject);
    procedure btnPayAddClick(Sender: TObject);
    procedure btnPayDeleteClick(Sender: TObject);
    procedure btnPrintPolRptClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure ActionScanCardExecute(Sender: TObject);
    procedure btnAddInvItemsClick(Sender: TObject);
    procedure btnEditInvItemsClick(Sender: TObject);
    procedure qryInvItemsCalcFields(DataSet: TDataSet);
    procedure qryInvItemsNewRecord(DataSet: TDataSet);
    procedure qryInvItemsAfterPost(DataSet: TDataSet);
    procedure ppLabel1GetText(Sender: TObject; var Text: String);
    procedure txtAdjTopMarginKeyPress(Sender: TObject; var Key: Char);
    procedure ppLabel2GetText(Sender: TObject; var Text: String);
    procedure ppLabel3GetText(Sender: TObject; var Text: String);
    procedure ppLabel4GetText(Sender: TObject; var Text: String);
    procedure ppLabel5GetText(Sender: TObject; var Text: String);
    procedure btnNewWithCopyItemsClick(Sender: TObject);
    procedure btnDeleteItemClick(Sender: TObject);
    procedure qryPawnItemsCalcFields(DataSet: TDataSet);
    procedure pgTransactionsChange(Sender: TObject);
    procedure btnNewPurchaseClick(Sender: TObject);
    procedure btnEditPurchaseClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure lblAmountGetText(Sender: TObject; var Text: String);
    procedure ppLabel7GetText(Sender: TObject; var Text: String);
    procedure lblTranInterestAtMaturityGetText(Sender: TObject;
      var Text: String);
    procedure lblTotalAmountAtMaturityGetText(Sender: TObject; var Text: String);
    procedure lblAnnualPercRateGetText(Sender: TObject; var Text: String);
    procedure lblTranMaturityGetText(Sender: TObject; var Text: String);
    procedure lblPawnDefaultDateGetText(Sender: TObject; var Text: String);
    procedure lblTAmountRedeemDefaultDateGetText(Sender: TObject;
      var Text: String);
    procedure ppChkPurchasePrint(Sender: TObject);
    procedure ppChkPawnPrint(Sender: TObject);
    procedure btnAdjPoliceReportClick(Sender: TObject);
    procedure ppLabel8GetText(Sender: TObject; var Text: string);
    procedure ppLabel9GetText(Sender: TObject; var Text: string);
    procedure bntCalcUnitcostClick(Sender: TObject);
    procedure btnExitClick(Sender: TObject);
    procedure PopMnuTransactionsPopup(Sender: TObject);
    procedure mnuPawnStatusActiveClick(Sender: TObject);
    procedure DBGridTranDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormKeyPress(Sender: TObject; var Key: Char);
    procedure TimerScanningTimeOutTimer(Sender: TObject);
    procedure ppLabel176GetText(Sender: TObject; var Text: string);
    procedure btnClearSearchFieldsClick(Sender: TObject);
    procedure btnAddFiltersClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure qryPoliceRepCustCalcFields(DataSet: TDataSet);
    procedure btnItemPicturesClick(Sender: TObject);
    procedure btnCustPicIDClick(Sender: TObject);
    procedure TimerForScanTimer(Sender: TObject);
    procedure btnTestClick(Sender: TObject);
    procedure pgTransDetailChange(Sender: TObject);
    procedure btnPrintPayReceiptClick(Sender: TObject);
    procedure gridItemsDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure gridClientsDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure PopMnuPawnItemsPopup(Sender: TObject);
    procedure popItemSellClick(Sender: TObject);
    procedure popItemQuickSaleClick(Sender: TObject);
    procedure popmnuItemRedeemedClick(Sender: TObject);
    procedure popmnuItemDefaultedClick(Sender: TObject);
    procedure popmnuItemMeltedScrapClick(Sender: TObject);
    procedure popmnuItemForSaleClick(Sender: TObject);
    procedure popmnuItemPawnedClick(Sender: TObject);
    procedure popmnuItemUndecidedClick(Sender: TObject);
    procedure btnPrintEnvLabelClick(Sender: TObject);
    procedure gridPaymentsDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure btnNewLayawayClick(Sender: TObject);
    procedure btnLayawayRcptClick(Sender: TObject);
    procedure btnEditLayawayClick(Sender: TObject);
    procedure DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure PopMnuLayawayPopup(Sender: TObject);
    procedure mnuCloseLayawayClick(Sender: TObject);
    procedure btnCloseLayawayClick(Sender: TObject);
    procedure mnuPawnStatusInactiveClick(Sender: TObject);
    procedure mnuReOpenLayawayClick(Sender: TObject);
    procedure btnReactivateClick(Sender: TObject);
    procedure btnChangePawnStatusClick(Sender: TObject);
    procedure Panel4Resize(Sender: TObject);
    procedure btnReactivatePurchaseClick(Sender: TObject);
    procedure btnChangePurchaseStatusClick(Sender: TObject);
    procedure popItemHistoryClick(Sender: TObject);
  private
    LastThreeKeys: TKeyQueue;
    ScanningCard, PreHeaderDetected: boolean;
    ReadingCardBuffer: string;
    CardScanNewLineCounter: integer;
    ScanningPDF417Barcode: boolean;
    ReadChars: string;
    ScanData: TScanDataList;
    ScanIdleChecks: Integer;
    LastDataCount: integer;
    FLastKeyTick: Cardinal;
    // Extra transaction-based filters chosen in TfrmAdditionalFilters.
    FClientFilters: TClientFilters;
    procedure AddToKeyQueue(Key: Word);
    function MatchLastKeys(KeyPattern: TKeyQueue): boolean;
    procedure ProcessScannedCard(var Msg: TMessage); Message sx_ProcessCardScanning;
    procedure KeyPressForMagneticScan(var Key: Char);
    procedure PopulateFieldsWithDrvLicInfo(const DrvLicInfo: TDriverLicenseInfo);
    function ProcessAndShowBarcodeData: Boolean;
    procedure AddEditTransaction(NewTransaction: boolean);
    function GetPawnItemStatus(out AStatusDate: TDateTime): string;
    function GetItemAction(out AActionDate: TDateTime): string;
    procedure UpdateStatusOnSelectedItemInPopUp(TransactionNo, ItemNo: integer;
      const RedeemedDate, DefaultedDate, MeltedDate, ForSaleDate: variant);
    procedure GetPaymentDueDateBalanceMessage;
    procedure UpdatePawnStatusActions;
    procedure UpdatePurchaseStatusActions;
    function CurrentTranType: string;
    function TabTranType: string;
    procedure UpdatePayReceiptButton;
    procedure UpdateTranTabButtons;
    procedure PrintLayawayReceipt;
    procedure SetSelectedPurchaseItemStatus(PurchaseItemAction: integer);
    function ItemDefaultedDate: variant;
    procedure ProcessNewPaymentDueDateMessage(var Msg: TMessage); Message sx_RefreshPaymentDueDateMesg;
    procedure ProcessStartAddingLayawayItems(var Msg: TMessage); Message sx_StartAddingLayawayItems;
    procedure AddEditPayments(NewRow: boolean);
    procedure AddEditLayaway(NewRow: boolean);
    function IsInactiveLayawaySelected: boolean;
    function IsClosedPawnSelected: boolean;
    function SelectedTransactionItemCount: Integer;
    function SearchFieldFocused: boolean;
    procedure ShowClientFilters;
    procedure GoToSearchedTicket(const TicketNo: string);
  public
//    PoliceRptPrinter, PoliceRptPrinterBin, PayReceiptPrinterName, PayReceiptPrinterNameBin: string;
    procedure OpenClientsQuery(FName, LName: string);
    procedure SaveTopMarginPolRep;
    procedure CalcPawnAmountFromItemCost(var PawnAmount: Currency; var ItemsWithNoEnteredCost: integer);
    procedure RefreshCurrentTransaction;
  private
    { What the DATA says about the two pawn status buttons, kept apart from
      whether they currently FIT. See ApplyPawnStatusButtonFit. }
    FPawnStatusWanted: boolean;
    FReactivatePawnWanted: boolean;
    function AskDeleteReason(const Caption: string; out Reason: string): boolean;
    procedure ApplyPawnStatusButtonFit;
  end;

// Called by other screens (sale drawer, Sell Items) after they change item
// statuses, so an open client screen does not keep showing the old status.
procedure RefreshClientsAfterItemChange;

var
  frmClients: TfrmClients;

implementation

uses PawnMain, PawnDM, EnterClientInfo, EnterTransactions,
  EnterPayment, CardReader, EditInvItem, Entertems,
  EnterPurchase, PoliceAdj, IDNumCalc, ItemPictures,
  ReportsDM, uPrinting, EnterLayaway,
  PaymentLayaway, ConfirmCloseLayaway, GLbUtils, PawnChangeStatus, PurchaseChangeStatus, uPawnDialogs,
  ItemHistory, Inventory, QuickSale, SellItems, SaleTickets, uGridIcons;

{$R *.DFM}

procedure RefreshClientsAfterItemChange;
begin
  if frmClients <> nil then
    frmClients.RefreshCurrentTransaction;
end;

{ Reloads the transactions and items, then puts the cursor back on the same
  transaction and item. By key, not by row number: the transaction list is
  ordered by TRAN_STATUS first, so a status change moves the row and a plain
  row-number refresh would land on a different pawn. Skipped while either
  dataset is being edited -- reopening it would throw the edit away. }
procedure TfrmClients.RefreshCurrentTransaction;
var
  TranNo, ItemNo: Variant;
begin
  if not DM.qryTransactions.Active or (DM.qryTransactions.State in dsEditModes) or
     (qryInvItems.State in dsEditModes) then
    exit;

  TranNo := DM.qryTransactionsTRANSACTION_NO.Value;
  ItemNo := Null;
  if qryInvItems.Active and not qryInvItems.IsEmpty then
    ItemNo := qryInvItemsINV_ITEM_NO.Value;

  DM.RefreshFBQry(DM.qryTransactions, TranNo, 'TRANSACTION_NO');
  if qryInvItems.Active then
    DM.RefreshFBQry(qryInvItems, ItemNo, 'INV_ITEM_NO');
end;

procedure TfrmClients.OpenClientsQuery(FName, LName: string);
var
  SQLStr: string;
begin
  DM.qryCustomers.Close;

  if FName <> '' then
    Fname := '%' + FName + '%'
  else
    Fname := '%';

  if LName <> '' then
    LName := '%' + LName + '%'
  else
    LName := '%';

  SQLStr := DM.SaveCustQry;

  if trim(edTicketNo.Text) <> '' then
    begin
      SQLStr := ReplaceStr(SQLStr, '--SearchByTicketNo', ' AND CUST_NO in (select CUST_NO from TRANSACTIONS where TRAN_TICKET_NO = ' + QuotedStr(trim(edTicketNo.Text)) + ') ');
    end;

  if trim(edPhone.Digits) <> '' then
    begin
      SQLStr := ReplaceStr(SQLStr, '--SearchByPhone', ' AND ' + QuotedStr( trim(edPhone.Digits) ) + ' in (CUST_PH_BEEP, CUST_PH_BUSINESS, CUST_PH_CELL, CUST_PH_HOME) ');
    end;

  if FClientFilters <> [] then
    SQLStr := ReplaceStr(SQLStr, '--AdditionalFilters', ClientFiltersSQL(FClientFilters));


  DM.qryCustomers.SQL.Text := SQLStr;

  DM.qryCustomers.Params.ParamByName('CUST_LAST').AsString := LName;
  DM.qryCustomers.Params.ParamByName('CUST_FIRST').AsString := Fname;

  Screen.Cursor := crHourGlass;
  try
    DM.qryCustomers.Open;

    pgTransactionsChange(nil);
    DM.qryCustomersAfterScroll(nil);
    GoToSearchedTicket(Trim(edTicketNo.Text));
  finally
    Screen.Cursor := crDefault;
  end;
end;

{ A search by ticket number lands on that ticket: its tab (pawn, purchase or
  layaway) and its row, so the clerk doesn't look for it again in a long list.
  For the customer the search selected. Pawns and layaways have separate
  ticket counters, so one customer can have both with the same number: the
  newest is taken. }
procedure TfrmClients.GoToSearchedTicket(const TicketNo: string);
var
  Q: TFDQuery;
  TranNo, TabIndex: integer;
  TranType: string;
begin
  if (TicketNo = '') or not DM.qryCustomers.Active or DM.qryCustomers.IsEmpty then
    exit;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := DM.ConnFB;
    Q.SQL.Text :=
      'SELECT FIRST 1 TRANSACTION_NO, TRAN_TYPE FROM TRANSACTIONS ' +
      'WHERE CUST_NO = :CUST_NO AND TRAN_TICKET_NO = :TICKET_NO ' +
      '  AND TRAN_TYPE IN (''P'', ''U'', ''L'') ' +
      'ORDER BY TRANSACTION_NO DESC';
    Q.ParamByName('CUST_NO').AsInteger := DM.qryCustomersCUST_NO.AsInteger;
    Q.ParamByName('TICKET_NO').AsString := TicketNo;
    Q.Open;
    if Q.IsEmpty then
      exit;
    TranNo := Q.FieldByName('TRANSACTION_NO').AsInteger;
    TranType := Q.FieldByName('TRAN_TYPE').AsString;
  finally
    Q.Free;
  end;

  if TranType = TranPurchase then
    TabIndex := 1
  else if TranType = TranLayaway then
    TabIndex := 2
  else
    TabIndex := 0;
  if pgTransactions.ActivePageIndex <> TabIndex then
    begin
      pgTransactions.ActivePageIndex := TabIndex;
      pgTransactionsChange(nil);   // sets the tab's filter
    end;

  DM.qryTransactions.Locate('TRANSACTION_NO', TranNo, []);
end;

procedure TfrmClients.FormDestroy(Sender: TObject);
begin
  // caFree releases a modeless form after OnClose returns.  Keep the global
  // reference valid until destruction actually starts; clearing it in
  // FormClose opens a window in which PawnMain can try to create a second
  // owner-named frmClients while this instance is still registered.
  if frmClients = Self then
    frmClients := nil;

  // ScanData was created in FormCreate and never freed -- a leak on every
  // open/close of this screen. FreeAndNil so it's released exactly once and a
  // re-entry can't double-free it.
  FreeAndNil(ScanData);
end;

procedure TfrmClients.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  // The persisted layout is cosmetic; a failure saving it must not prevent
  // caFree from starting the form's destruction.
  try
    PropertyStore.Save;
  except
  end;
  DM.qryTransactions.Filter := '';

//  frmPawnMain.ClientsMnu.Visible := false;
  frmPawnMain.btnTabClient.Enabled := false;

  DM.qryPayments.Close;
  DM.qryTransactions.Close;
  DM.qryCustomers.Close;
//  PostMessage(frmPawnMain.Handle, sx_CloseClients, 0, 0);

  SaveTopMarginPolRep;

  Action := caFree;

end;

procedure TfrmClients.FormShow(Sender: TObject);
begin
  ShowClientFilters;
  btnChangePawnStatus.Left := btnReactivate.Left;
  lblNextPaymentInfo.Caption := '';
  lblNextPaymentInfoItems.Caption := '';

  pgTransDetail.ActivePageIndex := 1;
  pgTransactions.ActivePageIndex := 0;

  // Reload printer settings from the INI FIRST, then use them — otherwise the
  // button visibility (and any print launched from this form) can act on stale
  // values from a prior load / a setting just changed in the setup screen.
  ReloadPrinterSettings;

  // A print button shows when this PC has a printer for that document.
  UpdateTranTabButtons;
  btnLayawayRcpt.Visible := CanPrint(pdLayawayRcpt);
  btnLayawayRcpt.ImageIndex := ReceiptButtonImage(pdLayawayRcpt);

  DM.RefreshStoreQry;

  btnAdjPoliceReport.Visible := DM.qryStorePOLICE_REPORT_TO_PRINT.AsInteger in [1, 3, 4];

  { In FILE storage mode a blank image folder means there's nowhere to view or
    store item pictures, so disable the button. DATABASE mode keeps it enabled
    (images come from the DB; the path is intentionally blank there). }
  btnItemPictures.Enabled := (ImageStorageMode <> ImageStorageMode_File) or
                             (Trim(ImagesStoragePath) <> '');
  btnCustPicID.Enabled := btnItemPictures.Enabled;

  DM.GetJTypes(qryTypes);
  DM.GetJStyles(qryStyles);
  DM.GetJMetals(qryMetal);
//  qryStatus.Open;

  qryInvItems.Open;

  OpenClientsQuery('', '');
  DM.qryTransactions.Open;
  DM.qryPayments.Open;
  DM.qryLastPayment.Open;

  DM.RefreshStoreQry;

  //txtAdjTopMargin.Text := IntToStr(DM.qryStoreSTORE_ADJ_TOP_MARG.AsInteger);
//  frmPawnMain.ClientsMnu.Visible := true;
  frmPawnMain.btnTabClient.Enabled := true;

  edFirst.SetFocus;
  pgTransDetailChange(nil);
  UpdatePawnStatusActions;
  Invalidate;
end;

procedure TfrmClients.btnSearchClick(Sender: TObject);
begin
  OpenClientsQuery(trim(edFirst.Text), trim(edLast.Text));
end;

procedure TfrmClients.btnClientEditClick(Sender: TObject);
begin
  if DM.qryCustomersCUST_NO.AsInteger <= 0 then
    begin
      MessageDlg('Nothing to edit.', mtInformation, [mbOK], 0);
      exit;
    end;

  frmEnterClientInfo := TfrmEnterClientInfo.Create(Self);
  try
    frmEnterClientInfo.NewRow := false;
    frmEnterClientInfo.ShowModal;
  finally
    frmEnterClientInfo.Free;
  end;
end;

procedure TfrmClients.btnClearSearchFieldsClick(Sender: TObject);
var
  HadFilters: boolean;
begin
  edFirst.Text := '';
  edLast.Text := '';
  edTicketNo.Text := '';
  edPhone.ClearField;

  // The additional filters are cleared too. Unlike the text fields they are
  // not visible in the grid's search boxes, so re-run the search right away --
  // otherwise the list would stay filtered with an empty label.
  HadFilters := FClientFilters <> [];
  FClientFilters := [];
  ShowClientFilters;
  if HadFilters then
    btnSearchClick(Sender);

  edFirst.SetFocus;
end;

procedure TfrmClients.ShowClientFilters;
begin
  lblAddFilters.Caption := ClientFiltersText(FClientFilters);
  lblAddFilters.Hint := lblAddFilters.Caption;
  lblAddFilters.ShowHint := lblAddFilters.Caption <> '';
end;

procedure TfrmClients.btnAddFiltersClick(Sender: TObject);
var
  Dlg: TfrmAdditionalFilters;
begin
  Dlg := TfrmAdditionalFilters.Create(Self);
  try
    Dlg.Filters := FClientFilters;
    if Dlg.ShowModal <> mrOk then
      exit;
    FClientFilters := Dlg.Filters;
  finally
    Dlg.Free;
  end;

  ShowClientFilters;
  btnSearchClick(Sender);
end;

procedure TfrmClients.btnClientAddClick(Sender: TObject);
begin
  frmEnterClientInfo := TfrmEnterClientInfo.Create(Self);
  try
    frmEnterClientInfo.NewRow := true;
    frmEnterClientInfo.ShowModal;
  finally
    frmEnterClientInfo.Free;
  end;
end;

{ A client is deleted only when nothing is recorded for them. The database
  deletes a client's transactions, items and payments with the client
  (FK_TRANSACTIONS_CUSTOMER is ON DELETE CASCADE): one click would erase their
  whole history, without the reason and the sale-ticket voids that Delete
  Transaction takes care of. A client entered by mistake has nothing yet; their
  ID photos go with them. }
procedure TfrmClients.btnClientDeleteClick(Sender: TObject);
var
  CustNo, TranCount, PhotoNo: integer;
  Photos: TArray<integer>;
  Q: TFDQuery;
  StartedFBTrans: Boolean;
begin
  if not DM.qryCustomers.Active or DM.qryCustomers.IsEmpty then
    exit;
  CustNo := DM.qryCustomersCUST_NO.AsInteger;

  TranCount := DM.ConnFB.ExecSQLScalar('SELECT COUNT(*) FROM TRANSACTIONS WHERE CUST_NO = :C', [CustNo]);
  if TranCount > 0 then
    begin
      PawnInfo(Format('This client has %d transaction(s), so the client cannot be deleted: ' +
                      'it would delete all their pawns, purchases and layaways too.' + sLineBreak + sLineBreak +
                      'If they were entered by mistake, delete the transactions first.', [TranCount]),
               'Delete Client', Self);
      exit;
    end;

  if not PawnConfirm('Delete this client?', 'Delete Client', Self) then
    exit;

  // Their ID photos: customer-ID type only (an item picture can have the same
  // row number).
  Photos := nil;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := DM.ConnFB;
    Q.SQL.Text := 'SELECT IMAGES_DATA_NO FROM IMAGES_DATA WHERE IMAGE_TYPE_NO = :T AND IMAG_REF_TO_ROW_NO = :C';
    Q.ParamByName('T').AsInteger := ImageType_CustomerID;
    Q.ParamByName('C').AsInteger := CustNo;
    Q.Open;
    while not Q.Eof do
      begin
        Photos := Photos + [Q.Fields[0].AsInteger];
        Q.Next;
      end;
  finally
    Q.Free;
  end;

  StartedFBTrans := False;
  if not DM.ConnFB.InTransaction then
    begin
      DM.ConnFB.StartTransaction;
      StartedFBTrans := True;
    end;
  try
    DM.qryCustomers.Delete;
    // Through the storage in use: FILE deletes the picture file (it reads the
    // row for the path, so the rows go after), DATABASE the row itself.
    for PhotoNo in Photos do
      if Assigned(DeleteImageProc) then
        DeleteImageProc(PhotoNo);
    DM.ConnFB.ExecSQL('DELETE FROM IMAGES_DATA WHERE IMAGE_TYPE_NO = :T AND IMAG_REF_TO_ROW_NO = :C',
                      [ImageType_CustomerID, CustNo]);
    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Commit;
  except
    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Rollback;
    raise;
  end;
end;

procedure TfrmClients.Button1Click(Sender: TObject);
begin
end;

//type
//  TCustDBGridEx=class(TCustomDBGrid);

procedure TfrmClients.DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  DBGrid: TDBGrid;
begin
  DBGrid := (Sender as TDBGrid);

  if DataCol = 0 then
    begin
      DBGrid.Canvas.Brush.Color := clWhite;
      if DM.qryTransactionsTRAN_STATUS.AsString = 'I' then
        begin
          DBGrid.Canvas.Brush.Color := clDkGray;
          DBGrid.Canvas.Font.Color  := clWhite;
        end;

      DBGrid.DefaultDrawColumnCell(Rect, DataCol, Column, State);
    end;
end;

procedure TfrmClients.DBGridTranDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  DBGrid: TDBGrid;
//  DBCustGrid : TCustDBGridEx;
//  DataLink    : TDataLink;
begin
  DBGrid := (Sender as TDBGrid);

  if DataCol = 0 then
    begin
      DBGrid.Canvas.Brush.Color := clWhite;
      if DM.qryTransactionsTRAN_STATUS.AsString = 'I' then
        begin
          DBGrid.Canvas.Brush.Color := clDkGray;
          DBGrid.Canvas.Font.Color  := clWhite;
        end;
      DBGrid.DefaultDrawColumnCell(Rect, DataCol, Column, State);
    end;
end;

procedure TfrmClients.btnTestClick(Sender: TObject);
//var
//  DrvLicData: TStringList;
//  DrvLic: TDriverLicenseInfo;
//  BarcodeData: string;
begin
//  Memo1.Lines.Clear;
//  DrvLicData := TStringList.Create;
//  try
//    DrvLicData.LoadFromFile('D:\Pawn\Driver_License.txt');
//    BarcodeData := DrvLicData.Text;
//    ParsePDF417_US_Driver_License(BarcodeData, DrvLic);
//
//    Memo1.Lines.Add('FirstName:' + DrvLic.FirstName);
//    Memo1.Lines.Add('MiddleName:' + DrvLic.MiddleName);
//    Memo1.Lines.Add('LastName:' + DrvLic.LastName);
//    Memo1.Lines.Add('Sex:' + DrvLic.Sex);
//    Memo1.Lines.Add('PersonHeight:' + DrvLic.PersonHeight);
//
//    Memo1.Lines.Add('Address:' + DrvLic.Address);
//    Memo1.Lines.Add('City:' + DrvLic.City);
//    Memo1.Lines.Add('State:' + DrvLic.State);
//    Memo1.Lines.Add('ZipCode:' + DrvLic.ZipCode);
//    Memo1.Lines.Add('Country:' + DrvLic.Country);
//
//    Memo1.Lines.Add('DOB:' + FormatDateTime('mm/dd/yyyy', DrvLic.DOB));
//    Memo1.Lines.Add('IssuedDate:' + FormatDateTime('mm/dd/yyyy', DrvLic.IssuedDate));
//    Memo1.Lines.Add('Exp:' + FormatDateTime('mm/dd/yyyy', DrvLic.Exp));
//
//    Memo1.Lines.Add('VehicleClass:' + DrvLic.VehicleClass);
//    Memo1.Lines.Add('DrivervLicNumber:' + DrvLic.DrivervLicNumber);
//
//  finally
//    DrvLicData.Free;
//  end;
end;

procedure TfrmClients.CalcPawnAmountFromItemCost(var PawnAmount: Currency; var ItemsWithNoEnteredCost: integer);
var
  BK: TBookmark;
begin
  PawnAmount := 0;
  ItemsWithNoEnteredCost := 0;

  if qryInvItems.RecordCount = 0 then
    exit;

  BK := qryInvItems.Bookmark;
  qryInvItems.DisableControls;

  try
    qryInvItems.First;
    while not qryInvItems.Eof do
      begin
        if qryInvItemsUNIT_COST.AsCurrency > 0 then
          PawnAmount := PawnAmount + qryInvItemsUNIT_COST.AsCurrency
        else
          inc(ItemsWithNoEnteredCost);

        qryInvItems.Next;
      end;

  finally
    qryInvItems.Bookmark := BK;
    qryInvItems.EnableControls;
  end;
end;

procedure TfrmClients.AddEditTransaction(NewTransaction: boolean);
var
  EnableCalcPawnAmountFromItemsCost: boolean;
begin
  pgTransactions.ActivePageIndex := 0;
  pgTransactionsChange(nil);

  if DM.qryCustomersCUST_NO.AsInteger <= 0 then
    begin
      MessageDlg('Please enter client information first', mtInformation, [mbOK], 0);
      exit;
    end;

  if not NewTransaction and (DM.qryTransactionsTRANSACTION_NO.AsInteger <= 0) then
    begin
      MessageDlg('Nothing to edit.', mtInformation, [mbOK], 0);
      exit;
    end;

  EnableCalcPawnAmountFromItemsCost := not NewTransaction and (qryInvItems.RecordCount > 0);

  frmEnterTransaction := TfrmEnterTransaction.Create(Self);
  try
    frmEnterTransaction.NewRow := NewTransaction;
    // Plain add/edit -- copy-items mode stays off (default).
    frmEnterTransaction.btnGetPawnAddingAllItemCost.Enabled := EnableCalcPawnAmountFromItemsCost;
    // A changed loan amount rebuilds the payments' balances: show them.
    if (frmEnterTransaction.ShowModal = mrOk) and DM.qryPayments.Active then
      begin
        DM.qryPayments.Close;
        DM.qryPayments.Open;
      end;
    GetPaymentDueDateBalanceMessage;
  finally
    FreeAndNil(frmEnterTransaction);
  end;

end;

procedure TfrmClients.btnTranAddClick(Sender: TObject);
begin
  AddEditTransaction(true);
end;

procedure TfrmClients.btnTranEditClick(Sender: TObject);
begin
  AddEditTransaction(false);
end;


{ Asks why sold items are being deleted. Required: the user must type
  something, or cancel. }
function TfrmClients.AskDeleteReason(const Caption: string; out Reason: string): boolean;
begin
  Reason := '';
  repeat
    Result := PawnPrompt('Reason for deleting (required, sold items):', Caption, Reason, Self);
    if not Result then
      exit;
    Reason := Trim(Reason);
    if Reason = '' then
      PawnInfo('Please type a reason. It is kept in the deleted records log.', Caption, Self);
  until Reason <> '';
end;

{ Deleting a transaction deletes its items and payments too (cascade). Every
  deletion is logged by the database (schema v13). With sold items, a reason
  is required, and the completed sale tickets holding them are voided in the
  same step: those tickets' other items go back to For Sale. }
procedure TfrmClients.btnTranDeleteClick(Sender: TObject);
var
  TranNo, SoldCount: integer;
  Tickets, Reason, Msg: string;
  SaleNos: TArray<integer>;
begin
  if not DM.qryTransactions.Active or DM.qryTransactions.IsEmpty then
    exit;

  TranNo := DM.qryTransactions.FieldByName('TRANSACTION_NO').AsInteger;
  Tickets := DM.GetSoldItemsInfo(TranNo, 0, SoldCount, SaleNos);
  Reason := '';

  if SoldCount = 0 then
    begin
      if MessageDlg('Are you sure you wish to delete this Transaction?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        exit;
    end
  else
    begin
      Msg := Format('%d item(s) of this transaction are sold.', [SoldCount]);
      if Tickets <> '' then
        Msg := Msg + sLineBreak + 'Receipt No. ' + Tickets + ' will be voided; its other items go back to For Sale.';
      if not PawnConfirm(Msg + sLineBreak + sLineBreak + 'Delete this transaction?', 'Delete Transaction', Self) then
        exit;
      if not AskDeleteReason('Delete Transaction', Reason) then
        exit;
    end;

  try
    DM.DeleteWithLog(SaleNos, Reason,
      procedure
      begin
        DM.qryTransactions.Delete;
      end);
  except
    on E: Exception do
      begin
        PawnWarn(E.Message, 'Delete Transaction', Self);
        RefreshCurrentTransaction;
        exit;
      end;
  end;

  if Length(SaleNos) > 0 then
    RefreshClientsAfterItemChange;
end;

procedure TfrmClients.AddEditPayments(NewRow: boolean);
begin
  pgTransDetail.ActivePageIndex := 0;

  if IsInactiveLayawaySelected then
    begin
      PawnInfo('Payments cannot be added or modified on an inactive layaway. Re-open the layaway first.', 'Layaway Payment', Self);
      exit;
    end;

  if IsClosedPawnSelected then
    begin
      PawnInfo('This pawn is closed, so its payments cannot be added or changed. Reactivate the pawn first.', 'Payment', Self);
      exit;
    end;

  if pgTransactions.ActivePageIndex <> 2 then
    begin
      frmEnterPayment := TfrmEnterPayment.Create(Self);
      try
        frmEnterPayment.NewRow := NewRow;
        if frmEnterPayment.ShowModal = mrOk then
          begin
            DM.qryPayments.Close;
            DM.qryPayments.Open;
            GetPaymentDueDateBalanceMessage;
          end;
      finally
        frmEnterPayment.Free;
      end;
    end
  else
    begin
      frmPaymentLayaway := TfrmPaymentLayaway.Create(self);
      try
        frmPaymentLayaway.NewRow := NewRow;
        if frmPaymentLayaway.ShowModal = mrOk then
          begin
            DM.qryPayments.Close;
            DM.qryPayments.Open;
            DM.RefreshFBQry(qryInvItems);
          end;
      finally
        frmPaymentLayaway.Free;
      end;
    end;
end;

procedure TfrmClients.btnPayAddClick(Sender: TObject);
begin
  if DM.qryTransactionsTRANSACTION_NO.AsInteger <= 0 then
    begin
      MessageDlg('Please enter Transaction information first', mtInformation, [mbOK], 0);
      exit;
    end;

  // Refuse money against a layaway that lists nothing. The payment would save
  // happily and the customer would be owed goods the database cannot name.
  if (DM.qryTransactionsTRAN_TYPE.AsString = TranLayaway) and
     (SelectedTransactionItemCount = 0) then
    begin
      PawnWarn('This layaway has no items, so there is nothing to take a payment '+
               'against. Add the items to the layaway first, then enter the payment.');
      Exit;
    end;

  AddEditPayments(True);
end;

procedure TfrmClients.btnPayEditClick(Sender: TObject);
begin
  if DM.qryPaymentsPAYMENT_NO.AsInteger <= 0 then
    begin
      MessageDlg('Nothing to edit.', mtInformation, [mbOK], 0);
      exit;
    end;

  AddEditPayments(false);
end;

procedure TfrmClients.btnPayDeleteClick(Sender: TObject);
var
  TranNo: integer;
  StartedFBTrans: Boolean;
begin
  if IsInactiveLayawaySelected then
    begin
      PawnInfo('Payments cannot be deleted on an inactive layaway. Re-open the layaway first.', 'Layaway Payment', Self);
      exit;
    end;

  if IsClosedPawnSelected then
    begin
      PawnInfo('This pawn is closed, so its payments cannot be deleted. Reactivate the pawn first.', 'Payment', Self);
      exit;
    end;

  if MessageDlg('Are you sure you wish to delete this Payment?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    exit;

  // The delete and the new balances (the pawn's or layaway's, and every later
  // payment's) are saved together or not at all.
  TranNo := DM.qryTransactionsTRANSACTION_NO.AsInteger;
  StartedFBTrans := False;
  if not DM.ConnFB.InTransaction then
    begin
      DM.ConnFB.StartTransaction;
      StartedFBTrans := True;
    end;
  try
    DM.qryPayments.Delete;
    if pgTransactions.ActivePageIndex = 2 then //Layaway
      DM.RecalcLayawayPBalance
    else
      DM.RebuildPawnBalances(TranNo);
    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Commit;
  except
    if StartedFBTrans and DM.ConnFB.InTransaction then
      DM.ConnFB.Rollback;
    // The delete may be undone: show what is saved.
    if DM.qryTransactions.State in dsEditModes then
      DM.qryTransactions.Cancel;
    RefreshCurrentTransaction;
    DM.qryPayments.Close;
    DM.qryPayments.Open;
    raise;
  end;

  DM.qryPayments.Close;     // the rebuilt payment balances
  DM.qryPayments.Open;
  if pgTransactions.ActivePageIndex = 0 then //Pawn
    GetPaymentDueDateBalanceMessage;
end;

procedure TfrmClients.btnPrintEnvLabelClick(Sender: TObject);
var
  qry: TFDQuery;
  TotalItems, iPos: integer;
  T: TPrintTarget;
begin
  // Once for all the labels: one message, not one per item.
  if not GetPrintTarget(pdEnvelopeLabel, T, Self) then
    exit;

  qry := TFDQuery.Create(nil);
  try
    qry.Connection := DM.ConnFB;
    qry.SQL.Text := 'select INV_ITEM_NO from INVENTORY_ITEMS where TRANSACTION_NO = :TRANSACTION_NO order by INV_ITEM_NO';
    qry.Params.ParamByName('TRANSACTION_NO').AsInteger := DM.qryTransactionsTRANSACTION_NO.AsInteger;
    qry.Open;
    TotalItems := qry.RecordCount;
    iPos := 0;
    while not qry.Eof do
    begin
      inc(iPos);
      DMReports.PrintItemEnvelopeLable(qry.FieldByName('INV_ITEM_NO').AsInteger, iPos, TotalItems,
        T.PrinterName);
      qry.Next;
    end;
  finally
    qry.Free;
  end;
end;

{ The transaction type of the open transactions tab (0 Pawn, 1 Purchase,
  2 Layaway): the Payments tab below shows that type's payments. }
function TfrmClients.TabTranType: string;
begin
  case pgTransactions.ActivePageIndex of
    0: Result := TranPawn;
    1: Result := TranPurchase;
    2: Result := TranLayaway;
  else
    Result := '';
  end;
end;

{ Print Payment Receipt is the same button for pawns and layaways; it shows when this PC can print that type's payment receipt. }
procedure TfrmClients.UpdatePayReceiptButton;
var
  Doc: TPrintDoc;
begin
  // Hidden for purchases: they have no receipt (PaymentReceiptDoc).
  btnPrintPayReceipt.Visible := PaymentReceiptDoc(TabTranType, Doc) and CanPrint(Doc);
  if btnPrintPayReceipt.Visible then
    btnPrintPayReceipt.ImageIndex := ReceiptButtonImage(Doc);
end;

{ The Payments and Items buttons below are shared by the three transaction
  tabs; each tab shows only what applies to it:
    Payments  Add / Edit / Delete -- every tab.
              Print Payment Receipt -- Pawn and Layaway; a purchase's paper is
              the police report.
    Items     Calc Item Cost from Weight -- Pawn and Purchase: it spreads the
              transaction amount over the items as their cost, and on a
              layaway that amount is the sale price.
              Print Envelope Item Label -- Pawn only: pawned items are kept
              in envelopes; and only when this PC has a label printer.
              Add / Edit / Delete / Item Pictures -- every tab. }
procedure TfrmClients.UpdateTranTabButtons;
var
  TranType: string;
begin
  TranType := TabTranType;
  UpdatePayReceiptButton;

  bntCalcUnitcost.Visible := (TranType = TranPawn) or (TranType = TranPurchase);
  btnPrintEnvLabel.Visible := (TranType = TranPawn) and CanPrint(pdEnvelopeLabel);
end;


{ The selected payment's receipt, by transaction type (uPrinting decides the
  printer and the Letter / 80 mm version):
    Pawn     -- the payment receipt
    Layaway  -- the layaway receipt (items, every payment, balance), the same
                as the Layaway tab's Print Receipt }
procedure TfrmClients.btnPrintPayReceiptClick(Sender: TObject);
var
  TranType: string;
begin
  if not DM.qryPayments.Active or DM.qryPayments.IsEmpty then
    begin
      PawnInfo('There is no payment to print. Select a payment first.', 'Print Payment Receipt', Self);
      exit;
    end;

  TranType := TabTranType;
  if TranType = TranPawn then
    DMReports.PrintPaymentReceipt(DM.qryPaymentsPAYMENT_NO.AsInteger)
  else if TranType = TranLayaway then
    PrintLayawayReceipt;
end;

procedure TfrmClients.btnPrintPolRptClick(Sender: TObject);
const
  ItemsPerPage = 6;
var
  items, i: integer;
  mult: Extended;
  T: TPrintTarget;
begin
  DM.RefreshStoreQry;

  // The page printer: a laser or a dot-matrix one, matching the store's form type.
  if not GetPrintTarget(pdPoliceForm, T, Self) then
    exit;

  if DM.qryStorePOLICE_REPORT_TO_PRINT.AsInteger in [1, 3, 4] then
    begin
      qryPawnItems.Close;
      qryPawnItems.Params.ParamByName('TransactionNo').AsInteger := DM.qryTransactionsTRANSACTION_NO.AsInteger;
      qryPawnItems.Open;
    end
  else if DM.qryStorePOLICE_REPORT_TO_PRINT.AsInteger = 2 then
    begin
      clnPawnItems.Close;
      clnPawnItems.Params.ParamByName('TransactionNo').AsInteger := DM.qryTransactionsTRANSACTION_NO.AsInteger;
      clnPawnItems.Open;

      mult := clnPawnItems.RecordCount / (ItemsPerPage * 1.0);
      if (Frac(mult) <> 0) or (clnPawnItems.RecordCount = 0) then
        begin
           items := ((trunc(mult) + 1) * ItemsPerPage) - clnPawnItems.RecordCount;
           clnPawnItems.Last;
           for i := 1 to items do
             begin
               clnPawnItems.Append;
               clnPawnItems.Post;
             end;
        end;
       clnPawnItems.First;
    end;

  qryPoliceRepCust.Close;
  qryPoliceRepCust.Params.ParamByName('Custno').AsInteger := DM.qryCustomersCUST_NO.AsInteger;
  qryPoliceRepCust.Open;

  lblStoreName2.Visible := false;
  lblStoreName2.Caption := 'Pawnshop';

  RptPoliceRep.PrinterSetup.PrinterName := T.PrinterName;
  RptPoliceRep.PrinterSetup.MarginTop := 0.01 * DM.qryStoreSTORE_ADJ_TOP_MARG.AsInteger;

  RptPoliceLaserPrePrinted.PrinterSetup.MarginTop := 0.01 * DM.qryStoreSTORE_ADJ_TOP_MARG.AsInteger;

  if DM.qryStoreSTORE_ADJ_DETAIL_HEIGHT.AsInteger > 0 then
    begin
//      RptPoliceRep.DetailBand.Height := 0.01 * DM.qryStoreSTORE_ADJ_DETAIL_HEIGHT.AsInteger;
//      RptPoliceLaserPrePrinted.DetailBand.Height := 0.01 * DM.qryStoreSTORE_ADJ_DETAIL_HEIGHT.AsInteger;
    end;

//////////////////////////////////////////PRINT SELECTED REPORT///////////////////////////////////////////////
  if DM.qryStoreSTORE_ADJ_FOOTER_HEIGHT.AsInteger > 0 then
    begin
      RptPoliceRep.FooterBand.Height := 0.01 * DM.qryStoreSTORE_ADJ_FOOTER_HEIGHT.AsInteger;
      RptPoliceLaserprePrinted.FooterBand.Height := 0.01 * DM.qryStoreSTORE_ADJ_FOOTER_HEIGHT.AsInteger;
    end;

  if DM.qryStorePOLICE_REPORT_TO_PRINT.AsInteger = 1 then //Dot Matrix 0920
    begin
      RptPoliceRep.Print
    end
  else if DM.qryStorePOLICE_REPORT_TO_PRINT.AsInteger = 2 then //Laser Print all form
    begin
      RepPoliceLaser.PrinterSetup.PrinterName := T.PrinterName;
      RepPoliceLaser.PrinterSetup.Copies := DM.qryStorePOLICE_REPORT_LASER_COPIES.AsInteger;

      DMReports.PrintToTray(RepPoliceLaser, T.PrinterName, T.Bin);  /////////////LASER/////////////////////////
    end
  else if DM.qryStorePOLICE_REPORT_TO_PRINT.AsInteger = 3 then //Laser PrePrinted
    begin
      for i := 1 to DM.qryStorePOLICE_REPORT_LASER_COPIES.AsInteger do
        begin
          RptPoliceLaserprePrinted.PrinterSetup.PrinterName := T.PrinterName;
    //      RptPoliceLaserprePrinted.PrinterSetup.Copies := DM.qryStorePOLICE_REPORT_LASER_COPIES.AsInteger;
          case i of
          1:
            begin
              lblPrePrintedLaserPageType.Caption := 'Client Copy';
              lblPageTypeInitial.Caption := 'C';
            end;
          2:
            begin
              lblPrePrintedLaserPageType.Caption := 'Store Copy';
              lblPageTypeInitial.Caption := 'S';
            end;
          3:
            begin
              lblPrePrintedLaserPageType.Caption := 'Police Copy';
              lblPageTypeInitial.Caption := 'P';
            end
          else
            lblPrePrintedLaserPageType.Caption := '';
          end;

          DMReports.PrintToTray(RptPoliceLaserPrePrinted, T.PrinterName, T.Bin); /////////////LASER/////////////////////////
        end;
    end
  else if DM.qryStorePOLICE_REPORT_TO_PRINT.AsInteger = 4 then //Dot Matrix 0924
    begin
      RptDotMatrix0924.PrinterSetup.PrinterName := RptPoliceRep.PrinterSetup.PrinterName;
      RptDotMatrix0924.PrinterSetup.MarginTop := RptPoliceRep.PrinterSetup.MarginTop;
      RptDotMatrix0924.DetailBand.Height := RptPoliceRep.DetailBand.Height;
      RptDotMatrix0924.FooterBand.Height := RptPoliceRep.FooterBand.Height;

      RptDotMatrix0924.PrintReport;
    end;

  qryPoliceRepCust.Close;
end;

procedure TfrmClients.btnCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmClients.btnCloseLayawayClick(Sender: TObject);
begin
  if DM.qryTransactions.RecordCount = 0 then
    exit;

  if DM.qryTransactionsTRAN_STATUS.AsString = TranStatus_Inactive then
    begin
      PawnInfo('This layaway is already closed.', 'Close Layaway', Self);
      exit;
    end;

  if DM.qryTransactionsPRINC_BALANCE.AsCurrency > 0 then
    begin
      frmConfirmCloseLayaway := TfrmConfirmCloseLayaway.Create(Self);
      try
        frmConfirmCloseLayaway.LayawayBalance := DM.qryTransactionsPRINC_BALANCE.AsCurrency;
        if frmConfirmCloseLayaway.ShowModal = mrCancel then
          exit;

      finally
        frmConfirmCloseLayaway.Free;
      end;
    end
  else
    begin
      DM.LaywayClosePayoffBalance(DM.qryTransactionsTRANSACTION_NO.AsInteger, false);
    end;

   RefreshCurrentTransaction;
end;

procedure TfrmClients.ActionScanCardExecute(Sender: TObject);
begin
  frmDriverLicCardReader := TfrmDriverLicCardReader.Create(Application);
  try
    if frmDriverLicCardReader.ShowModal = mrOK then
      begin
        edFirst.Text := frmDriverLicCardReader.edFirst.Text;
        edLast.Text := frmDriverLicCardReader.edLast.Text;
        btnSearchClick(nil);
      end;
  finally
    frmDriverLicCardReader.Free;
  end;
end;

procedure TfrmClients.bntCalcUnitcostClick(Sender: TObject);
begin
  DM.CalcUnitCostFromWeight(DM.qryTransactionsTRANSACTION_NO.AsInteger);
  qryInvItems.Close;
  qryInvItems.Open;
end;

procedure TfrmClients.btnAddInvItemsClick(Sender: TObject);
begin
  if DM.qryTransactionsTRANSACTION_NO.AsInteger <= 0 then
    begin
      MessageDlg('Please enter Transaction information first', mtInformation, [mbOK], 0);
      exit;
    end;

  frmEnterItems := TfrmEnterItems.Create(Self);
  try
    frmEnterItems.NewRow := true;
    frmEnterItems.dsInvItems.DataSet := qryInvItems;
    frmEnterItems.ShowModal;
  finally
    frmEnterItems.Free;
  end;
end;

procedure TfrmClients.btnEditInvItemsClick(Sender: TObject);
begin
  if qryInvItems.RecordCount = 0 then
    begin
      MessageDlg('Nothing to edit', mtInformation, [mbOk], 0);
      exit;
    end;

  frmEnterItems := TfrmEnterItems.Create(Self);
  try
    frmEnterItems.NewRow := false;
    frmEnterItems.dsInvItems.DataSet := qryInvItems;
    frmEnterItems.ShowModal;
  finally
    frmEnterItems.Free;
  end;
end;

procedure TfrmClients.btnEditLayawayClick(Sender: TObject);
begin
  AddEditLayaway(false);
end;

// AActionDate returns the date belonging to the action reported, 0 when none.
function TfrmClients.GetItemAction(out AActionDate: TDateTime): string;
begin
  Result := '';
  AActionDate := 0;
  if not qryInvItemsMELTED_DATE.IsNull then
    begin
      Result := PawnItemStatus_Melted;
      AActionDate := qryInvItemsMELTED_DATE.AsDateTime;
    end
  else if not qryInvItemsFORSALE_DATE.IsNull then
    begin
      Result := PawnItemStatus_ForSale;
      AActionDate := qryInvItemsFORSALE_DATE.AsDateTime;
    end;
end;

// AStatusDate returns the date column that produced the status reported, so the
// two always agree. 0 when the item carries no date for its status.
function TfrmClients.GetPawnItemStatus(out AStatusDate: TDateTime): string;
begin
  AStatusDate := 0;

  // Sold, Scrap and Layaway are decided first. The date branches below cannot
  // tell them apart: a sold or scrapped item keeps its purchase / pawn /
  // for-sale dates, and read from those alone it showed "For Sale". Sold goes
  // by SOLD_DATE, like TDM.GetItemStatus (a sale always writes it); Scrap and
  // Layaway by the status char, which only this app's workflows write.
  if not qryInvItemsSOLD_DATE.IsNull then
    begin
      Result := PawnItemStatus_Sold;
      AStatusDate := qryInvItemsSOLD_DATE.AsDateTime;
    end
  else if qryInvItemsINV_ITEM_STATUS.AsString = 'C' then
    begin
      Result := PawnItemStatus_Melted;
      if not qryInvItemsMELTED_DATE.IsNull then
        AStatusDate := qryInvItemsMELTED_DATE.AsDateTime;
    end
  else if qryInvItemsINV_ITEM_STATUS.AsString = 'L' then
    begin
      Result := PawnItemStatus_Layaway;
      if not qryInvItemsLAYAWAY_DATE.IsNull then
        AStatusDate := qryInvItemsLAYAWAY_DATE.AsDateTime;
    end
  else if qryInvItemsINV_ITEM_STATUS.AsString = TranForSale then
    begin
      Result := PawnItemStatus_ForSale;
      if not qryInvItemsFORSALE_DATE.IsNull then
        AStatusDate := qryInvItemsFORSALE_DATE.AsDateTime
      else if not qryInvItemsPURCHASE_DATE.IsNull then
        AStatusDate := qryInvItemsPURCHASE_DATE.AsDateTime;
    end
  else if not qryInvItemsPAWNED_DATE.IsNull then
    begin
      if not qryInvItemsREDEEMED_DATE.IsNull then
        begin
          Result := PawnItemStatus_Redeemed;
          AStatusDate := qryInvItemsREDEEMED_DATE.AsDateTime;
        end
      else if not qryInvItemsDEFAULTED_DATE.IsNull then
        begin
          Result := GetItemAction(AStatusDate);
          if Result = '' then
            begin
              Result := PawnItemStatus_Defaulted;
              AStatusDate := qryInvItemsDEFAULTED_DATE.AsDateTime;
            end;
        end
      else
        begin
          Result := PawnItemStatus_Pawned;
          AStatusDate := qryInvItemsPAWNED_DATE.AsDateTime;
        end;
    end
  else if not qryInvItemsPURCHASE_DATE.IsNull then
    begin
      Result := GetItemAction(AStatusDate);
      if Result = '' then
        begin
          Result := 'Purchased';
          AStatusDate := qryInvItemsPURCHASE_DATE.AsDateTime;
        end;
    end
  else if not qryInvItemsLAYAWAY_DATE.IsNull then
    begin
      if not qryInvItemsSOLD_DATE.IsNull then
        begin
          Result := PawnItemStatus_Sold;
          AStatusDate := qryInvItemsSOLD_DATE.AsDateTime;
        end
      else
        begin
          Result := PawnItemStatus_Layaway;
          AStatusDate := qryInvItemsLAYAWAY_DATE.AsDateTime;
        end;
    end
  else if not qryInvItemsSOLD_DATE.IsNull then
    begin
      Result := PawnItemStatus_Sold;
      AStatusDate := qryInvItemsSOLD_DATE.AsDateTime;
    end;
end;

procedure TfrmClients.gridItemsDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  C: TPawnStatusColor;
  Grid: TDBGrid;
  DrawDefault: boolean;
//  RowNum: Integer;
//  RowNumStr: string;
//  Flags: UINT;
//  R: TRect;
begin
  DrawDefault := true;
  if (Sender is TDBGrid) then
    begin
      Grid := Sender as TDBGrid;

//      if Column.Index = 0 then   // First column = row number column
//        begin
//          RowNum := TDBGrid(Sender).DataSource.DataSet.RecNo;
//          if RowNum > 0 then
//            begin
//              //RowNum := TDBGrid(Sender).DataSource.DataSet.RecordCount - RowNum + 1;
//              RowNumStr := RowNum.ToString;
//              Grid.Canvas.FillRect(Rect);
//              Flags := DT_CENTER or DT_VCENTER or DT_SINGLELINE;
//              R := Rect;
//              DrawText(Grid.Canvas.Handle, PChar(RowNumStr), Length(lpStr(RowNumStr)), R, Flags);
//              DrawDefault := false;
//            end;
//        end;

      if Column.FieldName = 'cStatus' then
        begin
          C := GetPawnStatusColor(Column.Field.AsString);

          Grid.Canvas.Brush.Color := C.BG;
          Grid.Canvas.Font.Color  := C.FG;

          Grid.Canvas.FillRect(Rect);
          Grid.Canvas.TextRect(Rect, Rect.Left + 4, Rect.Top + 2, Column.Field.AsString);
          DrawDefault := false;
        end;

      if DrawDefault then
        gridItems.DefaultDrawColumnCell(Rect, DataCol, Column, State);

      if (Column.Field = qryInvItemscHasPics) and (qryInvItemscHasPics.AsString <> '') then
        DrawGridCellIcon(Grid, Rect, GridIconPicture);
    end;
end;

procedure TfrmClients.gridClientsDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  if (Column.Field = DM.qryCustomerscHasPics) and (DM.qryCustomerscHasPics.AsString <> '') then
    DrawGridCellIcon(gridClients, Rect, GridIconPicture);
end;

procedure TfrmClients.gridPaymentsDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  Grid: TDBGrid;
  RowNum: Integer;
  RowNumStr: string;
  DrawDefault: boolean;
  Flags: UINT;
  R: TRect;
begin
  DrawDefault := true;
  if (Sender is TDBGrid) then
    begin
      Grid := Sender as TDBGrid;

      if Column.Index = 0 then   // First column = row number column
        begin
          RowNum := TDBGrid(Sender).DataSource.DataSet.RecNo;
          if RowNum > 0 then
            begin
              RowNum := TDBGrid(Sender).DataSource.DataSet.RecordCount - RowNum + 1;
              RowNumStr := RowNum.ToString;
              Grid.Canvas.FillRect(Rect);
              Flags := DT_CENTER or DT_VCENTER or DT_SINGLELINE;
              R := Rect;
              DrawText(Grid.Canvas.Handle, PChar(RowNumStr), Length(RowNumStr), R, Flags);
              DrawDefault := false;
            end;
        end;

      if DrawDefault then
        gridItems.DefaultDrawColumnCell(Rect, DataCol, Column, State);

    end;
end;

procedure TfrmClients.GetPaymentDueDateBalanceMessage;
var
  Msg: string;
begin
  Msg := DM.GetPawnPaymentUserMessageAboutBalancesAndDueDate;

  lblNextPaymentInfo.Caption := Msg;
  lblNextPaymentInfoItems.Caption := Msg;

end;

procedure TfrmClients.ProcessNewPaymentDueDateMessage(var Msg: TMessage);
begin
  GetPaymentDueDateBalanceMessage;
  UpdatePawnStatusActions;
end;

{ Hands a freshly-saved layaway straight to item entry.

  Items cannot be added before the transaction exists -- btnAddInvItemsClick
  needs its TRANSACTION_NO -- so the moment after a successful save is the only
  point where the clerk can be pointed at the next step. Layaways are rare
  enough that nobody has the sequence in muscle memory the way they do for a
  pawn, which is why this exists for layaways and not for the others.

  Nothing is forced: cancelling the items dialog leaves the layaway saved, and
  focus stays on Add so a second item is one Enter away. }
procedure TfrmClients.ProcessStartAddingLayawayItems(var Msg: TMessage);
begin
  pgTransDetail.ActivePage := TabItems;
  pgTransDetailChange(nil);

  if btnAddInvItems.CanFocus then
    btnAddInvItems.SetFocus;

  btnAddInvItemsClick(btnAddInvItems);
end;

{ True when AControl's rectangle intersects that of any other visible sibling,
  ignoring AIgnore.

  Only alNone siblings are considered. An aligned control fills whatever is left
  of the panel, so it would always "overlap" and would silently hide the button
  at every width. }
function OverlapsVisibleSibling(AControl, AIgnore: TControl): boolean;
var
  I: integer;
  Other: TControl;
begin
  Result := False;
  if (AControl = nil) or (AControl.Parent = nil) then
    Exit;

  for I := 0 to AControl.Parent.ControlCount - 1 do
    begin
      Other := AControl.Parent.Controls[I];
      if (Other = AControl) or (Other = AIgnore) or
         (not Other.Visible) or (Other.Align <> alNone) then
        Continue;

      if (AControl.Left < Other.Left + Other.Width) and
         (Other.Left < AControl.Left + AControl.Width) and
         (AControl.Top < Other.Top + Other.Height) and
         (Other.Top < AControl.Top + AControl.Height) then
        Exit(True);
    end;
end;

{ Hide a pawn status button rather than let it sit on top of another one.

  Both status buttons are anchored to the right edge, so on a screen narrower
  than the form was designed for (1735 client width) they slide left across the
  fixed left-hand group. The gap between "New Pawn with Items" and "Change Pawn
  Status" is only 14px at design width, so it closes first and closes hard --
  found at Brenda Joyeria on a ~1300-wide monitor, where the status button
  covered "New Pawn with Items" completely.

  Hiding is safe here ONLY because these two buttons are pure aliases:
  btnChangePawnStatusClick calls mnuPawnStatusInactiveClick and
  btnReactivateClick calls mnuPawnStatusActiveClick. Both menu items stay on the
  grid's right-click menu, which is not affected by width, so the function
  remains reachable and nothing is lost but the shortcut.

  Do NOT extend this to btnChangePurchaseStatus / btnReactivatePurchase. Those
  hold their own logic and have no right-click equivalent, so hiding them would
  remove the function outright. They also sit 210px clear of the left group
  instead of 14px, so they do not collide at the widths that break this tab.

  The decision is deliberately in two parts -- FPawnStatusWanted says whether
  the button applies to the current transaction, and this pass can only take it
  away. That is what lets the button come back when the window is widened or the
  splitter moved; a single flag overwritten by a resize could not. }
procedure TfrmClients.ApplyPawnStatusButtonFit;
begin
  btnChangePawnStatus.Visible := FPawnStatusWanted and
    not OverlapsVisibleSibling(btnChangePawnStatus, btnReactivate);

  btnReactivate.Visible := FReactivatePawnWanted and
    not OverlapsVisibleSibling(btnReactivate, btnChangePawnStatus);
end;

{ Fires on form resize and on SplitterBottom drags alike, both of which change
  the panel width. Re-runs only the fit test, never the data query behind it. }
procedure TfrmClients.Panel4Resize(Sender: TObject);
begin
  ApplyPawnStatusButtonFit;
end;

procedure TfrmClients.UpdatePawnStatusActions;
var
  HasPawn, IsActive: boolean;
begin
  HasPawn := DM.qryTransactions.Active and
             not DM.qryTransactions.IsEmpty and
             (DM.qryTransactionsTRANSACTION_NO.AsInteger > 0) and
             (DM.qryTransactionsTRAN_TYPE.AsString = TranPawn);
  IsActive := HasPawn and
              (DM.qryTransactionsTRAN_STATUS.AsString = TranStatus_Active);

  FPawnStatusWanted := IsActive;
  FReactivatePawnWanted := HasPawn and not IsActive;
  ApplyPawnStatusButtonFit;

  mnuPawnStatusInactive.Enabled := IsActive;
  mnuPawnStatusActive.Enabled := HasPawn and not IsActive;

  // Every caller that refreshes the pawn buttons also needs the purchase ones
  // (transaction scroll, tab change, form show), so they ride along here.
  UpdatePurchaseStatusActions;
end;

{ The purchase transaction stays Active whatever its items are, so unlike Pawn
  the buttons key off the items (TDM.GetPurchaseItemsState):
    Items For Sale / Scrap      -- some item not yet classified
    Undo Items For Sale / Scrap -- all classified, none sold / on layaway }
procedure TfrmClients.UpdatePurchaseStatusActions;
var
  HasPurchase: boolean;
  Unclassified, Classified, Locked: integer;
begin
  HasPurchase := DM.qryTransactions.Active and
                 not DM.qryTransactions.IsEmpty and
                 (DM.qryTransactionsTRANSACTION_NO.AsInteger > 0) and
                 (DM.qryTransactionsTRAN_TYPE.AsString = TranPurchase);

  Unclassified := 0;
  Classified := 0;
  Locked := 0;
  if HasPurchase then
    DM.GetPurchaseItemsState(DM.qryTransactionsTRANSACTION_NO.AsInteger, Unclassified, Classified, Locked);

  btnChangePurchaseStatus.Visible := Unclassified > 0;
  btnReactivatePurchase.Visible := (Unclassified = 0) and (Classified > 0) and (Locked = 0);
end;

// FB IDENTITY assigns INV_ITEM_NO on Post; barcode is derived from it, so it
// has to be set after the insert lands. The barcode-empty guard stops the
// inner Post from re-firing this handler indefinitely.
procedure TfrmClients.qryInvItemsAfterPost(DataSet: TDataSet);
begin
  if qryInvItemsINV_ITEM_BARCODE.AsString = '' then
  begin
    qryInvItems.Edit;
    qryInvItemsINV_ITEM_BARCODE.AsString := DM.GetBarcode(qryInvItemsINV_ITEM_NO.AsInteger);
    qryInvItems.Post;
  end;

  // A new item on an already-classified purchase is unclassified again.
  UpdatePurchaseStatusActions;
end;

procedure TfrmClients.qryInvItemsCalcFields(DataSet: TDataSet);
var
  StatusDate: TDateTime;
begin
  qryInvItemscTotalWeight.AsFloat := qryInvItemsINV_ITEM_COUNT.AsInteger * qryInvItemsWEIGHT.AsFloat;

  if qryTypes.Locate('J_TYPE', qryInvItemsJ_TYPE.AsString, []) then
    qryInvItemscType.AsString := qryTypesJ_TYPE_DESC.AsString;

  if qryStyles.Locate('J_STYLE', qryInvItemsJ_STYLE.AsString, []) then
     qryInvItemscStyle.AsString := qryStylesJ_STYLE_DESC.AsString;

  if qryMetal.Locate('J_METAL', qryInvItemsJ_METAL.AsString, []) then
    qryInvItemscMetal.AsString := qryMetalJ_METAL_DESC.AsString;

  qryInvItemscStatus.AsString := GetPawnItemStatus(StatusDate);
  if StatusDate = 0 then
    qryInvItemscStatusDate.Clear
  else
    qryInvItemscStatusDate.AsDateTime := StatusDate;

  if qryInvItemsHAS_PICS.AsBoolean then
    qryInvItemscHasPics.AsString := 'X'
  else
    qryInvItemscHasPics.AsString := '';
end;

procedure TfrmClients.qryInvItemsNewRecord(DataSet: TDataSet);
begin
  qryInvItemsPAWNED_DATE.Clear;
  qryInvItemsPURCHASE_DATE.Clear;
  qryInvItemsREDEEMED_DATE.Clear;
  qryInvItemsDEFAULTED_DATE.Clear;
  qryInvItemsMELTED_DATE.Clear;
  qryInvItemsFORSALE_DATE.Clear;
  qryInvItemsSOLD_DATE.Clear;
  qryInvItemsLAYAWAY_DATE.Clear;

  qryInvItemsINV_ITEM_COUNT.AsInteger := 1;
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    begin
      qryInvItemsINV_ITEM_STATUS.AsString := 'P';  //For Pawn
      qryInvItemsPAWNED_DATE.AsDateTime := Now;
    end
  else if DM.qryTransactionsTRAN_TYPE.AsString = TranPurchase then
    begin
      qryInvItemsINV_ITEM_STATUS.AsString := 'S';  //For purchase
      qryInvItemsPURCHASE_DATE.AsDateTime := Now;
    end
  else if DM.qryTransactionsTRAN_TYPE.AsString = TranLayaway then
    begin
      qryInvItemsINV_ITEM_STATUS.AsString := 'L';  //Layaway
      qryInvItemsLAYAWAY_DATE.AsDateTime := Now;
    end;

  qryInvItemsTRANSACTION_NO.AsInteger := DM.qryTransactionsTRANSACTION_NO.AsInteger;

  // INV_ITEM_NO is FB IDENTITY - assigned on Post via UpdateOptions.AutoIncFields.
  // INV_ITEM_BARCODE is computed in qryInvItemsAfterPost once the IDENTITY
  // value is available.
  qryInvItemsINV_CAT_NO.AsInteger := 11; //Other
  qryInvItemsWEIGHT_UNIT.AsString := DefaultWeightMeasureUnit;

end;

procedure TfrmClients.ppLabel176GetText(Sender: TObject; var Text: string);
var
  i: integer;
begin
  i := calcItem.Value - 1;
  Text := 'ITEM ' + IntToStr((i mod 6) + 1);
end;

procedure TfrmClients.ppLabel1GetText(Sender: TObject; var Text: String);
begin
  Text := qryPoliceRepCustCustAddr.AsString;
  if not qryPoliceRepCustCustApt.IsNull then
    Text := Text + ' Apt: '+qryPoliceRepCustCustApt.AsString;
  Text := Text + ' ' + qryPoliceRepCustCustCity.AsString + ', ' +
           qryPoliceRepCustCustState.AsString + ' ' + qryPoliceRepCustCustZip.AsString

end;

procedure TfrmClients.SaveTopMarginPolRep;
begin
end;

procedure TfrmClients.btnAdjPoliceReportClick(Sender: TObject);
begin
  frmPoliceRptAdj := TfrmPoliceRptAdj.Create(Self);
  try
    frmPoliceRptAdj.FooterH := RptPoliceRep.FooterBand.Height;
    frmPoliceRptAdj.DetailH := RptPoliceRep.DetailBand.Height;
    frmPoliceRptAdj.ShowModal;
  finally
    frmPoliceRptAdj.Free;
  end;
end;

function TfrmClients.ProcessAndShowBarcodeData: Boolean;
var
  DrvLicInfo: TDriverLicenseInfo;
begin
  Result := False;
  try
    try
      ParseScanBarcodeData(ScanData, DrvLicInfo);
    except
      on E: EDriverLicenseBarcode do
      begin
        PawnWarn(E.Message, 'Driver license scan', Self);
        Exit;
      end;
      on E: Exception do
      begin
        // Anything the parser did not anticipate. The clerk gets the same plain
        // sentence rather than a Delphi exception dialog; the detail is kept so
        // a real defect is still reportable.
        PawnWarn('The license scan could not be read. Please scan again.' + sLineBreak +
                 sLineBreak + '(' + E.ClassName + ': ' + E.Message + ')',
                 'Driver license scan', Self);
        Exit;
      end;
    end;
    PopulateFieldsWithDrvLicInfo(DrvLicInfo);
    Result := True;
  finally
    ScanData.Clear;
    ReadChars := '';
    LastDataCount := 0;
    ScanIdleChecks := 0;
    ScanningPDF417Barcode := False;
    TimerForScan.Enabled := False;
    Screen.Cursor := crDefault;
    ShowScanFeedback(Self, False);
  end;
end;

procedure TfrmClients.TimerForScanTimer(Sender: TObject);
begin
  if not ScanBufferIsIdle(ScanData.Count, LastDataCount, ScanIdleChecks) then Exit;
  TimerForScan.Enabled := False;
  ScanningPDF417Barcode := False;
  Screen.Cursor := crDefault;
  if ProcessAndShowBarcodeData then
    btnSearchClick(nil);
end;

procedure TfrmClients.TimerScanningTimeOutTimer(Sender: TObject);
begin
  if ScanningCard then
    PostMessage(Handle, sx_ProcessCardScanning, 0, 0);
end;

procedure TfrmClients.txtAdjTopMarginKeyPress(Sender: TObject;
  var Key: Char);
begin
  if not (CharInSet(Key, ['0'..'9']) or (Key < #32)) then
    Key := #0;
end;

procedure TfrmClients.ppLabel2GetText(Sender: TObject; var Text: String);
begin
  if (qryPoliceRepCustCustID.IsNull) or (length(qryPoliceRepCustCustID.AsString)=0) then
    Text := qryPoliceRepCustCustFlDrvLic.AsString
  else
    Text := qryPoliceRepCustCustID.AsString;
end;

procedure TfrmClients.ppLabel3GetText(Sender: TObject; var Text: String);
begin
  if qryPoliceRepCustCustID.IsNull then
    Text := 'Driver License'
  else
    Text := qryPoliceRepCustCustIDType.AsString;
end;

procedure TfrmClients.ppLabel4GetText(Sender: TObject; var Text: String);
begin
  if qryPoliceRepCustCustID.IsNull then
    Text := 'Florida'
  else
    Text := qryPoliceRepCustCustIDAgencyState.AsString;
end;

procedure TfrmClients.ppLabel5GetText(Sender: TObject; var Text: String);
begin
  Text := qryPoliceRepCustCustLast.AsString + ', ' +
          qryPoliceRepCustCustFirst.AsString + ' ' +
          qryPoliceRepCustCustMid.AsString;
end;

procedure TfrmClients.btnNewWithCopyItemsClick(Sender: TObject);
var
  SavePos: integer;
begin
  if DM.qryCustomersCUST_NO.AsInteger <= 0 then
    begin
      MessageDlg('Please enter client information first', mtInformation, [mbOK], 0);
      exit;
    end;

{  if DM.qryTransactionsTRANSACTION_NO.AsInteger <= 0 then
    begin
      MessageDlg('No Existing transaction to copy items from.', mtInformation, [mbOK], 0);
      exit;
    end;
}
{
  if qryInvItems.RecordCount <= 0 then
    begin
      MessageDlg('No Existing item for selected transaction.', mtInformation, [mbOK], 0);
      exit;
    end;
}
  // This modal form is always explicitly freed below, so it does not need to
  // be registered as an owned, named component under frmClients.
  frmEnterTransaction := TfrmEnterTransaction.Create(self);
  try
    if OpenSQLStatementFB(
         'select count(*) from TRANSACTIONS T1 ' +
         'JOIN INVENTORY_ITEMS T2 ON T1.TRANSACTION_NO = T2.TRANSACTION_NO ' +
         'where T1.CUST_NO = ' + DM.qryCustomersCUST_NO.AsString +
         ' and T1.TRAN_TYPE = ''P''' +
         ' and T2.SOLD_DATE is null' +
         ' and T2.MELTED_DATE is null' +
         ' and T2.FORSALE_DATE is null') <= 0 then
      begin
        MessageDlg('No Existing transaction to copy items from.', mtInformation, [mbOK], 0);
        exit;
      end;

    SavePos := DM.qryTransactions.RecNo;
    frmEnterTransaction.PrepareForCopyItems(
      DM.qryCustomersCUST_NO.AsInteger,
      DM.qryTransactionsTRANSACTION_NO.AsInteger);
    if frmEnterTransaction.ShowModal = mrOk then
      begin
       qryInvItems.Close;
       qryInvItems.Open;
      end
    else
      DM.qryTransactions.RecNo := SavePos;

  finally
    FreeAndNil(frmEnterTransaction);
  end;

end;

{ Every deletion is logged by the database (schema v13). A sold item needs a
  reason, and its completed sale ticket is voided in the same step: the
  ticket's other items go back to For Sale. The item's stones go with it
  (FK cascade) -- not deleted first, so the log can still list them. }
procedure TfrmClients.btnDeleteItemClick(Sender: TObject);
var
  ItemNo, SoldCount: integer;
  Tickets, Reason, Msg: string;
  SaleNos: TArray<integer>;
begin
  if not qryInvItems.Active or qryInvItems.IsEmpty then
    exit;

  ItemNo := qryInvItemsINV_ITEM_NO.AsInteger;
  Tickets := DM.GetSoldItemsInfo(0, ItemNo, SoldCount, SaleNos);
  Reason := '';

  if SoldCount = 0 then
    begin
      if MessageDlg('Are you sure you wish to delete this item?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        exit;
    end
  else
    begin
      Msg := 'This item is sold.';
      if Tickets <> '' then
        Msg := Msg + sLineBreak + 'Receipt No. ' + Tickets + ' will be voided; its other items go back to For Sale.';
      if not PawnConfirm(Msg + sLineBreak + sLineBreak + 'Delete this item?', 'Delete Item', Self) then
        exit;
      if not AskDeleteReason('Delete Item', Reason) then
        exit;
    end;

  try
    DM.DeleteWithLog(SaleNos, Reason,
      procedure
      begin
        // Item pictures only: a customer's ID photo can have the same row number.
        DM.ConnFB.ExecSQL('DELETE FROM IMAGES_DATA WHERE IMAGE_TYPE_NO = :T AND IMAG_REF_TO_ROW_NO = :I',
                          [ImageType_ItemPicture, ItemNo]);
        qryInvItems.Delete;
      end);
  except
    on E: Exception do
      begin
        PawnWarn(E.Message, 'Delete Item', Self);
        RefreshCurrentTransaction;
        exit;
      end;
  end;

  UpdatePurchaseStatusActions;
  if Length(SaleNos) > 0 then
    RefreshClientsAfterItemChange;
end;

procedure TfrmClients.qryPawnItemsCalcFields(DataSet: TDataSet);
var
 StonesCount: integer;
begin
  qryPawnItemscWeightToPrint.AsString := FloatToStr(qryPawnItemsWeight.AsFloat) + DM.GetWeightUnitAbbr(qryPawnItemsWeightUnit.AsString);

  qryPawnStones.Close;
  qryPawnStones.Params.ParamByName('InvItemNo').AsInteger := qryPawnItemsInvItemNo.AsInteger;
  qryPawnStones.Open;

  StonesCount := qryPawnStones.RecordCount;

  if StonesCount >= 1 then
    begin
      qryPawnStones.RecNo := 1;
      qryPawnItemscStone1Shape.AsString := qryPawnStonesStoneShape.AsString;
      qryPawnItemscStone1Color.AsString := qryPawnStonesStoneColor.AsString;
      qryPawnItemscStone1CT.AsFloat := qryPawnStonesCT.AsFloat;
      if not qryPawnStonesWT.IsNull and (qryPawnStonesWT.AsFloat > 0) then
        qryPawnItemscStone1WT.AsString := qryPawnStonesWT.AsString + DM.GetWeightUnitAbbr(qryPawnStonesStoneWeightUnit.AsString)
      else
        qryPawnItemscStone1WT.Clear;
      qryPawnItemscStone1Qty.AsInteger := qryPawnStonesStoneNumber.AsInteger;
    end;
  if StonesCount >= 2 then
    begin
      qryPawnStones.RecNo := 2;
      qryPawnItemscStone2Shape.AsString := qryPawnStonesStoneShape.AsString;
      qryPawnItemscStone2Color.AsString := qryPawnStonesStoneColor.AsString;
      qryPawnItemscStone2CT.AsFloat := qryPawnStonesCT.AsFloat;
      if not qryPawnStonesWT.IsNull and (qryPawnStonesWT.AsFloat > 0) then
        qryPawnItemscStone2WT.AsString := qryPawnStonesWT.AsString + DM.GetWeightUnitAbbr(qryPawnStonesStoneWeightUnit.AsString)
      else
        qryPawnItemscStone2WT.Clear;
      qryPawnItemscStone2Qty.AsInteger := qryPawnStonesStoneNumber.AsInteger;
    end;
    
  qryPawnStones.Close;
end;

procedure TfrmClients.qryPoliceRepCustCalcFields(DataSet: TDataSet);
var
  Ph: string;
begin
  qryPoliceRepCustCCustPhHome.AsString := FormatPhoneUSA(qryPoliceRepCustCustPhHome.AsString);
  qryPoliceRepCustCCustPhBussiness.AsString := FormatPhoneUSA(qryPoliceRepCustCustPhBussiness.AsString);
  qryPoliceRepCustCCustPhBeep.AsString := FormatPhoneUSA(qryPoliceRepCustCustPhBeep.AsString);
  qryPoliceRepCustcCustPhCell.AsString := FormatPhoneUSA(qryPoliceRepCustCustPhCell.AsString);
  if trim(qryPoliceRepCustCustFlDrvLic.AsString) <> '' then
    qryPoliceRepCustcCustFlDrvLic.AsString := FormatFLDriverLic(trim(qryPoliceRepCustCustFlDrvLic.AsString));

  if trim(qryPoliceRepCustCustPhHome.AsString) <> '' then
    Ph := qryPoliceRepCustCCustPhHome.AsString
  else if trim(qryPoliceRepCustCustPhCell.AsString) <> '' then
    Ph := qryPoliceRepCustcCustPhCell.AsString
  else if trim(qryPoliceRepCustCCustPhBeep.AsString) <> '' then
    Ph := qryPoliceRepCustcCustPhCell.AsString
  else
    Ph := '';

  qryPoliceRepCustcPrnHPhone.AsString := Ph
end;

procedure TfrmClients.pgTransactionsChange(Sender: TObject);
var
  Filter: string;
  PawnTabActive: boolean;
begin
  case pgTransactions.ActivePageIndex of
  0: Filter := 'TRAN_TYPE = ''P'''; //Pawn
  1: Filter := 'TRAN_TYPE = ''U'''; //Purchase
  2: Filter := 'TRAN_TYPE = ''L'''; //Layaway
  else
    Filter := '';
  end;

  DM.qryTransactions.Filter := Filter;

  PawnTabActive := pgTransactions.ActivePageIndex = 0;  //Pawn
  pnPawnPayBalance.Visible := PawnTabActive;
  pnPawnItemBalance.Visible := PawnTabActive;
  UpdateTranTabButtons;

  UpdatePawnStatusActions;

//  if DM.qryTransactions.Active then
//    DM.qryTransactions.First;
end;

procedure TfrmClients.PopMnuLayawayPopup(Sender: TObject);
begin
  mnuReOpenLayaway.Enabled := (DM.qryTransactionsTRAN_STATUS.AsString <> TranStatus_Active) and
                              (DM.qryTransactionsTRAN_CLOSE_REASON.AsInteger <> LayawayCloseReasonCanceledReturned);
  mnuCloseLayaway.Enabled := DM.qryTransactionsTRAN_STATUS.AsString <> 'I';

end;

function TfrmClients.CurrentTranType: string;
begin
  Result := '';
  if DM.qryTransactions.Active and not DM.qryTransactions.IsEmpty then
    Result := DM.qryTransactionsTRAN_TYPE.AsString;
end;

{ The Items grid is shared by the Pawn, Purchase and Layaway tabs, so the menu
  follows the current transaction's type:
    Pawn     -- Pawned / Redeemed / Defaulted / Melted-Scrap / For Sale (dates only)
    Purchase -- For Sale / Melted-Scrap / Undecided (TDM.SetPurchaseItemStatus)
    Layaway  -- no status entries; its status belongs to Close Layaway. }
procedure TfrmClients.PopMnuPawnItemsPopup(Sender: TObject);
var
  TranType, ItemStatus: string;
  HasItem, IsPawn, IsPurchase, EnabledMnuEntries, Locked: boolean;
begin
  TranType := CurrentTranType;
  IsPawn := TranType = TranPawn;
  IsPurchase := TranType = TranPurchase;
  HasItem := qryInvItems.Active and not qryInvItems.IsEmpty;

  popmnuItemPawned.Visible := IsPawn;
  N2.Visible := IsPawn;
  popmnuItemRedeemed.Visible := IsPawn;
  popmnuItemDefaulted.Visible := IsPawn;
  N1.Visible := IsPawn;
  popmnuItemMeltedScrap.Visible := IsPawn or IsPurchase;
  popmnuItemForSale.Visible := IsPawn or IsPurchase;
  popmnuItemUndecided.Visible := IsPurchase;
  N4.Visible := IsPawn or IsPurchase;

  // Only a For Sale item can be sold; hidden otherwise so the menu stays short.
  popItemSell.Visible := HasItem and (qryInvItemsINV_ITEM_STATUS.AsString = 'S') and
                         qryInvItemsSOLD_DATE.IsNull;
  popItemQuickSale.Visible := popItemSell.Visible;

  if IsPawn then
    begin
      EnabledMnuEntries := HasItem and
                           (qryInvItemscStatus.AsString = PawnItemStatus_Pawned) and
                           qryInvItemsSOLD_DATE.IsNull;

      popmnuItemPawned.Enabled := HasItem and (qryInvItemscStatus.AsString <> PawnItemStatus_Pawned) and
                                  qryInvItemsSOLD_DATE.IsNull;
      popmnuItemRedeemed.Enabled := EnabledMnuEntries;
      popmnuItemDefaulted.Enabled := EnabledMnuEntries;
      // Defaulted with no decision is a "decide later" state: the item can still
      // move on to For Sale / Scrap without going back to Pawned first.
      popmnuItemMeltedScrap.Enabled := EnabledMnuEntries or
                                       (HasItem and (qryInvItemscStatus.AsString = PawnItemStatus_Defaulted) and
                                        qryInvItemsSOLD_DATE.IsNull);
      popmnuItemForSale.Enabled := popmnuItemMeltedScrap.Enabled;
    end
  else if IsPurchase then
    begin
      // Same "locked" rule as TDM.PurchaseItemLockedSQL: sold, or a status this
      // flow does not own (e.g. on layaway).
      ItemStatus := qryInvItemsINV_ITEM_STATUS.AsString;
      Locked := not HasItem or not qryInvItemsSOLD_DATE.IsNull or
                ((ItemStatus <> 'S') and (ItemStatus <> 'C'));

      popmnuItemForSale.Enabled := not Locked and
                                   not ((ItemStatus = 'S') and not qryInvItemsFORSALE_DATE.IsNull);
      popmnuItemMeltedScrap.Enabled := not Locked and (ItemStatus <> 'C');
      popmnuItemUndecided.Enabled := not Locked and
                                     ((ItemStatus = 'C') or
                                      not qryInvItemsFORSALE_DATE.IsNull or
                                      not qryInvItemsMELTED_DATE.IsNull);
    end;
end;

procedure TfrmClients.SetSelectedPurchaseItemStatus(PurchaseItemAction: integer);
begin
  if (CurrentTranType <> TranPurchase) or not qryInvItems.Active or qryInvItems.IsEmpty then
    exit;

  if not DM.SetPurchaseItemStatus(qryInvItemsINV_ITEM_NO.AsInteger, PurchaseItemAction) then
    PawnWarn('This item was already sold or put on layaway. Its status was not changed.', 'PawnPro', Self);

  DM.RefreshFBQry(qryInvItems);
  UpdatePurchaseStatusActions;
end;

{ Defaulted date to keep when a pawn item moves on to For Sale / Scrap: the
  item's own date if it was already defaulted ("decided later"), else today. }
function TfrmClients.ItemDefaultedDate: variant;
begin
  if qryInvItemsDEFAULTED_DATE.IsNull then
    Result := Date
  else
    Result := qryInvItemsDEFAULTED_DATE.AsDateTime;
end;

procedure TfrmClients.popmnuItemUndecidedClick(Sender: TObject);
begin
  SetSelectedPurchaseItemStatus(PurchaseItemUndecided);
end;

procedure TfrmClients.PopMnuTransactionsPopup(Sender: TObject);
begin
  UpdatePawnStatusActions;
end;

procedure TfrmClients.btnReactivateClick(Sender: TObject);
begin
  if DM.qryTransactionsTRANSACTION_NO.AsInteger > 0 then
    mnuPawnStatusActiveClick(Sender);
end;

procedure TfrmClients.btnChangePawnStatusClick(Sender: TObject);
begin
  if DM.qryTransactionsTRANSACTION_NO.AsInteger > 0 then
    mnuPawnStatusInactiveClick(Sender);
end;

procedure TfrmClients.btnChangePurchaseStatusClick(Sender: TObject);
var
  TransactionNo, InvItemNo: integer;
begin
  TransactionNo := DM.qryTransactionsTRANSACTION_NO.AsInteger;
  if TransactionNo <= 0 then
    exit;
  InvItemNo := qryInvItemsINV_ITEM_NO.AsInteger;

  frmPurchaseChangeStatus := TfrmPurchaseChangeStatus.Create(Self);
  try
    CenterPopupOnControl(DBGrid6, frmPurchaseChangeStatus);
    frmPurchaseChangeStatus.TransactionNo := TransactionNo;
    if frmPurchaseChangeStatus.ShowModal = mrOk then
      begin
        DM.RefreshFBQry(DM.qryTransactions, TransactionNo, 'TRANSACTION_NO');
        DM.RefreshFBQry(qryInvItems, InvItemNo, 'INV_ITEM_NO');
      end;
  finally
    frmPurchaseChangeStatus.Free;
    frmPurchaseChangeStatus := nil;
  end;

  UpdatePurchaseStatusActions;
end;

procedure TfrmClients.btnReactivatePurchaseClick(Sender: TObject);
var
  TransactionNo, InvItemNo: integer;
begin
  TransactionNo := DM.qryTransactionsTRANSACTION_NO.AsInteger;
  if TransactionNo <= 0 then
    exit;
  InvItemNo := qryInvItemsINV_ITEM_NO.AsInteger;

  if not PawnConfirm('Put this purchase''s items back to undecided?' + sLineBreak +
                     'You can then choose For Sale or Scrap again.', 'Undo Items For Sale / Scrap', Self) then
    exit;

  DM.PutPurchaseBackToOriginal(TransactionNo);

  DM.RefreshFBQry(DM.qryTransactions, TransactionNo, 'TRANSACTION_NO');
  DM.RefreshFBQry(qryInvItems, InvItemNo, 'INV_ITEM_NO');
  UpdatePurchaseStatusActions;
end;

procedure TfrmClients.AddEditLayaway(NewRow: boolean);
var
  Saved: boolean;
begin
  frmEnterLayaway := TfrmEnterLayaway.Create(Self);
  try
    frmEnterLayaway.NewRow := NewRow;
    Saved := frmEnterLayaway.ShowModal = mrOk;
  finally
    frmEnterLayaway.Free;
  end;

  // A changed amount rebuilt the payments' balances: show them.
  if Saved and not NewRow and DM.qryPayments.Active then
    begin
      DM.qryPayments.Close;
      DM.qryPayments.Open;
    end;

  // Only for a NEW one, and only once it really saved. Reopening item entry
  // every time somebody edits an existing layaway's amount would be nagging.
  if NewRow and Saved and (DM.qryTransactionsTRANSACTION_NO.AsInteger > 0) then
    PostMessage(Handle, sx_StartAddingLayawayItems, 0, 0);
end;

procedure TfrmClients.btnNewLayawayClick(Sender: TObject);
begin
  AddEditLayaway(true);
end;

procedure TfrmClients.btnNewPurchaseClick(Sender: TObject);
begin
  pgTransactions.ActivePageIndex := 1;
  pgTransactionsChange(nil);
  frmEnterPurchase := TfrmEnterPurchase.Create(Self);
  try
    frmEnterPurchase.NewRow := true;
    frmEnterPurchase.ShowModal;
  finally
    frmEnterPurchase.Free;
  end;
end;

procedure TfrmClients.btnEditPurchaseClick(Sender: TObject);
begin
  pgTransactions.ActivePageIndex := 1;
  pgTransactionsChange(nil);
  if DM.qryTransactionsTRANSACTION_NO.AsInteger <= 0 then
    begin
      MessageDlg('Nothing to edit.', mtInformation, [mbOK], 0);
      exit;
    end;

  frmEnterPurchase := TfrmEnterPurchase.Create(Self);
  try
    frmEnterPurchase.NewRow := false;
    frmEnterPurchase.ShowModal;
  finally
    frmEnterPurchase.Free;
  end;
end;

procedure TfrmClients.btnExitClick(Sender: TObject);
begin
  Close
end;

procedure TfrmClients.btnItemPicturesClick(Sender: TObject);
var
  PicForm: TfrmItemPictures;
begin
  if qryInvItems.RecordCount = 0 then
    exit;

  { nil owner + local var: a fault during the picture form's teardown cannot
    leave it registered under frmClients and break the next open with
    "A component named frmItemPictures already exists". }
  PicForm := TfrmItemPictures.Create(Self);
  try
    PicForm.ImageTypeNo := ImageType_ItemPicture;
    PicForm.ImagRefToRowNo := qryInvItemsINV_ITEM_NO.AsInteger;
    PicForm.TicketNo := DM.qryTransactionsTRAN_TICKET_NO.AsString;
    PicForm.ItemCountInTran := GetRecNo(qryInvItems.RecNo);
    PicForm.ShowModal;

    { Re-fetch the current item so the "Pics" indicator (a computed column on
      qryInvItems) reflects a picture that was just added. }
    if PicForm.PictureTaken then
      try
        qryInvItems.RefreshRecord;
      except
        // Non-critical: the flag updates on the next refresh if this fails.
      end;
  finally
    PicForm.Free;
  end;
end;

procedure TfrmClients.btnCustPicIDClick(Sender: TObject);
var
  PicForm: TfrmItemPictures;
begin
  if DM.qryCustomersCUST_NO.AsInteger <= 0 then
    begin
      PawnInfo('Please select a customer first.', 'Customer Pictures', Self);
      exit;
    end;

  { nil owner + local var -- see btnItemPicturesClick. }
  PicForm := TfrmItemPictures.Create(Self);
  try
    PicForm.ImageTypeNo := ImageType_CustomerID;
    PicForm.ImagRefToRowNo := DM.qryCustomersCUST_NO.AsInteger;
    PicForm.ShowModal;

    { Re-fetch the current customer so the "Pics" indicator (a computed column
      on qryCustomers) reflects a picture that was just added. }
    if PicForm.PictureTaken then
      try
        DM.qryCustomers.RefreshRecord;
      except
        // Non-critical: the flag updates on the next search if this fails.
      end;
  finally
    PicForm.Free;
  end;
end;

procedure TfrmClients.btnLayawayRcptClick(Sender: TObject);
begin
  PrintLayawayReceipt;
end;

{ The layaway receipt of the selected layaway, from the Layaway tab's Print
  Receipt or the Payments tab's Print Payment Receipt. }
procedure TfrmClients.PrintLayawayReceipt;
begin
  // Say so, rather than send a job that produces nothing. qryLayawayRcpt
  // inner-joins INVENTORY_ITEMS, so with no items the report has no rows and
  // ReportBuilder prints no pages at all -- no error, nothing in the spooler.
  // Silence here reads as a broken printer and sends people to the wrong place.
  if SelectedTransactionItemCount = 0 then
    begin
      PawnWarn('This layaway has no items, so there is nothing to print. '+
               'Add the items to the layaway first.');
      Exit;
    end;

  DMReports.PrintLAYAWAYReceipt(DM.qryTransactionsTRANSACTION_NO.AsInteger);
end;

procedure TfrmClients.FormCreate(Sender: TObject);
begin
  ScanData := TScanDataList.Create;
  ScanData.Clear;

  // The Pics columns show a camera (DrawColumnCell), not the fields' "X".
  HideFieldDisplayText(DM.qryCustomerscHasPics);
  HideFieldDisplayText(qryInvItemscHasPics);

  ScanningPDF417Barcode := false;

  try
    PropertyStore.Load;
  except
    // open with default layout rather than fail to open the screen at all
  end;
end;

procedure TfrmClients.lblAmountGetText(Sender: TObject; var Text: String);
begin //Poner esta opcion en el futuro que se pueda cambiar
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    Text := Format('%m', [DM.qryTransactionsTRAN_PAWN_AMOUNT.AsCurrency])
  else
    Text := '$0.00';
end;

procedure TfrmClients.ppLabel7GetText(Sender: TObject; var Text: String);
begin
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPurchase then
    Text := Format('%.2f', [DM.qryTransactionsTRAN_PAWN_AMOUNT.AsCurrency])
  else
    Text := '';
end;

procedure TfrmClients.ppLabel8GetText(Sender: TObject; var Text: string);
begin
  Text := DM.qryStoreSTORE_POLICE_ID.AsString;
end;

procedure TfrmClients.ppLabel9GetText(Sender: TObject; var Text: string);
begin
  Text := trim(DM.qryTransactionsTRAN_TICKET_NO.AsString);
end;

procedure TfrmClients.lblTranInterestAtMaturityGetText(Sender: TObject;
  var Text: String);
begin
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    Text := Format('%.2f', [DM.qryTransactionscTranTotalInterestAtMaturity.AsCurrency])
  else
    Text := '0.00';
end;

procedure TfrmClients.lblTotalAmountAtMaturityGetText(Sender: TObject;
  var Text: String);
begin
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    Text := Format('%.2f', [DM.qryTransactionscTranTotalAmountAtMaturity.AsCurrency ])
  else
    Text := '0.00';
end;

procedure TfrmClients.lblAnnualPercRateGetText(Sender: TObject;
  var Text: String);
begin
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    Text := Format('%.2f', [DM.qryTransactionscAnnualPercRate.AsFloat])
  else
    Text := '0.00';
end;

procedure TfrmClients.lblTranMaturityGetText(Sender: TObject;
  var Text: String);
begin
//  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    Text := FormatDateTime('mm/dd/yyyy', DM.qryTransactionsTRAN_MATURITY.AsDateTime)
//  else
//    Text := '';
end;

procedure TfrmClients.pgTransDetailChange(Sender: TObject);
begin
//  if pgTransDetail.ActivePage = TabPayment then
//    begin
//      TabPayment.Caption := 'Payments    ';
//      TabItems.Caption := '         Items         ';
//      TabPayment.ImageIndex := 23;
//      TabItems.ImageIndex := -1;
//    end
//  else if pgTransDetail.ActivePage = TabItems then
//    begin
//      TabPayment.Caption := '    Payments    ';
//      TabItems.Caption := 'Items         ';
//      TabItems.ImageIndex := 22;
//      TabPayment.ImageIndex := -1;
//    end;

end;

procedure TfrmClients.UpdateStatusOnSelectedItemInPopUp(TransactionNo, ItemNo: integer;
                  const RedeemedDate, DefaultedDate, MeltedDate, ForSaleDate: variant);
begin
  // Pawn items only. On any other transaction the status recalculation below
  // would see "open pawn items" and set the transaction back to Active.
  if CurrentTranType <> TranPawn then
    exit;

  DM.UpdatePawnItemStatus(qryInvItemsINV_ITEM_NO.AsInteger, RedeemedDate, DefaultedDate, MeltedDate, ForSaleDate);
  DM.UpdatePawnStatusBaseOnItems(DM.qryTransactionsTRANSACTION_NO.AsInteger);
  RefreshCurrentTransaction;
end;

procedure TfrmClients.popmnuItemPawnedClick(Sender: TObject);
begin
  UpdateStatusOnSelectedItemInPopUp(DM.qryTransactionsTRANSACTION_NO.AsInteger, qryInvItemsINV_ITEM_NO.AsInteger,
                                    null, null, null, null);
//  DM.UpdatePawnItemStatus(qryInvItemsINV_ITEM_NO.AsInteger, null, null, null, null);
//  DM.UpdatePawnStatusBaseOnItems(DM.qryTransactionsTRANSACTION_NO.AsInteger);
//  DM.RefreshFBQry(qryInvItems);
end;

{ Interim shortcut until the full sale screen: opens the Items screen on
  this one item, where the store sells it through the sale drawer. }
procedure TfrmClients.popItemSellClick(Sender: TObject);
begin
  if not qryInvItems.Active or qryInvItems.IsEmpty or
     (qryInvItemsINV_ITEM_STATUS.AsString <> 'S') then
    exit;

  frmPawnMain.actInventory.Execute;   // creates the screen, or brings it up
  if frmInventory <> nil then
    frmInventory.ShowItem(qryInvItemsINV_ITEM_NO.AsInteger, qryInvItemsINV_ITEM_BARCODE.AsString);
end;

{ Quick Sale: sells this one item right here -- the store types the sale
  price and the totals follow (TfrmQuickSale). Saved as a numbered sale ticket,
  like the sale drawer. An open Items screen is refreshed so it does not
  keep showing the item as For Sale. }
procedure TfrmClients.popItemQuickSaleClick(Sender: TObject);
begin
  if not qryInvItems.Active or qryInvItems.IsEmpty or
     (qryInvItemsINV_ITEM_STATUS.AsString <> 'S') then
    exit;

  if not TfrmQuickSale.Execute(qryInvItemsINV_ITEM_NO.AsInteger, Self) then
    exit;

  RefreshCurrentTransaction;
  if (frmInventory <> nil) and frmInventory.qryInvItems.Active then
    frmInventory.btnSearchClick(nil);
  RefreshSellItemsScreen;
  RefreshSaleTicketsScreen;
end;

procedure TfrmClients.popItemHistoryClick(Sender: TObject);
begin
  if qryInvItems.Active and not qryInvItems.IsEmpty then
    ShowItemHistory(qryInvItemsINV_ITEM_NO.AsInteger, gridItems);
end;

procedure TfrmClients.popmnuItemDefaultedClick(Sender: TObject);
begin
  UpdateStatusOnSelectedItemInPopUp(DM.qryTransactionsTRANSACTION_NO.AsInteger, qryInvItemsINV_ITEM_NO.AsInteger,
                                    null, Date, null, null);

//  DM.UpdatePawnItemStatus(qryInvItemsINV_ITEM_NO.AsInteger, null, Date, null, null);
//  DM.UpdatePawnStatusBaseOnItems(DM.qryTransactionsTRANSACTION_NO.AsInteger);
//  DM.RefreshFBQry(qryInvItems);
end;

procedure TfrmClients.popmnuItemForSaleClick(Sender: TObject);
begin
  if CurrentTranType = TranPurchase then
    begin
      SetSelectedPurchaseItemStatus(PawnDefaultedItemForSale);
      exit;
    end;

  UpdateStatusOnSelectedItemInPopUp(DM.qryTransactionsTRANSACTION_NO.AsInteger, qryInvItemsINV_ITEM_NO.AsInteger,
                                    null, ItemDefaultedDate, null, Date);
//  DM.UpdatePawnItemStatus(qryInvItemsINV_ITEM_NO.AsInteger, null, Date, null, Date);
//  DM.UpdatePawnStatusBaseOnItems(DM.qryTransactionsTRANSACTION_NO.AsInteger);
//  DM.RefreshFBQry(qryInvItems);
end;

procedure TfrmClients.popmnuItemMeltedScrapClick(Sender: TObject);
begin
  if CurrentTranType = TranPurchase then
    begin
      SetSelectedPurchaseItemStatus(PawnDefaultedItemMelted);
      exit;
    end;

  UpdateStatusOnSelectedItemInPopUp(DM.qryTransactionsTRANSACTION_NO.AsInteger, qryInvItemsINV_ITEM_NO.AsInteger,
                                    null, ItemDefaultedDate, Date, null);
//  DM.UpdatePawnItemStatus(qryInvItemsINV_ITEM_NO.AsInteger, null, Date, Date, null);
//  DM.UpdatePawnStatusBaseOnItems(DM.qryTransactionsTRANSACTION_NO.AsInteger);
//  DM.RefreshFBQry(qryInvItems);
end;

procedure TfrmClients.popmnuItemRedeemedClick(Sender: TObject);
begin
  UpdateStatusOnSelectedItemInPopUp(DM.qryTransactionsTRANSACTION_NO.AsInteger, qryInvItemsINV_ITEM_NO.AsInteger,
                                    Date, null, null, null);
//  DM.UpdatePawnItemStatus(qryInvItemsINV_ITEM_NO.AsInteger, Date, null, null, null);
//  DM.UpdatePawnStatusBaseOnItems(DM.qryTransactionsTRANSACTION_NO.AsInteger);
//  DM.RefreshFBQry(qryInvItems);
end;

procedure TfrmClients.mnuCloseLayawayClick(Sender: TObject);
begin
  btnCloseLayawayClick(Sender);

  RefreshCurrentTransaction;

end;

procedure TfrmClients.mnuPawnStatusActiveClick(Sender: TObject);
var
  TransactionNo, InvItemNo: integer;
begin
  TransactionNo := DM.qryTransactionsTRANSACTION_NO.AsInteger;
  InvItemNo := qryInvItemsINV_ITEM_NO.AsInteger;

  try
    DM.PutPawnBackToActive(TransactionNo);
  except
    on E: Exception do
      begin
        PawnWarn(E.Message, 'Reactivate Pawn', Self);
        exit;
      end;
  end;

  DM.RefreshFBQry(DM.qryTransactions, TransactionNo, 'TRANSACTION_NO');
  DM.RefreshFBQry(qryInvItems, InvItemNo, 'INV_ITEM_NO');
end;

procedure TfrmClients.mnuPawnStatusInactiveClick(Sender: TObject);
var
  TransactionNo, InvItemNo: integer;
begin
  TransactionNo := DM.qryTransactionsTRANSACTION_NO.AsInteger;
  InvItemNo := qryInvItemsINV_ITEM_NO.AsInteger;

  frmPawnChangeStatus := TfrmPawnChangeStatus.Create(Self);
  try
    CenterPopupOnControl(gridPawn, frmPawnChangeStatus);
    frmPawnChangeStatus.TransactionNo := TransactionNo;
    if frmPawnChangeStatus.ShowModal = mrOk then
      begin
        DM.RefreshFBQry(DM.qryTransactions, TransactionNo, 'TRANSACTION_NO');
        DM.RefreshFBQry(qryInvItems, InvItemNo, 'INV_ITEM_NO');
      end;
  finally
    frmPawnChangeStatus.Free;
  end;
end;

procedure TfrmClients.mnuReOpenLayawayClick(Sender: TObject);
begin
  DM.ReactivateLayway(DM.qryTransactionsTRANSACTION_NO.AsInteger);

  RefreshCurrentTransaction;
end;

{ How many inventory items hang off the transaction on screen.

  A layaway with none is an empty shell: the amount and any payments save
  fine, but nothing records WHAT the customer is buying. Its receipt is worse
  than wrong -- qryLayawayRcpt inner-joins INVENTORY_ITEMS, so with no items it
  returns no rows and ReportBuilder prints NOTHING AT ALL: no error, no blank
  page, no spooler job. From the counter that is indistinguishable from a
  broken printer, and it cost an afternoon to find once. }
{ Is the operator actually in one of the search boxes?

  Scanning a licence on this screen means one thing: look this person up. So
  the reader is only listened to while the cursor is where a lookup is typed.
  Keys arriving when focus is on a grid, a button or a transaction tab are not
  a lookup, and must not be swallowed or acted on.

  edPhone is named explicitly as well as tested by class: TPawnPhoneEdit ships
  as a DCU here, so its ancestry could not be confirmed. If it is not a
  TCustomEdit the named test still covers it. }
function TfrmClients.SearchFieldFocused: boolean;
begin
  Result := (ActiveControl <> nil) and (ActiveControl.Parent = gbSearch) and
            ((ActiveControl is TCustomEdit) or (ActiveControl = edPhone));
end;

function TfrmClients.SelectedTransactionItemCount: Integer;
begin
  Result := 0;
  if DM.qryTransactionsTRANSACTION_NO.AsInteger <= 0 then
    Exit;

  Result := OpenSQLStatementFB(
    'select count(*) from INVENTORY_ITEMS where TRANSACTION_NO = ' +
    DM.qryTransactionsTRANSACTION_NO.AsString);
end;

function TfrmClients.IsInactiveLayawaySelected: boolean;
begin
  Result := (DM.qryTransactionsTRANSACTION_NO.AsInteger > 0) and
            (DM.qryTransactionsTRAN_TYPE.AsString = TranLayaway) and
            (DM.qryTransactionsTRAN_STATUS.AsString = TranStatus_Inactive);
end;

// A closed pawn (redeemed, defaulted or voided) takes no payment changes, as a
// closed layaway: a payment would change a balance the close already settled.
// Reactivate puts the pawn back to active first.
function TfrmClients.IsClosedPawnSelected: boolean;
begin
  Result := (DM.qryTransactionsTRANSACTION_NO.AsInteger > 0) and
            (DM.qryTransactionsTRAN_TYPE.AsString = TranPawn) and
            (DM.qryTransactionsTRAN_STATUS.AsString <> TranStatus_Active);
end;

procedure TfrmClients.lblPawnDefaultDateGetText(Sender: TObject;
  var Text: String);
begin
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    Text := FormatDateTime('mm/dd/yyyy', DM.qryTransactionscPawnDefaultDate.AsDateTime)
  else
    Text := '';
end;

procedure TfrmClients.lblTAmountRedeemDefaultDateGetText(Sender: TObject;
  var Text: String);
begin
  if DM.qryTransactionsTRAN_TYPE.AsString = TranPawn then
    Text := Format('%.2f', [DM.qryTransactionscTAmountRedeemDefaultDate.AsCurrency])
  else
    Text := '$0.00';
end;

procedure TfrmClients.ppChkPurchasePrint(Sender: TObject);
begin
  ppChkPurchase.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPurchase;
  chkChkPurchase.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPurchase;
  chkChkPurchaseLetterPrePrinted.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPurchase;
  ppChkPurchase0924.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPurchase;
end;

procedure TfrmClients.ppChkPawnPrint(Sender: TObject);
begin
  ppChkPawn.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPawn;
  ppChkPawn0924.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPawn;
  ppChkPawnLetter.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPawn;
  ppChkPawnLetterPrePrinted.Checked := DM.qryTransactionsTRAN_TYPE.AsString = TranPawn;
end;

procedure TfrmClients.PopulateFieldsWithDrvLicInfo(const DrvLicInfo: TDriverLicenseInfo);
begin
  edFirst.Text := DrvLicInfo.FirstName;
  edLast.Text := DrvLicInfo.LastName;
end;

procedure TfrmClients.ProcessScannedCard(var Msg: TMessage);
var
  DrvLicInfo: TDriverLicenseInfo;
begin
  TimerScanningTimeOut.Enabled := false;

  ScanningCard := false;
  PreHeaderDetected := false;
  ParseFL_DL(ReadingCardBuffer, DrvLicInfo);

  PopulateFieldsWithDrvLicInfo(DrvLicInfo);
end;

procedure TfrmClients.AddToKeyQueue(Key: Word);
begin
  LastThreeKeys[1] := LastThreeKeys[2];
  LastThreeKeys[2] := Key;
end;

function TfrmClients.MatchLastKeys(KeyPattern: TKeyQueue): boolean;
begin
  Result := (LastThreeKeys[1] = KeyPattern[1]) and (LastThreeKeys[2] = KeyPattern[2]);
end;

procedure TfrmClients.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  GapSincePreviousKey: Cardinal;
begin
   AddToKeyQueue(Key);

  GapSincePreviousKey := GetTickCount - FLastKeyTick;
  FLastKeyTick := GetTickCount;

  // Only look for a card while the cursor is in a search box -- or while a scan
  // is already under way, which must be allowed to finish.
  if SearchFieldFocused or ScanningCard then
    begin
      if not ScanningCard then
        begin
          PreHeaderDetected := MatchLastKeys(CardHeader);  ///Preheader detected

          ReadingCardBuffer := '';
        end
      else if MatchLastKeys(CardNewLine) then
        begin
          inc(CardScanNewLineCounter);

          if CardScanNewLineCounter = 3 then
            begin
              CardScanNewLineCounter := 0;
              PostMessage(Handle, sx_ProcessCardScanning, 0, 0); //End Of Scanning Detected
            end;
        end;
    end;

  { Who answers Enter on this form.

    btnSearch used to carry Default = True, which handed it every Enter on the
    whole form -- so a focused Add, Edit or Print button did nothing at all, and a
    Raize button does not pass the default along to a focused stock one the way
    VCL buttons do among themselves. The Default flag is gone; both behaviours are
    decided here instead:

      a focused button          -> that button
      anything in the search box -> the search

    DELIBERATELY AFTER THE CARD-SCAN BLOCK ABOVE, and skipped entirely while a
    scan is running: #13 is part of the scanner's own end-of-scan detection
    (three newlines), so it has to reach that code first and must never be eaten
    mid-scan.

    The scan flags are not enough on their own. A driver's licence payload opens
    '@' CR LF 'ANSI ' -- so a CR arrives BEFORE ScanningPDF417Barcode is set,
    and without the timing test that CR would press whatever button has focus in
    the middle of a scan. It used to land on btnSearch and merely re-run the
    search; it could now land on Delete. Hence ScannerBurstGapMs: a key that
    arrives hard on the heels of the last one did not come from a person.

    Header detection compares the printable '@ANSI ' prefix while retaining
    the original control characters for the parser's byte offsets. }
  if (Key = VK_RETURN) and (Shift = []) and
     not ScanningCard and not ScanningPDF417Barcode and
     (GapSincePreviousKey > ScannerBurstGapMs) and (ActiveControl <> nil) then
    begin
      if (ActiveControl is TButton) and TWinControl(ActiveControl).HandleAllocated then
        begin
          Key := 0;
          SendMessage(TWinControl(ActiveControl).Handle, BM_CLICK, 0, 0);
        end
      else if SearchFieldFocused then
        begin
          { Enter in any of the search fields runs the search. btnSearch used to be
            this form's Default button, which gave that for free -- but a Default
            button claims Enter for the WHOLE form, so a focused Add or Edit button
            got nothing. Restoring it here keeps the search shortcut AND leaves
            Enter working on every other button.

            Tested against the group rather than the four fields by name, so a
            search field added later works without anyone remembering this. }
          Key := 0;
          btnSearchClick(btnSearch);
        end;
    end;
end;


procedure TfrmClients.KeyPressForMagneticScan( var Key: Char);
const
  StartCard = '%';
begin
  if PreHeaderDetected and (Key = StartCard) and not ScanningCard then
    begin
      PreHeaderDetected := false; //Reset Start Flag
      ScanningCard := true;
      TimerScanningTimeOut.Enabled := true;
      Key := #0;
    end
  else if ScanningCard then
    begin
      ReadingCardBuffer := ReadingCardBuffer + Key;
//      Memo1.Lines.Add('Reading Keys');
      Key := #0;
    end
  else
    begin
      PreHeaderDetected := false;
    end;
end;

procedure TfrmClients.FormKeyPress(Sender: TObject; var Key: Char);
var
  WasScanning: Boolean;
begin
//  if Key < #32 then
//    Memo1.Lines.Add(GetStrToShow(Key));

  { The reader is only listened to while the cursor is in a search box.

    Scanning a licence on this screen means "look this person up", so anywhere
    else on the form it is not a lookup and the keys must be left alone --
    ProcessKeyForPDF417barcodeScan swallows every character once it starts, which
    would silently eat typing into a grid or an item field.

    An in-progress scan is always allowed to finish, whatever the focus does. }
  if SearchFieldFocused or ScanningCard or ScanningPDF417Barcode then
    begin
      WasScanning := ScanningPDF417Barcode;

      KeyPressForMagneticScan(Key);

      ProcessKeyForPDF417barcodeScan(Key,
                                     ScanningPDF417Barcode,
                                     ScanData,
                                     ReadChars,
                                     TimerForScan,
                                     LastDataCount);

      // The header has just been recognised. Tell them, before the message loop
      // disappears into several hundred keystrokes.
      if ScanningPDF417Barcode and not WasScanning then
        ShowScanFeedback(Self, True);
    end;

  { Silence the Enter beep.

    FormKeyDown already acted on Enter -- ran the search, or clicked the focused
    button -- but clearing Key there stops only the key, not the CHARACTER that
    follows it. A single-line edit then receives #13, has no use for it, and
    Windows sounds the default beep. That is the "ding": the work was done and
    the noise is pure leftover.

    AFTER the scan handlers, and skipped mid-scan, for the same reason as the
    matching block in FormKeyDown -- #13 is part of the scanner's own protocol.
    A multiline control is left alone so Enter still inserts a newline; there is
    none on this form today, but the next one will not have to discover this. }
  if (Key = #13) and not ScanningCard and not ScanningPDF417Barcode and
     not (ActiveControl is TCustomMemo) then
    Key := #0;
end;

initialization
  // Three screens in one: messages open in the middle of the screen.
  CenterDialogsOnScreenFor(TfrmClients);

end.
