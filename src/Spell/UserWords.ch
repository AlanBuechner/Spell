// The user's own words, one file every ToolSuite app shares (docs/spell.md "User words"): <config folder of "Shared">/words.txt,
// a word a line, '#' starts a comment (a line the user wrote by hand is kept as it is). A word added in one app is right in
// the others as soon as they Reload. Every write replaces the whole file atomically after reading it again, so two apps
// adding at once lose a word only in the moment between that read and the rename.

include "bedrock.ch"
include "AppKit/Folders.ch"

namespace Spell
{
	// The app name the shared folder is made with: ToolSuite/Shared next to ToolSuite/Notepad.
	const char* c_SharedAppName = "Shared";
	const char* c_UserWordsFile = "words.txt";

	// <config folder of "Shared">/words.txt of `environment`; empty when it names no base folder.
	FS::Path UserWordsPath(const AppKit::FolderEnvironment& environment);

	class UserWords
	{
		// Reads the file at `path`; a file that is not there is no words yet. False with `error` when it cannot be read.
		public bool Open(const FS::Path& path, Core::String& error);
		// `word` as one word of the list, written to the file; true when it is listed already. False with `error` when it
		// is no word (empty, with a space, a line break or '#') or the file cannot be written.
		public bool Add(Core::StringView word, Core::String& error);
		// Takes every line of `word` out of the file (the comment lines stay); true when it is not listed.
		public bool Remove(Core::StringView word, Core::String& error);
		// Listed exactly as `word` is written (not by the lists' case and ending rules: Checker does that).
		public bool Contains(Core::StringView word) const { return m_Words.ContainsAs(word); }
		// Reads the file again when another program changed it (its size or time): `changed` says whether it did.
		public bool Reload(bool& changed, Core::String& error);
		// The listed words in the file's order.
		public const Core::Array<Core::String>& Words() const { return m_Listed; }
		public const FS::Path& Path() const { return m_Path; }

		private bool ReadFile(Core::String& error);
		private bool WriteFile(Core::String& error);
		private void Index();
		private void Stamp();

		private FS::Path m_Path;
		private Core::Array<Core::String> m_Lines;   // the file's lines as they are, comments too
		private Core::Array<Core::String> m_Listed;
		private Core::HashSet<Core::String> m_Words;
		private bool m_Present;                       // the file was there when last read or written
		private int64 m_Size;
		private int64 m_ModifiedNs;
	}
}
