// Vorlagen für initialize (E6.1), eingebunden in Shell.LspServer.GenericClients.Tests (implementation, const).
// Hier stehen nur clientInfo und capabilities, unverändert übernommen; die Hülle (processId, rootPath, rootUri,
// workspaceFolders, initializationOptions, trace) baut die Unit in VsCodeParams und NeovimParams.
//
// VS Code: echter Mitschnitt vom 14.12.2026 aus Visual Studio Code 1.150.0 (win32-x64) mit vscode-languageclient
// 12.0.0, also der dpcc-Erweiterung aus Clients/vscode in ihrer Testkopie von VS Code. Quelle ist die Protokollspur
// des Kanals dpcc ("Sending request 'initialize - (0)'. Params: ..."), eingeschaltet mit der Einstellung
// dpcc.trace.server = "verbose" vor dem Start und dem Startschalter --log=nrodear.dpcc:trace. Neu erzeugen: die
// Testkopie so starten und den Block Params aus dpcc.log unter logs/<Zeit>/window1/exthost/nrodear.dpcc nehmen.
//
// Neovim: Capability-Profil neovim_v0.11.0.json aus dem Python-Paket pytest-lsp 1.0.1 (Projekt lsp-devtools,
// MIT-Lizenz, Ordner pytest_lsp/clients). Das Profil ist dort von einem echten Neovim 0.11.0 mitgeschnitten und
// enthält nur clientInfo und capabilities. Neovim selbst war beim Erzeugen nicht installiert.

const
  cVsCodeClientInfo =
    '{"name":"Visual Studio Code","version":"1.150.0"}';
  cVsCodeCapabilities =
    '{"workspace":{"applyEdit":true,"workspaceEdit":{"documentChanges":true,"resourceOperations":["create' +
    '","rename","delete"],"failureHandling":"textOnlyTransactional","normalizesLineEndings":true,"changeA' +
    'nnotationSupport":{"groupsOnLabel":true},"metadataSupport":true,"snippetEditSupport":true},"configur' +
    'ation":true,"didChangeWatchedFiles":{"dynamicRegistration":true,"relativePatternSupport":true},"symb' +
    'ol":{"dynamicRegistration":true,"symbolKind":{"valueSet":[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,' +
    '18,19,20,21,22,23,24,25,26]},"tagSupport":{"valueSet":[1]},"resolveSupport":{"properties":["location' +
    '.range"]}},"codeLens":{"refreshSupport":true},"executeCommand":{"dynamicRegistration":true},"didChan' +
    'geConfiguration":{"dynamicRegistration":true},"workspaceFolders":true,"foldingRange":{"refreshSuppor' +
    't":true},"semanticTokens":{"refreshSupport":true},"fileOperations":{"dynamicRegistration":true,"didC' +
    'reate":true,"didRename":true,"didDelete":true,"willCreate":true,"willRename":true,"willDelete":true}' +
    ',"inlineValue":{"refreshSupport":true},"inlayHint":{"refreshSupport":true},"diagnostics":{"refreshSu' +
    'pport":true},"textDocumentContent":{"dynamicRegistration":true}},"textDocument":{"publishDiagnostics' +
    '":{"relatedInformation":true,"versionSupport":false,"tagSupport":{"valueSet":[1,2]},"codeDescription' +
    'Support":true,"dataSupport":true},"filters":{"relativePatternSupport":true},"synchronization":{"dyna' +
    'micRegistration":true,"willSave":true,"willSaveWaitUntil":true,"didSave":true},"completion":{"dynami' +
    'cRegistration":true,"contextSupport":true,"completionItem":{"snippetSupport":true,"commitCharactersS' +
    'upport":true,"documentationFormat":["markdown","plaintext"],"deprecatedSupport":true,"preselectSuppo' +
    'rt":true,"tagSupport":{"valueSet":[1]},"insertReplaceSupport":true,"resolveSupport":{"properties":["' +
    'documentation","detail","additionalTextEdits"]},"insertTextModeSupport":{"valueSet":[1,2]},"labelDet' +
    'ailsSupport":true},"insertTextMode":2,"completionItemKind":{"valueSet":[1,2,3,4,5,6,7,8,9,10,11,12,1' +
    '3,14,15,16,17,18,19,20,21,22,23,24,25]},"completionList":{"itemDefaults":["commitCharacters","editRa' +
    'nge","insertTextFormat","insertTextMode","data"],"applyKindSupport":true}},"hover":{"dynamicRegistra' +
    'tion":true,"contentFormat":["markdown","plaintext"]},"signatureHelp":{"dynamicRegistration":true,"si' +
    'gnatureInformation":{"documentationFormat":["markdown","plaintext"],"parameterInformation":{"labelOf' +
    'fsetSupport":true},"activeParameterSupport":true,"noActiveParameterSupport":true},"contextSupport":t' +
    'rue},"definition":{"dynamicRegistration":true,"linkSupport":true},"references":{"dynamicRegistration' +
    '":true},"documentHighlight":{"dynamicRegistration":true},"documentSymbol":{"dynamicRegistration":tru' +
    'e,"symbolKind":{"valueSet":[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26]},"' +
    'hierarchicalDocumentSymbolSupport":true,"tagSupport":{"valueSet":[1]},"labelSupport":true},"codeActi' +
    'on":{"dynamicRegistration":true,"isPreferredSupport":true,"disabledSupport":true,"dataSupport":true,' +
    '"resolveSupport":{"properties":["edit","command"]},"codeActionLiteralSupport":{"codeActionKind":{"va' +
    'lueSet":["","quickfix","refactor","refactor.extract","refactor.inline","refactor.move","refactor.rew' +
    'rite","source","source.organizeImports","notebook"]}},"honorsChangeAnnotations":true,"documentationS' +
    'upport":true,"tagSupport":{"valueSet":[1]}},"codeLens":{"dynamicRegistration":true,"resolveSupport":' +
    '{"properties":["command"]}},"formatting":{"dynamicRegistration":true},"rangeFormatting":{"dynamicReg' +
    'istration":true,"rangesSupport":true},"onTypeFormatting":{"dynamicRegistration":true},"rename":{"dyn' +
    'amicRegistration":true,"prepareSupport":true,"prepareSupportDefaultBehavior":1,"honorsChangeAnnotati' +
    'ons":true},"documentLink":{"dynamicRegistration":true,"tooltipSupport":true},"typeDefinition":{"dyna' +
    'micRegistration":true,"linkSupport":true},"implementation":{"dynamicRegistration":true,"linkSupport"' +
    ':true},"colorProvider":{"dynamicRegistration":true},"foldingRange":{"dynamicRegistration":true,"rang' +
    'eLimit":5000,"lineFoldingOnly":true,"foldingRangeKind":{"valueSet":["comment","imports","region"]},"' +
    'foldingRange":{"collapsedText":false}},"declaration":{"dynamicRegistration":true,"linkSupport":true}' +
    ',"selectionRange":{"dynamicRegistration":true},"callHierarchy":{"dynamicRegistration":true},"semanti' +
    'cTokens":{"dynamicRegistration":true,"tokenTypes":["namespace","type","class","enum","interface","st' +
    'ruct","typeParameter","parameter","variable","property","enumMember","event","function","method","ma' +
    'cro","keyword","comment","string","number","regexp","operator","decorator","label"],"tokenModifiers"' +
    ':["declaration","definition","readonly","static","deprecated","abstract","async","modification","doc' +
    'umentation","defaultLibrary"],"formats":["relative"],"requests":{"range":true,"full":{"delta":true}}' +
    ',"multilineTokenSupport":false,"overlappingTokenSupport":false,"serverCancelSupport":true,"augmentsS' +
    'yntaxTokens":true},"linkedEditingRange":{"dynamicRegistration":true},"typeHierarchy":{"dynamicRegist' +
    'ration":true},"inlineValue":{"dynamicRegistration":true},"inlayHint":{"dynamicRegistration":true,"re' +
    'solveSupport":{"properties":["tooltip","textEdits","label.tooltip","label.location","label.command"]' +
    '}},"diagnostic":{"relatedInformation":true,"tagSupport":{"valueSet":[1,2]},"codeDescriptionSupport":' +
    'true,"dataSupport":true,"dynamicRegistration":true,"relatedDocumentSupport":false,"markupMessageSupp' +
    'ort":false},"inlineCompletion":{"dynamicRegistration":true}},"window":{"showMessage":{"messageAction' +
    'Item":{"additionalPropertiesSupport":true}},"showDocument":{"support":true},"workDoneProgress":true}' +
    ',"general":{"staleRequestSupport":{"cancel":true,"retryOnContentModified":["textDocument/semanticTok' +
    'ens/full","textDocument/semanticTokens/range","textDocument/semanticTokens/full/delta"]},"regularExp' +
    'ressions":{"engine":"ECMAScript","version":"ES2020"},"markdown":{"parser":"marked","version":"1.1.0"' +
    '},"positionEncodings":["utf-16"]},"notebookDocument":{"synchronization":{"dynamicRegistration":true,' +
    '"executionSummarySupport":true}}}';
  cNeovimClientInfo =
    '{"version":"0.11.0","name":"Neovim"}';
  cNeovimCapabilities =
    '{"window":{"showMessage":{"messageActionItem":{"additionalPropertiesSupport":true}},"showDocument":{' +
    '"support":true},"workDoneProgress":true},"workspace":{"didChangeWatchedFiles":{"dynamicRegistration"' +
    ':false,"relativePatternSupport":true},"inlayHint":{"refreshSupport":true},"semanticTokens":{"refresh' +
    'Support":true},"symbol":{"dynamicRegistration":false,"symbolKind":{"valueSet":[1,2,3,4,5,6,7,8,9,10,' +
    '11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26]}},"configuration":true,"didChangeConfiguration":{"d' +
    'ynamicRegistration":false},"workspaceFolders":true,"applyEdit":true,"workspaceEdit":{"resourceOperat' +
    'ions":["rename","create","delete"]}},"general":{"positionEncodings":["utf-8","utf-16","utf-32"]},"te' +
    'xtDocument":{"documentHighlight":{"dynamicRegistration":false},"documentSymbol":{"dynamicRegistratio' +
    'n":false,"hierarchicalDocumentSymbolSupport":true,"symbolKind":{"valueSet":[1,2,3,4,5,6,7,8,9,10,11,' +
    '12,13,14,15,16,17,18,19,20,21,22,23,24,25,26]}},"hover":{"dynamicRegistration":true,"contentFormat":' +
    '["markdown","plaintext"]},"inlayHint":{"dynamicRegistration":true,"resolveSupport":{"properties":["t' +
    'extEdits","tooltip","location","command"]}},"publishDiagnostics":{"relatedInformation":true,"tagSupp' +
    'ort":{"valueSet":[1,2]},"dataSupport":true},"semanticTokens":{"formats":["relative"],"requests":{"ra' +
    'nge":false,"full":{"delta":true}},"dynamicRegistration":false,"overlappingTokenSupport":true,"multil' +
    'ineTokenSupport":false,"tokenModifiers":["declaration","definition","readonly","static","deprecated"' +
    ',"abstract","async","modification","documentation","defaultLibrary"],"tokenTypes":["namespace","type' +
    '","class","enum","interface","struct","typeParameter","parameter","variable","property","enumMember"' +
    ',"event","function","method","macro","keyword","modifier","comment","string","number","regexp","oper' +
    'ator","decorator"],"augmentsSyntaxTokens":true,"serverCancelSupport":false},"rangeFormatting":{"dyna' +
    'micRegistration":true,"rangesSupport":true},"callHierarchy":{"dynamicRegistration":false},"completio' +
    'n":{"contextSupport":true,"completionItemKind":{"valueSet":[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,1' +
    '7,18,19,20,21,22,23,24,25]},"dynamicRegistration":false,"completionItem":{"documentationFormat":["ma' +
    'rkdown","plaintext"],"tagSupport":{"valueSet":[1]},"resolveSupport":{"properties":["additionalTextEd' +
    'its","command"]},"snippetSupport":true,"commitCharactersSupport":false,"preselectSupport":false,"dep' +
    'recatedSupport":true},"completionList":{"itemDefaults":["editRange","insertTextFormat","insertTextMo' +
    'de","data"]}},"formatting":{"dynamicRegistration":true},"references":{"dynamicRegistration":false},"' +
    'implementation":{"linkSupport":true},"codeLens":{"dynamicRegistration":false,"resolveSupport":{"prop' +
    'erties":["command"]}},"foldingRange":{"dynamicRegistration":false,"foldingRange":{"collapsedText":tr' +
    'ue},"lineFoldingOnly":true},"synchronization":{"dynamicRegistration":false,"didSave":true,"willSaveW' +
    'aitUntil":true,"willSave":true},"declaration":{"linkSupport":true},"definition":{"linkSupport":true,' +
    '"dynamicRegistration":true},"typeDefinition":{"linkSupport":true},"diagnostic":{"dynamicRegistration' +
    '":false},"signatureHelp":{"dynamicRegistration":false,"signatureInformation":{"documentationFormat":' +
    '["markdown","plaintext"],"parameterInformation":{"labelOffsetSupport":true},"activeParameterSupport"' +
    ':true}},"codeAction":{"isPreferredSupport":true,"dataSupport":true,"dynamicRegistration":true,"resol' +
    'veSupport":{"properties":["edit","command"]},"codeActionLiteralSupport":{"codeActionKind":{"valueSet' +
    '":["","quickfix","refactor","refactor.extract","refactor.inline","refactor.rewrite","source","source' +
    '.organizeImports"]}}},"rename":{"dynamicRegistration":true,"prepareSupport":true}}}';
