// Whitebox tests for the multi-camera handover planner.
// 验收样例的预期结果全部手工写死（模拟晚会数据），不由被测程序生成。
// Run with `moon test`.

///|
/// 验收样例固定输入：A 机与 B 机各交一份 C001.mp4，A 机再交一份 C002.mp4。
fn handover_sample() -> Array[HandoverEntry] {
  [
    handover_entry("A机/卡01", "C001.mp4"),
    handover_entry("B机/卡01", "C001.mp4"),
    handover_entry("A机/卡01", "C002.mp4"),
  ]
}

///|
/// 按 (来源, 原名) 在规划结果中查建议名；查不到返回 ""。
fn lookup_suggested(
  plan : HandoverPlan,
  source : String,
  name : String,
) -> String {
  for item in plan.items {
    if item.source == source && item.original == name {
      return item.suggested
    }
  }
  ""
}

///|
test "handover sample: three rows, sources kept, C001 pair flagged, C002 clear" {
  let plan = plan_handover(handover_sample())
  assert_eq(plan.items.length(), 3)
  // A 机 C001：保留来源，建议名带来源前缀，因同批重名被标出
  assert_eq(plan.items[0].source, "A机/卡01")
  assert_eq(plan.items[0].original, "C001.mp4")
  assert_eq(plan.items[0].suggested, "A机_卡01_C001.mp4")
  assert_true(plan.items[0].status is BatchDuplicate)
  assert_eq(
    plan.items[0].reason,
    "同批重名：原名「C001.mp4」在本批出现 2 次（来源：A机/卡01、B机/卡01），建议名已用来源前缀区分",
  )
  // B 机 C001：建议名与 A 机不同，同样标同批重名
  assert_eq(plan.items[1].source, "B机/卡01")
  assert_eq(plan.items[1].suggested, "B机_卡01_C001.mp4")
  assert_true(plan.items[1].status is BatchDuplicate)
  // A 机 C002：全批唯一，不误报
  assert_eq(plan.items[2].suggested, "A机_卡01_C002.mp4")
  assert_true(plan.items[2].status is Clear)
}

///|
test "handover target precheck: only the occupied row is flagged, name unchanged" {
  let plan = plan_handover(
    handover_sample(),
    target_names=Some(["B机_卡01_C001.mp4"]),
  )
  assert_true(plan.target_checked)
  // 只有 B 机这一行被标为目标名称已占用，且建议名不被自动改动
  assert_true(plan.items[1].status is TargetOccupied)
  assert_eq(plan.items[1].suggested, "B机_卡01_C001.mp4")
  assert_true(plan.items[1].reason.contains("目标位置已有同名文件"))
  // 其余两行不受影响
  assert_true(plan.items[0].status is BatchDuplicate)
  assert_true(plan.items[2].status is Clear)
}

///|
test "handover target: omitted list is unchecked, empty list is checked-clear" {
  let unchecked = plan_handover(handover_sample())
  assert_true(!unchecked.target_checked)
  assert_true(render_handover(unchecked).contains("未检查"))
  assert_true(unchecked.items[2].reason.contains("未检查"))
  let empty = plan_handover(handover_sample(), target_names=Some([]))
  assert_true(empty.target_checked)
  assert_true(empty.items[2].status is Clear)
  assert_eq(
    empty.items[2].reason,
    "无冲突：本批内不重名，目标位置未占用此名",
  )
  assert_true(!render_handover(empty).contains("未检查"))
}

///|
test "handover stable names: shuffling input order keeps every suggestion" {
  let expected_a1 = "A机_卡01_C001.mp4"
  let expected_b1 = "B机_卡01_C001.mp4"
  let expected_a2 = "A机_卡01_C002.mp4"
  let orders : Array[Array[HandoverEntry]] = [
    handover_sample(),
    [
      handover_entry("B机/卡01", "C001.mp4"),
      handover_entry("A机/卡01", "C002.mp4"),
      handover_entry("A机/卡01", "C001.mp4"),
    ],
    [
      handover_entry("A机/卡01", "C002.mp4"),
      handover_entry("A机/卡01", "C001.mp4"),
      handover_entry("B机/卡01", "C001.mp4"),
    ],
  ]
  for entries in orders {
    let plan = plan_handover(entries)
    assert_eq(lookup_suggested(plan, "A机/卡01", "C001.mp4"), expected_a1)
    assert_eq(lookup_suggested(plan, "B机/卡01", "C001.mp4"), expected_b1)
    assert_eq(lookup_suggested(plan, "A机/卡01", "C002.mp4"), expected_a2)
  }
}

///|
test "handover identical entries: numbered apart, stable under swapping" {
  let dup = [
    handover_entry("A机/卡01", "C001.mp4"),
    handover_entry("A机/卡01", "C001.mp4"),
  ]
  let plan = plan_handover(dup)
  assert_eq(plan.items[0].suggested, "A机_卡01_C001.mp4")
  assert_eq(plan.items[1].suggested, "A机_卡01_C001_2.mp4")
  assert_true(plan.items[0].status is BatchDuplicate)
  assert_true(plan.items[1].status is BatchDuplicate)
  // 两条完全相同的输入交换次序，结果逐行不变
  let swapped = plan_handover([dup[1], dup[0]])
  assert_eq(swapped.items[0].suggested, "A机_卡01_C001.mp4")
  assert_eq(swapped.items[1].suggested, "A机_卡01_C001_2.mp4")
}

///|
test "handover naming rule: source sanitized, base cleaned, ext lowercased" {
  let plan = plan_handover([handover_entry("B机 卡02", "my clip.MP4")])
  assert_eq(plan.items[0].suggested, "B机_卡02_my_clip.mp4")
  assert_true(plan.items[0].status is Clear)
  let no_source = plan_handover([handover_entry("", "C009.mp4")])
  assert_eq(no_source.items[0].suggested, "未标来源_C009.mp4")
}
