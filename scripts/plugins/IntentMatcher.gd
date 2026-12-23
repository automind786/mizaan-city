extends RefCounted

# groups: [[synonyms], [synonyms]] -> each group needs one hit in the same alternative
static func matches(transcript: String, groups: Array) -> bool:
	for alt in transcript.to_lower().split("|", false):
		var words := _clean(alt).split(" ", false)
		var all_hit := true
		for group in groups:
			if not _any(words, group):
				all_hit = false
				break
		if all_hit:
			return true
	return false

static func _clean(s: String) -> String:
	var out := ""
	for c in s:
		out += c if (c >= "a" and c <= "z") else " "
	return out

static func _any(words: PackedStringArray, group: Array) -> bool:
	for w in words:
		for k in group:
			if _close(w, k):
				return true
	return false

static func _close(w: String, k: String) -> bool:
	if w == k:
		return true
	if k.length() <= 3 or w.length() < 3:
		return false
	if _sound(w) == _sound(k) and _sound(k).length() >= 3:
		return true
	return _distance(w, k) <= (1 if k.length() <= 5 else 2)

# Rough Indian-English sound key: v=w, z=j, ph=f, vowels after first letter ignored
static func _sound(s: String) -> String:
	var t := s.replace("ph", "f").replace("w", "v").replace("z", "j")
	var out := t.left(1)
	for c in t.substr(1):
		if not "aeiouyh".contains(c) and c != out.right(1):
			out += c
	return out

static func _distance(a: String, b: String) -> int:
	var prev := range(b.length() + 1)
	for i in a.length():
		var cur := [i + 1]
		for j in b.length():
			var cost := 0 if a[i] == b[j] else 1
			cur.append(mini(mini(cur[j] + 1, prev[j + 1] + 1), prev[j] + cost))
		prev = cur
	return prev[b.length()]
