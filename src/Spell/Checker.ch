// The spell checker an app holds (docs/spell.md "Checker"): Hunspell dictionaries loaded from a folder, several at once (a
// word any of them knows is right), word lists beside them - the shipped software words, the user's own, the ones ignored
// for now - and what they say of a word or a text. Dictionaries load once and are then only read; the word lists change
// between checks, so a checker used by several threads is guarded by the app.

include "Spell/DictionaryFiles.ch"
include "Spell/WordList.ch"

namespace Spell
{
	// The file beside the dictionaries that lists the software words, <folder>/software.txt.
	const char* c_SoftwareWordsFile = "software.txt";
	// The file beside the dictionaries with the English words written with accents (café, naïve): loaded with the first
	// English dictionary, when the folder has it.
	const char* c_EnglishAccentsFile = "english-accents.txt";

	// A misspelled word: the bytes of the text it is at (start up to end) and the word as written there.
	struct Finding
	{
		public Core::String m_Word;
		public int64 m_Start;
		public int64 m_End;
	}

	class Checker
	{
		[operator("create")] public void Init();

		// The dictionary `name` of `folder` ("en_US"; "en-gb" and "fr_FR" are found as DictionaryNamed says), added to those
		// loaded; false with `error` saying why. A dictionary loaded already is not read again. The first English one (en,
		// en_US, en-gb...) also brings <folder>/english-accents.txt, which a folder may leave out.
		public bool LoadDictionary(Core::StringView folder, Core::StringView name, Core::String& error);
		// Each of `names`; the ones that load stay loaded when another does not. False with `error` naming every one that failed.
		public bool LoadDictionaries(Core::StringView folder, const Core::Array<Core::String>& names, Core::String& error);
		// The words of the file at `path` (one a line, '#' starts a comment), right in any dictionary's language.
		public bool LoadWordFile(Core::StringView path, Core::String& error);
		// <folder>/software.txt, the terms of programming no dictionary has.
		public bool LoadSoftwareWords(Core::StringView folder, Core::String& error);
		// Words a caller knows (a language's keywords), one a line.
		public void AddWords(Core::StringView lines);
		// The user's own words, replacing the last ones: a word is listed as WordList reads it.
		public void SetUserWords(const Core::Array<Core::String>& words);
		// A word right until the checker is made again, and no suggestion. Not kept anywhere.
		public void Ignore(Core::StringView word);
		public void ClearIgnored();

		public int64 DictionaryCount() const { return m_Names.Count(); }
		// The names of the dictionaries loaded, as installed ("en_US").
		public const Core::Array<Core::String>& DictionaryNames() const { return m_Names; }

		// Whether `word` (one word, as written) is right: a listed word, any dictionary's, or one ignored. A text with no
		// letters in it is right.
		public bool IsCorrect(Core::StringView word) const;
		// At most `most` corrections of `word`, best first, written in its case.
		public Core::Array<Core::String> Suggest(Core::StringView word, int64 most) const;
		// The words of `text` that are wrong, in the order the text has them: prose as a browser checks it, code in the pieces
		// of its names, Markdown as both.
		public Core::Array<Finding> Findings(Core::StringView text, TextKind kind) const;

		private bool LoadEnglishAccents(Core::StringView folder, Core::String& error);

		private Speller m_Speller;
		private WordList* m_Words;     // the shipped and the caller's words
		private WordList* m_User;
		private WordList* m_Ignored;   // right, but never suggested: not in m_Speller
		private Core::Array<Core::String> m_Names;
		private bool m_AccentsLoaded;
	}
}
