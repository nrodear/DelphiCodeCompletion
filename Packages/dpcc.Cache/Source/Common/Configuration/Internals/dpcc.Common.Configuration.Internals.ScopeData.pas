unit dpcc.Common.Configuration.Internals.ScopeData;

// Erzeugt von Tools/Update-ConfigDoc.ps1 aus schemas/dpcc.schema.json (x-scope);
// nicht von Hand ändern. Ort jedes Schlüssels: global = %APPDATA%\dpcc\settings.json,
// Projekt = dpcc.json. Gemischte Objekte stehen je Glied als "objekt.glied" da.
// Schlüssel mit x-scope "both" stehen in beiden Listen.
// Seit L2 von Hand: index.extraSourceFolders (global); index.officeAndWinRt bleibt als früherer Schlüssel global
// bekannt, damit ein alter Wert in settings.json ohne Meldung stehen bleiben darf (er wirkt nicht mehr).
// Seit S1 von Hand: completion.autoUses (global; das Plugin legt „Unit automatisch in uses eintragen“ dort ab).
// Seit T6 von Hand: completion.exclude (global; das Plugin legt die Ausschlussliste der Optionsseite dort ab).
// Von Hand: completion.fieldNameRoutines (global; eigene Ankerstellen für Feld- und Parameternamen, nur in der Datei).
// Von Hand: completion.schemaFiles (global; Schemadateien für FieldByName bei "select *", nur in settings.json).

interface

const
  /// <summary>Schlüssel für alle Projekte (settings.json).</summary>
  cGlobalSettingPaths: array[0..77] of string = (
    'delphiVersion',
    'language',
    'rules',
    'ruleChecks',
    'excludeTests',
    'compiler',
    'vcs',
    'completion.matching',
    'completion.offerTryFinally',
    'completion.keywords',
    'completion.autoUses',
    'completion.postfixTemplates',
    'completion.genericConstraints',
    'completion.resourceStrings',
    'completion.typeConversion',
    'completion.assignAllFields',
    'completion.usesDetails',
    'completion.inheritedCall',
    'completion.attributes',
    'completion.anonymousMethods',
    'completion.withOrigin',
    'completion.exceptionClasses',
    'completion.syntaxNotice',
    'completion.sameNameVariants',
    'completion.sameNameInsert',
    'completion.showFmxUnits',
    'completion.chainProposals',
    'completion.schemaFiles',
    'completion.nameSuggestions',
    'completion.exclude',
    'completion.fieldNameRoutines',
    'usesCommand',
    'completeBlocks',
    'metrics',
    'experimental',
    'slashCommands',
    'memoryBudgetMb',
    'index.projectGroup',
    'index.searchPaths',
    'index.libraryPaths',
    'index.usages',
    'index.officeAndWinRt',
    'index.extraSourceFolders',
    'index.removeOrphans',
    'index.cacheMaxAgeDays',
    'index.cacheMaxMb',
    'architecture.enabled',
    'architecture.scope',
    'architecture.includeLibraryUnits',
    'architecture.centralUnits',
    'architecture.explainAssignment',
    'architecture.grouping',
    'query',
    'hotspots',
    'requestTimeoutMs',
    'server',
    'diagnostics.log',
    'diagnostics.logDays',
    'diagnostics.logMapFile',
    'diagnostics.librarySources',
    'highlight',
    'inlayHints',
    'codeLens',
    'smartIndent',
    'classCompletion',
    'references',
    'navigation',
    'hints',
    'directives',
    'tests',
    'mcp.disabledTools',
    'mcp.prompts',
    'mcp.promptLanguage',
    'tasks',
    'issues',
    'logLevel',
    'logFile',
    'traceFile');
  /// <summary>Schlüssel des Projekts (dpcc.json).</summary>
  cProjectSettingPaths: array[0..39] of string = (
    'minDelphiVersion',
    'encoding',
    'project',
    'config',
    'platform',
    'rules',
    'profile',
    'profiles',
    'overrides',
    'excludeTests',
    'testProfile',
    'completion.interfaceSection',
    'completion.senderCast',
    'completion.freeStyle',
    'completion.createAccessors',
    'completion.accessorSection',
    'completion.resourceStringUnit',
    'refactoring',
    'sortUses',
    'usesKeep',
    'deadCode',
    'dfmPropertyRules',
    'index.exclude',
    'architecture.exclude',
    'architecture.baseline',
    'architecture.failOn',
    'queries',
    'diagnostics.usesCycleLive',
    'diagnostics.usesCycleImplementation',
    'suggestions',
    'stringLiteral',
    'memberOrder',
    'testUnits',
    'minConfidence',
    'fix',
    'exclude',
    'mcp.globalSettings',
    'mcp.customPrompts',
    'format',
    'tasks');

/// <summary>Experimentelle Schlüssel (x-experimental, #834): wirken nur mit experimental.enabled.</summary>
function ExperimentalSettingPaths: TArray<string>;

implementation

function ExperimentalSettingPaths: TArray<string>;
begin
  Result := ['completion.typeConversion', 'completion.assignAllFields', 'refactoring.inline', 'refactoring.moveClass', 'refactoring.unitRenameFollowUp'];
end;

end.
