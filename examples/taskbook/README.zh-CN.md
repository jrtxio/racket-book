# Taskbook——一个小型教学应用

[English](README.md) · **简体中文**

第 59 章配套工程。代码是本书原创示例，按 [MIT](../../LICENSE-CODE) 授权；没有复制 Taskly 源码，与真实产品的数据格式独立。需要完整 Racket 9.3，不需要安装第三方包。

在本目录执行以下命令，使用一个尚不存在的练习数据库路径，不要使用真实 Taskly 数据库：

```sh
raco test taskbook-test.rkt
racket cli.rkt practice.sqlite init
racket cli.rkt practice.sqlite add "Read a chapter"
racket cli.rkt practice.sqlite add "Write a test"
racket cli.rkt practice.sqlite done 1
racket cli.rkt practice.sqlite list
racket cli.rkt practice.sqlite reopen 1
racket cli.rkt practice.sqlite export
```

完成第 1 项任务后，list 输出：

```text
1 [x] Read a chapter
2 [ ] Write a test
```

- core.rkt：不可变任务记录、字段验证、纯函数形式的新增、完成、重新打开、筛选规则。编号是唯一的正 SQLite 整数，本教学版本不提供删除操作。
- store.rkt：显式初始化 SQLite 文件、版本检查、参数化 SQL、事务内快照更新与连接释放。
- cli.rkt：显式数据库路径、文本列表、带版本的 JSON 导出；操作失败退出码为 1，命令用法错误为 2。
- taskbook-test.rkt：业务测试、真实 CLI 子进程、重启持久化、非法输入，以及部分写入后注入 SQL 失败的回滚检查。

本项目假定小型本地数据集、同一时间只有一个交互式写入者。为教学清晰度，事务内替换整个快照，而非追求性能；并发写入可能遇到数据库 busy 错误，没有重试策略。版本检查不是完整的数据库模式或安全校验。初始化不主动截断已有文件；若创建新文件后失败，请检查该文件，并使用新路径重试。JSON 导出只是快照，尚非经过验证的备份恢复流程。未提供加密、生产级迁移、删除、GUI、Web 适配器或打包发行。尝试其他界面时复用 core.rkt 与 store.rkt，不必重写规则；本书 Glaze、Rivet 和 Loom 示例是独立起点，并非已接入 Taskbook 的适配器。

从测试入手，尝试增加纯函数 rename-task，覆盖普通输入、编号不存在与空标题，然后增加 CLI 命令及事务测试。
