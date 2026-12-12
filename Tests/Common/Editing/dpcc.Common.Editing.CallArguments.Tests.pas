unit dpcc.Common.Editing.CallArguments.Tests;

// Tests für das Vorbelegen von Argumenten (K2, Schritt 1): Zerlegen von Routinenköpfen, Wahl der Kandidaten und
// Platzhaltertext, ohne Index und Resolver.

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>TCallArguments.Parse/TryParse.</summary>
  [TestFixture]
  TCallArgumentsParseTests = class
  public
    [Test]
    procedure ParsesGroupsModifiersAndDefaults;
    [Test]
    procedure ParsesMethodHeadersWithGenericsAndAttributes;
    [Test]
    procedure HeaderWithoutParenthesesHasNoParameters;
    [Test]
    procedure IgnoresLineBreaksAndComments;
    [Test]
    procedure DefaultsWithBracketsCommasAndStrings;
    [Test]
    procedure BrokenHeadersGiveNoParameters;
  end;

  /// <summary>TCallArguments.Choose/ChooseCandidates.</summary>
  [TestFixture]
  TCallArgumentsChooseTests = class
  public
    [Test]
    procedure NeedsMatchingType;
    [Test]
    procedure ExactTypeBeforeCallbackMatch;
    [Test]
    procedure LocalBeforeParameterBeforeFieldBeforeOther;
    [Test]
    procedure SameNameWinsWithinStage;
    [Test]
    procedure EarlierCandidateWinsOtherwise;
    [Test]
    procedure EachCandidateOnlyOnce;
    [Test]
    procedure VarAndOutNeedAssignableCandidates;
    /// <summary>var und out nur mit exakt gleichem Typ: Ein Kandidat, der nur laut Rückruf passt, gilt dort nicht,
    /// bei einem Wertparameter schon; der Rückruf wird für var und out nicht gefragt.</summary>
    [Test]
    procedure VarAndOutNeedSameType;
    [Test]
    procedure UntypedAndArrayOfConstGetNoCandidate;
    [Test]
    procedure FallbackParameterNameOrEmpty;
    [Test]
    procedure OmitsParametersWithDefaults;
    /// <summary>Nur laut Rückruf passende Kandidaten (Integer für Word) nur bei gleichem Namen, auch mit A, F, L
    /// oder m davor; sonst der Parametername. Ohne gleichen Namen wird der Rückruf nicht gefragt.</summary>
    [Test]
    procedure CallbackMatchNeedsSameName;
    /// <summary>NameOnly (geerbtes Mitglied aus einer anderen Unit) nur bei gleichem Namen, auch bei exakt gleichem
    /// Typ.</summary>
    [Test]
    procedure NameOnlyNeedsSameName;
    /// <summary>Lokale Namen, Parameter, eigene Felder und Sonstiges ohne NameOnly gelten bei exakt gleichem Typ
    /// weiter ohne Namensbezug.</summary>
    [Test]
    procedure ExactTypeWithoutNameStaysAllowed;
  end;

  /// <summary>TCallArguments.Snippet.</summary>
  [TestFixture]
  TCallArgumentsSnippetTests = class
  public
    [Test]
    procedure BuildsNumberedPlaceholders;
    [Test]
    procedure ExpandsWithPlaceholderText;
    [Test]
    procedure HeaderToSnippet;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Core.Completion.Placeholders,
  dpcc.Common.Editing.CallArguments;

/// <summary>Parameter wie im Kopf: "const S: string = ''".</summary>
function Describe(const AParameter: TCallParameter): string;
const
  cWords: array[TCallParameterModifier] of string = ('', 'const ', 'constref ', 'var ', 'out ');
begin
  Result := cWords[AParameter.Modifier] + AParameter.Name;
  if not AParameter.IsUntyped then
  begin
    Result := Result + ': ' + AParameter.TypeName;
  end;
  if AParameter.HasDefault then
  begin
    Result := Result + ' = ' + AParameter.DefaultValue;
  end;
end;

/// <summary>Alle Parameter von AHeader, getrennt durch "; ".</summary>
function DescribeAll(const AHeader: string): string;
var
  mParameter: TCallParameter;
begin
  Result := '';
  for mParameter in TCallArguments.Parse(AHeader) do
  begin
    if Result <> '' then
    begin
      Result := Result + '; ';
    end;
    Result := Result + Describe(mParameter);
  end;
end;

function Candidate(const AName, ATypeName: string; AScope: TArgumentScope;
  AAssignable: Boolean = True; ANameOnly: Boolean = False): TArgumentCandidate;
begin
  Result := TArgumentCandidate.Create(AName, ATypeName, AScope, AAssignable, ANameOnly);
end;

/// <summary>Gewählte Texte für AHeader, getrennt durch "|".</summary>
function Texts(const AHeader: string; const ACandidates: TArray<TArgumentCandidate>;
  const AOptions: TArgumentOptions; const AMatch: TArgumentTypeMatch = nil): string;
begin
  Result := String.Join('|', TCallArguments.Choose(TCallArguments.Parse(AHeader), ACandidates, AOptions, AMatch));
end;

{ TCallArgumentsParseTests }

procedure TCallArgumentsParseTests.ParsesGroupsModifiersAndDefaults;
var
  mParameters: TCallParameters;
begin
  Assert.IsTrue(TCallArguments.TryParse('procedure Foo(A, B: Integer; const S: string = ''''; var X; ' +
    'out Y: TList<TPair<string, Integer>>; Z: array of const)', mParameters));
  Assert.AreEqual(6, Integer(Length(mParameters)));
  Assert.AreEqual('A: Integer', Describe(mParameters[0]));
  Assert.AreEqual('B: Integer', Describe(mParameters[1]));
  Assert.AreEqual('const S: string = ''''', Describe(mParameters[2]));
  Assert.AreEqual('''''', mParameters[2].DefaultValue);
  Assert.IsTrue(mParameters[2].HasDefault);
  Assert.AreEqual('var X', Describe(mParameters[3]));
  Assert.IsTrue(mParameters[3].IsUntyped);
  Assert.AreEqual('out Y: TList<TPair<string, Integer>>', Describe(mParameters[4]));
  Assert.IsFalse(mParameters[4].IsArrayOfConst);
  Assert.AreEqual('Z: array of const', Describe(mParameters[5]));
  Assert.IsTrue(mParameters[5].IsArrayOfConst);
  Assert.IsFalse(mParameters[5].HasDefault);
  // Nur die Klammer, wie bei den überschriebenen Methoden (#443).
  Assert.AreEqual('const A: T; const B: T; var C: U', DescribeAll('Name(const A, B: T; var C: U): R'));
end;

procedure TCallArgumentsParseTests.ParsesMethodHeadersWithGenericsAndAttributes;
begin
  Assert.AreEqual('const AItem: T', DescribeAll('function TFoo<T>.Bar(const AItem: T): Boolean; overload;'));
  // [ref] vor oder hinter const, constref; andere Attribute fallen weg.
  Assert.AreEqual('constref AKey: K; constref AValue: V; constref AOther: X; AOwner: TObject',
    DescribeAll('class function TFoo<K, V>.Make<X: class>(const [ref] AKey: K; [Ref] const AValue: V; ' +
    'constref AOther: X; [Weak] AOwner: TObject): TFoo<K, V>; static;'));
  Assert.AreEqual('const AText: string; ACount: Integer',
    DescribeAll('[TestCase(''Zwei'', ''1,2'')] procedure TTests.Run(const AText: string; ACount: Integer);'));
  Assert.AreEqual('const AValue: Integer', DescribeAll('reference to function(const AValue: Integer): Boolean'));
  Assert.AreEqual('const A: TFoo; const B: TFoo',
    DescribeAll('class operator TFoo.Add(const A, B: TFoo): TFoo;'));
  Assert.AreEqual('&Type: TFieldType', DescribeAll('procedure SetKind(&Type: TFieldType);'));
end;

procedure TCallArgumentsParseTests.HeaderWithoutParenthesesHasNoParameters;
var
  mHeader: string;
  mParameters: TCallParameters;
begin
  for mHeader in TArray<string>.Create('procedure Foo; overload;', 'constructor Create;',
    'function Foo: TFunc<Integer>; deprecated ''Bar(1)'';', 'function Foo(): Integer;',
    'function Reference: Integer;') do
  begin
    Assert.IsTrue(TCallArguments.TryParse(mHeader, mParameters), mHeader);
    Assert.AreEqual(0, Integer(Length(mParameters)), mHeader);
  end;
end;

procedure TCallArgumentsParseTests.IgnoresLineBreaksAndComments;
begin
  Assert.AreEqual('A: Integer; B: string = ''{x}''; var C',
    DescribeAll('procedure TFoo.Laden(A: Integer; // Zähler (B: Boolean)'#13#10 +
    '  { Text: string; } B: string (* alt: C *) = ''{x}'';'#10'  var'#9'C'#13#10'  );'));
  Assert.AreEqual('const AItems: TArray<string>',
    DescribeAll('procedure Fill('#13#10'  const AItems:'#13#10'    TArray<string>'#13#10');'));
end;

procedure TCallArgumentsParseTests.DefaultsWithBracketsCommasAndStrings;
var
  mParameters: TCallParameters;
begin
  mParameters := TCallArguments.Parse('procedure Foo(const S: string = ''a, b; c)''; P: TPoint = (X: 1; Y: 2); ' +
    'N: Integer = Max(1, 2); const T: string = ''it''''s''; C: Char = #9)');
  Assert.AreEqual(5, Integer(Length(mParameters)));
  Assert.AreEqual('const S: string = ''a, b; c)''', Describe(mParameters[0]));
  Assert.AreEqual('P: TPoint = (X: 1; Y: 2)', Describe(mParameters[1]));
  Assert.AreEqual('N: Integer = Max(1, 2)', Describe(mParameters[2]));
  Assert.AreEqual('const T: string = ''it''''s''', Describe(mParameters[3]));
  Assert.AreEqual('C: Char = #9', Describe(mParameters[4]));
end;

procedure TCallArgumentsParseTests.BrokenHeadersGiveNoParameters;
var
  mHeader: string;
  mParameters: TCallParameters;
begin
  for mHeader in TArray<string>.Create('', 'procedure', 'procedure Foo(A: Integer; B: string',
    'procedure Foo(A B: Integer)', 'procedure Foo(A: Integer; { offen', 'procedure Foo(S: string = ''offen)',
    'procedure Foo(A: )', 'procedure Foo(A: Integer = )', 'procedure Foo<T(A: T)', 'procedure Foo(A, : Integer)')
    do
  begin
    Assert.IsFalse(TCallArguments.TryParse(mHeader, mParameters), mHeader);
    Assert.AreEqual(0, Integer(Length(mParameters)), mHeader);
    Assert.AreEqual(0, Integer(Length(TCallArguments.Parse(mHeader))), mHeader);
  end;
end;

{ TCallArgumentsChooseTests }

procedure TCallArgumentsChooseTests.NeedsMatchingType;
begin
  // Ohne Rückruf: gleicher Typname ohne Groß/Klein und Leerraum.
  Assert.AreEqual('Count|Name', Texts('procedure Foo(A: Integer; S: string)',
    [Candidate('Name', 'String', TArgumentScope.Local), Candidate('Count', 'integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
  Assert.AreEqual('Map', Texts('procedure Foo(const AMap: TDictionary<string, Integer>)',
    [Candidate('List', 'TList<Integer>', TArgumentScope.Local),
    Candidate('Map', 'TDictionary<string,Integer>', TArgumentScope.Field)], TArgumentOptions.Default));
  Assert.IsTrue(TCallArguments.SameType('TList< string >', 'tlist<String>'));
  Assert.IsFalse(TCallArguments.SameType('', ''));
end;

procedure TCallArgumentsChooseTests.ExactTypeBeforeCallbackMatch;
var
  mSeen: string;
  mMatch: TArgumentTypeMatch;
begin
  mSeen := '';
  mMatch :=
    function(const AParamType, ACandidateType: string): Boolean
    begin
      mSeen := mSeen + AParamType + '>' + ACandidateType + ' ';
      Result := SameText(AParamType, 'TObject');
    end;
  // Exakt gleicher Typ (Feld) vor dem lokalen gleichen Namens, der nur laut Rückruf passt.
  Assert.AreEqual('Owner', Texts('procedure Add(AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local), Candidate('Owner', 'TObject', TArgumentScope.Field)],
    TArgumentOptions.Default, mMatch));
  // Der Rückruf bekommt erst den Typ des Parameters, dann den des Kandidaten.
  Assert.AreEqual('TObject>TStringList ', mSeen);
  Assert.AreEqual('Item', Texts('procedure Add(AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local)], TArgumentOptions.Default, mMatch));
  // Nur laut Rückruf passend und ohne Namensbezug: Parametername, der Rückruf wird nicht gefragt.
  mSeen := '';
  Assert.AreEqual('AItem', Texts('procedure Add(AItem: TObject)',
    [Candidate('List', 'TStringList', TArgumentScope.Local)], TArgumentOptions.Default, mMatch));
  Assert.AreEqual('', mSeen);
  // Ohne Rückruf passt TStringList nicht.
  Assert.AreEqual('AItem', Texts('procedure Add(AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local)], TArgumentOptions.Default));
end;

procedure TCallArgumentsChooseTests.LocalBeforeParameterBeforeFieldBeforeOther;
begin
  Assert.AreEqual('L|P|F|O', Texts('procedure Foo(A, B, C, D: Integer)',
    [Candidate('O', 'Integer', TArgumentScope.Other), Candidate('F', 'Integer', TArgumentScope.Field),
    Candidate('P', 'Integer', TArgumentScope.Parameter), Candidate('L', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
end;

procedure TCallArgumentsChooseTests.SameNameWinsWithinStage;
var
  mOptions: TArgumentOptions;
begin
  Assert.AreEqual('Index', Texts('procedure Foo(AIndex: Integer)',
    [Candidate('Count', 'Integer', TArgumentScope.Local), Candidate('Index', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
  Assert.AreEqual('FIndex', Texts('procedure Foo(AIndex: Integer)',
    [Candidate('FCount', 'Integer', TArgumentScope.Field), Candidate('FIndex', 'Integer', TArgumentScope.Field)],
    TArgumentOptions.Default));
  Assert.AreEqual('aindex', Texts('procedure Foo(AIndex: Integer)',
    [Candidate('Count', 'Integer', TArgumentScope.Local), Candidate('aindex', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
  // Der Name gilt nur innerhalb derselben Stufe: Das lokale Count schlägt das Feld FIndex.
  Assert.AreEqual('Count', Texts('procedure Foo(AIndex: Integer)',
    [Candidate('FIndex', 'Integer', TArgumentScope.Field), Candidate('Count', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
  // "A" vor einem Kleinbuchstaben ist kein Präfix: Area ↔ rea passt nicht.
  Assert.AreEqual('Count', Texts('procedure Foo(Area: Integer)',
    [Candidate('Count', 'Integer', TArgumentScope.Local), Candidate('rea', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
  // Ohne das Übergehen von A/F zählt nur der gleiche Name.
  mOptions := TArgumentOptions.Default;
  mOptions.IgnoreNamePrefix := False;
  Assert.AreEqual('Count', Texts('procedure Foo(AIndex: Integer)',
    [Candidate('Count', 'Integer', TArgumentScope.Local), Candidate('Index', 'Integer', TArgumentScope.Local)],
    mOptions));
  Assert.AreEqual('AIndex', Texts('procedure Foo(AIndex: Integer)',
    [Candidate('Count', 'Integer', TArgumentScope.Local), Candidate('AIndex', 'Integer', TArgumentScope.Local)],
    mOptions));
end;

procedure TCallArgumentsChooseTests.EarlierCandidateWinsOtherwise;
begin
  Assert.AreEqual('X', Texts('procedure Foo(A: Integer)',
    [Candidate('X', 'Integer', TArgumentScope.Local), Candidate('Y', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
  Assert.AreEqual('Y', Texts('procedure Foo(A: Integer)',
    [Candidate('Y', 'Integer', TArgumentScope.Local), Candidate('X', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
end;

procedure TCallArgumentsChooseTests.EachCandidateOnlyOnce;
var
  mChosen: TArray<Integer>;
begin
  Assert.AreEqual('X|Y|C', Texts('procedure Foo(A, B, C: Integer)',
    [Candidate('X', 'Integer', TArgumentScope.Local), Candidate('Y', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default));
  mChosen := TCallArguments.ChooseCandidates(TCallArguments.Parse('procedure Foo(A, B, C: Integer)'),
    [Candidate('X', 'Integer', TArgumentScope.Local), Candidate('Y', 'Integer', TArgumentScope.Local)],
    TArgumentOptions.Default);
  Assert.AreEqual(3, Integer(Length(mChosen)));
  Assert.AreEqual(0, mChosen[0]);
  Assert.AreEqual(1, mChosen[1]);
  Assert.AreEqual(TCallArguments.cNoCandidate, mChosen[2]);
end;

procedure TCallArgumentsChooseTests.VarAndOutNeedAssignableCandidates;
begin
  // K ist nicht zuweisbar (etwa ein const-Parameter), V ist ein Feld, W eine Property.
  Assert.AreEqual('V|B|K|W', Texts('procedure Foo(var A: Integer; out B: Integer; const C: Integer; D: Integer)',
    [Candidate('K', 'Integer', TArgumentScope.Local, False), Candidate('V', 'Integer', TArgumentScope.Field),
    Candidate('W', 'Integer', TArgumentScope.Other, False)], TArgumentOptions.Default));
end;

procedure TCallArgumentsChooseTests.VarAndOutNeedSameType;
var
  mSeen: string;
  mMatch: TArgumentTypeMatch;
begin
  mSeen := '';
  mMatch :=
    function(const AParamType, ACandidateType: string): Boolean
    begin
      mSeen := mSeen + AParamType + '>' + ACandidateType + ' ';
      Result := True;
    end;
  // Item ist laut Rückruf ein TObject und heißt wie AItem, ist aber nicht derselbe Typ: bei var und out kein
  // Kandidat.
  Assert.AreEqual('AItem', Texts('procedure Take(var AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local)], TArgumentOptions.Default, mMatch));
  Assert.AreEqual('AItem', Texts('procedure Take(out AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local)], TArgumentOptions.Default, mMatch));
  Assert.AreEqual('', mSeen, 'Rückruf bei var und out gefragt');
  // Exakt gleicher Typ geht auch bei var, Groß/Klein und Leerraum zählen nicht.
  Assert.AreEqual('Owner', Texts('procedure Take(var AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local), Candidate('Owner', 'tobject', TArgumentScope.Field)],
    TArgumentOptions.Default, mMatch));
  Assert.AreEqual('', mSeen, 'Rückruf bei var gefragt');
  // Als Wertparameter (auch const) passt derselbe Kandidat über den Rückruf, da der Name passt.
  Assert.AreEqual('Item', Texts('procedure Take(AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local)], TArgumentOptions.Default, mMatch));
  Assert.AreEqual('Item', Texts('procedure Take(const AItem: TObject)',
    [Candidate('Item', 'TStringList', TArgumentScope.Local)], TArgumentOptions.Default, mMatch));
  Assert.AreEqual('TObject>TStringList TObject>TStringList ', mSeen);
end;

procedure TCallArgumentsChooseTests.UntypedAndArrayOfConstGetNoCandidate;
var
  mAnything: TArgumentTypeMatch;
begin
  mAnything :=
    function(const AParamType, ACandidateType: string): Boolean
    begin
      Result := True;
    end;
  Assert.AreEqual('Text|AArgs|ABuffer', Texts(
    'procedure Format(const AFormat: string; const AArgs: array of const; var ABuffer)',
    [Candidate('Args', 'array of const', TArgumentScope.Local), Candidate('Buffer', '', TArgumentScope.Local),
    Candidate('Text', 'string', TArgumentScope.Local)], TArgumentOptions.Default, mAnything));
end;

procedure TCallArgumentsChooseTests.FallbackParameterNameOrEmpty;
var
  mOptions: TArgumentOptions;
begin
  Assert.AreEqual('Count|S', Texts('procedure Foo(A: Integer; S: string)',
    [Candidate('Count', 'Integer', TArgumentScope.Local)], TArgumentOptions.Default));
  mOptions := TArgumentOptions.Default;
  mOptions.Fallback := TArgumentFallback.Empty;
  Assert.AreEqual('Count|', Texts('procedure Foo(A: Integer; S: string)',
    [Candidate('Count', 'Integer', TArgumentScope.Local)], mOptions));
end;

procedure TCallArgumentsChooseTests.OmitsParametersWithDefaults;
var
  mOptions: TArgumentOptions;
  mParameters: TCallParameters;
begin
  mParameters := TCallArguments.Parse('procedure Foo(A: Integer; B: string = ''''; C: Boolean = False)');
  Assert.AreEqual(1, Integer(Length(TCallArguments.Choose(mParameters, nil, TArgumentOptions.Default))));
  Assert.AreEqual('A', String.Join('|', TCallArguments.Choose(mParameters, nil, TArgumentOptions.Default)));
  mOptions := TArgumentOptions.Default;
  mOptions.OmitDefaults := False;
  Assert.AreEqual('A|B|C', String.Join('|', TCallArguments.Choose(mParameters, nil, mOptions)));
  Assert.AreEqual(3, Integer(Length(TCallArguments.ChooseCandidates(mParameters, nil, mOptions))));
  // Nur Parameter mit Vorgabewert: nichts.
  Assert.AreEqual(0, Integer(Length(TCallArguments.Choose(TCallArguments.Parse('procedure Foo(A: Integer = 0)'),
    nil, TArgumentOptions.Default))));
  // Bis zum letzten ohne Vorgabewert, auch wenn davor einer mit steht.
  Assert.AreEqual('A|B', String.Join('|', TCallArguments.Choose(
    TCallArguments.Parse('procedure Foo(A: Integer = 0; B: Integer; C: Integer = 1)'), nil,
    TArgumentOptions.Default)));
end;

const
  cEncodeDate = 'function EncodeDate(Year, Month, Day: Word): TDateTime;';

procedure TCallArgumentsChooseTests.CallbackMatchNeedsSameName;
var
  mSeen: string;
  mMatch: TArgumentTypeMatch;
begin
  mSeen := '';
  mMatch :=
    function(const AParamType, ACandidateType: string): Boolean
    begin
      mSeen := mSeen + ACandidateType + ' ';
      Result := SameText(AParamType, 'Word') and SameText(ACandidateType, 'Integer');
    end;
  // Wie im Formular: geerbte Integer-Werte ohne Namensbezug ergeben die Parameternamen.
  Assert.AreEqual('Year|Month|Day', Texts(cEncodeDate,
    [Candidate('FClientWidth', 'Integer', TArgumentScope.Field),
    Candidate('FClientHeight', 'Integer', TArgumentScope.Field),
    Candidate('Left', 'Integer', TArgumentScope.Field, False)], TArgumentOptions.Default, mMatch));
  Assert.AreEqual('', mSeen, 'Rückruf ohne gleichen Namen gefragt');
  // Mit Namensbezug genügt der Rückruf: AYear für Year.
  Assert.AreEqual('AYear|Month|Day', Texts(cEncodeDate,
    [Candidate('Left', 'Integer', TArgumentScope.Field, False),
    Candidate('AYear', 'Integer', TArgumentScope.Parameter)], TArgumentOptions.Default, mMatch));
  Assert.AreEqual('Integer ', mSeen);
  // Die Präfixe A, F, L und m, Groß/Klein egal.
  Assert.AreEqual('mYear|LMonth|fDay', Texts(cEncodeDate,
    [Candidate('fDay', 'Integer', TArgumentScope.Field), Candidate('LMonth', 'Integer', TArgumentScope.Local),
    Candidate('mYear', 'Integer', TArgumentScope.Local)], TArgumentOptions.Default, mMatch));
end;

procedure TCallArgumentsChooseTests.NameOnlyNeedsSameName;
var
  mMatch: TArgumentTypeMatch;
begin
  // Geerbtes Word-Feld aus einer anderen Unit ohne Namensbezug: nicht genommen.
  Assert.AreEqual('Year|Month|Day', Texts(cEncodeDate,
    [Candidate('FTag', 'Word', TArgumentScope.Field, True, True)], TArgumentOptions.Default));
  // Mit Namensbezug schon.
  Assert.AreEqual('FYear|Month|FDay', Texts(cEncodeDate,
    [Candidate('FTag', 'Word', TArgumentScope.Field, True, True),
    Candidate('FDay', 'Word', TArgumentScope.Field, True, True),
    Candidate('FYear', 'Word', TArgumentScope.Field, True, True)], TArgumentOptions.Default));
  // Auch über den Rückruf nur mit Namensbezug.
  mMatch :=
    function(const AParamType, ACandidateType: string): Boolean
    begin
      Result := True;
    end;
  Assert.AreEqual('Year|AMonth|Day', Texts(cEncodeDate,
    [Candidate('FClientWidth', 'Integer', TArgumentScope.Field, True, True),
    Candidate('AMonth', 'Integer', TArgumentScope.Field, True, True)], TArgumentOptions.Default, mMatch));
end;

procedure TCallArgumentsChooseTests.ExactTypeWithoutNameStaysAllowed;
begin
  // Lokale Variable exakt gleichen Typs ohne Namensbezug: weiter genommen, ein NameOnly-Kandidat davor nicht.
  Assert.AreEqual('Wert|Month|Day', Texts(cEncodeDate,
    [Candidate('FTag', 'Word', TArgumentScope.Field, True, True), Candidate('Wert', 'Word', TArgumentScope.Local)],
    TArgumentOptions.Default));
  // Ebenso Parameter, eigene Felder und Deklarationen der eigenen Unit.
  Assert.AreEqual('P|F|O', Texts(cEncodeDate,
    [Candidate('O', 'Word', TArgumentScope.Other), Candidate('F', 'Word', TArgumentScope.Field),
    Candidate('P', 'Word', TArgumentScope.Parameter)], TArgumentOptions.Default));
end;

{ TCallArgumentsSnippetTests }

procedure TCallArgumentsSnippetTests.BuildsNumberedPlaceholders;
begin
  Assert.AreEqual('${1:Index}, ${2:Name}', TCallArguments.Snippet(TArray<string>.Create('Index', 'Name')));
  Assert.AreEqual('${1:Count}', TCallArguments.Snippet(TArray<string>.Create('Count')));
  Assert.AreEqual('', TCallArguments.Snippet(nil));
  // Leer und nicht darstellbar ("}", Zeilenumbruch): Platzhalter ohne Vorgabe.
  Assert.AreEqual('${1}, ${2:x}, ${3}, ${4}', TCallArguments.Snippet(TArray<string>.Create('', 'x', 'a}b',
    'a'#13#10'b')));
  // "$" und "\" stehen in der Vorgabe wörtlich.
  Assert.AreEqual('${1:$FF}, ${2:a\b}', TCallArguments.Snippet(TArray<string>.Create('$FF', 'a\b')));
end;

procedure TCallArgumentsSnippetTests.ExpandsWithPlaceholderText;
var
  mExpansion: TDpccPlaceholderExpansion;
begin
  // Der Aufrufer hängt $0 an; das vorhandene Expand liest das Ergebnis.
  mExpansion := TDpccPlaceholderText.Expand('Foo(' + TCallArguments.Snippet(TArray<string>.Create('Items', '$FF',
    'a\b', 'x}y', '', 'S$$')) + ');$0', '', #10);
  Assert.AreEqual('Foo(Items, $FF, a\b, , , S$$);', mExpansion.Text);
  Assert.AreEqual(7, Integer(Length(mExpansion.Stops)));
  Assert.AreEqual(1, mExpansion.Stops[0].Number);
  Assert.AreEqual(4, mExpansion.Stops[0].Start);
  Assert.AreEqual('Items', Copy(mExpansion.Text, mExpansion.Stops[0].Start + 1, mExpansion.Stops[0].Length));
  Assert.AreEqual('$FF', Copy(mExpansion.Text, mExpansion.Stops[1].Start + 1, mExpansion.Stops[1].Length));
  Assert.AreEqual('a\b', Copy(mExpansion.Text, mExpansion.Stops[2].Start + 1, mExpansion.Stops[2].Length));
  Assert.AreEqual(0, mExpansion.Stops[3].Length);
  Assert.AreEqual(5, mExpansion.Stops[4].Number);
  Assert.AreEqual('S$$', Copy(mExpansion.Text, mExpansion.Stops[5].Start + 1, mExpansion.Stops[5].Length));
  Assert.AreEqual(0, mExpansion.Stops[6].Number);
  Assert.IsTrue(mExpansion.HasPlaceholders);
end;

procedure TCallArgumentsSnippetTests.HeaderToSnippet;
begin
  Assert.AreEqual('${1:Name}, ${2:FIndex}', TCallArguments.Snippet(TCallArguments.Choose(
    TCallArguments.Parse('procedure TListe.Laden(const AName: string; AIndex: Integer; ACount: Integer = 0);'),
    [Candidate('Text', 'string', TArgumentScope.Local), Candidate('Name', 'string', TArgumentScope.Local),
    Candidate('FIndex', 'Integer', TArgumentScope.Field)], TArgumentOptions.Default)));
end;

initialization
  TDUnitX.RegisterTestFixture(TCallArgumentsParseTests);
  TDUnitX.RegisterTestFixture(TCallArgumentsChooseTests);
  TDUnitX.RegisterTestFixture(TCallArgumentsSnippetTests);

end.
