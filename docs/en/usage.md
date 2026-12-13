[Deutsch](../de/usage.md) | English | [Français](../fr/usage.md)

# Usage

[Overview](index.md) › Usage

## Keys in the editor

| Key | Effect |
|---|---|
| Ctrl+Space | open dpcc completion |
| Ctrl+Shift+Space | open the dpcc parameter hint |
| Alt+Enter | complete the statement (see [below](#complete-statement)) |

dpcc assigns these keys with its own key binding (“Code Completion - dpcc”). It takes the first two only if it serves
the file: extension `.pas`, `.dpr`, `.dpk` or `.inc`, Plugin or Server mode, and the feature not switched off by the
safety fuse (see [Troubleshooting](troubleshooting.md)). Otherwise the keys go to the IDE. A second Ctrl+Space also
goes to the IDE if the dpcc list stayed empty at the same position, and so does every Ctrl+Space while the IDE list is
already open (see [below](#ide-list-when-dpcc-finds-nothing)). Alt+Enter applies in the Plugin and Server modes, in
the same files; in Off or with the command switched off the key stays with the IDE. Alt+Enter is free in Delphi's
default key mapping.

dpcc does not take any other keys permanently. It takes the arrow keys, Enter, Tab and Esc only while one of its
windows is open and needs the key.

## Interaction with DelphiLSP

Delphi 12 and 13 pass automatic triggers (typing “.”, “(”, “,”) only to the Code Insight provider that is selected
for Delphi in the IDE options. The IDE default is DelphiLSP. dpcc works in one of three modes, selected per Delphi
version under **Tools › Options › Third Party › Code Completion - dpcc** (details under [Settings](settings.md#operating-mode) and
[What dpcc changes in the IDE](settings.md#what-dpcc-changes-in-the-ide)):

- **Plugin** (default only if `dpcc.LspServer.exe` is missing): the list after “.”, the parameter hint on “(” and “,”,
  Ctrl+Space, Ctrl+Shift+Space and the tooltip come from dpcc. dpcc sets the IDE switches it needs itself; “Open
  automatically after the dot” turns the list after “.” off. The dpcc language server runs inside the IDE.
  - Delphi 13: dpcc is the provider. What dpcc handles is on the dpcc page and hidden in the IDE's Code Insight
    dialog (see [IDE Code Insight](settings.md#ide-code-insight)).
  - Delphi 12: DelphiLSP stays the provider and delivers Error Insight and Ctrl+click. dpcc works beside it and
    detects “.”, “(” and “,” in code itself (not in a comment or string), plus “<” and “"” in XMLDoc (see
    [XMLDoc comments](#xmldoc-comments)). The other IDE triggers (“[”, “;” after an accepted constructor, “'” in
    `FieldByName(`) do not exist there; Ctrl+Space always works. See
    [Plugin and Server in Delphi 12](settings.md#plugin-and-server-in-delphi-12).
- **Server** (default after installation): the same windows and the same rules as Plugin, in Delphi 12 and 13. But
  the language server runs as a separate process, `dpcc.LspServer.exe`, which dpcc starts itself: the index is kept
  outside the IDE, and a crash of the server does not take the IDE down (see
  [LSP server](lsp-server.md#server-mode)). If the EXE is missing, the built-in language server works. What this
  documentation describes for the Plugin mode applies in Server just the same unless stated otherwise.
- **Off**: DelphiLSP is the provider, dpcc shows no windows and starts no language server.
- In Delphi 13 a change between Off and Plugin or Server switches the provider. The dpcc page and the IDE's “Code
  Insight Manager” field (Editor › Language › Code Insight) reconcile with each other in the open dialog. If the
  field followed, the IDE switches the provider on OK immediately, without a restart. Otherwise (the Code Insight
  page was not shown with the language Delphi in the same dialog) the change takes effect after restarting Delphi;
  until then, the following applies to the old provider. Delphi 13 switches between Plugin and Server on OK at once;
  this change alters nothing in the IDE options. See
  [Both places in the options dialog](settings.md#both-places-in-the-options-dialog).
- In Delphi 12 the provider stays DelphiLSP in every mode; the “Code Insight Manager” field keeps showing “Delphi
  (Language Server Protocol)” there in Plugin and Server too. Every change of mode takes effect there only after
  restarting Delphi 12: OK only saves the choice, and until then the session keeps working entirely in the mode it
  started with. The **dpcc** tab of the Messages window says so (“Mode Server takes effect after restarting
  Delphi 12; until then dpcc keeps working in mode Plugin.”). See [Switching](settings.md#switching).
- Who answers right now (the built-in language server, `dpcc.LspServer.exe` or DelphiLSP) is said by a measured
  sentence on the dpcc page and on the **dpcc** tab (see [Settings](settings.md#operating-mode)).
- The list that opens by itself while you type a name (only if switched on, see
  [Opening while typing](#opening-while-typing)) comes from dpcc: for this, dpcc watches the editor itself.

dpcc writes the selected provider to the log at startup (line “Code Insight für Delphi-Dateien: gewählt …”, Code
Insight for Delphi files: selected …; in Delphi 12, Plugin and Server modes, with the addition “so vorgesehen, dpcc
arbeitet daneben”, as intended, dpcc works beside it).

### IDE list when dpcc finds nothing

If the list stays empty after Ctrl+Space, its footer reads “Press Ctrl+Space again for the IDE list”. A second
Ctrl+Space at the same position then opens the IDE list (DelphiLSP) instead of the dpcc list. Empty here means:
nothing found, no suitable context, an error or the server time limit.

- This only applies while the cursor is still at the same position (file, line, column) and nothing was typed in
  between. Esc in between does not change this; switching the tab does.
- While the dpcc answer is still pending, another Ctrl+Space asks dpcc again.
- Afterwards it starts over: the next Ctrl+Space asks dpcc again.
- dpcc never switches to the IDE list by itself.
- If the IDE list is already open (for example after “.” from DelphiLSP), Ctrl+Space belongs to it. dpcc then does
  not open a second list next to it.

The IDE list comes from the Code Insight provider selected for Delphi in the IDE options (default DelphiLSP). If
dpcc itself is selected there (Delphi 13, Plugin and Server modes), there is no IDE list: the IDE calls dpcc again
even for a Ctrl+Space that dpcc passes on, never DelphiLSP. The footer hint is then not shown, and a second
Ctrl+Space asks dpcc again. In Delphi 12 DelphiLSP stays selected in the Plugin and Server modes too; there the
second Ctrl+Space opens the DelphiLSP list.

### When dpcc is selected as the provider

If dpcc is selected as the Code Insight provider for Delphi in the IDE options, the IDE asks only dpcc for Ctrl+click
and “Find Declaration” (Alt+↑). This is the case in the Plugin and Server modes under Delphi 13. With DelphiLSP (the
default; in Delphi 12 also in the Plugin and Server modes), the IDE jumps through DelphiLSP as usual. dpcc is not
involved; in Delphi 12 it only helps out when the IDE does not jump (see
[Helping out in Delphi 12](#helping-out-in-delphi-12)).

- From a usage, dpcc jumps to the declaration (for methods the one in the class or in the interface section). If the
  position is already on the declaration itself, it goes to the implementation, and from there back. For overloads,
  the variant with the same parameter types counts.
- Declarations without a body (abstract methods, interface methods, `external`): Ctrl+click stays there, also for
  overloads; it does not jump to another variant.
- Library routines (RTL, VCL, additional source folders) form pairs like your own: from a call to the declaration in
  the interface section, from there to the body in the implementation section and back, for overloads and methods
  such as `TStringList.Add` the matching variant. Without a body (`abstract`, interface) it stays, units without
  source have no target. "Go to implementation" (textDocument/definition) leads from a call straight to the body, to
  the start of its line as with DelphiLSP.
- `inherited;` without a name jumps, like `inherited Name`, to the method of the same name in the ancestor.
- Targets: across units, unit names in `uses` (start of the file), file names in `{$I …}` or `{$INCLUDE …}` (start of
  the included file; `{$R …}` does not jump), local variables and parameters, types, fields
  after expressions such as `List[i].X`, declarations in include files and in inactive branches (`{$IFDEF …}`),
  library units that dpcc loads just for this (also Office type libraries and WinRT). For units with the same name,
  the one of the own project counts.
- No target, no jump: units without source (known only from packages), units dpcc does not find, ambiguous
  overloads and `with` with an unknown type. The IDE then does not jump; dpcc names the reason in the Messages
  window (group dpcc), for example “unit X is only available as a package (no source)”, “unit X not found” or
  “"Name" could not be resolved”. If a name or unit is missing only because the index is still being built, it says
  “No jump: the index is still being built. Please click again in a moment.” instead; dpcc then neither waits nor
  jumps later. For other reasons the addition “The index is still being built.” appears while the index is being
  built. The same message does not appear several times in a row. Every jump without a target is also one line in
  `dpcc.log`.
- For Ctrl+click the position under the mouse counts, for “Find Declaration” the cursor.
- The IDE waits at most 250 ms for dpcc. If the answer comes later, dpcc jumps by itself, provided the same file is
  active, the cursor is still in the same identifier (the clicked one or the one it was in at the click) and the
  answer arrived no more than 10 seconds after the click.
- While dpcc is still starting, it remembers the jump (“dpcc is still starting” in the Messages window) and makes it
  as soon as it is ready, by the same rules.

The first time in each session, the Messages window says that dpcc is selected and what is missing then: Error Insight
(error marks in the editor) and the other DelphiLSP services. If you need them, select the Off mode (or DelphiLSP again
in the IDE options); dpcc is then off on OK in Delphi 13 if the IDE takes the provider from its “Code Insight Manager”
field, otherwise from the next start. In Delphi 12 the message only appears in the session in which dpcc sets a
formerly entered provider dpcc back to DelphiLSP; after that Error Insight and Ctrl+click come from DelphiLSP there,
in the Plugin and Server modes too.

### Helping out in Delphi 12

In Delphi 12 the IDE asks only DelphiLSP for Ctrl+click, in the Plugin and Server modes too; if DelphiLSP does not
know the target, the IDE does not jump. With “Ctrl+click: help out when the IDE does not jump” (dpcc page, IDE
section, on by default), dpcc asks its own language server in the background on a Ctrl+left click on a word and jumps
by itself if, 0.3 seconds after the mouse button is released, the IDE is still in the same file at the clicked
position. If the IDE has jumped, if the target is the clicked position itself, or if you clicked again or typed in the
meantime, dpcc does nothing; if the IDE exceptionally jumps only after dpcc, its jump counts. “Find Declaration”
(Alt+↑) stays with DelphiLSP. Each such click is one line in `dpcc.log` with its outcome (“Gehe zu Definition:
Nachhelfen: Sprung von dpcc: …”, “… IDE ist selbst gesprungen – nichts getan”, “… kein Ziel (…)” or “… verworfen:
…”; log lines are not translated).

## The list

Ctrl+Space opens the list at the cursor. The word before the cursor is taken as the start of what you are looking
for.

Layout of a row:

- on the left the kind as a word, dimmed (`procedure`, `function`, `type`, `property` …);
- the name in bold, the typed characters underlined;
- after it the signature, or a dimmed detail;
- on the right, dimmed, “+” and the name of the unit (for example “+ System.SysUtils”) if the unit is not yet in
  `uses`, and warnings as text, for example “deprecated” for deprecated declarations (`DisposeOf`, `StrLen` from
  `System.SysUtils`). For overloads, the one whose signature the row shows counts.

The footer shows the keys or a hint.

### Opening while typing

The setting “Open on typing from characters” (`completion.autoMinChars`, see [Settings](settings.md)) has the
default 0 = off: typing then never opens the list, as before this feature. If you want it, set e.g. 5. When you then
type a name without a dot before it, dpcc opens the list by itself as soon as the word before the cursor has this
many characters. With fewer characters dpcc does not ask the server at all: the list of all names in scope
would often have more than a thousand entries for a short start and take noticeable computing time.

- Ctrl+Space opens the list immediately as before, with any number of characters.
- While the list is open (also when opened with Ctrl+Space with fewer characters), each further character only
  filters; typing does not ask again.
- After “.” the threshold does not apply: the member list comes with the dot as before, as long as “Open
  automatically after the dot” is on (default). With the switch off, only Ctrl+Space opens the list after “.”; this
  takes effect after OK without a restart. The other triggers are unchanged (“[”, “(” after a name, “;” and Enter
  after an accepted constructor; in Delphi 12 without “[” and “;”, see
  [Interaction with DelphiLSP](#interaction-with-delphilsp)).
- Typing opens nothing in comments (including `{$…}`), strings, numbers and in the middle of a word. If the server
  finds nothing (for example in a comment spanning several lines), the list stays closed without a message.
- In `uses`, after `raise` and in attribute brackets the same threshold applies; as with Ctrl+Space, the server
  decides which list comes. It still offers units that are not yet in `uses` (“+ Unit”) only from 2 characters on.
- The fixed delay before opening (150 ms) applies here too: if you keep typing quickly, the list only comes in the
  pause, with the word typed up to then.
- If the typed word already is the name of the selected entry (for example `begin`), nothing is selected: Enter
  breaks the line instead of accepting the entry. An arrow key selects the entry.
- After Esc the list does not open by itself again in the same word.
- In the placeholders of a template (see [Placeholders](#placeholders)) and while the IDE list is open, typing opens
  nothing. In prefilled arguments it opens the list as anywhere else in the code (see
  [Prefill arguments](#prefill-arguments)).
- 0 turns opening while typing off.

### Keys in the open list

| Key | Effect |
|---|---|
| ↑ / ↓ | move the selection |
| Page Up / Page Down | move by page |
| Home / End | first / last entry |
| Enter or Tab | accept the selected entry |
| Esc | close the list |
| keep typing | filter the list |
| Backspace | loosen the filter; if the word is shorter than at the time of the request, dpcc asks again |
| “(”, “;”, “.” | accept if the selected entry is an unambiguous match; the character stays (commit characters, can be switched off) |
| Ctrl+D | pin or unpin the selected entry as a favorite |
| Ctrl+→ | filter the list by kind: methods, properties, fields/variables/constants, types, all again |
| Ctrl+← or Ctrl+Shift+→ | kind filter backwards |
| Space | only in set mode: check or uncheck a value |

The list also closes when the cursor leaves the word or the line, the editor loses focus, the IDE becomes inactive,
the editor scrolls or the view changes.

After closing with Esc, an automatic start in the same word does not open the list again. Ctrl+Space opens it and
lifts this block.

### Show more with Ctrl+Space

A second Ctrl+Space at the same position while the list is open shows more (stepped list):

- members that are not visible at that position (`private`, `protected` of a foreign class), dimmed and marked with
  their visibility, at the very end;
- identifiers from all units of the index from the first typed character or with none at all (otherwise from two);
- more entries before the list is cut;
- where a type is expected (after `:=`, as an argument), chains to the expected type.

What the exclusion list (`completion.exclude`) names stays out here as well.

**Chains to the expected type.** After `edtCity.Text := `, with a local variable `Customer: TCustomer` whose `Address`
has a field `City: string`, the list also offers `Customer.Address.City`, tagged “chain” and with the result type next
to it. The chains form a group of their own (“Chains to string”) after the entries that fit directly; shorter chains
come before longer ones, local variables before parameters before fields.

- A chain starts at a local variable, a parameter or a field or property of the own class, not at `Self`.
- It continues over readable fields, properties and functions without parameters, at most two dots deep.
- No index access, no calls with parameters, no functions with side effects (`Free`, `Clear`, `Execute` …) and no
  type twice in one chain (`Parent.Parent`).
- Library types (RTL, VCL) go only one step and only from local variables and parameters, only over fields and
  properties and not over those of `TObject`, `TPersistent` and `TComponent`. Fields of a form (mostly components)
  lead only into your own types.

The typed text filters over every link: `ci` finds `Customer.Address.City`; a link that starts with it comes before a
match in the middle of a name. Enter inserts the whole chain and replaces the typed text; a function at the end gets
no parentheses. Can be switched off with “Suggest chains for the expected type” (`completion.chainProposals`, see
[Settings](settings.md)).

The footer names the level: “Ctrl+Space: show more” or “All entries · Ctrl+Space: fewer”. A third Ctrl+Space shows
the usual list again. The open list stays until the answer has arrived. Typing on keeps the level; another position
or a closed list starts with the usual list. If the list stayed empty and the IDE list can be reached, the second
Ctrl+Space goes to the IDE as before (see [above](#ide-list-when-dpcc-finds-nothing)). Can be switched off with
“Pressing Ctrl+Space again shows more” (see [Settings](settings.md)).

### Visibility marks

Members of a class or record show their visibility as a small mark right before the name, modelled on Visual Studio:
a padlock for `private`, a key for `protected`; for `strict private` and `strict protected` the mark is filled.
`public` and `published` get no mark, so the usual list stays calm. The mark uses the colour of the kind column and so
follows the look (Intense in colour, Subtle and Plain muted). In the list with all entries (second Ctrl+Space), members
that are not accessible at that position show it in the warning colour (muted in Plain), with the visibility word on
the right: you can see why the entry cannot actually be reached. Screen readers announce the visibility as well
(“visibility protected” or “private, not accessible here”).

### Filtering and order

While you keep typing, dpcc filters the existing list itself, without a new request. Order of the matches:

1. exact name,
2. prefix; with the same prefix first what is valid as is (local, from used units, keywords of the position), then
   entries with “+ Unit”, only within these the same case (`pr` puts `Pred` before `printf` from a unit not yet
   used),
3. word starts (`TSL` finds `TStringList`),
4. substring,
5. subsequence.

Where a declaration starts (below a routine header, after the `;` of a declaration, after `implementation`), no
existing identifier is valid. A keyword of the position whose name starts with what you typed therefore comes before
all other matches there and is preselected: `v` selects `var`, `b` and `be` select `begin`. This does not apply
directly after `var`, `const` and `type`, where a name follows.

In a statement the same applies to the word that follows at the position: after a complete expression the word of
the statement head (`for item i` selects `in`, `case Kind o` selects `of`, `if x = 1 t` selects `then`) and the
operators (`an` selects `and`), directly after `then`, `do` and `else` the keyword `begin` (`b`). It then also comes
before the entries of the expected type. At the start of an ordinary statement a field or component whose name starts
with what you typed stays before `begin`. A keyword that matches only in the middle of the word gets no priority. A
keyword that starts a value of the expected type counts among the fitting entries: `if n` selects `not`, not
`Enabled`.

The server's answer, whose order other editors take over, follows the same rule in statements. In addition, names of
your own code there (local, parameter, field, own unit) come before names from other units with the same start (`Co`
brings the local `Count` before `Cos`), and from two characters on a keyword with the same case comes before names
that start like that only ignoring case (`tr` brings `try` before `Trim`).

Depending on the settings, in addition:

- **Favorites** come before all others if they match what you typed.
- **Frequently and recently chosen entries** get a bonus. A better match still stays in front.
- **Expected type**: Matching entries are at the top under the heading “Matches …”, the others below.
  It is recognized
  - in the argument of a call (type of the parameter), in an assignment (including `Result :=`), after `=` and
    `<>`, at the start of a `case` branch and in typed constants,
  - in conditions: after `if`, `while`, `until`, after `not`, `and`, `or` inside them and in the condition of an
    `if` expression, Boolean applies; matching are Boolean variables, fields, properties, functions and `True` and
    `False`. In `I := I and |`, `and` works on integers, so the type of `I` applies,
  - in `Exit(|)`: the return type of the function,
  - in sets and arrays: in `[|]` the element type of the expected set or array (assignment, argument, also open
    arrays such as `array of Integer`), in `X in [|` the type of `X`, in `X in |` a set of that type, in `A[|` the
    index type (enumeration, range, Integer, Integer for strings), for indexed properties the type of the
    parameter,
  - in `for I := 0 to |` the type of the loop variable, right of `+ - * div mod` and `< > <= >=` the type of the
    left operand (Double after `/`).

  Where the type is unclear, none applies and the list stays ungrouped: after a comparison before `and`
  (`if X = 1 and |`), for overloads with different types for a set or array in the argument, for Variant, default
  properties and after expressions such as `F(X)[`. In conditions dpcc offers no conversions.

  Directly after `:=` the values of the expected type are at the very top, even without a typed letter: for an
  enumeration its values, for Boolean `False` and `True` (with a letter the value that starts with it: `t` selects
  `True`). The target variable of the assignment stays in the list but comes after the other matching entries.
- **Inherited members**: Without a typed prefix, the class's own members come first, then one group “Inherited from
  …” per ancestor.
- **List mode**: Optionally, entries without a match stay visible while typing in member lists after “.”. If there
  is then no match at the top, nothing is selected; Enter belongs to the editor, an arrow key selects the first
  entry.

If you accept in the middle of a word, dpcc replaces the whole word.

### Width and height

- The number of visible rows is adjustable (5 to 20).
- You can drag the right edge with the mouse. A double-click at the bottom right restores the automatic width.
- Without a dragged width, the list grows with the widest entry. It does not shrink during a session, so that it
  does not jump while filtering.
- Truncated rows show the full text when the mouse rests on them for 600 ms.

### Documentation of the selected entry

Next to the list, a narrow area shows what the row of the selected entry does not already show:

- the full declaration, if the row is truncated or the declaration contains more (directives such as `overload` or
  `virtual`, `read`/`write` of a property, default values),
- the note on `deprecated`, `platform` or `experimental` including its text,
- the summary from the XMLDoc (`<summary>`) or the comment above the declaration, from the same source as the
  [tooltip](#hover),
- for overloads, their number and up to three further declarations.

If an entry has none of this (for example a field without a comment, a keyword), the area stays away. It appears
about 250 ms after an entry is selected; moving quickly through the list with the arrow keys triggers nothing. The
data comes from the dpcc language server in the background; the IDE never waits for it. While you keep moving, the area
stays in place and only changes its content. It sits to the right of the list, to the left if there is no room, never
beyond the screen edge; width and lines are limited, long documentation ends with “…” (the tooltip shows all of it).
It never takes the focus, the keys of the list stay the same, and it closes with the list. Colors and level as the
other windows ([Popup appearance](settings.md#popup-appearance)). Switch it off with “Show documentation of the
selected entry next to the list” ([Settings](settings.md#completion)). Applies in the Plugin and Server modes.

### Hints in the list

| Display | Meaning |
|---|---|
| “No matches for “…”” | Nothing matches. Only Esc belongs to the list; arrow keys and Enter go to the editor. |
| “No suggestions here” | There is nothing to offer at this position. |
| Footer “Press Ctrl+Space again for the IDE list” | The list after Ctrl+Space is empty; a second Ctrl+Space at the same position opens the IDE list (see [above](#ide-list-when-dpcc-finds-nothing)). |
| “limited (index is being built)” | The index is not finished yet; the list may be incomplete. |
| Bar “Results may be incomplete · syntax error in line n” | There is a syntax error before the cursor in the current routine or class. |
| Bar “Context unclear · syntax error in line n” | as above, and there are no entries. |

### Preview

The preview of the selected entry in the editor (the missing part of the name in italics and dimmed after the
cursor) no longer exists; it was most recently switched off permanently (see
[Settings](settings.md#fixed-values)).

## What the list offers

What appears depends on the position. The server checks the cases in a fixed order; the first matching one answers.

| Position | Offer |
|---|---|
| after `Expression.` | members of the type including inherited ones; for units their interface symbols, followed by the units from `uses` that start with this name (`System.` → `SysUtils`, `Classes` …; not if an identifier of the same name hides the unit) |
| after `Expression.` with a known type | in addition postfix templates (see below), once the start of their abbreviation is typed |
| otherwise | all visible names: local, own class, own unit, units from `uses`; also the units themselves (the own unit and those from `uses`, `System.SysUtils` as one entry) as an entry point for `Unit.`, also from a later name part (`SysU` → `System.SysUtils`), not at type positions |
| from one typed character on (never after “.”) | also keywords depending on the position (`begin`, `if`, `procedure` …): in statements also `procedure` and `function` for anonymous methods, `goto` and `asm` only at the start of a statement; right after a routine header the directives valid there (in a class body `virtual`, `override`, `overload`, `stdcall` …, outside types `external`, `inline` …, in the implementation section also `forward`); in a property declaration only `read`, `write`, `default`, `stored`, `index`, `implements`, `nodefault`; in a class header (`TFoo = class |`) `sealed` and `abstract`; at these three positions only these words, no names and no entries with “+ Unit” (after `read` or `write` the fields and methods come as before); can be turned off with “Show reserved words in the list” (`completion.keywords`, takes effect after OK without a restart from the next list on) |
| from two typed characters on | also symbols from units that are not yet in `uses`, with “+” and the name of the unit; project units before libraries |
| in the `uses` section | known units in groups: Project, RTL/VCL, Third party; in the implementation section without the units of the interface section, in the interface section with a hint if a unit is in the implementation section; never `System` and `SysInit`; tag “Circular reference”; also units that exist only as `.dcu` in the search and library paths (“.dcu” on the right; group by folder; no circular reference check) |
| after `inherited ` | methods of the ancestors; the method with the same name first, with arguments from the own parameters |
| after `class(`, `is`, `as`, after `:` in declarations | types only |
| after `<` of a generic type | type arguments, filtered by the constraints |
| in `[…]` before a declaration | attribute classes, without the `Attribute` suffix |
| after `raise ` and `on E: ` | exception classes; after `on E:` first those that the try block can raise according to XMLDoc |
| comparison, `case` branch, assignment with an enumeration type | values of the enumeration first; at the start of a further `case` branch only the missing ones, in declaration order |
| in a set constructor `[…]` | set mode (see below) |
| on an empty line of a class with an interface | missing methods of the interface to check |
| in a class declaration after `procedure `, `function `, `constructor ` or `destructor ` | overridable methods of this kind; after `destructor ` the virtual `Destroy` (body with `inherited;`), after `constructor ` the virtual constructors (body with `inherited Create(AOwner);`), with a typed prefix only matching names, those starting with it first |
| in the implementation section after `procedure TClass.` (also `function`, `constructor`, `destructor`, `class procedure` …, `class operator`) | the methods of the class from this file that match the keyword: first those not yet implemented in declaration order, then those already implemented; accepting inserts the whole header as declared (`Button1Click(Sender: TObject);`, without default values and directives, on one line) if nothing follows the word on the line, otherwise only the name; also for records, not for generic classes |
| inside the parentheses of a record constant or an initialized variable of a record type (`Origin: TPoint = (`), after `(` or `;` | only the fields of the record type that are still missing in these parentheses, in declaration order; no variables, types, routines or keywords; accepting inserts `Field: `, before an existing `:` only the name; if all fields are assigned, the list stays empty; when nested (record in a record, `array[…] of` record) the fields of the type of the innermost parentheses apply; with a variant part the fields of the other branches are dropped as soon as a field of one branch is assigned; the list comes with Ctrl+Space or while typing the name, `(`, `;` and Enter do not open it here by themselves; not for generic record types, `object` types, fields with an anonymous record type and dynamic arrays |
| inside such parentheses after `Field: ` | all visible names, those matching the type of the field first: the values of the enumeration, for `Boolean` `False` and `True`, in `[…]` of a set field the elements; not types only as otherwise after `:` in declarations |
| after `property … read` / `write` | matching fields and methods, the one belonging to the property (`FName`, `GetName` or `SetName`) first and preselected; behind them the offers to create a field or access method; if nothing matches, such an offer comes first and is preselected |
| after `Object.Event := ` | matching methods, the one named after object and event first (`btnOkClick`, for the form itself `FormClick`), the others in declaration order; then `nil` (preselected for `ni`) and finally “New method …”, named as Delphi does: `btnOkClick` for a component, `FormClick`, `DataModuleCreate` or `FrameResize` for the form, data module or frame itself (also after `Self.`); if the name is taken, with a counter (`btnOkClick2`) |
| where a method reference type is expected | skeleton of an anonymous method with a matching signature |
| at the name position of a declaration | name suggestions |
| after `{$`, `{$IFDEF ` etc. | compiler directives and conditional symbols |
| after `{$I ` or `{$INCLUDE ` | names of the `.inc` files in the folder of the file (or in the typed subfolder) and in the folders of the include files the unit already includes |
| after `{$R ` or `{$RESOURCE ` | `*.dfm` and `*.res` (in programs and packages `*.res` first), then the `.res` files in the folder of the file or in the typed subfolder |
| after `{$L ` or `{$LINK ` | the `.obj` files in the folder of the file or in the typed subfolder |
| directly after `%` in the format text of `Format`, `Exception.CreateFmt`, `ShowMessageFmt`, `AppendFormat` etc. | placeholders with a short description, those fitting the type of the next argument first |
| in any other string | nothing |
| in a `///` comment whose parameters no longer match | “Synchronize parameters” |
| in a `///` comment after `<` and `</`, in `name="…"` and `cref="…"` | XMLDoc tags, parameter names and references (see below) |
| in the unit of a form | components of the form like ordinary fields of the class, marked “form …”: at the top only when their name starts with what you typed, never ahead of keywords, values of the expected type or exception classes; from two letters on also by their type (“button” finds `btnSave: TButton`), then behind the name matches |
| `Sender.` in an event handler | members of the common type of the components to which the method is assigned in the form |
| in `FieldByName('…')`, `FindField('…')`, `ParamByName('…')`, `FindParam('…')` (also after `.Fields` or `.Params`) | field or parameter names of the dataset, also from SQL in the source code of the routine; with `select *` and `completion.schemaFiles` also the columns of the tables from `FROM`/`JOIN`, detail e.g. “Column of CUSTOMER: VARCHAR(40)” (see [FieldByName and forms](#fieldbyname-and-forms)) |
| after `FieldByName('…').`, `FindField('…').`, `ParamByName('…').`, `FindParam('…').` | members of the field or parameter; the `As…` property for the field kind preselected (see [FieldByName and forms](#fieldbyname-and-forms)) |
| in `DS.FieldValues['…']`, the short form `DS['…']` and `DS.ParamValues['…']`, if `DS` is a dataset of the form | field or parameter names of the dataset; for the short form only with Ctrl+Space |
| in the first argument of `DS.Locate('…', …)`, in the first and third of `DS.Lookup('…', …, '…')` | field names; in lists with “;” only for the piece at the cursor, without those already named |
| right of `X.DataField :=`, `X.IndexFieldNames :=`, `X.MasterFields :=`, `X.KeyFields :=`, `X.LookupKeyFields :=`, `X.LookupResultField :=`, `X.KeyField :=`, `X.ListField :=` | field names of the dataset the chain in the form file leads to (see [FieldByName and forms](#fieldbyname-and-forms)) |
| in `FindComponent('…')` or `FindChildControl('…')` | components of the form or its direct controls |
| in the name argument of your own helper routines from `completion.fieldNameRoutines` | field or parameter names of the dataset |
| name declared in several units | the variant that the compiler chooses first, with “active”, the others with their unit |

### Expressions before the dot

After the dot the list knows the type not only for chains of names (`List.Items.`) but also after expressions:

- index and default property: `List[i].`, `Items[0].`, `FArray[0].`, also with `array of T`, static arrays and
  fields or local variables of an anonymous array type
- parentheses, typecast and `as`: `(Sender as TButton).`, `TButton(Sender).`
- pointers: `P^.`, and `P.` for a pointer to a record
- literals: `'abc'.`, `42.` (members of the helpers of `string` and `Integer`)
- calls: `Foo(1).` with the matching overload, calls through procedural types and `reference to` (`FOnGet(1).`),
  generic routines without type arguments (`Max(A, B).`, `T` from the arguments)
- nested types as the type of a member: `Dict.Values.`, `List.GetEnumerator.Current.`

Inline variables without a type get the type of their expression also for operators (`var S := A + IntToStr(1);`
is a `string`, `I / 2` an `Extended`, comparisons and `not` a `Boolean`), for `class operator` of records, for `@X`
(pointer to the type of `X`), `P^`, set constructors and anonymous methods. The variable of a `for … in` loop
without a type has the element type: the element of an array, `Char` for a `string`, otherwise
`GetEnumerator.Current`.

After a type name (`TFoo.`) the list only shows what can be called through the type: class methods, constructors,
`class var`, `class property`, constants, nested types and the values of an enumeration. After `TFoo.Create.`,
`TFoo(X).` and `Self.` all members appear.

### “+ Unit”

If an identifier is in a unit that is not yet in `uses`, the row shows “+” and the name of that unit on the right,
for example “+ System.SysUtils” for `FreeAndNil`. So “+ Unit” is not a fixed text; in this documentation “Unit”
stands for the name. When accepting, dpcc adds the unit to `uses` (setting “Add the unit to uses automatically”).
The name and the `uses` entry are a single undo step. If the setting is off, the entries remain and dpcc inserts only
the name.

If the unit is only in the `uses` of the implementation section and the identifier is needed in the interface section
(for example as the type of a field), it does not apply there; the entry comes with “+ Unit” as well. Accepting moves
the unit up: it goes into the `uses` of the interface section and is removed from the one of the implementation
section, together with its comma; if it was the only one there, with the whole clause (a unit in both does not
compile). Below, for example, `uses System.SysUtils, System.Classes;` becomes `uses System.SysUtils;`. If that clause
contains directives (`{$IFDEF}`) or `//` comments, it stays untouched; the server's detail then says “in
implementation uses”, and the unit has to be removed there by hand. RAD Studio does not get such entries from
`dpcc.LspServer.exe` (there only entries with exactly one `uses` entry).

“+ Unit” also offers values of enumerations (for example `fsBold` from `Vcl.Graphics`). Generic types show their type
parameters (`TList<T>`); only the name is inserted. If a `<` already follows the word, they come before types of the
same name without type parameters, otherwise after them. See [Index and cache](index-cache.md#content-per-declaration).

In the Server mode the same applies: the list and accepting are those of dpcc. How `dpcc.LspServer.exe` sends the
`uses` entry to other clients is described under [LSP server](lsp-server.md#form-of-the-answers-for-rad-studio).

### Exclusion list

Units and symbols that dpcc should never suggest and never add to `uses` go into the field “Never suggest and never
add to uses” on the “dpcc” page (key `completion.exclude`, see [Settings](settings.md#when-accepting)), patterns
separated by “;”:

```
Winapi.*; Vcl.Imaging.pngimage; System.SysUtils.StrToIntDef; *.TFoo
```

- Every pattern applies to the full unit name including its namespace. `*` stands for any number of characters, dots
  included; `Winapi.*` matches all units under `Winapi`, but not a unit named `Winapi`. A name without a dot is a unit
  without a namespace (`Windows`).
- If a name without `*` follows the last dot, the pattern also applies to a symbol: the unit before, the name after.
  `System.SysUtils.StrToIntDef` hides only this function, `*.TFoo` hides the type `TFoo` from any unit.
- Case does not matter, nor do spaces around the patterns.

The list only affects suggestions that would need a new `uses` entry: “+ Unit” entries, variants of the same name from
units not used, helper members of such units and type conversions that pull in a unit. Such entries are left out, and
dpcc never adds the unit by itself. In the `uses` clause, excluded units are left out as well. If the unit is already
in `uses`, everything stays as before, also in the `uses` clause of the interface section if it is in the
implementation section (then with the hint to it).
Members after “.” are never affected. Empty (default): as without a list. The language server filters by itself;
Plugin, Server and `dpcc.LspServer.exe` behave alike.

### FieldByName and forms

For this, dpcc reads the form file (DFM) of the unit. For open forms it takes the current state from the designer,
even unsaved; changes in the designer go to the server after 500 ms. Converting to text and sending run in the
background; an unchanged form is not converted at all.

Sources for field names, in this order:

1. persistent fields of the dataset,
2. columns of the SQL statement: from the source code of the routine (see below), otherwise from `SQL.Strings` or
   `CommandText` (aliases apply; with `*` columns only through schema files, see below),
3. for `ParamByName`: the `:placeholders` of the statement and the entries of the Params collection.

SQL in the source code counts as well: if the same routine assigns a text to the dataset before the cursor
(`Q.SQL.Text := '…'`, `Q.SQL.Add('…')` in order, `Q.SQL.Clear` starts over, `Q.CommandText := '…'`, with FireDAC
`Q.Open('select …')` and `Q.ExecSQL('…')`), dpcc takes columns and `:placeholders` from the last of these
assignments. This text takes precedence over the SQL from the form file, because it replaces it at run time;
persistent fields stay the first source. This way datasets created at run time (`Q := TFDQuery.Create(nil)`) get
names too. The entry shows the origin as it does for SQL from the form file.

- Literals spread over several lines with `+`, `#13#10` or `sLineBreak` are joined; simple string constants of the
  unit are inserted.
- Any other piece (variable, `Format(…)`, function call) is unknown and shows as “…” in the origin. Columns are then
  offered only if the column list up to `from` consists entirely of literals; placeholders count from the known
  pieces. When in doubt, dpcc shows no names rather than wrong ones.
- dpcc reads only the routine itself, not across calls, and only up to 100,000 characters before the cursor. With
  branches, the assignment that comes last in the text applies.
- `with Q do`: in the body of a `with` whose only target is `Q`, `FieldByName('…')` without a dataset in front (also
  `Fields.FieldByName`, `Params.ParamByName`, `FindField`, `FindParam`) applies to `Q`, and `SQL.Text := …`,
  `SQL.Add`, `SQL.Clear`, `CommandText`, `Open('…')` without `Q.` count as assignments to `Q`. The innermost `with`
  counts. If it names several targets (`with Q, Q2 do`) or its target is not a name (`with TFDQuery(X) do`), dpcc
  shows nothing; an assignment in such a `with` or in an inner `with` with another target makes the SQL text unknown. If
  a dot precedes the call, also at the end of the previous line and across comments (`X := qryB. // field` and below it
  `FieldByName('`, likewise `{ … }` and `(* … *)`), the call belongs to that chain and not to the target of the `with`;
  dpcc then shows no names of `Q`.

Without a form file containing the dataset and without SQL in the source code there are no names. For datasets of
other data modules (`DM.qryOrders`), dpcc looks up the global variable in the index and reads the form file of its
unit.

**Schema from files.** When the dataset's SQL statement contains a star (`select * from CUSTOMER`,
`select c.*, o.NO from CUSTOMER c join ORDERS o …`), dpcc does not know the columns at first. With the setting
`completion.schemaFiles` in `%APPDATA%\dpcc\settings.json` (see [Settings](settings.md#fixed-values)) you name SQL
scripts containing `CREATE TABLE`; dpcc reads them without a database connection and then suggests the columns of the
tables from `FROM` or `JOIN` – at the position of the star, for several tables in their order. The entry shows where
it comes from, e.g. “Column of CUSTOMER: VARCHAR(40)”. dpcc reads `CREATE TABLE [IF NOT EXISTS] [schema.]name (…)`,
`ALTER TABLE name ADD [COLUMN] …` and `CREATE VIEW name (columns) AS …` (only with a column list) in the dialects of
Firebird/InterBase, SQL Server, MySQL/MariaDB, PostgreSQL, SQLite and Oracle; constraints, indexes and anything it
does not understand are skipped. If a table of the star is not in the schema (including a subquery), nothing changes:
no columns from the star, but the explicitly named columns stay. Persistent fields of the form file remain the first
source. dpcc loads the files in the background when they are first needed and afterwards only changed ones
(modification time, size); until then it behaves as without the setting. Limits: 4 MB per file, 200 files, 3 seconds
per load. A folder `**` (once per pattern) stands for the folder before it and all subfolders (`"db/**/*.sql"`); at
most 2000 folders down to depth 16, without hidden folders (name starting with “.”), `__history` and `__recovery`.
Searching for the files, `**` included, takes at most half of the 3 seconds; dpcc reads what it has found by then.
With `**`, dpcc searches level by level and always starts with the folder before `**`; with more than 200 matches,
the ones found first are kept.

```json
{
  "completion": {
    "schemaFiles": ["db/schema/*.sql", "C:/Data/Company/customers.sql"]
  }
}
```

The same names come at further places, with Ctrl+Space and (Delphi 13) after typing “'”:

- `DS.FieldValues['…']` and the short form `DS['…']` (field names), `DS.ParamValues['…']` (parameter names) and
  `FindParam('…')` or `Params.FindParam('…')`. The short form only applies if `DS` is a dataset of the form; in other
  strings with `[` dpcc offers nothing. With the short form, “'” does not open the list by itself, because at that
  point the plugin does not know whether `DS` is a dataset (and not, say, `Dict['…']`); Ctrl+Space is enough there.
- `DS.Locate('…', …)` in the first argument, `DS.Lookup('…', …, '…')` in the first and third. Both take lists with
  “;” (`'Country;City'`): after each “;” the list comes again, an entry replaces only the piece between the “;”, and
  fields already named are left out.
- Assignments to properties of a named object. dpcc follows the chain in the form file:

  | Assignment | Fields of |
  |---|---|
  | `X.DataField := '…'` | `X.DataSource` → `DataSet` |
  | `X.KeyField := '…'`, `X.ListField := '…'` (list) | `X.ListSource` → `DataSet` (lookup controls) |
  | `X.IndexFieldNames := '…'` (list) | `X` itself |
  | `X.MasterFields := '…'` (list) | `X.MasterSource` → `DataSet` (master dataset) |
  | `X.KeyFields := '…'` (list) | the dataset the persistent field `X` belongs to |
  | `X.LookupKeyFields := '…'` (list), `X.LookupResultField := '…'` | `X.LookupDataSet` |

  If a link of the chain is not in the form file (for example `DataSource` set only at run time), no names come.
  References to another data module (`DataSet = DM.qryOrders`) are resolved through the index, as with
  `DM.qryOrders`.
- `FindComponent('…')`: the components of the form that owns the place (without an object or with `Self` the own one,
  `frmMain.FindComponent` the form `frmMain`), without the contents of embedded frames. `FindChildControl('…')`: the
  direct controls of `X` or of the form; non-visual components are left out.
- Stored procedures (`TFDStoredProc`, `TADOStoredProc`, `TSQLStoredProc`): `ParamByName` brings the entries of the
  Params collection from the form file.
- Your own helper routines such as `GetStr(DS, 'Name')` or `DS.Str('Name')` are set in
  `%APPDATA%\dpcc\settings.json` (not on the dpcc page):

      "completion": {
        "fieldNameRoutines": [
          { "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 },
          { "name": "TDataSetHelper.Str", "nameIndex": 0 },
          { "name": "SetParam", "nameIndex": 1, "dataSetIndex": 0, "kind": "param" }
        ]
      }

  `name` is the name of the routine (with a dot a method; the call is recognized by the last part), `nameIndex` the
  argument holding the name (from 0), `dataSetIndex` the argument holding the dataset (from 0; without it: the object
  before the dot), `kind` `"field"` (default) or `"param"`. dpcc skips invalid entries without a message. Default:
  empty.

After the call, i.e. at `qryOrders.FieldByName('Preis').`, dpcc preselects the `As…` property that matches the field
kind. The field kind comes from the persistent field in the form file (`TCurrencyField` → `AsCurrency`), for
`ParamByName` and `FindParam` from `DataType` of the Params collection (`ftInteger` → `AsInteger`). This also
applies to `FindField`, `Fields.FieldByName` and datasets of other data modules; the name in the literal is compared
case-insensitively. The entry's detail names the reason, e.g. “Feld Preis: TCurrencyField” (this text is German in
every language).

| Field kind | preselected |
| --- | --- |
| `TStringField`, `TWideStringField`, `TMemoField`, `TWideMemoField` | `AsString` |
| `TIntegerField`, `TSmallintField`, `TWordField`, `TShortintField`, `TByteField`, `TAutoIncField` | `AsInteger` |
| `TLargeintField` / `TLongWordField` | `AsLargeInt` / `AsLongWord` |
| `TFloatField` / `TSingleField` / `TExtendedField` | `AsFloat` / `AsSingle` / `AsExtended` |
| `TCurrencyField`, `TBCDField` / `TFMTBCDField` | `AsCurrency` / `AsBCD` |
| `TDateField`, `TTimeField`, `TDateTimeField` / `TSQLTimeStampField` | `AsDateTime` / `AsSQLTimeStamp` |
| `TBooleanField` | `AsBoolean` |
| `TBlobField`, `TGraphicField`, `TBytesField`, `TVarBytesField` | `AsBytes` |
| `TGuidField` / `TVariantField` | `AsGuid` / `AsVariant` |

For parameters the properties of `TParam` apply: `ftBCD` → `AsBCD`, `ftFMTBcd` → `AsFMTBCD`, `ftDate` → `AsDate`,
`ftTime` → `AsTime`, `ftSmallint` → `AsSmallInt`, `ftMemo` → `AsMemo`, `ftBlob` → `AsBlob`; the others as above. If
the property is not in the list, dpcc takes the substitute (`AsSingle` missing → `AsFloat`, `AsDate` missing →
`AsDateTime`) or leaves the list as it is.

Columns from the schema files get their field kind from the type text: character types → `AsString`, integer types →
`AsInteger` or `AsLargeInt`, `DATE`/`TIME`/`TIMESTAMP` → `AsDateTime`, `BOOLEAN`/`BIT` → `AsBoolean`,
`FLOAT`/`DOUBLE`/`REAL` → `AsFloat`, `NUMERIC`/`DECIMAL` → `AsCurrency` with at most 4 decimal places, otherwise
`AsFloat`; for unknown types dpcc preselects nothing. This also applies to SQL in the source code of the routine.

If the place expects a type (`I := qryOrders.FieldByName('Preis').`), the entries matching it stay first; the
property for the field kind follows directly after them and is not preselected. If it matches itself, it comes first
among the matching ones.

dpcc knows the field kind only from persistent fields, from the Params collection and from the type of a column in the
schema files. If the name is otherwise only a column of the SQL statement, or a variable, a constant or a compound
expression stands instead of the literal, the list stays unchanged.

The hover over the name in the string shows where a name from the form file comes from (see
[Form values](#form-values)).

### Placeholders and file names

Directly after `%` in the first string argument of a format routine, the list offers placeholders (`%s`, `%d`,
`%.2f`, `%f`, `%n`, `%m`, `%x`, `%u`, `%g`, `%e`, `%p`, `%-10s`, `%0:s`, `%%`). The spot is recognized by the
routine and the parameter, not by the string: `Format`, `FmtStr`, `FormatBuf`, `StrFmt`, `StrLFmt`, `WideFormat`,
`WideFmtStr`, `Exception.CreateFmt`, `CreateFmtHelp`, `TStringBuilder.AppendFormat`, `ShowMessageFmt`,
`String.Format` and the format routines from the project settings. `FormatFloat` is not one of them. If the argument
list `[…]` is already there and the type of the matching argument is known, the fitting placeholders come first, for
`Currency` `%m`.

The list comes with Ctrl+Space; in Delphi 13 typing `%` at such a spot opens it as well. In other strings dpcc
offers nothing.

After `{$R `, `{$I ` and `{$L ` (also in the long form), the list shows the matching files relative to the unit. The
server reads the folders, not the IDE; at most 1000 files per folder count.

### XMLDoc comments

In a `///` line the list offers only what fits the XMLDoc; in plain comments (`//`, `{ }`, `(* *)`) it stays empty
as before.

- **After `<`:** the tags `summary`, `param`, `returns`, `remarks`, `exception`, `typeparam`, `value`, `see`,
  `seealso`, `paramref`, `c`, `code`, `para`, `example`, `typeparamref` and `inheritdoc`. Accepting inserts the pair
  with the cursor in between (`<summary>|</summary>`, `<param name="|"></param>`, `<see cref="|"/>`). The parameters
  of the following declaration that are not documented yet come first as ready-made entries such as
  `param name="ACustomer"`; tags that occur only once and are already in the block (`summary`, `returns`, `remarks`,
  `value`, `inheritdoc`) move to the end, as does `returns` above a procedure. Where it applies, “Synchronize
  parameters” stays the first entry.
- **After `</`:** the open tag, innermost first.
- **In `name="…"`** of `param` and `paramref`: the parameters of the declaration, for `param` the undocumented ones
  first; for `typeparam` and `typeparamref` the type parameters.
- **In `cref="…"`:** the ordinary list of names, without the “+ Unit” addition and without parentheses; after a dot
  the members. For `exception` the exception classes come first.

The list opens by itself after `<` and after the `"` following `name=` or `cref=`, otherwise with Ctrl+Space or
while typing the name.

### Postfix templates

After `Expression.`, the list offers, after the members, abbreviations that transform the expression. Directly after
the dot only the members appear; a template appears once the start of its abbreviation is typed (`sl.tr` → `tryf`) and
stands behind the members that match equally well (`sl.fr`: first `Free`, then `free`). Only what fits the type is
offered. Statements are offered only if the expression starts the line. Can be switched off with
`completion.postfixTemplates`.

| Abbreviation | Result | Type |
|---|---|---|
| `for`, `forin` | `for var Item in List do` | enumerable |
| `tryf` | `try … finally Obj.Free; end;` | class |
| `ifa`, `notnil` | `if Assigned(X) then` | class, interface, pointer |
| `nil` | `if not Assigned(X) then` | class, interface, pointer |
| `not` | `not B` | Boolean |
| `if` | `if B then` | Boolean |
| `fmt` | `Format(S, [])` | string |
| `free` | `FreeAndNil(Obj);` | class |
| `try` | `var Foo := TFoo.Create; try … finally Foo.Free; end;` | constructor call |
| `var` | `var Name := X;` | known type |
| `exit` | `Exit(X);` | in a function |

### IDE code templates

The list also shows the IDE's code templates (live templates such as `for`, `try..finally`, `case`,
including your own). They are offered only after a typed character and only where their context fits:

| Context of the template | Position |
|---|---|
| statement (`methodbody`) | at the start of a statement in a body |
| type declaration (`typedecl`, e.g. `class`) | in the type section at the start of a declaration |
| member (`memberdecl`) | in the class body at the start of a member |
| declaration (`decl`, `methoddecl`) | in the declaration part at the start of a declaration |

Templates without a context (comments, XMLDoc, `region`, `todo`, `prop` …) are not offered by dpcc. Never after “.”,
in the middle of expressions, in `uses`, in comments or strings.

- The list shows the kind “template”, the name in bold and the template's description dimmed after it. The
  documentation next to the list shows its code in short form.
- Order for the same start of the name: after keywords and symbols that apply without further action, before entries
  with “+ Unit”. An exact name match (e.g. `forb`) is on top. If a template has the name of a keyword (`for`, `try`,
  `if`, `case`), both appear, the keyword first.
- Enter, Tab or double-click inserts the template through the IDE: its points and scripts (e.g. declare a variable,
  fill in `case` branches) work as in the IDE, Tab jumps between the points. The IDE's own template completion does
  not fire in addition. If the IDE cannot insert a template, dpcc inserts its code with its own
  [placeholders](#placeholders) (points as placeholders, `|end|` as the end position, without scripts).
- Can be turned off with “Show the IDE's code templates in the list” (takes effect after OK without a restart, see
  [Settings](settings.md#completion)). dpcc does not change the template options in the IDE's Code Insight dialog.

## Placeholders

Some entries insert text with placeholders, for example postfix templates or the skeleton of an anonymous method.
dpcc handles the placeholders itself:

| Key | Effect |
|---|---|
| typing | replaces the default of the current placeholder |
| Tab | next placeholder; after the last one, to the end position |
| Shift+Tab | previous placeholder |
| Enter | finish and jump to the end position |
| Esc | finish in place |

The current placeholder has a solid frame, linked ones a dashed frame, the others a dotted frame. After the line,
“Placeholder 1 / 3 · Tab next · Esc done” is shown. dpcc keeps linked placeholders with the same number in sync. A
change outside or a change of view ends the mode.

Ending the mode does not change the text: Tab after the last placeholder and Enter only move the cursor to the end
position, Esc leaves it where it is. Ctrl+Z undoes the insertion and what was typed in the IDE's own undo steps.

### Prefill arguments

If “Prefill arguments on accept” is on (default off, see [Settings](settings.md#when-accepting)), accepting a routine
with parameters puts a placeholder for each parameter between the added parentheses, for example
`Save(Customer, Index)`:

- The prefill is a matching local variable, otherwise the name of the parameter. For `var` and `out` parameters dpcc
  only takes a variable of the same type.
- If the placeholder holds the name of the parameter and that name does not denote anything at that place yet, dpcc
  opens the list at the selected placeholder; the top entry is “Create var Year: Word”. Only accepting it creates the
  variable in the var section of the routine; the placeholder mode stays, Tab moves on. The next name of the same
  type goes into the same line: `Year: Word;` becomes `Year, Month: Word;`. Esc closes the list without a
  declaration. Insertion point and limits as in
  [Declare a local variable from an assignment](#declare-a-local-variable-from-an-assignment); not for open arrays,
  untyped parameters and overloads, and not if the type would first need a uses entry at that place. Ctrl+Space also
  shows the entry at an argument that is named exactly like the parameter. Can be switched off with the registry
  value `DeclareLocal`.
- Directly below it comes “Create const Year = 0”: this entry creates the name as a constant in the const section of
  the routine, each further one on its own line. The value is a neutral starting value that you fill in afterwards:
  `0` for integers, `0.0` for floating-point and date types, `''` for strings, `#0` for characters, `False` for
  Boolean. For other types and for `var` and `out` parameters there is only the var entry.
- Parameters with a default value are left out.
- Only for routines without overloads; otherwise it stays at `Name()` with the cursor between the parentheses. The
  same applies if you have typed on before the placeholders arrive.
- The first placeholder is selected, the parameter hint is open and shows its parameter. Tab and Shift+Tab jump
  between the arguments, the parameter hint follows. Enter jumps behind the closing parenthesis.
- Unlike in templates, typing and “.” in a placeholder open the list as anywhere else in the code (see
  [Opening while typing](#opening-while-typing)), Ctrl+Space anyway. While the list is open, Enter, Tab, Esc and the
  arrow keys belong to it; only without the list does Tab jump to the next placeholder.
- Accepting from the list puts the entry into the placeholder and the mode goes on. A routine only gets its
  parentheses there, no further placeholders. If accepting also changes something outside the placeholder (for
  example a unit in `uses`), the mode ends; the text stays.
- One Esc ends the parameter hint and the placeholder mode together; the text stays as it is. If the list is open,
  the first Esc only closes the list.
- Ending the mode (Esc, Enter or Tab after the last placeholder) does not change the text. Ctrl+Z undoes the name,
  the parentheses and the arguments in the IDE's own undo steps.
- Applies in the Plugin and Server modes.

## Set mode

In a set constructor (`Anchors := [akLeft, |`), the list shows all values of the element type with check boxes.
Values that are already in the brackets are checked. The heading reads, for example, “TAnchors · set of
TAnchorKind”.

| Key | Effect |
|---|---|
| Space | check or uncheck the selected value |
| Enter or Tab after Space was pressed in this list | rewrite the whole bracket: exactly the checked values in declaration order, `[]` if none is checked; with `{$SCOPEDENUMS ON}` with a type prefix |
| Enter or Tab without Space having been pressed in this list | also check the selected value and rewrite the bracket as above: the existing values plus the selected one |
| Esc | discard |

The footer shows “Space selects · Enter inserts · Esc discards” and the number of selected values.

The same list is used for “Implement interface”: missing methods, all checked; Enter inserts the checked ones.

## Filter by kind

Ctrl+→ in the open list shows only one kind of entries; each further Ctrl+→ moves on in a cycle:
All → Methods → Properties → Fields, variables, constants → Types → All. Ctrl+← or Ctrl+Shift+→ goes backwards.

- Methods are functions, procedures, constructors and destructors; properties include events; fields, variables and
  constants include parameters and enumeration values; types are types, classes, interfaces, records, enumerations
  and attributes.
- Keywords, templates, postfix templates and entries that create code (“New method …”, declarations of an unknown
  name) appear under “All” only.
- A group without matches is skipped. If no group has matches, the list stays as it is.
- The footer names the active filter, for example “Methods (12) · Ctrl+→ next”. Without a filter it stays as before.
- The selection jumps to the first entry of the group.
- Typing filters within the group as usual. If no entry of the group matches what you typed, the list shows all
  matches; once one matches again (for example after Backspace), the filter applies again.
- Pressing Ctrl+Space again (show more) keeps the filter.
- Closing the list returns to “All”. While the list is closed, the keys belong to the editor.
- In set mode and in “Implement interface” the keys have no effect.
- Can be turned off with “Filter the list by kind” on the options page (see [Settings](settings.md)); then Ctrl+→ and
  Ctrl+← belong to the editor even while the list is open.

## Favorites

Ctrl+D in the open list pins or unpins the selected entry. This is always on (see
[Settings](settings.md#fixed-values)).

- A favorite applies to a pair of type and member. The type is the declaring class, at unit level the unit. A
  favorite `TDataSet.Open` therefore applies to every dataset.
- At most 5 favorites per type. Another one does not replace any; the footer reports “Already 5 favorites for …”.
- Pinned entries are at the top if they match what you typed.
- dpcc saves immediately to `%APPDATA%\dpcc\favorites.json`.
- There is no longer a list of favorites on the options page; to unpin, press Ctrl+D on the entry.

## Accepting

What happens when accepting is mostly configurable (section “When accepting”, see
[Settings](settings.md#when-accepting)):

- **Parentheses**: For routines with parameters, dpcc adds the parentheses, puts the cursor between them and opens
  the parameter hint. Without parameters (`Clear`) or if a “(” already follows, dpcc adds no parentheses and does not
  open the parameter hint. If you type a “)” directly before the automatically
  inserted closing parenthesis, dpcc skips the automatic one instead of producing “))”.
- **Case**: `showmessage` becomes `ShowMessage` (always on).
- **Unit in uses**: see “+ Unit”.
- **Commit characters**: “(”, “;” and “.” accept.
- **Inside a word**: If part of the identifier is still right of the cursor, dpcc replaces it only if the chosen
  entry ends with it (case does not matter): `Fo|Bar` and `FooBar` gives `FooBar`, `TStringL|ist` and `TStringList`
  gives `TStringList`. Otherwise dpcc only inserts and the rest stays: `Fo|Bar` and `Format` gives `Format|Bar`, then
  without parentheses. If a “(” already follows the replaced word, no second one is added. Applies in the Plugin and
  Server operating modes, also to `uses` names, name suggestions and field names in strings; no setting.

## Complete statement

Alt+Enter finishes the statement the cursor is in (anywhere in the line) and moves the cursor to where the work goes
on. All changes are one undo step.

| What is there | What it becomes |
|---|---|
| `Foo(1, Bar(2` | `Foo(1, Bar(2));`, cursor on a new line below |
| `ShowMessage('Hello` | `ShowMessage('Hello');` |
| `X := 1` | `X := 1;` and a new line; a comment at the end of the line stays behind the `;` |
| `if X > 0` | `if X > 0 then`, below it `begin`, an indented empty line with the cursor, `end;` |
| `while X`, `for I := 0 to 9`, `for S in L`, `with X` | the same with `do` |
| `case X` | `case X of`, indented line, `end;` |
| `if X then`, `… do`, `else` without a body | `begin`, indented line, `end;` |
| `begin`, `case X of` without `end` | indented line, `end;` |
| `try` without an end | indented line, `finally`, `end;` |
| `repeat` without an end | indented line, `until ;` |
| `Value := 5` (name not declared yet) | `Value := 5;` plus `Value: Integer;` in the routine's var section |

- No `;` before `else` (the block then ends with `end`), and none after `begin`, `then`, `do`, `of`, `try`, `repeat`,
  in a class header or after `private`/`public`. If an indented body already follows a header, the command adds only
  the word (`then`, `do`).
- Indentation and line breaks come from the file: the new line is aligned with the start of the statement, one level
  deeper by the block indent of the editor options, or by a tab if the line is indented with tabs.
- If the position is not clear, the command changes nothing: cursor in a comment or a string, the statement goes on
  in the next line (operator, `then` …), statement already complete, anonymous methods, expressions with `if`, `asm`.
- Applies in the Plugin and Server modes. Can be switched off on the options page (option “Complete statement”
  command, see [Settings](settings.md#completion)).

### Declare a local variable from an assignment

If the cursor is in a line `Name := Expression;` inside a routine and `Name` is not known there yet, Alt+Enter also
adds `Name: Type;` to the routine's var section, in the same undo step. The type is the type of the right-hand side:
`5` → `Integer`, `1.5` → `Double`, `'Text'` → `string`, `'a'` → `Char`, `True` → `Boolean`, `TCustomer.Create` →
`TCustomer`, a function call → its result type, `DS.FieldByName('X').AsString` → `string`.

With Ctrl+Space at the end of such a line, or right after the unknown name before `:=`, the entry
“Create var Value: Integer” is at the top of the list; it only inserts the declaration and leaves the line as it is.
Same in the Plugin and Server modes.

- The declaration goes to the end of the routine's var section, indented like its first line. Without a var section,
  one is created before `begin` (`var` at the indentation of `begin`, the declaration one level deeper). Never as an
  inline variable.
- Generic types only as written in the source (`TList<TCustomer>.Create` → `TList<TCustomer>`) or when all parts are
  known at that place; no arrays or other type descriptions.
- If the type lives in a unit that is not in `uses` yet, the declaration comes only together with the uses entry, as
  with “+ Unit”: with “Add unit to uses automatically” on and the unit not excluded.
- Nothing happens if the type is not known for sure (also for `nil` and `[]`), if the name already denotes something
  (variable, parameter, field, property, routine, type, unit; also in classes with an unknown ancestor), for `Result`
  and `Self`, outside a routine (main program, initialization), inside `with` and anonymous methods, if the right-hand
  side continues on the next line or more code follows the statement, and while the index is loading.
- Can be switched off only in the registry: DWORD `DeclareLocal` under `HKCU\Software\dpcc\IdePlugin`, 0 = off (see
  [Settings](settings.md#storage)). Takes effect at the next key press or list.

## Parameter hint

Ctrl+Shift+Space in a call shows the signatures of the called routine at the opening parenthesis.
It also appears by itself when dpcc adds the parentheses on accepting (see [Accepting](#accepting)); if it is already
open for this call, it stays.

- All overloads are listed one below the other. In the selected one, the active parameter is bold and underlined.
  Overloads with too few parameters are dimmed.
- Preselected is the first overload that the arguments so far match. Literals, names and the type of expressions
  such as `Liefere(1)`, `List[i]` or `A + 1` count.
- A click selects an overload; Ctrl+Alt+↑ / Ctrl+Alt+↓ switches between them. Alt+↑ stays with the IDE (“Find
  Declaration”), the arrows alone move the cursor.
- For nested calls, a path line at the top shows the outer calls, for example “ShowMessage › Format”.
- Below are the name and description of the active parameter from the XMLDoc (without `<param>`: “not
  documented”), default values (“optional, default …”) and the description of the method.
- If no overload allows that many arguments, it shows “No overload with n parameters.”
- If the completion list is open or there is no room below, the parameter hint is shown above the line.
- Esc closes it. It also closes when the cursor leaves the call (also through “)”), on loss of focus, scrolling or
  a change of tab.
- If the closing parenthesis is removed and the cursor is then inside a call, the hint appears again; not for a
  call whose hint was closed with Esc.

### Which calls it knows

- **Inherited overloads**: If a method of the descendant carries `overload`, the methods of the same name in the
  ancestors are listed as well (`TDerived.Add(const S: string)` and the inherited `Add(A: Integer)`). Without
  `overload`, the descendant hides them, as with the compiler.
- **Procedural types**: Calls through variables, fields, properties and parameters of a procedural type show its
  signature, for example `FOnChange(Self` (`TNotifyEvent`), `Callback(1` or `AProc(` with `AProc: TProc<Integer>`.
  For generic types the type arguments are substituted (`TProc<Integer> = reference to procedure (Arg1: Integer)`).
- **Type arguments before the parenthesis**: `Foo<Integer>(` shows only the generic overload, with the type
  argument substituted.
- **Index properties**: `List.Items[` and `List[` (default property) show the index parameters, with
  Ctrl+Shift+Space or at the comma. If the square bracket is inside a call (`Foo(List[`), the hint stays with that
  call's signatures; for an array instead of a property nothing appears.

### Format placeholders

For `Format` and other format routines, a line names the placeholder for the argument at the cursor, for example
“Placeholder 2 of 2 expects integer”. It warns about surplus arguments, invalid placeholders and type conflicts with
literals. Placeholder and argument get the same background color in the editor while the parameter hint is open.
This is always on and only goes away with the whole parameter hint (“Parameter hint on “(” and “,””).

## Hover

When the mouse rests over an identifier for 500 ms, dpcc shows a tooltip below it. The IDE never waits for the
server.

Contents, from top to bottom (empty sections are omitted):

| Section | Contents |
|---|---|
| Value in the debugger | expression and value while the program is paused, “evaluating …” until the answer arrives |
| Header | kind and signature, complete even across several lines |
| Origin, location | kind in words, library, origin; file and line |
| Value, deprecation | value of a constant, also of simple expressions; `deprecated`, `platform`, `experimental`; inactive branch |
| Form | for components of the form or of a data module, the values from the form file (see [Form values](#form-values)) |
| XMLDoc | summary, parameters, return value, exceptions, remarks, example, see also; `<inheritdoc/>` is resolved; without `///`, the plain comment (see below) |
| Published members | for component classes, properties and events including inherited ones |
| Inheritance | inheritance chain, or target type of a class reference |

If the tooltip is taller than the available space or than the configured number of lines, the XMLDoc scrolls with
the mouse wheel.

The tooltip closes 300 ms after the mouse has left the identifier and the tooltip, immediately on Esc and any other
key (except Shift, Ctrl, Alt alone), on a mouse click, scrolling, resizing and when the IDE becomes inactive. If a
completion list, a parameter hint or a menu is open, no tooltip appears.

Ctrl+click through the tooltip: while Ctrl is held down, mouse and click go through the tooltip to the editor below.
If the mouse is over the tooltip, Ctrl closes it. So a word that the tooltip covers can still be reached with
Ctrl+click.

### Signature, comments and values

- **Signature:** If a declaration spans several lines, the header shows it completely (parameters, result and
  directives such as `virtual` or `stdcall`) as one line without comments. For classes, records and interfaces it
  stays with the first line. Very long headers are shortened after 1000 characters with “…”.
- **Inferred type:** For inline variables without a type (`var X := TFoo.Create;`, `for var I := 0 to …`), dpcc
  inserts the type that follows from the expression: `var X: TFoo := TFoo.Create;`. If the type cannot be determined
  reliably, the line stays as in the source.
- **Comments as documentation:** XMLDoc with `///` takes precedence. Without it, dpcc shows the plain comment block
  directly above the declaration (`//`, `{ }` or `(* *)`, with no blank line in between) and the comment at the end
  of the line with the name. Not documentation: file and license headers (a block at the start of the file or with
  words such as Copyright, License, Lizenz), blocks after a blank line, separator lines such as `//-----`, a single
  name such as `{ TFoo }` and commented-out code (lines with `:=`, statements ending in `;`, `begin`/`end` …); a block
  that consists mostly of code is dropped entirely. The header no longer shows the end-of-line comment.
- **Values:** Constants show their value for simple expressions too: integers with
  `+ - * div mod and or xor not shl shr`, signs and parentheses, strings with `+` and references to other constants
  of the unit or from the index (`cMax = cBase * 2`). Anything dpcc cannot compute reliably (floating point,
  functions such as `High` or `Ord`, comparisons, cycles) shows no value.
- **Inactive branches:** Over a declaration in a branch that does not apply to the current configuration
  (`{$IFDEF …}`), the hover shows its header and comment from the file with the note “Inactive” and the condition.

Comments are not stored in the index; the hover reads them on demand from the one file of the declaration.

### Form values

Over a component of the form (`qryOrders`, `dsOrders`, `edName`), the hover shows a **Form** block below the
declaration with what the form file says about its data; the heading links to the line in the form file:

| Component | Values |
|---|---|
| Dataset | class (if it differs from the declared one), SQL text wrapped before `from`, `where`, `and` … (at most 8 lines), number of persistent fields and parameters, `Connection`/`Database`, `MasterSource` |
| `TDataSource` | `DataSet` |
| Data-aware controls | `DataSource` with the dataset behind it (`dsOrders → qryOrders`), `DataField`; for lookup controls `ListSource`, `KeyField`, `ListField` |
| Other components | `Caption`, `Text`, `Hint` |

For components of other data modules (`DM.qryOrders`), dpcc reads the form file of the data module's unit. Without a
form file, or without the component in it, the hover stays as before; if the component has none of these values,
it shows all properties from the form file as before.

Over the name at places that name the dataset itself (`FieldByName('Price')`, `FindField('…')`,
`ParamByName('…')`, `FindParam('…')`, `FieldValues['…']`, `Locate`, `Lookup` …), the hover names its origin:
“Persistent field `qryOrdersPrice: TCurrencyField` of `qryOrders`”, “Column of the SQL statement of `qryOrders`”
(with the statement), “Placeholder `:ID` in the statement of `qryOrders`” or “Entry of the Params collection of
`qryOrders` (ftInteger)”. If the form file does not know the name, no hover appears there. At `DataField := '…'`,
`FindComponent('…')` and related places the hover stays as before. If the routine assigns SQL to the dataset before
that place (see [FieldByName and forms](#fieldbyname-and-forms), also in the body of `with Q do`), that statement
applies, as for the proposals; the block is then called “Source code” and links to the line of the assignment.

### Values while debugging

If the program is paused and the setting “Show values while debugging” is on, dpcc evaluates the expression
under the mouse through the IDE's debugger. The evaluation does not call anything in the program. The value is at
the very top.

### Help Insight

As long as the dpcc tooltip is on, dpcc switches off the IDE's Help Insight so that two tooltips do not appear.
Details under [Settings](settings.md#what-dpcc-changes-in-the-ide).

## Language

dpcc's texts are in German if the IDE is German, otherwise in English. Identifiers, signatures and XMLDoc are never
translated.
