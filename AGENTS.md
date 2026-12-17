# RUNO — Codex / ChatGPT

## Working in RUNO

Read [POLICY.md](POLICY.md) and the relevant section of [PORTING.md](PORTING.md). Treat historical handoff messages as context.

For each migrated service, trace the listening process to its executable and check whether a Python process still accepts network requests.

Distinguish network services from local build scripts when reporting the Python migration.

移行したサービスごとに待ち受けプロセスと実行ファイルを照合し、Python がネットワーク要求を受けていないか確認します。

Python の移行状況はネットワークサービスとローカルのビルドスクリプトを分けて報告します。

Keep API changes backward compatible and versionless. Do not introduce REST. Report checks run and checks skipped. Keep existing translations aligned. Ask before adding README.japan.md.
