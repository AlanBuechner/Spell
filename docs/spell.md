# Spell

Spelling: a Hunspell engine, prose and code word splitting, the shipped English dictionaries and the user's own words.
Namespace `Spell`; it depends on Bedrock only. The engine and the word splitting are
[IED](https://github.com/AlanBuechner/IED)'s (`plugins/spell/code/spelling`, its docs `38-spell-check.md`), moved here and
extended.

```c4
include "Spell/Checker.ch"
include "Spell/UserWords.ch"

Spell::Checker checker;
Core::String error;
if (!checker.LoadDictionary(Spell::DefaultDictionaryFolder().View(), Core::StringView("en_US"), error)) { /* feature off, said once */ }
checker.LoadSoftwareWords(Spell::DefaultDictionaryFolder().View(), error);

Spell::UserWords words;
words.Open(FS::Path("words.txt"), error);                                    // the program chooses the file
checker.SetUserWords(words.Words());

for (const Spell::Finding& finding : checker.Findings(text.View(), Spell::TextKind::Prose))
	Underline(finding.m_Start, finding.m_End);                               // bytes of `text`
Core::Array<Core::String> corrections = checker.Suggest(Core::StringView("recieve"), 5);   // "receive", ...
words.Add(Core::StringView("Zentrix"), error);                               // "Add to dictionary"
```

## Checker (`Spell/Checker.ch`)

| Member | Meaning |
|---|---|
| `LoadDictionary(folder, name, error)` | `name` is found in `folder` as `DictionaryNamed` finds it (below) and added to the loaded ones; one loaded already is not read again; the first English one also reads `english-accents.txt` of the folder when it is there. False, with `error` naming the folder's dictionaries or the file and line that cannot be read |
| `LoadDictionaries(folder, names, error)` | each name; the ones that load stay loaded, `error` names every failure |
| `LoadSoftwareWords(folder, error)`, `LoadWordFile(path, error)` | a word file (`<folder>/software.txt` or any), one word a line, `#` starts a comment |
| `AddWords(lines)` | words a caller knows (a language's keywords) |
| `SetUserWords(words)` | the user's words, replacing the last list: `UserWords::Words()` |
| `Ignore(word)`, `ClearIgnored()` | right until cleared, never suggested; not kept anywhere |
| `IsCorrect(word)` | one word as written: any list, any dictionary, or ignored. A text with no letter (`2025`, empty) is right |
| `Suggest(word, most)` | at most `most` corrections, best first, in the word's case; the dictionaries' and the near listed words |
| `Findings(text, kind)` | the wrong words of `text` in its order: `Finding{m_Word, m_Start, m_End}`, bytes of the UTF-8 text (`m_Word` is the text's own bytes) |
| `DictionaryCount()`, `DictionaryNames()` | what is loaded; none loaded means every word not on a list is wrong, so a program turns checking off when nothing loads |

A word is right when **any** dictionary or word list knows it. Word lists take case and endings as IED's do: a word listed
in lower case is right in any case, an acronym too (`HTTP`: `Http` in `parseHttpRequest`), one with capitals as listed or in
capitals; each also with an English ending (`configs`, `tokenizing`, `mapped`, `GitHub's`). The checker's dictionaries are
only read once loaded; its word lists change (`AddWords`, `SetUserWords`, `Ignore`), so a checker used from more than one
thread is guarded by the program (check on one thread, or lock around the changes).

### What is checked (`Words.ch`)

`TextKind::Prose | Code | Markdown`:

- **Prose**, as a browser reads it: words of letters with inner apostrophes; one letter, words with digits (`MP3`, `x64`)
  and web and e-mail addresses are passed over; an ordinal (`21st`) is checked by the compound rules. A word hyphenated
  between letters is checked whole, then in pieces.
- **Code**: a name is checked in its pieces - cut at `_`, digits, a lower-to-upper turn (`parseHttp`) and an acronym's end
  (`HTTPServer`). Pieces under three letters (`m_`, `ws`) and capitals up to four letters (acronyms) are passed over, and so
  are escapes (`\n`, `\x41`), printf formats (`%lld`), Windows environment variables (`%APPDATA%`), numbers, hashes and a
  file's extension after a name and a dot. A name made of known words of four letters or more is right (`taskboard`; at most
  three parts). So `parseHttpReqest` finds `Reqest` and nothing else.
- **Markdown**: prose, but code spans and fenced blocks are code; link targets, reference definitions and HTML tags are
  passed over; in prose a piece of code (`file.ext`, `src/main`, `Core::String`) takes the code rules.

`WordSpan` (the engine's own result, used through `Speller::Misspelled`) also carries UTF-16 offsets, `m_Start`/`m_End`, for
a program that talks to something that counts them; `Finding` is bytes.

## Dictionaries

`dictionaries` is copied by the build (`[[project.copy]]`) to `<bin>/dictionaries` beside every program that depends on
Spell, test programs included; `Spell::DefaultDictionaryFolder()` is that folder (`Platform::ExecutablePath()`'s parent).
It holds:

| Folder / file | What | License |
|---|---|---|
| `en_US`, `en_GB`, `en_CA`, `en_AU` | SCOWL's English by wooorm's `dictionary-en*` packages (size 60, 2020-12-07: `mk-list --accents=strip en_GB-ise 60` and its siblings) in Hunspell form: `index.aff`, `index.dic` | `(MIT AND BSD)`: SCOWL's license, which gathers the public-domain 12Dicts and ENABLE word lists, WordNet's, UKACD's, VarCon's and Ispell's BSD terms. The text is the dictionary's own `LICENSE`; it must travel with the dictionary. `README.md` is the package's |
| `english-accents.txt` | English words and names written with their accents (`café`, `naïve`, `résumé`, `façade`, `fiancée`, `Zoë`, `Québec`): SCOWL's dictionaries are built with the accents stripped, so they only know `cafe` and `naive`. `Checker::LoadDictionary` loads it with the first English dictionary (`en`, `en_US`, `en-gb`...) when the folder has it, so every program gets it; both spellings are right. Endings and case as any word list (`cafés`, `Café`). Header of the file: SCOWL 2020.12.07's accent entries up to level 60 (UKACD's accents), a few common level 80 ones, and the spellings SCOWL lacks, written by hand | SCOWL's, as above |
| `software.txt` | Programming vocabulary no dictionary has: keywords and built-in names of common languages, abbreviations names are made of (`ctx`, `ptr`), terms (`initializer`), the web page's vocabulary, formats, protocols, processors, hashes, products | MIT, as the code |

Any other dictionary may be put in the folder: a folder `<name>/` with `index.aff` and `index.dic` (or `<name>.aff` and
`<name>.dic`), or the two files `<name>.aff` and `<name>.dic` as LibreOffice's come. Names match in any case with `-` for `_`
(`en-gb`), else by their language alone (`fr_FR` finds `fr`). `FindDictionaries(folders)` lists what folders hold (the
earlier folder wins on a name), `DictionaryNamed` finds one, `NamesOf` writes the list.

### The engine (`Hunspell.ch`)

A Hunspell dictionary read in C4: the affix file's `SET` (UTF-8, ISO8859-1, ISO8859-15), `FLAG` (one character, `long`,
`num`, `UTF-8`), `AF`, `TRY`, `REP`, `ICONV`, `OCONV`, `MAP`, `PHONE`, `BREAK`, `NOSUGGEST`, `FORBIDDENWORD`, `KEEPCASE`,
`NEEDAFFIX`, `CIRCUMFIX`, `FULLSTRIP`, `ONLYINCOMPOUND`, `COMPOUNDMIN`, `COMPOUNDRULE`, and `PFX`/`SFX` rules with strip,
affix, the affix's own flags (twofold affixes) and condition. Words are checked as Hunspell checks them (stem, one prefix,
one or two suffixes, cross products, compound rules, break points; case follows the stem: `the` is also `The` and `THE`,
`Paris` is not `paris`). Suggestions are Hunspell's: REP, MAP, swapped/moved/missing/extra/mistyped letters (TRY), two
words run together, n-grams over stems and their affixed forms, and by sound (PHONE), ranked by a weighted edit distance.
See IED's `docs/38-spell-check.md` "The engine" for the details.

**Limits**

- Not read: compounding by flags (`COMPOUNDFLAG`, `COMPOUNDBEGIN`, `COMPOUNDMIDDLE`, `COMPOUNDEND`... - German and Dutch need
  it), `COMPLEXPREFIXES` (two prefixes), `KEY`, `WORDCHARS`, `IGNORE` and morphology. Only English is shipped.
- Encodings: UTF-8, ISO8859-1 and ISO8859-15; another `SET` is refused with the line.
- Letters are the scripts the dictionaries use: ASCII, Latin-1, Latin Extended-A, Greek, Cyrillic and Latin Extended
  Additional's pairs; other scripts have no letter case.
- No grammar, no context: `their`/`there` are both right.
- A text that is not UTF-8 is read with U+FFFD for each stray byte.

## User words (`Spell/UserWords.ch`)

A file the program names (several programs may share one). UTF-8, one word a line, `#` starts a comment; lines the user
wrote by hand (comments, blank lines, notes after a word) are kept as they are.

| Member | Meaning |
|---|---|
| `Open(path, error)` | reads the file; one that is not there is no words |
| `Add(word, error)` | reads the file again, then adds the word and writes the whole file atomically (`FS::WriteFileAtomically`); true when it is listed already; refuses an empty word and one with a space, a line break or `#` |
| `Remove(word, error)` | takes the word's lines out; the comments stay |
| `Contains(word)` | listed exactly as written (the case and ending rules are `Checker`'s) |
| `Reload(changed, error)` | reads the file again when its size or time changed (another program wrote it) or it appeared or went |
| `Words()` | the listed words in the file's order |

A program calls `Reload` when its window gets focus and, when `changed`, `checker.SetUserWords(words.Words())` and checks
again. Two programs adding at the same moment can lose one word (each write replaces the file); `Add` and `Remove` read
first, so only the instant between that read and the rename is open.

## Speed

Measured by `nuke test Dist Spell --filter spell.bench` (Windows x64, Dist) - a Development build is about twice as slow:

| | |
|---|---|
| Load `en_US` (read, parse, index; 49,568 stems) | about 27 ms |
| Check a word, right or wrong | about 2 us |
| `Findings` of 9.7 KB of prose | about 1.5 ms |
| Five suggestions for a misspelled word | about 8.5 ms |

Loading is once per program start (on a thread of its own when a program wants its window sooner); `en_US` takes about
47 ms in a Development build and the four English dictionaries together about 0.2 s.

## Tests

`src/tests`: the engine (one small dictionary per Hunspell feature, edit costs, phonetic codes), word splitting (prose,
code, Markdown, word lists), the dictionary finder, `Checker` (two dictionaries at once, failures said, byte ranges, user
and ignored words, the shipped English from the test program's own `dictionaries` folder) and `UserWords` (a round trip,
kept comments, two programs, refusals), and the timings above.
