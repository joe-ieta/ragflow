# 开发与上游同步

## 分支职责

| 引用 | 职责 |
| --- | --- |
| `upstream/main` | RAGFlow 官方代码。远端为 `infiniflow/ragflow` |
| 本地 `main` | 只跟踪 `upstream/main`，同步使用 fast-forward |
| 本地 `agentic-rag` | 跟踪 `origin/agentic-rag`，用于领域项目开发和独立发布。起点为原定制分支提交 `3facaf2f1`，保留三笔发布定制 |
| `origin/agentic-rag` | 项目 fork `joe-ieta/ragflow` 的默认分支，新克隆默认检出此分支，项目 PR 以此为目标 |
| `origin/main` | 项目 fork 的历史分支，保留迁移前的提交记录 |

当前开发基线采用官方稳定标签 [`v1.0.0`](https://github.com/infiniflow/ragflow/releases/tag/v1.0.0)，提交 `db1cd5929a7885a3074547791f5ecc4d2f891739`。本地 `main` 继续追踪官方 `upstream/main`。产品开发从 `agentic-rag` 开始，使用已集成的发布版本。

```powershell
git fetch --no-tags upstream main
git switch main
git merge --ff-only upstream/main
git switch agentic-rag
```

同步前运行 `git status --short --branch` 和 `git worktree list`，确认待保留的改动已归入开发分支，并且 `main` 可安全切换。同步后用 `git rev-list --left-right --count main...upstream/main` 核对两侧均为 `0`。准备吸收上游时，从 `agentic-rag` 建立单独的集成分支，在该分支合并显式记录的上游提交或摘取选定修复。复核解析、检索和 Agent API 契约、数据库迁移、文档引擎、镜像构建与共享基础环境，再把已验证的改动合入 `agentic-rag`。项目变更和发布标签归项目 fork。

## 分支保护与合并

从最新的 `origin/agentic-rag` 建立开发分支，提交以 `agentic-rag` 为目标的 PR。[GitHub 分支保护规则](https://github.com/joe-ieta/ragflow/rules/28865639)要求 GitHub Actions 的 `Agentic RAG checks / scaffold` 通过后才能合并。在 PR 的 **Checks** 页确认最新提交对应的作业通过。发现失败时修复并重新推送，等待新一轮检查通过后再合并。

## 目录与依赖边界

| 位置 | 职责 |
| --- | --- |
| `docs/agentic-rag/` | 设计、技术调研、开发和发布基线 |
| `agentic_rag/contracts/` | 领域接口契约、样例回包和后续兼容性约定 |
| `tools/agentic-rag/` | 本地验证、发布计划和候选镜像构建 |
| `agent/`、`rag/`、`deepdoc/`、`api/`、`web/` | 现有运行时。领域扩展经 API、适配器或工具契约接入 |

领域项目新增或迁移文档后，更新本目录的[文档索引](README.md)。RAGFlow 通用文档沿用 `docs/` 下既有分类。

当前骨架以「付款送审预核」为首个边界。先确定申请行、里程碑、验收批的关系，以及合同、ERP、质量和档案的权威字段。实现顺序为 **业务只读适配 → 授权文档范围 → 证据核验 → 规则求值 → Agent 解释**。预核输出使用结构化契约；后续受控动作经既有流程和业务服务执行。

## 开发验证

首次克隆后运行 `lefthook install` 注册本地 Git 钩子。暂存本次要提交的文件后，可运行 `lefthook run pre-commit` 预检。配置了自动修复的本地检查可以修复并重新暂存文件。

在仓库根目录运行本地检查。需要 PowerShell 7.4+、Git 和 Docker Compose。

```powershell
pwsh -NoProfile -File tools/agentic-rag/check.ps1
```

检查覆盖 Git 差异格式、PowerShell 脚本语法、预核样例的 JSON Schema 校验和基线 Compose 配置解析。仅检查文档和契约时，可传 `-SkipCompose`。

推送到 `agentic-rag` 或提交以它为目标的 PR 时，[`scaffold` 作业](../../.github/workflows/agentic-rag-check.yml)先以只读模式运行 Lefthook `pre-commit` 和上游 `web-checks`，再运行上述项目检查。推送检查整个推送范围内的改动文件。PR 检查合并结果相对于目标分支的改动文件。Lefthook 跳过已删除文件，并禁用自动修复和暂存。

当推送或 PR 首次引入固定的官方发布提交时，Lefthook 进一步核对改动文件与该提交的差异，检查本项目实际修改的文件，保留与官方版本一致的源码和测试样本。基线已包含该发布提交后，恢复检查完整的事件差异。

运行应用级测试时，按 [官方源码启动指南](../develop/launch_ragflow_from_source.md) 准备 Go 1.27、Linux 原生库和运行资源，按 [AGENTS.md](../../AGENTS.md) 执行 Go 或前端验证。新业务实现以 Go API 和 Agent 运行时为接入点。先复核检索范围、证据字段和权限，再用合成数据与历史样本覆盖缺签署件、版本冲突、部分验收、重复计付、来源超时和越权拒绝。旧部署的数据升级步骤见 [v0 到 v1 迁移指南](../administrator/upgrade_and_migration/upgrade_from_v0_to_v1.md)。
