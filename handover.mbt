// handover.mbt — 多机位素材交接规划（带来源的命名规划，均为纯函数）。
//
// 场景：剪辑同学收到多个机位、多张存储卡交来的素材，准备合并成一套
// 交付副本。相机文件名通常每张卡都从 C001 开始编号，不同机位交来
// 同名文件是常态；合并前先用本模块生成一张「交接清单」，提前看到
// 哪些名字有风险、该找谁核对。
//
// 边界（与本项目一贯的「只出方案」定位一致）：
//   - 只处理文件名与来源字符串，不读取任何文件内容；
//   - 不提供改名、移动、覆盖、删除或生成执行脚本的入口；
//   - 磁盘上的原片和目录保持原样，交接清单就是最终交付，
//     是否按建议名交付由人决定。

///|
/// 交接清单的一条输入：来源标识与原文件名。
/// 来源标识由交素材的人提供，如 "A机/卡01"（机位/卡号），写法自由，
/// 本模块只把它清洗后用作建议交付名的前缀。
#derive(Eq, Debug)
pub struct HandoverEntry {
  source : String
  name : String
}

///|
/// 构造一条交接输入（供库调用方使用）。
pub fn handover_entry(source : String, name : String) -> HandoverEntry {
  HandoverEntry::{ source, name, }
}

///|
/// 一条素材的交接检查状态。
#derive(Eq, Debug)
pub enum HandoverStatus {
  /// 本批内无重名（与目标位置是否冲突取决于是否提供了目标清单，
  /// 见 HandoverItem::reason 与 HandoverPlan::target_checked）。
  Clear
  /// 同批重名：原名在本批出现多次，或多条素材算出同一基础建议名
  /// （已按稳定规则编号区分），建议人工核对来源是否标对。
  BatchDuplicate
  /// 目标名称已占用：建议名与目标位置已有名称相同，只提示、供人工
  /// 核对，不自动改名、不自动跳号。
  TargetOccupied
}

///|
/// 状态的中文标签，用于交接清单渲染。
pub fn HandoverStatus::label(self : HandoverStatus) -> String {
  match self {
    Clear => "无冲突"
    BatchDuplicate => "同批重名"
    TargetOccupied => "目标名称已占用"
  }
}

///|
/// 交接清单中的一条结果：来源（原样保留）、原名、建议交付名、状态与原因。
#derive(Eq, Debug)
pub struct HandoverItem {
  source : String
  original : String
  suggested : String
  status : HandoverStatus
  reason : String
}

///|
/// 一次交接规划的完整结果。
/// target_checked=false 表示调用方没有提供目标已有名称清单，此时任何
/// 条目都不表示「与目标无冲突」，清单头部会标注「未检查」。
#derive(Eq, Debug)
pub struct HandoverPlan {
  items : Array[HandoverItem]
  target_checked : Bool
}

///|
/// 交接命名的默认规则（本期写死为一套，不做配置）：
///
///   建议交付名 = 来源标签 + "_" + 清理后主名 + ["." + 小写扩展名]
///
/// - 来源标签：把来源标识按与主名相同的清理规则折叠分隔符，
///   如 "A机/卡01" -> "A机_卡01"；来源为空时用 "未标来源"。
///   来源进入建议名，是为了让不同机位/卡的同名原片（如两台相机都从
///   C001 开始编号）在合并交付时天然可区分，并能追溯回哪个机位哪张卡。
/// - 清理后主名：沿用现有 sanitize_base（空格与乱字符折叠为单个
///   下划线，中文等字符原样保留），清理后为空时用 "file" 兜底；
///   主名中的日期片段保持原样、不提取重排（相机原片名通常不含日期，
///   交接场景以来源区分为先）。
/// - 扩展名：沿用 parse_name 的拆分结果，统一小写。
/// 若同一批里多条素材算出完全相同的基础建议名（如同一张卡被重复
/// 登记，或不同写法来源清洗后撞名），由 plan_handover 按稳定编号
/// 规则追加 "_2"、"_3" 区隔，见该函数说明。
fn handover_base_name(source : String, raw : String) -> String {
  let mut tag = sanitize_base(source)
  if tag == "" {
    tag = "未标来源"
  }
  let parts = parse_name(raw)
  let mut clean = sanitize_base(parts.base)
  if clean == "" {
    clean = "file"
  }
  if parts.ext == "" {
    tag + "_" + clean
  } else {
    tag + "_" + clean + "." + parts.ext
  }
}

///|
/// 给文件名追加编号后缀（插在扩展名之前）：("a_C001.mp4", 2) -> "a_C001_2.mp4"。
fn add_number_suffix(name : String, k : Int32) -> String {
  let parts = parse_name(name)
  if parts.ext == "" {
    parts.base + "_" + k.to_string()
  } else {
    parts.base + "_" + k.to_string() + "." + parts.ext
  }
}

///|
/// 在名称清单里按忽略 ASCII 大小写的方式查找 target（面向 Windows
/// 文件名语义：仅大小写不同的两个名字在同一目录里不能共存）。
/// 找到时返回清单中的原始写法，找不到返回 ""。
fn find_name_folded(names : Array[String], target : String) -> String {
  let t = lower_ascii(target)
  for name in names {
    if lower_ascii(name) == t {
      return name
    }
  }
  ""
}

///|
/// 稳定编号的排序尺子：先比基础建议名，再比来源标识，再比原文件名。
/// 比较结果只取决于条目本身，与条目在输入中的先后无关。
fn handover_key_less(
  entries : Array[HandoverEntry],
  bases : Array[String],
  a : Int32,
  b : Int32,
) -> Bool {
  if bases[a] != bases[b] {
    return bases[a] < bases[b]
  }
  if entries[a].source != entries[b].source {
    return entries[a].source < entries[b].source
  }
  entries[a].name < entries[b].name
}

///|
/// 生成交接规划。
///
/// target_names 为可选参数：
///   - 不传（None）：未提供目标已有名称清单，结果标注「未检查目标
///     位置」，任何条目都不显示为与目标「无冲突」；
///   - 传空数组（Some([])）：表示目标位置为空、已检查、没有目标冲突；
///   - 传非空清单：建议名命中清单（忽略大小写）时，只把该行标为
///     「目标名称已占用，供人工核对」，不自动改名、不自动跳号。
///
/// 编号稳定性：基础建议名相同需要编号时，先把全部条目按
/// (基础建议名, 来源, 原名) 排序后依次发放编号，再按原输入顺序
/// 输出。因此同一批数据打乱输入顺序后，每条素材得到的建议名不变。
pub fn plan_handover(
  entries : Array[HandoverEntry],
  target_names~ : Array[String]? = None,
) -> HandoverPlan {
  let n = entries.length()
  let target_checked = target_names is Some(_)
  let targets : Array[String] = match target_names {
    Some(ts) => ts
    None => []
  }
  // 1) 每条先算基础建议名。
  let bases : Array[String] = []
  for e in entries {
    bases.push(handover_base_name(e.source, e.name))
  }
  // 2) 按排序尺子给下标排队（插入排序，条目数通常不大），
  //    沿排队顺序发放最终建议名：基础名已被占用时追加 _2、_3……
  let order : Array[Int32] = []
  for i in 0..<n {
    order.push(i)
  }
  for i in 1..<n {
    let key = order[i]
    let mut j = i - 1
    while j >= 0 && handover_key_less(entries, bases, key, order[j]) {
      order[j + 1] = order[j]
      j = j - 1
    }
    order[j + 1] = key
  }
  let suggested : Array[String] = []
  for _ in 0..<n {
    suggested.push("")
  }
  let assigned : Array[String] = []
  for idx in order {
    let base = bases[idx]
    let mut candidate = base
    let mut k = 2
    while find_name_folded(assigned, candidate) != "" {
      candidate = add_number_suffix(base, k)
      k = k + 1
    }
    assigned.push(candidate)
    suggested[idx] = candidate
  }
  // 3) 逐条判定状态与原因，按原输入顺序输出。
  let items : Array[HandoverItem] = []
  for i in 0..<n {
    let e = entries[i]
    let name = suggested[i]
    // 同批重名（原名层面）：原名在本批出现的次数与来源列表。
    let mut same_name_count = 0
    let dup_sources : Array[String] = []
    for other in entries {
      if other.name == e.name {
        same_name_count = same_name_count + 1
        if !dup_sources.contains(other.source) {
          dup_sources.push(other.source)
        }
      }
    }
    let numbered = name != bases[i]
    let batch_dup = same_name_count > 1 || numbered
    let occupied = if target_checked {
      find_name_folded(targets, name)
    } else {
      ""
    }
    let (status, reason) = if occupied != "" {
      let base_reason = "目标位置已有同名文件「" +
        occupied +
        "」，请先找收件人核对再交付"
      let reason = if batch_dup {
        base_reason +
        "；另：原名「" +
        e.name +
        "」在本批出现 " +
        same_name_count.to_string() +
        " 次（同批重名）"
      } else {
        base_reason
      }
      (TargetOccupied, reason)
    } else if batch_dup {
      let reason = if numbered && same_name_count <= 1 {
        "同批重名：多条素材算出相同的基础建议名，已按（来源、原名）排序编号区分，请人工核对是否为重复登记"
      } else {
        "同批重名：原名「" +
        e.name +
        "」在本批出现 " +
        same_name_count.to_string() +
        " 次（来源：" +
        dup_sources.join("、") +
        "），建议名已用来源前缀区分"
      }
      (BatchDuplicate, reason)
    } else if target_checked {
      (Clear, "无冲突：本批内不重名，目标位置未占用此名")
    } else {
      (
        Clear,
        "本批内不重名；目标位置未检查（未提供目标已有名称清单），不能判断与目标是否冲突",
      )
    }
    items.push(HandoverItem::{
      source: e.source,
      original: e.name,
      suggested: name,
      status,
      reason,
    })
  }
  HandoverPlan::{ items, target_checked, }
}

///|
/// 把交接规划渲染成可读的交接清单文本：头部写明目标位置的检查范围，
/// 每条一行，含来源、原名、建议交付名、状态与原因。
/// 清单仅供人工核对，不触发任何文件操作。
pub fn render_handover(plan : HandoverPlan) -> String {
  let mut out = "素材交接清单（仅出方案，不修改任何文件）\n"
  let scope_line = if plan.target_checked {
    "目标位置检查：已提供目标已有名称清单，已逐条核对\n"
  } else {
    "目标位置检查：未检查（未提供目标已有名称清单，不能判断与目标是否冲突）\n"
  }
  out = out + scope_line
  for item in plan.items {
    out = out +
      "[" +
      item.source +
      "] " +
      item.original +
      "  ->  " +
      item.suggested +
      "｜" +
      item.status.label() +
      "｜" +
      item.reason +
      "\n"
  }
  out = out + "共 " + plan.items.length().to_string() + " 条素材。\n"
  out
}
