# 開発方針＆開発環境ルール(RUNO)

作業ドライブは`F:\runo`(本リポジトリのclone直下)。全リポジトリ共通ルールの正本は
[`open-raid-z`](https://github.com/aon-co-jp/open-raid-z)の`CLAUDE.md`。
過去の記録(HANDOFF・経緯・多言語版)は`CLAUDE-ARCHIVE.md`にある。毎回は読まず、必要な箇所だけ検索して読むこと。
このファイルは短く保つ(長い記録は`PORTING.md`か`CLAUDE-ARCHIVE.md`へ)。

## このリポジトリの役割

`aon-co-jp`エコシステム全体のメタ索引(`README.md`)。各プロジェクトの実装は持ち込まない。
索引は各プロジェクトのREADME/CLAUDEに基づき、推測で埋めない。
`aruaru-tokyo`の`/open-aruaru-runo-iLumi`と内容を手動で合わせる。
組織: https://github.com/aon-co-jp 。複数リポジトリ横断の到達点は`PORTING.md`。

## 共通ルール

- 開発・TEST・DEBUGはローカルPC(WSL含む)。VPSは配備と実測確認だけ。
- VPS向けビルドはWSL`Ubuntu-24.04`で`vps-build.sh`、`check-glibc.sh`で検査(glibc 2.39)。
- 文書は`README.md`(英)と`README.japan.md`/日英併記を同期する。
- JSONはRJSON(クレート`rjson`、`parse_secure_sonic`/`parse_secure`、上限つき)。serde_jsonが残る所は1.0.157以上。
- Node.jsは使わない(許可された試験を除く)。
- RESTは私たちの開発で使わず利用者にも勧めないが、pl2pl利用者が使うことは禁止しない(2026-12-07)。
- Windowsのインストーラーは`.exe`。関連部品の既定の場所は`C:\aon-co-jp\open-easy-web\`。
- GUI・インストーラーは複数解像度と導入/削除を試験(`pdf-r2l-rs`の`scripts/ui-test/`・`docs/UI-TEST-CHECKLIST.md`)。
- 製品紹介`easy-web.tokyo/<製品>`には`/demo`を付ける。
- 姉妹(RPoem・open-cosmo・Reaxt・RPoRea・RMojo・RTypeScript・RJavaScript・RNode.js・pl2pl)は同時に開発する。
- 変換後のソースは読みやすく安全に(版の固定・本文の上限・127.0.0.1・nosniff・変換できない所は報告)。
- 低VRAMのノウハウ: `aruaru-llm/docs/LOW-VRAM-KNOWHOW.md`。

## Versionless API の方針 / Versionless API policy (2026-11-25)
URL・パッケージ名に`v1`を付けない。足すだけで進化させる(追加欄は省略可、知らない欄は無視、
名前変更は新名を足して旧を非推奨、期限は6か月以上かつ使用0を確認、enumの未知値は許容、安全上の緊急修正は例外)。
詳細は`API-POLICY.md`。
*No `v1` in URLs or package names; evolve by adding only.*

## API 方針: REST 全廃・gRPC / Connect へ (2026-11-04)
新しいRESTは作らない。ブラウザ/`curl`はConnect unary(`POST /<package>.<Service>/<Method>`、JSON)、
サービス間はgRPC/gRPC-web、GraphQLは読み取り専用。既存RESTは触るときに移して消す。
例外: ACME、OAuth/OIDCコールバック、第三者Webhook、ヘルスチェック、静的ファイル、OTLP。
*No new REST; Connect for browsers, gRPC between services.*

## 完成まで作り切る方針 / Finish everything policy (2026-11-27)
未確認は確認し、未実施は実施し、未了は完成させる。調査(日英・GitHub)→実装→実測→文書(日英)→push。
「できた」は実測した範囲だけ。確認を取るもの: 元に戻せない削除、秘密の公開、所有者の認証・決済・実機操作、システム設定の変更。
*Finish unfinished work; claim only what was measured; confirm irreversible or owner-only actions.*

## RUNO — shared review / 共通レビュー

Distinguish network services from local build scripts when reporting the Python migration.

Python の移行状況はネットワークサービスとローカルのビルドスクリプトを分けて報告します。

Use the checks in [AGENTS.md](AGENTS.md) for Claude, ChatGPT and Codex. / Claude、ChatGPT、Codex で同じ確認手順を使います。
