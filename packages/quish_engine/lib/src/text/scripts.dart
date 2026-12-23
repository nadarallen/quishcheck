enum HostScript { latin, cyrillic, greek, armenian }

/// Returns the script for [rune], or `null` for neutral characters (digits,
/// hyphens, etc.) and scripts outside the mixed-script detector's scope.
HostScript? detectRuneScript(int rune) {
  if ((rune >= 0x0041 && rune <= 0x005A) ||
      (rune >= 0x0061 && rune <= 0x007A) ||
      (rune >= 0x00C0 && rune <= 0x00D6) ||
      (rune >= 0x00D8 && rune <= 0x00F6) ||
      (rune >= 0x00F8 && rune <= 0x024F) ||
      (rune >= 0x1E00 && rune <= 0x1EFF) ||
      (rune >= 0x2C60 && rune <= 0x2C7F) ||
      (rune >= 0xA720 && rune <= 0xA7FF)) {
    return HostScript.latin;
  }

  if ((rune >= 0x0400 && rune <= 0x052F) ||
      (rune >= 0x1C80 && rune <= 0x1C8F) ||
      (rune >= 0x2DE0 && rune <= 0x2DFF) ||
      (rune >= 0xA640 && rune <= 0xA69F)) {
    return HostScript.cyrillic;
  }

  if ((rune >= 0x0370 && rune <= 0x03FF) ||
      (rune >= 0x1F00 && rune <= 0x1FFF)) {
    return HostScript.greek;
  }

  if (rune >= 0x0530 && rune <= 0x058F) {
    return HostScript.armenian;
  }

  return null;
}

/// Returns true when [label] contains characters from two or more distinct
/// scripts among Latin, Cyrillic, Greek, and Armenian.
bool hasMixedScripts(String label) {
  HostScript? first;
  for (final rune in label.runes) {
    final script = detectRuneScript(rune);
    if (script == null) continue;
    if (first == null) {
      first = script;
    } else if (script != first) {
      return true;
    }
  }
  return false;
}
