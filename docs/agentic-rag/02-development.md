# 开发与上游同步

## 上游与分支职责

| 引用 | 职责 |
| --- | --- |
| `upstream` | 唯一上游：`https://github.com/joe-ieta/ragflow.git` |
| `upstream/main` | 上游 `main`；本地 `main` 只做 fast-forward 镜像 |
| `upstream/agentic-rag` | 上游默认分支和开发分支；本地 `agentic-rag` 只做 fast-forward 镜像 |
| `origin` | 可选的 Gitee 镜像，不是上游，不作为合并来源 |
| 本地 `main` | 跟踪 `upstream/main`，不添加项目提交 |
| 本地 `agentic-rag` | 跟踪 `upstream/agentic-rag`，不添加项目提交 |
| 功能分支 | 从最新 `upstream/agentic-rag` 建立，通过 PR 合入上游 |

RAGFlow 官方上游 `infiniflow/ragflow` 不再跟踪；不要从该仓库 fetch、merge 或创建基线。官方 v1.0.0（`db1cd5929`）已经包含在 `joe-ieta/ragflow` 的历史中，当前以上游 `agentic-rag` 为唯一开发基线。

## 同步上游

```powershell
git fetch --prune --tags upstream
git switch main
git merge --ff-only upstream/main
git switch agentic-rag
git merge --ff-only upstream/agentic-rag
```

同步前运行 `git status --short --branch` 和 `git worktree list`，确认工作区干净。同步后用以下命令核对本地镜像与上游完全一致：

```powershell
git rev-list --left-right --count main...upstream/main
git rev-list --left-right --count agentic-rag...upstream/agentic-rag
```

两侧都应为 `0 0`。如果本地镜像分支出现项目提交，先把提交移到功能分支再重置镜像分支，不要在 `main` 或 `agentic-rag` 上继续开发。

## 开发与 PR 流程

1. 同步本地 `agentic-rag` 到 `upstream/agentic-rag`。
2. 从最新的 `upstream/agentic-rag` 建立功能分支：

   ```powershell
   git switch agentic-rag
   git merge --ff-only upstream/agentic-rag
   git switch -c feature/<topic>
   ```

3. 在功能分支完成修改、测试和提交。
4. 只推送功能分支，不推送到上游的 `agentic-rag` 或 `main`。推送到可写的 GitHub 远端（上游仓库的功能分支或个人 fork）：

   ```powershell
   git push upstream feature/<topic>
   ```

   如果使用个人 fork，改为 `git push <fork-remote> feature/<topic>` 并使用对应的 `--head` 参数。
5. 向上游 `agentic-rag` 发起 PR：

   ```powershell
   gh pr create --repo joe-ieta/ragflow --base agentic-rag --head feature/<topic>
   ```

6. 等待 `Agentic RAG checks / scaffold` 通过。失败时在功能分支修复并重新推送，直到最新提交检查通过。
7. **不要自行合并 PR**，除非用户明确要求。合并由上游审查后完成。合并后再把本地 `agentic-rag` fast-forward 到 `upstream/agentic-rag`。

分支保护规则见 [GitHub ruleset](https://github.com/joe-ieta/ragflow/rules/28865639)；`scaffold` 作业会以只读模式运行 Lefthook 和项目检查。

## 目录与依赖边界

| 位置 | 职责 |
| --- | --- |
| `docs/agentic-rag/` | 设计、技术调研、开发和发布基线 |
| `agentic_rag/contracts/` | 领域接口契约、样例回包和后续兼容性约定 |
| `tools/agentic-rag/` | 本地验证、发布计划和候选镜像构建 |
| `internal/`、`cmd/` | Go API、Admin、Ingestor、Syncer、Agent、Ingestion、Parser、Retrieval 和 CLI |
| `web/` | React + Vite 前端；约定见 `web/AGENTS.md` |
| `docker/` | Compose、Nginx、基础服务配置 |
| `sdk/python/` | Python 客户端 SDK，不属于运行时 |
| `deps/`、`tools/scripts/download_dev_deps.py` | Go 构建所需原生库、DeepDoc 模型和 tokenizer 资源 |

领域项目新增或迁移文档后，更新本目录的[文档索引](README.md)。RAGFlow 通用文档沿用 `docs/` 下既有分类。

当前骨架以「付款送审预核」为首个边界。先确定申请行、里程碑、验收批的关系，以及合同、ERP、质量和档案的权威字段。实现顺序为 **业务只读适配 → 授权文档范围 → 证据核验 → 规则求值 → Agent 解释**。预核输出使用结构化契约；后续受控动作经既有流程和业务服务执行。

## 开发验证

首次克隆后运行 `lefthook install` 注册本地 Git 钩子。暂存本次要提交的文件后，可运行 `lefthook run pre-commit` 预检。

在仓库根目录运行项目检查。需要 PowerShell 7.4+、Git 和 Docker Compose：

```powershell
pwsh -NoProfile -File tools/agentic-rag/check.ps1
```

检查覆盖 Git 差异格式、PowerShell 脚本语法、预核样例的 JSON Schema 校验和 Compose 配置解析。仅检查文档和契约时，可传 `-SkipCompose`。

Go 构建与测试按仓库根目录 [AGENTS.md](../../AGENTS.md) 执行。v1.0 源码构建需要 Go 1.27+、CMake 4.0+、Clang 20、LLD 20、PCRE2 开发包，以及 Linux x86-64/ARM64 构建环境：

```bash
uv run tools/scripts/download_dev_deps.py
uv run deps/download_deps.py
bash build.sh --all
bash build.sh --test
```

前端开发按 `web/AGENTS.md` 执行：

```bash
cd web
npm install
npm run dev
npm run build
npm run lint
npm run type-check
```

即使本地检查通过，也必须在 PR 的最新提交上确认 `Agentic RAG checks / scaffold` 通过后才请求合并。

## 1.0 迁移注意

- v0.27.2 → v1.0.0 数据迁移不可逆，升级前必须完整备份。
- 1.0 移除了废弃 API alias；领域适配层直接使用 1.0 canonical API。
- 数据集解析选择使用 `parse_type` + `parser_id`/`pipeline_id`，不再使用旧 `chunk_method`。
- Go DeepDoc 在 OSS 1.0 中使用 CPU 推理；表格/扫描件解析需要单独回归。
- 1.0 默认拓扑使用 NATS、Kvrocks 和 ClickHouse，发布与基础环境检查必须覆盖这些服务。
