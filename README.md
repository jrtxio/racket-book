# Racket Programming

**《Racket 编程入门——从零基础到独立开发应用》** — an online book about the Racket programming language, written in Chinese. It runs from the first principles of computation, through functional and imperative programming, object-oriented GUIs and language design with macros and `#lang`, all the way to shipping real applications. Published with Racket and Pollen.

![MDX](https://img.shields.io/badge/MDX-1B1C1D?logo=mdx&logoColor=white) [![License](https://img.shields.io/badge/license-CC%20BY--NC--SA%204.0-blue)](LICENSE)

**English** · [中文](README.zh-CN.md) · 🌐 [racket.jrtx.site](https://racket.jrtx.site)

## Read first

[Start learning with Racket Programming](https://racket.jrtx.site/) · [Reading, privacy and corrections](docs/READING.md)

The book is free and needs no account. Chapters are educational material, not a promise that every example works on every Racket version, OS or hardware. Record your actual environment and compare errors with the chapter’s assumptions.

## Book Structure

Seven volumes (60 chapters) + appendix (3 articles). The narrative arc goes: from plain confusion to theoretical foundations to hands-on practice.

### Part 1: 起点：编程与计算的本质 (Foundations)

| Chapter | Title |
|---------|-------|
| 1 | 写几行文字，电脑就会动 |
| 2 | 两种回答——图灵机与λ演算 |
| 3 | Racket 不是教学语言 |
| 4 | 装好 Racket，认出 DrRacket 的两扇窗 |
| 5 | 导读——为什么学、怎么读 |

### Part 2: 基础：用 Racket 写点什么 (Basics)

| Chapter | Title |
|---------|-------|
| 6 | 括号不是负担——Racket 的结构之美 |
| 7 | Racket 的数据——原子与复合 |
| 8 | 列表——Racket 的主力数据结构 |
| 9 | 结构体——给数据一个明确的形状 |
| 10 | 函数与闭包——Racket 里动作如何成为值 |
| 11 | 符号表达式——Lisp 元编程的根基 |
| 12 | 从嵌套到管道——Racket 函数组合的两种方向 |
| 13 | 告别循环——map、filter 与 fold 的列表处理 |

### Part 3: 函数式：不动状态的计算 (Functional)

| Chapter | Title |
|---------|-------|
| 14 | 递归——Racket 处理列表与树的方式 |
| 15 | 柯里化——把多参数函数拆成一串小函数 |
| 16 | 三种局部绑定——let 的并行、顺序与递归 |
| 17 | let-values——一次接收函数的多个返回值 |
| 18 | case-lambda——按参数个数分派一个函数 |
| 19 | 模式匹配——用形状拆解数据 |
| 20 | Lambda 演算——用函数表达一切计算 |
| 21 | Y-Combinator——递归从哪里来 |
| 22 | 写一个迷你解释器——递归遍历语法树 |

### Part 4: 命令式与状态 (State)

| Chapter | Title |
|---------|-------|
| 23 | 异常处理——把错误当控制流 |
| 24 | Custodian——Racket 资源的生命周期管家 |
| 25 | 红绿灯状态机——状态、转移与驱动 |
| 26 | 从状态到世界——为什么会有命令式、GUI、Web |

### Part 5: 对象与界面 (Objects & GUI)

| Chapter | Title |
|---------|-------|
| 27 | 面向对象——Racket 的 class 与对象 |
| 28 | 第一个 GUI——窗口、按钮与点击计数器 |
| 29 | 为什么 Racket GUI 写不出“现代界面” |
| 30 | 8 种控件覆盖九成场景——按语义选 Racket GUI 控件 |
| 31 | Racket GUI 控件清单——内置库一次看全 |
| 32 | 自定义控件——子类化 canvas 自己画 |
| 33 | gui-easy——声明式写 Racket GUI |
| 34 | GUI 不卡顿——把耗时任务挪到后台线程 |

### Part 6: 语言设计与计算模型 (Language Design)

| Chapter | Title |
|---------|-------|
| 35 | 宏——让 Racket 语言自己长出来的方式 |
| 36 | 延续——Racket 里的时间旅行 |
| 37 | generator——用延续造出来的迭代器 |
| 38 | 语言声明与 require——Racket 的模块机制 |
| 39 | include——源码级引入，不是模块 |
| 40 | 惰性求值——按需才算 |
| 41 | 造一个 DSL——Racket 让你设计自己的语言 |
| 42 | 写你自己的 lang——从内部 DSL 到一门独立语言 |

### Part 7: 走向生产：工程化与实战 (Production)

| Chapter | Title |
|---------|-------|
| 43 | 打印函数——给人看还是给程序读 |
| 44 | 三种执行方式——同一份代码为何表现不同 |
| 45 | REPL——边想边跑的开发方式 |
| 46 | 读懂 Racket 官方文档——Guide、Reference 与 contract |
| 47 | raco——Racket 工程体系的控制中心 |
| 48 | 发布一个 Racket 包——从零走完官方流程 |
| 49 | 打包分发——从可执行文件到三平台安装包 |
| 50 | 结构化编辑——让 DrRacket 替你管括号 |
| 51 | 编码规范——别把 Lisp 写成只写语言 |
| 52 | 数据库是什么——从 Excel 到 SQL |
| 53 | 从零开始用 Racket 写一个 Web Server |
| 54 | 深入理解 Racket Web Server 的工作方式 |
| 55 | Koyo——Racket Web 应用的现代工具箱 |
| 56 | 稳定上线——给 Racket Web 程序配好 Nginx |
| 57 | xexpr——HTML 是数据，不是字符串 |
| 58 | FFI——当 Racket 需要调用 C |
| 59 | 一个 Racket 程序员的工具箱 |
| 60 | 如何构建和运行 ActivityLog2 |

### Appendix (附录)

Universal patterns for embedding Racket inside native applications, a complete guide to compiling Racket from source, and a dissection of Racket's language implementation.

| # | Title |
|---|-------|
| 1 | 把 Racket 嵌进原生应用——嵌入式运行时的通用模式 |
| 2 | Racket 编译完全指南 |
| 3 | Racket 语言实现剖析 |

## Reader Feedback

Every page has a feedback box: readers can report an issue with the page — or with a selected passage — and it lands as a prefilled [GitHub issue](https://github.com/turlamai/racket-programming/issues?q=is%3Aissue%20label%3Abook-feedback) labeled `book-feedback`. The form is defined in [.github/ISSUE_TEMPLATE/page-feedback.yml](.github/ISSUE_TEMPLATE/page-feedback.yml).

## Tech Stack

- Racket and Pollen for static publishing
- Markdown/MDX source, shared CSS and lightweight browser JavaScript
- GitHub Pages hosting

## Quick Start

Install Racket, then run from the repository root:

```bash
raco pkg install --auto pollen
racket pollen-pilot/stage.rkt
cd pollen-pilot
find book -name '*.html.pmd' -exec raco pollen render {} \;
cp -a ../public/. .
python3 -m http.server 8765
```

Open http://localhost:8765/. The production workflow assembles the static output in `dist/`. Node.js is only used for development checks.

## Project Structure

- `content/`: original book chapters
- `pollen-pilot/`: publisher, reader and validation
- `public/`: static assets
- `scripts/`, `tests/`: content and example checks
- `design/`: design contract and prototypes


## Adding / Editing a Chapter

Chapters live under `content/<part-id>/`. The Racket staging step scans the source directories and regenerates the chapter index.

1. Create or edit a `.mdx` file under `content/part-N/` (or `content/appendix/`)
2. The first line `# Title` becomes the chapter title
3. The first blockquote line `> Summary` becomes the chapter description
4. The filename's numeric prefix controls ordering within the part

## License

Book text is licensed under [CC BY-NC-SA 4.0](LICENSE); code samples are
additionally available under the [MIT License](LICENSE-CODE).
