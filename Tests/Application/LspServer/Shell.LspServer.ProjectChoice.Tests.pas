unit Shell.LspServer.ProjectChoice.Tests;

// E3 Block 1 ohne laufenden Server (Projektmodell ohne IDE, Konzept „dpcc Sprachserver in fremden Editoren“):
// Delphi-Versionen nach Zahlenwert statt als Text (E3.4), der Ort der Einstellungen "projectFile" (nur Editor-Ebene)
// und "delphiVersion" (global und Editor, nicht dpcc.json), window.showMessage in den Fähigkeiten des Clients,
// Parameter und Antwort der Rückfrage bei mehreren Projektdateien, die Rückfrage einmal je Ordner mit gemerkter Wahl
// und Neuladen, und Anfragen des Servers an den Client mit Zuordnung der Antwort über die id (E3.1). E3 Block 2: die
// Schlüssel der Projektbeschreibung ohne .dproj (Ort Projekt, absolute Pfade gesperrt), rtlSourcePath (global), die
// Wahl der Version nach minDelphiVersion (E3.2) und die Meldung „keine Delphi-Installation“ (E3.3). E3 Block 3: die
// Fähigkeit workspace.configuration, der Text eines Eintrags der Antwort und die Ebene je Ordner über der Editor-Ebene
// (E3.5). Die Abläufe über Streams stehen in Shell.LspServer.Host.Tests.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TLspProjectChoiceTests = class
  public
    /// <summary>E3.4: SortedNumerically ordnet nach Zahlenwert ("9.0" vor "23.0"), stabil, leer bleibt leer.
    /// </summary>
    [Test]
    procedure VersionsSortNumerically;
    /// <summary>E3.4: Choose hängt nicht mehr an der Reihenfolge der Installationen (absteigend übergeben: passende,
    /// nächsthöhere und neueste stimmen trotzdem; konfigurierte vor ProjectVersion).</summary>
    [Test]
    procedure ChooseIgnoresOrderOfInstallations;
    /// <summary>delphiVersion: Editor vor settings.json, Produktnummern werden BDS-Versionen; in dpcc.json wirkt der
    /// Schlüssel absichtlich nicht (globaler Schlüssel).</summary>
    [Test]
    procedure DelphiVersionFromEditorLayer;
    /// <summary>E3.1: projectFile wirkt nur aus der Editor-Ebene; in settings.json und dpcc.json wird es mit eigener
    /// Meldung entfernt, der Parser kennt den Schlüssel.</summary>
    [Test]
    procedure ProjectFileOnlyFromEditor;
    /// <summary>E3.1: window.showMessage als Objekt erlaubt Rückfragen, aber nur dem Profil Generic.</summary>
    [Test]
    procedure ShowMessageRequestFromInitialize;
    /// <summary>E3.1: Info mit Ordner und geladener Datei, je .dproj eine Antwort mit dem Dateinamen; die Antwort
    /// findet die Datei ohne Rücksicht auf Groß-/Kleinschreibung, null und Fremdes ergeben ''.</summary>
    [Test]
    procedure QuestionParamsAndAnswer;
    /// <summary>E3.1: Nur Generic mit window.showMessage wird gefragt, je Ordner einmal; die Antwort wird gemerkt und
    /// lädt den Ordner neu, wenn sie von der geladenen Datei abweicht; nach Detach geschieht nichts mehr.</summary>
    [Test]
    procedure QuestionAsksOnceAndRemembers;
    /// <summary>E3.1: Anfragen an den Client mit eigener id; die Antwort geht einmal an den Rückruf (result, Fehler,
    /// null), fremde ids verwirft der Verteiler, ein gescheitertes Schreiben liefert '' ohne Anmeldung.</summary>
    [Test]
    procedure ClientRequestsMatchResponses;
    /// <summary>E3.2: searchPaths, defines, namespaces und libraryPaths gelten nur aus dpcc.json (Ort Projekt) und
    /// setzen HasProjectDescription auch mit leerer Liste; absolute Pfade entfernt die Sperre mit Meldung, $(BDS)
    /// bleibt; "platform" und "config" allein beschreiben kein Projekt.</summary>
    [Test]
    procedure ProjectDescriptionKeys;
    /// <summary>E3.3: rtlSourcePath ist global (settings.json und Editor, Editor gewinnt); in dpcc.json wirkt es
    /// nicht.</summary>
    [Test]
    procedure RtlSourcePathIsGlobal;
    /// <summary>E3.2: Ohne .dproj nimmt ChooseAtLeast minDelphiVersion als Wunsch: die erste Installation ab ihr, ohne
    /// Installation sie selbst; delphiVersion geht vor; Choose bleibt wie bisher.</summary>
    [Test]
    procedure ChooseAtLeastWithoutDproj;
    /// <summary>E3.3: Die Meldung „keine Delphi-Installation“ geht nur an Generic nach initialize, einmal je Sitzung,
    /// als window/showMessage mit Warnung und dem Namen der Einstellung.</summary>
    [Test]
    procedure NoInstallationNoticeOnce;
    /// <summary>E3.5: workspace.configuration erlaubt den Pull nur Generic; ein Eintrag der Antwort wird ohne
    /// null-Werte und leere Objekte zum Text der Editor-Ebene; die Antwort des innersten Ordners steht über der
    /// Editor-Ebene, die
    /// ohne scopeUri gilt für die übrigen, ohne Antwort bleibt es genau die Editor-Ebene.</summary>
    [Test]
    procedure SettingsPullCapsAndFolderLayer;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.Parser,
  dpcc.Common.Configuration.Scopes,
  dpcc.Common.Projects.DelphiVersions,
  dpcc.Common.Projects.Selection,
  dpcc.Common.Logging.Providers.Logger,
  dpcc.Common.Lsp.ClientProfile,
  dpcc.Common.Lsp.ClientRequests,
  Shell.Workspace.Setup,
  Shell.Composition.Workspaces,
  Shell.Composition.Settings,
  Shell.Composition.SettingsPull,
  Shell.Composition.ProjectQuestion;

type
  /// <summary>Merkt geschriebene Nachrichten als Text; mit Fail scheitert das Schreiben.</summary>
  TRecordingTransport = class(TInterfacedObject, IJsonRpcTransport)
  public
    Written: TArray<string>;
    Fail: Boolean;
    function ReadMessage: TJSONObject;
    procedure WriteMessage(const AMessage: TJSONObject);
  end;

function TRecordingTransport.ReadMessage: TJSONObject;
begin
  raise EJsonRpcTransportClosed.Create('Eingabe zu');
end;

procedure TRecordingTransport.WriteMessage(const AMessage: TJSONObject);
begin
  if Fail then
  begin
    raise EJsonRpcTransportClosed.Create('Ausgabe zu');
  end;
  Written := Written + [AMessage.ToJSON];
end;

/// <summary>Verteilt AText (eine Antwort des Clients); eine Antwort des Verteilers wird verworfen.</summary>
procedure DispatchText(ADispatcher: TJsonRpcDispatcher; const AText: string);
var
  mMessage, mAnswer: TJSONObject;
begin
  mMessage := TJSONObject.ParseJSONValue(AText) as TJSONObject;
  try
    mAnswer := ADispatcher.DispatchMessage(mMessage);
    mAnswer.Free;
  finally
    mMessage.Free;
  end;
end;

function CapsOf(const AClientName, ACapabilities: string): TClientCaps;
var
  mParams: TJSONObject;
begin
  mParams := TJSONObject.ParseJSONValue(Format('{"clientInfo":{"name":"%s"},"capabilities":%s}',
    [AClientName, ACapabilities])) as TJSONObject;
  try
    Result := TClientCaps.FromInitialize(mParams);
  finally
    mParams.Free;
  end;
end;

function EffectiveOf(const AGlobal, AEditor, AProject: string): TServerSettings;
var
  mIssues: TArray<TConfigurationIssue>;
begin
  Result := TConfigurationParser.Parse(TConfigurationScopes.Effective(AGlobal, AEditor, AProject), mIssues);
end;

{ TLspProjectChoiceTests }

procedure TLspProjectChoiceTests.VersionsSortNumerically;
var
  mSorted: TArray<string>;
begin
  mSorted := TDelphiVersions.SortedNumerically(TArray<string>.Create('37.0', '9.0', '23.0', '22.0'));
  Assert.AreEqual('9.0,22.0,23.0,37.0', string.Join(',', mSorted), 'nach Zahlenwert');
  // Als Text stünde 9.0 hinten (so sortiert TArray.Sort Zeichenketten).
  mSorted := TArray<string>.Create('37.0', '9.0', '23.0');
  TArray.Sort<string>(mSorted);
  Assert.AreEqual('23.0,37.0,9.0', string.Join(',', mSorted), 'Gegenprobe: Text');
  mSorted := TDelphiVersions.SortedNumerically(TArray<string>.Create('23', 'x', '23.0', '22.0'));
  Assert.AreEqual('x,22.0,23,23.0', string.Join(',', mSorted), 'stabil, Unlesbares als 0 vorn');
  Assert.AreEqual(0, Integer(Length(TDelphiVersions.SortedNumerically(nil))), 'leer');
end;

procedure TLspProjectChoiceTests.ChooseIgnoresOrderOfInstallations;
var
  mInstalled: TArray<string>;
  mMissing: Boolean;
begin
  mInstalled := TArray<string>.Create('37.0', '23.0', '9.0');
  Assert.AreEqual('23.0', TDelphiVersions.Choose('', '20.1', mInstalled), 'ProjectVersion 20.1 = Delphi 12');
  Assert.AreEqual('23.0', TDelphiVersions.Choose('', '19.5', mInstalled), 'Delphi 11 fehlt: die nächsthöhere');
  Assert.AreEqual('37.0', TDelphiVersions.Choose('', '', mInstalled), 'ohne Angabe die neueste');
  Assert.AreEqual('37.0', TDelphiVersions.Choose('', '20.3', mInstalled), 'Delphi 13');
  Assert.AreEqual('23.0', TDelphiVersions.Choose('23.0', '20.3', mInstalled, mMissing), 'Einstellung vor .dproj');
  Assert.IsFalse(mMissing, 'installiert');
  Assert.AreEqual('37.0', TDelphiVersions.Choose('22.0', '', mInstalled, mMissing), 'fehlt: die neueste');
  Assert.IsTrue(mMissing, 'als fehlend gemeldet');
end;

procedure TLspProjectChoiceTests.DelphiVersionFromEditorLayer;
begin
  Assert.AreEqual('23.0', EffectiveOf('{"delphiVersion":"13"}', '{"delphiVersion":"12"}',
    '{"delphiVersion":"11"}').DelphiVersion, 'Editor vor global; dpcc.json wirkt nicht');
  Assert.AreEqual('37.0', EffectiveOf('{"delphiVersion":"13"}', '', '').DelphiVersion, 'settings.json');
  Assert.AreEqual('22.0', EffectiveOf('', '{"delphiVersion":"22.0"}', '').DelphiVersion, 'BDS-Version direkt');
  Assert.AreEqual('', EffectiveOf('', '', '{"delphiVersion":"11"}').DelphiVersion, 'nur dpcc.json: keine');
end;

procedure TLspProjectChoiceTests.ProjectFileOnlyFromEditor;
var
  mIssues: TArray<TConfigurationIssue>;
  mText: string;
begin
  Assert.IsTrue(TConfigurationScopes.ScopeOf('projectFile') = TConfigurationScope.Editor, 'Ort Editor');
  Assert.AreEqual('Main.dproj', EffectiveOf('', '{"projectFile":"Main.dproj"}', '').ProjectFile, 'Editor');
  Assert.AreEqual('', EffectiveOf('{"projectFile":"Main.dproj"}', '', '').ProjectFile, 'settings.json');
  Assert.AreEqual('', EffectiveOf('', '', '{"projectFile":"Main.dproj"}').ProjectFile, 'dpcc.json');
  Assert.AreEqual('Sub\B.dproj', EffectiveOf('{"projectFile":"A.dproj"}', '{"projectFile":"Sub\\B.dproj"}',
    '{"project":"C.dproj"}').ProjectFile, 'Editor bleibt neben "project"');
  // Der Parser kennt den Schlüssel: keine Meldung "unbekannte Einstellung" für die Editor-Ebene.
  TConfigurationParser.Parse('{"projectFile":"Main.dproj"}', mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'bekannt');
  mText := TConfigurationScopes.Filter('{"projectFile":"Main.dproj","language":"de"}', TConfigurationScope.Global,
    mIssues);
  Assert.AreEqual(1, Integer(Length(mIssues)), 'settings.json: eine Meldung');
  Assert.IsTrue(ContainsText(mIssues[0].Message, '"projectFile"'), mIssues[0].Message);
  Assert.IsFalse(ContainsText(mText, 'projectFile'), 'entfernt: ' + mText);
  Assert.IsTrue(ContainsText(mText, 'language'), 'Rest bleibt: ' + mText);
  TConfigurationScopes.Filter('{"projectFile":"Main.dproj"}', TConfigurationScope.Project, mIssues);
  Assert.AreEqual(1, Integer(Length(mIssues)), 'dpcc.json: eine Meldung');
  Assert.IsTrue(ContainsText(mIssues[0].Message, '"projectFile"'), mIssues[0].Message);
  TConfigurationScopes.Filter('{"projectFile":"Main.dproj","language":"de"}', TConfigurationScope.Editor, mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'Editor: keine Meldung');
end;

procedure TLspProjectChoiceTests.ShowMessageRequestFromInitialize;
const
  cShowMessage = '{"window":{"showMessage":{"messageActionItem":{"additionalPropertiesSupport":true}}}}';
var
  mCaps, mDefault: TClientCaps;
begin
  mCaps := CapsOf('Visual Studio Code', cShowMessage);
  Assert.IsTrue(mCaps.ShowMessageRequest, 'gemeldet');
  Assert.IsTrue(mCaps.QuestionsAllowed, 'Generic darf gefragt werden');
  Assert.IsTrue(ContainsText(mCaps.Describe, 'showMessage True'), mCaps.Describe);
  Assert.IsTrue(CapsOf('Neovim', '{"window":{"showMessage":{}}}').QuestionsAllowed, 'leeres Objekt genügt');
  Assert.IsFalse(CapsOf('Neovim', '{"window":{"showMessage":true}}').ShowMessageRequest, 'kein Objekt');
  Assert.IsFalse(CapsOf('Neovim', '{}').QuestionsAllowed, 'ohne Angabe');
  mCaps := CapsOf(TClientCaps.cPluginName, cShowMessage);
  Assert.IsTrue(mCaps.ShowMessageRequest, 'Plugin meldet es');
  Assert.IsFalse(mCaps.QuestionsAllowed, 'das Plugin wird nie gefragt');
  Assert.IsFalse(CapsOf(TClientCaps.cRadStudioName, cShowMessage).QuestionsAllowed, 'RAD Studio nie');
  mDefault := Default(TClientCaps);
  Assert.IsFalse(mDefault.QuestionsAllowed, 'Vorgabe');
end;

procedure TLspProjectChoiceTests.QuestionParamsAndAnswer;
var
  mCandidates: TArray<string>;
  mParams: TJSONObject;
  mValue: TJSONValue;
begin
  mCandidates := TArray<string>.Create('C:\P\DemoProj.dproj', 'C:\P\ZweitProj.dproj');
  mParams := TShellProjectQuestion.QuestionParams('C:\P\', mCandidates, mCandidates[0]);
  try
    Assert.AreEqual(3, mParams.GetValue<Integer>('type'), 'Info');
    Assert.AreEqual(2, mParams.GetValue<TJSONArray>('actions').Count, 'je Datei eine Antwort');
    Assert.AreEqual('DemoProj.dproj', mParams.GetValue<string>('actions[0].title'));
    Assert.AreEqual('ZweitProj.dproj', mParams.GetValue<string>('actions[1].title'));
    Assert.IsTrue(ContainsText(mParams.GetValue<string>('message'), 'C:\P'), 'Ordner im Text');
    Assert.IsTrue(ContainsText(mParams.GetValue<string>('message'), 'DemoProj.dproj'), 'geladene Datei im Text');
  finally
    mParams.Free;
  end;
  Assert.AreEqual('C:\P', TShellProjectQuestion.FolderKey('C:\P\'), 'Schlüssel ohne Trenner');
  mValue := TJSONObject.ParseJSONValue('{"title":"zweitproj.DPROJ"}');
  try
    Assert.AreEqual('C:\P\ZweitProj.dproj', TShellProjectQuestion.AnswerOf(mValue, mCandidates), 'Titel');
  finally
    mValue.Free;
  end;
  mValue := TJSONObject.ParseJSONValue('{"title":"Fremd.dproj"}');
  try
    Assert.AreEqual('', TShellProjectQuestion.AnswerOf(mValue, mCandidates), 'unbekannt');
  finally
    mValue.Free;
  end;
  Assert.AreEqual('', TShellProjectQuestion.AnswerOf(nil, mCandidates), 'null');
end;

procedure TLspProjectChoiceTests.QuestionAsksOnceAndRemembers;
var
  mTransport: TRecordingTransport;
  mTransportRef: IJsonRpcTransport;
  mDispatcher: TJsonRpcDispatcher;
  mRequests: TLspClientRequests;
  mSelection: TProjectSelection;
  mQuestion: TShellProjectQuestion;
  mChoice: IShellProjectChoice;
  mServices: TShellProjectQuestionServices;
  mCaps: TClientCaps;
  mReloaded: string;
  mCandidates: TArray<string>;
  mMessage: TJSONObject;
  mId: string;
begin
  mTransport := TRecordingTransport.Create;
  mTransportRef := mTransport;
  mDispatcher := TJsonRpcDispatcher.Create;
  mRequests := TLspClientRequests.Create(mTransportRef, mDispatcher);
  mSelection := TProjectSelection.Create('');
  try
    mCaps := TClientCaps.ForProfile(TClientProfile.DpccPlugin);
    mCaps.ShowMessageRequest := True;
    mReloaded := '';
    mServices := Default(TShellProjectQuestionServices);
    mServices.Logger := TLogger.Create;
    mServices.ClientCaps :=
      function: TClientCaps
      begin
        Result := mCaps;
      end;
    mServices.Requests :=
      function: TLspClientRequests
      begin
        Result := mRequests;
      end;
    mServices.Selection :=
      function: TProjectSelection
      begin
        Result := mSelection;
      end;
    mServices.ReloadFolder :=
      procedure(AFolder: string)
      begin
        mReloaded := mReloaded + AFolder + ';';
      end;
    mQuestion := TShellProjectQuestion.Create(mServices);
    mChoice := mQuestion;
    mCandidates := TArray<string>.Create('C:\P\DemoProj.dproj', 'C:\P\ZweitProj.dproj');
    // Plugin: weder aktiv noch gefragt.
    Assert.IsFalse(mChoice.Active, 'Plugin');
    Assert.IsFalse(mChoice.Ask('C:\P', mCandidates, mCandidates[0]), 'Plugin wird nicht gefragt');
    // Generic ohne window.showMessage: aktiv (Warnung im Loader), aber keine Rückfrage.
    mCaps := TClientCaps.ForProfile(TClientProfile.Generic);
    Assert.IsTrue(mChoice.Active, 'Generic');
    Assert.IsFalse(mChoice.Ask('C:\P', mCandidates, mCandidates[0]), 'ohne showMessage');
    Assert.AreEqual(0, Integer(Length(mTransport.Written)), 'nichts gesendet');
    // Mit window.showMessage: einmal je Ordner.
    mCaps.ShowMessageRequest := True;
    Assert.IsTrue(mChoice.Ask('C:\P\', mCandidates, mCandidates[0]), 'gefragt');
    Assert.IsTrue(mChoice.Ask('C:\P', mCandidates, mCandidates[0]), 'schon gefragt');
    Assert.AreEqual(1, Integer(Length(mTransport.Written)), 'eine Rückfrage');
    mMessage := TJSONObject.ParseJSONValue(mTransport.Written[0]) as TJSONObject;
    try
      Assert.AreEqual(TShellProjectQuestion.cMethod, mMessage.GetValue<string>('method'));
      mId := mMessage.GetValue<string>('id');
    finally
      mMessage.Free;
    end;
    Assert.AreEqual('', mChoice.Remembered('C:\P', mCandidates), 'noch nichts gemerkt');
    DispatchText(mDispatcher, Format('{"jsonrpc":"2.0","id":"%s","result":{"title":"ZweitProj.dproj"}}', [mId]));
    Assert.AreEqual('C:\P\ZweitProj.dproj', mSelection.Project('C:\P'), 'gemerkt');
    Assert.AreEqual('C:\P\ZweitProj.dproj', mChoice.Remembered('C:\P\', mCandidates), 'gilt');
    Assert.AreEqual('C:\P\;', mReloaded, 'Ordner neu geladen');
    Assert.AreEqual('', mChoice.Remembered('C:\P', TArray<string>.Create('C:\P\DemoProj.dproj')),
      'nicht mehr vorhanden: gilt nicht');
    // Anderer Ordner, gleiche Datei gewählt: gemerkt, aber kein Neuladen; nach Detach nichts mehr.
    Assert.IsTrue(mChoice.Ask('C:\Q', TArray<string>.Create('C:\Q\A.dproj', 'C:\Q\B.dproj'), 'C:\Q\A.dproj'));
    mMessage := TJSONObject.ParseJSONValue(mTransport.Written[1]) as TJSONObject;
    try
      mId := mMessage.GetValue<string>('id');
    finally
      mMessage.Free;
    end;
    DispatchText(mDispatcher, Format('{"jsonrpc":"2.0","id":"%s","result":{"title":"A.dproj"}}', [mId]));
    Assert.AreEqual('C:\Q\A.dproj', mSelection.Project('C:\Q'), 'gemerkt');
    Assert.AreEqual('C:\P\;', mReloaded, 'kein Neuladen bei gleicher Datei');
    Assert.IsTrue(mChoice.Ask('C:\R', TArray<string>.Create('C:\R\A.dproj', 'C:\R\B.dproj'), 'C:\R\A.dproj'));
    mMessage := TJSONObject.ParseJSONValue(mTransport.Written[2]) as TJSONObject;
    try
      mId := mMessage.GetValue<string>('id');
    finally
      mMessage.Free;
    end;
    mQuestion.Detach;
    DispatchText(mDispatcher, Format('{"jsonrpc":"2.0","id":"%s","result":{"title":"B.dproj"}}', [mId]));
    Assert.AreEqual('', mSelection.Project('C:\R'), 'nach Detach nichts gemerkt');
    Assert.IsFalse(mChoice.Active, 'nach Detach aus');
  finally
    mChoice := nil;
    mServices := Default(TShellProjectQuestionServices);
    mSelection.Free;
    mRequests.Free;
    // Der Verteiler hält noch offene Rückrufe samt Rückfrage.
    mDispatcher.Free;
  end;
end;

procedure TLspProjectChoiceTests.ClientRequestsMatchResponses;
var
  mTransport: TRecordingTransport;
  mTransportRef: IJsonRpcTransport;
  mDispatcher: TJsonRpcDispatcher;
  mRequests: TLspClientRequests;
  mSeen, mId: string;
  mMessage: TJSONObject;
  mRecord: TLspClientResponse;
begin
  mTransport := TRecordingTransport.Create;
  mTransportRef := mTransport;
  mDispatcher := TJsonRpcDispatcher.Create;
  mRequests := TLspClientRequests.Create(mTransportRef, mDispatcher);
  try
    mSeen := '';
    mRecord :=
      procedure(const AResult: TJSONValue; const AError: string)
      begin
        if AResult <> nil then
        begin
          mSeen := mSeen + 'result:' + AResult.ToJSON + ';';
        end
        else
        begin
          mSeen := mSeen + 'ohne:' + AError + ';';
        end;
      end;
    mId := mRequests.Send('window/showMessageRequest', TJSONObject.Create.AddPair('message', 'Frage'), mRecord);
    Assert.AreEqual(TLspClientRequests.cIdPrefix + '1', mId, 'eigene id');
    Assert.AreEqual(1, Integer(Length(mTransport.Written)), 'geschrieben');
    mMessage := TJSONObject.ParseJSONValue(mTransport.Written[0]) as TJSONObject;
    try
      Assert.AreEqual('window/showMessageRequest', mMessage.GetValue<string>('method'));
      Assert.IsTrue(mMessage.GetValue('id') is TJSONString, 'id als Text');
      Assert.AreEqual('Frage', mMessage.GetValue<string>('params.message'));
    finally
      mMessage.Free;
    end;
    DispatchText(mDispatcher, '{"jsonrpc":"2.0","id":"dpcc/request/9","result":1}');
    Assert.AreEqual('', mSeen, 'fremde id verworfen');
    DispatchText(mDispatcher, Format('{"jsonrpc":"2.0","id":"%s","result":{"title":"A"}}', [mId]));
    Assert.AreEqual('result:{"title":"A"};', mSeen, 'Antwort');
    DispatchText(mDispatcher, Format('{"jsonrpc":"2.0","id":"%s","result":{"title":"B"}}', [mId]));
    Assert.AreEqual('result:{"title":"A"};', mSeen, 'nur einmal');
    mSeen := '';
    mId := mRequests.Send('workspace/configuration', nil, mRecord);
    Assert.AreEqual(TLspClientRequests.cIdPrefix + '2', mId, 'nächste id');
    DispatchText(mDispatcher, Format('{"jsonrpc":"2.0","id":"%s","error":{"code":-32601,"message":"abgelehnt"}}',
      [mId]));
    Assert.AreEqual('ohne:abgelehnt;', mSeen, 'Fehler');
    mSeen := '';
    mId := mRequests.Send('window/showMessageRequest', nil, mRecord);
    DispatchText(mDispatcher, Format('{"jsonrpc":"2.0","id":"%s","result":null}', [mId]));
    Assert.AreEqual('ohne:;', mSeen, 'null');
    mSeen := '';
    mTransport.Fail := True;
    mId := mRequests.Send('window/showMessageRequest', nil, mRecord);
    Assert.AreEqual('', mId, 'nicht gesendet');
    DispatchText(mDispatcher, '{"jsonrpc":"2.0","id":"dpcc/request/4","result":{"title":"A"}}');
    Assert.AreEqual('', mSeen, 'keine Anmeldung geblieben');
  finally
    mRequests.Free;
    mDispatcher.Free;
  end;
end;

procedure TLspProjectChoiceTests.ProjectDescriptionKeys;
var
  mKey: string;
  mSettings: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
begin
  for mKey in TArray<string>.Create('searchPaths', 'defines', 'namespaces', 'libraryPaths') do
  begin
    Assert.IsTrue(TConfigurationScopes.ScopeOf(mKey) = TConfigurationScope.Project, 'Ort Projekt: ' + mKey);
  end;
  mSettings := EffectiveOf('', '', '{"searchPaths": ["Teile", "..\\Gemeinsam"], "defines": ["DpccTest"], ' +
    '"namespaces": ["Vcl"], "libraryPaths": ["$(BDS)\\source\\rtl", "%LIBS%\\Fremd"]}');
  Assert.IsTrue(mSettings.HasProjectDescription, 'beschrieben');
  Assert.AreEqual('Teile|..\Gemeinsam', string.Join('|', mSettings.ProjectSearchPaths), 'searchPaths');
  Assert.AreEqual('DpccTest', string.Join('|', mSettings.ProjectDefines), 'defines');
  Assert.AreEqual('Vcl', string.Join('|', mSettings.ProjectNamespaces), 'namespaces');
  Assert.AreEqual('$(BDS)\source\rtl|%LIBS%\Fremd', string.Join('|', mSettings.ProjectLibraryPaths),
    'libraryPaths mit Variablen bleiben');
  Assert.IsTrue(EffectiveOf('', '', '{"defines": []}').HasProjectDescription, 'auch eine leere Liste beschreibt');
  Assert.IsFalse(EffectiveOf('', '', '{"platform": "Win64", "config": "Release"}').HasProjectDescription,
    'platform und config allein nicht');
  Assert.IsFalse(EffectiveOf('', '', '{"index": {"exclude": ["**"]}}').HasProjectDescription, 'index allein nicht');
  Assert.IsFalse(EffectiveOf('{"searchPaths": ["A"]}', '{"defines": ["X"]}', '').HasProjectDescription,
    'nicht aus settings.json oder dem Editor');
  // Absolute Pfade (Laufwerk, UNC) gehören nicht in die Datei für das Team.
  TConfigurationScopes.Filter('{"searchPaths": ["C:\\Fremd", "Teile"], "libraryPaths": ["\\\\server\\lib"]}',
    TConfigurationScope.Project, mIssues);
  Assert.AreEqual(2, Integer(Length(mIssues)), 'zwei Meldungen');
  mSettings := EffectiveOf('', '', '{"searchPaths": ["C:\\Fremd", "Teile"], "libraryPaths": ["\\\\server\\lib"]}');
  Assert.AreEqual('Teile', string.Join('|', mSettings.ProjectSearchPaths), 'absoluter Suchpfad entfernt');
  Assert.AreEqual(0, Integer(Length(mSettings.ProjectLibraryPaths)), 'UNC-Pfad entfernt');
  Assert.IsTrue(mSettings.HasProjectDescription, 'die Schlüssel bleiben');
  TConfigurationParser.Parse('{"searchPaths": "Teile"}', mIssues);
  Assert.IsTrue(Length(mIssues) > 0, 'keine Liste: Fehler');
end;

procedure TLspProjectChoiceTests.RtlSourcePathIsGlobal;
var
  mIssues: TArray<TConfigurationIssue>;
begin
  Assert.IsTrue(TConfigurationScopes.ScopeOf('rtlSourcePath') = TConfigurationScope.Global, 'Ort global');
  Assert.AreEqual('C:\Rtl\source', EffectiveOf('{"rtlSourcePath": " C:\\Rtl\\source "}', '', '').RtlSourcePath,
    'settings.json, ohne Leerzeichen');
  Assert.AreEqual('D:\Kopie', EffectiveOf('{"rtlSourcePath": "C:\\Rtl"}', '{"rtlSourcePath": "D:\\Kopie"}',
    '').RtlSourcePath, 'Editor vor settings.json');
  Assert.AreEqual('', EffectiveOf('', '', '{"rtlSourcePath": "Rtl"}').RtlSourcePath, 'dpcc.json wirkt nicht');
  TConfigurationParser.Parse('{"rtlSourcePath": "C:\\Rtl"}', mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'der Parser kennt den Schlüssel');
end;

procedure TLspProjectChoiceTests.ChooseAtLeastWithoutDproj;
var
  mInstalled: TArray<string>;
  mMissing: Boolean;
begin
  mInstalled := TArray<string>.Create('37.0', '23.0');
  Assert.AreEqual('23.0', TDelphiVersions.ChooseAtLeast('', '22.0', mInstalled, mMissing), 'erste ab Delphi 11');
  Assert.IsFalse(mMissing);
  Assert.AreEqual('37.0', TDelphiVersions.ChooseAtLeast('', '', mInstalled, mMissing), 'ohne Wunsch die neueste');
  Assert.AreEqual('37.0', TDelphiVersions.ChooseAtLeast('37.0', '22.0', mInstalled, mMissing),
    'delphiVersion vor minDelphiVersion');
  Assert.AreEqual('37.0', TDelphiVersions.ChooseAtLeast('22.0', '', mInstalled, mMissing), 'fehlt: die neueste');
  Assert.IsTrue(mMissing, 'als fehlend gemeldet');
  Assert.AreEqual('22.0', TDelphiVersions.ChooseAtLeast('', '22.0', nil, mMissing), 'ohne Installation der Wunsch');
  Assert.AreEqual(TDelphiVersions.LatestKnown, TDelphiVersions.ChooseAtLeast('', '', nil, mMissing),
    'ohne alles die neueste bekannte');
  Assert.AreEqual('23.0', TDelphiVersions.Choose('', '20.1', mInstalled), 'Choose wie bisher');
end;

procedure TLspProjectChoiceTests.NoInstallationNoticeOnce;
var
  mServices: TShellProjectQuestionServices;
  mChoice: IShellProjectChoice;
  mNotices: IShellClientNotices;
  mCaps: TClientCaps;
  mInitialized: Boolean;
  mSent: TArray<string>;
begin
  mCaps := TClientCaps.ForProfile(TClientProfile.Generic);
  mInitialized := False;
  mSent := nil;
  try
    mServices := Default(TShellProjectQuestionServices);
    mServices.Logger := TLogger.Create;
    mServices.ClientCaps :=
      function: TClientCaps
      begin
        Result := mCaps;
      end;
    mServices.Initialized :=
      function: Boolean
      begin
        Result := mInitialized;
      end;
    mServices.Notify :=
      procedure(AMethod: string; AParams: TJSONObject)
      begin
        try
          mSent := mSent + [AMethod + ' ' + AParams.ToJSON];
        finally
          AParams.Free;
        end;
      end;
    mChoice := TShellProjectQuestion.Create(mServices);
    Assert.IsTrue(Supports(mChoice, IShellClientNotices, mNotices), 'dasselbe Objekt meldet');
    Assert.IsFalse(mNotices.NoInstallation, 'vor initialize nichts');
    mInitialized := True;
    mCaps := TClientCaps.ForProfile(TClientProfile.DpccPlugin);
    Assert.IsFalse(mNotices.NoInstallation, 'Plugin nicht');
    mCaps := TClientCaps.ForProfile(TClientProfile.RadStudio);
    Assert.IsFalse(mNotices.NoInstallation, 'RAD Studio nicht');
    Assert.AreEqual(0, Integer(Length(mSent)), 'nichts gesendet');
    mCaps := TClientCaps.ForProfile(TClientProfile.Generic);
    Assert.IsTrue(mNotices.NoInstallation, 'Generic');
    Assert.IsFalse(mNotices.NoInstallation, 'nur einmal je Sitzung');
    Assert.AreEqual(1, Integer(Length(mSent)), 'eine Meldung');
    Assert.IsTrue(StartsStr('window/showMessage {', mSent[0]), mSent[0]);
    Assert.IsTrue(ContainsStr(mSent[0], '"type":2') and ContainsStr(mSent[0], 'rtlSourcePath'), mSent[0]);
  finally
    mNotices := nil;
    mChoice := nil;
    mServices := Default(TShellProjectQuestionServices);
  end;
end;

procedure TLspProjectChoiceTests.SettingsPullCapsAndFolderLayer;
const
  cPull = '{"workspace":{"configuration":true,"didChangeConfiguration":{"dynamicRegistration":true}}}';
var
  mCaps: TClientCaps;
  mValue: TJSONValue;
  mServices: TShellWorkspaceRegistryServices;
  mRegistry: TShellWorkspaceRegistry;
  mSettings: TShellSettings;
  mPush: string;
begin
  mCaps := CapsOf('Visual Studio Code', cPull);
  Assert.IsTrue(mCaps.WorkspaceConfiguration and mCaps.ConfigurationRegistration, 'gemeldet');
  Assert.IsTrue(mCaps.SettingsPullAllowed, 'Generic holt die Einstellungen');
  Assert.IsTrue(ContainsText(mCaps.Describe, 'configuration True'), mCaps.Describe);
  Assert.IsFalse(CapsOf('Neovim', '{"workspace":{"configuration":{}}}').SettingsPullAllowed, 'nur true zählt');
  Assert.IsFalse(CapsOf('Neovim', '{}').SettingsPullAllowed, 'ohne Angabe');
  Assert.IsFalse(CapsOf(TClientCaps.cPluginName, cPull).SettingsPullAllowed, 'das Plugin nie');
  Assert.IsFalse(CapsOf(TClientCaps.cRadStudioName, cPull).SettingsPullAllowed, 'RAD Studio nie');
  // Ein Eintrag der Antwort als Text der Editor-Ebene.
  Assert.AreEqual('', TShellSettingsPull.SectionText(nil), 'kein Wert');
  mValue := TJSONObject.ParseJSONValue('{"projectFile":null,"index":{"exclude":null},"server":{"path":""}}');
  try
    Assert.AreEqual('{"server":{"path":""}}', TShellSettingsPull.SectionText(mValue), 'ohne null und leere Objekte');
  finally
    mValue.Free;
  end;
  mValue := TJSONObject.ParseJSONValue('{"a":null}');
  try
    Assert.AreEqual('', TShellSettingsPull.SectionText(mValue), 'nichts übrig');
  finally
    mValue.Free;
  end;
  mValue := TJSONObject.ParseJSONValue('[1]');
  try
    Assert.AreEqual('', TShellSettingsPull.SectionText(mValue), 'kein Objekt');
  finally
    mValue.Free;
  end;
  // Ebene je Ordner über der Editor-Ebene.
  mServices := Default(TShellWorkspaceRegistryServices);
  mServices.Logger := TLogger.Create;
  mServices.SelectedProject :=
    function(const AOrigin: string): string
    begin
      Result := '';
    end;
  mServices.ActiveProject :=
    function: string
    begin
      Result := '';
    end;
  mRegistry := TShellWorkspaceRegistry.Create(mServices);
  mSettings := TShellSettings.Create(mRegistry,
    function(const AUri: string): string
    begin
      Result := '';
    end);
  try
    mSettings.SetEditorSettings('{"delphiVersion":"12","projectFile":"A.dproj"}');
    mPush := mSettings.EditorSettings;
    Assert.AreEqual(mPush, mSettings.EditorSettingsFor('C:\P'), 'ohne Antwort genau die Editor-Ebene');
    Assert.IsTrue(mSettings.SetFolderEditorSettings('C:\P\', '{"projectFile":"B.dproj"}'), 'neu');
    Assert.IsFalse(mSettings.SetFolderEditorSettings('c:/p', '{"projectFile":"B.dproj"}'), 'derselbe Ordner, gleich');
    Assert.AreEqual('B.dproj', EffectiveOf('', mSettings.EditorSettingsFor('C:\P\Sub'), '').ProjectFile,
      'Antwort des Ordners');
    Assert.AreEqual('23.0', EffectiveOf('', mSettings.EditorSettingsFor('C:\P'), '').DelphiVersion,
      'die übrigen Schlüssel der Editor-Ebene bleiben');
    Assert.AreEqual(mPush, mSettings.EditorSettingsFor('C:\PX'), 'Nachbarordner nicht');
    Assert.IsTrue(mSettings.SetFolderEditorSettings('', '{"projectFile":"C.dproj"}'), 'ohne scopeUri');
    Assert.AreEqual('C.dproj', EffectiveOf('', mSettings.EditorSettingsFor('D:\Q'), '').ProjectFile, 'übrige');
    Assert.AreEqual('B.dproj', EffectiveOf('', mSettings.EditorSettingsFor('C:\P'), '').ProjectFile,
      'Ordner vor ohne scopeUri');
    Assert.IsTrue(mSettings.SetFolderEditorSettings('C:\P', ''), 'leer entfernt');
    Assert.AreEqual('C.dproj', EffectiveOf('', mSettings.EditorSettingsFor('C:\P'), '').ProjectFile,
      'dann ohne scopeUri');
    Assert.IsTrue(mSettings.RemoveFolderEditorSettings(''), 'vergessen');
    Assert.IsFalse(mSettings.RemoveFolderEditorSettings(''), 'schon fort');
    Assert.AreEqual(mPush, mSettings.EditorSettingsFor('D:\Q'), 'wieder die Editor-Ebene');
  finally
    mSettings.Free;
    mRegistry.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TLspProjectChoiceTests);

end.
