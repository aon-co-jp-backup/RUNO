# Policy inventory

The daily check reports missing policy markers and unreadable files. It never edits repositories. Without configuration it checks RUNO only. Register a GitHub App with Contents read access, install it on the intended repositories and set the RUNO Actions variable APP_CLIENT_ID and secret APP_PRIVATE_KEY. Run versionless-sync manually to confirm the scope. The token is issued per run. ORG_SYNC_TOKEN is unused. Only aggregate counts are published.

# 方針の掲載状況の確認

毎日、方針の目印がない文書と読み取れない文書を集計します。リポジトリへの書き込みは行いません。未設定時の対象は RUNO のみです。Contents の読み取り権限で GitHub App を登録し、対象リポジトリにインストールしてください。RUNO の Actions 変数 APP_CLIENT_ID とシークレット APP_PRIVATE_KEY を設定し、versionless-sync を手動実行して対象範囲を確認します。トークンは実行ごとに発行します。ORG_SYNC_TOKEN は使用しません。公開するのは集計値のみです。

