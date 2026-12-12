// Letters as the spell checker sees them (docs/spell.md): a word is an array of code points; which code points are letters,
// and their case - ASCII, Latin-1, Latin Extended-A, Greek and Cyrillic, the scripts the dictionaries use. Honest.

include "bedrock.ch"

namespace Spell
{
	alias Word = Core::Array<int32>;

	// How a word is capitalized: "word", "Word", "WORD", or anything else ("McDonald", "iPhone").
	enum class Casing { Lower, Initial, Upper, Mixed }

	bool IsLetter(int32 c);
	bool IsDigit(int32 c);
	bool IsUpper(int32 c);
	bool IsLower(int32 c);
	int32 LowerOf(int32 c);
	int32 UpperOf(int32 c);

	// `text`'s code points (U+FFFD for a byte of no UTF-8 sequence).
	Word Decode(Core::StringView text);
	Core::String Encode(const Word& word);
	bool SameWord(const Word& a, const Word& b);
	// The code points from `start` up to `end`.
	Word Slice(const Word& word, int64 start, int64 end);
	bool StartsWithWord(const Word& word, const Word& start);
	bool EndsWithWord(const Word& word, const Word& end);

	Word Lowered(const Word& word);
	Word Uppered(const Word& word);
	// The first letter upper, the rest lower: "paris" and "PARIS" are "Paris".
	Word Titled(const Word& word);
	Casing CasingOf(const Word& word);
	// `word` (lower case) written as `casing` asks: Initial "The", Upper "THE"; Lower and Mixed keep it.
	Word Cased(const Word& word, Casing casing);
}
