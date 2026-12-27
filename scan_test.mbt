///|
test "plain Mongolian" {
  let r = @audit.audit("ᠠᠪᠠ")
  inspect(r.scalar_count, content="3")
  inspect(r.mongolian_letters, content="3")
  inspect(r.findings.length(), content="0")
}

///|
test "FVS preserved and orphan flagged" {
  let r = @audit.audit("ᠠ\u180B \u180F")
  inspect(r.findings[0].level, content="info")
  inspect(r.findings[1].rule, content="FVS_WITHOUT_IMMEDIATE_MONGOLIAN_BASE")
}

///|
test "both suffix separators retained" {
  let r = @audit.audit("ᠠ\u180Eᠪ ᠠ\u202Fᠪ")
  inspect(r.findings[0].rule, content="MVS_PRESENT")
  inspect(r.findings[1].rule, content="NNBSP_PRESENT")
}

///|
test "mixed script and private use" {
  let r = @audit.audit("ᠠБ\uE001")
  inspect(r.findings[0].rule, content="CYRILLIC_PRESENT")
  inspect(r.findings[0].level, content="info")
  inspect(r.findings[1].rule, content="PRIVATE_USE")
}

///|
test "scalar indexes across astral character and CRLF" {
  let r = @audit.audit("😀\r\n\uE001")
  inspect(r.scalar_count, content="4")
  inspect(r.findings[0].index, content="3")
  inspect(r.findings[0].line, content="2")
  inspect(r.findings[0].column, content="1")
}

///|
test "BOM and invisible controls" {
  let r = @audit.audit("\uFEFFᠠ\u200D\u200B\u202E\uFFFD")
  inspect(r.findings[0].rule, content="LEADING_BOM")
  inspect(r.findings[1].rule, content="JOIN_OR_GRAPHEME_CONTROL")
  inspect(r.findings[2].rule, content="INVISIBLE_FORMAT")
  inspect(r.findings[3].rule, content="BIDI_CONTROL")
  inspect(r.findings[4].rule, content="REPLACEMENT_CHARACTER")
}

///|
test "empty input" {
  let r = @audit.audit("")
  inspect(r.scalar_count, content="0")
  inspect(r.findings.length(), content="0")
}

///|
test "leading MVS may be legitimate at a wrap boundary" {
  let r = @audit.audit("\u180Eᠠ")
  inspect(r.info_count, content="1")
  inspect(r.review_count, content="0")
}

///|
test "review is not an automatic modification or invalidation" {
  let r = @audit.audit("ᠠ\u180B\u180C\uE000\u202F")
  inspect(r.info_count, content="2")
  inspect(r.review_count, content="2")
  inspect(r.findings[1].rule, content="FVS_WITHOUT_IMMEDIATE_MONGOLIAN_BASE")
}

///|
test "supplementary private use with scalar location" {
  let r = @audit.audit("ᠠ\u{F0000}")
  inspect(r.scalar_count, content="2")
  inspect(r.findings[0].codepoint, content="983040")
  inspect(r.findings[0].column, content="2")
}
