// The Hunspell dictionaries a folder holds (docs/spell.md "Dictionaries"): each a folder <name>/ holding index.aff and
// index.dic (or <name>.aff and <name>.dic), or the two files <name>.aff and <name>.dic as LibreOffice's dictionaries come.

include "bedrock.ch"

namespace Spell
{
	const char* c_DefaultLanguage = "en_US";

	struct InstalledDictionary
	{
		public Core::String m_Name;
		public Core::String m_Aff;     // the affix file's path
		public Core::String m_Dic;     // the word list's
	}

	// The folder beside the running program that the build puts the shipped dictionaries in: <bin>/dictionaries.
	FS::Path DefaultDictionaryFolder();
	// The dictionaries in `folders`, by name; of two with a name, the earlier folder's.
	Core::Array<InstalledDictionary> FindDictionaries(const Core::Array<Core::String>& folders);
	// The one of `installed` that `name` names: by its name in any case, '-' for '_' ("en-gb": en_GB), else by the
	// language alone ("fr_FR": fr); null when none does.
	const InstalledDictionary* DictionaryNamed(const Core::Array<InstalledDictionary>& installed, Core::StringView name);
	// "en_AU, en_GB, en_US" ("none" for none).
	Core::String NamesOf(const Core::Array<InstalledDictionary>& installed);
}
