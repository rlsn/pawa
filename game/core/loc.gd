class_name Loc
## Languages. The English text is the key; i18n/<lang>.json holds the rest.
## Placeholders are {0}, {1}... so translators can reorder them.
const LANGS := [["en", "English"], ["zh", "简体中文"], ["ja", "日本語"]]
static var lang := "en"
static var dict := {}
static var missing := {}
static var names := {}              # file -> Font: wide coverage, fetched only when a player's name needs it

static func t(s: String) -> String:
	if lang == "en" or s == "": return s
	if dict.has(s): return dict[s]
	missing[s] = true
	return s

static func f(s: String, a: Array) -> String: return t(s).format(a)

static func pot(n: String) -> String:
	## Potential names are saved in English as "<Kind> <Noun>".
	if lang == "en" or dict.has(n): return t(n)
	var i := n.find(" ")
	return t(n) if i < 0 else t(n.left(i)) + (" " if lang == "en" else "") + t(n.substr(i + 1))

static func detect() -> String:
	var l := OS.get_locale().to_lower()
	if OS.has_feature("web"): l = str(JavaScriptBridge.eval("(navigator.languages&&navigator.languages[0])||navigator.language||'en'", true)).to_lower()
	return "zh" if l.begins_with("zh") else ("ja" if l.begins_with("ja") else "en")

static func set_lang(l: String) -> void:
	lang = l if l in ["en", "zh", "ja"] else "en"
	dict = {} if lang == "en" else JSON.parse_string(FileAccess.get_file_as_string("res://i18n/%s.json" % lang))
	Kit.reset_fonts()

static func names_file(c: int) -> String: return "names_kr.woff2" if (c >= 0x1100 and c < 0x1200) or (c >= 0x3130 and c < 0x3190) or (c >= 0xAC00 and c < 0xD7B0) else "names.woff2"
