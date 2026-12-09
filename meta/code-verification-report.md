# Racket 代码与内容验证报告

## 当前验证基线

当前书稿为 60 章正文、6 篇附录及前言；出版使用 Folio 和 Pollen，完整 Racket 9.3。准确的 Folio commit 与安装命令见 [构建指南](../pollen-pilot/README.md)，CI 入口见 [verify.yml](../.github/workflows/verify.yml)。

从仓库根目录，在按构建指南安装固定版本的 Folio 后执行：

```sh
bash scripts/check-book
raco folio build
raco folio check
```

现有检查包含：

- 章节编号、双语 README 标题与五大知识部分映射、图像引用及内部章节链接；首页通过 Folio 公共目录渲染器生成，验证所有 67 个条目各有一个主目录入口，生态库索引独立于主目录。
- Racket reader 语法检查；尚未提供的自定义 reader 等情况单独处理。
- 从书稿提取的 61 组精选可执行示例（正文 60 组、附录 1 组）（包括基础数据结构、任务模型、解释器、宏相关语言能力与工程用法等；实际结果以脚本输出为准）。
- Taskbook 配套工程测试（独立 CLI 子进程、SQLite 持久化及失败注入回滚、HTTP 请求/响应对象与 CLI 数据互操作、真实回环 HTTP/CLI 重启 smoke（Node.js 22，8766 端口空闲）、桌面控制器测试及窗口模块编译），与 61 组书稿抽取示例分别统计。
- Web 与 FFI smoke tests 使用 raco test，断言失败应使检查命令失败。独立 C ABI 实验使用 bash tests/check-native-ffi.sh，在 Linux x86_64/macOS arm64 CI 中编译临时共享库并验证同步回调、定宽值、缓冲区容量、NUL 与边界哨兵；结果以相关 commit 的矩阵为准，不证明 Windows 或嵌入宿主运行。
- Folio CI 的两次构建、输出比较与浏览器阅读器检查；新增全部目录分组键盘展开/折叠、关闭 JavaScript 下的链接跳转、三种宽度展开布局与双主题截图。当前候选结果以 CI 为准，非真实设备或屏幕阅读器认证。
- 出版后离线扫描生成 HTML 的外部链接（含阅读器导航），按 URL 去重并记录引用页面，单独上传 JSON；手动指定可信 HTTPS host 才执行网络探测。404/410 待复核，拒绝访问、超时及限流为未确认；不将可达性、片段或引用内容正确性混为一谈。不因第三方站点波动阻断出版。
- 独立复现脚本 bash scripts/reproduce-book.sh 从指定 HEAD 的 Git archive 开始构建，PR #30 已通过独立 Ubuntu CI；最终组合修订须重新验证。可选 --browser 包装器未独立实测。
- Validate/CRC 固定源码实验与 Loom HTTP smoke 分别由独立工作流执行；框架章节固定直接源码修订，不将所有传递依赖或实机状态描述为已锁定和验证。
- Keel 固定源码契约实验，单独工作流验证规范化字节、结构化错误和描述符兼容性；不计入 61 组书稿示例，也不代替真实传输验证。

[内容验收与发布交接](../docs/CONTENT-ACCEPTANCE.md) 是当前交付入口。本报告描述检查范围，不代表本次修订已通过 CI；具体通过、失败、跳过和未运行的状态请查看对应 commit 的 Actions 结果。

## 验证边界

语法读取不是运行测试；抽样通过不是全部代码通过；浏览器中的书页可用不等于桌面框架窗口可用。Glaze、Rivet、Loom、Taskly 的集成示例及外部依赖需要对应版本与环境的独立验证。不能把预览状态视为生产就绪，也不能用旧 CI 结果证明新书稿正确。

## 历史记录

2026-08-13 曾做一次性代码块抽取与运行；2026-10-19 将内容、语法、Web smoke 等检查纳入当时的 CI，并修正 Web response、模块、Racket CS/BC、FFI 内存管理、打包及部署等技术描述。历史报告中的 Next.js/npm 构建、旧附录数量和统计属于当时版本，已不再是当前执行入口；原记录仍可通过 Git 历史查看。

后续修改以当前书稿、固定依赖和实际运行证据为准，不复用历史通过次数。
