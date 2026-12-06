# RAGFlow Project Instructions for GitHub Copilot

This file provides context, build instructions, and coding standards for the RAGFlow project.
It is structured to follow GitHub Copilot's [customization guidelines](https://docs.github.com/en/copilot/concepts/prompting/response-customization).

## 0. Fork Branches and Documentation

- Use `agentic-rag`, the default branch of the `joe-ieta/ragflow` fork (`origin`), for project development and releases. Start project topic branches from `agentic-rag` and target it when opening project pull requests.
- The [branch protection ruleset](https://github.com/joe-ieta/ragflow/rules/28865639) requires the GitHub Actions `scaffold` job from `Agentic RAG checks` to pass before merging a pull request into `agentic-rag`. Verify the result for the latest PR commit before merging.
- The `scaffold` job runs Lefthook pre-commit in read-only mode on changed files that remain in the checkout. Push checks use the full push range. PR checks compare the proposed merge result with the target branch. The job also runs the project development checks.
- Keep local `main` an upstream mirror of `infiniflow/ragflow` (`upstream/main`). Sync it with fast-forward updates only. The fork's `origin/main` preserves the earlier fork history. Keep project commits on the fork development line.
- Adopt upstream changes on a separate integration branch based on `agentic-rag`. Record the upstream commit being integrated and validate the affected components before merging into `agentic-rag`.
- Keep project-specific design, research, development and release documents under `docs/agentic-rag/`. Update its [index](docs/agentic-rag/README.md) when adding or moving a document. Keep shared RAGFlow guides in their existing directories.
- Follow the [development and upstream sync guide](docs/agentic-rag/02-development.md) and run `pwsh -NoProfile -File tools/agentic-rag/check.ps1` from the repository root before merging project changes.

## 1. Project Overview
RAGFlow is an open-source RAG (Retrieval-Augmented Generation) engine based on deep document understanding. It is a full-stack application with a Python backend and a React/TypeScript frontend.

- **Backend**: Python 3.10+ (Flask/Quart)
- **Frontend**: TypeScript, React, UmiJS
- **Architecture**: Microservices based on Docker.
  - `api/`: Backend API server.
  - `rag/`: Core RAG logic (indexing, retrieval).
  - `deepdoc/`: Document parsing and OCR.
  - `web/`: Frontend application.

## 2. Directory Structure
- `api/`: Backend API server (Flask/Quart).
  - `apps/`: API Blueprints (Knowledge Base, Chat, etc.).
  - `db/`: Database models and services.
- `rag/`: Core RAG logic.
  - `llm/`: LLM, Embedding, and Rerank model abstractions.
- `deepdoc/`: Document parsing and OCR modules.
- `agent/`: Agentic reasoning components.
- `web/`: Frontend application (React + UmiJS).
- `docker/`: Docker deployment configurations.
- `sdk/`: Python SDK.
- `test/`: Backend tests.

## 3. Build Instructions

### Backend (Python)
The project uses **uv** for dependency management.

1. **Setup Environment**:
   ```bash
   uv sync --python 3.13 --all-extras
   uv run python3 ragflow_deps/download_deps.py
   ```

2. **Run Server**:
   - **Pre-requisite**: Start dependent services (MySQL, ES/Infinity, Redis, MinIO).
     ```bash
     docker compose -f docker/docker-compose-base.yml up -d
     ```
   - **Launch**:
     ```bash
     source .venv/bin/activate
     export PYTHONPATH=$(pwd)
     bash docker/launch_backend_service.sh
     ```

### Frontend (TypeScript/React)
Located in `web/`.

1. **Install Dependencies**:
   ```bash
   cd web
   npm install
   ```

2. **Run Dev Server**:
   ```bash
   npm run dev
   ```
   Runs on port 8000 by default.

### Docker Deployment
To run the full stack using Docker:
```bash
cd docker
docker compose -f docker-compose.yml up -d
```

## 4. Testing Instructions

### Backend Tests
- **Run All Tests**:
  ```bash
  uv run pytest
  ```
- **Run Specific Test**:
  ```bash
  uv run pytest test/test_api.py
  ```

### Frontend Tests
- **Run Tests**:
  ```bash
  cd web
  npm run test
  ```

## 5. Coding Standards & Guidelines
- **Python Formatting**: Use `ruff` for linting and formatting.
  ```bash
  ruff check
  ruff format
  ```
- **Frontend Linting**:
  ```bash
  cd web
  npm run lint
  ```
- **Git Hooks**. Run `lefthook install` after cloning. To run the local pre-commit checks manually, stage the files you intend to commit and run the following command.
  ```bash
  lefthook run pre-commit
  ```

## 6. Local Release Packaging
For building, updating, or validating the local Docker release, follow the [RAGFlow release packaging skill](.agents/skills/ragflow-release-packaging/SKILL.md). Use its read-only mode when asked to validate without releasing.

Key constraints:
- `E:\CodexDev\ragflow-release` is an application release only. Do not publish MySQL, MinIO, Valkey, Elasticsearch, or other third-party base containers from this project.
- Shared third-party base containers are provided by the sibling deployment project `E:\CodexDev\ieta-znz-deploy`; follow its documents and scripts without modifying that project from this repository.
- RAGFlow release scripts must check/start the required base capabilities through `ieta-znz-deploy` before starting the RAGFlow application container.
- Preserve both `linux-amd64` and `linux-arm64` application image directories when packaging RAGFlow images.
- Validate image architecture before skipping `docker load`; the shared versioned tag `ragflow-local:<version>` can point to either AMD64 or ARM64 after a build.
- Re-run Compose parsing and archive checksum/platform checks after changing release scripts or application images. Record runtime validation separately for each platform.
