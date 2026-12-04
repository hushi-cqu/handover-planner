# 批量文件改名规划器（rename-planner）

一个用 [MoonBit](https://www.moonbitlang.com/) 编写的命令行小工具：给它一批文件名，它按规则生成一份**改名预览方案**（原名 → 新名对照表），**只预览、不直接修改任何文件**。

> 本项目为 MoonBit 黑客松 2026 年 12 月赛季参赛作品（草稿，持续开发中）。

## 为什么先做「规划器」，而不是直接改名？

批量改名是不可逆操作，一旦规则写错，成百上千个文件会被改乱且难以恢复。本工具借鉴「敏感操作先审批」的理念：先把完整的改名方案算出来给人看，确认无误后才谈执行。核心逻辑全部是纯函数（只处理字符串），因此可被单元测试充分覆盖，行为完全可预期。

## 功能

输入一批文件名，对每个文件依次应用以下规则：

1. **按类型分类**：按扩展名归类为 image / document / audio / video / archive / code / other，并把分类标签拼进新名；扩展名统一小写。
2. **日期前缀**：从文件名中提取日期（支持 `20240315`、`2024-03-15`、`2024_03_15` 三种写法，含合法性校验），规范化为 `YYYY-MM-DD` 后移到最前面；原名中的日期片段会被移除，避免重复。
3. **清理乱字符**：空格、括号、`#`、`@` 等符号统一折叠为单个下划线，首尾多余下划线去掉；中文等字符原样保留；清理后为空时用 `file` 兜底。
4. **序号整理（冲突检测）**：多个文件算出同一目标名时，按输入顺序为后面的追加 `_2`、`_3`……，保证方案内所有目标名互不冲突。

新名格式：`[日期_]分类_清理后主名[.扩展名]`

## 示例输出

```text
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

## 运行方式

需要先安装 MoonBit 工具链（官方脚本）：

```bash
curl -fsSL https://cli.moonbitlang.com/install/unix.sh | bash
moon version   # 验证安装
```

在项目根目录运行内置示例：

```bash
moon run cmd/main
```

构建：

```bash
moon build
```

## 测试方式

```bash
moon test
```

当前共 14 个单元测试，覆盖：文件名解析（扩展名拆分、无扩展名、点文件）、分类规则、日期提取与非法日期拒绝、乱字符清理、单文件规划、批量冲突消解、预览渲染。核心逻辑为纯函数，测试不依赖文件系统。

## 项目结构

```text
moonbit-project/
├── moon.mod                  # 模块元信息
├── rename.mbt                # 核心逻辑一：解析、分类、日期提取、清理（纯函数）
├── planner.mbt               # 核心逻辑二：计划生成、冲突检测、预览渲染（纯函数）
├── moonbit-project_wbtest.mbt # 单元测试（白盒）
└── cmd/main/main.mbt         # CLI 入口：内置示例文件名，打印预览对照表
```

## 设计说明与 AI 辅助开发披露

- **技术选型**：按大赛要求以 MoonBit 为主要语言实现全部核心逻辑；不引入第三方依赖，仅使用 MoonBit 核心库，便于验收与复现。核心逻辑与 IO 分离：库包只做纯字符串计算，入口包只负责打印，因此逻辑可独立测试。
- **AI 辅助说明**：本项目由 AI 编程助手（Muse）辅助开发，包括方案设计、代码编写与测试用例设计；技术选型理由如上，代码均经本地 `moon check` / `moon build` / `moon test` 实际验证通过。
- **安全理念**：工具只生成计划、不执行改名；未来的执行功能若加入，也会设计为「先展示完整方案、经人工确认后再执行」。

## 后续计划

- 支持从命令行参数/标准输入读取真实文件名列表；
- 支持自定义规则（分类映射、日期开关、分隔符选择）；
- 增加「导出方案为脚本、人工确认后执行」的安全执行模式；
- 补充性质测试（property-based）与更多边界用例。

## 许可证

Apache-2.0（见 LICENSE）。
