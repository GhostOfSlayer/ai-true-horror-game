class_name L10n
extends RefCounted
## Η λογική του παιχνιδιού μένει στα ελληνικά. Η μετάφραση γίνεται μόνο εκεί που κάτι φαίνεται ή ακούγεται.
static var lang := "el"

static func t(s: String) -> String:
	if lang == "el" or s == "": return s
	return LangEn.T.get(s, s)
