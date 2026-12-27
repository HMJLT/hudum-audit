# Hudum Audit | 传统蒙古文 Unicode 质检工具

**离线、只读、可追溯。** 面向传统蒙古文 ASR/OCR 文本、数字化文献和输入法的编码质检，而不是拼写纠错器。识别容易被盲目清洗吞掉的控制字符、遗留编码和潜在混写。所有分析均在本机完成，不调用模型、不联网，不对原文做替换。

A local-first, report-only Unicode diagnostic tool for Mongolian-script UTF-8 documents. It distinguishes informational observations from items requiring human review. No input text is sent to an external service.

## 快速开始 / Quick start

需要 MoonBit 1.0.0-rc3（已测试）或兼容工具链；安装请参照 [官方指南](https://www.moonbitlang.com/download/)。纯 MoonBit 实现，不需要额外的第三方库。下载编译器时可能需要网络；项目运行本身不需要网络。

```sh
moon check
moon test
moon run cmd/main -- examples/synthetic.txt
moon build --target native
```

将 `examples/synthetic.txt` 替换为你自己电脑上的 UTF-8 文件路径。命令只输出 JSON，不把文件名或原文写入报告；报告中仍有字符位置和编码值，因此报告也应按数据敏感级别保管。命令不会修改输入文件。非 UTF-8 输入或读取失败会非零退出。正常成功给出报告，即使有 `review` 也不把它视为程序失败。

## 规则 / Diagnostics

| ID | 等级 | 解释 |
|---|---|---|
| `FVS_PRESENT` | info | 蒙文自由变体选择符紧跟可能的蒙古文字母。不是字形有效性认证。 |
| `FVS_WITHOUT_IMMEDIATE_MONGOLIAN_BASE` | review | 缺少紧邻蒙古文字母；旧编码顺序或格式控制需要人工复核。 |
| `MVS_PRESENT` | info | 词中或行首的 MVS 后紧跟可能的蒙古文字母；保留。 |
| `MVS_WITHOUT_FOLLOWING_MONGOLIAN_LETTER` | review | 后面没有蒙古文字母；结合字体及上下文复核。 |
| `NNBSP_PRESENT` | info | 旧式后缀分隔符或普通窄不换行空格；不自动换成 MVS。 |
| `PRIVATE_USE` | review | 私用区编码（包含补充平面），可能需要特定字体或映射表，并非天然错误。 |
| `CYRILLIC_PRESENT` | info | 西里尔 Unicode 区段的字符，可能是有意双语混排，不自动删除或转换。 |
| `JOIN_OR_GRAPHEME_CONTROL` | info | ZWJ、ZWNJ 或组合控制符；保留。 |
| `LEADING_BOM` | info | 文件/字符串开头的 BOM；报告中仍计入位置。 |
| `INVISIBLE_FORMAT` / `BIDI_CONTROL` / `CONTROL_CHARACTER` | review | 可能影响排版或编辑的不可见/方向/控制字符。 |
| `REPLACEMENT_CHARACTER` | review | U+FFFD 已出现在原始文本中，可能指示上游损坏。 |

### 为什么不能直接删除这些字符？

Mongolian text shaping depends on context. Since Unicode 16, MVS (U+180E) supersedes NNBSP (U+202F) for shaping separated suffixes, but legacy NNBSP is common. MVS also distinguishes particular stem-final vowels. FVS selects a contextual variant. Removing or swapping these blindly can change orthography, intended glyphs and search counts. The tool is intentionally conservative; it only reports evidence. See [Unicode 17, §13.5](https://www.unicode.org/versions/Unicode17.0.0/core-spec/chapter-13/) and [Unicode Technical Note 57](https://www.unicode.org/notes/tn57/).

### 报告格式

`scalar_count` 是 Unicode 标量数量，不是字节数、UTF-16 单元数或视觉字形数。`mongolian_letters` 统计蒙古文区段的字母范围（也包括托忒、满文、锡伯文等相关文字；不声称识别语言）。`info_count`/`review_count` 是发现数。每条 `findings` 包含零起始标量 `index`、一开始的 `line` 和 `column`、十进制 `codepoint`、等级、规则 ID。CRLF 按一个换行处理，列按标量而不是屏幕宽度计数。

合成样例中，FVS、MVS、NNBSP 被保留并记作 info，独立 FVS、私用区和零宽空格被标为 review。西里尔字母只是 info。样例是人工构造的编码组合，不是语言学金标。

## 边界与后续工作

- 不做语法/词典/字形规范的完整判定；暂不使用 UCD 标准变体对照表，也不依赖渲染引擎。具体 FVS 是否正确须检查字体和正字法。
- 当前支持 UTF-8 单文件，读取全文件后扫描；适合普通文本及语料碎片，不宣称大型流式语料性能。
- 不从 Unicode 区段推断民族、语言身份或错误；不将西里尔、托忒、胡都木等视为相同。
- 后续候选：JSONL 批处理、规则统计、与 Unicode 数据库版本挂钩的变体对照、本地离线可视化、人工批准的异写表。

## 技术结构 / Architecture

`scan.mbt` 为纯函数审核核心；`cmd/main/main.mbt` 负责读取 UTF-8 并输出 JSON；`scan_test.mbt` 包含单测。核心扫描时间复杂度 O(n)，空间复杂度 O(n+k)，n 为标量数量、k 为发现数。不包含用户私有训练代码或真实语料。代码由 AI 辅助创建，维护者对最终质量负责。

License: MIT. This independent project does not include or license any other model, research code, or corpus.

### 复现集成检查

```sh
python3 tests/cli_smoke.py _build/native/debug/build/cmd/main/main.exe
```

该脚本使用临时生成的 UTF-8 合成输入，验证 BOM、CRLF、补充平面索引、原文件哈希不变、非法 UTF-8 和缺失文件等处理。GitHub CI 仅运行此仓库的人工构造样例及测试，不访问其他数据。
