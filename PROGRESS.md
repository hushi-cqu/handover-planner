# MoonBit 黑客松 2026（12 月赛季）参赛项目进度

项目：批量文件改名规划器（rename-planner）—— 只生成预览方案，不直接改动文件。

## 进度日志

- 2026-12-04 12:57 CST — 开始执行。已通过官方下载页确认安装方式：`curl -fsSL https://cli.moonbitlang.com/install/unix.sh | bash`（装入 ~/.moon）。
- 2026-12-04 12:58 CST — 官方安装脚本首次失败：tar 解压时试图保留文件属主（uid 1001）报 "Cannot change ownership ... Operation not permitted"，安装中止。改用备选法：设置 TAR_OPTIONS=--no-same-owner 后重跑官方脚本，安装成功。
- 2026-12-04 12:59 CST — 工具链验证通过：`moon version` 输出 `moon 0.1.20261126 (ccd306a 2026-11-26)`。
- 2026-12-04 13:00 CST — 用 `moon new moonbit-project` 生成项目骨架（模块名暂为 username/moonbit-project，模板默认用户名；正式发布前需改成用户自己的 GitHub 用户名）。模板自带 git 仓库初始化。
- 2026-12-04 13:03 CST — 核心代码完成：rename.mbt（文件名解析 parse_name、按扩展名分类 categorize、日期提取 find_date、乱字符清理 sanitize_base，全部纯函数）；planner.mbt（单文件规划 plan_one、批量计划+冲突检测 plan_renames、预览渲染 render_plan）；cmd/main 为内置示例入口。
- 2026-12-04 13:04 CST — `moon check` 首次通过（0 错误）；按新版本语法清理全部 12 个警告（#derive 前置、去掉冗余 pub、Int::unsafe_to_char 替代已弃用的 Char::from_int），复查 `moon check` 零警告零错误。已运行 `moon fmt` 与 `moon info`（生成 pkg.generated.mbti）。
- 2026-12-04 13:05 CST — `moon build` 成功，产物：_build/wasm/debug/build/cmd/main/main.wasm。
- 2026-12-04 13:05 CST — `moon test` 通过：Total tests: 14, passed: 14, failed: 0。覆盖解析、分类、日期（含非法日期拒绝）、清理、规划、冲突序号、渲染。
- 2026-12-04 13:05 CST — `moon run cmd/main` 示例输出（真实运行结果）：
  ```
  改名预览（仅预览，不会修改任何文件）
  IMG 20240315 (1).JPG  ->  2024-03-15_image_IMG_1.jpg
  2024-03-15 会议纪要.docx  ->  2024-03-15_document_会议纪要.docx
  report final v2.PDF  ->  document_report_final_v2.pdf
  song##live@concert.mp3  ->  audio_song_live_concert.mp3
  backup 20240101.zip  ->  2024-01-01_archive_backup.zip
  backup_2024_01_01.zip  ->  2024-01-01_archive_backup_2.zip
  hello world.py  ->  code_hello_world.py
  notes.txt  ->  document_notes.txt
  .gitignore  ->  other_gitignore
  data.tar.gz  ->  archive_data_tar.gz
  共 10 个文件，其中 10 个将被改名。
  ```
- 2026-12-04 13:06 CST — README.md 完成（中文草稿：介绍、功能、示例输出、运行/测试方式、结构、设计说明与 AI 辅助开发披露）。注：模板中 README.md 是指向 README.mbt.md 的符号链接，两者为同一份内容。
- 2026-12-04 13:07 CST — git 本地首次提交完成：371488b "Initial commit: MoonBit batch rename planner (core logic, tests, demo)"（仓库级提交身份暂用 Muse AI Assistant <muse-assistant@localhost>，仅本地占位；未 push、未建任何远程仓库）。推送前需用户本人：注册/登录 GitHub、建公开仓库，并把 moon.mod 中的模块名 username/moonbit-project 改为其 GitHub 用户名。
- 2026-12-04 13:07 CST — 阶段小结：工具链、骨架、核心逻辑、14 个单元测试、示例、README、本地提交均已完成并真实验证。待用户本人完成的步骤见 README 与本文件末尾记录：GitHub 注册/建仓与改模块名、飞书报名表、加官方群（群昵称改 GitHub ID）、后续持续提交。

## 验收清单核对（2026-12-04 13:10 CST，本轮打磨开始前逐项复验）

| # | 验收要素 | 状态 | 证据 |
|---|---------|------|------|
| 1 | MoonBit 为主要语言 | ✅ 达标 | 全部核心逻辑与测试均为 .mbt 文件（rename.mbt / planner.mbt / cmd/main/main.mbt），无第三方依赖 |
| 2 | 能构建（moon build） | ✅ 达标 | clean 后重新 build 成功，产物 _build/wasm/debug/build/cmd/main/main.wasm |
| 3 | 能运行示例（moon run cmd/main） | ✅ 达标 | 输出 10 个示例文件的改名前后对照表，与 README 示例一致 |
| 4 | 测试全过（moon test） | ✅ 达标 | Total tests: 14, passed: 14, failed: 0 |
| 5 | moon check 零警告 | ✅ 达标 | clean 后 moon check 无任何警告/错误输出 |
| 6 | README 完整 | ✅ 达标 | 含项目介绍、功能、示例输出、运行方式、测试方式、项目结构、设计说明与 AI 辅助开发披露 |

结论：基础奖（初审 300 元 Token + 验收 500 元现金）所需的工程要素在 v1 已全部达标；后续打磨不推翻 v1，只做增厚。尚待用户本人：GitHub 建仓并改模块名、飞书报名、加官方群。

## 本轮打磨记录（2026-12-04 13:10–13:20 CST，目标：锁死基础奖 + 向季度评选二/三等奖打磨）

- 13:10 — 基线复验：未推翻 v1，先重跑 moon test（14/14 通过）、moon check（零警告）、moon build（成功），并完成验收清单逐项核对（见上表，六项全部达标）。提交 b1ef8f8。
- 13:12 — 功能增厚一（rename.mbt）：日期校验升级为严格模式（每月天数 + 闰年验算，2024-02-30 / 2023-02-29 / 2024-04-31 均被拒绝）；分类扩展名从约 40 种扩到 60+ 种（新增 heic/epub/aac/xz/cpp/yaml 等）；parse_name 改进隐藏文件处理（..config、.env 整体视为主名，.tar.gz 仍正确拆分）；新增 is_hidden_name。新增 5 个测试，19/19 通过。提交 83d8cd4。
- 13:14 — 功能增厚二（新增 template.mbt，重构 planner.mbt）：可配置命名模板 PlanConfig——分隔符可换（_ / - 等）、日期位置三档（最前/最后/不进文件名）、目标名最大长度（超长优先截断主名、再整体截断）；plan_one/plan_renames 改为带配置版本 + 默认配置委托，设有回归测试保证默认输出与 v1 逐字一致。过程中 moon check 曾出现「NoDate 变体未被构造」警告，已通过新增 all_date_positions() 正当 API 消除，恢复零警告。新增 4 个测试，23/23 通过。提交 5a2abd6。
- 13:16 — 功能增厚三（新增 batch.mbt）：parse_name_list 从多行文本批量解析文件名（一行一个，兼容 CRLF、忽略空行、去首尾空白、保留名内空格），并提供 plan_from_text / plan_from_text_with 直达入口。过程中踩坑两次并已修复：String::split 返回 StringView 需转换（先误用 to_string 触发弃用警告，改用 to_owned 后零警告）。新增 3 个测试，26/26 通过。提交 0996dfa。
- 13:18 — 演示与格式：cmd/main 扩充为三段演示（默认模板 / 文本批量解析 / 短横线+日期在后模板变体），真实输出已同步进 README；DatePosition 改为 pub(all) enum 以便跨包构造配置；按项目规范运行 moon info（.mbti 新增 37 行接口）与 moon fmt 统一格式，测试保持 26/26。提交 05030fb。
- 13:19 — 文档完善：README 增补架构说明、使用场景、路线图（v0.2 输入读取 → v0.3 性质测试 → v1.0 安全执行模式 → mooncakes 发布），测试数更新为 26；新增 docs/quarterly-pitch.md 季度评选自荐草稿（亮点、生态契合点、迭代计划、自荐速览）。提交 6b2731e。
- 13:20 — 本轮收尾复验（clean 后全套）：moon check 零警告零错误；moon build 成功（wasm 产物）；moon test 26/26 全部通过；moon run cmd/main 三段演示输出正常。验收清单六项仍全部达标，基础奖要素未因打磨受损。
- 待用户本人（未变）：GitHub 注册/建公开仓库并把 moon.mod 模块名 username 改为其用户名（改名后需同步改 cmd/main 的 import 并重新验证）、飞书报名表、加官方群并改群昵称为 GitHub ID；可选：push 前把本地 git 提交身份换成用户本人信息。
