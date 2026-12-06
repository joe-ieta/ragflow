---
name: ragflow-release-packaging
description: Build and package the RAGFlow application-only Docker release for Windows AMD64 and Ubuntu AMD64/ARM64, or validate it without publishing. Use for release preflight, versioned offline image archives, and launchers integrating with the sibling ieta-znz-deploy project.
---

# RAGFlow Release Packaging

## Choose the Mode

- **Validate only / no release:** Only run read-only checks. Do not download build resources, build, tag, load, or export images, publish files, or start/stop either Compose project. Validate what exists and report missing prerequisites as not tested or blocked. This mode does not require a fresh image or a running RAGFlow instance.
- **Build and release:** Build only the requested platforms and perform the agreed validation. Do not overwrite an existing release of the same version unless explicitly authorized. Runtime validation can be skipped when requested; record it as skipped, not passed. None of these modes implies a Git push or registry push.

## Release Boundary

- The source checkout is `E:\CodexDev\ragflow`; the application release goes to `E:\CodexDev\ragflow-release`. Write to the external release directory only with the required permission. Keep it a sibling of `ieta-znz-deploy`; use paths relative to the launchers in shipped scripts, with an override for the base location.
- `ieta-znz-deploy` owns all shared third-party images, containers, and volumes. Read its `docs/application-integration-guide.md`, `docs/operations-guide.md`, and `apps/ragflow.env` before releasing. Report incompatible base settings to its maintainers; do not modify the base deployment from this project.
- The current base manifest declares capabilities `mysql,minio,valkey,es8`, services `mysql8,minio,valkey,es8-ragflow`, and network `ieta-znz-deploy`. Verify the current manifest. The app Compose defines only `ragflow` and joins the network as `external`; use service DNS names and container ports, not host mappings or a shared ES7 instance.
- RAGFlow's `docker/service_conf.yaml.template` supplies the port or scheme for some connections. Use `MINIO_HOST=minio`, `ES_HOST=es8-ragflow`, `MYSQL_HOST=mysql8`, and `REDIS_HOST=valkey` for the default topology. Do not copy a URL or `host:port` into a field that expects a bare hostname. Match the deployment's app-specific accounts; do not ship real credentials, shared volumes, third-party tar files, or the build-only `ragflow_deps` image.

## Preflight and Build

1. Record the agreed release version, branch, full source commit (`git rev-parse HEAD`), and requested platforms. Check `git status --short` and do not build from unapproved changes. Build both architectures from the same source commit for a new dual-platform release. If rebuilding one platform, verify the retained archive's source before calling the result a matching pair. The image tag `ragflow-local:<version>` is a distribution label; the application reports Git-derived version information. Keep `.git` available in the build context as required by `Dockerfile`.
2. Verify the Docker CLI, Linux daemon, Compose, and buildx (`docker version`, `docker compose version`, `docker buildx ls`). Check support for each target, connectivity for missing inputs, and free space for images, cache and multi-GB tars. On Windows use the Docker Desktop CLI path if `docker` is not on `PATH`. Make sure the `ragflow_deps/Dockerfile` `COPY` inputs exist; if missing, prepare them with the repository's `ragflow_deps/download_deps.py` in a suitable Python environment. Installing `uv` on the host is not required to build with Docker.
3. Prepare a candidate application bundle and reconcile the version in `.env` (`RAGFLOW_IMAGE`), the Compose fallback, helper/check scripts, both platform launchers, archive names, and release notes. The current Windows `build-ragflow-image.ps1` accepts `-SourceDir`, `-Platform`, and `-DockerExe`, but hardcodes `0.26.3` and saves beside the script. Use it only after checking those paths and the version; stage builds away from previously accepted tars. For each platform the helper builds its dependency image, builds and loads the app image, then exports the app tar. Run sequentially because shared tags can be replaced by `--load`.

The following PowerShell example is **for an authorized build**, from the source checkout. Set `$version`, `$candidateDir` (absolute path to the prepared candidate), and `$platform` to the agreed values. Both platform subdirectories should already exist. Stop after any failed command.

```powershell
$image = "ragflow-local:$version"
$archDir = $platform.Replace('/', '-')
$archive = Join-Path $candidateDir "images/$archDir/ragflow-local_$version.tar"
docker buildx build --platform $platform -f ragflow_deps/Dockerfile -t infiniflow/ragflow_deps:latest --load ragflow_deps
if ($LASTEXITCODE -ne 0) { throw 'Dependency image build failed' }
docker buildx build --platform $platform -t $image --load .
if ($LASTEXITCODE -ne 0) { throw 'Application image build failed' }
$builtPlatform = docker image inspect $image --format '{{.Os}}/{{.Architecture}}'
if ($LASTEXITCODE -ne 0 -or $builtPlatform -ne $platform) { throw 'Unexpected application image platform' }
docker image save --platform $platform -o $archive $image
if ($LASTEXITCODE -ne 0) { throw 'Application image export failed' }
```

If the app build reports `no match for platform in manifest` for `ragflow_deps:latest`, check that the target-platform dependency image was built locally and that the selected builder can see it. Do not substitute an AMD64 dependency image for ARM64. If the export timed out, inspect the image, output and running build before retrying; do not automatically rebuild or ship a partial tar.

## Bundle and Launchers

| Target | App archive | Start / stop / status |
| --- | --- | --- |
| Windows AMD64 (Linux containers) | `images/linux-amd64/ragflow-local_<version>.tar` | `start-ragflow.ps1`, `stop-ragflow.ps1`, `status-ragflow.ps1` |
| Ubuntu AMD64 | `images/linux-amd64/ragflow-local_<version>.tar` | `scripts/ubuntu-amd64/{start,stop,status}.sh` |
| Ubuntu ARM64 | `images/linux-arm64/ragflow-local_<version>.tar` | `scripts/ubuntu-arm64/{start,stop,status}.sh` |

Also ship `docker-compose.ragflow.yml`, app environment settings or template, `check-release.ps1`, `README.md` with quick start and rollback instructions, `RELEASE_NOTES.md`, `BUILD_STATUS.md`, and `release-manifest.json`. Preserve both platform directories even for a single-platform update; do not treat an absent archive as generated.

- Start through the base deployment's `start-app-base.ps1 -App ragflow` (Windows) or `bash scripts/ubuntu-<arch>/start-app-base.sh ragflow` (Ubuntu), then verify the required services are running on the shared network. Provide bounded readiness checks before marking the app ready. Validate the actual sibling entry points: a syntax-valid launcher that falls back to already-running base services does not implement automatic startup. The Ubuntu status entry point is `scripts/ubuntu-<arch>/status-app-base.sh`.
- Before reusing a local image, confirm its tag, architecture, and, when replacing a build under a reused tag, identity against the approved archive. Load the matching tar if necessary and recheck the platform after loading; reject mismatches before `compose up`. Offline installation must not fall back to pulling from a registry. Test the app port settings separately from base ports. `-SkipBasePortCheck` is only for confirmed listeners of the intended shared stack.
- Stop only the RAGFlow Compose project by default. Stop and status must not load, pull, or build images or run an `up` command. Do not remove shared networks or volumes. Shared shutdown is a separate operator action after confirming no other consumers; the base project's documented confirmation rules still apply.

## Read-Only Validation

Use the same checks for a documentation-only rehearsal on the current bundle or for a candidate release. Keep `Passed`, `Failed`, and `Not run` distinct.

1. When editing this skill, run the skill creator's `quick_validate.py` on this directory, check the link from `AGENTS.md`, and run `git diff --check`.
2. Run `check-release.ps1 -SkipDocker` from the bundle. With the app `.env` selected, run `docker compose --project-name ragflow-app -f docker-compose.ragflow.yml --env-file .env config --quiet` there. Inspect the normalized service/image/network configuration without logging credentials. Parse PowerShell launchers with the PowerShell parser and Ubuntu scripts with `bash -n`; match the startup/status paths against the current sibling and verify default stop is app-only. Syntax checks are not startup tests.
3. For each required platform compare actual tar size and SHA256 with `release-manifest.json`. Inspect the archive without `docker load`: use `tar -xOf <archive> manifest.json` and the tagged entry's `Config` member to verify `os` and `architecture`. If the archive uses a different layout, verify the equivalent OCI index/config. `check-release.ps1` currently prints hashes and only warns about missing tars; a clean exit alone does not verify the platform, the expected hash, or artifact completeness.

Do not publish if a required artifact or launcher contract check fails. In validate-only mode stop here, report the findings, and leave the bundle, Docker images, and services unchanged.

## Runtime Evidence and Closeout

For an authorized runtime test, use the target platform launcher and the configured Web/Nginx port (default `8080`). With bounded retries, check UI HTTP 200, `/api/v1/system/ping` returns `pong`, `/api/v1/system/version` matches the build, and `/api/v1/system/healthz` returns HTTP 200 with `db`, `doc_engine`, `redis`, `storage`, and overall `status` all `ok`. A running container or a listening port alone is insufficient. If browser automation is in scope, test it separately on ARM64: the Dockerfile still references x64 Chrome and ChromeDriver artifacts. Verify stopping the app leaves the shared services running; use the previous app archive and settings for rollback only after checking data/schema compatibility.

Before moving an accepted candidate into the release directory, update the manifest and build status with the source commit, image tag and identity, archive path/size/SHA256, required base capabilities and compatibility, and build/static/runtime results for each platform. Report exactly which platforms were generated or retained and which checks ran. An AMD64 runtime pass is not evidence for ARM64, and prior evidence cannot be reused for a different archive.
