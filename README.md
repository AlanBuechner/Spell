# Spell

Spelling for programs written in [C4](https://github.com/AlanBuechner/IED): a Hunspell engine, prose, code and Markdown
word splitting, the shipped English dictionaries (en_US, en_GB, en_CA, en_AU and software words), and the user's own
words in a file the program names. Windows and Linux.

```c4
include "Spell/Checker.ch"
include "Spell/UserWords.ch"

Spell::Checker checker;
Core::String error;
checker.LoadDictionary(Spell::DefaultDictionaryFolder().View(), Core::StringView("en_US"), error);
checker.LoadSoftwareWords(Spell::DefaultDictionaryFolder().View(), error);

Spell::UserWords words;
words.Open(FS::Path("words.txt"), error);
checker.SetUserWords(words.Words());

for (const Spell::Finding& finding : checker.Findings(text.View(), Spell::TextKind::Prose))
	Underline(finding.m_Start, finding.m_End);                               // bytes of `text`
Core::Array<Core::String> corrections = checker.Suggest(Core::StringView("recieve"), 5);   // "receive", ...
words.Add(Core::StringView("Zentrix"), error);                               // "Add to dictionary"
```

The API, the dictionaries and the engine's limits: [docs/spell.md](docs/spell.md).

## Using it as a Nuke package

Name the repository in the program's `nuke.toml`:

```toml
[dependencies]
Spell = { source = "https://github.com/AlanBuechner/Spell.git", version = "^0.1" }
```

A Nuke command pulls it into `packages/` and links it; the dictionaries are copied to `<bin>/dictionaries` beside every
program that uses it (`Spell::DefaultDictionaryFolder()`). Nuke and the C4 toolchain come with
[IED](https://github.com/AlanBuechner/IED); this repository is built with its `dev` toolchain.

To change Spell along with a program: `nuke package develop Spell`.

## Tests

In a clone:

```text
nuke test                      builds and runs the tests (Windows)
nuke test --system linux       builds the Linux test program on Windows (not run there)
```

On Linux, run the program the second command built, `build/bin/Development-linux-x64/Spell/Spell-tests`.

## Licenses

The code, the tests, `software.txt` and the documentation are under the [MIT license](LICENSE).

The dictionaries keep their own licenses, which travel with them:

| Files | From | License |
|---|---|---|
| `dictionaries/en_US`, `en_GB`, `en_CA`, `en_AU` | [SCOWL](http://wordlist.aspell.net/)'s English, packaged by [wooorm/dictionaries](https://github.com/wooorm/dictionaries) | `(MIT AND BSD)`: each folder's `LICENSE` |
| `dictionaries/english-accents.txt` | accented spellings from SCOWL 2020.12.07, and ones written by hand | SCOWL's, as in the folders' `LICENSE` |

The SCOWL word lists include The UK Advanced Cryptics Dictionary: Copyright (c) J Ross Beresford 1993-1999. All Rights
Reserved. They also include words from 12Dicts and ENABLE (public domain), WordNet 1.6 (Copyright 1997 by Princeton
University), VarCon (Copyright 2000-2016 by Kevin Atkinson, Copyright 2016 by Benjamin Titze) and Ispell (Copyright 1993,
Geoff Kuenning). The full notices are in each dictionary's `LICENSE`.
