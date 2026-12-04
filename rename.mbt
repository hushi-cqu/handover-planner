// rename.mbt — 批量文件改名规划器核心逻辑。
//
// 设计原则：全部是纯函数（只做字符串处理），不触碰文件系统。
// 工具只生成「改名预览方案」，是否真的执行改名由使用者另行决定，
// 与「敏感操作先审批」的理念一致。

///|
/// 文件分类：按扩展名归类。
#derive(Eq, Debug)
pub enum Category {
  Image
  Document
  Audio
  Video
  Archive
  Code
  Other
}

///|
/// 分类的英文标签，用于拼进新文件名。
pub fn Category::label(self : Category) -> String {
  match self {
    Image => "image"
    Document => "document"
    Audio => "audio"
    Video => "video"
    Archive => "archive"
    Code => "code"
    Other => "other"
  }
}

///|
/// 文件名解析结果：原始名、主名（不含扩展名）、扩展名（已小写、无点）。
#derive(Eq, Debug)
pub struct NameParts {
  raw : String
  base : String
  ext : String
}

///|
/// 取字符数组的子段 [start, end)。
fn sub_chars(chars : Array[Char], start : Int32, end : Int32) -> Array[Char] {
  let out : Array[Char] = []
  let mut i = start
  while i < end && i < chars.length() {
    out.push(chars[i])
    i = i + 1
  }
  out
}

///|
/// 把单个字符转成小写（仅处理 ASCII，其余原样返回）。
fn to_lower_char(ch : Char) -> Char {
  if ch >= 'A' && ch <= 'Z' {
    Int32::unsafe_to_char(ch.to_int() + 32)
  } else {
    ch
  }
}

///|
/// 字符串转小写（仅处理 ASCII）。
fn lower_ascii(s : String) -> String {
  let out : Array[Char] = []
  for ch in s {
    out.push(to_lower_char(ch))
  }
  String::from_array(out)
}

///|
/// 解析文件名：以最后一个有效的 '.' 拆分主名与扩展名。
/// 「有效」指该点之前至少有一个非点字符：这样 .gitignore、..config 这类
/// 隐藏文件整体视为主名，而 .tar.gz 能正确拆出扩展名 gz。
/// 无扩展名时整体视为主名，扩展名为空字符串。
pub fn parse_name(raw : String) -> NameParts {
  let chars = raw.to_array()
  let n = chars.length()
  let mut dot = -1
  let mut seen_non_dot = false
  for i in 0..<n {
    if chars[i] == '.' {
      if seen_non_dot {
        dot = i
      }
    } else {
      seen_non_dot = true
    }
  }
  if dot <= 0 {
    NameParts::{ raw, base: raw, ext: "", }
  } else {
    let base = String::from_array(sub_chars(chars, 0, dot))
    let ext = lower_ascii(String::from_array(sub_chars(chars, dot + 1, n)))
    NameParts::{ raw, base, ext, }
  }
}

///|
/// 是否为隐藏文件名（以 '.' 开头，如 .gitignore、.env）。
pub fn is_hidden_name(raw : String) -> Bool {
  let chars = raw.to_array()
  chars.length() > 0 && chars[0] == '.'
}

///|
/// 按扩展名分类（扩展名应已小写）。
pub fn categorize(ext : String) -> Category {
  match ext {
    "jpg"
    | "jpeg"
    | "png"
    | "gif"
    | "webp"
    | "bmp"
    | "svg"
    | "heic"
    | "heif"
    | "tif"
    | "tiff"
    | "ico"
    | "avif" => Image
    "pdf"
    | "doc"
    | "docx"
    | "txt"
    | "md"
    | "xls"
    | "xlsx"
    | "ppt"
    | "pptx"
    | "csv"
    | "epub"
    | "rtf"
    | "odt"
    | "tex"
    | "log" => Document
    "mp3" | "wav" | "flac" | "ogg" | "m4a" | "aac" | "aiff" | "opus" => Audio
    "mp4" | "mkv" | "mov" | "avi" | "webm" | "flv" | "wmv" | "m4v" | "rmvb" =>
      Video
    "zip"
    | "rar"
    | "7z"
    | "tar"
    | "gz"
    | "xz"
    | "bz2"
    | "tgz"
    | "zst"
    | "iso" => Archive
    "mbt"
    | "py"
    | "js"
    | "ts"
    | "json"
    | "html"
    | "css"
    | "c"
    | "h"
    | "cpp"
    | "cc"
    | "hpp"
    | "cs"
    | "rs"
    | "go"
    | "java"
    | "rb"
    | "php"
    | "swift"
    | "kt"
    | "lua"
    | "sh"
    | "bash"
    | "yaml"
    | "yml"
    | "toml"
    | "xml"
    | "sql" => Code
    _ => Other
  }
}

///|
/// 是否为数字字符。
fn is_digit(ch : Char) -> Bool {
  ch >= '0' && ch <= '9'
}

///|
/// 读取从 start 开始的 len 个数字字符组成的整数；含非数字时返回 -1。
fn digits_to_int(chars : Array[Char], start : Int32, len : Int32) -> Int32 {
  let mut value = 0
  for i in 0..<len {
    let ch = chars[start + i]
    if !is_digit(ch) {
      return -1
    }
    value = value * 10 + (ch.to_int() - '0'.to_int())
  }
  value
}

///|
/// 是否为闰年（格里高利历规则：能被 4 整除但不能被 100 整除，或能被 400 整除）。
fn is_leap_year(year : Int32) -> Bool {
  (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

///|
/// 某年某月的天数；月份非法时返回 0。
fn days_in_month(year : Int32, month : Int32) -> Int32 {
  match month {
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    4 | 6 | 9 | 11 => 30
    2 => if is_leap_year(year) { 29 } else { 28 }
    _ => 0
  }
}

///|
/// 校验并规范化年月日（含每月天数与闰年校验，
/// 如 2024-02-30、2023-02-29、2024-04-31 都会被拒绝），
/// 合法时返回 "YYYY-MM-DD"，否则返回 ""。
fn normalize_date(year : Int32, month : Int32, day : Int32) -> String {
  if year < 1900 ||
    year > 2099 ||
    month < 1 ||
    month > 12 ||
    day < 1 ||
    day > days_in_month(year, month) {
    ""
  } else {
    let y = year.to_string()
    let m = if month < 10 { "0" + month.to_string() } else { month.to_string() }
    let d = if day < 10 { "0" + day.to_string() } else { day.to_string() }
    y + "-" + m + "-" + d
  }
}

///|
/// 在主名中查找日期片段，支持两种写法：
///   紧凑式：20240315（8 位连续数字）
///   分隔式：2024-03-15 或 2024_03_15
/// 找到时返回 (规范化日期, 起始下标, 结束下标)；找不到返回 ("", -1, -1)。
pub fn find_date(base : String) -> (String, Int32, Int32) {
  let chars = base.to_array()
  let n = chars.length()
  let mut i = 0
  while i < n {
    if is_digit(chars[i]) {
      // 先试分隔式：dddd S dd S dd（S 为 '-' 或 '_'）
      if i + 10 <= n &&
        (chars[i + 4] == '-' || chars[i + 4] == '_') &&
        chars[i + 7] == chars[i + 4] {
        let year = digits_to_int(chars, i, 4)
        let month = digits_to_int(chars, i + 5, 2)
        let day = digits_to_int(chars, i + 8, 2)
        let d = normalize_date(year, month, day)
        if d != "" {
          return (d, i, i + 10)
        }
      }
      // 再试紧凑式：dddddddd
      if i + 8 <= n {
        let year = digits_to_int(chars, i, 4)
        let month = digits_to_int(chars, i + 4, 2)
        let day = digits_to_int(chars, i + 6, 2)
        let d = normalize_date(year, month, day)
        if d != "" {
          return (d, i, i + 8)
        }
      }
    }
    i = i + 1
  }
  ("", -1, -1)
}

///|
/// 删除字符串中 [start, end) 段（按字符下标）。
fn remove_range(s : String, start : Int32, end : Int32) -> String {
  let chars = s.to_array()
  let out : Array[Char] = []
  for i in 0..<chars.length() {
    if i < start || i >= end {
      out.push(chars[i])
    }
  }
  String::from_array(out)
}

///|
/// 判断字符是否为分隔符/乱字符：空格、常见标点都会被折叠成下划线。
fn is_separator(ch : Char) -> Bool {
  match ch {
    ' '
    | '_'
    | '-'
    | '.'
    | '('
    | ')'
    | '['
    | ']'
    | '{'
    | '}'
    | '#'
    | '@'
    | '!'
    | '$'
    | '%'
    | '^'
    | '&'
    | '*'
    | '+'
    | '='
    | '\''
    | '"'
    | '<'
    | '>'
    | '?'
    | '/'
    | '\\'
    | '|'
    | '~'
    | '`'
    | ';'
    | ':'
    | ',' => true
    _ => false
  }
}

///|
/// 清理主名：把空格和乱字符折叠成单个下划线，去掉首尾下划线。
/// 字母、数字与中文等非 ASCII 字符原样保留。清理后可能为空字符串。
pub fn sanitize_base(base : String) -> String {
  let out : Array[Char] = []
  let mut pending_sep = false
  for ch in base {
    if is_separator(ch) {
      pending_sep = true
    } else {
      if pending_sep && out.length() > 0 {
        out.push('_')
      }
      pending_sep = false
      out.push(ch)
    }
  }
  String::from_array(out)
}
