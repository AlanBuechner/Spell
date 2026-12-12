// Words the dictionary lacks that are right all the same (docs/spell.md "Dictionaries"): the software words shipped
// with the suite, the user's (UserWords), and those a caller knows (a language's keywords). A word
// listed in lower case is right in any case ("config": "Config", "CONFIG"), and so is an acronym ("HTTP": "Http" in
// parseHttpRequest); one with capitals as listed or in capitals ("GitHub": "GITHUB"); each also with an English ending -
// "configs", "parsed", "tokenizing", "mapped". Honest.

include "Spell/Hunspell.ch"
include "Spell/Words.ch"

namespace Spell
{
	class WordList
	{
		public void Add(Core::StringView word);
		// One word a line; '#' starts a comment.
		public void AddLines(Core::StringView text);
		public bool Contains(const Word& word) const;
		// Listed exactly as `word` is written.
		public bool Has(Core::StringView word) const { return m_Written.ContainsAs(word); }
		public void Clear();
		public int64 Count() const { return m_Words.Count(); }
		// The listed words at most `most` (EditCost) from `word`, written in its case, as suggestions.
		public void Near(const Word& word, int32 most, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;

		private bool ContainsWritten(const Word& word) const;
		private bool ContainsStem(const Word& word, int64 ending, const char* restored) const;

		private Core::HashSet<Core::String> m_Written;
		private Core::HashSet<Core::String> m_Upper;     // each word in capitals
		private Core::Array<Word> m_Words;
	}

	// Dictionaries and word lists checking together: a word any of them knows is right.
	class Speller
	{
		public Core::Array<const HunspellDictionary*> m_Dictionaries;   // none: the lists alone
		public Core::Array<const WordList*> m_Lists;

		public bool IsKnown(const Word& word) const;
		// Words run together, as names in code are (taskboard, modelpicker, FORBIDDENWORD): at most `parts` known words of
		// four letters or more.
		public bool IsCompound(const Word& word, int32 parts) const;
		// The words of `text` it does not know: a token whole, or the pieces of it that are wrong; in code, a word run
		// together from known ones is known.
		public Core::Array<WordSpan> Misspelled(Core::StringView text, TextKind kind) const;

		private bool IsRight(const WordSpan& span) const;
		// At most `most` corrections, best first.
		public Core::Array<Core::String> Suggest(const Word& word, int64 most) const;
	}
}
