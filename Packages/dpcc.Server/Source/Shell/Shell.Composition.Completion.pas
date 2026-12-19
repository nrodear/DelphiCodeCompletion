unit Shell.Composition.Completion;

// Internals-Rolle Shell: Vervollständigung im Editor und in den Debug-Dialogen (#538) samt der Rückfragen, die nur
// sie stellt: Abgleich und Postfix-Vorlagen (#188). Die Komposition reicht Dokumente, Index, Quelltext und die
// Einstellungen der Arbeitsbereiche als Dienste herein. Dazu der Platzhaltertext für die Argumente eines gewählten
// Eintrags (dpcc/callArguments, K2). with auflösen (#50), Methode aus Aufruf anlegen (#472)
// und die Schnellbefehle (#293) gibt es seit dem Rückbau R2 nicht mehr.
// Wissensdienst, Stufe 1: dpcc/declaringUnits (welche Units deklarieren einen Namen) über denselben Namensindex wie
// „+ Unit“; das Projekt zur Datei kommt über ProjectFor.

interface

uses
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Editing.Contract,
  dpcc.Common.Lsp.Documentation,
  dpcc.Common.Lsp.ConditionalSymbols,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Completion.Hooks,
  dpcc.Common.Lsp.ExpressionCompletion,
  dpcc.Common.Lsp.CallArguments,
  dpcc.Common.Lsp.DeclareLocal,
  dpcc.Common.Lsp.DeclaringUnits;

type
  TShellCompletionRefactoringFunc = reference to function(const AUri: string): TRefactoringSettings;
  TShellLanguageLevelFunc = reference to function(const AUri: string): string;

  /// <summary>Was die Vervollständigung von der Komposition braucht.</summary>
  TShellCompletionServices = record
    Documents: IDocumentStore;
    Index: ISymbolIndex;
    EnsureUnit: TEnsureUnitFunc;
    ReadText: TCompletionReadText;
    /// <summary>Abschnitt für Interface-Methoden (#466), Typumwandlung von Sender (#480), Abgleich.</summary>
    CompletionSettingsFor: TCompletionSettingsFunc;
    RefactoringSettingsFor: TShellCompletionRefactoringFunc;
    LanguageLevelFor: TShellLanguageLevelFunc;
    /// <summary>Präfix der Namensvorschläge (#452).</summary>
    NamingFor: TCompletionNamingFunc;
    /// <summary>Für completionItem/resolve (Detailpanel von dpcc, #405); Anzeige von XMLDoc (#654).</summary>
    HintsFor: TDocHintsProvider;
    /// <summary>„Parameter abgleichen“ in ///-Blöcken (#88) hängt an completeBlocks.docComment.</summary>
    DocCommentsFor: TCompletionEnabledFunc;
    /// <summary>Bedingte Symbole in {$IFDEF } und Co. (#102).</summary>
    SymbolsFor: TConditionalContextFunc;
    /// <summary>Teilergebnisse (#616) als $/progress.</summary>
    Notify: TCompletionNotifyProc;
    /// <summary>Zeiten je Anfrage im Debug-Protokoll.</summary>
    Log: TCompletionLogProc;
    /// <summary>Typen aus den Packages der IDE (dpcc/ideTypes).</summary>
    IdeTypesFor: TCompletionIdeTypesFunc;
    /// <summary>Wurzel für relative Pfade in completion.schemaFiles (Projektordner, sonst Arbeitsbereich).</summary>
    SchemaRootFor: TCompletionFolderFunc;
    /// <summary>Projekt zur Datei für dpcc/declaringUnits (Suchpfade, Projekt-Units, Namespaces).</summary>
    ProjectFor: TDeclaringUnitsProjectFunc;
  end;

  /// <summary>Vervollständigung im Editor und in den Debug-Dialogen.</summary>
  TShellCompletion = class
  private
    FServices: TShellCompletionServices;
    FCompletion: TLspCompletion;
    FExpressionCompletion: TLspExpressionCompletion;
    FCallArguments: TLspCallArguments;
    FDeclareLocal: TLspDeclareLocal;
    FDeclaringUnits: TLspDeclaringUnits;
    function MatchingFor(const AUri: string): TCompletionMatching;
    function PostfixOptionsFor(const AUri: string): TPostfixOptions;
    procedure WireCallbacks;
  public
    constructor Create(const AServices: TShellCompletionServices);
    destructor Destroy; override;
    /// <summary>Anfragen der Vervollständigung am Dispatcher.</summary>
    procedure Attach(ADispatcher: TJsonRpcDispatcher);
    /// <summary>Vervollständigung im Editor; das Erzeugen-Menü (#719) und die Fähigkeiten des Clients greifen zu.
    /// </summary>
    property Completion: TLspCompletion read FCompletion;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Pascal.LanguageFeatures;

constructor TShellCompletion.Create(const AServices: TShellCompletionServices);
begin
  inherited Create;
  FServices := AServices;
  FCompletion := TLspCompletion.Create(FServices.Documents, FServices.Index, FServices.EnsureUnit);
  WireCallbacks;
  // Ausdrücke in den Debug-Dialogen (#538) mit denselben Einträgen wie im Editor.
  FExpressionCompletion := TLspExpressionCompletion.Create(FServices.Documents, FCompletion);
  // Argumente vorbelegen (K2): Platzhaltertext für die Klammer eines gewählten Eintrags.
  FCallArguments := TLspCallArguments.Create(FServices.Documents, FServices.Index, FServices.EnsureUnit, FCompletion);
  FDeclareLocal := TLspDeclareLocal.Create(FServices.Documents, FServices.Index, FServices.EnsureUnit, FCompletion);
  // Wissensdienst: welche Units deklarieren einen Namen (dpcc/declaringUnits).
  FDeclaringUnits := TLspDeclaringUnits.Create(FServices.Index, FCompletion);
  FDeclaringUnits.ProjectFor := FServices.ProjectFor;
end;

procedure TShellCompletion.WireCallbacks;
begin
  FCompletion.Hooks.MatchingFor := MatchingFor;
  FCompletion.Hooks.SettingsFor := FServices.CompletionSettingsFor;
  FCompletion.Hooks.PostfixFor := PostfixOptionsFor;
  FCompletion.Hooks.NamingFor := FServices.NamingFor;
  FCompletion.Hooks.IdeTypesFor := FServices.IdeTypesFor;
  FCompletion.Hooks.HintsFor := FServices.HintsFor;
  FCompletion.Hooks.DocCommentsFor := FServices.DocCommentsFor;
  FCompletion.Hooks.SymbolsFor := FServices.SymbolsFor;
  FCompletion.Hooks.ReadText := FServices.ReadText;
  FCompletion.Hooks.Notify := FServices.Notify;
  FCompletion.Hooks.Log := FServices.Log;
  FCompletion.Hooks.SchemaRootFor := FServices.SchemaRootFor;
end;

destructor TShellCompletion.Destroy;
begin
  FreeAndNil(FDeclaringUnits);
  FreeAndNil(FDeclareLocal);
  FreeAndNil(FCallArguments);
  FreeAndNil(FExpressionCompletion);
  FreeAndNil(FCompletion);
  inherited Destroy;
end;

procedure TShellCompletion.Attach(ADispatcher: TJsonRpcDispatcher);
begin
  FCompletion.Attach(ADispatcher);
  FExpressionCompletion.Attach(ADispatcher);
  FCallArguments.Attach(ADispatcher);
  FDeclareLocal.Attach(ADispatcher);
  FDeclaringUnits.Attach(ADispatcher);
end;

function TShellCompletion.MatchingFor(const AUri: string): TCompletionMatching;
begin
  Result := FServices.CompletionSettingsFor(AUri).Matching;
end;

function TShellCompletion.PostfixOptionsFor(const AUri: string): TPostfixOptions;
begin
  // Postfix-Vorlagen (#188): abschaltbar mit completion.postfixTemplates; for var und var Name := nur, wenn die
  // Sprachversion Inline-Variablen kennt und refactoring.inlineVar sie nicht abschaltet.
  Result := TPostfixOptions.Default;
  Result.Enabled := FServices.CompletionSettingsFor(AUri).PostfixTemplates;
  Result.InlineVar := FServices.RefactoringSettingsFor(AUri).InlineVar and
    TLanguageFeatures.IsAvailable(TLanguageFeature.InlineVariable, FServices.LanguageLevelFor(AUri));
end;

end.
