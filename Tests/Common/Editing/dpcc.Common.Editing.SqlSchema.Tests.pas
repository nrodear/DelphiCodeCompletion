unit dpcc.Common.Editing.SqlSchema.Tests;

// Tests für das Schema aus SQL-Skripten (completion.schemaFiles): Zerlegen von CREATE TABLE, ALTER TABLE … ADD und
// CREATE VIEW (…) in Tabellen mit Typtext, das Zusammenführen mehrerer Dateien und die Sterne der SELECT-Liste.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Editing.SqlSchema;

type
  /// <summary>TSqlSchemaScript.Parse: je Regel ein Test, dazu je ein Skript der gängigen Dialekte.</summary>
  [TestFixture]
  TSqlSchemaScriptTests = class
  public
    /// <summary>Spaltenname und Typtext je Spalte; Klammern in Typen und Vorgaben, Zeichenketten mit Komma.</summary>
    [Test]
    procedure CreateTableGivesColumnsAndTypes;
    /// <summary>IF NOT EXISTS, Schema-Präfix, TEMPORARY und GLOBAL TEMPORARY.</summary>
    [Test]
    procedure IfNotExistsSchemaPrefixAndTemporary;
    /// <summary>Bezeichner in "…", […], `…` (verdoppeltes " darin) und ohne Anführung.</summary>
    [Test]
    procedure QuotedIdentifiers;
    /// <summary>-- und /* */ sind keine Spalten und keine Tabellen, ebenso Text in Zeichenketten.</summary>
    [Test]
    procedure CommentsAndStringsAreSkipped;
    /// <summary>PRIMARY KEY (…), CONSTRAINT, FOREIGN KEY, UNIQUE, CHECK, INDEX/KEY sind keine Spalten; eine Spalte
    /// namens key bleibt eine.</summary>
    [Test]
    procedure TableConstraintsAreNoColumns;
    /// <summary>Der Typ endet vor NOT NULL, DEFAULT, COLLATE, IDENTITY, CHARACTER SET …; mehrteilige Typen bleiben
    /// ganz; berechnete Spalten haben keinen Typ.</summary>
    [Test]
    procedure ColumnAttributesEndTheType;
    /// <summary>ALTER TABLE name ADD [COLUMN] spalte typ, ADD (…), mehrere Spalten, keine Constraints; zu einer
    /// unbekannten Tabelle als Ergänzung.</summary>
    [Test]
    procedure AlterTableAddsColumns;
    /// <summary>CREATE VIEW nur mit ausdrücklicher Spaltenliste.</summary>
    [Test]
    procedure CreateViewNeedsColumnList;
    /// <summary>Gleicher Tabellenname später im Skript ersetzt die Tabelle; Groß-/Kleinschreibung egal.</summary>
    [Test]
    procedure LaterDefinitionInScriptWins;
    [Test]
    procedure FirebirdScript;
    [Test]
    procedure SqlServerScript;
    [Test]
    procedure MySqlScript;
    [Test]
    procedure PostgreSqlScript;
    [Test]
    procedure SqliteScript;
    [Test]
    procedure OracleScript;
    /// <summary>Kaputte und leere Skripte: nie eine Ausnahme; eine abgebrochene Tabelle gilt nicht, die nächste schon.
    /// </summary>
    [Test]
    procedure BrokenScriptsNeverFail;
  end;

  /// <summary>TSqlSchema: Tabellen aus mehreren Dateien, Typ einer Spalte.</summary>
  [TestFixture]
  TSqlSchemaTests = class
  public
    /// <summary>Die zuletzt gelistete Datei gewinnt; ALTER TABLE einer späteren Datei ergänzt.</summary>
    [Test]
    procedure LaterFileWinsAndAdditionsMerge;
    /// <summary>ColumnType ohne Groß-/Kleinschreibung, mit Schema-Präfix; False bei Unbekanntem.</summary>
    [Test]
    procedure ColumnTypeOfTableAndColumn;
    /// <summary>Herkunft im Detailtext: „Spalte von KUNDE: VARCHAR(40)“, ohne Typ „Spalte von KUNDE“.</summary>
    [Test]
    procedure DescribeNamesTableAndType;
  end;

  /// <summary>TSqlSchemaSelect.Columns: Sterne der SELECT-Liste.</summary>
  [TestFixture]
  TSqlSchemaSelectTests = class
  private
    FSchema: ISqlSchema;
    /// <summary>Spalten zu ASql als "NAME@TABELLE:TYP,…" (ausdrücklich genannte nur mit Namen); '-' für False.
    /// </summary>
    function ColumnsOf(const ASql: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure StarGivesTableColumns;
    /// <summary>a.* an der Stelle des Sterns, die übrigen Einträge wie bisher.</summary>
    [Test]
    procedure QualifiedStarStandsInPlace;
    /// <summary>* über mehrere Quellen: alle in Reihenfolge der Tabellen.</summary>
    [Test]
    procedure StarOverJoinTakesTablesInOrder;
    /// <summary>KUNDE.* über den Tabellennamen, ohne Alias.</summary>
    [Test]
    procedure QualifierByTableName;
    /// <summary>Unbekannte Tabelle: keine Spalten aus dem Stern, die ausdrücklich genannten bleiben.</summary>
    [Test]
    procedure UnknownTableGivesNothingFromStar;
    /// <summary>Unterabfrage als Quelle gilt als unbekannt.</summary>
    [Test]
    procedure SubqueryIsUnknown;
    /// <summary>Ohne Stern oder ohne Schema: False, die gewöhnliche Zerlegung gilt.</summary>
    [Test]
    procedure NoStarOrNoSchemaGivesFalse;
    /// <summary>DISTINCT, FIRST n, AS-Alias, WITH (NOLOCK), WHERE und ORDER BY stören nicht.</summary>
    [Test]
    procedure ModifiersHintsAndClauses;
  end;

/// <summary>Tabellen als "NAME(SPALTE:TYP,…)" mit Leerzeichen dazwischen; "+" vor Ergänzungen aus ALTER TABLE.
/// </summary>
function TablesText(const ATables: TArray<TSqlTable>): string;

implementation

uses
  System.SysUtils,
  dpcc.Common.Localization.Texts,
  dpcc.Common.Editing.DataFieldNames;

function TablesText(const ATables: TArray<TSqlTable>): string;
var
  mTable: TSqlTable;
  mColumn: TSqlColumn;
  mParts, mColumns: TArray<string>;
  mPrefix: string;
begin
  mParts := nil;
  for mTable in ATables do
  begin
    mColumns := nil;
    for mColumn in mTable.Columns do
    begin
      mColumns := mColumns + [mColumn.Name + ':' + mColumn.TypeText];
    end;
    mPrefix := '';
    if mTable.Additions then
    begin
      mPrefix := '+';
    end;
    mParts := mParts + [mPrefix + mTable.Name + '(' + string.Join(',', mColumns) + ')'];
  end;
  Result := string.Join(' ', mParts);
end;

function Parsed(const AScript: string): string;
begin
  Result := TablesText(TSqlSchemaScript.Parse(AScript));
end;

{ TSqlSchemaScriptTests }

procedure TSqlSchemaScriptTests.CreateTableGivesColumnsAndTypes;
begin
  Assert.AreEqual('KUNDE(ID:integer,NAME:varchar(40),BETRAG:numeric(18,2),ANGELEGT:datetime,' +
    'NOTIZ:blob sub_type text)', Parsed(
    'create table KUNDE ('#13#10 +
    '  ID integer not null,'#13#10 +
    '  NAME varchar(40) default ''a,b'' not null,'#13#10 +
    '  BETRAG numeric(18, 2) default 0,'#13#10 +
    '  ANGELEGT datetime default (getdate()),'#13#10 +
    '  NOTIZ blob sub_type text'#13#10 +
    ');'));
end;

procedure TSqlSchemaScriptTests.IfNotExistsSchemaPrefixAndTemporary;
begin
  Assert.AreEqual('Artikel(Nr:INT)', Parsed('CREATE TABLE IF NOT EXISTS shop.Artikel (Nr INT);'));
  Assert.AreEqual('T1(A:int)', Parsed('create temporary table T1 (A int)'));
  Assert.AreEqual('TMP(X:INTEGER)', Parsed('CREATE GLOBAL TEMPORARY TABLE TMP (X INTEGER) ON COMMIT DELETE ROWS;'));
  Assert.AreEqual('K(A:int)', Parsed('create table db.dbo.K (A int)'));
end;

procedure TSqlSchemaScriptTests.QuotedIdentifiers;
begin
  Assert.AreEqual('Bestell Position(Menge:int,Preis:money,Rabatt:decimal(5,2),Sag "Hallo":varchar(10),Ohne:int)',
    Parsed('create table "Bestell Position" ("Menge" int, [Preis] money, `Rabatt` decimal(5,2), ' +
    '"Sag ""Hallo""" varchar(10), Ohne int)'));
end;

procedure TSqlSchemaScriptTests.CommentsAndStringsAreSkipped;
begin
  Assert.AreEqual('NEU(A:int,C:varchar(10))', Parsed(
    '-- create table ALT (X int);'#13#10 +
    '/* create table AUCH_ALT (Y int); */'#13#10 +
    'create table NEU ( -- Kommentar, mit Komma'#13#10 +
    '  A int, /* B int, */'#13#10 +
    '  C varchar(10) default ''(, create table X (z int)'''#13#10 +
    ');'));
end;

procedure TSqlSchemaScriptTests.TableConstraintsAreNoColumns;
begin
  Assert.AreEqual('POS(ID:int,KUNDE_ID:int,index:int,key:varchar(30))', Parsed(
    'create table POS ('#13#10 +
    '  ID int,'#13#10 +
    '  KUNDE_ID int,'#13#10 +
    '  constraint PK_POS primary key (ID),'#13#10 +
    '  primary key (ID),'#13#10 +
    '  foreign key (KUNDE_ID) references KUNDE (ID) on delete cascade,'#13#10 +
    '  unique (KUNDE_ID, ID),'#13#10 +
    '  check (ID > 0),'#13#10 +
    '  index IX_POS (KUNDE_ID),'#13#10 +
    '  key IX2 (ID),'#13#10 +
    '  KEY (ID),'#13#10 +
    '  "index" int,'#13#10 +
    '  key varchar(30)'#13#10 +
    ');'));
end;

procedure TSqlSchemaScriptTests.ColumnAttributesEndTheType;
begin
  Assert.AreEqual('T(A:int,B:varchar(20),C:int,D:varchar(40),E:int unsigned,F:int,G:timestamp with time zone,' +
    'H:timestamp(3) without time zone,I:character varying(30),J:double precision,K:varchar2(40 char),L:text[],' +
    'M:int,N:,O:)', Parsed(
    'create table T ('#13#10 +
    '  A int not null primary key,'#13#10 +
    '  B varchar(20) collate de_DE,'#13#10 +
    '  C int identity(1,1),'#13#10 +
    '  D varchar(40) character set UTF8,'#13#10 +
    '  E int unsigned auto_increment,'#13#10 +
    '  F int references KUNDE (ID),'#13#10 +
    '  G timestamp with time zone default now(),'#13#10 +
    '  H timestamp(3) without time zone,'#13#10 +
    '  I character varying(30),'#13#10 +
    '  J double precision,'#13#10 +
    '  K varchar2(40 char),'#13#10 +
    '  L text[],'#13#10 +
    '  M int generated always as identity,'#13#10 +
    '  N computed by (A + C),'#13#10 +
    '  O as (A * 2)'#13#10 +
    ');'));
end;

procedure TSqlSchemaScriptTests.AlterTableAddsColumns;
begin
  Assert.AreEqual('KUNDE(ID:int,EMAIL:varchar(100),TELEFON:varchar(30),PLZ:varchar(5),ORT:varchar(40),A1:int,' +
    'A2:int,LAND:char(2)) +FREMD(Y:int) Z(Q:int)', Parsed(
    'create table KUNDE (ID int);'#13#10 +
    'alter table KUNDE add EMAIL varchar(100);'#13#10 +
    'ALTER TABLE KUNDE ADD COLUMN TELEFON varchar(30) not null, ADD INDEX IX_T (TELEFON);'#13#10 +
    'alter table KUNDE add (PLZ varchar(5), ORT varchar(40));'#13#10 +
    'alter table KUNDE add A1 int, A2 int;'#13#10 +
    'alter table KUNDE add constraint UQ unique (EMAIL);'#13#10 +
    'alter table KUNDE drop column X, add LAND char(2);'#13#10 +
    'alter table KUNDE add EMAIL varchar(200);'#13#10 +
    'alter table FREMD add Y int'#13#10 +
    'create table Z (Q int);'));
end;

procedure TSqlSchemaScriptTests.CreateViewNeedsColumnList;
begin
  Assert.AreEqual('V_KUNDE(KNR:,KNAME:) V2(A:)', Parsed(
    'create view V_KUNDE (KNR, KNAME) as select ID, NAME from KUNDE;'#13#10 +
    'create or replace view V_OHNE as select ID from KUNDE;'#13#10 +
    'CREATE OR ALTER VIEW V2 (A) AS SELECT 1 FROM RDB$DATABASE;'));
end;

procedure TSqlSchemaScriptTests.LaterDefinitionInScriptWins;
begin
  Assert.AreEqual('kunde(B:int) X(C:int)', Parsed(
    'create table KUNDE (A int); create table X (C int); create table kunde (B int);'));
end;

procedure TSqlSchemaScriptTests.FirebirdScript;
begin
  Assert.AreEqual('KUNDE(ID:INTEGER,NAME:DM_NAME,VOLL:,PLZ:VARCHAR(5)) LOG(TEXT_:BLOB SUB_TYPE 1 SEGMENT SIZE 80)',
    Parsed(
    'SET SQL DIALECT 3;'#13#10 +
    'CREATE DOMAIN DM_NAME AS VARCHAR(40) CHARACTER SET UTF8;'#13#10 +
    'CREATE GENERATOR GEN_KUNDE_ID;'#13#10 +
    'CREATE TABLE KUNDE ('#13#10 +
    '  ID INTEGER NOT NULL,'#13#10 +
    '  NAME DM_NAME NOT NULL,'#13#10 +
    '  VOLL COMPUTED BY (NAME || '' '' || ID),'#13#10 +
    '  CONSTRAINT PK_KUNDE PRIMARY KEY (ID)'#13#10 +
    ');'#13#10 +
    'SET TERM ^ ;'#13#10 +
    'CREATE OR ALTER PROCEDURE P_X RETURNS (A INTEGER) AS'#13#10 +
    'BEGIN'#13#10 +
    '  SELECT ID FROM KUNDE INTO :A;'#13#10 +
    '  SUSPEND;'#13#10 +
    'END^'#13#10 +
    'SET TERM ; ^'#13#10 +
    'RECREATE TABLE LOG (TEXT_ BLOB SUB_TYPE 1 SEGMENT SIZE 80);'#13#10 +
    'ALTER TABLE KUNDE ADD PLZ VARCHAR(5);'));
end;

procedure TSqlSchemaScriptTests.SqlServerScript;
begin
  Assert.AreEqual('Kunde(Id:int,Name:nvarchar(50),Angelegt:datetime2(7),Email:nvarchar(100),Telefon:varchar(30))',
    Parsed(
    'CREATE TABLE [dbo].[Kunde]('#13#10 +
    #9'[Id] [int] IDENTITY(1,1) NOT NULL,'#13#10 +
    #9'[Name] [nvarchar](50) NULL,'#13#10 +
    #9'[Angelegt] [datetime2](7) NOT NULL CONSTRAINT [DF_Kunde_Angelegt] DEFAULT (getdate()),'#13#10 +
    ' CONSTRAINT [PK_Kunde] PRIMARY KEY CLUSTERED ([Id] ASC) WITH (PAD_INDEX = OFF) ON [PRIMARY]'#13#10 +
    ') ON [PRIMARY]'#13#10 +
    'GO'#13#10 +
    'ALTER TABLE [dbo].[Kunde] ADD [Email] [nvarchar](100) NULL, [Telefon] [varchar](30) NULL'#13#10 +
    'GO'#13#10 +
    'ALTER TABLE [dbo].[Kunde]  WITH CHECK ADD  CONSTRAINT [FK_X] FOREIGN KEY([Id]) REFERENCES [dbo].[Y] ([Id])'#13#10 +
    'GO'#13#10));
end;

procedure TSqlSchemaScriptTests.MySqlScript;
begin
  Assert.AreEqual('artikel(id:INT(11) UNSIGNED,titel:VARCHAR(200),preis:DECIMAL(10,2),status:ENUM(''neu'',''alt''))',
    Parsed(
    'CREATE TABLE IF NOT EXISTS `shop`.`artikel` ('#13#10 +
    '  `id` INT(11) UNSIGNED NOT NULL AUTO_INCREMENT,'#13#10 +
    '  `titel` VARCHAR(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT ''Titel, kurz'','#13#10 +
    '  `preis` DECIMAL(10,2) NOT NULL DEFAULT ''0.00'','#13#10 +
    '  `status` ENUM(''neu'',''alt'') DEFAULT ''neu'','#13#10 +
    '  PRIMARY KEY (`id`),'#13#10 +
    '  UNIQUE KEY `uq_titel` (`titel`),'#13#10 +
    '  KEY `ix_preis` (`preis`) USING BTREE,'#13#10 +
    '  FULLTEXT KEY `ft` (`titel`)'#13#10 +
    ') ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4;'));
end;

procedure TSqlSchemaScriptTests.PostgreSqlScript;
begin
  Assert.AreEqual('Bestellung(id:serial,kunde_id:integer,Betrag:numeric(12,2),tags:text[],' +
    'erstellt:timestamp with time zone,key:varchar(50),notiz:text)', Parsed(
    'CREATE TABLE public."Bestellung" ('#10 +
    '    id serial PRIMARY KEY,'#10 +
    '    kunde_id integer NOT NULL REFERENCES kunde(id),'#10 +
    '    "Betrag" numeric(12,2),'#10 +
    '    tags text[],'#10 +
    '    erstellt timestamp with time zone DEFAULT now(),'#10 +
    '    key varchar(50)'#10 +
    ');'#10 +
    'CREATE FUNCTION f() RETURNS trigger AS $$'#10 +
    'BEGIN'#10 +
    '  CREATE TABLE innen (x int);'#10 +
    '  RETURN NEW;'#10 +
    'END;'#10 +
    '$$ LANGUAGE plpgsql;'#10 +
    'ALTER TABLE ONLY public."Bestellung" ADD COLUMN IF NOT EXISTS notiz text;'#10));
end;

procedure TSqlSchemaScriptTests.SqliteScript;
begin
  Assert.AreEqual('notiz(id:INTEGER,titel:,inhalt:TEXT)', Parsed(
    'CREATE TABLE IF NOT EXISTS notiz ('#10 +
    '  id INTEGER PRIMARY KEY AUTOINCREMENT,'#10 +
    '  titel,'#10 +
    '  inhalt TEXT NOT NULL DEFAULT '''','#10 +
    '  FOREIGN KEY (id) REFERENCES x(id)'#10 +
    ') WITHOUT ROWID;'));
end;

procedure TSqlSchemaScriptTests.OracleScript;
begin
  Assert.AreEqual('EMP(EMPNO:NUMBER(4,0),ENAME:VARCHAR2(10 BYTE),HIREDATE:DATE,SAL:NUMBER(7,2),COMM:NUMBER(7,2))',
    Parsed(
    'CREATE TABLE "SCOTT"."EMP"'#13#10 +
    ' (	"EMPNO" NUMBER(4,0) NOT NULL ENABLE,'#13#10 +
    #9'"ENAME" VARCHAR2(10 BYTE),'#13#10 +
    #9'"HIREDATE" DATE,'#13#10 +
    #9' CONSTRAINT "PK_EMP" PRIMARY KEY ("EMPNO") USING INDEX ENABLE'#13#10 +
    ' ) SEGMENT CREATION IMMEDIATE TABLESPACE "USERS";'#13#10 +
    'CREATE TABLE EMP_KOPIE AS SELECT * FROM EMP;'#13#10 +
    'ALTER TABLE "SCOTT"."EMP" ADD ("SAL" NUMBER(7,2), "COMM" NUMBER(7,2));'));
end;

procedure TSqlSchemaScriptTests.BrokenScriptsNeverFail;
begin
  Assert.AreEqual('', Parsed(''));
  Assert.AreEqual('', Parsed('create table'));
  Assert.AreEqual('', Parsed('create table T ('));
  Assert.AreEqual('', Parsed('create table T (A int, B varchar(10) default ''offen'));
  Assert.AreEqual('U(B:int)', Parsed('create table T (A int; create table U (B int);'));
  Assert.AreEqual('', Parsed('alter table'));
  Assert.AreEqual('', Parsed('alter table T add'));
  Assert.AreEqual('', Parsed(')))(((,,,;;; select * from'));
  Assert.AreEqual('', Parsed('create table "offen (a int)'));
  Assert.AreEqual('', Parsed('/* nie geschlossen create table T (A int)'));
  Assert.AreEqual('', Parsed('create view V (A, as select 1'));
end;

{ TSqlSchemaTests }

procedure TSqlSchemaTests.LaterFileWinsAndAdditionsMerge;
var
  mSchema: ISqlSchema;
  mTable: TSqlTable;
begin
  mSchema := TSqlSchema.Create(
    TSqlSchemaScript.Parse('create table KUNDE (ID int, NAME varchar(40)); create table ORT (PLZ char(5));') +
    TSqlSchemaScript.Parse('create table kunde (ID bigint, VORNAME varchar(20));') +
    TSqlSchemaScript.Parse('alter table KUNDE add EMAIL varchar(100), ID int; alter table NEU add X int;'));
  Assert.AreEqual(3, mSchema.TableCount);
  Assert.IsTrue(mSchema.TryTable('Kunde', mTable));
  Assert.AreEqual('kunde(ID:bigint,VORNAME:varchar(20),EMAIL:varchar(100))', TablesText([mTable]));
  Assert.IsTrue(mSchema.TryTable('NEU', mTable));
  Assert.AreEqual('NEU(X:int)', TablesText([mTable]), 'Ergänzung ohne Tabelle: als Tabelle, nicht als Ergänzung');
  // Eine spätere Datei mit CREATE TABLE ersetzt auch die Ergänzung.
  mSchema := TSqlSchema.Create(TSqlSchemaScript.Parse('alter table A add X int;') +
    TSqlSchemaScript.Parse('create table A (Y int);'));
  Assert.IsTrue(mSchema.TryTable('A', mTable));
  Assert.AreEqual('A(Y:int)', TablesText([mTable]));
end;

procedure TSqlSchemaTests.ColumnTypeOfTableAndColumn;
var
  mSchema: ISqlSchema;
  mType: string;
begin
  mSchema := TSqlSchema.Create(TSqlSchemaScript.Parse(
    'create table KUNDE (ID integer, NAME varchar(40), VOLL computed by (NAME));'));
  Assert.IsTrue(mSchema.ColumnType('kunde', 'name', mType));
  Assert.AreEqual('varchar(40)', mType);
  Assert.IsTrue(mSchema.ColumnType('dbo.KUNDE', 'ID', mType));
  Assert.AreEqual('integer', mType);
  Assert.IsTrue(mSchema.ColumnType('KUNDE', 'VOLL', mType), 'Spalte ohne Typ ist bekannt');
  Assert.AreEqual('', mType);
  Assert.IsFalse(mSchema.ColumnType('KUNDE', 'FEHLT', mType));
  Assert.IsFalse(mSchema.ColumnType('FREMD', 'ID', mType));
  Assert.AreEqual('', mType);
end;

procedure TSqlSchemaTests.DescribeNamesTableAndType;
var
  mOld: TTextLanguage;
begin
  mOld := TDpccLocale.Language;
  try
    TDpccLocale.Use(TTextLanguage.German);
    Assert.AreEqual('Spalte von KUNDE: VARCHAR(40)', TSqlSchemaColumn.Describe('KUNDE', 'VARCHAR(40)'));
    Assert.AreEqual('Spalte von V_KUNDE', TSqlSchemaColumn.Describe('V_KUNDE', ''));
    TDpccLocale.Use(TTextLanguage.English);
    Assert.AreEqual('Column of KUNDE: VARCHAR(40)', TSqlSchemaColumn.Describe('KUNDE', 'VARCHAR(40)'));
  finally
    TDpccLocale.Use(mOld);
  end;
end;

{ TSqlSchemaSelectTests }

function ItemNames(const AItem: string): TArray<string>;
var
  mStar: Boolean;
begin
  Result := TDataFieldNames.SelectColumns('select ' + AItem, mStar);
end;

procedure TSqlSchemaSelectTests.TearDown;
begin
  // Schema freigeben, damit der erste Test kein Leck zeigt.
  FSchema := nil;
end;

procedure TSqlSchemaSelectTests.Setup;
begin
  FSchema := TSqlSchema.Create(TSqlSchemaScript.Parse(
    'create table KUNDE (ID int, NAME varchar(40));'#13#10 +
    'create table AUFTRAG (NR int, KUNDE_ID int, BETRAG numeric(10,2));'));
end;

function TSqlSchemaSelectTests.ColumnsOf(const ASql: string): string;
var
  mColumns: TArray<TSqlSchemaColumn>;
  mColumn: TSqlSchemaColumn;
  mParts: TArray<string>;
begin
  if not TSqlSchemaSelect.Columns(ASql, FSchema, ItemNames, mColumns) then
  begin
    Exit('-');
  end;
  mParts := nil;
  for mColumn in mColumns do
  begin
    if mColumn.Table = '' then
    begin
      mParts := mParts + [mColumn.Name];
    end
    else
    begin
      mParts := mParts + [mColumn.Name + '@' + mColumn.Table + ':' + mColumn.TypeText];
    end;
  end;
  Result := string.Join(',', mParts);
end;

procedure TSqlSchemaSelectTests.StarGivesTableColumns;
begin
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40)', ColumnsOf('select * from KUNDE where ID = :Id'));
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40)', ColumnsOf('SELECT * FROM kunde k'));
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40)', ColumnsOf('select * from dbo.[KUNDE]'));
end;

procedure TSqlSchemaSelectTests.QualifiedStarStandsInPlace;
begin
  Assert.AreEqual('NR,ID@KUNDE:int,NAME@KUNDE:varchar(40),SUMME', ColumnsOf(
    'select a.NR, k.*, a.BETRAG as SUMME from AUFTRAG a join KUNDE k on k.ID = a.KUNDE_ID'));
end;

procedure TSqlSchemaSelectTests.StarOverJoinTakesTablesInOrder;
begin
  Assert.AreEqual('NR@AUFTRAG:int,KUNDE_ID@AUFTRAG:int,BETRAG@AUFTRAG:numeric(10,2),ID@KUNDE:int,' +
    'NAME@KUNDE:varchar(40)', ColumnsOf('select * from AUFTRAG a inner join KUNDE k on k.ID = a.KUNDE_ID'));
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40),NR@AUFTRAG:int,KUNDE_ID@AUFTRAG:int,' +
    'BETRAG@AUFTRAG:numeric(10,2)', ColumnsOf('select * from KUNDE, AUFTRAG'));
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40),NR@AUFTRAG:int,KUNDE_ID@AUFTRAG:int,' +
    'BETRAG@AUFTRAG:numeric(10,2)', ColumnsOf('select * from KUNDE k left outer join AUFTRAG a using (ID)'));
end;

procedure TSqlSchemaSelectTests.QualifierByTableName;
begin
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40)', ColumnsOf('select KUNDE.* from KUNDE'));
end;

procedure TSqlSchemaSelectTests.UnknownTableGivesNothingFromStar;
begin
  Assert.AreEqual('EINS', ColumnsOf('select *, 1 as EINS from KUNDE k join FREMD f on f.X = k.ID'));
  Assert.AreEqual('NAME', ColumnsOf('select f.*, k.NAME from KUNDE k join FREMD f on f.X = k.ID'));
  Assert.AreEqual('', ColumnsOf('select * from FREMD'));
  Assert.AreEqual('', ColumnsOf('select x.* from KUNDE k'), 'Alias ohne Quelle');
  Assert.AreEqual('', ColumnsOf('select * from LIEFERANT_PROC(1) p'), 'Prozedur bzw. Tabellenfunktion');
end;

procedure TSqlSchemaSelectTests.SubqueryIsUnknown;
begin
  Assert.AreEqual('', ColumnsOf('select * from (select ID from KUNDE) x'));
  Assert.AreEqual('ID', ColumnsOf('select x.*, k.ID from (select 1 as A from KUNDE) x, KUNDE k'));
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40)',
    ColumnsOf('select k.* from KUNDE k join (select KUNDE_ID from AUFTRAG) s on s.KUNDE_ID = k.ID'));
end;

procedure TSqlSchemaSelectTests.NoStarOrNoSchemaGivesFalse;
var
  mColumns: TArray<TSqlSchemaColumn>;
begin
  Assert.AreEqual('-', ColumnsOf('select ID, NAME from KUNDE'));
  Assert.AreEqual('-', ColumnsOf('select count(*) from KUNDE'));
  Assert.AreEqual('-', ColumnsOf(''));
  Assert.IsFalse(TSqlSchemaSelect.Columns('select * from KUNDE', nil, ItemNames, mColumns));
  Assert.AreEqual(0, Integer(Length(mColumns)));
end;

procedure TSqlSchemaSelectTests.ModifiersHintsAndClauses;
begin
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40)', ColumnsOf('select distinct first 10 * from KUNDE'));
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40)',
    ColumnsOf('select * from KUNDE as k with (nolock) where k.ID > 0 order by k.NAME'));
  Assert.AreEqual('ID@KUNDE:int,NAME@KUNDE:varchar(40),M',
    ColumnsOf('select *, (select max(NR) from AUFTRAG) as M from KUNDE -- Kommentar'));
end;

initialization
  TDUnitX.RegisterTestFixture(TSqlSchemaScriptTests);
  TDUnitX.RegisterTestFixture(TSqlSchemaTests);
  TDUnitX.RegisterTestFixture(TSqlSchemaSelectTests);

end.
