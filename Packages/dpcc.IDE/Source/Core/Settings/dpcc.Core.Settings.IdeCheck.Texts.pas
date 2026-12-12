unit dpcc.Core.Settings.IdeCheck.Texts;

// Zweisprachige Benutzertexte der IDE-Prüfung (#1458): Anzeigenamen und Gründe der Befunde, Bericht, Statuszeilen
// und Hinweise zum Wechsel der Betriebsart. Eigene Unit, weil die Tabelle allein gut 130 Zeilen hat und von drei
// Units gelesen wird: der Prüfung (dpcc.Core.Settings.IdeCheck), den Datentypen (dpcc.Core.Settings.IdeCheck.Types)
// und dem Plan (dpcc.Core.Settings.IdeCheck.Context). Die Tabelle meldet sich wie bisher unter dem Namen
// 'dpcc.Core.Settings.IdeCheck' an (TDpccTextLanguage.AddTable).

interface

{$SCOPEDENUMS ON}

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TIdeCheckText = (CaptionProvider, CaptionAutoCompletions, CaptionAutoInvokeDelay, CaptionAutoParameters,
    CaptionDeclaration, CaptionHelpInsight, CaptionTooltipWatches, CaptionErrorInsight, CaptionParameterInsight,
    ReasonProvider, ReasonAutoCompletions, ReasonAutoInvokeDelay, ReasonAutoParameters, ReasonDeclaration,
    ReasonHelpInsight, ReasonTooltipWatches, ReasonErrorInsight, ReasonParameterInsight, ReasonProviderDpcc,
    ReasonProviderUnknown, ReasonProviderOther, CaptionKey, ReasonKeyMissing, KeyMissing, ProviderNameUnknown,
    MissingValue, SeverityOk, SeverityDeviation, SeverityHint, ReportProvider, ReportKey, ReportActualExpected,
    ReportActual, ReportReason, SummaryNone, SummaryOne, SummaryMore, SummaryHintOne, SummaryHintMore, StatusModeDpcc,
    StatusModeIde, StatusPendingDpcc, StatusPendingIde, StatusSet, StatusSetNone, NoticeSwitchedToDpcc,
    NoticeSwitchedToIde, NoticeProviderLost, CaptionAutoInvoke, ReasonAutoInvoke, ReasonAutoInvokeLsp,
    ReasonAutoParametersLsp, ReasonProviderDpccLsp, StatusModePluginLsp, NoticePluginKeepsLsp, NoticeKeepLspOptions);

/// <summary>Text AId in der aktuellen Sprache (TDpccTextLanguage.Current).</summary>
function Txt(AId: TIdeCheckText): string;

implementation

uses
  dpcc.Core.Localization.Language;

const
  cTexts: array[TDpccLanguage, TIdeCheckText] of string = (
    ('Code-Insight-Anbieter für Delphi',
     'Programmierhilfe',
     'Code-Vervollständigung: Verzögerung beim Tippen',
     'Code-Parameter: Automatisch aufrufen',
     'Kurzhinweis Symbol-Insight',
     'Kurzhinweis Hilfe-Insight',
     'Kurzhinweis Ausdrucksauswertung',
     'Error Insight',
     'Code-Vervollständigung mit dem Parameter-Insight öffnen',
     'Betriebsarten Plugin und Server: dpcc bedient Delphi-Dateien selbst.',
     'Aus: Nach „.“ öffnet keine Liste.',
     'Ab 0 öffnet die IDE beim Tippen nach dieser Verzögerung zusätzlich ihre eigene Liste.',
     'Aus: Der Parameter-Hint öffnet bei „(“ und „,“ nicht von selbst.',
     'An: Die IDE zeigt ihren Kurzhinweis neben dem dpcc-Tooltip.',
     'An: Die IDE zeigt Help Insight neben dem dpcc-Tooltip.',
     'An: Die IDE zeigt beim Debuggen ihren Wert-Tooltip neben dem dpcc-Hover.',
     'Aus: Die Fehlermarkierungen von DelphiLSP fehlen im Editor.',
     'An: Die IDE öffnet mit dem Parameter-Hint zusätzlich ihre eigene Liste.',
     'dpcc ist der Code-Insight-Anbieter: Error Insight fehlt, Strg+Klick läuft über dpcc. Zurück zu DelphiLSP: ' +
       'auf der Seite dpcc die Betriebsart Aus wählen oder in den Optionen der IDE DelphiLSP wählen.',
     'Der gewählte Anbieter ließ sich nicht ermitteln; geprüft wird der Ort von DelphiLSP.',
     'Gewählt ist ein anderer Anbieter (%s); dpcc ist aus.',
     'Ort der Code-Insight-Schalter',
     'Der Schlüssel fehlt; die IDE nutzt ihre Vorgaben. Er entsteht, sobald die Code-Insight-Optionen einmal mit ' +
       'OK gespeichert werden.',
     'Schlüssel fehlt (IDE-Vorgabe)',
     'nicht ermittelt',
     'fehlt, Vorgabe %s',
     'passt',
     'abweichend',
     'Hinweis',
     'Anbieter: %s',
     'Geprüfter Ort: %s',
     'Ist: %s → Soll: %s',
     'Ist: %s',
     'Grund: %s',
     'Keine Abweichung (%d Einstellungen geprüft).',
     '1 Abweichung: %s',
     '%d Abweichungen: %s',
     '1 Hinweis',
     '%d Hinweise',
     'Betriebsart %s: dpcc ist der Code-Insight-Anbieter (%s).',
     'Betriebsart IDE: Anbieter %s, dpcc ist aus.',
     'Der Anbieter wird beim nächsten Start von Delphi dpcc.',
     'Der Anbieter wird beim nächsten Start von Delphi wieder %s.',
     'Von dpcc gesetzt: %s',
     'Von dpcc gesetzt: nichts',
     'dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt; wirkt nach dem Neustart von Delphi.',
     'dpcc hat den Code-Insight-Anbieter der IDE wieder auf %s gestellt; wirkt nach dem Neustart von Delphi. Bis ' +
       'dahin ruft die IDE weiter den bisherigen Anbieter.',
     'Der Code-Insight-Anbieter ist nicht mehr dpcc (in den Optionen der IDE geändert oder von der IDE ' +
       'zurückgeschrieben); dpcc ist aus (Betriebsart Aus). Zum Einschalten auf der Seite dpcc die Betriebsart Plugin ' +
       'oder Server wählen.',
     'Automatisch aufrufen',
     'Aus: Die IDE ruft die Vervollständigung nach „.“ nicht von selbst auf.',
     'An: DelphiLSP öffnet nach „.“ zusätzlich zur Liste von dpcc seine eigene.',
     'An: DelphiLSP öffnet bei „(“ und „,“ zusätzlich zum Parameter-Hint von dpcc seinen eigenen.',
     'Delphi 12: In den Betriebsarten Plugin und Server bleibt DelphiLSP der Code-Insight-Anbieter; dpcc stellt ' +
       'ihn wieder auf DelphiLSP (wirkt nach dem Neustart von Delphi 12).',
     'Betriebsart %s (Delphi 12): Der Code-Insight-Anbieter der IDE bleibt DelphiLSP (%s); Liste, Tooltip und ' +
       'Parameter-Hint zeigt dpcc daneben selbst.',
     'Betriebsart %s unter Delphi 12: dpcc hat den Code-Insight-Anbieter der IDE wieder auf DelphiLSP gestellt; ' +
       'wirkt nach dem Neustart von Delphi 12. Liste, Tooltip und Parameter-Hint zeigt dpcc weiter selbst.',
     'Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (%s). Die IDE liest sie erst beim nächsten Start ' +
       'von Delphi 12; bis dahin gelten die bisherigen.'),
    ('Code Insight provider for Delphi',
     'Code completion',
     'Code completion: Delay while typing',
     'Code parameters: Auto invoke',
     'Tooltip symbol insight',
     'Tooltip help insight',
     'Tooltip expression evaluation',
     'Error Insight',
     'Open code completion with parameter insight',
     'Modes Plugin and Server: dpcc serves Delphi files itself.',
     'Off: no list opens after “.”.',
     'From 0 on, the IDE additionally opens its own list while typing after this delay.',
     'Off: the parameter hint does not open on “(” and “,” by itself.',
     'On: the IDE shows its tooltip next to the dpcc tooltip.',
     'On: the IDE shows Help Insight next to the dpcc tooltip.',
     'On: while debugging, the IDE shows its value tooltip next to the dpcc hover.',
     'Off: the DelphiLSP error marks are missing in the editor.',
     'On: the IDE additionally opens its own list with the parameter hint.',
     'dpcc is the Code Insight provider: Error Insight is missing, Ctrl+click goes through dpcc. Back to DelphiLSP: ' +
       'choose mode Off on the dpcc page or select DelphiLSP in the IDE options.',
     'The selected provider could not be determined; the DelphiLSP location is checked.',
     'Another provider is selected (%s); dpcc is off.',
     'Location of the Code Insight switches',
     'The key is missing; the IDE uses its defaults. It is created as soon as the Code Insight options are saved ' +
       'with OK once.',
     'key missing (IDE default)',
     'not determined',
     'missing, default %s',
     'ok',
     'differs',
     'note',
     'Provider: %s',
     'Checked location: %s',
     'Current: %s → expected: %s',
     'Current: %s',
     'Reason: %s',
     'No difference (%d settings checked).',
     '1 difference: %s',
     '%d differences: %s',
     '1 note',
     '%d notes',
     'Mode %s: dpcc is the Code Insight provider (%s).',
     'Mode IDE: provider %s, dpcc is off.',
     'The provider becomes dpcc at the next start of Delphi.',
     'The provider becomes %s again at the next start of Delphi.',
     'Set by dpcc: %s',
     'Set by dpcc: nothing',
     'dpcc switched the IDE''s Code Insight provider to dpcc; takes effect after restarting Delphi.',
     'dpcc switched the IDE''s Code Insight provider back to %s; takes effect after restarting Delphi. Until then ' +
       'the IDE keeps calling the previous provider.',
     'The Code Insight provider is no longer dpcc (changed in the IDE options or written back by the IDE); dpcc ' +
       'is off (mode Off). To turn it on, choose mode Plugin or Server on the dpcc page.',
     'Auto invoke',
     'Off: the IDE does not invoke code completion after “.” by itself.',
     'On: DelphiLSP opens its own list after “.” in addition to the dpcc list.',
     'On: DelphiLSP opens its own parameter hint on “(” and “,” in addition to the dpcc hint.',
     'Delphi 12: in modes Plugin and Server DelphiLSP stays the Code Insight provider; dpcc switches it back to ' +
       'DelphiLSP (takes effect after restarting Delphi 12).',
     'Mode %s (Delphi 12): the IDE''s Code Insight provider stays DelphiLSP (%s); dpcc shows the list, tooltip ' +
       'and parameter hint next to it itself.',
     'Mode %s on Delphi 12: dpcc switched the IDE''s Code Insight provider back to DelphiLSP; takes effect after ' +
       'restarting Delphi 12. dpcc keeps showing the list, tooltip and parameter hint itself.',
     'Delphi 12: dpcc changed Code Insight options of the IDE (%s). The IDE reads them only at the next start of ' +
       'Delphi 12; until then the previous ones apply.'));

function Txt(AId: TIdeCheckText): string;
begin
  Result := cTexts[TDpccTextLanguage.Current, AId];
end;

initialization
  TDpccTextLanguage.AddTable('dpcc.Core.Settings.IdeCheck', cTexts[TDpccLanguage.German],
    cTexts[TDpccLanguage.English]);

end.
