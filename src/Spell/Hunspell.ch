// A Hunspell dictionary (docs/spell.md "The engine"): the affix file's rules and the word list's stems with their flags, as
// browsers and office suites read them. A word is right when the list has it, or it is a stem with one suffix, one
// prefix, or both (cross products), or two suffixes, an affix's own flags allowing the other (twofold affixes); or a
// compound COMPOUNDRULE allows (ordinals: 21st); or its pieces between BREAK points are; in any case the stem allows
// ("Paris" right, "paris" not; "the" also "The" and "THE"). Suggestions are Hunspell's: the REP table's common
// misspellings, MAP's related letters (accents), letters swapped, moved, missing, extra or mistyped (TRY), two words run
// together, then stems near by n-grams with their affixed forms, and by sound (PHONE); ranked by a weighted edit
// distance. Loaded once, then only read: any number of threads may check at once. Not read: compounding by flags
// (COMPOUNDFLAG, COMPOUNDBEGIN...), complex prefixes and morphology. Honest.

include "Spell/Letters.ch"

namespace Spell
{
	alias Flag = int32;

	// One letter of an affix's condition: a set of letters, its complement, or any letter.
	struct ConditionPart
	{
		public Word m_Letters;
		public bool m_Negated;
		public bool m_Any;
	}

	struct AffixRule
	{
		public Flag m_Flag;
		public bool m_Prefix;
		public bool m_Cross;             // combines with an affix of the other kind
		public Word m_Strip;             // taken off the stem before the affix goes on
		public Word m_Affix;
		public Core::Array<ConditionPart> m_Condition;   // what the stem's end (a suffix) or start (a prefix) must be
		// The affix's own flags (twofold affixes): a second suffix or a prefix it takes, NEEDAFFIX (the affixed form needs
		// another affix), CIRCUMFIX (a prefix and a suffix that come together), ONLYINCOMPOUND.
		public Core::Array<Flag> m_Continuation;
	}

	// REP (`m_From` is often written for `m_To`: "f" for "ph"; `m_To` may hold spaces: "a lot"), ICONV and OCONV.
	struct Replacement
	{
		public Word m_From;
		public Word m_To;
		public bool m_AtStart;
		public bool m_AtEnd;
	}

	// One step of a COMPOUNDRULE: a part with this flag, once, any number of times or at most once.
	struct CompoundStep
	{
		public Flag m_Flag;
		public int32 m_Times;
	}

	// A word of the list with its flags; homonyms (the same word twice) chain through m_Next.
	struct StemEntry
	{
		public Word m_Word;
		public Core::Array<Flag> m_Flags;
		public int64 m_Next;
	}

	// PHONE: aspell's phonetic rules (http://aspell.net/man-html/Phonetic-Code.html) - a search string with its
	// marks ("AH(AEIOUY)-^") and what it is written as ("" for "_") - in the affix file's order.
	struct PhoneTable
	{
		public Core::Array<Word> m_Search;
		public Core::Array<Word> m_Replace;
		public Core::HashMap<int32, int64> m_First;   // a letter -> its first rule
	}

	// How a word is looked up: for a suggestion (NOSUGGEST stems make none), and in a case its stem is not written in (a
	// KEEPCASE stem makes no such word, affixed or not).
	struct LookupMode
	{
		public bool m_Suggesting;
		public bool m_CaseChanged;
	}

	// A correction, how far it is from the word (hundredths of an edit; lower is nearer) and how many of the word's letters
	// it keeps in order (of two as near, the one that keeps more: a letter left out rather than one mistyped).
	struct Suggestion
	{
		public Core::String m_Text;
		public int32 m_Cost;
		public int32 m_Kept;
		public int32 m_Order;
	}

	const int32 c_Once = 0;
	const int32 c_Any = 1;
	const int32 c_Optional = 2;

	// NgramScore's options, as Hunspell's.
	const int32 c_LongerWorse = 1;
	const int32 c_AnyMismatch = 2;
	const int32 c_Weighted = 4;

	class HunspellDictionary
	{
		// Reads an affix file and a word list (UTF-8, ISO8859-1 or ISO8859-15, as the affix file's SET says); false with
		// `problem` (the file and line) when either cannot be used.
		public bool Load(Core::StringView aff, Core::StringView dic, Core::String& problem);
		public bool Check(const Word& word) const;
		// At most `most` corrections of `word`, best first, written in its case.
		public Core::Array<Suggestion> Suggest(const Word& word, int64 most) const;
		public int64 StemCount() const { return m_Entries.Count(); }

		// --- reading (HunspellRead.cf) ---
		private bool LoadText(Core::StringView aff, Core::StringView dic, Core::String& problem);
		private bool ReadAffixLine(const Core::Array<Core::StringView>& fields, Core::String& problem);
		private bool ReadAffixRule(const Core::Array<Core::StringView>& fields, Core::String& problem);
		private bool ReadCompoundRule(Core::StringView text, Core::String& problem);
		private void ReadMap(Core::StringView text);
		private void ReadWord(Core::StringView line);
		private Core::Array<Flag> ParseFlags(Core::StringView text) const;
		private Flag ParseFlag(Core::StringView text) const;
		private void IndexAffixes();

		// --- checking (HunspellRead.cf, HunspellAffixes.cf) ---
		private const StemEntry* FirstEntry(const Word& word) const;
		private const StemEntry* NextEntry(const StemEntry* entry) const;
		private bool Usable(const StemEntry& entry, const LookupMode& mode) const;
		private bool UsableAsRoot(const StemEntry& entry, const LookupMode& mode) const;
		private int32 FindPlain(const Word& word, const LookupMode& mode) const;
		private bool CheckConverted(const Word& word) const;
		private bool HasRootWith(const Word& root, Flag flag, const LookupMode& mode) const;
		private bool Matches(const AffixRule& rule, const Word& root) const;
		private bool Continues(const AffixRule& rule, Flag flag) const;
		private bool StemOfSuffix(const AffixRule& rule, const Word& word, Word& stem) const;
		private bool StemOfPrefix(const AffixRule& rule, const Word& word, Word& stem) const;
		private bool SuffixApplies(const AffixRule* prefix, const AffixRule& suffix, Flag continued) const;
		private bool HasRootTaking(const Word& stem, const AffixRule& suffix, const AffixRule* prefix, const LookupMode& mode) const;
		private bool Affixed(const Word& word, const LookupMode& mode) const;
		private bool ByPrefix(const Word& word, const LookupMode& mode) const;
		private bool BySuffix(const Word& word, const AffixRule* prefix, Flag continued, const LookupMode& mode) const;
		private bool ByTwoSuffixes(const Word& word, const AffixRule* prefix, const LookupMode& mode) const;
		private bool ByPrefixAndTwoSuffixes(const Word& word, const LookupMode& mode) const;
		private bool ByCompoundRule(const Word& word) const;
		private bool CompoundFrom(const Core::Array<CompoundStep>& rule, int64 step, const Word& word, int64 at) const;
		private bool PartHas(const Word& part, Flag flag) const;
		private bool ByBreaks(const Word& word) const;
		// Right as written, for a suggestion.
		private bool Known(const Word& word) const;

		// --- suggesting (HunspellSuggest.cf) ---
		private bool Correct(const Word& candidate, Word& written) const;
		private void Offer(const Word& candidate, int32 bonus, const Word& from, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void OfferWords(const Word& candidate, int32 bonus, bool asWritten, const Word& from, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void EditSuggestions(const Word& word, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void ReplacementSuggestions(const Word& word, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void MapSuggestions(const Word& word, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void MapFrom(const Word& word, int64 at, Word& candidate, int32 changes, int64& tries, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void SplitSuggestions(const Word& word, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void NgramSuggestions(const Word& word, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void PhoneticSuggestions(const Word& word, Core::Array<Suggestion>& found, Core::HashSet<Core::String>& seen) const;
		private void FormsOf(const StemEntry& entry, Core::Array<Word>& forms) const;
		private void CrossedForms(const StemEntry& entry, const AffixRule& suffix, const Word& form, Core::Array<Word>& forms) const;

		private Core::HashMap<Core::String, int64> m_Words;       // a word -> its first entry
		private Core::Array<StemEntry> m_Entries;
		private Core::Array<Word> m_LowerStems;                   // each entry's word in lower case, for n-grams
		private Core::Array<AffixRule> m_Rules;
		private Core::HashMap<int32, Core::Array<int64>> m_SuffixesByLast;   // a suffix's last letter -> its rules
		private Core::HashMap<int32, Core::Array<int64>> m_PrefixesByFirst;
		private Core::HashMap<int32, Core::Array<int64>> m_RulesByFlag;
		private Core::Array<int64> m_EmptySuffixes;
		private Core::Array<int64> m_EmptyPrefixes;
		private Core::HashMap<int64, bool> m_CrossOf;              // a PFX or SFX header's flag (x2, +1 a prefix) -> Y
		private Core::HashSet<int32> m_Continued;                  // the flags some affix's continuation names
		private Core::Array<Replacement> m_Replacements;
		private Core::Array<Replacement> m_InputConversions;      // ICONV: typographic apostrophes and the like
		private Core::Array<Replacement> m_OutputConversions;     // OCONV: how suggestions are written
		private Core::Array<Core::Array<CompoundStep>> m_CompoundRules;
		private Core::Array<Core::Array<Flag>> m_FlagAliases;     // AF: flag sets the word list names by number
		private Core::Array<Core::Array<Word>> m_Maps;            // MAP: letters (or "ss") that stand for one another
		private Core::Array<Word> m_Breaks;                       // BREAK: where a word is checked in pieces ("-", "^-")
		private PhoneTable m_Phone;
		private bool m_CompoundCountRead;
		private bool m_MapCountRead;
		private bool m_BreaksRead;
		private bool m_PhoneCountRead;
		private bool m_FullStrip;                                 // FULLSTRIP: an affix may take the whole stem's place
		private Word m_Try;                                       // TRY: the letters to try, commonest first
		private Core::String m_FlagKind;                          // "", "long", "num" or "UTF-8"
		private Flag m_NoSuggest;
		private Flag m_Forbidden;
		private Flag m_KeepCase;
		private Flag m_NeedAffix;
		private Flag m_OnlyInCompound;
		private Flag m_Circumfix;
		private int64 m_CompoundMin;
	}

	LookupMode ModeOf(bool suggesting, bool caseChanged);
	// `entry` carries `flag` (never 0, the flag a dictionary leaves unset).
	bool HasFlag(const StemEntry& entry, Flag flag);
	// The weighted distance from `word` to `candidate` (compared in lower case): a swap, a doubled or undoubled letter, a
	// vowel for a vowel and a neighboring key (QWERTY) cost less than another edit. In hundredths of an edit.
	int32 EditCost(const Word& word, const Word& candidate);
	// Hunspell's n-gram similarity of `b` to `a`: how many of `a`'s pieces of 1 to `n` letters `b` holds, less for a
	// length that differs (options c_LongerWorse, c_AnyMismatch, c_Weighted).
	int32 NgramScore(int64 n, const Word& a, const Word& b, int32 options);
	// How many letters `a` and `b` start with in common.
	int32 LeftCommon(const Word& a, const Word& b);
	// The longest common subsequence's length.
	int32 CommonSubsequence(const Word& a, const Word& b);
	// A suggestion of `written` for `word`, found as `order`th, `bonus` off its cost.
	Suggestion SuggestionOf(const Word& word, const Word& written, int32 bonus, int64 order);
	// Sorts suggestions best first (cost, the letters kept, then the order they were found) and keeps `most`.
	void RankSuggestions(Core::Array<Suggestion>& found, int64 most);
	// `word` with each place one of `table`'s texts starts, the longest, written as its replacement (ICONV, OCONV).
	Word ConvertedBy(const Core::Array<Replacement>& table, const Word& word);
	// The phonetic code of `word` (in capitals) by `table`'s rules, as aspell's and Hunspell's phonet makes it.
	Word PhoneticCode(const PhoneTable& table, const Word& word);
	// `text` (ISO8859-1, or ISO8859-15 when `latin9`) as UTF-8.
	Core::String LatinToUtf8(Core::StringView text, bool latin9);
}
