///|
/// A report contains Unicode scalar positions (zero-based index, one-based line/column).
#derive(Eq, ToJson)
pub(all) struct Finding {
  index : Int32
  line : Int32
  column : Int32
  codepoint : Int32
  level : String
  rule : String
}

///|
#derive(ToJson)
pub(all) struct Report {
  scalar_count : Int32
  mongolian_letters : Int32
  info_count : Int32
  review_count : Int32
  findings : Array[Finding]
}

///|
fn mongolian_letter(c : Int32) -> Bool {
  (c >= 0x1820 && c <= 0x1878) ||
  (c >= 0x1880 && c <= 0x18AA && c != 0x1885 && c != 0x1886 && c != 0x18A9)
}

///|
fn fvs(c : Int32) -> Bool {
  c == 0x180B || c == 0x180C || c == 0x180D || c == 0x180F
}

///|
fn private_use(c : Int32) -> Bool {
  (c >= 0xE000 && c <= 0xF8FF) ||
  (c >= 0xF0000 && c <= 0xFFFFD) ||
  (c >= 0x100000 && c <= 0x10FFFD)
}

///|
fn cyrillic(c : Int32) -> Bool {
  (c >= 0x0400 && c <= 0x052F) ||
  (c >= 0x2DE0 && c <= 0x2DFF) ||
  (c >= 0xA640 && c <= 0xA69F) ||
  (c >= 0x1E030 && c <= 0x1E08F)
}

///|
fn classify(
  c : Int32,
  previous : Int32,
  next : Int32,
  at_start : Bool,
) -> (String, String)? {
  if fvs(c) {
    if mongolian_letter(previous) {
      Some(("info", "FVS_PRESENT"))
    } else {
      Some(("review", "FVS_WITHOUT_IMMEDIATE_MONGOLIAN_BASE"))
    }
  } else if c == 0x180E {
    if mongolian_letter(next) {
      Some(("info", "MVS_PRESENT"))
    } else {
      Some(("review", "MVS_WITHOUT_FOLLOWING_MONGOLIAN_LETTER"))
    }
  } else if c == 0x202F {
    Some(("info", "NNBSP_PRESENT"))
  } else if private_use(c) {
    Some(("review", "PRIVATE_USE"))
  } else if cyrillic(c) {
    Some(("info", "CYRILLIC_PRESENT"))
  } else if c == 0xFFFD {
    Some(("review", "REPLACEMENT_CHARACTER"))
  } else if c == 0xFEFF && at_start {
    Some(("info", "LEADING_BOM"))
  } else if c == 0x200C || c == 0x200D || c == 0x034F {
    Some(("info", "JOIN_OR_GRAPHEME_CONTROL"))
  } else if (c >= 0x202A && c <= 0x202E) ||
    (c >= 0x2066 && c <= 0x2069) ||
    c == 0x061C ||
    c == 0x200E ||
    c == 0x200F {
    Some(("review", "BIDI_CONTROL"))
  } else if c == 0x200B || c == 0x2060 || c == 0xFEFF || c == 0x00AD {
    Some(("review", "INVISIBLE_FORMAT"))
  } else if (c < 0x20 && c != 9 && c != 10 && c != 13) ||
    (c >= 0x7F && c <= 0x9F) {
    Some(("review", "CONTROL_CHARACTER"))
  } else {
    None
  }
}

///|
/// Audits a string without normalizing, changing or returning its text.
pub fn audit(input : String) -> Report {
  let scalars : Array[Int32] = []
  for ch in input {
    scalars.push(ch.to_int())
  }
  let findings : Array[Finding] = []
  let mut count = 0
  let mut info_count = 0
  let mut review_count = 0
  let mut line = 1
  let mut column = 1
  for i in 0..<scalars.length() {
    let c = scalars[i]
    let previous = if i == 0 { -1 } else { scalars[i - 1] }
    let next = if i + 1 == scalars.length() { -1 } else { scalars[i + 1] }
    if mongolian_letter(c) {
      count += 1
    }
    match classify(c, previous, next, i == 0) {
      Some((level, rule)) => {
        if level == "review" {
          review_count += 1
        } else {
          info_count += 1
        }
        findings.push({ index: i, line, column, codepoint: c, level, rule, })
      }
      None => ()
    }
    if c == 13 {
      line += 1
      column = 1
    } else if c == 10 {
      if previous != 13 {
        line += 1
      }
      column = 1
    } else {
      column += 1
    }
  }
  {
    scalar_count: scalars.length(),
    mongolian_letters: count,
    info_count,
    review_count,
    findings,
  }
}
