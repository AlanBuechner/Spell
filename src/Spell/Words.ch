// The words of a text to check (docs/spell.md "What is checked"): prose as a browser reads it; code, where an identifier is its
// pieces (parseHttpRequest: parse, Http, Request; m_MaxViews: Max, Views; HTTPServer: HTTP, Server) and acronyms,
// escapes (\n), format specifiers (%lld), numbers and hashes are passed over; Markdown, whose code spans and fenced blocks
// are code and whose link targets and HTML tags are passed over. Web addresses and e-mail addresses are passed over in
// all three. Honest.

include "Spell/Letters.ch"

namespace Spell
{
	enum class TextKind { Prose, Code, Markdown }

	// A word where the text has it, in UTF-16 units (what a browser counts) and in bytes, and whether it is code's (a name may run
	// words together there: taskboard, keydown).
	struct WordSpan
	{
		public Word m_Word;
		public int64 m_Start;
		public int64 m_End;
		public int64 m_ByteStart;   // the same place as byte indices of the text
		public int64 m_ByteEnd;
		public bool m_Code;
	}

	// A run of letters, digits, underscores and inner apostrophes: the word it is as a whole (none when it holds '_' or
	// digits; "McDonald" is checked whole first) and, when that is not known, its pieces to check one by one.
	struct Token
	{
		public WordSpan m_Whole;
		public Core::Array<WordSpan> m_Parts;
	}

	Core::Array<Token> FindTokens(Core::StringView text, TextKind kind);
	// "prose", "code" or "markdown"; false for another name.
	bool TextKindNamed(Core::StringView name, TextKind& kind);
}
