# POLICY (aon-co-jp 共通方針の索引)

- API方針の正本: [API-POLICY.md](API-POLICY.md)(日英独露)
- 共通指示書: [API-MIGRATION-BRIEF.md](API-MIGRATION-BRIEF.md)
- 言語変換の共通の形(IR)の方針: [`pl2pl`](https://github.com/aon-co-jp/pl2pl) の `src/ir.rs`(入力側)と `src/ir_emit.rs`(書き出し側)。変換できない所は黙って消さず TODO で残す。出力を変えない変更は、前後の出力の diff が空で確かめる。(2026-11-19)
- Policy for the shared shape (IR) of language conversion: `src/ir.rs` (input side) and `src/ir_emit.rs` (writer side) in [`pl2pl`](https://github.com/aon-co-jp/pl2pl). Parts that cannot be converted are never dropped silently; they stay as TODO notes. A change that must not alter the output is proven by an empty diff of the output before and after. (2026-11-19)

## REST 全廃の編集記録・実施状況 (2026-11-06)

### 日本語
- **決定(2026-11-04、ユーザー)**: aon-co-jp 全リポジトリで REST API を廃止し、Connect(ブラウザ/`curl`)と gRPC / gRPC-web(サービス間)へ移す。方針の正本は [`API-POLICY.md`](API-POLICY.md)、担当への共通指示は [`API-MIGRATION-BRIEF.md`](API-MIGRATION-BRIEF.md)、残りの一覧は [`API-REST-REMAINING-20261106.md`](API-REST-REMAINING-20261106.md)。
- **実施状況(origin 基準の静的な目安)**: REST風ルート 509(11-04)→481(11-05)→**318(11-06)**。移行済み: open-english・aruaru-search・aruaru-llm・open-web-server・RS-Sync。ほぼ移行: aruaru-db(残8)。作業中: open-cosmo(残22)、RPoem(23、第1段階)。
- **未移行**: RS-EC 28 / RS-Blog 22 / aruaru.tokyo 17 / aruaru-IME 14 / aon.tokyo 13 / backup-to-discord-by-github 11 ほか小規模。**例外か自前かの判定待ち**: open-gitea・open-redmine(Gitea/Redmine互換なら例外)、ows-base・ows-stream(管理APIは自前なら移行)。
- **進め方**: 各リポジトリで 調査 → 分類(移す/例外/ブラウザGET) → 開発 → TEST → 記録(README/CLAUDE/PORTING/POLICY) → 本番反映。同時に動かす担当は最大2つ。例外は理由と規格URLつきで `version-control` の台帳へ。
- **正直な注意**: この節は記録であり、全リポジトリの完了を意味しない。各リポジトリへの同内容の追記は、担当セッションがそのリポジトリを移行する際に行う。本番反映済みと確認できたのは open-english(直接確認)と RS-Sync(担当報告)のみ。

### English
- **Decision (2026-11-04, user)**: abolish REST across all aon-co-jp repositories; move to Connect (browser/`curl`) and gRPC / gRPC-web (service-to-service). Policy source: `API-POLICY.md`; shared instructions: `API-MIGRATION-BRIEF.md`; remaining list: `API-REST-REMAINING-20261106.md`.
- **Status (static estimate, origin-based)**: REST-like routes 509 (11-04) → 481 (11-05) → **318 (11-06)**. Migrated: open-english, aruaru-search, aruaru-llm, open-web-server, RS-Sync. Nearly: aruaru-db (8 left). In progress: open-cosmo (22), RPoem (23, stage 1).
- **Not migrated**: RS-EC 28, RS-Blog 22, aruaru.tokyo 17, aruaru-IME 14, aon.tokyo 13, backup-to-discord-by-github 11, and small ones. **Exception-or-own undecided**: open-gitea, open-redmine, ows-base, ows-stream.
- **Process**: per repository: survey → classify → build → test → record (README/CLAUDE/PORTING/POLICY) → deploy. At most two assignees at a time. Exceptions go to the `version-control` ledger with reason and standard URL.
- **Caveat**: this is a record, not a claim that every repository is done; each repository's own docs are updated by its assignee when it is migrated. Production deployment is confirmed only for open-english and RS-Sync.

## 2026-11-19 大きなモデル対応の調査と分割重み対応 / Large-model research and sharded weights (10 languages)

### 日本語
- **結論**: 東芝のシミュレーテッド分岐(SB)は**組合せ最適化(イジング/QUBO)の高速解法**で、LLMの推論そのものを速める技術ではない。使えるとすれば「どのエキスパート/層をGPU・RAM・ディスクのどこへ置くか」の配置計画をQUBOにする案だが、**効果は未検証**。DeepSeekの「折り畳み」に当たる技術は特定できていない。候補はMLA(KVキャッシュの低ランク圧縮)、MoE、FP8(論文では学習用)。MLA・MoEの遅延読み込みは`open-cuda`の`deepseek_arch.rs`に実装済み。
- **実装済み(main)**: Qwen2.5の分割重み(`model.safetensors.index.json`+複数ファイル)の取得(`aruaru-llm`、単一ファイルが404のときだけ分割取得、ストリーム書き込み)と読み込み(`open-cuda-llm`)。モックと合成データのテスト成功。実在の3Bは2分割・6.17GBと確認。
- **未了**: 実3Bの読み込み実測(f32展開で約12GB+生6GB、空きRAM約15GBでは危険)、7B(約15GB)はf32では32GB機に入らず遅延読み込み/量子化が必要、SB配置案の試作、DeepSeekの指す技術の確認(**ユーザーに要確認**)、CPU速度の実測。

### English
- **Findings**: Toshiba's Simulated Bifurcation (SB) is a fast solver for **combinatorial optimization (Ising/QUBO)**; it does not speed up LLM inference itself. The only plausible use is planning where experts/layers live (GPU, RAM, disk) as a QUBO, which is **unproven**. We could not identify what "DeepSeek folding" means; candidates are MLA (low-rank KV-cache compression), MoE, and FP8 (training-side in the paper). MLA and lazy MoE loading already exist in `open-cuda`'s `deepseek_arch.rs`.
- **Done (main)**: sharded Qwen2.5 weights (`model.safetensors.index.json` plus several files): download in `aruaru-llm` (only when the single file returns 404, streamed to disk) and loading in `open-cuda-llm`. Mock and synthetic tests pass. The real 3B model is confirmed to be 2 shards, 6.17 GB.
- **Open**: a real 3B load measurement (f32 expansion is about 12 GB plus 6 GB raw; risky with about 15 GB free), 7B (about 15 GB) does not fit a 32 GB machine in f32 and needs lazy loading or quantization, a prototype of SB placement, confirming what DeepSeek technique is meant (**ask the user**), CPU speed measurements.

### 简体中文
- **结论**:东芝的模拟分岔(SB)是**组合优化(Ising/QUBO)的快速求解方法**,并不能直接加速大模型推理。唯一可能的用法是把专家/层放在GPU、内存、磁盘哪里的规划写成QUBO,**效果未验证**。"DeepSeek折叠"具体指什么尚未确定,候选有MLA(KV缓存低秩压缩)、MoE、FP8(论文中用于训练)。MLA与MoE延迟加载已在`open-cuda`的`deepseek_arch.rs`中实现。
- **已完成(main)**:支持分片权重(`model.safetensors.index.json`+多个文件)的下载(`aruaru-llm`,仅在单文件返回404时启用,流式写盘)与加载(`open-cuda-llm`);模拟与合成测试通过。真实3B为2个分片、6.17GB。
- **未完成**:真实3B加载实测、7B(约15GB)需延迟加载或量化、SB配置原型、向用户确认DeepSeek所指技术、CPU速度实测。

### 繁體中文
- **結論**:東芝的模擬分岔(SB)是**組合最佳化(Ising/QUBO)的快速求解法**,並不能直接加速大型模型推論。唯一可能的用途是把專家/層放在GPU、記憶體、磁碟何處的規劃寫成QUBO,**效果未驗證**。「DeepSeek摺疊」具體指什麼尚未確定,候選為MLA(KV快取低秩壓縮)、MoE、FP8(論文中用於訓練)。MLA與MoE延遲載入已在`open-cuda`的`deepseek_arch.rs`實作。
- **已完成(main)**:支援分片權重(`model.safetensors.index.json`+多個檔案)的下載(`aruaru-llm`,僅在單檔回傳404時啟用,串流寫入)與載入(`open-cuda-llm`);模擬與合成測試通過。真實3B為2個分片、6.17GB。
- **未完成**:真實3B載入實測、7B(約15GB)需延遲載入或量化、SB配置原型、向使用者確認DeepSeek所指技術、CPU速度實測。

### 한국어
- **결론**: 도시바의 시뮬레이티드 분기(SB)는 **조합 최적화(Ising/QUBO)의 빠른 풀이법**이며 LLM 추론 자체를 빠르게 하지는 않습니다. 전문가/레이어를 GPU·RAM·디스크 어디에 둘지의 배치 계획을 QUBO로 만드는 용도만 생각할 수 있고 **효과는 검증되지 않았습니다**. "DeepSeek 접기"가 무엇인지는 특정하지 못했으며 후보는 MLA(KV 캐시 저랭크 압축), MoE, FP8(논문에서는 학습용)입니다. MLA와 MoE 지연 로딩은 `open-cuda`의 `deepseek_arch.rs`에 이미 구현되어 있습니다.
- **완료(main)**: 분할 가중치(`model.safetensors.index.json`+여러 파일)의 다운로드(`aruaru-llm`, 단일 파일이 404일 때만, 스트리밍 저장)와 로딩(`open-cuda-llm`). 모의·합성 테스트 통과. 실제 3B는 2분할, 6.17GB.
- **미완료**: 실제 3B 로딩 측정, 7B(약 15GB)는 지연 로딩/양자화 필요, SB 배치 시제품, DeepSeek가 가리키는 기술 확인(사용자에게 질문 필요), CPU 속도 측정.

### Deutsch
- **Ergebnis**: Toshibas Simulated Bifurcation (SB) ist ein schneller Löser für **kombinatorische Optimierung (Ising/QUBO)** und beschleunigt die LLM-Inferenz selbst nicht. Denkbar ist nur, die Platzierung von Experten/Schichten (GPU, RAM, Festplatte) als QUBO zu planen; **die Wirkung ist ungeprüft**. Was mit „DeepSeek-Faltung“ gemeint ist, konnten wir nicht klären; Kandidaten sind MLA (Low-Rank-Kompression des KV-Caches), MoE und FP8 (im Paper fürs Training). MLA und verzögertes MoE-Laden gibt es bereits in `deepseek_arch.rs` von `open-cuda`.
- **Erledigt (main)**: geteilte Gewichte (`model.safetensors.index.json` plus mehrere Dateien): Download in `aruaru-llm` (nur wenn die Einzeldatei 404 liefert, gestreamt) und Laden in `open-cuda-llm`. Mock- und Synthetiktests bestehen. Das echte 3B-Modell hat 2 Teile, 6,17 GB.
- **Offen**: Messung mit echtem 3B, 7B (ca. 15 GB) braucht verzögertes Laden oder Quantisierung, SB-Prototyp, Klärung der gemeinten DeepSeek-Technik (Nutzer fragen), CPU-Geschwindigkeit.

### Français
- **Conclusion** : la bifurcation simulée (SB) de Toshiba est un solveur rapide d'**optimisation combinatoire (Ising/QUBO)** ; elle n'accélère pas l'inférence des LLM elle-même. Seul usage plausible : planifier le placement des experts/couches (GPU, RAM, disque) sous forme de QUBO, **non vérifié**. Nous n'avons pas pu identifier ce que désigne le « pliage DeepSeek » ; candidats : MLA (compression de rang faible du cache KV), MoE, FP8 (pour l'entraînement dans l'article). MLA et le chargement paresseux du MoE existent déjà dans `deepseek_arch.rs` d'`open-cuda`.
- **Fait (main)** : poids fragmentés (`model.safetensors.index.json` et plusieurs fichiers) : téléchargement dans `aruaru-llm` (seulement si le fichier unique renvoie 404, écriture en flux) et chargement dans `open-cuda-llm`. Tests simulés et synthétiques réussis. Le vrai 3B compte 2 fragments, 6,17 Go.
- **À faire** : mesure avec le vrai 3B, le 7B (≈15 Go) exige chargement paresseux ou quantification, prototype SB, confirmer la technique DeepSeek visée (demander à l'utilisateur), vitesse CPU.

### Español
- **Conclusión**: la bifurcación simulada (SB) de Toshiba es un solucionador rápido de **optimización combinatoria (Ising/QUBO)**; no acelera la inferencia del LLM en sí. Lo único plausible es planificar dónde colocar expertos/capas (GPU, RAM, disco) como QUBO, **sin verificar**. No pudimos identificar qué es el «plegado de DeepSeek»; candidatos: MLA (compresión de rango bajo de la caché KV), MoE y FP8 (en el artículo, para entrenamiento). MLA y la carga perezosa de MoE ya existen en `deepseek_arch.rs` de `open-cuda`.
- **Hecho (main)**: pesos fragmentados (`model.safetensors.index.json` y varios archivos): descarga en `aruaru-llm` (solo si el archivo único da 404, en flujo) y carga en `open-cuda-llm`. Pruebas simuladas y sintéticas correctas. El 3B real tiene 2 fragmentos, 6,17 GB.
- **Pendiente**: medir con el 3B real, el 7B (≈15 GB) requiere carga perezosa o cuantización, prototipo SB, confirmar qué técnica de DeepSeek se pretende (preguntar al usuario), velocidad en CPU.

### Português
- **Conclusão**: a bifurcação simulada (SB) da Toshiba é um solucionador rápido de **otimização combinatória (Ising/QUBO)**; ela não acelera a inferência do LLM em si. O único uso plausível é planejar onde colocar especialistas/camadas (GPU, RAM, disco) como QUBO, **não verificado**. Não conseguimos identificar o que é o «dobramento da DeepSeek»; candidatos: MLA (compressão de baixo posto do cache KV), MoE e FP8 (no artigo, para treino). MLA e o carregamento preguiçoso de MoE já existem em `deepseek_arch.rs` do `open-cuda`.
- **Feito (main)**: pesos fragmentados (`model.safetensors.index.json` e vários arquivos): download no `aruaru-llm` (só se o arquivo único retornar 404, em fluxo) e carregamento no `open-cuda-llm`. Testes simulados e sintéticos passam. O 3B real tem 2 fragmentos, 6,17 GB.
- **Pendente**: medição com o 3B real, o 7B (≈15 GB) exige carregamento preguiçoso ou quantização, protótipo SB, confirmar a técnica da DeepSeek pretendida (perguntar ao usuário), velocidade em CPU.

### Русский
- **Вывод**: имитация бифуркации (SB) Toshiba — быстрый решатель **комбинаторной оптимизации (Ising/QUBO)**, она не ускоряет сам вывод LLM. Единственное правдоподобное применение — планирование размещения экспертов/слоёв (GPU, ОЗУ, диск) в виде QUBO, **не проверено**. Что такое «складывание DeepSeek», выяснить не удалось; кандидаты: MLA (низкоранговое сжатие KV-кэша), MoE и FP8 (в статье — для обучения). MLA и отложенная загрузка MoE уже есть в `deepseek_arch.rs` проекта `open-cuda`.
- **Готово (main)**: разделённые веса (`model.safetensors.index.json` и несколько файлов): загрузка в `aruaru-llm` (только если одиночный файл даёт 404, потоковая запись) и чтение в `open-cuda-llm`. Тесты на имитации и синтетике проходят. Настоящая 3B — 2 части, 6,17 ГБ.
- **Не сделано**: замер на настоящей 3B, 7B (≈15 ГБ) требует отложенной загрузки или квантования, прототип SB, уточнить у пользователя, какая техника DeepSeek имеется в виду, скорость на CPU.

## 2026-11-19 いまの状況と、これから作るもの / Where we are now, and what comes next

### 日本語(やさしく)
**いまできること**: pl2pl は、PHP(Laravel など)や Python や Java で書かれたウェブアプリを、Python の FastAPI に作り直すお助けロボットです。道順(ルート)、データの入れ物(モデル)、見た目の部品(Blade の画面)、見張り番(ミドルウェア)まで変えられます。通し試験は 55 項目すべて合格です。
**新しく直したところ**: 「新しい版が出たら自動で確かめる」機能(`pl2pl watch`)が、古い道具のまま試していたので、合格しても本当の確認になっていませんでした。いまは、毎回**まっさらな部屋(新しい venv)に最新版を入れてから**試験します。fastapi 0.165 で本当に通ることを確かめました。Windows では WSL の中で動かすので、まちがった警報も出ません。
**これからやること(確認はいりません。自動で順に進めます)**:
1. 毎晩・毎朝の自動実行の登録(まちがい警報が出ないことを確かめてから)
2. メールが本当に届くかの確認(このPCにはメール送信の設定がありません)
3. aruaru-llm・Kokkos・open-cuda・open-directx での GPU 実行の確認
4. PHP の細かい残り(クラス部品のメソッドなど)
5. 8 か国語の文書を最新に合わせる
**人に聞くこと**: 元の COBOL_to / Java_to を消す作業だけは、元に戻せないので、最後に必ずあなたに聞きます。
**ルール**: 「未了(まだ終わっていないこと)は確認せず、自動で進める」と決まっています。

### English (simple words, easy to read)
**What it can do now**: pl2pl is a helper robot. It rebuilds web apps written in PHP (like Laravel), Python or Java into Python FastAPI. It can change routes, data models, Blade screens and middleware. All 55 end-to-end checks pass.
**What we fixed today**: The "check new versions by itself" feature (`pl2pl watch`) used old tools for its tests. So a pass did not really prove anything. Now every check starts in a **clean new room (a fresh venv), installs the newest version, and then runs the tests**. We confirmed it really passes on fastapi 0.165. On Windows it runs inside WSL, so false alarms are gone.
**What comes next (no need to ask; we go on by ourselves, in order)**:
1. Register the nightly and morning runs (after we are sure there are no false alarms)
2. Check that e-mail really arrives (this PC has no mail settings)
3. Check GPU runs with aruaru-llm, Kokkos, open-cuda and open-directx
4. Small PHP leftovers (class-component methods, and so on)
5. Bring the 8 other language docs up to date
**What we still ask a person**: deleting the original COBOL_to / Java_to cannot be undone, so we always ask you first.
**Rule**: "Unfinished work goes on automatically, without asking." This is the standing rule.

## 2026-11-19 大きなAIモデルを動かす取り組みの現状 / Running bigger AI models: status and plan

### 日本語(やさしい説明)
**いまできること**
- 大きなAIモデルは、重さが1つのファイルでなく「いくつかに分かれたファイル」で配られることがあります。これを**自動で全部ダウンロードして、読み込める**ようになりました(`aruaru-llm` と `open-cuda`)。
- 本物の Qwen2.5-3B(約6GB、2つに分割)を、このパソコン(メモリ32GB、GPUなし)で**実際に読み込んで文章を作れる**ことを確かめました。読み込み約48秒、文章づくりは1秒に約0.6語(遅いけれど動きます)。
- 読み込みは「ファイルを丸ごとメモリに入れず、必要な所だけ読む」やり方に変えたので、メモリの使いすぎが減りました。

**調べて分かったこと**
- 東芝の「シミュレーテッド分岐」や富士通の「デジタルアニーラ」は、「たくさんの選択肢から一番よい組み合わせを探す」道具です。AIの文章づくりを直接速くする道具ではありません。使うなら「どの部品をどこに置くか」「どの部分を何ビットに縮めるか」を決める所です(研究論文はまだ少ない)。
- 「折り畳み(Model Folding)」は、似た部分をまとめてモデルを小さくする方法です。DeepSeek の MLA(記憶の圧縮)・MoE(専門家を必要な分だけ使う)・FP8(数を小さく表す)も同じ仲間の工夫です。
- 実験: 学習済みの Qwen に後からMLA圧縮をかけると、記憶を25%減らしただけで品質が落ち(迷い度 7.1→12.7)、50%減らすと文が壊れました。**後付けのMLAは使えない**と分かりました(DeepSeekは最初からその形で学習しています)。

**これから作るもの(確認なしで順に進めます)**
1. 重みを小さい数(f16や量子化)のまま使って、7B級(約12GB)もこのパソコンで動かす。
2. 層ごと・専門家ごとに「何ビットにするか」を自動で決める(まずは普通の計算、あとで焼きなましやSBも試す)。
3. 似た層をまとめる「折り畳み」を試し、品質と速さを必ず測る。
4. 速さの測定を毎回記録し、実用になるまで作る・試す・直すを何度も繰り返す。

**約束**: 未了の作業は、危険でない限り**いちいち確認せず進めます**。ただし、取り返しのつかない削除や、秘密の公開はしません。結果が悪かったときは、悪かったと正直に書きます。

### English (plain words, easy to read)
**What works now**
- Big AI models are often shipped as **several files** instead of one. The program can now **download all the parts and load them** (`aruaru-llm` and `open-cuda`).
- We loaded the real Qwen2.5-3B model (about 6 GB, 2 parts) on this PC (32 GB memory, no GPU) and **it wrote text**. Loading took about 48 seconds; writing was about 0.6 words per second (slow, but it works).
- Loading now reads only the parts it needs instead of copying whole files into memory, so it uses less memory.

**What we learned**
- Toshiba's "Simulated Bifurcation" and Fujitsu's "Digital Annealer" help **pick the best combination from many choices**. They do not make an AI write faster by themselves. They could help decide where to put each part, or how many bits each part gets (papers on this are still few).
- "Model folding" means merging similar parts to make a model smaller. DeepSeek's MLA (memory compression), MoE (use only the needed experts) and FP8 (small numbers) are cousins of this idea.
- Our test: adding MLA compression to an already-trained Qwen cut memory by 25% but made quality worse (perplexity 7.1 to 12.7), and a 50% cut broke the text. **Adding MLA afterwards does not work** (DeepSeek trains with it from the start).

**What we will build next (we go on without asking)**
1. Keep weights in small numbers (f16 or quantized) so 7B-size models (about 12 GB) can run on this PC.
2. Choose bits per layer and per expert automatically (plain math first, annealing or SB later).
3. Try "folding" similar layers, and always measure quality and speed.
4. Record every speed test, then build, test and fix again and again until it is truly useful.

**Promise**: for unfinished work we **go on without asking each time**, unless it is dangerous. We never do irreversible deletes or publish secrets. If a result is bad, we say so honestly.

## 2026-11-19 大きなAIを小さなパソコンで動かす / Running big AI on a small PC (10 languages, easy words)

### 日本語
**できたこと**: 大きなAIは、重さが「いくつかのファイル」に分かれていることがあります。それを自動でぜんぶダウンロードして、読めるようになりました。本物のAI(Qwen 3B、約6GB)を、GPUのないふつうのパソコンで動かして、文章を作れました。ちょっと遅いけれど、ちゃんと動きます。
**わかったこと**: 東芝や富士通の「最適な組み合わせを探す機械」は、AIを直接速くする道具ではありません。「どの部品を何ビットに縮めるか」を決める手伝いに使えるかもしれません。作ったあとの記憶の圧縮(MLA)は、品質が落ちるので使えませんでした。
**これから**: AIの重さを小さい数で持って、もっと大きなAI(約12GB)も動かします。「確認しないで進める」ので、止まらずに作って、試して、直します。

### English
**Done**: Big AI models often come in several files. The program now downloads every part and loads them. We ran a real AI (Qwen 3B, about 6 GB) on an ordinary PC without a GPU, and it wrote text. It is a bit slow, but it works.
**Learned**: The "best-combination finder" machines from Toshiba and Fujitsu do not make AI faster by themselves. They might help decide how many bits each part gets. Squeezing the memory afterwards (MLA) hurt quality, so we cannot use it.
**Next**: Keep the AI's weights in small numbers so even bigger AI (about 12 GB) can run. We go on without asking each time: build, test and fix again and again.

### 简体中文
**已完成**:大型AI的权重常被拆成好几个文件。现在程序能自动全部下载并读取。我们在没有显卡的普通电脑上运行了真正的AI(Qwen 3B,约6GB),它能写出文字。虽然有点慢,但是能用。
**发现**:东芝和富士通那种"找最佳组合的机器"不能直接让AI变快,也许能帮忙决定每个部分用几位数。事后压缩记忆(MLA)会让质量变差,所以不能用。
**接下来**:用更小的数字保存权重,让更大的AI(约12GB)也能运行。我们不会每次都问,而是不停地做、测、改。

### 繁體中文
**已完成**:大型AI的權重常被拆成好幾個檔案。現在程式能自動全部下載並讀取。我們在沒有顯示卡的一般電腦上執行了真正的AI(Qwen 3B,約6GB),它能寫出文字。雖然有點慢,但可以用。
**發現**:東芝和富士通那種「找最佳組合的機器」不能直接讓AI變快,也許能幫忙決定每個部分用幾位元。事後壓縮記憶(MLA)會讓品質變差,所以不能用。
**接下來**:用更小的數字保存權重,讓更大的AI(約12GB)也能執行。我們不會每次都詢問,而是不停地做、測、改。

### 한국어
**해낸 일**: 큰 AI는 무게(가중치)가 여러 파일로 나뉘어 있을 때가 많아요. 이제 프로그램이 전부 자동으로 내려받아 읽을 수 있어요. 그래픽카드가 없는 보통 컴퓨터에서 진짜 AI(Qwen 3B, 약 6GB)를 돌려 글을 만들었어요. 조금 느리지만 잘 돼요.
**알게 된 것**: 도시바와 후지쯔의 "가장 좋은 조합을 찾는 기계"는 AI를 직접 빠르게 하지는 않아요. 각 부분을 몇 비트로 줄일지 정하는 데 도움이 될 수는 있어요. 나중에 기억을 줄이는 방법(MLA)은 품질이 떨어져서 쓸 수 없었어요.
**앞으로**: 무게를 더 작은 숫자로 들고 있어서 더 큰 AI(약 12GB)도 돌릴 거예요. 매번 묻지 않고 만들고, 시험하고, 고치기를 계속해요.

### Deutsch
**Geschafft**: Große KI-Modelle bestehen oft aus mehreren Dateien. Das Programm lädt jetzt alle Teile selbst herunter und liest sie. Wir haben eine echte KI (Qwen 3B, etwa 6 GB) auf einem normalen PC ohne Grafikkarte laufen lassen, und sie hat Text geschrieben. Etwas langsam, aber es klappt.
**Gelernt**: Die „Maschinen, die die beste Kombination suchen“ von Toshiba und Fujitsu machen eine KI nicht von selbst schneller. Sie könnten helfen zu entscheiden, wie viele Bits jeder Teil bekommt. Das nachträgliche Zusammendrücken des Gedächtnisses (MLA) machte die Qualität schlechter, deshalb nutzen wir es nicht.
**Als Nächstes**: Die Gewichte in kleineren Zahlen speichern, damit noch größere KI (etwa 12 GB) läuft. Wir machen ohne Rückfrage weiter: bauen, testen, verbessern, immer wieder.

### Français
**Fait** : Les grosses IA sont souvent livrées en plusieurs fichiers. Le programme télécharge maintenant toutes les parties et les lit. Nous avons fait tourner une vraie IA (Qwen 3B, environ 6 Go) sur un PC ordinaire sans carte graphique, et elle a écrit du texte. C'est un peu lent, mais ça marche.
**Appris** : Les « machines qui cherchent la meilleure combinaison » de Toshiba et Fujitsu ne rendent pas l'IA plus rapide toutes seules. Elles pourraient aider à choisir combien de bits donner à chaque partie. Compresser la mémoire après coup (MLA) a abîmé la qualité, donc nous ne l'utilisons pas.
**Ensuite** : Garder les poids en plus petits nombres pour faire tourner de plus grosses IA (environ 12 Go). Nous continuons sans demander à chaque fois : construire, tester, corriger, encore et encore.

### Español
**Hecho**: Las IA grandes suelen venir en varios archivos. Ahora el programa descarga todas las partes y las lee. Ejecutamos una IA real (Qwen 3B, unos 6 GB) en un PC normal sin tarjeta gráfica y escribió texto. Es un poco lento, pero funciona.
**Aprendido**: Las «máquinas que buscan la mejor combinación» de Toshiba y Fujitsu no hacen más rápida a la IA por sí solas. Podrían ayudar a decidir cuántos bits da cada parte. Comprimir la memoria después (MLA) empeoró la calidad, así que no lo usamos.
**Siguiente**: Guardar los pesos con números más pequeños para que corran IA aún más grandes (unos 12 GB). Seguimos sin preguntar cada vez: construir, probar y arreglar una y otra vez.

### Português
**Feito**: As IAs grandes costumam vir em vários arquivos. Agora o programa baixa todas as partes e as lê. Rodamos uma IA de verdade (Qwen 3B, cerca de 6 GB) num PC comum sem placa de vídeo, e ela escreveu texto. É um pouco lento, mas funciona.
**Aprendido**: As «máquinas que procuram a melhor combinação» da Toshiba e da Fujitsu não deixam a IA mais rápida sozinhas. Elas podem ajudar a decidir quantos bits cada parte recebe. Comprimir a memória depois (MLA) piorou a qualidade, então não usamos.
**Próximo**: Guardar os pesos em números menores para rodar IAs ainda maiores (cerca de 12 GB). Seguimos sem perguntar toda vez: construir, testar e consertar, de novo e de novo.

### Русский
**Сделано**: Большие ИИ часто поставляются в нескольких файлах. Теперь программа сама скачивает все части и читает их. Мы запустили настоящий ИИ (Qwen 3B, около 6 ГБ) на обычном компьютере без видеокарты, и он написал текст. Немного медленно, но работает.
**Узнали**: «Машины, которые ищут лучшую комбинацию» от Toshiba и Fujitsu сами по себе ИИ не ускоряют. Возможно, они помогут решить, сколько бит дать каждой части. Сжатие памяти задним числом (MLA) ухудшило качество, поэтому мы его не используем.
**Дальше**: Хранить веса в меньших числах, чтобы запускать ещё более крупные ИИ (около 12 ГБ). Мы продолжаем без вопросов каждый раз: строим, проверяем, исправляем снова и снова.

## 最優先機能 / Top-priority feature: 組み合わせを選べる変換 (`pl2pl web --backend ...`) (2026-11-19, 10 languages)

```
pl2pl web <dir> --backend <rust-axum|rust-poem|fastapi|rfastapi|rpoem|rporea>
                [--frontend bootstrap-ts|rust-wasm|none] [--db none|mysql|mariadb|postgres|sqlite] --out <dir>
```
COBOL は変換器で、C / C++ / Fortran は「そのままビルドして呼ぶ橋渡し」(`legacy/build.sh`)で、選んだ組み合わせのアプリの骨組みになります。Axum 版は実際に起動して呼び出しの成功を確認済みです(COBOL と C/C++)。RPoem / RPoRea は Bootstrap・TypeScript なし(Rust→WASM)。

### 日本語
やさしく言うと、「古いプログラム(COBOL・C・C++・Fortran)を、今のウェブのしくみに乗せる」機能です。サーバーは Axum・Poem・FastAPI・RPoem・RPoRea から、画面は HTML5・CSS3・TypeScript・Bootstrap から、データベースは MySQL・MariaDB・PostgreSQL・SQLite から、好きな組み合わせを選べます。COBOL は書き換えて変換します。C・C++・Fortran は元のまま動かし、ウェブから呼べるようにします(まだ Rust への書き換えはしません)。メインフレーム・UNIX・Linux・Windows・Mac の COBOL を別の OS の COBOL へ直す機能は `pl2pl cobol`(IBM→GnuCOBOL)にあります。
### English
In simple words: it puts old programs (COBOL, C, C++, Fortran) onto today's web. You pick the server (Axum, Poem, FastAPI, RPoem or RPoRea), the screen (HTML5, CSS3, TypeScript, Bootstrap) and the database (MySQL, MariaDB, PostgreSQL or SQLite) in any allowed mix. COBOL is rewritten. C, C++ and Fortran keep running as they are, and the web calls them (they are not rewritten into Rust yet). Turning COBOL from one OS into COBOL for another OS is `pl2pl cobol` (IBM to GnuCOBOL).
### 简体中文
简单地说:把旧程序(COBOL、C、C++、Fortran)放到今天的网页上。服务器可选 Axum、Poem、FastAPI、RPoem、RPoRea;界面可选 HTML5、CSS3、TypeScript、Bootstrap;数据库可选 MySQL、MariaDB、PostgreSQL、SQLite,自由组合。COBOL 会被改写;C、C++、Fortran 保持原样运行,由网页调用(暂不改写成 Rust)。把 COBOL 从一个系统转到另一个系统用 `pl2pl cobol`。
### 繁體中文
簡單地說:把舊程式(COBOL、C、C++、Fortran)放到現在的網頁上。伺服器可選 Axum、Poem、FastAPI、RPoem、RPoRea;畫面可選 HTML5、CSS3、TypeScript、Bootstrap;資料庫可選 MySQL、MariaDB、PostgreSQL、SQLite,自由搭配。COBOL 會被改寫;C、C++、Fortran 維持原樣執行,由網頁呼叫(暫不改寫成 Rust)。把 COBOL 從一個系統轉到另一個系統用 `pl2pl cobol`。
### 한국어
쉽게 말하면, 오래된 프로그램(COBOL, C, C++, Fortran)을 지금의 웹에 올려 주는 기능입니다. 서버는 Axum, Poem, FastAPI, RPoem, RPoRea 중에서, 화면은 HTML5, CSS3, TypeScript, Bootstrap 중에서, 데이터베이스는 MySQL, MariaDB, PostgreSQL, SQLite 중에서 마음대로 조합할 수 있습니다. COBOL은 다시 써서 변환하고, C·C++·Fortran은 그대로 실행하면서 웹에서 부릅니다(아직 Rust로 다시 쓰지는 않습니다). COBOL을 다른 OS의 COBOL로 바꾸는 일은 `pl2pl cobol`이 합니다.
### Deutsch
Einfach gesagt: Alte Programme (COBOL, C, C++, Fortran) werden ins heutige Web gebracht. Man wählt Server (Axum, Poem, FastAPI, RPoem oder RPoRea), Oberfläche (HTML5, CSS3, TypeScript, Bootstrap) und Datenbank (MySQL, MariaDB, PostgreSQL oder SQLite) frei im erlaubten Rahmen. COBOL wird umgeschrieben; C, C++ und Fortran laufen unverändert und werden vom Web aus aufgerufen (noch nicht nach Rust umgeschrieben). COBOL für ein anderes Betriebssystem erzeugt `pl2pl cobol`.
### Français
En termes simples : on met de vieux programmes (COBOL, C, C++, Fortran) sur le web d'aujourd'hui. On choisit le serveur (Axum, Poem, FastAPI, RPoem ou RPoRea), l'écran (HTML5, CSS3, TypeScript, Bootstrap) et la base de données (MySQL, MariaDB, PostgreSQL ou SQLite) dans les combinaisons permises. Le COBOL est réécrit ; C, C++ et Fortran tournent tels quels et sont appelés par le web (pas encore réécrits en Rust). Pour du COBOL d'un autre système, voir `pl2pl cobol`.
### Español
En palabras sencillas: lleva programas antiguos (COBOL, C, C++, Fortran) a la web de hoy. Eliges el servidor (Axum, Poem, FastAPI, RPoem o RPoRea), la pantalla (HTML5, CSS3, TypeScript, Bootstrap) y la base de datos (MySQL, MariaDB, PostgreSQL o SQLite) con las combinaciones permitidas. El COBOL se reescribe; C, C++ y Fortran siguen funcionando tal cual y la web los llama (todavía no se reescriben en Rust). Para COBOL de otro sistema operativo, usa `pl2pl cobol`.
### Português
Em palavras simples: leva programas antigos (COBOL, C, C++, Fortran) para a web de hoje. Você escolhe o servidor (Axum, Poem, FastAPI, RPoem ou RPoRea), a tela (HTML5, CSS3, TypeScript, Bootstrap) e o banco de dados (MySQL, MariaDB, PostgreSQL ou SQLite) nas combinações permitidas. O COBOL é reescrito; C, C++ e Fortran continuam rodando como estão e a web os chama (ainda não são reescritos em Rust). Para COBOL de outro sistema, use `pl2pl cobol`.
### Русский
Простыми словами: старые программы (COBOL, C, C++, Fortran) переносятся в сегодняшний веб. Сервер выбирается из Axum, Poem, FastAPI, RPoem, RPoRea; интерфейс — из HTML5, CSS3, TypeScript, Bootstrap; база данных — из MySQL, MariaDB, PostgreSQL, SQLite, в допустимых сочетаниях. COBOL переписывается; C, C++ и Fortran работают как есть, а веб их вызывает (в Rust пока не переписываются). COBOL для другой ОС делает `pl2pl cobol`.

**確認したこと / Verified**: Axum(COBOL 7本・C・C++)を起動して `POST /cobol_to.Program/Run` が正しい出力を返す。全組み合わせの検査は単体試験。**まだ / Not yet**: gfortran の実機ビルド(この PC の WSL に無い)、C/C++/Fortran→Rust の書き換え、COBOL→別 OS の COBOL の拡張、Axum 以外の起動確認。**進め方 / How we work**: 未了は確認せず自動で進める(元のリポジトリの削除だけは最後に確認)。 / Unfinished items go on automatically without asking (only deleting the original repos is confirmed first).

## 2026-11-19 4姉妹(open-cosmo・RPoem・Reaxt・RPoRea)の現状 / Status of the four sister projects
このリポジトリは索引です。実装は各リポジトリにあります: [open-cosmo](https://github.com/aon-co-jp/open-cosmo)・[RPoem](https://github.com/aon-co-jp/RPoem)・[Reaxt](https://github.com/aon-co-jp/Reaxt)・[RPoRea](https://github.com/aon-co-jp/RPoRea)。This repository is only an index; the code lives in the four repositories above.

### 日本語(やさしい説明)
4つは**いつも一緒に**作ります。できていること: Reaxtのサーバーが入口(Cosmo)に参加でき、入口が1つの質問を複数のサーバーに分けて答えをまとめます。`@key`・`@requires`・`@provides`・`@skip`・`@include`・フラグメントにも対応し、本物のサーバー2つで確かめました。これから: `... on 型`の安全な対応(作業中)、書き込み後の取り直し、Reaxtの`Option`、Rust以外からの利用(Mojo・Mac・Android・iPhone)。未了は**確認せず自動で進めます**。

### English (simple words)
We always build the four **together**. Done: a Reaxt server can join the front door (Cosmo), and the front door splits one question across many servers and joins the answers. `@key`, `@requires`, `@provides`, `@skip`, `@include` and fragments work, and we checked it with two real servers. Next: safe `... on Type` support (in progress), re-reading after a write, `Option` in Reaxt, and use from other languages (Mojo, Mac, Android, iPhone). We keep going on unfinished jobs **without asking**.


## 2026-11-19 多言語版 / Translations (8 languages; 日本語・English are above / AI翻訳、ネイティブ確認前)

### 简体中文
**这四个项目始终一起开发。** `RPoem`是地基,`open-cosmo`是大门,`Reaxt`是编写界面和服务器任务的工具,`RPoRea`把RPoem和Reaxt合在一起。改动其中一个,就要检查另外三个,并在同一天更新四个项目的README、CLAUDE、PORTING、POLICY。
- **已经完成**:Reaxt服务器可加入Cosmo(`POST /_reaxt/graphql`);网关把一个问题分给多个服务器再合并答案;`@key`连接不同服务器里的同一个人或物(可嵌套、最多4步);`@requires`、`@provides`、`@skip`、`@include`(也可在无类型条件的片段里使用);Reaxt动作可以有类型并作为`@key`实体公开;用两个真实服务器验证了一次提问合并结果。
- **计划完成**:① 连接计划支持片段(已完成);② 安全支持`... on 类型`;③ 写入后重新读取最新值;④ Reaxt支持`Option`和更复杂的类型;⑤ 更广泛的真实连接测试;⑥ 从其他语言(C ABI)使用RPoRea,先用Mojo验证,再到Mac、Android、iPhone。
- **做事规则**:未完成的工作**无需确认,自动继续**;先测试、在真实服务器上确认后才说"完成";不写入密码等机密;不新增REST。

### 繁體中文
**這四個專案永遠一起開發。** `RPoem`是地基,`open-cosmo`是大門,`Reaxt`是撰寫畫面與伺服器工作的工具,`RPoRea`把RPoem與Reaxt結合在一起。改動其中一個,就要檢查另外三個,並在同一天更新四個專案的README、CLAUDE、PORTING、POLICY。
- **已經完成**:Reaxt伺服器可加入Cosmo(`POST /_reaxt/graphql`);閘道把一個問題分給多個伺服器再合併答案;`@key`連接不同伺服器裡的同一個人或物(可巢狀、最多4步);`@requires`、`@provides`、`@skip`、`@include`(也可用於沒有型別條件的片段);Reaxt動作可以有型別並作為`@key`實體公開;以兩個真實伺服器驗證了一次提問合併結果。
- **預計完成**:① 連接計畫支援片段(已完成);② 安全支援`... on 型別`;③ 寫入後重新讀取最新值;④ Reaxt支援`Option`與更複雜的型別;⑤ 更廣泛的真實連線測試;⑥ 從其他語言(C ABI)使用RPoRea,先以Mojo驗證,再到Mac、Android、iPhone。
- **做事規則**:未完成的工作**不需確認,自動繼續**;先測試、在真實伺服器上確認後才說「完成」;不寫入密碼等機密;不新增REST。

### 한국어
**이 네 프로젝트는 항상 함께 만듭니다.** `RPoem`은 바탕, `open-cosmo`는 현관문, `Reaxt`는 화면과 서버 작업을 쓰는 도구, `RPoRea`는 RPoem과 Reaxt를 합친 것입니다. 하나를 바꾸면 나머지 셋도 확인하고, 같은 날 네 프로젝트의 README, CLAUDE, PORTING, POLICY를 고칩니다.
- **이미 된 것**: Reaxt 서버가 Cosmo에 참여(`POST /_reaxt/graphql`), 게이트웨이가 질문 하나를 여러 서버에 나눠 묻고 답을 합침, `@key`로 서로 다른 서버의 같은 사람·물건을 연결(중첩, 최대 4단계), `@requires`·`@provides`·`@skip`·`@include`(타입 조건 없는 프래그먼트 안에서도 동작), Reaxt 액션에 타입을 주고 `@key` 엔티티로 공개, 실제 서버 2대로 한 번의 질문 결합 확인.
- **만들 예정**: ① 결합 계획에서 프래그먼트 지원(완료), ② `... on 타입`의 안전한 지원, ③ 쓰기 뒤 최신 값 다시 읽기, ④ Reaxt의 `Option`과 더 복잡한 타입, ⑤ 더 넓은 실제 연결 시험, ⑥ 다른 언어(C ABI)에서 RPoRea 사용(Mojo 확인 후 Mac·Android·iPhone).
- **작업 규칙**: 끝나지 않은 일은 **확인 없이 자동으로 계속**합니다. 시험하고 실제 서버에서 확인한 뒤에만 "완료"라고 씁니다. 비밀번호 같은 비밀은 쓰지 않고, 새 REST는 만들지 않습니다.

### Deutsch
**Diese vier Projekte entwickeln wir immer zusammen.** `RPoem` ist das Fundament, `open-cosmo` die Eingangstür, `Reaxt` das Werkzeug für Oberflächen und Server-Aufgaben, `RPoRea` verbindet RPoem und Reaxt. Ändern wir eines, prüfen wir die anderen drei und aktualisieren README, CLAUDE, PORTING und POLICY aller vier am selben Tag.
- **Schon fertig**: Reaxt-Server können Cosmo beitreten (`POST /_reaxt/graphql`); das Gateway verteilt eine Frage auf mehrere Server und fügt die Antworten zusammen; `@key` verbindet dieselbe Person oder Sache aus verschiedenen Servern (verschachtelt, bis zu 4 Schritte); `@requires`, `@provides`, `@skip`, `@include` (auch in Fragmenten ohne Typbedingung); Reaxt-Aktionen haben Typen und können als `@key`-Entitäten angeboten werden; mit zwei echten Servern wurde eine Frage erfolgreich zusammengeführt.
- **Geplant**: ① Fragmente im Verbindungsplan (erledigt); ② `... on Typ` sicher unterstützen; ③ nach dem Schreiben neue Werte lesen; ④ `Option` und komplexere Typen in Reaxt; ⑤ breitere Tests mit echten Verbindungen; ⑥ RPoRea aus anderen Sprachen (C ABI) nutzen, erst Mojo, dann Mac, Android, iPhone.
- **Arbeitsregel**: Unfertiges machen wir **ohne Rückfrage automatisch weiter**. Wir testen, prüfen auf echten Servern und schreiben erst dann „fertig“. Keine Geheimnisse (z. B. Passwörter) in Dateien, keine neuen REST-APIs.

### Français
**Nous développons toujours ces quatre projets ensemble.** `RPoem` est la base, `open-cosmo` la porte d'entrée, `Reaxt` l'outil pour écrire écrans et tâches serveur, `RPoRea` réunit RPoem et Reaxt. Si l'un change, nous vérifions les trois autres et mettons à jour README, CLAUDE, PORTING et POLICY des quatre le même jour.
- **Déjà fait** : un serveur Reaxt peut rejoindre Cosmo (`POST /_reaxt/graphql`) ; la passerelle répartit une question sur plusieurs serveurs et assemble les réponses ; `@key` relie la même personne ou chose située dans des serveurs différents (imbriqué, jusqu'à 4 étapes) ; `@requires`, `@provides`, `@skip`, `@include` (aussi dans les fragments sans condition de type) ; les actions Reaxt ont des types et deviennent des entités `@key` ; une question a été assemblée avec deux vrais serveurs.
- **Prévu** : ① fragments dans le plan de jointure (fait) ; ② `... on Type` de façon sûre ; ③ relire les valeurs après une écriture ; ④ `Option` et types plus riches dans Reaxt ; ⑤ tests de connexion réelle plus larges ; ⑥ utiliser RPoRea depuis d'autres langages (C ABI) : Mojo d'abord, puis Mac, Android, iPhone.
- **Règle de travail** : ce qui n'est pas fini continue **automatiquement, sans demander**. Nous testons, vérifions sur de vrais serveurs, puis seulement écrivons « terminé ». Pas de secrets (mots de passe…) dans les fichiers, pas de nouvelle API REST.

### Español
**Siempre desarrollamos estos cuatro proyectos juntos.** `RPoem` es la base, `open-cosmo` la puerta de entrada, `Reaxt` la herramienta para escribir pantallas y tareas del servidor, y `RPoRea` une RPoem y Reaxt. Si cambiamos uno, revisamos los otros tres y actualizamos README, CLAUDE, PORTING y POLICY de los cuatro el mismo día.
- **Ya funciona**: un servidor Reaxt puede unirse a Cosmo (`POST /_reaxt/graphql`); la pasarela reparte una pregunta entre varios servidores y junta las respuestas; `@key` une la misma persona o cosa que está en servidores distintos (anidado, hasta 4 pasos); `@requires`, `@provides`, `@skip`, `@include` (también en fragmentos sin condición de tipo); las acciones de Reaxt tienen tipos y se publican como entidades `@key`; se juntó una pregunta con dos servidores reales.
- **Planeado**: ① fragmentos en el plan de unión (hecho); ② `... on Tipo` de forma segura; ③ volver a leer los valores tras escribir; ④ `Option` y tipos más ricos en Reaxt; ⑤ pruebas de conexión real más amplias; ⑥ usar RPoRea desde otros lenguajes (C ABI): primero Mojo, luego Mac, Android e iPhone.
- **Regla de trabajo**: lo que falta se sigue **automáticamente, sin pedir confirmación**. Probamos, verificamos en servidores reales y solo entonces escribimos «terminado». Sin secretos (contraseñas) en los archivos y sin nuevas APIs REST.

### Português
**Sempre desenvolvemos estes quatro projetos juntos.** `RPoem` é a base, `open-cosmo` é a porta de entrada, `Reaxt` é a ferramenta para escrever telas e tarefas do servidor, e `RPoRea` une RPoem e Reaxt. Se mudamos um, verificamos os outros três e atualizamos README, CLAUDE, PORTING e POLICY dos quatro no mesmo dia.
- **Já funciona**: um servidor Reaxt pode entrar no Cosmo (`POST /_reaxt/graphql`); o gateway divide uma pergunta entre vários servidores e junta as respostas; `@key` liga a mesma pessoa ou coisa que está em servidores diferentes (aninhado, até 4 passos); `@requires`, `@provides`, `@skip`, `@include` (também em fragmentos sem condição de tipo); as ações do Reaxt têm tipos e viram entidades `@key`; uma pergunta foi juntada com dois servidores reais.
- **Planejado**: ① fragmentos no plano de junção (feito); ② `... on Tipo` de forma segura; ③ reler os valores após escrever; ④ `Option` e tipos mais ricos no Reaxt; ⑤ testes de conexão real mais amplos; ⑥ usar o RPoRea de outras linguagens (C ABI): primeiro Mojo, depois Mac, Android e iPhone.
- **Regra de trabalho**: o que falta continua **automaticamente, sem pedir confirmação**. Testamos, verificamos em servidores reais e só então escrevemos «concluído». Sem segredos (senhas) nos arquivos e sem novas APIs REST.

### Русский
**Эти четыре проекта мы всегда делаем вместе.** `RPoem` — основа, `open-cosmo` — входная дверь, `Reaxt` — инструмент для экранов и серверных задач, `RPoRea` соединяет RPoem и Reaxt. Если меняем один, проверяем остальные три и в тот же день обновляем README, CLAUDE, PORTING и POLICY всех четырёх.
- **Уже работает**: сервер Reaxt может присоединиться к Cosmo (`POST /_reaxt/graphql`); шлюз делит один вопрос между серверами и собирает ответы; `@key` связывает одного и того же человека или предмет из разных серверов (вложенно, до 4 шагов); `@requires`, `@provides`, `@skip`, `@include` (в том числе во фрагментах без условия типа); действия Reaxt имеют типы и открываются как сущности `@key`; на двух настоящих серверах один вопрос успешно объединён.
- **Планируется**: ① фрагменты в плане соединения (готово); ② безопасная поддержка `... on Тип`; ③ перечитывание значений после записи; ④ `Option` и более сложные типы в Reaxt; ⑤ более широкие проверки с реальными соединениями; ⑥ использование RPoRea из других языков (C ABI): сначала Mojo, затем Mac, Android и iPhone.
- **Правило работы**: незавершённое мы продолжаем **автоматически, не спрашивая подтверждения**. Сначала проверяем на настоящих серверах и только потом пишем «готово». Секреты (пароли) в файлы не пишем, новых REST-API не создаём.

## 2026-11-19 到達点と再開用メモ(日本語・リミット前)
**できたこと(pl2pl)**: ①`pl2pl web --backend <rust-axum|rust-poem|fastapi|rfastapi|rpoem|rporea> [--frontend] [--db]` で、サーバー・画面・データベースの組み合わせを選んで変換(COBOL は変換、C・C++・Fortran は元のままビルドして呼ぶ橋渡し)。Axum・Poem・FastAPI は実際に起動して確認済み。②`pl2pl c2rust`(単純な C → Rust、fib で gcc と同じ出力)。③`pl2pl watch` は新版を「まっさらな venv」で試験(WSL)、毎晩 03:00・毎朝 07:00 の自動実行を登録済み。④テストは単体 46 件すべて成功。
**未了(確認せず自動で進める)**: C++・Fortran の Rust 化と C の対応範囲の拡大(ポインタ・構造体・配列)、gfortran での橋渡しの実機確認、RPoem/RPoRea の起動確認、COBOL を別 OS の COBOL へ直す機能の拡張、メール到達の確認、Kokkos の GPU 実行(新しい GPU の機械が必要)、8 か国語文書の更新。クラウド定期実行は GitHub 接続待ち(https://claude.ai/connect-github)。
**人に確認すること**: 元の COBOL_to / Java_to の削除だけ(元に戻せないので最後に確認)。
**再開の手順**: `F:\pl2pl` の `PORTING.md` 末尾を読む。開発・試験はこの PC(WSL)、VPS は配備と確認だけ。`git pull` は VPS の `/root/easy-web.tokyo/pl2pl` で `--ff-only`。


## 2026-11-19 リミット前のチェックポイント(4姉妹・日本語、別アカウントでの再開用)
**到達点(すべてpush済み、試験成功)**
- ゲートウェイ(open-cosmo `remote_subgraphs.rs`): 複数サブグラフへの分割、`@key`結合(入れ子・4段連鎖)、`@requires`/`@provides`、`@skip`/`@include`、型条件なしのインラインフラグメントの展開、`... on 型`(親と同じ型のときだけ展開)。ゲートウェイ試験57件成功。
- Reaxt(`reaxt-actions`): アクションが型を持つ(`Wire::gql_type`・`wire_struct!`)、`@key`エンティティ(`ModuleActions::entity`)、`_entities`、選択の射影(別名・`__typename`・`... on`)、`Option<T>`(null可)、`f64`(Float)、JSONに無いフィールドは`Option`なら`None`。試験15件成功。
- 実機: `serve`と`serve_greeter`(どちらも型付き`Visitor`)をゲートウェイ(`OPEN_RUNO_SUBGRAPHS="名前=URL,..."`)の後ろに置き、1つの質問で`visits`と`count`が`@key`で結合されることを確認。2サーバーにまたがる変更は仕様どおり拒否。
- 文書: 4リポジトリとrunoのREADME/CLAUDE/PORTING/POLICYに、現状・完成予定・きまりを日英と8言語(AI翻訳、ネイティブ確認前)で記載済み。

**未了(この順で、確認不要で自動で進める)**
1. 変更(書き込み)の後に最新の値を取り直す機能。
2. 名前付きフラグメント(`...F`)と、型が違う`... on 型`(インターフェース/ユニオン)への安全な対応。
3. Reaxtの複雑な型(`Option`の入れ子、`HashMap`など)、`Wire`の対応型の拡張。
4. open-cosmoのルーターへReaxtをさらに広く実際につなぐ試験。
5. RPoRea(C ABI)をMojoで確認、Mac・Android・iPhoneへ。
6. クラウドでの軽い仕事の定期実行(2時間ごと): **GitHubをClaudeアカウントに接続**(https://claude.ai/connect-github)してから作る。

**注意**: Reaxtの型の登録(レジストリ)はプロセス内で共有。並列試験では`JSON`か型付きかの表記が揺れるので、SDL試験は`(input: JSON):`までで比べる。ゲートウェイの`OPEN_RUNO_SUBGRAPHS`は`名前=URL`形式。新しいRESTは作らない。秘密は書かない。

**再開用メッセージ**: 前の続きです。`F:\runo\PORTING.md`末尾「リミット前のチェックポイント(4姉妹)」を読んでから、open-cosmo・RPoem・Reaxt・RPoRea の未了を、確認なしで自動で進めてください。区切りごとにREADME/CLAUDE/PORTING/POLICYを10か国語で更新し、commitしてpushします。返答は日本語のみ。

## 2026-11-19 限界前チェックポイント(大きなモデル対応、別アカウントでの再開用)

**完了(すべて main に push 済み)**
- 分割重み(`model.safetensors.index.json`+複数ファイル)の取得(`aruaru-llm` `model_catalog.rs`、単一ファイルが404のときだけ・ストリーム書き込み・導入判定対応)と読み込み(`open-cuda-llm` `qwen_arch.rs`、mmap)。モックと合成データのテスト成功。
- 実機確認(32GB・GPUなし・CPU): Qwen2.5-3B(2分割・6.17GB)を読み込み生成成功(読込約48秒、約0.6語/秒、ppl 8.5)。1.5Bは ppl 7.08。
- 後付けMLA(PCA較正)は実用外: d_c=96でKV−25%だが ppl 12.7、d_c=64で崩れる(ppl 245)。MLAは学習時から入れる設計でないと効かない。
- FP8読み込み `QwenModel::load_fp8`: 量子化を二分探索化・ホスト並列化し、行列積を融合(`opencuda-blas`)。1.5Bで読込340→21秒、生成1067→69秒、ppl 7.27(f32は7.08)、メモリ約1/4。ただしf32より約2.8倍遅い。
- 調査: 東芝SB・富士通デジタルアニーラは組合せ最適化の道具でLLM推論を直接速めない。LLMでの先行例はTree-Ising(重みのQUBO修復、自己申告値)のみ。エキスパートごとのビット配分は線形/整数計画(GEMQ・BitsMoE)。「折り畳み」はModel Folding(ICLR 2025)・Layer Collapse・Sliding-Window Merging・GPTailor。DeepSeekのMLA・MoE遅延読み込みは `deepseek_arch.rs` に実装済み(実在チェックポイントでの通しは未確認)。
- クラウドセッションに調査文書 `docs/LARGE-MODEL-TECHNIQUES.md`(ブランチ `docs/large-model-techniques`)を依頼済み(終了通知は来ない。`aruaru-llm` のブランチを確認すること)。

**未了(確認なしで順に進める方針)**
1. 層ごとの感度測定(層を飛ばす/隣接層を平均する「折り畳み」)と、ビット配分の自動決定(まず貪欲法、次に焼きなまし・SB)。`QwenModel` に層スキップ機構を足して `qwen_mla_bench` 系の例で ppl と速度を測る。
2. FP8がf32より遅い問題(約2.8倍): SIMD化・f16保持・行単位スケール見直し。
3. 7B級(約12〜15GB)の実読み込み: FP8読み込みで32GB機に載るかを実測(要ダウンロード許可内の公開モデル)。
4. 実3BのFP8読み込み実測、`pl2pl llm setup` への分割モデル・FP8の反映、`aruaru-llm` のカタログに3Bの実機確認の記載。
5. 10言語文書は現状分を追記済み。上記の結果が出たら更新する。翻訳はAI作成でネイティブ検証前。

**注意**: `F:\open-cuda` の作業ブランチは `perf/serial-small-gemm`(`HEAD:main` を指定して push している)。`F:\aruaru-llm` は `Cargo.lock` と `data/` に未コミットの変更がある(別作業のもの、コミットしない)。モデルは `F:\aruaru-llm\models\qwen2.5-{1.5b,3b}-instruct`(サイズが大きいので消さない)。測定スクリプト: `open-cuda/crates/open-cuda-llm/examples/qwen_mla_bench.rs`(`QWEN_FP8=1` でFP8、引数にd_c)。


## 2026-11-19 まとめと再開のしかた / Summary and how to resume (日本語・English)

### 日本語(やさしい説明)
**今日できたこと**
- Reaxtのサーバーを、入口(open-cosmo)の後ろに並べて使えるようになりました。入口は、1つの質問を複数のサーバーに分けて聞き、答えを1つにまとめます。
- 別々のサーバーにある「同じ人・同じ物」の情報を、`@key`でつなげます。`@requires`・`@provides`・`@skip`・`@include`・フラグメントにも対応しました。
- Reaxtの仕事(アクション)に「型」(中身の形)を持たせられるようになりました。値が無いかもしれない型(`Option`)や小数(`f64`)も使えます。
- 本物のサーバー2つで、1回の質問に両方の答えが入ることを確かめました。試験はゲートウェイ57件・Reaxt15件が成功しています。

**まだ終わっていないこと(この順に進めます)**
1. 書き込みのあと、最新の値を取り直す。
2. 名前付きフラグメントや、型が違う`... on 型`への安全な対応。
3. Reaxtでもっと複雑な型を使えるようにする。
4. open-cosmoのルーターで、もっと広く実際につなぐ試験。
5. RPoReaをMojo・Mac・Android・iPhoneから使えるか確かめる。
6. 軽い仕事は、クラウドで2時間ごとに自動実行する(先にGitHubをClaudeにつなぐ: https://claude.ai/connect-github)。

**再開のしかた**: 新しい会話で「`F:\runo\PORTING.md`の末尾を読んで、4姉妹(open-cosmo・RPoem・Reaxt・RPoRea)の未了を確認なしで自動で進めて」と伝えてください。**進め方のきまり**: 確認は取らずに進める/試験して本物で確かめてから「できた」と書く/秘密は書かない/新しいRESTは作らない。

### English (natural, plain wording)
**What we got done today**
- Reaxt servers can now sit behind the front door (open-cosmo). The gateway splits one question across several servers and merges the answers into one.
- `@key` links the same person or item that lives on different servers. `@requires`, `@provides`, `@skip`, `@include` and fragments work too.
- Reaxt actions can now carry types (the shape of their data), including optional values (`Option`) and decimals (`f64`).
- With two real servers we confirmed that a single question returns data from both. All tests pass: 57 in the gateway and 15 in Reaxt.

**What is still open (we will go in this order)**
1. Re-read the latest values after a write.
2. Safe support for named fragments and for `... on Type` with a different type.
3. Richer types in Reaxt.
4. Wider real-world tests that connect Reaxt to the open-cosmo router.
5. Check that RPoRea works from Mojo, Mac, Android and iPhone.
6. Run the light jobs in the cloud every two hours (first connect GitHub to Claude: https://claude.ai/connect-github).

**How to resume**: in a new conversation, say "Read the end of `F:\runo\PORTING.md`, then keep working through the open items of the four sister projects (open-cosmo, RPoem, Reaxt, RPoRea) without asking for confirmation." **Working rules**: keep going without asking; test and verify on real systems before saying "done"; never write secrets; do not add new REST APIs.

## 2026-11-19 いまの状況と、つづきのやり方 / Status and how to continue (final checkpoint)

### 日本語(やさしく)
**いまできること**: 古いプログラム(COBOL・C・C++・Fortran)を、いまのウェブのしくみに乗せるお助けロボットです。`pl2pl web --backend ...` で、サーバー(Axum・Poem・FastAPI・RPoem・RPoRea)、画面(HTML5・CSS3・TypeScript・Bootstrap)、データベース(MySQL・MariaDB・PostgreSQL・SQLite)を好きな組み合わせで選べます。COBOL は書き換え、C・C++・Fortran は元のまま動かして呼びます。単純な C は `pl2pl c2rust` で Rust に書き換えられます。新しい版の自動チェック(`pl2pl watch`)は毎晩 03:00・毎朝 07:00 に動きます。
**まだのこと(確認せず、自動で進めます)**: C++・Fortran の Rust 化、C の対応範囲の拡大、Fortran の実機確認、RPoem/RPoRea の起動確認、COBOL から別 OS の COBOL への拡張、メール到達の確認、Kokkos の GPU 実行、8 か国語文書の更新。大きなモデル(3B・7B)の対応は別の記録(`PORTING.md` の大規模モデルの節)にあります。
**人にたずねること**: 元の `COBOL_to` / `Java_to` を消す作業だけです(元に戻せないため)。クラウドの定期実行は、GitHub の接続(https://claude.ai/connect-github)を待っています。
**つづけるには**: `F:\pl2pl\PORTING.md` の末尾から読みます。作る・試すのはこの PC(WSL)で、VPS は入れ替えと確認だけに使います。

### English (plain and friendly)
**What it does now**: pl2pl is a helper robot that puts old programs (COBOL, C, C++, Fortran) onto today's web. With `pl2pl web --backend ...` you pick the server (Axum, Poem, FastAPI, RPoem or RPoRea), the screen (HTML5, CSS3, TypeScript, Bootstrap) and the database (MySQL, MariaDB, PostgreSQL or SQLite) in any allowed mix. COBOL is rewritten; C, C++ and Fortran keep running as they are and the web calls them. Simple C can be rewritten into Rust with `pl2pl c2rust`. The automatic check for new versions (`pl2pl watch`) runs every night at 03:00 and every morning at 07:00.
**Still to do (we go on automatically, no need to ask)**: Rust versions of C++ and Fortran, wider C support, a real Fortran build check, starting RPoem/RPoRea, COBOL to COBOL for another OS, a real mail-arrival check, Kokkos on a GPU, and updating the 8 other language docs. Big-model work (3B and 7B) is recorded separately in the large-model section of `PORTING.md`.
**What we ask a person**: only deleting the original `COBOL_to` / `Java_to` (it cannot be undone). The cloud schedule is waiting for the GitHub connection (https://claude.ai/connect-github).
**To continue**: start from the end of `F:\pl2pl\PORTING.md`. Build and test on this PC (WSL); use the VPS only for swapping binaries and checking.


## 2026-11-19 最終まとめ(リミット前) / Final summary before the limit (日本語・English)

### 日本語(やさしい説明)
**さっき終わったこと**
- **名前付きフラグメント**(`...F`)に対応しました。ゲートウェイは、問い合わせの中の`...F`を、`... on 型 { }`の形に置きかえてから計画します。型が親と同じなら展開し、`@skip`/`@include`も効きます。ぐるぐる回る参照(循環)は、無限ループにならず、そのまま転送します。
- **Reaxtのサーバー**も、名前付きフラグメント・型なしの`... { }`・`@skip`/`@include`(変数もOK)を読めるようになりました。これで、全部の項目が除外されて「分割せずそのまま転送」になった場合も、ちゃんと動きます。
- 本物のサーバー2つをゲートウェイの後ろに置いて、`...F @include(if: $x)`で、`true`なら`visits`と`count`が結合されて返り、`false`なら`id`だけが返ることを確かめました。
- 試験: ゲートウェイ58件、Reaxt16件が成功。

**まだ終わっていないこと**
1. 書き込みのあと、最新の値を取り直す。
2. 型が違う`... on 型`(インターフェース/ユニオン)への安全な対応。
3. Reaxtでもっと複雑な型(`Option`の入れ子、`HashMap`など)を使えるようにする。
4. open-cosmoのルーターで、もっと広く実際につなぐ試験。
5. RPoReaをMojo・Mac・Android・iPhoneから使えるか確かめる。
6. 軽い仕事のクラウド定期実行(先にGitHubをClaudeにつなぐ)。

**再開のしかた**: 新しい会話で「`F:\runo\PORTING.md`の末尾を読んで、4姉妹の未了を確認なしで自動で進めて」と伝えてください。

### English (natural, plain wording)
**What we just finished**
- **Named fragments** (`...F`) are now supported. The gateway rewrites each `...F` into `... on Type { }` before planning. When the type matches the parent it is flattened, and `@skip`/`@include` work. A circular reference does not loop forever; the query is simply forwarded as it is.
- **Reaxt servers** can now read named fragments, untyped `... { }` and `@skip`/`@include` (variables too). So even when every field is excluded and the query is forwarded unsplit, it still works.
- With two real servers behind the gateway, `...F @include(if: $x)` returned `visits` and `count` joined together for `true`, and only `id` for `false`.
- Tests: 58 in the gateway and 16 in Reaxt all pass.

**What is still open**
1. Re-read the latest values after a write.
2. Safe support for `... on Type` with a different type (interfaces and unions).
3. Richer Reaxt types (nested `Option`, `HashMap`, and so on).
4. Wider real-world tests that connect Reaxt to the open-cosmo router.
5. Check that RPoRea works from Mojo, Mac, Android and iPhone.
6. Run the light jobs in the cloud on a schedule (first connect GitHub to Claude).

**How to resume**: in a new conversation, say "Read the end of `F:\runo\PORTING.md`, then keep working through the open items of the four sister projects without asking for confirmation."

- 最終追記 / Last update (2026-11-19): `pl2pl c2rust` は単純な C と C++(cout)に対応。残りは Fortran の Rust 化・RPoem/RPoRea の起動確認・COBOL の別OS拡張(確認せず自動で進める)。再開は `F:\pl2pl\PORTING.md` の末尾から。/ `pl2pl c2rust` now handles simple C and C++ (cout). Still open: Fortran to Rust, starting RPoem/RPoRea, extending COBOL to other OSes (continued automatically, no need to ask). Resume from the end of `F:\pl2pl\PORTING.md`.


## 2026-11-19 追記(リミット前の最後) / Last addition before the limit (日本語・English)

### 日本語(やさしい説明)
- Reaxtのアクションで使える整数の種類を増やしました(`u64`・`i8`・`i16`・`isize`を追加)。範囲の外の数(たとえば`i8`に`300`)や、負の数を`u64`に入れようとすると、エラーになります。試験は17件成功です。
- ゲートウェイの試験は58件成功のままです。名前付きフラグメント(`...F`)と`@skip`/`@include`は、本物のサーバー2つで確かめ済みです。
- **残りの仕事**: ①書き込みのあとに最新の値を取り直す ②型が違う`... on 型`(インターフェース/ユニオン) ③Reaxtのもっと複雑な型 ④open-cosmoのルーターでの広い実機試験 ⑤RPoReaをMojo・Mac・Android・iPhoneから使う ⑥軽い仕事のクラウド定期実行(先にGitHubをClaudeにつなぐ)。
- 再開のしかた: 新しい会話で「`F:\runo\PORTING.md`の末尾を読んで、4姉妹の未了を確認なしで自動で進めて」と伝えてください。

### English (natural, plain wording)
- Reaxt actions can now use more integer types (`u64`, `i8`, `i16` and `isize` were added). Out-of-range numbers (for example `300` as an `i8`) and negative numbers for a `u64` are rejected with an error. 17 tests pass.
- The gateway still passes its 58 tests. Named fragments (`...F`) and `@skip`/`@include` were checked with two real servers.
- **Still open**: (1) re-read the latest values after a write; (2) `... on Type` with a different type (interfaces and unions); (3) richer Reaxt types; (4) wider real-world tests with the open-cosmo router; (5) use RPoRea from Mojo, Mac, Android and iPhone; (6) run the light jobs in the cloud on a schedule (first connect GitHub to Claude).
- How to resume: in a new conversation, say "Read the end of `F:\runo\PORTING.md`, then keep working through the open items of the four sister projects without asking for confirmation."

## 2026-11-19 まとめ: 大きなAIを小さなパソコンで / Summary: big AI on a small PC

### 日本語(やさしい説明)
**できたこと**
- 重さが「いくつかのファイル」に分かれた大きなAIを、自動でぜんぶダウンロードして読めるようになりました(`aruaru-llm`・`open-cuda`)。
- 本物の Qwen2.5-3B(約6GB)を、GPUのないふつうのパソコンで動かして文章を作れました(読み込み約48秒、1秒に約0.6語)。
- 重さを「FP8」という小さい数で持つ方法を作りました。メモリが約4分の1になり、品質はほぼ同じです(迷い度 7.08→7.27)。速くする工夫で、読み込みは340秒→21秒、文章づくりは1067秒→69秒になりました。まだ普通の方法より約2.8倍遅いので、メモリが足りないときの手段です。

**試してわかったこと(正直な結果)**
- 後から記憶を圧縮する「MLA」は、品質が落ちるので使えません(25%減で迷い度 7.1→12.7、50%減で文が壊れる)。
- 「折り畳み(層を飛ばす)」を1.5Bで試しました。1層ずつ飛ばすと、真ん中あたりの層(5・10・12・15番など)は飛ばしてもほとんど平気でしたが、1番・24番・26番は大事でした。3層飛ばすと迷い度7.19(元7.08)で、速さは約7%だけ上がり、答えが少し不正確になりました。6層以上飛ばすと壊れます。**学び直しなしの層飛ばしは、効果が小さい**とわかりました。
- 東芝の「シミュレーテッド分岐」や富士通の「デジタルアニーラ」は、「いちばん良い組み合わせを探す」道具で、AIを直接速くはしません。使うなら「どの層を飛ばすか」「何ビットにするか」を決める所ですが、まだ試していません。

**これから(確認せず順に進めます)**
1. 層を飛ばす組み合わせを、焼きなましやSBで探して、貪欲法と比べる。
2. FP8を速くする(SIMD、f16保持)。
3. 7B(約12〜15GB)をFP8で32GBのパソコンに載せられるか測る。
4. `pl2pl llm setup` に分割モデルとFP8を反映する。

**約束**: 危なくない未了は、いちいち聞かずに進めます。取り返しのつかない削除や秘密の公開はしません。悪い結果も正直に書きます。

### English (plain and friendly)
**What works now**
- Big AI models are often split into several files. The program now downloads every part and loads them (`aruaru-llm` and `open-cuda`).
- We ran the real Qwen2.5-3B model (about 6 GB) on an ordinary PC with no GPU, and it wrote text (about 48 seconds to load, about 0.6 words per second).
- We built a way to keep the weights as small "FP8" numbers. Memory drops to about a quarter and quality stays almost the same (perplexity 7.08 to 7.27). After speed fixes, loading went from 340 s to 21 s and writing from 1067 s to 69 s. It is still about 2.8 times slower than the normal way, so it is for when memory is short.

**What we tested (honest results)**
- Squeezing the memory afterwards with MLA does not work: it hurts quality (25% smaller gave perplexity 7.1 to 12.7; 50% smaller broke the text).
- We tried "folding" by skipping layers on the 1.5B model. Skipping one layer at a time showed that many middle layers (5, 10, 12, 15 and so on) barely matter, while layers 1, 24 and 26 matter a lot. Skipping three layers gave perplexity 7.19 (from 7.08), only about 7% faster, with slightly less accurate answers. Skipping six or more breaks the model. **Skipping layers without retraining gives only a small gain.**
- Toshiba's Simulated Bifurcation and Fujitsu's Digital Annealer find the best combination among many choices. They do not speed up the AI by themselves. They could help choose which layers to skip or how many bits to use, but we have not tried that yet.

**What comes next (we go on without asking)**
1. Search for the best set of layers to skip with annealing or SB, and compare with the greedy way.
2. Make FP8 faster (SIMD, f16 storage).
3. Measure whether 7B (about 12 to 15 GB) fits a 32 GB PC with FP8.
4. Bring sharded models and FP8 into `pl2pl llm setup`.

**Our promise**: for safe unfinished work we go on without asking each time. We never do irreversible deletes or publish secrets, and we report bad results honestly.


## 2026-11-19 追記: 書き込みのあとの取り直し(実機確認) / Re-reading after a write (verified)

### 日本語(やさしい説明)
- 書き込み(変更)が型付きの結果を返すとき、**同じ1回の質問で、別のサーバーの最新の値も受け取れる**ことを、本物のサーバー2つで確かめました。例: `mutation { Touch(input:{id:"a1"}) { id visits count } }` は、書き込み(`visits`)を**1回だけ**実行し、そのあと`count`を別のサーバーから読みます(2回続けて呼ぶと`visits`は1、2と増えます)。
- 仕組みは、これまでの「変更は1回だけ実行して、読み取りだけをほかのサーバーへつなぐ」計画です。新しい仕組みを足さなくても、取り直しの目的を満たしています。`serve_greeter`に`Touch`の例を足しました。
- この項目(書き込み後の取り直し)は完了にします。残りは、型が違う`... on 型`、Reaxtのもっと複雑な型、広い実機試験、Mojo/Mac/Android/iPhone、クラウドの定期実行(先にGitHubをClaudeにつなぐ)です。

### English (natural, plain wording)
- When a write returns a typed result, **one single request can also bring back the latest values from another server**. We checked this with two real servers. Example: `mutation { Touch(input:{id:"a1"}) { id visits count } }` runs the write (`visits`) **exactly once**, then reads `count` from the other server (calling it twice makes `visits` go 1, then 2).
- It works through the existing plan: run the mutation once and join only read-only fields from other servers. No new mechanism was needed to meet the goal. We added a `Touch` example to `serve_greeter`.
- We mark this item (re-reading after a write) as done. Still open: `... on Type` with a different type, richer Reaxt types, wider real-world tests, Mojo/Mac/Android/iPhone, and the scheduled cloud runs (first connect GitHub to Claude).

- 2026-11-19 追記 / Update: `pl2pl cobol --os/--dialect` を追加、RPoem/RPoRea の骨組みを実際に実行して確認。/ Added `pl2pl cobol --os/--dialect`; the RPoem/RPoRea scaffold was run for real. 詳細 / details: `F:\pl2pl\PORTING.md`.


## 2026-11-19 リミット前の最終まとめ(2回目) / Final summary before the limit, part 2 (日本語・English)

### 日本語(やさしい説明)
**終わったこと**
- **`... on 型`**: スキーマに「インターフェース」や「ユニオン」が1つも無いときは、型が違う`... on 別の型`は絶対に当てはまらないので、安全に取り除けるようにしました(`SubgraphModel.has_abstract`で判定)。インターフェース/ユニオンがあるときは、これまでどおり通常の転送にします。ゲートウェイ試験59件・federation試験16件が成功。
- **Androidスマホでの実機試験**: `librporea_ffi.so`(aarch64)をスマホ(A401OP)に入れ、Cのテストプログラム(`RPoRea/bindings/c/android_test.c`)で、サーバー起動・Connectの呼び出し(200)・ファイル配信・拒否(403)・GETは405(RESTなし)を確認し、すべて成功しました。
- **書き込み後の取り直し**: 実機で確認済み(前の節)。

**まだ終わっていないこと**
1. **Mojo**: WSLにMojoを入れて、`RPoRea`のC ABIを呼ぶ確認と`bindings/mojo`の作成(導入中。入ったら、動かして書く)。
2. Reaxtのもっと複雑な型(`Option`の入れ子、`HashMap`など)。
3. open-cosmoのルーターでの、もっと広い実機試験。
4. Mac・iPhoneでの確認。
5. 軽い仕事のクラウド定期実行(先にGitHubをClaudeにつなぐ)。

**再開のしかた**: 新しい会話で「`F:\runo\PORTING.md`の末尾を読んで、4姉妹の未了を確認なしで自動で進めて」と伝えてください。

### English (natural, plain wording)
**What is done**
- **`... on Type`**: when a schema has no interface or union at all, a fragment on a different type can never match, so it is now safely dropped (decided by `SubgraphModel.has_abstract`). When interfaces or unions exist, the query is forwarded unsplit as before. 59 gateway tests and 16 federation tests pass.
- **Real Android phone test**: we put `librporea_ffi.so` (aarch64) on the phone (A401OP) and ran a C test program (`RPoRea/bindings/c/android_test.c`). Starting the server, a Connect call (200), static assets, a denial (403) and GET returning 405 (no REST) all passed.
- **Re-reading after a write**: verified on real servers (previous section).

**What is still open**
1. **Mojo**: install Mojo in WSL, check that it can call RPoRea's C ABI, and write `bindings/mojo` (the install is running; once it finishes we run and write it).
2. Richer Reaxt types (nested `Option`, `HashMap`, and so on).
3. Wider real-world tests with the open-cosmo router.
4. Checks on Mac and iPhone.
5. Scheduled cloud runs for light jobs (first connect GitHub to Claude).

**How to resume**: in a new conversation, say "Read the end of `F:\runo\PORTING.md`, then keep working through the open items of the four sister projects without asking for confirmation."

## 2026-11-19 最後の追記: 飛ばす層の探し方 / Last note: choosing which layers to skip

### 日本語(やさしい説明)
- **やったこと**: AIの「飛ばしてもよい層」を、3つ選ぶ問題として2通りで探しました。(1)貪欲法=いちばん良い層を1つずつ足す。(2)焼きなまし=選び方を少しずつ入れ替えて探す。同じ試行回数(78回)で比べました。
- **結果(Qwen2.5-1.5B)**: 貪欲法は {5, 12, 15} 番で迷い度 7.187(元は 7.08)。焼きなましは {12, 15, 16} 番で 7.438。**この小さな問題では、焼きなましは貪欲法に勝てませんでした。** 5個の場合の比較は途中です。
- **気をつけること**: 1つの短い文だけで選んでいるので、その文にだけ合った選び方かもしれません。別の文でも確かめる必要があります。
- **ずっと言えること**: 東芝SBや富士通デジタルアニーラは、層がもっと多い大きなAIや、ビット配分のように選択肢が爆発する問題で試す価値があります。今回の小さな問題では、ふつうの方法で足ります。
- **アップロード**: コードと文書は GitHub の `main` に push しました。VPS には、きれいなクローンだけ安全に更新します(再ビルドや再起動はしません)。
- **これから(確認せず進めます)**: 5個の比較を終える、別の文で確かめる、FP8を速くする、7Bを測る、`pl2pl llm setup` に反映する。

### English (plain and friendly)
- **What we did**: We looked for three "layers that are safe to skip" in two ways. (1) Greedy: add the best layer one at a time. (2) Annealing: swap choices little by little. Both got the same number of tries (78).
- **Result (Qwen2.5-1.5B)**: Greedy picked layers {5, 12, 15} with perplexity 7.187 (the original is 7.08). Annealing picked {12, 15, 16} with 7.438. **On this small problem, annealing did not beat greedy.** The comparison for five layers is still running.
- **A caution**: We chose using one short sentence, so the choice may fit only that sentence. We must check with other sentences.
- **What still holds**: Toshiba's Simulated Bifurcation and Fujitsu's Digital Annealer are worth trying on bigger models with many more layers, or on problems like bit allocation where the choices explode. For this small problem, the plain method is enough.
- **Upload**: Code and docs are pushed to `main` on GitHub. On the VPS we only update clean clones safely (no rebuild, no restart).
- **Next (we go on without asking)**: finish the five-layer comparison, check with other sentences, make FP8 faster, measure 7B, and bring it into `pl2pl llm setup`.


## 2026-11-20 Mojoでの確認(WSL) / Mojo check (WSL) (日本語・English)

### 日本語(やさしい説明)
- **Mojo 1.2.0をWSL(Ubuntu)に入れました**(`pip install mojo`、仮想環境`~/mojo-venv`)。MojoはWindowsでは直接動かないので、WSLで使います。
- **MojoからRPoReaのC ABIを実際に呼ぶ試験**(`RPoRea/bindings/mojo/test_rporea.mojo`)が成功しました: ライブラリ読み込み → バージョン取得 → ビルダー作成 → ファイル登録 → サーバー起動 → HTTPで`hello from mojo`を取得(200) → 未登録のメソッドは404。実行のしかた: `RPOREA_LIB=/root/rporea-target/release/librporea_ffi.so mojo test_rporea.mojo`(WSL)。
- **Mojo 1.2での書き方のコツ**: ポインタは`Int`で渡す(`Int(s.unsafe_ptr())`)。`len(String)`は使えないので`byte_length()`。Pythonの値は`Int(py=...)`・`String(py=...)`で変換する。
- **まだ**: Mojoの関数をC側のコールバックとして渡す部分(`rporea_method`)は未了。Mac・iPhoneの確認も未了。
- Androidスマホ(A401OP)での実機試験は、前の節のとおり成功済みです。

### English (natural, plain wording)
- **Mojo 1.2.0 is installed in WSL (Ubuntu)** (`pip install mojo`, virtual environment `~/mojo-venv`). Mojo does not run natively on Windows, so we use it through WSL.
- **A test that calls RPoRea's C ABI from Mojo** (`RPoRea/bindings/mojo/test_rporea.mojo`) passes: load the library, read the version, create a builder, register a file, start the server, fetch `hello from mojo` over HTTP (200), and get 404 for an unregistered method. Run it in WSL with `RPOREA_LIB=/root/rporea-target/release/librporea_ffi.so mojo test_rporea.mojo`.
- **Tips for Mojo 1.2**: pass pointers as `Int` (`Int(s.unsafe_ptr())`); `len(String)` is not allowed, so use `byte_length()`; convert Python values with `Int(py=...)` and `String(py=...)`.
- **Still open**: passing a Mojo function as a C callback (`rporea_method`), and the Mac and iPhone checks.
- The real-phone test on the Android device (A401OP) passed earlier (see the previous section).


## 2026-11-20 追記: Mojoの関数をコールバックとして渡せた / A Mojo function works as a C callback (日本語・English)

### 日本語(やさしい説明)
- **Mojoで書いた関数を、RPoReaのメソッド(`rporea_method`)として登録できました。** `RPoRea/bindings/mojo/test_callback.mojo` で、`POST /demo.v1.Echo/Say` に`{"a":1}`を送ると、Mojoの関数が`{"echo":{"a":1}}`を返し、200になることを確かめました。
- 書き方のコツ: コールバックは`def 名前(user: Int, body: Int, blen: UInt, dst: Int, cap: UInt) abi("C") -> Int`と書きます(`out`はMojoの予約語なので`dst`)。ポインタは`Int`で受け取り、`UnsafePointer[UInt8, MutAnyOrigin](unsafe_from_address=...)`で読み書きします。登録のときは、関数をそのまま引数に渡します。
- 実行のしかた(WSL): `RPOREA_LIB=/root/rporea-target/release/librporea_ffi.so mojo test_callback.mojo`。
- **まだ**: Mac・iPhoneでの確認、Reaxtのもっと複雑な型、open-cosmoでの広い実機試験、クラウドの定期実行(先にGitHubをClaudeにつなぐ)。

### English (natural, plain wording)
- **A function written in Mojo can now be registered as an RPoRea method (`rporea_method`).** In `RPoRea/bindings/mojo/test_callback.mojo`, a `POST /demo.v1.Echo/Say` with `{"a":1}` returned `{"echo":{"a":1}}` with status 200, produced by the Mojo function.
- Tips: write the callback as `def name(user: Int, body: Int, blen: UInt, dst: Int, cap: UInt) abi("C") -> Int` (`out` is a reserved word in Mojo, so use `dst`). Receive pointers as `Int` and read or write them with `UnsafePointer[UInt8, MutAnyOrigin](unsafe_from_address=...)`. When registering, pass the function itself as the argument.
- Run it in WSL: `RPOREA_LIB=/root/rporea-target/release/librporea_ffi.so mojo test_callback.mojo`.
- **Still open**: the Mac and iPhone checks, richer Reaxt types, wider real-world tests with open-cosmo, and the scheduled cloud runs (first connect GitHub to Claude).

- 2026-11-20 追記 / Update: `pl2pl f2rust`(単純な Fortran → Rust)を追加。残り: RPoem サーバー実登録・メール到達確認・Kokkos GPU・gfortran 実機確認。/ Added `pl2pl f2rust` (simple Fortran to Rust). Still open: real RPoem server registration, mail-arrival check, Kokkos on a GPU, a real gfortran comparison.

- 2026-11-20 追記 / Update: 本物の gfortran で Fortran 橋渡しと `pl2pl f2rust` の出力一致を確認。残り: RPoem サーバー実登録・メール到達確認・Kokkos GPU。/ Fortran bridge and `pl2pl f2rust` output verified against a real gfortran. Still open: real RPoem server registration, mail-arrival check, Kokkos on a GPU.

## 2026-11-20 追記: 7Bも動いた / Update: 7B runs too

### 日本語(やさしい説明)
- **7Bが32GBのパソコンで動きました**: Qwen2.5-7B-Instruct(4つに分かれた約15GB)を、FP8で読み込んで文章を作れました。メモリに収まり、読み込みは約3.5分、文章づくりは1語あたり約8秒(とても遅いけれど、動きます)。品質の目安の迷い度は、評価用の文で8.6、別の文で12.2でした。1.5Bの別の文(12.1)とほぼ同じ値です。
- **層を飛ばす方法(折り畳み)の最終結果**: 1つの文だけで飛ばす層を選ぶと、別の文で悪くなりました(5・12・15番を飛ばすと別の文で約15%悪化、5層飛ばすとさらに悪化)。速くなるのは最大でも約14%です。**学び直しなしでは、実用的な効果は小さい**です。貪欲法と焼きなましは、この小さな問題では大差ありませんでした。
- **`pl2pl llm setup` について**: 分割モデルの対応は `aruaru-llm` の `main` に入りました。`pl2pl` が使う配布版(v0.2.5)にはまだ入っていないので、新しい版を出すまで、3Bは今までどおり自動で小さいモデルに下がります。新版を出したら3B・7Bも選べるようにします。
- **これから(確認せず進めます)**: FP8をもっと速くする(SIMDなど)、新しい版の公開、クラウドで頼んだ調査文書の確認。

### English (plain and friendly)
- **7B runs on a 32 GB PC**: We loaded Qwen2.5-7B-Instruct (about 15 GB in four parts) as FP8 and it wrote text. It fits in memory; loading took about 3.5 minutes and writing took about 8 seconds per word (very slow, but it works). The quality score (perplexity) was 8.6 on the test sentence and 12.2 on other sentences, about the same as the 1.5B model on other sentences (12.1).
- **Final result for layer skipping ("folding")**: Choosing layers to skip from a single sentence got worse on other sentences (skipping layers 5, 12 and 15 was about 15% worse on other sentences, and skipping five was worse still). The speed gain is at most about 14%. **Without retraining, the practical gain is small.** On this small problem, greedy search and annealing made little difference.
- **About `pl2pl llm setup`**: Sharded-model support is now on `main` in `aruaru-llm`. The released build that `pl2pl` uses (v0.2.5) does not have it yet, so until a new release, 3B still falls back to a smaller model as before. After the new release, 3B and 7B can be chosen.
- **Next (we go on without asking)**: make FP8 faster (SIMD and more), publish a new release, and check the survey document requested from the cloud.

- 2026-11-20 追記 / Update: RPoem/RPoRea の骨組みを本物の RPoem サーバー(`open-runo-connect-server`)に載せて確認(Connect JSON)。残り: gRPC/gRPC-web の実呼び出し・メール到達・Kokkos GPU。/ The RPoem/RPoRea scaffold runs on the real RPoem server (verified with Connect JSON). Still open: real gRPC/gRPC-web calls, mail arrival, Kokkos on a GPU.


## 2026-11-20 追記: Mac・iPhone・Androidの確認(CI) / Mac, iPhone and Android checks (CI) (日本語・English)

### 日本語(やさしい説明)
- **RPoReaにCI(GitHub Actions)を追加しました**(`RPoRea/.github/workflows/ci.yml`)。結果は**5つすべて成功**です。
  - Linux・macOS・Windows: ビルド、テスト、そして**PythonからC ABIを実際に呼ぶ試験**(macOSでは`.dylib`)。
  - iPhone(iOS): 実機用(`aarch64-apple-ios`)とシミュレーター用(`aarch64-apple-ios-sim`)のビルド。
  - Android(NDK): `aarch64-linux-android`のビルド。
- つまり、**Macでの動作(Python経由の実呼び出し)とiPhone向けのビルドが、CIで確認できました**。Androidはスマホの実機試験も成功済みです。iPhoneの実機・Macの実機での目視確認は、実機が無いのでできていません。
- CIがつまずいた理由と直し方: RPoReaは兄弟のリポジトリを相対パスで使うので、CIでも`Reaxt`・`RPoem`・`RJSON`・`open-web-server`・`RS-SmartTCP`・`open-raid-z`・`open-cpu`・`open-cuda`・`open-directx`を同じ親フォルダーへ取得します(`working-directory: RPoRea`)。新しい兄弟リポジトリを使うようになったら、`ci.yml`に足してください。
- **まだ**: クラウドの定期実行(先にGitHubをClaudeにつなぐ)。iPhone・Macの実機での確認。

### English (natural, plain wording)
- **We added CI (GitHub Actions) to RPoRea** (`RPoRea/.github/workflows/ci.yml`), and **all five jobs pass**.
  - Linux, macOS and Windows: build, tests, and a **Python test that really calls the C ABI** (the `.dylib` on macOS).
  - iPhone (iOS): builds for devices (`aarch64-apple-ios`) and the simulator (`aarch64-apple-ios-sim`).
  - Android (NDK): a build for `aarch64-linux-android`.
- So **running on a Mac (a real call through Python) and building for iPhone are now confirmed in CI**. Android also passed the real-phone test. We have not checked by eye on a real iPhone or a real Mac, because we have no such devices.
- Why CI tripped, and the fix: RPoRea uses sibling repositories through relative paths, so CI also checks out `Reaxt`, `RPoem`, `RJSON`, `open-web-server`, `RS-SmartTCP`, `open-raid-z`, `open-cpu`, `open-cuda` and `open-directx` into the same parent folder (`working-directory: RPoRea`). If RPoRea starts using another sibling repository, add it to `ci.yml`.
- **Still open**: scheduled cloud runs (first connect GitHub to Claude), and real-device checks on iPhone and Mac.


## 2026-11-20 現状と完成予定 / Status and planned work (日本語・English)

### 日本語(やさしい説明)
**現状(実機で確認済み)**
- 4姉妹(open-cosmo・RPoem・Reaxt・RPoRea)は、いつも一緒に作っています。
- ゲートウェイ(open-cosmo)は、複数のサーバーに質問を分けて、答えを1つにまとめます。`@key`・`@requires`・`@provides`・`@skip`・`@include`・名前付きフラグメント・書き込みのあとの取り直しに対応しています。試験はゲートウェイ59件、Reaxt 22件、本物のサーバーを並べた通し試験21項目が成功しています。
- **Reaxt 以外の実装とも結合できます**: Apollo(Node.js)と Rust の async-graphql のサブグラフを、Reaxt と並べて、分割と `@key` 結合が動くことを確かめました。
- Reaxt のアクションは、`Option`・`Vec`・`HashMap`・`f32`・`f64`・各種整数・`Box<T>`・最大6個までのタプルを使えます(v0.1.3 で公開済み)。
- RPoRea は、Python・Mojo・Android(実機)から呼べます。Mac と iPhone は CI での確認までです。
- 全公開リポジトリと非公開9件に、最新の `.md` とインストーラー一覧を出す仕組み(`docs-latest`)が入っています(日本時間 10時・12時・22時ごろ)。

**完成予定(未了)**
1. Mac・iPhone の実機確認(実機がありません)。
2. 7個以上のタプルへの対応(必要になってから)。
3. クラウドでの定期実行(GitHub を Claude につなぐと作れます)。
4. `docs-latest` の定期実行(cron)が実際に動いたかの確認(日本時間 22:07 以降)。
- 対象外にしたもの: `Option` の入れ子(`null` で段が区別できません)。

**決まり**: 終わっていない仕事は確認せず自動で進めます。試験して本物で確かめてから「できた」と書きます。秘密は書きません。新しい REST は作りません。Node.js は、ユーザーが許可した試験(Apollo の相互運用)だけで使います。

### English (plain words)
**Where we are (checked on real systems)**
- We always build the four sisters (open-cosmo, RPoem, Reaxt, RPoRea) together.
- The gateway (open-cosmo) splits a question across several servers and merges the answers. It supports `@key`, `@requires`, `@provides`, `@skip`, `@include`, named fragments and re-reading after a write. 59 gateway tests, 22 Reaxt tests and a 21-check end-to-end run with real servers all pass.
- **It also joins with non-Reaxt implementations**: we ran an Apollo (Node.js) subgraph and a Rust async-graphql subgraph next to Reaxt, and both splitting and `@key` joins worked.
- Reaxt actions can use `Option`, `Vec`, `HashMap`, `f32`, `f64`, the integer types, `Box<T>` and tuples of up to 6 elements (released in v0.1.3).
- RPoRea can be called from Python, Mojo and Android (real phone). Mac and iPhone are checked in CI only.
- Every public repository and 9 private ones have the `docs-latest` workflow, which shows the latest `.md` files and an installer list (about 10:00, 12:00 and 22:00 Japan time).

**Planned (still open)**
1. Real-device checks on Mac and iPhone (we have no devices).
2. Tuples of seven or more (when needed).
3. Scheduled cloud runs (possible once GitHub is connected to Claude).
4. Confirming that the `docs-latest` schedule (cron) really fires (after 22:07 Japan time).
- Left out on purpose: nested `Option` (`null` cannot tell the levels apart).

**Rules**: we go on with unfinished work without asking; we test and verify on real systems before saying "done"; we never write secrets; we add no new REST APIs; Node.js is used only for tests the owner allowed (the Apollo interop).
## 2026-11-20 version-control通知(10リポジトリ)対応の現状と完成予定 / Version-control notice (10 repos): status and plan

### 日本語
**現状(できたこと)**
- **依存の更新と脆弱性の修正**: lettre 0.11.24(RUSTSEC-2026-0560〜0565)を RS-Sync・open-web-server・open-easy-web へ、sqlx 0.9.1+libsqlite3-sys 0.40(RUSTSEC-2026-0459)を RPoem・open-cosmo・open-web-server へ入れ、qrcode 0.15・sonic-rs 0.5 などにも更新。どれもビルドと試験が成功し、push 済み。
- **本番への反映**: lettre を直した open-web-server(入口のサーバー)と open-easy-web を作り直して入れ替えました。14ドメインの応答が入れ替え前と同じ、エラーログ0。旧版は `*.before-lettre-20261120` に残しています。
- **RPoem の脆弱性チェック(security-audit.yml)**: 設定ファイルの書き方の誤りで動いていなかったのを直し、成功を確認。
- **VPS 用ビルドの glibc ずれ対策**: VPS 用の Linux プログラムは WSL の `Ubuntu-24.04`(glibc 2.39)で [`vps-build.sh`](vps-build.sh) を使って作り、[`check-glibc.sh`](check-glibc.sh) で自動検査します。
- **VPS のクローンの最新化**: RPoem・RUNO・open-cosmo・open-cuda・open-web-server・rs-sync・whisper.cpp に加え、遅れていた aruaru-llm・open-bar・open-easy-web-app も最新にしました。
  - aruaru-llm は、手元で変わっているファイル(動いているサービスが更新するニュースのデータ)と届いた変更が重ならないため、そのまま進めました。
  - open-bar と open-easy-web-app は、古い内容への書き戻しやビルドの残りでした。差分を `/root/<名前>-vps-local-20261120.patch` に保存し、`git stash` で退避してから進めたので、いつでも元に戻せます。
  - 動いているプログラムは入れ替えていません。
- **RS-Sync のときどき落ちる試験**: 同期の記録の保存・読み込みに失敗しても黙って無視していたのを直しました(一時ファイル+名前の置き換え、やり直し、失敗の報告)。試験は全109件成功で、問題の試験も25回中25回成功(`d73c2c1`)。ただし、この PC では修正前でも失敗が再現しなかったので、原因が確定したとは言えません。

**完成予定(これから)**
- RS-Sync の今回の修正を、次のリリースで本番に反映する。
- 実スマホのカメラでの QR ログイン、実際の SMTP での `otp_qr` の通し試験(人の操作が必要)。
- VPS の stash とパッチ(open-bar・open-easy-web-app)は、中身が不要と確かめられたら消す(今は残す)。

### English
**Current state (done)**
- **Dependency and security updates**:
  - lettre 0.11.24 (RUSTSEC-2026-0560..0565) in RS-Sync, open-web-server and open-easy-web.
  - sqlx 0.9.1 with libsqlite3-sys 0.40 (RUSTSEC-2026-0459) in RPoem, open-cosmo and open-web-server.
  - Also qrcode 0.15, sonic-rs 0.5 and others.
  - Everything builds, tests pass, and it is pushed.
- **Production**: rebuilt and swapped open-web-server (the front server) and open-easy-web with the lettre fix. All 14 domains answer exactly as before; error log 0. The old binaries are kept as `*.before-lettre-20261120`.
- **RPoem security audit (security-audit.yml)**: it was not running because of a YAML mistake. Fixed, and confirmed passing.
- **glibc mismatch for VPS builds**: VPS Linux binaries are now built in WSL `Ubuntu-24.04` (glibc 2.39) with [`vps-build.sh`](vps-build.sh), and checked automatically by [`check-glibc.sh`](check-glibc.sh).
- **VPS clones updated**: RPoem, RUNO, open-cosmo, open-cuda, open-web-server, rs-sync and whisper.cpp, plus aruaru-llm, open-bar and open-easy-web-app, which had fallen behind.
  - aruaru-llm: the locally changed file is news data written by the running service, and the incoming commits do not touch it, so it fast-forwarded as is.
  - open-bar and open-easy-web-app: the local changes were old-content reverts and build leftovers. They were saved to `/root/<name>-vps-local-20261120.patch` and stashed before the fast-forward, so both can be restored.
  - No running binaries were swapped.
- **RS-Sync flaky test**: failed saves and reads of the sync record were silently ignored. Now the state is written to a temp file and renamed into place, with retries, and failures are reported (`d73c2c1`). All 109 tests pass, and the flaky test passed 25 of 25 runs. Honest note: the failure did not reproduce on this PC even with the old code, so the cause is not proven.

**Planned (next)**
- Ship the RS-Sync fix to production with the next release.
- End-to-end tests that need a person: QR login with a real phone camera, and an `otp_qr` run with real SMTP.
- Remove the VPS stash and patches (open-bar, open-easy-web-app) once they are confirmed unneeded (kept for now).

## 2026-11-20 追記: RS-Sync の同期状態の修正を本番へ反映 / Update: RS-Sync state fix deployed to production

### 日本語
- `d73c2c1`(同期の記録を確実に保存する修正)を、VPS と同じ glibc 2.39 の WSL `Ubuntu-24.04` で作り(`vps-build.sh`、検査OK)、VPS の `rs-sync`(本番)と `rs-sync-demo`(デモ)を入れ替えました。2つは同じプログラムを使っています。
- 旧版は `/root/rs-sync/target/release/rs-sync.before-state-20261120` に残しました。失敗したら自動で元に戻す手順付きで、戻す必要はありませんでした。
- 確認したこと:
  - 本番: `GetLoginMode` 200、認証なしの `ListAccounts` 401。
  - デモ: `GetLoginMode` 200、`ListAccounts` 200。
  - 旧 `/api/accounts` は 404。公開URL 200、`/healthz` 200、エラーログ0、足りないライブラリ0。
- これで「本番への反映」は完了です。残りは、実スマホのカメラでの QR ログインと、実際のメールでの `otp_qr` の通し試験(人の操作が必要)です。

### English
- `d73c2c1` (reliable sync-state saving) was built in WSL `Ubuntu-24.04` with glibc 2.39, the same as the VPS (`vps-build.sh`, check OK). It was swapped into `rs-sync` (production) and `rs-sync-demo` (demo) on the VPS; both use the same binary.
- The old binary is kept at `/root/rs-sync/target/release/rs-sync.before-state-20261120`. The swap had automatic rollback on failure, and no rollback was needed.
- Verified:
  - Production: `GetLoginMode` 200; unauthenticated `ListAccounts` 401.
  - Demo: `GetLoginMode` 200; `ListAccounts` 200.
  - Old `/api/accounts` 404; public URL 200; `/healthz` 200; error log 0; no missing libraries.
- The production deploy is done. Still open: a QR login with a real phone camera and an `otp_qr` run with real mail (both need a person).


## 2026-11-20 現状と完成予定(8言語) / Status and planned work in 8 more languages (AI翻訳・ネイティブ確認前 / AI-translated, not yet native-checked)
日本語・English は直前の節「現状と完成予定 / Status and planned work」にあります。Japanese and English are in the section just above.

### 简体中文
**现状(已在真实环境确认)**:四个姐妹项目(open-cosmo、RPoem、Reaxt、RPoRea)始终一起开发。网关把一个问题分给多个服务器并合并答案,支持 `@key`、`@requires`、`@provides`、`@skip`、`@include`、具名片段和写入后重新读取。网关测试59项、Reaxt 测试22项、用真实服务器的端到端21项全部通过。已确认可与非 Reaxt 的实现(Apollo、Rust 的 async-graphql)联合。Reaxt v0.1.3 已发布(`f32`、`Box<T>`、最多6个元素的元组)。
**计划完成(未完成)**:① Mac 与 iPhone 真机确认(没有设备);② 云端定时执行(GitHub 已连接,但需在新会话或网页中注册,推送还需安装 Claude GitHub App);③ 确认 `docs-latest` 的定时(cron)确实触发。有意不支持:嵌套 `Option`。
**规则**:未完成的工作无需确认自动继续;在真实环境验证后才写"完成";不写入密码等机密;不新增 REST;Node.js 仅用于用户允许的测试。

### 繁體中文
**現況(已在真實環境確認)**:四個姊妹專案(open-cosmo、RPoem、Reaxt、RPoRea)一律一起開發。閘道把一個問題分給多個伺服器並合併答案,支援 `@key`、`@requires`、`@provides`、`@skip`、`@include`、具名片段與寫入後重新讀取。閘道測試59項、Reaxt 測試22項、以真實伺服器進行的端到端21項皆通過。已確認可與非 Reaxt 的實作(Apollo、Rust 的 async-graphql)聯合。Reaxt v0.1.3 已發布(`f32`、`Box<T>`、最多6個元素的元組)。
**預計完成(未完成)**:① Mac 與 iPhone 實機確認(沒有裝置);② 雲端定時執行(GitHub 已連接,但需在新工作階段或網頁中登錄,推送還需安裝 Claude GitHub App);③ 確認 `docs-latest` 的排程(cron)確實觸發。刻意不支援:巢狀 `Option`。
**規則**:未完成的工作不需確認自動繼續;在真實環境驗證後才寫「完成」;不寫入密碼等機密;不新增 REST;Node.js 僅用於使用者允許的測試。

### 한국어
**현황(실제 환경에서 확인)**: 네 자매 프로젝트(open-cosmo, RPoem, Reaxt, RPoRea)는 항상 함께 개발합니다. 게이트웨이는 질문 하나를 여러 서버에 나눠 묻고 답을 합치며, `@key`, `@requires`, `@provides`, `@skip`, `@include`, 이름 있는 프래그먼트, 쓰기 뒤 다시 읽기를 지원합니다. 게이트웨이 시험 59건, Reaxt 시험 22건, 실제 서버로 한 종단 간 시험 21항목이 모두 통과했습니다. Reaxt 외의 구현(Apollo, Rust의 async-graphql)과도 결합됨을 확인했습니다. Reaxt v0.1.3을 공개했습니다(`f32`, `Box<T>`, 최대 6개 요소의 튜플).
**완성 예정(미완료)**: ① Mac·iPhone 실기기 확인(기기가 없음), ② 클라우드 정기 실행(GitHub는 연결했으나 새 세션이나 웹에서 등록해야 하고, push에는 Claude GitHub App 설치가 필요), ③ `docs-latest`의 정기 실행(cron)이 실제로 동작하는지 확인. 의도적으로 제외: 중첩 `Option`.
**규칙**: 끝나지 않은 일은 확인 없이 자동으로 계속합니다. 실제 환경에서 확인한 뒤에만 "완료"라고 씁니다. 비밀번호 같은 비밀은 쓰지 않고, 새 REST는 만들지 않으며, Node.js는 사용자가 허가한 시험에만 씁니다.

### Deutsch
**Stand (auf echten Systemen geprüft)**: Die vier Schwesterprojekte (open-cosmo, RPoem, Reaxt, RPoRea) entwickeln wir immer gemeinsam. Das Gateway verteilt eine Frage auf mehrere Server und fügt die Antworten zusammen; es unterstützt `@key`, `@requires`, `@provides`, `@skip`, `@include`, benannte Fragmente und das erneute Lesen nach einem Schreibvorgang. 59 Gateway-Tests, 22 Reaxt-Tests und ein End-to-End-Lauf mit 21 Prüfungen auf echten Servern bestehen. Die Zusammenarbeit mit Implementierungen außerhalb von Reaxt (Apollo, Rusts async-graphql) ist bestätigt. Reaxt v0.1.3 ist veröffentlicht (`f32`, `Box<T>`, Tupel mit bis zu 6 Elementen).
**Geplant (offen)**: ① Prüfung auf echten Mac- und iPhone-Geräten (keine Geräte vorhanden); ② zeitgesteuerte Cloud-Läufe (GitHub ist verbunden, muss aber in einer neuen Sitzung oder im Web angelegt werden; zum Pushen braucht es zudem die Claude GitHub App); ③ Bestätigung, dass der Zeitplan (cron) von `docs-latest` wirklich auslöst. Bewusst ausgelassen: verschachteltes `Option`.
**Regeln**: Unfertiges machen wir ohne Rückfrage weiter; „fertig“ schreiben wir erst nach der Prüfung auf echten Systemen; keine Geheimnisse (z. B. Passwörter); keine neuen REST-APIs; Node.js nur für vom Eigentümer erlaubte Tests.

### Français
**État (vérifié sur de vrais systèmes)** : nous développons toujours ensemble les quatre projets sœurs (open-cosmo, RPoem, Reaxt, RPoRea). La passerelle répartit une question sur plusieurs serveurs et assemble les réponses ; elle gère `@key`, `@requires`, `@provides`, `@skip`, `@include`, les fragments nommés et la relecture après écriture. 59 tests de la passerelle, 22 tests de Reaxt et un essai de bout en bout de 21 contrôles sur de vrais serveurs réussissent. La jonction avec des implémentations autres que Reaxt (Apollo, async-graphql en Rust) est confirmée. Reaxt v0.1.3 est publié (`f32`, `Box<T>`, tuples jusqu'à 6 éléments).
**Prévu (à faire)** : ① vérifier sur de vrais Mac et iPhone (nous n'avons pas d'appareils) ; ② exécutions planifiées dans le cloud (GitHub est connecté, mais il faut les créer dans une nouvelle session ou sur le web ; pour pousser, il faut aussi installer la Claude GitHub App) ; ③ confirmer que la planification (cron) de `docs-latest` se déclenche vraiment. Exclu volontairement : `Option` imbriqué.
**Règles** : ce qui n'est pas fini continue sans demander ; nous n'écrivons « terminé » qu'après vérification sur de vrais systèmes ; pas de secrets (mots de passe…) ; pas de nouvelle API REST ; Node.js seulement pour les essais autorisés par le propriétaire.

### Español
**Estado (comprobado en sistemas reales)**: los cuatro proyectos hermanos (open-cosmo, RPoem, Reaxt, RPoRea) se desarrollan siempre juntos. La pasarela reparte una pregunta entre varios servidores y junta las respuestas; admite `@key`, `@requires`, `@provides`, `@skip`, `@include`, fragmentos con nombre y volver a leer tras escribir. Pasan 59 pruebas de la pasarela, 22 de Reaxt y una prueba de extremo a extremo de 21 comprobaciones con servidores reales. Se confirmó la unión con implementaciones distintas de Reaxt (Apollo y async-graphql de Rust). Reaxt v0.1.3 está publicado (`f32`, `Box<T>`, tuplas de hasta 6 elementos).
**Previsto (pendiente)**: ① comprobar en Mac y iPhone reales (no tenemos dispositivos); ② ejecuciones programadas en la nube (GitHub está conectado, pero hay que crearlas en una sesión nueva o en la web; para hacer push también hace falta instalar la Claude GitHub App); ③ confirmar que la programación (cron) de `docs-latest` realmente se dispara. Excluido a propósito: `Option` anidado.
**Reglas**: lo que falta continúa sin pedir confirmación; solo escribimos «terminado» tras verificar en sistemas reales; sin secretos (contraseñas); sin nuevas APIs REST; Node.js solo para pruebas que el propietario permita.

### Português
**Situação (verificada em sistemas reais)**: os quatro projetos irmãos (open-cosmo, RPoem, Reaxt, RPoRea) são sempre desenvolvidos juntos. O gateway divide uma pergunta entre vários servidores e junta as respostas; aceita `@key`, `@requires`, `@provides`, `@skip`, `@include`, fragmentos nomeados e reler após uma escrita. Passam 59 testes do gateway, 22 do Reaxt e uma execução de ponta a ponta com 21 verificações em servidores reais. A junção com implementações que não são Reaxt (Apollo e o async-graphql do Rust) foi confirmada. O Reaxt v0.1.3 foi publicado (`f32`, `Box<T>`, tuplas de até 6 elementos).
**Planejado (pendente)**: ① verificar em Mac e iPhone reais (não temos dispositivos); ② execuções agendadas na nuvem (o GitHub está conectado, mas é preciso criá-las numa nova sessão ou na web; para fazer push também é preciso instalar o Claude GitHub App); ③ confirmar que o agendamento (cron) do `docs-latest` realmente dispara. Excluído de propósito: `Option` aninhado.
**Regras**: o que falta continua sem pedir confirmação; só escrevemos «concluído» após verificar em sistemas reais; sem segredos (senhas); sem novas APIs REST; Node.js apenas em testes permitidos pelo proprietário.

### Русский
**Состояние (проверено на реальных системах)**: четыре родственных проекта (open-cosmo, RPoem, Reaxt, RPoRea) мы всегда развиваем вместе. Шлюз делит один вопрос между несколькими серверами и собирает ответы; поддерживаются `@key`, `@requires`, `@provides`, `@skip`, `@include`, именованные фрагменты и повторное чтение после записи. Проходят 59 тестов шлюза, 22 теста Reaxt и сквозной прогон из 21 проверки на настоящих серверах. Подтверждено объединение с реализациями, не являющимися Reaxt (Apollo и async-graphql на Rust). Выпущен Reaxt v0.1.3 (`f32`, `Box<T>`, кортежи до 6 элементов).
**Планируется (не завершено)**: ① проверка на настоящих Mac и iPhone (устройств нет); ② запуск по расписанию в облаке (GitHub подключён, но задачу нужно создать в новой сессии или в вебе; для push также нужно установить Claude GitHub App); ③ подтверждение того, что расписание (cron) `docs-latest` действительно срабатывает. Намеренно исключено: вложенный `Option`.
**Правила**: незавершённое продолжаем без вопросов; «готово» пишем только после проверки на реальных системах; секреты (пароли) не пишем; новых REST-API не создаём; Node.js — только для тестов, разрешённых владельцем.


## 2026-11-20 الوضع الحالي والخطة (العربية) / Status in Arabic (ترجمة بالذكاء الاصطناعي، لم يراجعها ناطق أصلي بعد)

**الوضع الحالي (تم التحقق منه على أنظمة حقيقية):** نطوّر المشاريع الأربعة الشقيقة (open-cosmo وRPoem وReaxt وRPoRea) دائماً معاً. تقسّم البوابة سؤالاً واحداً على عدة خوادم ثم تدمج الإجابات، وتدعم `@key` و`@requires` و`@provides` و`@skip` و`@include` والأجزاء المسمّاة (fragments) وإعادة القراءة بعد الكتابة. نجح 59 اختباراً للبوابة و22 اختباراً لـ Reaxt، وكذلك اختبار شامل من 21 فحصاً على خوادم حقيقية. وتأكد الدمج مع تطبيقات غير Reaxt (Apollo وasync-graphql في Rust). صدر Reaxt v0.1.3 (يدعم `f32` و`Box<T>` والصفوف المرتبة (tuples) حتى 6 عناصر).

**المخطط له (لم يكتمل بعد):** (1) التحقق على أجهزة Mac وiPhone الحقيقية (لا نملك الأجهزة)؛ (2) التشغيل الدوري في السحابة: أُنشئ الروتين `4sisters-light-work-every-2h` (كل ساعتين)، ويبقى تثبيت Claude GitHub App للسماح بالدفع (push)؛ (3) التأكد من أن الجدولة (cron) الخاصة بـ `docs-latest` تعمل فعلاً (لم تظهر بعد عملية بحدث `schedule`). مستبعد عمداً: `Option` المتداخل.

**القواعد:** نواصل العمل غير المنجز دون طلب تأكيد؛ لا نكتب «تم» إلا بعد التحقق على أنظمة حقيقية؛ لا نكتب معلومات سرّية (مثل كلمات المرور)؛ لا نضيف واجهات REST جديدة؛ ولا نستخدم Node.js إلا في الاختبارات التي سمح بها المالك.


## ۲۰۲۶-۱۱-۲۰ وضعیت و برنامه (فارسی) / Status in Persian (ترجمهٔ هوش مصنوعی؛ هنوز توسط فارسی‌زبان بومی بررسی نشده است)

**وضعیت کنونی (روی سامانه‌های واقعی بررسی شده):** چهار پروژهٔ خواهر (open-cosmo، RPoem، Reaxt و RPoRea) را همیشه با هم توسعه می‌دهیم. دروازه یک پرسش را میان چند سرور پخش می‌کند و پاسخ‌ها را در یک پاسخ واحد ترکیب می‌کند؛ از `@key`، `@requires`، `@provides`، `@skip`، `@include`، فرگمنت‌های نام‌دار و خواندن دوبارهٔ مقدارها پس از نوشتن پشتیبانی می‌کند. ۵۹ آزمون دروازه، ۲۲ آزمون Reaxt و یک آزمون سرتاسری با ۲۱ بررسی روی سرورهای واقعی موفق بود. ترکیب با پیاده‌سازی‌هایی غیر از Reaxt (Apollo و async-graphql در Rust) نیز تأیید شد. Reaxt نسخهٔ v0.1.3 منتشر شد (با پشتیبانی از `f32`، `Box<T>` و چندتایی‌ها تا ۶ عنصر).

**برنامه (هنوز انجام نشده):** (۱) بررسی روی دستگاه‌های واقعی Mac و iPhone (دستگاه نداریم)؛ (۲) اجرای زمان‌بندی‌شده در ابر: روتین `4sisters-light-work-every-2h` (هر دو ساعت) ساخته شد و برای push باید Claude GitHub App نصب شود؛ (۳) اطمینان از اینکه زمان‌بندی (cron) برای `docs-latest` واقعاً اجرا می‌شود (هنوز اجرایی با رویداد `schedule` دیده نشده است). عمداً کنار گذاشته شد: `Option` تودرتو.

**قواعد:** کارهای نیمه‌تمام را بدون پرسیدن ادامه می‌دهیم؛ فقط پس از بررسی روی سامانهٔ واقعی می‌نویسیم «انجام شد»؛ اطلاعات محرمانه (مثل گذرواژه‌ها) را نمی‌نویسیم؛ REST تازه اضافه نمی‌کنیم؛ و Node.js فقط برای آزمون‌هایی که مالک اجازه داده به کار می‌رود.


## 2026-11-21 定期実行の確認結果 / Scheduled-run verification (12 languages; AI翻訳・ネイティブ確認前 / AI-translated, not native-checked)

### 日本語
`docs-latest` の定期実行(`schedule`)が UTC 21:00(日本時間 06:00)に成功しました。クラウドのルーチン(2時間ごと)も5回動き、push も通りました(Claude GitHub App が必要という見立ては外れ)。ただし、設定の時刻(日本時間 10:07・12:07・22:07)とは違う時刻に動いたので、次の実行(UTC 01:07)で再確認します。未了は Mac・iPhone の実機確認(実機なし)だけです。

### English
The scheduled run of `docs-latest` (`schedule` event) succeeded at 21:00 UTC (06:00 Japan time). The cloud routine (every two hours) also ran five times and its pushes went through, so the assumption that the Claude GitHub App was required was wrong. However, it fired at a different time from the configured slots (10:07, 12:07 and 22:07 Japan time), so we will check again at the next run (01:07 UTC). The only open item is the real-device check on Mac and iPhone (no devices).

### 简体中文
`docs-latest` 的定时运行(`schedule` 事件)在 UTC 21:00(日本时间 06:00)成功。云端例程(每两小时)也运行了五次,推送均已成功,因此"需要 Claude GitHub App"的判断是错误的。不过它触发的时间与设定的时间(日本时间 10:07、12:07、22:07)不同,所以将在下一次运行(UTC 01:07)再次确认。唯一未完成的是 Mac 与 iPhone 的真机确认(没有设备)。

### 繁體中文
`docs-latest` 的排程執行(`schedule` 事件)在 UTC 21:00(日本時間 06:00)成功。雲端例行程序(每兩小時)也執行了五次,推送皆已成功,因此「需要 Claude GitHub App」的判斷是錯的。不過它觸發的時間與設定的時間(日本時間 10:07、12:07、22:07)不同,所以會在下一次執行(UTC 01:07)再次確認。唯一未完成的是 Mac 與 iPhone 的實機確認(沒有裝置)。

### 한국어
`docs-latest`의 정기 실행(`schedule` 이벤트)이 UTC 21:00(일본 시간 06:00)에 성공했습니다. 클라우드 루틴(2시간마다)도 다섯 번 실행되었고 push도 통과해서, "Claude GitHub App이 필요하다"는 판단은 틀렸습니다. 다만 설정한 시각(일본 시간 10:07, 12:07, 22:07)과 다른 시각에 동작했으므로, 다음 실행(UTC 01:07)에서 다시 확인합니다. 남은 일은 Mac과 iPhone 실기기 확인(기기 없음)뿐입니다.

### Deutsch
Der geplante Lauf von `docs-latest` (Ereignis `schedule`) war um 21:00 UTC (06:00 japanischer Zeit) erfolgreich. Auch die Cloud-Routine (alle zwei Stunden) lief fünfmal, und ihre Pushes gingen durch; die Annahme, die Claude GitHub App sei nötig, war also falsch. Allerdings lief sie zu einer anderen Zeit als konfiguriert (10:07, 12:07 und 22:07 japanischer Zeit), deshalb prüfen wir beim nächsten Lauf (01:07 UTC) erneut. Offen bleibt nur die Prüfung auf echten Mac- und iPhone-Geräten (keine Geräte vorhanden).

### Français
L'exécution planifiée de `docs-latest` (événement `schedule`) a réussi à 21:00 UTC (06:00 heure du Japon). La routine cloud (toutes les deux heures) s'est aussi exécutée cinq fois et ses push sont passés ; l'hypothèse selon laquelle la Claude GitHub App était nécessaire était donc fausse. Toutefois, elle s'est déclenchée à une heure différente de celles configurées (10:07, 12:07 et 22:07 heure du Japon) ; nous vérifierons donc à la prochaine exécution (01:07 UTC). Il ne reste que la vérification sur de vrais Mac et iPhone (nous n'avons pas d'appareils).

### Español
La ejecución programada de `docs-latest` (evento `schedule`) tuvo éxito a las 21:00 UTC (06:00 hora de Japón). La rutina en la nube (cada dos horas) también se ejecutó cinco veces y sus push funcionaron, así que la suposición de que hacía falta la Claude GitHub App era errónea. Sin embargo, se disparó a una hora distinta de las configuradas (10:07, 12:07 y 22:07 hora de Japón), por lo que volveremos a comprobarlo en la próxima ejecución (01:07 UTC). Lo único pendiente es la comprobación en Mac y iPhone reales (no tenemos dispositivos).

### Português
A execução agendada do `docs-latest` (evento `schedule`) teve sucesso às 21:00 UTC (06:00 no horário do Japão). A rotina na nuvem (a cada duas horas) também rodou cinco vezes e seus push funcionaram, então a suposição de que o Claude GitHub App era necessário estava errada. Porém, ela disparou num horário diferente dos configurados (10:07, 12:07 e 22:07 no horário do Japão), por isso voltaremos a verificar na próxima execução (01:07 UTC). O único item pendente é a verificação em Mac e iPhone reais (não temos dispositivos).

### Русский
Запуск `docs-latest` по расписанию (событие `schedule`) успешно прошёл в 21:00 UTC (06:00 по японскому времени). Облачная рутина (каждые два часа) тоже выполнилась пять раз, и её push прошли, так что предположение о необходимости Claude GitHub App оказалось неверным. Однако она сработала не в настроенное время (10:07, 12:07 и 22:07 по японскому времени), поэтому мы проверим снова при следующем запуске (01:07 UTC). Не завершена только проверка на настоящих Mac и iPhone (устройств нет).

### العربية
نجح التشغيل المجدول لـ `docs-latest` (حدث `schedule`) في الساعة 21:00 بالتوقيت العالمي (06:00 بتوقيت اليابان). كما عمل الروتين السحابي (كل ساعتين) خمس مرات ونجحت عمليات الدفع (push)، فكان افتراض الحاجة إلى Claude GitHub App خاطئاً. غير أنه عمل في وقت مختلف عن الأوقات المضبوطة (10:07 و12:07 و22:07 بتوقيت اليابان)، لذا سنعيد التحقق في التشغيل التالي (01:07 بالتوقيت العالمي). والبند الوحيد المتبقي هو التحقق على أجهزة Mac وiPhone الحقيقية (لا نملك الأجهزة).

### فارسی
اجرای زمان‌بندی‌شدهٔ `docs-latest` (رویداد `schedule`) ساعت ۲۱:۰۰ به وقت UTC (۰۶:۰۰ به وقت ژاپن) موفق بود. روتین ابری (هر دو ساعت) هم پنج بار اجرا شد و push‌ها انجام شد؛ پس فرض لازم‌بودن Claude GitHub App نادرست بود. با این حال در زمانی متفاوت از زمان‌های تنظیم‌شده (۱۰:۰۷، ۱۲:۰۷ و ۲۲:۰۷ به وقت ژاپن) اجرا شد، بنابراین در اجرای بعدی (۰۱:۰۷ UTC) دوباره بررسی می‌کنیم. تنها کار باقی‌مانده بررسی روی دستگاه‌های واقعی Mac و iPhone است (دستگاه نداریم).


## 2026-11-21 現状と完成予定(12言語) / Status and what is left (12 languages)

### 日本語(原文)
**現状**: open-cosmo・RPoem・Reaxt・RPoRea の4つは、いつも一緒に作っています。ゲートウェイ(open-cosmo)は、1つの質問を複数のサーバーに分けて聞き、答えを1つにまとめます。`@key`・`@requires`・`@provides`・`@skip`・`@include`・名前付きフラグメント・書き込みのあとの取り直しに対応し、Apollo と async-graphql のサブグラフとも一緒に動くことを確かめました。Reaxt のアクションでは、`Option`・`Vec`・`HashMap`・小数・整数・`Box<T>`、そして **2〜12個組のタプル** が使えます(今回6個から12個へ広げ、試験26件がすべて成功)。RPoRea は Python と Mojo から、また Android の実機で呼べます。Mac は CI で Python からの呼び出しまで、iPhone は CI でビルドまで確かめています。クラウドの定期実行が、2時間ごとに小さな仕事を1つずつ進めています。
**残り**: Mac と iPhone の実機での確認だけです(ここには実機がありません)。入れ子の `Option` は、`null` では段の区別がつかないため、あえて対象外にしています。
**決まり**: 確認を取らずに進める/本物で確かめてから「完了」と書く/秘密は書かない/新しい REST は作らない。
*翻訳について: 日本語が原文です。ほかの言語は AI が翻訳し、ネイティブに近い自然さかを AI が確認しました。人間のネイティブによる確認はまだです。*

### English
**Where things stand**: We always build the four projects (open-cosmo, RPoem, Reaxt and RPoRea) together. The gateway (open-cosmo) splits one query across several servers and merges the answers into one. It supports `@key`, `@requires`, `@provides`, `@skip`, `@include`, named fragments and re-reading after a write, and we have confirmed that it works alongside Apollo and async-graphql subgraphs. Reaxt actions can use `Option`, `Vec`, `HashMap`, decimals, integers, `Box<T>` and **tuples of 2 to 12 elements** (raised from 6 to 12 this time; all 26 tests pass). RPoRea can be called from Python and Mojo, and on a real Android phone. For Mac, CI checks calls from Python; for iPhone, CI checks the build. A scheduled cloud run moves one small task forward every two hours.
**What is left**: only checks on a real Mac and a real iPhone (we have no such devices here). Nested `Option` is left out on purpose, because `null` cannot tell the levels apart.
**Rules**: keep going without asking; write "done" only after checking on real systems; never write secrets; add no new REST APIs.
*About the translations: Japanese is the original. The other languages were translated by AI, and AI checked that they read naturally, close to a native speaker's writing. No human native speaker has checked them yet.*

### 简体中文
**现状**：open-cosmo、RPoem、Reaxt、RPoRea 这四个项目始终一起开发。网关（open-cosmo）会把一个查询拆分给多台服务器，再把结果合并成一个。它支持 `@key`、`@requires`、`@provides`、`@skip`、`@include`、具名片段以及写入后重新读取，并已确认能与 Apollo 和 async-graphql 的子图协同工作。Reaxt 的动作可以使用 `Option`、`Vec`、`HashMap`、小数、整数、`Box<T>`，以及 **2 到 12 个元素的元组**（这次从 6 个扩展到 12 个，26 项测试全部通过）。RPoRea 可以从 Python 和 Mojo 调用，也能在真实的 Android 手机上调用。Mac 由 CI 验证了从 Python 的调用，iPhone 由 CI 验证了构建。云端定时任务每两小时推进一项小工作。
**剩余工作**：只剩在真实的 Mac 和 iPhone 上验证（这里没有这些设备）。嵌套的 `Option` 被有意排除在外，因为 `null` 无法区分层级。
**规则**：无需确认，自动继续；只有在真实系统上验证后才写“完成”；绝不写入机密；不新增 REST API。
*关于翻译：日文为原文。其他语言由 AI 翻译，并由 AI 检查读起来是否接近母语者的自然程度；尚未经过人工母语者审校。*

### 繁體中文
**現況**：open-cosmo、RPoem、Reaxt、RPoRea 這四個專案一律一起開發。閘道（open-cosmo）會把一個查詢拆給多台伺服器，再把結果合併成一個。它支援 `@key`、`@requires`、`@provides`、`@skip`、`@include`、具名片段以及寫入後重新讀取，也已確認能與 Apollo 和 async-graphql 的子圖搭配運作。Reaxt 的動作可以使用 `Option`、`Vec`、`HashMap`、小數、整數、`Box<T>`，以及 **2 到 12 個元素的元組**（這次從 6 個擴充到 12 個，26 項測試全部通過）。RPoRea 可以從 Python 和 Mojo 呼叫，也能在實體 Android 手機上呼叫。Mac 由 CI 驗證了從 Python 的呼叫，iPhone 由 CI 驗證了建置。雲端排程每兩小時推進一項小工作。
**尚待完成**：只剩在實體 Mac 和 iPhone 上確認（這裡沒有這些裝置）。巢狀 `Option` 刻意不支援，因為 `null` 無法區分層級。
**規則**：不需確認，自動繼續；只有在真實系統上確認後才寫「完成」；絕不寫入機密；不新增 REST API。
*關於翻譯：日文為原文。其他語言由 AI 翻譯，並由 AI 檢查讀起來是否接近母語人士的自然程度；尚未經過真人母語人士審閱。*

### 한국어
**현재 상황**: open-cosmo, RPoem, Reaxt, RPoRea 네 프로젝트는 항상 함께 개발합니다. 게이트웨이(open-cosmo)는 하나의 쿼리를 여러 서버로 나누어 보내고, 받은 답을 하나로 합칩니다. `@key`, `@requires`, `@provides`, `@skip`, `@include`, 이름 있는 프래그먼트, 쓰기 후 다시 읽기를 지원하며, Apollo와 async-graphql 서브그래프와도 함께 동작하는 것을 확인했습니다. Reaxt 액션에서는 `Option`, `Vec`, `HashMap`, 소수, 정수, `Box<T>`, 그리고 **2~12개 요소의 튜플**을 쓸 수 있습니다(이번에 6개에서 12개로 늘렸고, 테스트 26건이 모두 통과했습니다). RPoRea는 Python과 Mojo에서 호출할 수 있고, 실제 Android 휴대폰에서도 호출할 수 있습니다. Mac은 CI에서 Python 호출까지, iPhone은 CI에서 빌드까지 확인했습니다. 클라우드 정기 실행이 2시간마다 작은 작업을 하나씩 진행합니다.
**남은 일**: 실제 Mac과 iPhone에서 확인하는 일만 남았습니다(여기에는 해당 기기가 없습니다). 중첩된 `Option`은 `null`로는 단계를 구분할 수 없어서 일부러 지원하지 않습니다.
**규칙**: 확인을 묻지 않고 계속 진행합니다. 실제 환경에서 확인한 뒤에만 "완료"라고 씁니다. 비밀 정보는 절대 쓰지 않습니다. 새 REST API는 만들지 않습니다.
*번역 안내: 일본어가 원문입니다. 다른 언어는 AI가 번역하고, 원어민이 쓴 것처럼 자연스러운지 AI가 확인했습니다. 사람 원어민의 검토는 아직 받지 않았습니다.*

### Deutsch
**Aktueller Stand**: Die vier Projekte open-cosmo, RPoem, Reaxt und RPoRea entwickeln wir immer gemeinsam. Das Gateway (open-cosmo) verteilt eine Abfrage auf mehrere Server und führt die Antworten zu einer einzigen zusammen. Es unterstützt `@key`, `@requires`, `@provides`, `@skip`, `@include`, benannte Fragmente und das erneute Lesen nach einem Schreibvorgang; auch das Zusammenspiel mit Subgraphen von Apollo und async-graphql ist bestätigt. Reaxt-Aktionen können `Option`, `Vec`, `HashMap`, Dezimalzahlen, Ganzzahlen, `Box<T>` und **Tupel mit 2 bis 12 Elementen** verwenden (diesmal von 6 auf 12 erweitert; alle 26 Tests bestehen). RPoRea lässt sich aus Python und Mojo sowie auf einem echten Android-Smartphone aufrufen. Für den Mac prüft die CI Aufrufe aus Python, für das iPhone den Build. Ein geplanter Cloud-Lauf bringt alle zwei Stunden eine kleine Aufgabe voran.
**Was noch fehlt**: nur die Prüfung auf einem echten Mac und einem echten iPhone (solche Geräte haben wir hier nicht). Verschachteltes `Option` ist bewusst ausgenommen, weil sich die Ebenen an `null` nicht unterscheiden lassen.
**Regeln**: ohne Rückfrage weitermachen; „fertig“ erst nach der Prüfung auf echten Systemen schreiben; niemals Geheimnisse aufschreiben; keine neuen REST-APIs.
*Zur Übersetzung: Das Japanische ist das Original. Die anderen Sprachen hat eine KI übersetzt und anschließend geprüft, ob sie so natürlich klingen, wie ein Muttersprachler schreiben würde. Eine Prüfung durch menschliche Muttersprachler steht noch aus.*

### Français
**Où en est-on** : nous développons toujours ensemble les quatre projets open-cosmo, RPoem, Reaxt et RPoRea. La passerelle (open-cosmo) répartit une requête entre plusieurs serveurs et fusionne les réponses en une seule. Elle prend en charge `@key`, `@requires`, `@provides`, `@skip`, `@include`, les fragments nommés et la relecture après une écriture ; nous avons aussi vérifié qu'elle fonctionne avec des sous-graphes Apollo et async-graphql. Les actions Reaxt peuvent utiliser `Option`, `Vec`, `HashMap`, les nombres décimaux, les entiers, `Box<T>` et **les tuples de 2 à 12 éléments** (étendus cette fois de 6 à 12 ; les 26 tests passent). RPoRea peut être appelé depuis Python et Mojo, ainsi que sur un vrai téléphone Android. Sur Mac, la CI vérifie les appels depuis Python ; pour l'iPhone, elle vérifie la compilation. Une exécution planifiée dans le cloud fait avancer une petite tâche toutes les deux heures.
**Ce qui reste** : uniquement les vérifications sur un vrai Mac et un vrai iPhone (nous n'avons pas ces appareils ici). Les `Option` imbriqués sont volontairement exclus, car `null` ne permet pas de distinguer les niveaux.
**Règles** : continuer sans demander de confirmation ; n'écrire « terminé » qu'après vérification sur de vrais systèmes ; ne jamais écrire de secrets ; ne pas ajouter de nouvelle API REST.
*À propos de la traduction : le japonais est l'original. Les autres langues ont été traduites par une IA, qui a ensuite vérifié qu'elles se lisent aussi naturellement qu'un texte écrit par un locuteur natif. Aucun locuteur natif humain ne les a encore relues.*

### Español
**Situación actual**: los cuatro proyectos open-cosmo, RPoem, Reaxt y RPoRea se desarrollan siempre juntos. La pasarela (open-cosmo) reparte una consulta entre varios servidores y une las respuestas en una sola. Admite `@key`, `@requires`, `@provides`, `@skip`, `@include`, fragmentos con nombre y la relectura tras una escritura, y comprobamos que también funciona junto a subgrafos de Apollo y async-graphql. Las acciones de Reaxt pueden usar `Option`, `Vec`, `HashMap`, números decimales, enteros, `Box<T>` y **tuplas de 2 a 12 elementos** (esta vez ampliadas de 6 a 12; pasan las 26 pruebas). RPoRea se puede llamar desde Python y Mojo, y también en un teléfono Android real. En Mac, la CI comprueba las llamadas desde Python; en iPhone, comprueba la compilación. Una ejecución programada en la nube hace avanzar una tarea pequeña cada dos horas.
**Lo que falta**: solo las comprobaciones en un Mac y un iPhone reales (aquí no tenemos esos dispositivos). Los `Option` anidados quedan fuera a propósito, porque con `null` no se pueden distinguir los niveles.
**Reglas**: seguir sin pedir confirmación; escribir «terminado» solo después de comprobarlo en sistemas reales; no escribir nunca secretos; no añadir nuevas API REST.
*Sobre la traducción: el japonés es el original. Los demás idiomas los tradujo una IA, que después comprobó que suenen tan naturales como si los hubiera escrito un hablante nativo. Todavía no los ha revisado ningún hablante nativo humano.*

### Português
**Situação atual**: os quatro projetos open-cosmo, RPoem, Reaxt e RPoRea são sempre desenvolvidos juntos. O gateway (open-cosmo) divide uma consulta entre vários servidores e junta as respostas em uma só. Ele suporta `@key`, `@requires`, `@provides`, `@skip`, `@include`, fragmentos nomeados e a releitura após uma escrita, e confirmamos que também funciona junto com subgrafos do Apollo e do async-graphql. As ações do Reaxt podem usar `Option`, `Vec`, `HashMap`, números decimais, inteiros, `Box<T>` e **tuplas de 2 a 12 elementos** (desta vez ampliadas de 6 para 12; os 26 testes passam). O RPoRea pode ser chamado a partir de Python e Mojo, e também em um celular Android de verdade. No Mac, a CI verifica as chamadas a partir de Python; no iPhone, verifica a compilação. Uma execução agendada na nuvem faz avançar uma pequena tarefa a cada duas horas.
**O que falta**: apenas as verificações em um Mac e um iPhone de verdade (não temos esses aparelhos aqui). `Option` aninhado fica de fora de propósito, porque com `null` não dá para distinguir os níveis.
**Regras**: seguir sem pedir confirmação; escrever “concluído” só depois de verificar em sistemas reais; nunca escrever segredos; não criar novas APIs REST.
*Sobre a tradução: o japonês é o original. Os outros idiomas foram traduzidos por uma IA, que depois verificou se soam tão naturais quanto um texto escrito por um falante nativo. Nenhum falante nativo humano os revisou ainda.*

### Русский
**Текущее состояние**: четыре проекта — open-cosmo, RPoem, Reaxt и RPoRea — мы всегда развиваем вместе. Шлюз (open-cosmo) распределяет один запрос между несколькими серверами и объединяет ответы в один. Он поддерживает `@key`, `@requires`, `@provides`, `@skip`, `@include`, именованные фрагменты и повторное чтение после записи; совместная работа с подграфами Apollo и async-graphql тоже подтверждена. В действиях Reaxt можно использовать `Option`, `Vec`, `HashMap`, дробные и целые числа, `Box<T>`, а также **кортежи из 2–12 элементов** (на этот раз предел поднят с 6 до 12; все 26 тестов проходят). RPoRea можно вызывать из Python и Mojo, а также на настоящем Android-смартфоне. Для Mac CI проверяет вызовы из Python, для iPhone — сборку. Облачный запуск по расписанию каждые два часа выполняет одну небольшую задачу.
**Что осталось**: только проверка на настоящих Mac и iPhone (таких устройств у нас здесь нет). Вложенный `Option` намеренно не поддерживается: по `null` нельзя различить уровни вложенности.
**Правила**: продолжаем без вопросов; пишем «готово» только после проверки на реальных системах; никогда не записываем секреты; не добавляем новых REST API.
*О переводе: оригинал написан на японском. Остальные языки перевёл ИИ, а затем проверил, звучат ли они так же естественно, как текст носителя языка. Живые носители языка их пока не проверяли.*

### العربية
**الوضع الحالي:** نطوّر المشاريع الأربعة open-cosmo وRPoem وReaxt وRPoRea معًا دائمًا. تقسّم البوابة (open-cosmo) الاستعلام الواحد على عدة خوادم، ثم تدمج الإجابات في إجابة واحدة. وهي تدعم `@key` و`@requires` و`@provides` و`@skip` و`@include` والأجزاء المسمّاة (fragments) وإعادة القراءة بعد الكتابة، وتأكّدنا كذلك من أنها تعمل جنبًا إلى جنب مع الرسوم البيانية الفرعية (subgraphs) المبنية بـ Apollo وasync-graphql. ويمكن لإجراءات Reaxt استخدام `Option` و`Vec` و`HashMap` والأعداد العشرية والصحيحة و`Box<T>`، إضافةً إلى **الصفوف المرتّبة (tuples) التي تضم من عنصرين إلى 12 عنصرًا** (وسّعنا الحد هذه المرة من 6 إلى 12، ونجحت الاختبارات الـ26 كلها). ويمكن استدعاء RPoRea من Python وMojo، وكذلك على هاتف Android حقيقي. أما على Mac فيتحقق نظام التكامل المستمر (CI) من الاستدعاء من Python، وعلى iPhone يتحقق من البناء. ويُنجز تشغيلٌ سحابي مجدول مهمةً صغيرة واحدة كل ساعتين.
**ما تبقّى:** التحقق على جهازَي Mac وiPhone حقيقيين فقط (لا تتوفر لدينا هذه الأجهزة هنا). واستبعدنا `Option` المتداخل عمدًا، لأن `null` لا يتيح التمييز بين المستويات.
**القواعد:** نواصل العمل دون طلب تأكيد؛ ولا نكتب «تمّ» إلا بعد التحقق على أنظمة حقيقية؛ ولا نكتب أي معلومات سرّية أبدًا؛ ولا نضيف واجهات REST جديدة.
*عن الترجمة: النص الياباني هو الأصل. ترجم الذكاء الاصطناعي اللغات الأخرى، ثم تحقّق من أنها تُقرأ بسلاسة قريبة مما يكتبه متحدث أصلي. ولم يراجعها بعدُ أي متحدث أصلي من البشر.*

### فارسی
**وضعیت کنونی:** چهار پروژهٔ open-cosmo، RPoem، Reaxt و RPoRea را همیشه با هم توسعه می‌دهیم. دروازه (open-cosmo) یک پرس‌وجو را میان چند سرور پخش می‌کند و پاسخ‌ها را در یک پاسخ واحد ترکیب می‌کند. این دروازه از `@key`، `@requires`، `@provides`، `@skip`، `@include`، فرگمنت‌های نام‌دار و خواندن دوباره پس از نوشتن پشتیبانی می‌کند و تأیید کرده‌ایم که در کنار زیرگراف‌های Apollo و async-graphql هم درست کار می‌کند. اکشن‌های Reaxt می‌توانند از `Option`، `Vec`، `HashMap`، اعداد اعشاری و صحیح، `Box<T>` و **چندتایی‌های (tuple) ۲ تا ۱۲ عضوی** استفاده کنند (این بار سقف را از ۶ به ۱۲ رساندیم و هر ۲۶ آزمون موفق بود). RPoRea را می‌توان از Python و Mojo و همچنین روی یک گوشی واقعی Android فراخوانی کرد. برای Mac، سامانهٔ CI فراخوانی از Python را بررسی می‌کند و برای iPhone، ساخت (build) را. یک اجرای زمان‌بندی‌شدهٔ ابری هر دو ساعت یک کار کوچک را پیش می‌برد.
**آنچه مانده است:** فقط بررسی روی Mac و iPhone واقعی (این دستگاه‌ها را اینجا نداریم). `Option` تودرتو عمداً کنار گذاشته شده است، چون با `null` نمی‌توان سطح‌ها را از هم تشخیص داد.
**قواعد:** بدون پرسیدن ادامه می‌دهیم؛ فقط پس از بررسی روی سامانه‌های واقعی می‌نویسیم «انجام شد»؛ هرگز اطلاعات محرمانه نمی‌نویسیم؛ REST API تازه اضافه نمی‌کنیم.
*دربارهٔ ترجمه: متن ژاپنی متن اصلی است. زبان‌های دیگر را هوش مصنوعی ترجمه کرده و سپس بررسی کرده است که به همان اندازهٔ نوشتهٔ یک گویشور بومی روان و طبیعی باشند. هنوز هیچ گویشور بومیِ انسانی آن‌ها را بازبینی نکرده است.*


## 2026-11-21 依存更新と本番反映の現状 / Dependency updates and production status (12 languages: ja, en, zh-Hans, zh-Hant, ko, de, fr, es, pt, ru, ar, fa; AI翻訳・ネイティブ確認前 / AI-translated, not yet native-checked)

### 日本語
- **済み(本番反映)**: 脆弱性の修正(lettre: RS-Blog・RS-EC・open-redmine・open-gitea、quinn-udp: RS-Guard・aruaru-search・aruaru.tokyo・e-gov)を、VPS の 9 サービスへバックアップ付きで入れ替えました。全サービス稼働中、エラーログ 0、公開 URL は 200 です。
- **済み(GitHub へ反映、試験成功)**: base64 0.23(open-gitea)、reqwest 0.13(runo.tokyo)、ureq 3(open-media、`cargo check` のみ)、thiserror 2 と windows 0.62(open-raid-z)。
- **据え置き**: bincode 3.0.0 は中身が `compile_error!` だけの空の版なので、1.3 のままにしています。
- **未了**: これら 4 件のメジャー更新の本番入れ替え、open-media の通しビルドと実機確認、maid-cafe-programming-school の npm メジャー更新、VPS に残した stash とパッチの整理、`rs-whisper`(C++ の Rust 化)の段階 3 以降。

### English
- **Done (in production)**: the security fixes (lettre in RS-Blog, RS-EC, open-redmine and open-gitea; quinn-udp in RS-Guard, aruaru-search, aruaru.tokyo and e-gov) were swapped into 9 VPS services with backups. Every service is running, the error logs are empty, and the public URLs return 200.
- **Done (on GitHub, tests pass)**: base64 0.23 (open-gitea), reqwest 0.13 (runo.tokyo), ureq 3 (open-media, `cargo check` only), thiserror 2 and windows 0.62 (open-raid-z).
- **Held back**: bincode 3.0.0 is an empty release containing only `compile_error!`, so we stay on 1.3.
- **Open**: deploying these four major updates to production, a full build and real-device check of open-media, the npm major updates in maid-cafe-programming-school, cleaning up the stashes and patches left on the VPS, and stage 3 onward of `rs-whisper` (the C++ to Rust port).

### 简体中文
- **已完成(已上线)**:安全漏洞修复(lettre:RS-Blog、RS-EC、open-redmine、open-gitea;quinn-udp:RS-Guard、aruaru-search、aruaru.tokyo、e-gov)已带备份替换到 VPS 上的 9 个服务。所有服务运行正常,错误日志为 0,公开网址均返回 200。
- **已完成(已推送到 GitHub,测试通过)**:base64 0.23(open-gitea)、reqwest 0.13(runo.tokyo)、ureq 3(open-media,仅做了 `cargo check`)、thiserror 2 与 windows 0.62(open-raid-z)。
- **暂不升级**:bincode 3.0.0 是只含 `compile_error!` 的空版本,因此继续使用 1.3。
- **未完成**:将这四项大版本升级部署到线上、open-media 的完整构建与真机验证、maid-cafe-programming-school 的 npm 大版本升级、清理 VPS 上留下的 stash 和补丁,以及 `rs-whisper`(C++ 改写为 Rust)第 3 阶段之后的工作。

### 繁體中文
- **已完成(已上線)**:安全漏洞修補(lettre:RS-Blog、RS-EC、open-redmine、open-gitea;quinn-udp:RS-Guard、aruaru-search、aruaru.tokyo、e-gov)已附備份替換到 VPS 上的 9 個服務。所有服務運作正常,錯誤日誌為 0,公開網址皆回應 200。
- **已完成(已推送到 GitHub,測試通過)**:base64 0.23(open-gitea)、reqwest 0.13(runo.tokyo)、ureq 3(open-media,僅執行 `cargo check`)、thiserror 2 與 windows 0.62(open-raid-z)。
- **暫不升級**:bincode 3.0.0 是只含 `compile_error!` 的空版本,因此維持 1.3。
- **未完成**:把這四項大版本升級部署到線上、open-media 的完整建置與實機驗證、maid-cafe-programming-school 的 npm 大版本升級、清理 VPS 上留下的 stash 與修補檔,以及 `rs-whisper`(將 C++ 改寫為 Rust)第 3 階段之後的工作。

### 한국어
- **완료(운영 반영)**: 보안 취약점 수정(lettre: RS-Blog·RS-EC·open-redmine·open-gitea, quinn-udp: RS-Guard·aruaru-search·aruaru.tokyo·e-gov)을 백업과 함께 VPS의 9개 서비스에 교체했습니다. 모든 서비스가 정상 동작하고 오류 로그는 0건이며, 공개 URL은 모두 200을 반환합니다.
- **완료(GitHub 반영, 테스트 통과)**: base64 0.23(open-gitea), reqwest 0.13(runo.tokyo), ureq 3(open-media, `cargo check`만 실행), thiserror 2와 windows 0.62(open-raid-z).
- **보류**: bincode 3.0.0은 `compile_error!`만 들어 있는 빈 버전이라 1.3을 그대로 씁니다.
- **미완료**: 이 네 가지 메이저 업데이트의 운영 반영, open-media의 전체 빌드와 실기기 확인, maid-cafe-programming-school의 npm 메이저 업데이트, VPS에 남은 stash와 패치 정리, `rs-whisper`(C++를 Rust로 옮기는 작업)의 3단계 이후.

### Deutsch
- **Erledigt (in Produktion)**: Die Sicherheitskorrekturen (lettre in RS-Blog, RS-EC, open-redmine und open-gitea; quinn-udp in RS-Guard, aruaru-search, aruaru.tokyo und e-gov) wurden mit Sicherungen in 9 VPS-Dienste eingespielt. Alle Dienste laufen, die Fehlerprotokolle sind leer, und die öffentlichen URLs antworten mit 200.
- **Erledigt (auf GitHub, Tests bestanden)**: base64 0.23 (open-gitea), reqwest 0.13 (runo.tokyo), ureq 3 (open-media, nur `cargo check`), thiserror 2 und windows 0.62 (open-raid-z).
- **Zurückgestellt**: bincode 3.0.0 ist eine leere Version, die nur `compile_error!` enthält; wir bleiben deshalb bei 1.3.
- **Offen**: diese vier Hauptversions-Updates in Produktion bringen, ein vollständiger Build und eine Prüfung von open-media auf echter Hardware, die npm-Hauptversions-Updates in maid-cafe-programming-school, das Aufräumen der auf dem VPS verbliebenen Stashes und Patches sowie ab Stufe 3 `rs-whisper` (die Portierung von C++ nach Rust).

### Français
- **Terminé (en production)** : les correctifs de sécurité (lettre dans RS-Blog, RS-EC, open-redmine et open-gitea ; quinn-udp dans RS-Guard, aruaru-search, aruaru.tokyo et e-gov) ont été déployés avec sauvegarde sur 9 services du VPS. Tous les services fonctionnent, les journaux d'erreurs sont vides et les URL publiques répondent 200.
- **Terminé (sur GitHub, tests réussis)** : base64 0.23 (open-gitea), reqwest 0.13 (runo.tokyo), ureq 3 (open-media, `cargo check` seulement), thiserror 2 et windows 0.62 (open-raid-z).
- **Mis de côté** : bincode 3.0.0 est une version vide qui ne contient que `compile_error!` ; nous restons donc sur la 1.3.
- **À faire** : déployer ces quatre mises à jour majeures en production, compiler entièrement open-media et le vérifier sur un vrai appareil, les mises à jour majeures npm de maid-cafe-programming-school, nettoyer les stashes et correctifs laissés sur le VPS, ainsi que `rs-whisper` (le portage de C++ vers Rust) à partir de l'étape 3.

### Español
- **Hecho (en producción)**: las correcciones de seguridad (lettre en RS-Blog, RS-EC, open-redmine y open-gitea; quinn-udp en RS-Guard, aruaru-search, aruaru.tokyo y e-gov) se desplegaron con copia de seguridad en 9 servicios del VPS. Todos los servicios funcionan, los registros de errores están vacíos y las URL públicas responden 200.
- **Hecho (en GitHub, pruebas superadas)**: base64 0.23 (open-gitea), reqwest 0.13 (runo.tokyo), ureq 3 (open-media, solo `cargo check`), thiserror 2 y windows 0.62 (open-raid-z).
- **Aplazado**: bincode 3.0.0 es una versión vacía que solo contiene `compile_error!`, así que seguimos con la 1.3.
- **Pendiente**: llevar estas cuatro actualizaciones mayores a producción, una compilación completa y una comprobación de open-media en un dispositivo real, las actualizaciones mayores de npm en maid-cafe-programming-school, limpiar los stashes y parches que quedaron en el VPS y, desde la etapa 3, `rs-whisper` (el port de C++ a Rust).

### Português
- **Feito (em produção)**: as correções de segurança (lettre em RS-Blog, RS-EC, open-redmine e open-gitea; quinn-udp em RS-Guard, aruaru-search, aruaru.tokyo e e-gov) foram aplicadas com backup em 9 serviços do VPS. Todos os serviços estão em execução, os logs de erro estão vazios e as URLs públicas respondem 200.
- **Feito (no GitHub, testes aprovados)**: base64 0.23 (open-gitea), reqwest 0.13 (runo.tokyo), ureq 3 (open-media, apenas `cargo check`), thiserror 2 e windows 0.62 (open-raid-z).
- **Adiado**: o bincode 3.0.0 é uma versão vazia que contém apenas `compile_error!`; por isso continuamos na 1.3.
- **Pendente**: levar essas quatro atualizações maiores para produção, uma compilação completa e a verificação do open-media em um dispositivo real, as atualizações maiores de npm em maid-cafe-programming-school, limpar os stashes e patches que ficaram no VPS e, a partir da etapa 3, o `rs-whisper` (o port de C++ para Rust).

### Русский
- **Готово (в продакшене)**: исправления уязвимостей (lettre в RS-Blog, RS-EC, open-redmine и open-gitea; quinn-udp в RS-Guard, aruaru-search, aruaru.tokyo и e-gov) выкачены на 9 сервисов VPS с резервными копиями. Все сервисы работают, журналы ошибок пусты, публичные URL отвечают кодом 200.
- **Готово (на GitHub, тесты пройдены)**: base64 0.23 (open-gitea), reqwest 0.13 (runo.tokyo), ureq 3 (open-media, только `cargo check`), thiserror 2 и windows 0.62 (open-raid-z).
- **Отложено**: bincode 3.0.0 — пустая версия, в которой есть только `compile_error!`, поэтому остаёмся на 1.3.
- **Не завершено**: выкатка этих четырёх крупных обновлений в продакшен, полная сборка и проверка open-media на реальном устройстве, крупные обновления npm в maid-cafe-programming-school, уборка оставшихся на VPS stash и патчей, а также `rs-whisper` (перенос C++ на Rust) начиная с этапа 3.

### العربية
- **تم (في الإنتاج)**: جرى تطبيق إصلاحات الثغرات الأمنية (lettre في RS-Blog وRS-EC وopen-redmine وopen-gitea؛ وquinn-udp في RS-Guard وaruaru-search وaruaru.tokyo وe-gov) على 9 خدمات في VPS مع نسخ احتياطية. جميع الخدمات تعمل، وسجلات الأخطاء فارغة، وتُرجع العناوين العامة الرمز 200.
- **تم (على GitHub مع نجاح الاختبارات)**: base64 0.23 (open-gitea)، وreqwest 0.13 (runo.tokyo)، وureq 3 (open-media، مع تشغيل `cargo check` فقط)، وthiserror 2 وwindows 0.62 (open-raid-z).
- **مؤجَّل**: الإصدار bincode 3.0.0 إصدار فارغ لا يحتوي إلا على `compile_error!`، لذلك نبقى على الإصدار 1.3.
- **لم يكتمل بعد**: نشر هذه التحديثات الرئيسية الأربعة في الإنتاج، وبناء open-media بالكامل مع التحقق منه على جهاز حقيقي، وتحديثات npm الرئيسية في maid-cafe-programming-school، وتنظيف ما تبقّى على VPS من stash وملفات التصحيح، ثم `rs-whisper` (نقل C++ إلى Rust) من المرحلة 3 فصاعدًا.

### فارسی
- **انجام‌شده (در محیط عملیاتی)**: اصلاحات امنیتی (lettre در RS-Blog، RS-EC، open-redmine و open-gitea؛ و quinn-udp در RS-Guard، aruaru-search، aruaru.tokyo و e-gov) همراه با پشتیبان‌گیری روی ۹ سرویس VPS جایگزین شد. همهٔ سرویس‌ها در حال اجرا هستند، گزارش‌های خطا خالی است و نشانی‌های عمومی پاسخ ۲۰۰ می‌دهند.
- **انجام‌شده (روی GitHub و با موفقیت آزمون‌ها)**: base64 0.23 (open-gitea)، reqwest 0.13 (runo.tokyo)، ureq 3 (open-media، فقط با `cargo check`)، و thiserror 2 و windows 0.62 (open-raid-z).
- **فعلاً کنار گذاشته شد**: bincode 3.0.0 نسخه‌ای تهی است که فقط `compile_error!` دارد؛ بنابراین نسخهٔ 1.3 را نگه می‌داریم.
- **باقی‌مانده**: استقرار این چهار به‌روزرسانی اصلی در محیط عملیاتی، ساخت کامل و بررسی open-media روی دستگاه واقعی، به‌روزرسانی‌های اصلی npm در maid-cafe-programming-school، پاک‌سازی stash و وصله‌های باقی‌مانده روی VPS، و از مرحلهٔ ۳ به بعد `rs-whisper` (انتقال C++ به Rust).


## 2026-11-21 追記: CI の品質チェックを通るように直した(12言語) / CI quality gate fixed (12 languages)
*日本語が原文です。ほかの言語は AI が翻訳し、ネイティブに近い自然さかを AI が確認しました。人間のネイティブ確認はまだです。 / Japanese is the original. The other languages were translated by AI and checked by AI for native-like fluency; no human native speaker has checked them yet.*

### 日本語(原文)
**やったこと**: RPoem と open-cosmo の CI(GitHub の自動チェック)は、60回以上続けて失敗していました。原因はプログラムの不具合ではなく、書き方の決まり(`rustfmt` の整形と `clippy` の警告)を守れていない箇所でした。整形をそろえ、警告を1つずつ直し、CI が通ることを確かめました。試験は RPoem が589件、open-cosmo が495件で、どちらもすべて成功です。動作は変えていません。CI の Rust(1.100)はこの PC の版(1.98)より新しく、新しい警告が1件出たため、同じ版を手元に入れて確かめました。試験で使うダミーサーバーを先に作る手順も、CI に足しました。open-cosmo の `clippy.toml` は、対応する Rust の版(1.88)と「試験の中では `unwrap` を許す」設定を RPoem にそろえました。
**残り**: Mac と iPhone の実機での確認だけです(ここには実機がありません)。

### English
**What we did**: CI (GitHub's automatic checks) for RPoem and open-cosmo had failed more than 60 times in a row. The cause was not a bug in the program but code that did not follow the style rules (`rustfmt` formatting and `clippy` warnings). We formatted the code, fixed the warnings one by one, and confirmed that CI now passes. All tests pass: 589 in RPoem and 495 in open-cosmo. Behavior is unchanged. CI uses a newer Rust (1.100) than this PC (1.98), and it raised one new warning, so we installed the same version locally to check. We also added a CI step that builds the dummy servers the tests use before the tests run. In open-cosmo, `clippy.toml` now matches RPoem: the supported Rust version (1.88) and the setting that allows `unwrap` inside tests.
**What is left**: only checks on a real Mac and a real iPhone (we have no such devices here).

### 简体中文
**完成的工作**：RPoem 和 open-cosmo 的 CI（GitHub 的自动检查）连续 60 多次运行都失败了。原因不是程序有缺陷，而是代码没有遵守规范（`rustfmt` 格式化和 `clippy` 警告）。我们统一了格式，逐一修正了警告，并确认 CI 现已通过。测试全部通过：RPoem 589 项，open-cosmo 495 项。程序行为没有改变。CI 使用的 Rust（1.100）比这台电脑上的版本（1.98）新，因此多出了一条新警告；我们在本地安装了相同版本进行确认。我们还在 CI 中加了一步：在运行测试前，先构建测试要用的模拟服务器。open-cosmo 的 `clippy.toml` 已与 RPoem 保持一致：支持的 Rust 版本（1.88），以及“允许在测试中使用 `unwrap`”的设置。
**剩余工作**：只剩在真实的 Mac 和 iPhone 上验证（这里没有这些设备）。

### 繁體中文
**完成的工作**：RPoem 和 open-cosmo 的 CI（GitHub 的自動檢查）連續 60 多次執行都失敗。原因不是程式有缺陷，而是程式碼沒有遵守規範（`rustfmt` 格式化和 `clippy` 警告）。我們統一了格式，逐一修正警告，並確認 CI 現在已經通過。測試全部通過：RPoem 589 項，open-cosmo 495 項。程式行為沒有改變。CI 使用的 Rust（1.100）比這台電腦上的版本（1.98）新，因此多出一則新警告；我們在本機安裝了相同版本來確認。我們也在 CI 加了一個步驟：執行測試前，先建置測試要用的模擬伺服器。open-cosmo 的 `clippy.toml` 已與 RPoem 一致：支援的 Rust 版本（1.88），以及「允許在測試中使用 `unwrap`」的設定。
**尚待完成**：只剩在實體 Mac 和 iPhone 上確認（這裡沒有這些裝置）。

### 한국어
**한 일**: RPoem과 open-cosmo의 CI(GitHub 자동 검사)는 60번 넘게 연속으로 실패하고 있었습니다. 원인은 프로그램의 버그가 아니라, 코드 작성 규칙(`rustfmt` 서식과 `clippy` 경고)을 지키지 않은 부분이었습니다. 서식을 맞추고 경고를 하나씩 고친 뒤, 이제 CI가 통과하는 것을 확인했습니다. 테스트는 RPoem 589건, open-cosmo 495건이 모두 통과했습니다. 동작은 바뀌지 않았습니다. CI의 Rust(1.100)가 이 PC의 버전(1.98)보다 새로워서 새 경고가 하나 나왔기 때문에, 같은 버전을 로컬에 설치해 확인했습니다. 또한 테스트에 쓰는 더미 서버를 테스트 전에 먼저 빌드하는 단계를 CI에 추가했습니다. open-cosmo의 `clippy.toml`은 지원하는 Rust 버전(1.88)과 "테스트 안에서는 `unwrap`을 허용"하는 설정을 RPoem과 같게 맞췄습니다.
**남은 일**: 실제 Mac과 iPhone에서 확인하는 일만 남았습니다(여기에는 해당 기기가 없습니다).

### Deutsch
**Was wir getan haben**: Die CI (die automatischen Prüfungen auf GitHub) von RPoem und open-cosmo war mehr als 60-mal in Folge fehlgeschlagen. Ursache war kein Fehler im Programm, sondern Code, der die Stilregeln nicht einhielt (Formatierung mit `rustfmt` und Warnungen von `clippy`). Wir haben den Code formatiert, die Warnungen einzeln behoben und bestätigt, dass die CI jetzt durchläuft. Alle Tests bestehen: 589 in RPoem und 495 in open-cosmo. Das Verhalten ist unverändert. Die CI nutzt eine neuere Rust-Version (1.100) als dieser PC (1.98) und meldete deshalb eine neue Warnung; wir haben dieselbe Version lokal installiert, um sie zu prüfen. Außerdem baut die CI jetzt vor den Tests die dafür nötigen Dummy-Server. In open-cosmo entspricht `clippy.toml` jetzt RPoem: die unterstützte Rust-Version (1.88) und die Einstellung, die `unwrap` in Tests erlaubt.
**Was noch fehlt**: nur die Prüfung auf einem echten Mac und einem echten iPhone (solche Geräte haben wir hier nicht).

### Français
**Ce que nous avons fait** : la CI (les vérifications automatiques de GitHub) de RPoem et d'open-cosmo échouait depuis plus de 60 exécutions consécutives. La cause n'était pas un bogue du programme, mais du code qui ne respectait pas les règles de style (mise en forme `rustfmt` et avertissements `clippy`). Nous avons mis le code en forme, corrigé les avertissements un par un, puis vérifié que la CI passe désormais. Tous les tests passent : 589 dans RPoem et 495 dans open-cosmo. Le comportement n'a pas changé. La CI utilise une version de Rust plus récente (1.100) que ce PC (1.98), ce qui a fait apparaître un nouvel avertissement ; nous avons installé la même version en local pour vérifier. Nous avons aussi ajouté à la CI une étape qui compile, avant les tests, les serveurs factices dont ils ont besoin. Dans open-cosmo, `clippy.toml` est désormais aligné sur RPoem : la version de Rust prise en charge (1.88) et le réglage qui autorise `unwrap` dans les tests.
**Ce qui reste** : uniquement les vérifications sur un vrai Mac et un vrai iPhone (nous n'avons pas ces appareils ici).

### Español
**Qué hicimos**: la CI (las comprobaciones automáticas de GitHub) de RPoem y open-cosmo llevaba más de 60 ejecuciones seguidas fallando. La causa no era un error del programa, sino código que no seguía las reglas de estilo (el formato de `rustfmt` y las advertencias de `clippy`). Dimos formato al código, corregimos las advertencias una por una y comprobamos que la CI ya pasa. Pasan todas las pruebas: 589 en RPoem y 495 en open-cosmo. El comportamiento no ha cambiado. La CI usa una versión de Rust más reciente (1.100) que este PC (1.98) y por eso apareció una advertencia nueva; instalamos la misma versión en local para comprobarlo. También añadimos a la CI un paso que compila, antes de las pruebas, los servidores de prueba que estas necesitan. En open-cosmo, `clippy.toml` ahora coincide con el de RPoem: la versión de Rust admitida (1.88) y el ajuste que permite `unwrap` dentro de las pruebas.
**Lo que falta**: solo las comprobaciones en un Mac y un iPhone reales (aquí no tenemos esos dispositivos).

### Português
**O que fizemos**: a CI (as verificações automáticas do GitHub) do RPoem e do open-cosmo vinha falhando havia mais de 60 execuções seguidas. A causa não era um defeito no programa, e sim código que não seguia as regras de estilo (a formatação do `rustfmt` e os avisos do `clippy`). Formatamos o código, corrigimos os avisos um a um e confirmamos que a CI agora passa. Todos os testes passam: 589 no RPoem e 495 no open-cosmo. O comportamento não mudou. A CI usa uma versão do Rust mais nova (1.100) que a deste PC (1.98), por isso apareceu um aviso novo; instalamos a mesma versão localmente para conferir. Também adicionamos à CI uma etapa que compila, antes dos testes, os servidores de teste de que eles precisam. No open-cosmo, o `clippy.toml` agora segue o do RPoem: a versão do Rust suportada (1.88) e a configuração que permite `unwrap` dentro dos testes.
**O que falta**: apenas as verificações em um Mac e um iPhone de verdade (não temos esses aparelhos aqui).

### Русский
**Что сделано**: CI (автоматические проверки на GitHub) у RPoem и open-cosmo падала более 60 запусков подряд. Причина была не в ошибке программы, а в коде, который не соответствовал правилам оформления (форматирование `rustfmt` и предупреждения `clippy`). Мы отформатировали код, по одному исправили предупреждения и убедились, что теперь CI проходит. Все тесты проходят: 589 в RPoem и 495 в open-cosmo. Поведение программ не изменилось. В CI используется более новая версия Rust (1.100), чем на этом ПК (1.98), поэтому появилось одно новое предупреждение; мы установили ту же версию локально, чтобы проверить. Кроме того, в CI добавлен шаг, который перед тестами собирает нужные им фиктивные серверы. В open-cosmo файл `clippy.toml` теперь совпадает с RPoem: поддерживаемая версия Rust (1.88) и настройка, разрешающая `unwrap` внутри тестов.
**Что осталось**: только проверка на настоящих Mac и iPhone (таких устройств у нас здесь нет).

### العربية
**ما أنجزناه:** ظلّ نظام التكامل المستمر (CI)، أي الفحوص التلقائية على GitHub، في مشروعَي RPoem وopen-cosmo يفشل في أكثر من 60 تشغيلًا متتاليًا. ولم يكن السبب خللًا في البرنامج، بل شيفرةً لا تلتزم بقواعد الأسلوب (تنسيق `rustfmt` وتحذيرات `clippy`). نسّقنا الشيفرة، وأصلحنا التحذيرات واحدًا تلو الآخر، وتأكّدنا من أن فحوص CI تنجح الآن. ونجحت الاختبارات كلها: 589 اختبارًا في RPoem و495 اختبارًا في open-cosmo. ولم يتغيّر سلوك البرنامج. ويستخدم نظام CI إصدارًا أحدث من Rust ‏(1.100) مما على هذا الحاسوب (1.98)، فظهر تحذير جديد واحد؛ لذلك ثبّتنا الإصدار نفسه محليًا للتحقق. وأضفنا كذلك إلى CI خطوة تبني الخوادم التجريبية التي تحتاجها الاختبارات قبل تشغيلها. وأصبح ملف `clippy.toml` في open-cosmo مطابقًا لما في RPoem: إصدار Rust المدعوم (1.88)، والإعداد الذي يسمح باستخدام `unwrap` داخل الاختبارات.
**ما تبقّى:** التحقق على جهازَي Mac وiPhone حقيقيين فقط (لا تتوفر لدينا هذه الأجهزة هنا).

### فارسی
**کاری که انجام دادیم:** CI (بررسی‌های خودکار GitHub) در RPoem و open-cosmo در بیش از ۶۰ اجرای پیاپی شکست خورده بود. علت، خطا در برنامه نبود؛ بخش‌هایی از کد قواعد نگارش (قالب‌بندی `rustfmt` و هشدارهای `clippy`) را رعایت نمی‌کردند. کد را قالب‌بندی کردیم، هشدارها را یکی‌یکی رفع کردیم و مطمئن شدیم که CI اکنون موفق است. همهٔ آزمون‌ها موفق‌اند: ۵۸۹ آزمون در RPoem و ۴۹۵ آزمون در open-cosmo. رفتار برنامه تغییری نکرده است. CI از نسخهٔ جدیدتری از Rust (۱.۱۰۰) نسبت به این رایانه (۱.۹۸) استفاده می‌کند و به همین دلیل یک هشدار تازه نشان داد؛ برای بررسی، همان نسخه را روی رایانهٔ خودمان نصب کردیم. همچنین گامی به CI افزودیم که پیش از اجرای آزمون‌ها، سرورهای آزمایشیِ موردنیاز آن‌ها را می‌سازد. فایل `clippy.toml` در open-cosmo اکنون با RPoem یکسان است: نسخهٔ پشتیبانی‌شدهٔ Rust (۱.۸۸) و تنظیمی که استفاده از `unwrap` را درون آزمون‌ها مجاز می‌کند.
**آنچه مانده است:** فقط بررسی روی Mac و iPhone واقعی (این دستگاه‌ها را اینجا نداریم).

## 2026-11-22 追記: 索引リポジトリの確認(日本語のみ)
- 4姉妹(RPoem・open-cosmo・Reaxt・RPoRea)のCIは最新で成功、`F:\runo` は `origin/main` と同期済みです。
- 別セッションの報告(aruaru-IME v0.2.30、RNode.js のESM対応、README索引3行の修正)は、記録として確認しただけで、このリポジトリでの変更はありません。
- `open-tv-chat` の実装は、翻訳モデルのダウンロード許可待ちの状態で、最初の一歩を選ぶところまで進みました(詳細は `open-tv-chat/PORTING.md` 末尾)。
- 残り: Mac・iPhone の実機確認(実機なし)。aruaru-IME v0.2.30 の exe は未インストール試験です。

## 2026-11-22 引っ越し(別アカウントでの再開)用の引き継ぎ / Hand-off for moving to another account

### 日本語
**優先して一緒に開発しているリポジトリ(すべて `aon-co-jp` 配下、`F:\<名前>`)**
- 変換: `pl2pl`(最優先。COBOL・C・C++・Fortran→Web)、`COBOL_to`、`Java_to`(元の2つの削除だけは最後に本人確認)
- 4姉妹: `RPoem`、`open-cosmo`、`Reaxt`、`RPoRea`。姉妹: `RMojo`、`RTypeScript`、`RJavaScript`、`RNode.js`
- AI・計算: `aruaru-llm`、`open-cuda`、`open-cpu`、`open-directx`、`rs-whisper`
- 会話・入力: `open-tv-chat`、`open-LiveKit`、`aruaru-IME`
- 基盤・運用: `open-web-server`、`open-easy-web`、`RJSON`、`version-control`、`runo`(この索引)、`2FastAPI`、`RFastAPI`

**この日の到達点**: 4姉妹のCIは成功。`open-tv-chat` の翻訳モデルMADLAD-400 3B(q4k、1.65GB、`F:\_work\models\madlad400-3b-mt-q4k`)をダウンロードし、WSL(`~/mt/candle`のquantized-t5例を改造、環境変数`MT_TOKENIZER`)でCPU実行に成功。ja→enは自然(「It's a very nice day today. Can we go for a walk together?」)、en→jaは前半を落とした。速度は約1.4語/秒、1回約37秒(読み込み込み、メモリ約4.8GB)で、**リアルタイムには遅い**。
**未了(この順)**: (1)`rs-whisper-transcribe`(引数にモデルと音声を渡す。例は `F:\_work\whisper.cpp\samples\jfk.wav`、`ggml-tiny.bin`)で文字起こし→MADLADで翻訳する通し計測、(2)結果を `open-tv-chat` の文書(日本語)へ記録し、古い「ダウンロード許可待ち」の行を直す、(3)Mac・iPhone実機確認(実機なし)、(4)aruaru-IME v0.2.30のexeインストール試験。
**決まり**: 確認せず自動で進める/本物で確認してから「完了」/秘密は書かない/新しいRESTは作らない/VPS用ビルドは`Ubuntu-24.04`/開発・試験は手元PC。

### English
**Priority repositories developed together (all under `aon-co-jp`, at `F:\<name>`)**
- Conversion: `pl2pl` (top priority; COBOL/C/C++/Fortran to web), `COBOL_to`, `Java_to` (only deleting these two originals needs the owner's confirmation, last)
- Four sisters: `RPoem`, `open-cosmo`, `Reaxt`, `RPoRea`; related: `RMojo`, `RTypeScript`, `RJavaScript`, `RNode.js`
- AI/compute: `aruaru-llm`, `open-cuda`, `open-cpu`, `open-directx`, `rs-whisper`
- Chat/input: `open-tv-chat`, `open-LiveKit`, `aruaru-IME`
- Infrastructure: `open-web-server`, `open-easy-web`, `RJSON`, `version-control`, `runo` (this index), `2FastAPI`, `RFastAPI`

**Reached today**: CI of the four sisters is green. For `open-tv-chat`, MADLAD-400 3B (q4k, 1.65 GB, `F:\_work\models\madlad400-3b-mt-q4k`) was downloaded and runs on CPU in WSL (candle's quantized-t5 example, patched with env `MT_TOKENIZER`, in `~/mt/candle`). ja-to-en reads naturally; en-to-ja dropped the first sentence. Speed is about 1.4 tokens/s and about 37 s per call including loading (about 4.8 GB RAM): **too slow for real time**.
**Open (in order)**: (1) an end-to-end measurement: `rs-whisper-transcribe` (pass model and audio; sample `F:\_work\whisper.cpp\samples\jfk.wav`, `ggml-tiny.bin`) then MADLAD; (2) record the result in `open-tv-chat` docs (Japanese) and fix the stale "waiting for download permission" line; (3) real Mac/iPhone checks (no devices); (4) install test of the aruaru-IME v0.2.30 exe.
**Rules**: continue without asking; verify on real systems before saying "done"; never write secrets; no new REST; build VPS binaries in `Ubuntu-24.04`; develop and test on the local PC.

### 再開用メッセージ / Resume message (paste as is)
**日本語**: 前の続きです。`F:\runo\PORTING.md` 末尾「2026-11-22 引っ越し(別アカウントでの再開)用の引き継ぎ」を読んでから、そこに載っている優先リポジトリ(pl2pl・COBOL_to・Java_to・RPoem・RPoRea・Reaxt・RMojo・aruaru-llm・open-cosmo・open-tv-chat ほか)の未了を、確認なしで自動で進めてください。まず open-tv-chat の「rs-whisper→MADLAD-400」通し計測から。決まり: 本物で確認してから完了と書く、秘密は書かない、新しいRESTは作らない、元のCOBOL_to/Java_toの削除だけは確認、返答は日本語のみ。
**English**: Continuing from before. Read "2026-11-22 引っ越し(別アカウントでの再開)用の引き継ぎ" at the end of `F:\runo\PORTING.md`, then keep working through the open items of the listed priority repositories (pl2pl, COBOL_to, Java_to, RPoem, RPoRea, Reaxt, RMojo, aruaru-llm, open-cosmo, open-tv-chat and others) without asking. Start with the open-tv-chat rs-whisper-to-MADLAD-400 end-to-end measurement. Rules: verify on real systems before saying done, never write secrets, no new REST, only deleting the original COBOL_to/Java_to needs confirmation.

## 2026-11-22 追記: 翻訳の高速化の知見を関連リポジトリで共有 / Sharing the translation-speed findings (日本語・English)

### 日本語
**共有する相手(同時に開発する)**: `open-tv-chat`(音声翻訳の本体)、`maid-cafe-english`(`maid-cafe.tokyo` の英語学習。翻訳・音声)、`maid-cafe-tokyo`(`https://maid-cafe.tokyo` の運用先)、`aruaru-llm`・`open-cuda`・`open-cpu`・`open-directx`(推論の土台)。なお、`open-maid-cafe` という名前のリポジトリは `aon-co-jp` に**存在しません**(あるのは `maid-cafe-tokyo`・`maid-cafe-english`・`maid-cafe-se`・`maid-cafe-programming-school`)。
**実測(CPU のみ、Ryzen 9 3950X・WSL・GPU は GT 730 2GB で実質使えない)**: 翻訳モデル MADLAD-400 3B(q4k、約1.65GB)を candle の quantized-t5 例で実行。
- 読み込みに約30秒かかるため、**常駐させて1回だけ読み込む**(標準入力から1行ずつ訳す形に改造、環境変数 `MT_TOKIENIZER` でトークナイザーを指定)。
- **短い文ごとに訳す**と、1文あたり約3〜8秒(2.7語/秒)。長い文をまとめるより、前半が落ちにくい。
- `RUSTFLAGS="-C target-cpu=native"` で語速が約2.3→2.7語/秒(約15%向上)。
- 音声認識(`rs-whisper` tiny、11秒の音声で約10.5秒)と合わせても、**そのままではリアルタイムに届かない**。次の候補は、小さい翻訳モデル、`open-cuda-llm` への T5 追加と比較、`open-cuda-whisper` との音声認識の比較、音声合成(Piper/Kokoro)。
**取り込み方針**: maid-cafe-english の翻訳・音声(AI回答や聞き取り)は、常駐+文ごと+native ビルドをまず適用する。新しい REST は作らず Connect/gRPC で呼ぶ。VPS は4コアで遅いので、**測定・開発は手元PC**、VPS は配備と確認だけ。
**未了**: (1)`open-cuda-llm` への T5 実装と candle との比較、(2)`open-cuda-whisper` と `rs-whisper` の比較、(3)GPU(Vulkan/DirectX)の実測(この PC の GT 730 は古く効果は期待薄)、(4)各リポジトリのコードへの実際の反映(今回は文書のみ)。

### English
**Who shares this (developed together)**: `open-tv-chat` (the voice-translation app), `maid-cafe-english` (English learning for `maid-cafe.tokyo`: translation and voice), `maid-cafe-tokyo` (the site running at `https://maid-cafe.tokyo`), and `aruaru-llm`, `open-cuda`, `open-cpu`, `open-directx` (the inference base). Note: there is **no** repository named `open-maid-cafe` in `aon-co-jp` (the existing ones are `maid-cafe-tokyo`, `maid-cafe-english`, `maid-cafe-se` and `maid-cafe-programming-school`).
**Measured (CPU only; Ryzen 9 3950X, WSL; the GT 730 2 GB GPU is effectively unusable)**: the MADLAD-400 3B translation model (q4k, about 1.65 GB) run with candle's quantized-t5 example.
- Loading takes about 30 s, so **keep it resident and load once** (patched to translate one line at a time from stdin; the tokenizer path comes from env `MT_TOKENIZER`).
- **Translating short sentences one by one** takes about 3 to 8 s each (2.7 tokens/s) and drops the first half less often than long input.
- `RUSTFLAGS="-C target-cpu=native"` raised speed from about 2.3 to 2.7 tokens/s (about 15%).
- Even with speech recognition (`rs-whisper` tiny, about 10.5 s for 11 s of audio) it is **still not real time**. Next candidates: a smaller translation model, adding T5 to `open-cuda-llm` and comparing, comparing `open-cuda-whisper` for recognition, and speech synthesis (Piper/Kokoro).
**Adoption policy**: apply resident + sentence-by-sentence + native build first to maid-cafe-english's translation and voice (AI answers and listening). No new REST; call over Connect/gRPC. The VPS has 4 slow cores, so **measure and develop on the local PC**; use the VPS only to deploy and verify.
**Open**: (1) T5 in `open-cuda-llm` and a comparison with candle; (2) `open-cuda-whisper` vs `rs-whisper`; (3) GPU (Vulkan/DirectX) measurements (this PC's GT 730 is old, little gain expected); (4) real code changes in each repository (this round is documentation only).

### 再開用メッセージ(2026-11-22、翻訳高速化・関連リポジトリ共有) / Resume message
**日本語**: 前の続きです。`F:\runo\PORTING.md` 末尾の「翻訳の高速化の知見を関連リポジトリで共有」を読んでから、`open-tv-chat`・`maid-cafe-english`・`maid-cafe-tokyo`(`open-maid-cafe` という名前のリポジトリは存在しません)・`aruaru-llm`・`open-cuda`・`open-cpu`・`open-directx` の未了を、確認なしで自動で進めてください。順番: (1)常駐+文ごと翻訳を maid-cafe-english のコードへ反映、(2)`open-cuda-llm` に T5 を追加して candle と比較、(3)`open-cuda-whisper` と `rs-whisper` の比較、(4)GPU 実測。作業は手元PC(WSL)、VPS は配備と確認のみ。決まり: 本物で確認してから完了、秘密は書かない、新しいRESTは作らない、返答は日本語のみ。
**English**: Continuing from before. Read "Sharing the translation-speed findings" at the end of `F:\runo\PORTING.md`, then keep working through the open items of `open-tv-chat`, `maid-cafe-english`, `maid-cafe-tokyo` (there is no repository named `open-maid-cafe`), `aruaru-llm`, `open-cuda`, `open-cpu` and `open-directx` without asking. Order: (1) apply resident + sentence-by-sentence translation to maid-cafe-english's code; (2) add T5 to `open-cuda-llm` and compare with candle; (3) compare `open-cuda-whisper` with `rs-whisper`; (4) GPU measurements. Work on the local PC (WSL); use the VPS only to deploy and verify. Rules: verify on real systems before saying done, never write secrets, no new REST.


## 2026-11-22 現状・完成予定・課題(日本語・English)

### 日本語
**現状(本番で確認済み)**
- version-control の通知7件に対応しました。`russh-sftp` 4 への更新は rs-sync・open-web-server・open-easy-web・open-raid-z で終わり、前の3つは VPS に入れ替えました(`/` などの応答は入れ替え前と同じ、エラーログ0、旧版は `*.before-sftp4-20261122` などで保管)。
- quinn-udp の脆弱性(rs-link-fusion)と lindera 7(rs-kokoro-ja)も更新して push しました。
- REST 全廃の仕上げとして、`x-tenant` を送る変更と、aruaru-llm の同時実行の受付制御(上限・公平キュー)を VPS に反映しました。
- 4姉妹(RPoem・open-cosmo・Reaxt・RPoRea)の CI は成功しています。

**完成予定**
1. SFTP の実サーバー相手の通し確認(VPS の sshd を相手に dist_sync か rs-sync で行う)。
2. 本番の aruaru-llm が `x-tenant` を受け取る様子を、実際の通信で観測する。
3. open-tv-chat の翻訳高速化(常駐+文ごと+native ビルドの反映、`open-cuda-llm` への T5 追加、`rs-whisper` との比較)。

**課題(正直な未了・見送り)**
- SFTP は、いまのところモックのサーバーでの単体・統合試験までしか確認できていません(WSL に sshd が無い)。
- `x-tenant` は、本番の通信ではまだ観測できていません(tcpdump では aruaru-llm の通信が捕まらなかった)。
- 見送り中の大型更新: rs-link-fusion(aggligator・chacha20系・eframe/egui・ndt7-client 0.3・rand 0.10。API の書き換えと複数NICの実機確認が要る)、open-raid-z の fuser 0.19(macOS・Android 実機が要る)、bincode 3(中身が空の版なので 1.3 のまま)。
- VPS の aruaru-llm クローンは11遅れで手元変更あり(pull しない)。open-gitea の VPS クローンは分岐(44遅れ/26先行)で、触る前に本人確認が要る。
- Mac・iPhone の実機確認(実機なし)。手元の作業用フォルダー(`F:\_wt-aruaru-llm`・`F:\_wt-ime`・`F:\_work_rlf`・`F:\_*.bin`)は、削除が止まったため手動で整理が要る。
- 決まり: 確認せず自動で進める/本物で確認してから「完了」/秘密は書かない/新しい REST は作らない/VPS 用ビルドは `Ubuntu-24.04`。

### English
**Current state (verified in production)**
- The 7 version-control notices were handled. The `russh-sftp` 4 update is done in rs-sync, open-web-server, open-easy-web and open-raid-z; the first three were swapped into the VPS (responses such as `/` match the pre-swap ones, error logs are empty, old binaries kept as `*.before-sftp4-20261122` and similar).
- The quinn-udp vulnerability (rs-link-fusion) and lindera 7 (rs-kokoro-ja) were updated and pushed.
- As part of finishing the REST abolition, the change that sends `x-tenant` and aruaru-llm's admission control (concurrency cap and fair queue) were deployed to the VPS.
- CI of the four sisters (RPoem, open-cosmo, Reaxt, RPoRea) is green.

**Planned**
1. An end-to-end SFTP check against a real server (use the VPS sshd with dist_sync or rs-sync).
2. Observe production aruaru-llm actually receiving `x-tenant` in real traffic.
3. Translation speed-ups for open-tv-chat (resident + sentence-by-sentence + native build, T5 in `open-cuda-llm`, comparison with `rs-whisper`).

**Issues (honest open items and deferrals)**
- SFTP is verified only by unit and integration tests against a mock server so far (WSL has no sshd).
- `x-tenant` has not yet been observed in production traffic (tcpdump did not capture aruaru-llm calls).
- Deferred major updates: rs-link-fusion (aggligator, the chacha20 family, eframe/egui, ndt7-client 0.3, rand 0.10; these need API rewrites and multi-NIC real-device checks), open-raid-z's fuser 0.19 (needs macOS and Android devices), and bincode 3 (an empty release, so we stay on 1.3).
- The VPS aruaru-llm clone is 11 commits behind with local changes (do not pull). The VPS open-gitea clone has diverged (44 behind / 26 ahead); ask the owner before touching it.
- Real-device checks on Mac and iPhone (no devices). Local work folders (`F:\_wt-aruaru-llm`, `F:\_wt-ime`, `F:\_work_rlf`, `F:\_*.bin`) need manual cleanup because deletion was blocked.
- Rules: continue without asking; verify on real systems before saying "done"; never write secrets; no new REST; build VPS binaries in `Ubuntu-24.04`.

## 2026-11-22 現状・完成予定・課題: PowerDVD の高音ノイズと WMP の CD 書き込みでの声の変化(日本語・English)

### 日本語
**現状(調査のみ、設定は未変更・原因は未確定)**
- 症状1: PowerDVD(ブルーレイ)で人の声の高音にノイズが入る。症状2: Windows Media Player で mp4 を音楽 CD へ直接書き込むと、女性の声が男性の声のように低く聞こえる(以前は無かった)。
- 確認できた事実: 既定の出力 `スピーカー (LOXJIE AUDIO)` の既定形式が **384,000 Hz / 32bit**(共有モード)。ドライバーは XMOS 5.50.0(2022-09-08 版)で **2026-10-10 に導入**(同日に Driver Booster 14 も導入)。open-bar は起動しておらず原因ではない。PowerDVD の `audiodg`・本体に第三者の音声処理モジュールは見当たらない。WMP の設定は `CDBurnNormalizeAudio=1`(書き込み時に音量均一化)・`CDBurnSpeed=3` で、声の高さを変える設定ではない。11月に UniConverter 18(11/11)・Leawo Prof. Media 13(11/15)・KB5132061/KB5132688(11/11)が入った。
- 最有力の推定: 384kHz 既定形式への再サンプリング(症状1)。症状2(声が低くなる=サンプルレートの取り違え)は、384kHz 設定の影響か、コーデックや更新の差し替えかを切り分けていない。

**完成予定(次の手順、所有者の操作が要る)**
1. `LOXJIE AUDIO` の既定形式を 24bit / 48000 Hz に下げ、PowerDVD の同じ場面でノイズが消えるか確認する。
2. WMP で短い mp4 を CD-RW かディスクイメージへ書き、声の高さが戻るか確認する。
3. 1 で直れば、ドライバーを以前の版へ戻すか、384kHz を使うのは排他モードの再生(open-bar / open-media)だけにする。2 だけ直らなければ UniConverter / Leawo のコーデックを外して再確認する。

**課題**
- 再現はまだ(所有者の実機での確認待ち)。設定変更は「システム設定の変更」にあたるため、こちらでは行わない。
- 管理者権限が要る確認(WMP の Windows 機能の状態など)は未実施。
- ドライバーを導入したのが Driver Booster かどうかは未確認。

### English
**Status (investigation only; no settings changed; cause not confirmed)**
- Symptom 1: PowerDVD (Blu-ray) adds noise to high-pitched human voices. Symptom 2: burning an mp4 straight to an audio CD with Windows Media Player makes women's voices sound like men's (this did not happen before).
- Facts: the default output `Speakers (LOXJIE AUDIO)` has a default format of **384,000 Hz / 32-bit** (shared mode). Its driver is XMOS 5.50.0 (dated 2022-09-08), **installed on 2026-10-10** (Driver Booster 14 was installed the same day). open-bar is not running, so it is not the cause. No third-party audio-processing module was found in `audiodg` or PowerDVD. WMP has `CDBurnNormalizeAudio=1` (volume normalization on burn) and `CDBurnSpeed=3`, neither of which changes pitch. In November, UniConverter 18 (11/11), Leawo Prof. Media 13 (11/15) and KB5132061/KB5132688 (11/11) were installed.
- Leading hypothesis: resampling to the 384 kHz default format (symptom 1). Symptom 2 (lower voices mean a sample-rate mix-up) is not yet separated into "caused by the 384 kHz setting" versus "a codec or update was swapped".

**Planned (next steps; the owner must act)**
1. Lower the `LOXJIE AUDIO` default format to 24-bit / 48,000 Hz and check whether the PowerDVD noise disappears on the same scene.
2. Burn a short mp4 with WMP to a CD-RW or a disc image and check whether the voice pitch returns.
3. If step 1 fixes it, roll the driver back or use 384 kHz only for exclusive-mode playback (open-bar / open-media). If only step 2 stays broken, remove the UniConverter / Leawo codecs and retest.

**Issues**
- Not reproduced yet (waiting for the owner's real-device check). Changing the default format is a system-settings change, so we do not do it ourselves.
- Checks that need administrator rights (e.g. the WMP Windows feature state) were not done.
- It is not confirmed whether Driver Booster installed the driver.


## 2026-11-22 追記: SFTP の実クライアントでの通し確認(日本語・English)

### 日本語
- `russh-sftp` 4 で作り直した open-web-server の組み込み SFTP サーバーを、WSL(Ubuntu-24.04、`vps-build.sh` で `--features sftp` を付けて作成、glibc 検査OK)で起動し、**本物の OpenSSH の `sftp` クライアント**から接続して通し確認しました(鍵認証、使い捨ての鍵とホスト鍵、`127.0.0.1` のみ)。
- 成功した操作: 一覧(`ls`)・ダウンロード(`get`、内容一致)・アップロード(`put`)・フォルダー作成(`mkdir`)・名前変更(`rename`)・フォルダー内の一覧・削除(`rm`・`rmdir`)。最後の一覧は元の状態(`a.txt` のみ)に戻りました。これまでのモックのサーバーでの試験より一歩進み、**サーバー側は実クライアントで確認済み**です。
- **まだ**: クライアント側(rs-sync・open-easy-web の `dist_sync` が実サーバーへつなぐ経路)の実サーバー確認、本番 VPS の SFTP 経路での確認、`x-tenant` が本番で aruaru-llm に届くことの観測(tcpdump では捕まらなかった)、PowerDVD の高音ノイズ・WMP の CD 書き込みの声の変化(所有者の実機での設定確認待ち)。

### English
- The embedded SFTP server of open-web-server, rebuilt on `russh-sftp` 4 (built in WSL Ubuntu-24.04 with `--features sftp` through `vps-build.sh`, glibc check OK), was started and exercised with the **real OpenSSH `sftp` client** (key authentication, throw-away user and host keys, `127.0.0.1` only).
- Operations that worked: listing (`ls`), download (`get`, content matches), upload (`put`), `mkdir`, `rename`, listing inside the folder, and deletion (`rm`, `rmdir`). The final listing returned to the original state (only `a.txt`). This goes one step beyond the earlier mock-server tests: **the server side is now verified with a real client**.
- **Still open**: the client side (the paths where rs-sync and open-easy-web's `dist_sync` connect to a real server), a check through the production VPS SFTP path, observing `x-tenant` actually reaching aruaru-llm in production (tcpdump did not capture it), and the PowerDVD high-pitch noise / WMP CD-burn voice change (waiting for the owner's settings check on the real machine).

## 2026-11-22 追記: 確認の決まり(日本語)
- **「できた」と書く条件**: 本物の相手で確かめてから書く。モックだけの確認は、そう書く(SFTPは、サーバー側を本物の OpenSSH `sftp`、クライアント側を実サーバーで確認してから「両側とも確認」と書いた)。
- **本番に触る確認**: 読み取りと、ごく小さな1回の呼び出し(例: `max_new_tokens=1` の Generate)まで。負荷をかける試験・デバッグは手元PC(WSL)で行う。
- **有効にしていない機能**(本番のSFTPサーバーなど)は、勝手に有効にしない。有効にするかは所有者が決める。
- 新しいRESTは作らない。秘密は書かない。WSLで動かすサーバーは、同じ呼び出しの中で起動して試験する(呼び出しが終わると止まる)。

## 2026-11-24 追記: CI の姉妹リポジトリ取得の決まり(日本語・English)
**日本語**: パス依存で姉妹リポジトリ(RMojo・open-cpu など)を参照するリポジトリは、任意機能(optional)でも cargo が解決するため、CI で同じ親フォルダーへ必ず clone する。新しい姉妹依存を足したら、同じ日に全ワークフロー(compat・wheels など)へ clone 行を足す。新しい REST は作らない。
**English**: A repository with a path dependency on a sibling (RMojo, open-cpu, ...) must clone it into the same parent folder in CI, because cargo resolves path dependencies even for optional features. When adding a sibling dependency, add the clone line to every workflow (compat, wheels, ...) the same day. No new REST.

## 2026-11-24 状況 / Status
**日本語**: rs-whisper のテスト4件が成功し、runo・rs-whisper・open-tv-chat は origin/main と同期済み。未了: base 以上のモデルでの再測定(ダウンロード許可が必要)、M2M100 1.2B の測定、open-tv-chat へのマイク入力の組み込み、x-tenant の実トラフィック観測、Mac・iPhone 実機。決まり: 新しい REST は作らない、秘密は書かない。
**English**: The 4 rs-whisper tests pass; runo, rs-whisper and open-tv-chat are in sync with origin/main. Open: re-measure with base or larger (needs download permission), M2M100 1.2B, microphone input in open-tv-chat, x-tenant with real traffic, real Mac/iPhone devices. Rules: no new REST, never write secrets.

## 2026-11-25 同時開発の方針 / Policy: develop together

**日本語**: 方針(2026-11-25、ユーザー指示): 未了は確認なしで完成まで自動で進める。需要が少ない・1からの大規模な開発が必要でも、別の方式で済ませず真摯に作り直す。特に COBOL_to・Java_to・RFastAPI・2RFastAPI(他の言語・フレームワークから RFastAPI 互換へ変換。Node.js・TypeScript は例外的に選択可で、選ばない選択も可)・RMojo・RPoRea・2RPoRea(他の言語から RPoRea=RPoem+Reaxt へ変換。Reaxt は React・Next.js・Nuxt.js・Nest.js 相当)・Reaxt を同時に開発する。2RPoRea は 2026-11-25 に新設(検出 scan のみ、変換は未着手)。

**English**: Policy (2026-11-25, user instruction): carry unfinished work through to completion without asking. Even when demand is low or a large from-scratch rewrite is needed, do the real work instead of substituting another approach. Developed together: COBOL_to, Java_to, RFastAPI, 2RFastAPI (converts other languages and frameworks to RFastAPI-compatible code; Node.js and TypeScript are an optional exception and choosing neither is allowed), RMojo, RPoRea, 2RPoRea (converts other languages to RPoRea = RPoem + Reaxt; Reaxt is the Rust equivalent of React, Next.js, Nuxt.js and Nest.js) and Reaxt. 2RPoRea was created on 2026-11-25 (detection `scan` only; conversion not started).

<!-- directive-20261125-1130 -->
## 2026-11-25 指示(11:30 まで確認不要) / Directive (no confirmation until 11:30)
**日本語**: 2026-11-25 11:30 まで、未了は確認なしで完成まで自動で進める。需要が少ない・必要性が低いと判断される、あるいは1から大規模に作り直す必要があっても、別の方式で済ませず、正面から作り直す。同時に開発する対象: COBOL_to・Java_to・RFastAPI・2RFastAPI(他の言語・フレームワークから RFastAPI 互換へ。Node.js・TypeScript は例外的に選べ、選ばない選択も可能)・RMojo・RPoRea(RPoem と Reaxt の統合)・2RPoRea(他の言語・フレームワークから RPoRea へ)・Reaxt(React+Next.js+Nuxt.js+Nest.js の統合)。1つ変えたら他を確認し、README・CLAUDE・PORTING・POLICY を日英で同じ日に更新する。
**English**: Until 2026-11-25 11:30, carry unfinished work through to completion automatically without asking. Even if demand looks low or a large from-scratch rewrite is needed, do not substitute another approach; do the real work. Developed together: COBOL_to, Java_to, RFastAPI, 2RFastAPI (converts other languages and frameworks to RFastAPI-compatible code; Node.js and TypeScript are an optional exception and choosing neither is allowed), RMojo, RPoRea (RPoem and Reaxt integrated), 2RPoRea (converts other languages and frameworks to RPoRea) and Reaxt (React + Next.js + Nuxt.js + Nest.js integrated). When one changes, check the others and update README, CLAUDE, PORTING and POLICY in Japanese and English the same day.

<!-- directive-20261125-mojo -->
## 2026-11-25 追記: RFastAPI は Mojo から使えること / Addendum: RFastAPI must be usable from Mojo
**日本語**: RFastAPI は **Mojo から使用できる仕様**を保つ(Python 構文・Rust 実装・Mojo 対応、Windows では RMojo の `compat/wsl-bridge` 経由で WSL 上の Mojo を使う)。2RFastAPI の変換結果も Mojo から使えること。現状: `mojo/` は参照実装で、段階B・Cのサーバーは実験的。Mojo からの呼び出しの実機確認は、確認済みの範囲だけを「確認済み」と書く。11:30 まで確認なしで自動で進める。
**English**: RFastAPI keeps the **specification of being usable from Mojo** (Python syntax, Rust core, Mojo support; on Windows the real Mojo in WSL is driven through RMojo's `compat/wsl-bridge`). Output of 2RFastAPI must be usable from Mojo too. Current state: `mojo/` is a reference implementation and its stage B/C servers are experimental. Only what was actually run is called "verified". Continue automatically without asking until 11:30.

- **2026-11-25 REST風ルートの再集計(簡易)**: 0本=aruaru-search・e-gov・aon.tokyo・aruaru-IME・aruaru-db・open-cosmo。残り=RS-Ops 22本(全面REST、Connect化未了)、open-gitea-rest 27本(`/api/accounts*`、本体open-giteaとの関係を要確認)。数字は検索ベースの目安で、本番確認はしていない。詳細は `API-REST-REMAINING-20261106.md` 末尾。*Rough re-count on origin/main: 0 in aruaru-search, e-gov, aon.tokyo, aruaru-IME, aruaru-db, open-cosmo; RS-Ops 22 (fully REST) and open-gitea-rest 27 (`/api/accounts*`, relation to the main open-gitea unconfirmed) remain; search-based guide, no production check. Details at the end of `API-REST-REMAINING-20261106.md`.*

- **2026-11-25 Versionless API を全リポジトリの方針に(ユーザー指示)**: 版(`v1`等)をURL・パッケージ名に付けず、足すだけで進化させる。既存の `.v1` は呼び出し側を壊さないよう当面残し、版なしの別名を追加して段階的に畳む。新規と RS-Ops は最初から版なし。適用はこれから順に(まだ `.v1` が多い)。詳細は `API-POLICY.md` 末尾。*Versionless API is now policy for every repository: no `v1` in URLs or package names, evolve by adding only; existing `.v1` stays for now, a versionless alias is added and `.v1` retired in stages; new work and RS-Ops are versionless from the start; rollout is step by step (many `.v1` remain). Details at the end of `API-POLICY.md`.*

- **2026-11-25 Versionless API の調査結果を取り込み**: 追加で進化させる、名前変更は新名を足して旧を非推奨、期限は既定で6か月以上かつ使用0を確認、追加でも利用者が直さないと動かないなら破壊的、enumは未知の値を許容、安全上の緊急修正は例外、を規則に追加(規則6〜9)。出典は `API-POLICY.md` 末尾。日本語の専用資料は少なく英語中心。*Versionless findings folded in: additive evolution, rename by adding and deprecating, default 6-month deadline plus zero-use check, additions can still break, tolerate unknown enum values, emergency security-fix exception (rules 6-9); sources at the end of `API-POLICY.md`; little Japanese-specific material, mostly English.*

- **2026-11-25 Versionless API: 参考2点(Zenn・WunderGraph)を取り込み**: 版を管理しないのではなく版を気にしなくてよい状態、移行でできる/できない変更の整理、呼び出し側のトレースと互換チェックの試験(規則10〜13)。Connect はこの JSON-RPC 型の入口と相性がよい。詳細は `API-POLICY.md` 末尾。*Two references (Zenn, WunderGraph) folded in: versionless means not having to think about versions, which changes can or cannot be migrated, caller tracing and compatibility tests (rules 10-13); Connect fits this JSON-RPC-style facade. Details at the end of `API-POLICY.md`.*

## 2026-11-26 aruaru_llm の .v1 即削除(版なしへ統合)の途中経過と再開用メッセージ / Dropping `.v1` of aruaru_llm now: progress and resume message

### 日本語
**指示(ユーザー、2026-11-26)**: `aruaru_llm.v1.Llm` を版なしの `aruaru_llm.Llm` に統合し、`.v1` は猶予なしで即削除する(呼び出し側も同時に切り替える)。
**現状**: 調査だけ済みで、**コードは1行も変えていません。本番も未変更**です(本番の aruaru-llm は active、受付制御は維持、`AdmissionStats` は `claude-check` の1件のみ)。
**見つけた参照(検索は時間切れで不完全。再検索が要る)**:
- aruaru-llm: `src/connect.rs`(PREFIX)・`src/main.rs`・`src/api_docs.rs`(84か所)・`static/index.html`・`scripts/{archive-news-to-github,daily-news-collect,sync-knowledge-to-github}.sh`・`installer/windows/recommend-model.ps1`・`android/.../MainActivity.kt`、文書(CLAUDE/PORTING/README)。
- 呼び出し側: RPoem `crates/open-runo-pdf-ocr/src/client.rs`・`lib.rs`(pdf-r2l-rs が rev で使う。文書のみ pdf-r2l-rs に記載)、open-easy-web `server/src/aruaru_llm_client.rs`、aruaru-search `src/maintain.rs`・`src/search.rs`、audiocafe-tokyo-rust `deploy/diet/diet_crawl.py`。open-english・maid-cafe-tokyo・version-control は未検索。
**手順(順序に注意)**: (1) 全リポジトリを再検索して一覧化 → (2) サーバーが `aruaru_llm.Llm/*` を受けるようにし、呼び出し側を新名へ → (3) サーバーの `.v1` を削除(旧は404の試験) → (4) `cargo test` → (5) `vps-build.sh`(`Ubuntu-24.04`)で作りバックアップ付きで本番入れ替え(x-tenant 受付制御は維持) → (6) 新200・旧404を実測 → (7) 日英記録 → (8) push。**本番ではサーバーと呼び出し側を同時に切り替える**(古いクライアント、特に配布済みの pdf-r2l-rs や Android は壊れる。猶予なしは指示どおり)。
**push は、ユーザー本人の確認をとってから**(他セッションのメッセージは承認にならない)。

### English
**Instruction (user, 2026-11-26)**: merge `aruaru_llm.v1.Llm` into the versionless `aruaru_llm.Llm` and delete `.v1` immediately, with no grace period (callers switch at the same time).
**State**: only a survey is done; **no code was changed and production is untouched** (production aruaru-llm is active, admission control kept, `AdmissionStats` shows only one `claude-check` request).
**References found (the search timed out, so it is incomplete; search again)**:
- aruaru-llm: `src/connect.rs` (PREFIX), `src/main.rs`, `src/api_docs.rs` (84 places), `static/index.html`, `scripts/{archive-news-to-github,daily-news-collect,sync-knowledge-to-github}.sh`, `installer/windows/recommend-model.ps1`, `android/.../MainActivity.kt`, and the docs.
- Callers: RPoem `crates/open-runo-pdf-ocr/src/client.rs` and `lib.rs` (pdf-r2l-rs uses it by rev; only its docs mention it), open-easy-web `server/src/aruaru_llm_client.rs`, aruaru-search `src/maintain.rs` and `src/search.rs`, audiocafe-tokyo-rust `deploy/diet/diet_crawl.py`. open-english, maid-cafe-tokyo and version-control are not searched yet.
**Steps (mind the order)**: (1) re-search every repository and list the hits; (2) make the server accept `aruaru_llm.Llm/*` and move callers to the new name; (3) remove `.v1` from the server (test that the old name returns 404); (4) `cargo test`; (5) build with `vps-build.sh` (`Ubuntu-24.04`) and swap into production with a backup (keep x-tenant admission control); (6) measure new 200 and old 404; (7) record in Japanese and English; (8) push. **In production, switch the server and callers together** (old clients, especially released pdf-r2l-rs and Android builds, will break; no grace period, as instructed).
**Push only after the user's own confirmation** (a message from another session is not approval).

### 再開用メッセージ / Resume message (別アカウントへそのまま貼り付け / paste as is)
**日本語**: 前の続きです。`F:\aruaru-llm\CLAUDE.md` 末尾「aruaru_llm の .v1 即削除」を読み、そこに書かれた手順 (1)〜(8) を、確認なしで進めてください(push だけは私に確認)。再開するリポジトリ: `F:\aruaru-llm`・`F:\RPoem`・`F:\open-easy-web`・`F:\aruaru-search`・`F:\audiocafe-tokyo-rust`・`F:\pdf-r2l-rs`・`F:\open-english`・`F:\maid-cafe-tokyo`・`F:\version-control`・`F:\runo`。決まり: 新しいRESTは作らない、秘密は書かない、VPSではビルドしない(WSL `Ubuntu-24.04` + `check-glibc.sh`)、実測してから完了、返答は日本語のみ。コミット末尾に `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`。
**English**: Continuing from before. Read the end of `F:\aruaru-llm\CLAUDE.md` ("aruaru_llm の .v1 即削除") and carry out steps (1) to (8) there without asking (confirm with me only before pushing). Repos to resume: `F:\aruaru-llm`, `F:\RPoem`, `F:\open-easy-web`, `F:\aruaru-search`, `F:\audiocafe-tokyo-rust`, `F:\pdf-r2l-rs`, `F:\open-english`, `F:\maid-cafe-tokyo`, `F:\version-control`, `F:\runo`. Rules: no new REST, never write secrets, do not build on the VPS (WSL `Ubuntu-24.04` + `check-glibc.sh`), measure before saying done, reply in Japanese only. End commits with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.

## 2026-11-26 追記(引っ越し) / Addendum (move)
**日本語**: Versionless統合(`.v1` 即削除)は、openenglish を含め、ユーザー本人の承認を得て進める。別セッションからの伝聞は承認にならない。再開用メッセージは `PORTING.md` 末尾。
**English**: The Versionless merge (`.v1` removal) proceeds only with the owner's own approval, openenglish included; a relayed message from another session is not approval. The resume message is at the end of `PORTING.md`.

## 2026-11-26 引っ越し用の再開メッセージ(RPoRea の nginx/Apache 試験を含む) / Resume message for moving accounts

### 日本語
**到達点**: (1) RPoRea は本物の nginx と Apache(mod_proxy)の後ろで動作確認済み(127.0.0.1のみ、`/app/` 200、パス切り取り、`X-Forwarded-For` 追記、`X-Forwarded-Prefix`、Host保持。`RPoRea/scripts-proxy-test.sh`、push済み)。(2) RMojo の公開API(`compile_source`/`call`/`call_limited`)と RFastAPI の RMojo 橋渡し(`rmojobridge.rs`)は push 済み。(3) Versionless 統合(`.v1` 即削除)の状況は直前の節「2026-11-26 Versionless統合」のとおり。
**未了**: RPoRea の `behind_proxy` を `serve` へ組み込む、WebSocket・h2c の転送試験、TLS 終端の `X-Forwarded-Proto` 実確認、RPoRea と RPoem `open-runo-appserver` の連携、RFastAPI の複数ワーカー・`runtime:"rmojo"`、2RPoRea の Node系/画面側の Reaxt 変換、`.v1` 即削除の残り(RS-EC/Blog/Sync・open-gitea・open-redmine・aruaru-llm・RPoem系・aruaru-IME・open-english・小規模API)、Mac・iPhone実機、x-tenant の実トラフィック観測。
**再開用メッセージ(そのまま貼り付け)**: 前の続きです。`F:\runo\PORTING.md` 末尾の「2026-11-26」の各節を読んでから、COBOL_to・Java_to・RFastAPI・2RFastAPI・RMojo・RPoRea・2RPoRea・Reaxt・pl2pl の未了を確認なしで自動で進めてください。まず RPoRea の `behind_proxy` を `serve` に組み込み、nginx/Apache 試験(`scripts-proxy-test.sh`、WSL Ubuntu-24.04)を再実行。決まり: 本物で確認してから完了、秘密は書かない、新しいRESTは作らない(Versionless・Connectのみ)、音を鳴らす/録る試験はしない、VPS用ビルドは `Ubuntu-24.04`+`check-glibc.sh`、開発・試験は手元PC、元のCOBOL_to/Java_toの削除だけ確認、返答は日本語のみ。

### English
**Reached**: (1) RPoRea is verified behind real nginx and Apache (mod_proxy), bound to 127.0.0.1: `/app/` 200, path stripping, `X-Forwarded-For` appended, `X-Forwarded-Prefix` set, Host preserved (`RPoRea/scripts-proxy-test.sh`, pushed). (2) RMojo's public API (`compile_source`/`call`/`call_limited`) and RFastAPI's RMojo bridge (`rmojobridge.rs`) are pushed. (3) The Versionless merge (`.v1` removed at once) stands as in the previous section "2026-11-26 Versionless統合".
**Open**: wire RPoRea's `behind_proxy` into `serve`, WebSocket/h2c forwarding tests, a real `X-Forwarded-Proto` check behind TLS termination, linking RPoRea with RPoem's `open-runo-appserver`, RFastAPI multiple workers and `runtime:"rmojo"`, 2RPoRea Node-style and frontend conversion to Reaxt, the remaining `.v1` removals (RS-EC/Blog/Sync, open-gitea, open-redmine, aruaru-llm, RPoem family, aruaru-IME, open-english, small APIs), real Mac/iPhone devices, observing x-tenant with real traffic.
**Resume message (paste as is)**: Continuing from before. Read the "2026-11-26" sections at the end of `F:\runo\PORTING.md`, then keep working through the open items of COBOL_to, Java_to, RFastAPI, 2RFastAPI, RMojo, RPoRea, 2RPoRea, Reaxt and pl2pl without asking. Start by wiring RPoRea's `behind_proxy` into `serve` and re-running the nginx/Apache test (`scripts-proxy-test.sh`, WSL Ubuntu-24.04). Rules: verify on real systems before "done", never write secrets, no new REST (Versionless Connect only), no sound-playing/recording tests, VPS builds in `Ubuntu-24.04` plus `check-glibc.sh`, develop and test on the local PC, only deleting the original COBOL_to/Java_to needs confirmation, reply in Japanese only.

## 2026-11-26 運用の決まり(追記) / Operating rules (addendum)
**日本語**: (1) 変更を元に戻す(`git checkout`・`reset`)前に必ず `git diff` で中身を確認する(他セッションの未コミット編集を消さないため)。(2) 本番ログインの確認は管理者メールOTPで、1サービスずつ、確認用データは削除しログアウトする。`otp_qr` 等へ変えたら必ず `otp` へ戻す。(3) APIは版なし(Versionless)・Connectのみ、新しいRESTは作らない。
**English**: (1) Check `git diff` before reverting changes (`git checkout`, `reset`) so other sessions' uncommitted edits are not lost. (2) Production login checks use the admin e-mail OTP, one service at a time; delete test data and log out; restore `otp` after trying `otp_qr`. (3) APIs are Versionless and Connect only; no new REST.


## 2026-11-26 運用の決まり(引っ越し時の追記) / Operating rules for moves (addendum)
**日本語**: (1) 引っ越し・再開の前に、ログイン方式などの一時的な変更(例: `otp_qr`)が元に戻っているかを確認し、戻っていなければ戻す。(2) 再開メッセージは日本語と英語の両方を、`PORTING.md`末尾に貼り付けられる形で書き、`README.md`・`CLAUDE.md`(HANDOFF)からリンクする。(3) 未pushのコミットは再開メッセージに必ず書く。(4) OTP・秘密は書かず、入力もしない。
**English**: (1) Before a move or resume, check that temporary changes such as the login mode (for example `otp_qr`) were restored, and restore them if not. (2) Write resume messages in both Japanese and English at the end of `PORTING.md` in paste-ready form, and link them from `README.md` and `CLAUDE.md` (HANDOFF). (3) Always list unpushed commits in the resume message. (4) Never write or enter OTP codes or secrets.


## 2026-11-26 x-tenant・呼び出し側の記録と open-gitea ListRepos の判断 / x-tenant records and the open-gitea ListRepos verdict
**日本語**: open-koumuten(`fbc0487`)・sftp-git(`aa38af1`)・open-cg-cad(`17d6eda`、本番反映)・aruaru-jobs の訂正・サイト別計上の確認・未確認事項の詳細は `API-REST-REMAINING-20261106.md` の「2026-11-18 旧`/v1/generate`呼び出し側の修正」節(`7c89380`)。同じ内容を各リポジトリ(open-koumuten `1b2d059`・sftp-git `c81f9e9`・open-cg-cad `718e9da`・aruaru-llm `307daad`)の README/CLAUDE/PORTING に日英で追記した。**open-gitea**: 版なし `ListRepos` が認証なしで200を返すのは**仕様**(未ログインは public かグループトークン一致のリポジトリだけ返す)。本番で認証なしは61件中 `[]` を実測、コード変更なし(記録 `4c2faf4`)。
**English**: Details of open-koumuten (`fbc0487`), sftp-git (`aa38af1`), open-cg-cad (`17d6eda`, deployed), the aruaru-jobs correction, per-site counting and open items are in `API-REST-REMAINING-20261106.md` (`7c89380`); the same was added in Japanese and English to each repository's README/CLAUDE/PORTING (open-koumuten `1b2d059`, sftp-git `c81f9e9`, open-cg-cad `718e9da`, aruaru-llm `307daad`). **open-gitea**: versionless `ListRepos` answering 200 without auth is **by design** (unauthenticated callers only get public or group-token repositories); production returns `[]` of 61 without auth; no code change (record `4c2faf4`).

## 2026-11-26 リミット前のチェックポイント(相互変換・並行セッション) / Checkpoint before the limit

### 日本語
**完了(push済み・実測済み)**
- COBOL_to `c8f2587`: Java出力がファイル入出力・SORT/MERGE・SQL(`setSqlHandler`)・範囲つきINSPECTに対応。対象19本がPython出力と一致(miscはPython側が例外で比較不可)。生成サーバーはcurlで200/404/400/405。cargo test 26件。
- RMojo `63d4e4b`: COBOL→Mojoで20本中12本が実Mojo 1.2でPythonと一致。sql1〜7とmiscは作業中。
- 2RFastAPI `f2336a1`・`beea23a`: Laravel→RFastAPI。コントローラー・prefix/name/middleware/controllerグループ・resource・Request・Eloquent(SQLAlchemy Core)・Blade(Jinja2)。middlewareは実装を入れるまで既定で501。テスト17件、uvicorn+curlで実測。未対応=validate()・リレーション/更新/削除・DB::・Bladeコンポーネント。
- pl2pl c2rust `157ae23`: int/double昇格・配列引数・2次元配列・構造体・ポインター出力引数。gcc/rustcで出力一致、テスト60件。ポインター変数・malloc・文字列・マクロ・ファイル・標準関数は作業中。
- pl2pl c2f・C↔C++・Rust→C/Fortran: `93d1467`(別セッション)。
- x-tenant記録: runo `68d962f` ほか各リポジトリ。open-giteaの認証なし`ListRepos`は仕様と判断。
- version-control通知: VPSのRUNOクローン最新化、open-easy-webのcookie/url脆弱性修正 `302c824`・本番反映(記録 `ddaab03`)。VPSのopen-easy-web-appクローン2つは未コミット変更ありで未着手。
- Rust化の一覧: `RUSTIFY-INVENTORY.md`(`bb812d3`、102リポジトリ)。実際のRust化はaudiocafe-tokyo-phpから着手中。

**進行中のセッション**: `.v1`即削除の残り、RPoRea(behind_proxyのserve組み込み・WebSocket/h2c・X-Forwarded-Proto)、Rust化。
**所有者の操作が要る**: RS-BlogのQRログイン・open-giteaの管理操作(メールOTP)、RS-Syncの実同期(トークン)、`F:\_wt-*`・`F:\_work_*`・`F:\_restdeploy`の削除。

**再開用メッセージ**: 前の続きです。`F:\runo\PORTING.md`末尾「2026-11-26 リミット前のチェックポイント」を読み、未了(RMojoのsql1〜7・misc、pl2pl c2rustのポインター/文字列等、2RFastAPIのvalidate/リレーション、`.v1`即削除、RPoRea、Rust化)を確認なしで進めてください。区切りごとにREADME/CLAUDE/PORTING/POLICYを日英で更新してpush。決まり: 実測してから完了、秘密は書かない、新RESTなし、返答は日本語のみ。

### English
**Done (pushed and measured)**
- COBOL_to `c8f2587`: Java output supports file I/O, SORT/MERGE, SQL (`setSqlHandler`) and INSPECT with AFTER/BEFORE; 19 samples match Python (misc cannot be compared, Python itself throws). The generated server answers 200/404/400/405 via curl; 26 tests pass.
- RMojo `63d4e4b`: COBOL to Mojo, 12 of 20 samples match Python on real Mojo 1.2; sql1-7 and misc in progress.
- 2RFastAPI `f2336a1`, `beea23a`: Laravel to RFastAPI with controllers, prefix/name/middleware/controller groups, resource, Request, Eloquent (SQLAlchemy Core) and Blade (Jinja2). Middleware routes return 501 until implemented. 17 tests, measured with uvicorn and curl. Not yet: validate(), relations/update/delete, DB::, Blade components.
- pl2pl c2rust `157ae23`: int/double promotion, array params, 2D arrays, structs, pointer out-params; output matches gcc vs rustc; 60 tests. Pointer variables, malloc, strings, macros, files and std functions in progress.
- pl2pl c2f, C<->C++, Rust->C/Fortran: `93d1467` (separate session).
- x-tenant records: runo `68d962f` and each repo; open-gitea's unauthenticated `ListRepos` judged as by design.
- version-control notices: VPS RUNO clone updated; open-easy-web cookie/url fix `302c824` deployed (record `ddaab03`). Two VPS open-easy-web-app clones have uncommitted changes and were left alone.
- Rustify inventory: `RUSTIFY-INVENTORY.md` (`bb812d3`, 102 repos); actual porting started with audiocafe-tokyo-php.

**Sessions in progress**: remaining `.v1` removal, RPoRea (behind_proxy in serve, WebSocket/h2c, X-Forwarded-Proto), Rustify.
**Needs the owner**: RS-Blog QR login and open-gitea admin flow (e-mail OTP), RS-Sync real sync (token), deleting `F:\_wt-*`, `F:\_work_*`, `F:\_restdeploy`.

**Resume message**: Continuing from before. Read "2026-11-26 リミット前のチェックポイント" at the end of `F:\runo\PORTING.md`, then keep working through the open items (RMojo sql1-7 and misc, pl2pl c2rust pointers/strings, 2RFastAPI validate/relations, `.v1` removal, RPoRea, Rustify) without asking. Update README/CLAUDE/PORTING/POLICY in Japanese and English at each milestone and push. Rules: measure before saying done, never write secrets, no new REST, reply in Japanese only.

## 2026-11-26 Rust化の再開用メモ / Rustify resume memo
**日本語**: 到達点=一覧 `runo/RUSTIFY-INVENTORY.md`(102リポジトリ)作成、audiocafe.tokyo の多言語ページ51本を Rust へ移植し本番切替(audiocafe-tokyo-rust `be24174`、PHP版とバイト一致、PHPへのアクセス0)。未了=audiocafe.tokyo のトップ `/index.php`(8,382行)・残り全部を受ける経路(4401)・`aruaru/cron.php`・`aruaru-lady/cron.php`、その後は一覧の優先2以降(old.aon.tokyo・aruaru-db-archive の稼働確認、ネットワークに出る Python)。PHPサービスは移植が済むまで止めない。
**再開用メッセージ(そのまま貼り付け)**: 前の続きです。`F:\runo\RUSTIFY-INVENTORY.md` と audiocafe-tokyo-rust の PORTING.md 末尾を読んでから、残りの PHP(トップ `/index.php`・4401 の残り経路・2つの cron.php)を Rust へ移し、PHP版と同じ出力を実測してから本番を切り替え(バックアップ付き、`vps-build.sh`+`check-glibc.sh`)、確認なしで一覧の次へ進んでください。決まり: 本物で確認してから完了、秘密は書かない、新しいRESTは作らない、返答は日本語のみ。
**English**: Reached: the inventory `runo/RUSTIFY-INVENTORY.md` (102 repos); 51 audiocafe.tokyo multilingual pages ported to Rust and switched in production (audiocafe-tokyo-rust `be24174`, byte-identical, no PHP hits). Open: the top `/index.php`, the catch-all route (4401), `aruaru/cron.php` and `aruaru-lady/cron.php`, then inventory priority 2 onward. Keep the PHP services running until ported. Resume: read the inventory and the end of audiocafe-tokyo-rust's PORTING.md, port the remaining PHP, verify identical output, switch production with backups, and continue down the list without asking.

## 完成まで作り切る方針 / Finish everything policy (2026-11-27)
**日本語**: 全リポジトリで、**未確認は自動で確認し、未実施は実施し、未了は完成させる**(確認を求めず進める)。使用頻度が低いと判断される機能や、**1から作り直す大規模開発になる内容でも、やめずに最後まで開発・TEST・DEBUGする**(別の方式で済ませない、後回しにしない)。進め方: 調査(英語・日本語の検索とGitHub) → 設計 → 実装 → 実機/実データで確認 → 失敗は原因を直して再試験 → README・CLAUDE・PORTING・POLICY を日英で更新 → push。「できた」と書くのは実測した範囲だけ、確認できなかった所は「未確認」と正直に書く。例外(確認を取る): 元に戻せない削除、秘密の公開、所有者の認証・決済・実機操作が要るもの、利用者のシステム設定の変更。
**English**: In every repository, **verify what is unverified, do what is not yet done, and finish what is unfinished** automatically, without asking. Even features that look rarely used, or work that means **a large rewrite from scratch, are developed, tested and debugged to the end** (no substituting another approach, no postponing). Method: research (English and Japanese search plus GitHub) -> design -> implement -> verify on real devices or data -> fix causes and retest on failure -> update README, CLAUDE, PORTING and POLICY in Japanese and English -> push. Write "done" only for what was measured, and say "unverified" honestly for the rest. Exceptions that still need confirmation: irreversible deletions, publishing secrets, anything needing the owner's authentication, payment or real-device actions, and changes to the user's system settings.

## Versionless API の方針 / Versionless API policy (2026-11-25)
**日本語**: このリポジトリのAPIは **Versionless**(URL・パッケージ名に `v1` 等を付けず、互換性を壊さず足すだけで進化させる)。欄は足すだけ・足す欄は省略可能・知らない欄は無視・名前変更は新名を足して旧を非推奨に(期限は既定で6か月以上、使用0を確認してから削除)・enumは未知の値を許容・安全上の緊急修正は例外。既存の `.v1` は呼び出し側を壊さないよう当面残し、版なしの別名を追加して段階的に畳む。詳細・出典は [`runo/API-POLICY.md`](https://github.com/aon-co-jp/runo/blob/main/API-POLICY.md) 末尾。適用はこれから順に行う。
**English**: This repository's APIs are **Versionless**: no `v1` in URLs or package names; evolve by adding only, without breaking compatibility. Only add fields, new fields are optional, ignore unknown fields, rename by adding the new name and deprecating the old (default deadline 6 months or more, remove only after confirming zero use), tolerate unknown enum values, emergency security fixes are the exception. Existing `.v1` names stay for now so callers do not break; a versionless alias is added and `.v1` is retired in stages. Details and sources: the end of [`runo/API-POLICY.md`](https://github.com/aon-co-jp/runo/blob/main/API-POLICY.md). Rollout is step by step.

## API 方針: REST 全廃・gRPC / Connect へ
**日本語**: このリポジトリでは **REST API を新規に作らない**。ブラウザ・`curl` から呼ぶ API は **Connect の単純呼び出し**(`POST /<パッケージ>.<Service>/<Method>`、`content-type: application/json`)、サービス間は **gRPC / gRPC-web**。GraphQL は読み取り専用。既存の REST は触るときに移し、移したら旧経路は消す。JSON は RJSON(`from_str_secure` / `parse_secure`)で読む。例外は相手の規格が形を決めるもの(ACME、OAuth/OIDC のコールバック、第三者の Webhook、ヘルスチェック、静的ファイル、OTLP)のみ。迷ったら Connect。正本は [`runo/API-POLICY.md`](https://github.com/aon-co-jp/runo/blob/main/API-POLICY.md)。
**English**: This repository **does not add new REST APIs**. APIs called from browsers or `curl` use **Connect unary calls** (`POST /<package>.<Service>/<Method>`, `content-type: application/json`); service-to-service calls use **gRPC / gRPC-web**. GraphQL is read-only. Existing REST is migrated when touched and the old route is removed. Read JSON with RJSON (`from_str_secure` / `parse_secure`). Exceptions are only shapes dictated by someone else's standard (ACME, OAuth/OIDC callbacks, third-party webhooks, health checks, static files, OTLP). When in doubt, use Connect. Source of truth: the link above.

## 2026-11-29 12:50 VPS不通の状況 / VPS outage status
**日本語**: VPS(160.251.237.162)は SSH が banner exchange でタイムアウトし、公開サイトも応答しません。ConoHa のコンソールでの確認(再起動)待ちです。1分ごとのジョブがつながり次第、停止中サービスを再開して応答を実測します。pl2pl は 677bb3f(cargo test 72件成功)です。
**English**: The VPS (160.251.237.162) times out at SSH banner exchange and the public sites do not respond. Waiting for a check (reboot) on the ConoHa console. A per-minute job will restart stopped services and measure responses as soon as it connects. pl2pl is at 677bb3f (72 cargo tests pass).

- **2026-11-29 13:01 追記 / Update**: 所有者の再起動後、12:55 に一度SSH接続(起動0分)できたが約1分後に再び無応答。起動直後に何か(aruaru-llmのモデル読み込み等によるメモリ枯渇の疑い、未確認)でOSごと固まる。次の再起動直後に `free -m`・RSS上位・前回起動のOOMを記録し、原因サービスを止めてから他を再開する。*After the owner's reboot SSH worked once at 12:55 (uptime 0 min) and hung again about a minute later; something at boot (suspected memory exhaustion, e.g. aruaru-llm model load; unconfirmed) freezes the OS. On the next reboot, capture `free -m`, top RSS and last boot's OOM, stop the culprit, then restart the rest.*

## 2026-11-29 VPSの自動復旧のシステム化 / Automated VPS recovery
**日本語**: `tools/vps-recover.sh`(手元は `bash tools/vps-recover.sh conoha`)は、つながるまで再試行し、(1) `aruaru-llm*`・`translate-worker*` を停止、(2) **open-web-server を最初に起動**、(3) 有効なのに止まっているサービス(HP・各WEBサイト)を順に起動、(4) 主要ドメインの応答を測る。GitHub Actions `vps-recover`(毎時17分・47分と手動)は easy-web.tokyo が200以外のときだけ同じ手順を実行する。**必要な設定(所有者)**: リポジトリのシークレット `VPS_SSH_KEY`(VPSへ入れる専用の秘密鍵)と `VPS_HOST`。未設定だと明示的なエラーで止まる。VPSが起動直後に固まる間は、ConoHaでの再起動が先に要る(Actionsは再起動できない)。
**English**: `tools/vps-recover.sh` (locally `bash tools/vps-recover.sh conoha`) retries until it connects, then (1) stops `aruaru-llm*` and `translate-worker*`, (2) **starts open-web-server first**, (3) starts enabled-but-stopped services (homepage and web sites), and (4) measures the main domains. The GitHub Actions workflow `vps-recover` (hourly at :17 and :47, plus manual) runs the same steps only when easy-web.tokyo is not 200. **Setup (owner)**: repository secrets `VPS_SSH_KEY` (a dedicated private key for the VPS) and `VPS_HOST`; without them it stops with a clear error. While the VPS hangs right after boot, a reboot from ConoHa is needed first (Actions cannot reboot it).
- **2026-11-29 順番の変更 / Order change**: 復旧は **open-easy-web を最初に**、次に open-web-server、その後に HP・各WEBサイトの順に変更(`tools/vps-recover.sh`)。*Recovery now starts **open-easy-web first**, then open-web-server, then the homepage and web sites.*

## 2026-11-29 13:10 VPS復帰 / VPS back
**日本語**: 所有者の再起動後、`tools/vps-recover.sh` で **open-easy-web → open-web-server** の順に起動し、easy-web.tokyo・aruaru.tokyo・audiocafe.tokyo・maid-cafe.tokyo・realdata.pro・easy-web.tokyo/open-media/ が200(aon.tokyoの404は仕様)。**重要な発見**: 起動後のVPSは **メモリ952MB・2コア**で、以前の記録(4コア・約3.6GB)より小さい。固まった原因はこの縮小によるメモリ不足の可能性が高い(プラン変更の有無は所有者が要確認)。AI系(`aruaru-llm*`・`translate-worker*`)は停止したまま。nginx は従来どおり停止が正(スクリプトの起動対象から除外した)。未確認: rs-sync.easy-web.tokyo/healthz が応答なし、他サービスの全数確認。
**English**: After the owner's reboot, `tools/vps-recover.sh` started **open-easy-web, then open-web-server**; easy-web.tokyo, aruaru.tokyo, audiocafe.tokyo, maid-cafe.tokyo, realdata.pro and easy-web.tokyo/open-media/ return 200 (aon.tokyo 404 is by design). **Key finding**: the VPS now has **952 MB RAM and 2 cores**, smaller than recorded before (4 cores, about 3.6 GB); memory shortage from this is the likely cause of the hangs (the owner should check whether the plan changed). AI services (`aruaru-llm*`, `translate-worker*`) stay stopped. nginx stays stopped as before (now excluded by the script). Unverified: rs-sync.easy-web.tokyo/healthz does not answer; not every service checked.

## 2026-11-29 13:31 AIサービスの再開(メモリに合わせて) / AI service back, sized to memory
**日本語**: 13:27 の再起動後、VPSは **メモリ1.7GB・3コア**(12:55〜13:27 は952MB・2コア)。全WEBサイトは `tools/vps-recover.sh` で自動復帰(easy-web・aruaru・audiocafe・maid-cafe 200)。aruaru-llm は、この機械に入る **GPT-2(124M、導入済み)** で再開した。新しいダウンロードは不要と判断した(カタログ最小の Qwen2.5-0.5B は展開後にメモリへ入らない)。設定 `/etc/systemd/system/aruaru-llm.service.d/50-lowmem.conf`: `ARUARU_LLM_AUTO_MODEL=0`(起動時の自動導入で溢れるのを防ぐ)、whisper は small→base、`MemoryMax=1000M`(溢れてもOSでなくサービスだけが止まる)、`MemoryHigh=infinity`(750Mでは減速で待ち受けに至らなかった)。実測: 待ち受け開始まで約2.5分、`Generate` 8語が200・3.4秒、サービス使用量約770MB、空き約530MB。**未了**: 翻訳ワーカー(M2M100 418M、約0.5GB)は空きが足りないため停止のまま。メモリを増やすか、aruaru-llm と時間を分けて動かす方式が要る。
**English**: After the 13:27 reboot the VPS has **1.7 GB RAM and 3 cores** (952 MB / 2 cores from 12:55 to 13:27). All web sites came back automatically through `tools/vps-recover.sh` (easy-web, aruaru, audiocafe, maid-cafe return 200). aruaru-llm runs again on **GPT-2 (124M, already installed)**, which fits this machine; no new download was needed (the smallest catalog model, Qwen2.5-0.5B, does not fit once expanded). Drop-in `50-lowmem.conf` settings:
- `ARUARU_LLM_AUTO_MODEL=0`: no auto-install at boot.
- whisper changed from small to base.
- `MemoryMax=1000M`: only the service dies, not the OS.
- `MemoryHigh=infinity`: 750M throttled the service so much that it never reached listening.

Measured: about 2.5 min until listening; an 8-token `Generate` returns 200 in 3.4 s; the service uses about 770 MB and about 530 MB stays free. **Open**: the translation worker (M2M100 418M, about 0.5 GB) stays stopped for lack of memory. It needs more RAM, or it must run at different times from aruaru-llm.
- **2026-11-29 13:33 翻訳ワーカーの試運転 / Translation worker trial**: `aruaru-translate` を `MemoryMax=600M`(一時設定、再起動で消える)で起動し、`Llm/Translate` の実測は ja→en「It is very good weather today.」(初回8.8秒)、en→ja「メイドカフェへようこそ。」(2.2秒)。WEBサイトは4つとも200(0.19〜0.27秒)。ただし空きメモリ約170MB・スワップ1.5GB使用と余裕がなく、長時間の安定性は未確認。*Started `aruaru-translate` with `MemoryMax=600M` (runtime only, lost on reboot). `Llm/Translate` measured ja-to-en "It is very good weather today." (8.8 s first call) and en-to-ja (2.2 s). All four web sites return 200 (0.19 to 0.27 s). Free memory is only about 170 MB with 1.5 GB swap in use, so long-run stability is unverified.*

## 2026-11-29 13:40 現状のまとめ / Current status
**日本語**
- VPS(メモリ1.7GB・3コア)は 13:27 の再起動のあと、`tools/vps-recover.sh` で自動復帰した(open-easy-web → open-web-server → 各サイト)。easy-web.tokyo・aruaru.tokyo・audiocafe.tokyo・maid-cafe.tokyo は 200。
- aruaru-llm は導入済みの GPT-2 で再開した。設定は `50-lowmem.conf`(`MemoryMax=1000M`、自動導入オフ、whisper は base)。`Generate` は 200・3.4秒。
- 翻訳ワーカーは試運転中。上限 600M は一時設定で、再起動すると消える。ja↔en の翻訳は成功した。空きメモリは約170MB、スワップは1.5GB使用。15:30 まで10分ごとに監視し、危なければ止める。
- 復旧スクリプトと GitHub Actions `vps-recover` を用意した。Actions を使うには、シークレット `VPS_SSH_KEY`・`VPS_HOST` を所有者が設定する必要がある。
- 未了: 翻訳ワーカーの長時間の安定性、上限の恒久化(drop-in)。pl2pl は別セッションが担当(最新は 677bb3f)。

**English**
- The VPS (1.7 GB RAM, 3 cores) came back automatically after the 13:27 reboot via `tools/vps-recover.sh` (open-easy-web, then open-web-server, then the sites). easy-web.tokyo, aruaru.tokyo, audiocafe.tokyo and maid-cafe.tokyo return 200.
- aruaru-llm runs again on the installed GPT-2, configured by `50-lowmem.conf` (`MemoryMax=1000M`, auto-install off, whisper base). `Generate` returns 200 in 3.4 s.
- The translation worker is on trial. Its 600M cap is runtime only and is lost on reboot. ja<->en translation works. About 170 MB is free, with 1.5 GB of swap in use. It is monitored every 10 minutes until 15:30 and stopped if it gets risky.
- A recovery script and the GitHub Actions workflow `vps-recover` are in place. The workflow needs the owner to set the secrets `VPS_SSH_KEY` and `VPS_HOST`.
- Open: long-run stability of the translation worker, making its cap permanent (drop-in). pl2pl is handled by another session (latest 677bb3f).

## 2026-11-29 13:37 AIサービスの自動見張り(ai-watchdog) / Automatic AI watchdog
**日本語**: VPS上で systemd タイマー `ai-watchdog.timer`(起動3分後から1分ごと)が `/usr/local/bin/vps-ai-watchdog.sh`(正本は `runo/tools/vps-ai-watchdog.sh`・`ai-watchdog.service`・`ai-watchdog.timer`)を実行する。使えるメモリが80MB未満、負荷6超、4サイトのどれかが200以外のとき、まず `aruaru-translate` を止める。止めてもメモリが足りなければ `aruaru-llm` を止める。結果はジャーナル(`journalctl -t ai-watchdog`)に記録する。わざと条件を満たして試し、翻訳ワーカーが止まって記録が残ることを実測した(その後に再起動)。翻訳ワーカーの上限 `MemoryMax=600M` は drop-in `50-lowmem.conf` で恒久化した。通知(メール等)は未実装で、記録はジャーナルのみ。
**English**: On the VPS, the systemd timer `ai-watchdog.timer` (every minute, starting 3 minutes after boot) runs `/usr/local/bin/vps-ai-watchdog.sh` (sources: `runo/tools/vps-ai-watchdog.sh`, `ai-watchdog.service`, `ai-watchdog.timer`). When available memory drops below 80 MB, the load exceeds 6, or any of the four sites does not return 200, it first stops `aruaru-translate`. If memory is still short after that, it stops `aruaru-llm`. Results are logged to the journal (`journalctl -t ai-watchdog`). A forced trigger was tested: the worker stopped and the log line appeared, and the worker was restarted afterwards. The worker's `MemoryMax=600M` is now permanent through the drop-in `50-lowmem.conf`. No notification (mail etc.) yet; the journal is the only record.
- **2026-11-29 13:45 メール通知 / Mail notice**: ai-watchdog がAIサービスを止めたとき、所有者のアドレスへメールで知らせるようにした(SMTPは既存のLolipop、設定は VPS の `/etc/ai-watchdog.env`、権限600、宛先と秘密はリポジトリに入れない)。わざと条件を満たした試験で「mail sent」を記録(受信は所有者が確認)。*When ai-watchdog stops an AI service it now e-mails the owner (existing Lolipop SMTP; settings in `/etc/ai-watchdog.env` on the VPS, mode 600; the address and secret are not in the repo). A forced trigger logged "mail sent" (the owner confirms receipt).*
- **2026-11-29 未了: SMTPの切り替え / Open: SMTP switch**: 所有者がLolipopをやめて別の会社へ移るため、Lolipop SMTP(差出人 info@aon.co.jp)を使う設定は後日まとめて切り替える。対象: VPS の `/etc/ai-watchdog.env`、`rs-blog`・`rs-ec` の `20-smtp.conf`、open-easy-web など同じSMTPを使うもの。新しい会社の設定が決まるまで変更しない。*The owner is leaving Lolipop for another provider, so everything using the Lolipop SMTP (sender info@aon.co.jp) will be switched later: `/etc/ai-watchdog.env` on the VPS, the `20-smtp.conf` of `rs-blog` and `rs-ec`, open-easy-web and anything else on the same SMTP. No change until the new provider's settings are decided.*
- **2026-11-29 15:33 翻訳ワーカー試運転の結果 / Translation worker trial result**: 13:43〜15:23 の10分ごとの監視(11回)で異常0。aruaru-llm・aruaru-translate・open-web-server・open-easy-web は常に稼働、再起動0回、4サイトは常に200、使えるメモリは373〜493MB、負荷は0付近。ai-watchdog の停止記録は通知試験の1回だけ。翻訳ワーカーは稼働を続ける。*Ten-minute monitoring from 13:43 to 15:23 (11 checks) found no problem: the four services stayed active with 0 restarts, all four sites returned 200, available memory was 373 to 493 MB and load near 0. The only ai-watchdog stop was the mail test. The translation worker stays on.*

- **2026-11-30 引っ越し用 / Move**: 親+子セッション全部の再開メッセージは [PORTING.md](PORTING.md) 末尾(日英)。*Resume message for the parent and all child sessions is at the end of PORTING.md (JA/EN).*

## 2026-12-02 現状と完成予定 / Status and planned work (JA/EN)
**日本語(現状・実測済み)**
- pl2pl f2rust `dca94aa`: module の配列・文字列変数、配列初期値リスト(`(/ /)`・`[ ]`)、`reshape` 2次元、`data a /3*0/` の繰り返し、module 文字列配列に対応。`f10.sh` で f1〜f33 の33本が gfortran と出力一致、cargo test 95件成功。VPS の pl2pl 2か所も `dca94aa`。wp-text(罫線・ruby・字下げ・外字)は `14a6bf1`。
- 2RPoRea `b90e7cf`: Express の `res.cookie`・`res.type`・`res.clearCookie`・`req.params`/`req.query` を含む動的 `res.redirect` を Reaxt へ変換(生成物を実ビルドして curl で確認、pytest 118件成功)。Reaxt `2d45199`: 2xx 状態・3xx 転送・ヘッダー・content_type(許可リスト)。
- RFastAPI `33ba496`: rmojo の `limits.ms`(504)・body・複数ワーカー・`limits.mem_mb`(超過で 507)。
- version-control `ef6320a`: VPS クローンの ff 同期。GitHub のシークレット `VPS_SSH_KEY`・`VPS_HOST` を runo と version-control に登録し、`vps-sync-clones`(dry-run)と `vps-recover` が Actions で成功(手動扱い14件は未コミットの変更ありで触らない)。
**完成予定(未了)**: f2rust=実行時サイズ配列の初期値・3次元以上の reshape・2次元の `(/ /)`。2RPoRea=署名付き cookie・式を含む redirect・Nest `@Redirect`。RFastAPI=メモリ上限の先回り停止(RMojo 側の改修)・Windows ネイティブの実測。c2rust=1行形式の関数(未解決)。N88 実ファイル照合(実ファイルなし)。MANUAL 14クローンの扱い。open-easy-web の curve25519-dalek 本番入れ替え(VPS クローンに未コミット変更)。aruaru-IME windows 0.101。Mac・iPhone 実機。
**再開用メッセージ(貼り付け用)**: 前の続きです。`F:\runo\PORTING.md` 末尾「2026-12-02 現状と完成予定」を読み、上の未了を確認なしで進めてください。決まり: 実測してから完了(コミット・テスト・出力一致を自分で確認)、秘密は書かない(`F:\conoha-vps.pem` はコミット禁止)、新RESTなし、`.tmp-*` は add しない、日英で4文書更新・push・VPS ff、返答は日本語のみ。

**English (status, measured)**
- pl2pl f2rust `dca94aa`: module array and string variables, array initializer lists, 2-D `reshape`, `data a /3*0/` repeats and module string arrays. `f10.sh` shows f1 to f33 (33 samples) matching gfortran; 95 cargo tests pass; both VPS pl2pl clones are at `dca94aa`. wp-text (ruled lines, ruby, indent, gaiji) is at `14a6bf1`.
- 2RPoRea `b90e7cf`: Express `res.cookie`, `res.type`, `res.clearCookie` and dynamic `res.redirect` with `req.params`/`req.query` convert to Reaxt (generated code built and checked with curl; 118 pytest pass). Reaxt `2d45199`: 2xx status, 3xx redirects, headers, allow-listed content_type.
- RFastAPI `33ba496`: rmojo `limits.ms` (504), body, multi-worker pool and `limits.mem_mb` (507 over the cap).
- version-control `ef6320a`: ff-only sync of VPS clones. The GitHub secrets `VPS_SSH_KEY` and `VPS_HOST` are set in runo and version-control; `vps-sync-clones` (dry-run) and `vps-recover` succeeded in Actions (14 clones with uncommitted changes are left alone as MANUAL).
**Planned (open)**: f2rust: initializers for runtime-sized arrays, reshape of 3 or more dimensions, 2-D `(/ /)`. 2RPoRea: signed cookies, expression redirects, Nest `@Redirect`. RFastAPI: pre-emptive memory stop (needs RMojo changes) and native Windows measurement. c2rust: one-line functions (unresolved). N88 real-file check (no real files). Handling of the 14 MANUAL clones. open-easy-web curve25519-dalek production swap (VPS clone dirty). aruaru-IME windows 0.101. Real Mac/iPhone devices.
**Resume message (paste as is)**: Continuing from before. Read "2026-12-02 現状と完成予定" at the end of `F:\runo\PORTING.md`, then keep working through the open items above without asking. Rules: verify by measurement before saying done (check commits, tests and output matches yourself), never write secrets (never commit `F:\conoha-vps.pem`), no new REST, never `git add` `.tmp-*`, update the four docs in Japanese and English, push and fast-forward the VPS, reply in Japanese only.

## 2026-12-02 追記(夕) / Evening update
**日本語**: pl2pl `b8dd8fa`(f2rust 3次元 reshape、f1〜f55 の55本が gfortran と一致)・`b6ed817`(c2rust 可変長引数、gcc と一致)、2RPoRea `74b52d0`(Nest `@Body() dto.field`)を反映。VPS の pl2pl 2か所は `b6ed817`、2RPoRea は VPS にクローン無し。詳細は PORTING.md 末尾。
**English**: pl2pl `b8dd8fa` (f2rust 3-D reshape; all 55 samples match gfortran) and `b6ed817` (c2rust variadics, matching gcc), plus 2RPoRea `74b52d0` (Nest `@Body() dto.field`). Both VPS pl2pl clones are at `b6ed817`; 2RPoRea has no VPS clone. Details at the end of PORTING.md.

## 2026-12-03 aruaru-db: 依存の脆弱性対応と再開メッセージ / dependency fixes and resume message
**日本語**: aruaru-db `ab0b0dd`・`c72404d` で russh 0.65.4、rustls、JDBC 42.7.12、MongoDB ドライバー 3.x(呼び出し4か所を書き直し)、vite 6.4 に更新。S3 試験の環境変数の取り合いを直列化。WSL の `cargo test --workspace` は289件成功。admin と web 版の画面はビルド成功。**未確認・未了**: 実際の MongoDB・SFTP サーバーとの接続、Java コネクタのビルド(mvn なし)、デスクトップ版(win)のビルドは更新前(`849f082`)も同じ `vite-plugin-pwa` のエラーで失敗し、`tsc` の型エラーもある。SFTP はサーバーの鍵を確かめず全部受け入れる(以前からの制限)。通知一覧の再走査は未反映。本番の入れ替えなし(VPS の `/root/repository/aruaru-db` は未コミットの `Cargo.lock` があるため触っていない)。
**English**: aruaru-db `ab0b0dd` and `c72404d` update russh to 0.65.4, rustls, JDBC to 42.7.12, the MongoDB driver to 3.x (four call sites rewritten) and vite to 6.4, and serialize S3 tests that share environment variables. `cargo test --workspace` on WSL: 289 pass. The admin and web UIs build. **Unverified / open**: real MongoDB and SFTP servers; the Java connector build (no mvn); the desktop (win) UI build fails with the same `vite-plugin-pwa` error as before the update (`849f082`) and has `tsc` type errors. SFTP still accepts any host key (existing limitation). The alert list has not been rescanned yet. No production swap (the VPS clone has an uncommitted `Cargo.lock` and was left alone).
**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、(1) aruaru-db の通知が閉じたか確認、(2) 残りの脆弱性通知(open-aruaru・open-kagaku・world-lab・open-koumuten・RS-Red・RS-Ops ほか)、(3) aruaru-db デスクトップ版のビルド失敗、の順に確認なしで進めてください。決まり: 実測してから完了、秘密は書かない、新しいRESTは作らない、返答は日本語のみ。 / Continuing: read the end of `F:\runo\PORTING.md`, then (1) confirm the aruaru-db alerts closed, (2) fix the remaining alerts, (3) fix the aruaru-db desktop build, without asking. Verify before claiming done; no secrets; no new REST; reply in Japanese.

## 2026-12-03 aruaru-db: 残りの修正の完了・停止時点の再開メッセージ / remaining fixes and resume message at stop

**日本語**
- デスクトップ版(win)の画面ビルドを修正(`517823f`): 原因はダイアログ部品の代わり(stub)と React の型の指定が無かったこと。`tsc -b && vite build` が成功し、ブラウザで画面表示を確認(サーバー未起動のため「接続できません」表示)。インストーラーの作成は未実行。
- 依存の更新(`2e6bdea`): datafusion 56、arrow・parquet 60、mysql_async 0.37、cookie 0.18.3。lock から thrift が消え、lru は 0.18.5。WSL の `cargo test --workspace` は289件成功。
- 通知: 64件から3件へ(記録時点)。`thrift`・`lru` の2件は lock 上は解消済みで、GitHub の再走査待ちとみられる(未確認)。`glib`(`admin/src-tauri`)は GTK3 系の部品が古い版に固定しているため残る。
- 未確認: 実際の MongoDB・MySQL・SFTP サーバーとの接続、実データの parquet・分析クエリ、Java コネクタのビルド、Tauri 版 `admin` の本体ビルド(cookie 更新後)。SFTP バックアップはサーバーの鍵を確かめず受け入れる(以前からの制限)。
- 本番のプログラムは入れ替えていない。VPS の `/root/repository/aruaru-db` は未コミットの `Cargo.lock` があるため触っていない。

**English**
- Fixed the desktop (win) UI build (`517823f`): the dialog stub alias and React type paths were missing. `tsc -b && vite build` passes and the page renders in a browser ("cannot connect" because no server ran). No installer was built.
- Dependency updates (`2e6bdea`): datafusion 56, arrow and parquet 60, mysql_async 0.37, cookie 0.18.3. thrift is gone from the lockfile and lru is 0.18.5. `cargo test --workspace` on WSL: 289 pass.
- Alerts: from 64 down to 3 at the time of writing. `thrift` and `lru` are resolved in the lockfile and are presumably waiting for a GitHub rescan (unverified). `glib` in `admin/src-tauri` remains because the GTK3 stack pins the old version.
- Unverified: real MongoDB, MySQL and SFTP servers, real-data parquet and analytical queries, the Java connector build, and the Tauri `admin` build after the cookie update. SFTP backup still accepts any host key (existing limitation).
- No production binaries were swapped. The VPS clone `/root/repository/aruaru-db` has an uncommitted `Cargo.lock` and was left alone.

**再開メッセージ(別アカウントでそのまま貼り付け)**
前の続きです。`F:\runo\PORTING.md` の末尾「2026-12-03 aruaru-db: 残りの修正の完了」を読んでください。繰り返し作業は 2026-12-03 に停止しました。残りは (1) aruaru-db の通知の再確認、(2) 他リポジトリの脆弱性通知(open-aruaru・open-kagaku・world-lab・open-koumuten・RS-Red・RS-Ops ほか)、(3) 上の「未確認」、です。作業用クローンは一時フォルダーなので、GitHub から取り直してください。決まり: 実測してから完了、秘密は書かない、新しい REST は作らない、返答は日本語のみ。

**Resume message (paste as is on another account)**
Continuing from before. Read "2026-12-03 aruaru-db: 残りの修正の完了" at the end of `F:\runo\PORTING.md`. The loop was stopped on 2026-12-03. Open: (1) recheck the aruaru-db alerts, (2) the alerts in other repositories (open-aruaru, open-kagaku, world-lab, open-koumuten, RS-Red, RS-Ops and others), (3) the unverified items above. Work clones were temporary, so clone again from GitHub. Verify before claiming done, never write secrets, no new REST, reply in Japanese only.

**追記 / Update (2026-12-03)**: 再走査後の aruaru-db の通知は `glib` の1件だけです(`thrift`・`lru` の解消を確認)。再開時の残り (1) は完了です。 / After the rescan, only the `glib` alert remains on aruaru-db (`thrift` and `lru` confirmed closed), so open item (1) is done.


## 2026-12-03 rustls の脆弱性通知: 5リポジトリ / rustls alerts in five repositories

**日本語**
- RS-Red(`008191f`)・RS-Ops(`2736bf2`)・open-koumuten(`5ec6f24`)・open-kagaku(`71ea328`)・world-lab(`69460af`)の `Cargo.lock` を rustls 0.23.47 に更新して push。
- WSL の `cargo test --workspace`: 58・43・23・34件成功、失敗0。world-lab は試験が0件でビルド成功のみ。
- 通知は4リポジトリが0件。open-kagaku は lock 上 rustls 0.23.47・jsonwebtoken なしですが、一覧には5件が残っています(再走査待ちとみられる、未確認)。
- VPS: RS-Ops のクローンは更新。RS-Red と open-kagaku は未コミットの変更があるため触っていません。本番の入れ替えはしていません。実際の TLS 通信は未確認です。

**English**
- Updated rustls to 0.23.47 in the `Cargo.lock` of RS-Red (`008191f`), RS-Ops (`2736bf2`), open-koumuten (`5ec6f24`), open-kagaku (`71ea328`) and world-lab (`69460af`), and pushed.
- `cargo test --workspace` on WSL: 58, 43, 23 and 34 pass with no failures. world-lab has no tests, so only the build was checked.
- Four repositories now show 0 alerts. open-kagaku's lockfile has rustls 0.23.47 and no jsonwebtoken, but 5 alerts are still listed (presumably awaiting a rescan, unverified).
- VPS: the RS-Ops clone was updated. RS-Red and open-kagaku have uncommitted changes and were left alone. No production swap. Live TLS connections are unverified.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、open-kagaku の通知の再確認、残りのリポジトリの脆弱性通知、pl2pl と変換系の未確認項目を、2026-12-03 21:00 まで確認なしで進めてください。実測してから完了、秘密は書かない、新しい REST は作らない、返答は日本語のみ。 / Continuing: read the end of `F:\runo\PORTING.md`, then recheck open-kagaku's alerts, fix alerts in the remaining repositories and work through the unverified pl2pl and converter items until 2026-12-03 21:00 without asking. Verify before claiming done, no secrets, no new REST, reply in Japanese.


## 2026-12-03 aruaru.pro の古い TLS と open-aruaru の重大通知 / old TLS in aruaru.pro, critical alerts in open-aruaru

**日本語**
- aruaru.pro(`8a481c3`): Stripe の部品を OS 側の TLS(native-tls)を使う形に切り替え、古い rustls 0.21 を外しました。WSL の試験48件が成功。通知は low の rand 1件になりました。実際の Stripe との通信は未確認。Linux では OpenSSL が必要です(VPS には 3.5.5 あり)。
- open-aruaru(`67b833c`): `github-easy-push` は lock だけがあり `package.json` と本体がありませんでした。lock から依存の一覧を作り直し、版を上げて `npm audit` 0件。本体がないので動作確認はできません。
- open-aruaru は `apps/*`・`frontend`・`aruaru-core` などに通知がまだ多く残っています(未対応)。
- 本番の入れ替えはしていません。

**English**
- aruaru.pro (`8a481c3`): switched the Stripe crate to the OS TLS runtime (native-tls), removing the old rustls 0.21. 48 tests pass on WSL and only one low alert (rand) remains. A live Stripe connection is unverified. Linux builds need OpenSSL (the VPS has 3.5.5).
- open-aruaru (`67b833c`): `github-easy-push` held only a lockfile, with no `package.json` or sources. The manifest was rebuilt from the lockfile with newer versions; `npm audit` reports 0. Nothing could be run without the sources.
- open-aruaru still has many alerts under `apps/*`, `frontend`, `aruaru-core` and others (not done).
- No production swap.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、open-aruaru の残りの通知、maid-cafe-se・2FastAPI-VSC・webeditor-sftp・open-easy-web・open-bar などの通知、pl2pl と変換系の未確認項目を、2026-12-03 21:00 まで確認なしで進めてください。実測してから完了、秘密は書かない、新しい REST は作らない、返答は日本語のみ。 / Continuing: read the end of `F:\runo\PORTING.md`, then work on the remaining open-aruaru alerts, those of maid-cafe-se, 2FastAPI-VSC, webeditor-sftp, open-easy-web, open-bar and others, and the unverified pl2pl and converter items until 2026-12-03 21:00 without asking. Verify before claiming done, no secrets, no new REST, reply in Japanese.


## 方針: 変換後のソースの品質 / Policy: quality of converted source (2026-12-03)

**日本語**(ユーザー指示。pl2pl の出力と pl2pl 自体の両方に適用)
- 読みやすさと保守: 人が読んで直せる形にする。小さい関数、意味の分かる名前、必要な所だけの短いコメント、整形済み(`rustfmt` などで通る形)。
- 高速: 不要な依存や処理を足さない。Rust・RPoem・RPoRea・RMojo などの速い組み合わせを優先して選べるようにする。
- 高セキュリティ: 依存は版の系列を固定し、本文の大きさの上限、待ち受けは 127.0.0.1、`nosniff`、秘密を書かない、新しい REST は作らない(Connect のみ)。
- 開発効率: そのままビルドして動き、手直しの場所が分かること。変換できない所は黙って捨てず報告する。
- 現状: 既存の出力すべてがこの方針を満たすことは未確認です。出力を直すたびに実際にビルド・実行して確かめます。

**English** (user instruction; applies to pl2pl's output and to pl2pl itself)
- Readable and maintainable: people must be able to read and change it. Small functions, meaningful names, short comments only where needed, formatter-clean.
- Fast: no unneeded dependencies or work; prefer making fast stacks (Rust, RPoem, RPoRea, RMojo) selectable.
- Secure: pinned release lines, request body limits, bind to 127.0.0.1, `nosniff`, no secrets, no new REST (Connect only).
- Productive: builds and runs as generated, with clear places to edit; anything not converted is reported, never silently dropped.
- Status: not every existing output has been checked against this. Each change to an output is verified by building and running it.

## 2026-12-03 RPoem・RPoRea の生成物の不具合を修正 / Fixed generated RPoem and RPoRea apps

**日本語**
- 画面が配信されなかった(`/` が400)ので、`web/` をバイナリに埋め込んで配るようにした。
- 大きすぎる本文を拒否していなかったので、64KiB の上限を追加した。
- COBOL からの経路で `Cargo.toml` の `[lib]` が重複してビルドできなかったのを直した。
- WSL で確認: C の橋渡し(rpoem・rporea)と COBOL(rpoem)をビルドして呼び出し成功、画面200、超過は413(分割送信は429)。Go の生成物もビルドして呼び出し・413・画面200。試験103件成功。
- 注意: Linux の COBOL→RPoem は環境変数 `RPOEM_DIR` が必要(COBOL_to の既定が `F:/RPoem`)。生成物は RPoem などを隣のフォルダーに置く前提。整形(`rustfmt`)は未確認。

**English**
- The web page was not served (`/` returned 400); `web/` is now embedded in the binary and served.
- Oversized bodies were accepted; added a 64 KiB limit.
- The COBOL path produced a duplicate `[lib]` in `Cargo.toml` and could not build; fixed.
- Verified on WSL: the C bridge (rpoem, rporea) and COBOL (rpoem) build and answer calls, the page returns 200, oversized bodies get 413 (chunked ones 429). The Go output also builds, answers, returns 413 and serves the page. 103 tests pass.
- Note: COBOL to RPoem on Linux needs `RPOEM_DIR` (COBOL_to defaults to `F:/RPoem`). The output expects RPoem and siblings next to it. `rustfmt` cleanliness is unverified.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾と pl2pl の POLICY を読み、変換系(RFastAPI+RMojo、RPoem、RPoRea、2RPoRea、Reaxt、言語間変換)を優先して、生成物を実際にビルド・実行して確かめながら 2026-12-03 21:00 まで確認なしで進めてください。残り: 生成物の整形、COBOL_to の `F:/RPoem` 既定、rfastapi・fastapi の出力確認、脆弱性通知(後回し)。 / Continuing: read the end of `F:\runo\PORTING.md` and pl2pl's POLICY, prioritize the converters, verifying outputs by building and running them, until 2026-12-03 21:00 without asking. Open: formatting of outputs, COBOL_to's `F:/RPoem` default, checking rfastapi/fastapi output, dependency alerts (lower priority).


## 2026-12-03 fastapi・rfastapi の生成物を修正 / Fixed generated FastAPI and RFastAPI apps

**日本語**
- rfastapi の COBOL 出力は依存に `fastapi` が入らず、main.py の import が失敗する状態だった。依存を固定した版の系列(fastapi・uvicorn)にし、RFastAPI は入っていれば高速化に使う形にした。
- 本文の上限 64KiB(分割送信も 413)、不正な入力は 400、無い名前は 404、`nosniff`、自動の API 画面は無効。main.py は読めるテンプレートファイルにした。
- WSL で C と COBOL の両方 × fastapi・rfastapi を起動して上記の応答を確認。試験104件成功。
- 未確認: RFastAPI の拡張が入った状態での高速化そのもの。DB 付き(sqlalchemy)の生成物の実行。

**English**
- The COBOL output for rfastapi did not list `fastapi`, so main.py could not import. Dependencies now use pinned release lines, and RFastAPI is used for acceleration only when installed.
- 64 KiB body limit (413, chunked included), 400 for bad input, 404 for unknown names, `nosniff`, API docs pages disabled. main.py is now a readable template file.
- Verified on WSL by running C and COBOL outputs for both fastapi and rfastapi. 104 tests pass.
- Unverified: the acceleration itself with the RFastAPI extension installed, and running outputs with a database.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、変換系(rust-axum・Poem の整形、2RPoRea、Reaxt、言語間変換、COBOL_to の `F:/RPoem` 既定)を生成物を実行して確かめながら 2026-12-03 21:00 まで確認なしで進めてください。 / Continuing: read the end of `F:\runo\PORTING.md` and keep verifying converter outputs (rust-axum/Poem formatting, 2RPoRea, Reaxt, cross-language conversion, COBOL_to's `F:/RPoem` default) until 2026-12-03 21:00 without asking.


## 2026-12-03 生成した Rust の整形と RPoem の既定の場所 / Formatting generated Rust and the RPoem default path

**日本語**
- `pl2pl web` が出力した Rust を `rustfmt` で整えるようにした(無い場合は知らせるだけ)。
- COBOL_to の RPoem の既定の場所を `F:/RPoem` から `../RPoem` に変えた(環境変数 `RPOEM_DIR` は従来どおり)。以前の記録の「既定 `F:/RPoem`」はこの変更で古くなりました。Windows で `F:\RPoem` の隣でない場所に出力する場合は `RPOEM_DIR` を指定してください。
- 確認(WSL): C と COBOL × rust-axum・rust-poem・rpoem の6通りで、整形の差分なし、ビルド・起動・呼び出し成功、画面200。試験は pl2pl 104件、COBOL_to 26件成功。
- 未確認: fortran・cpp の出力の整形後の実行、Windows 上の生成。

**English**
- `pl2pl web` now formats the generated Rust with `rustfmt` (it only reports when rustfmt is unavailable).
- COBOL_to's default RPoem location changed from `F:/RPoem` to `../RPoem` (`RPOEM_DIR` works as before). Earlier notes saying the default is `F:/RPoem` are outdated. On Windows, set `RPOEM_DIR` if the output is not next to RPoem.
- Verified on WSL: C and COBOL with rust-axum, rust-poem and rpoem (six combinations) have no formatting diff, build, start, answer calls and serve the page (200). pl2pl 104 tests and COBOL_to 26 tests pass.
- Unverified: running Fortran and C++ outputs after formatting, and generation on Windows.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、変換系(Fortran・C++ の出力、DB 付きの出力、2RPoRea、Reaxt、言語間変換)を生成物を実行して確かめながら 2026-12-03 21:00 まで確認なしで進めてください。 / Continuing: read the end of `F:\runo\PORTING.md` and keep verifying converter outputs (Fortran and C++, outputs with a database, 2RPoRea, Reaxt, cross-language conversion) until 2026-12-03 21:00 without asking.


## 2026-12-03 生成する Rust サーバーをテンプレート化し安全側に / Safer, template-based generated Rust servers

**日本語**
- 生成する axum・Poem のサーバーと橋渡しの `lib.rs` を `src/templates/` の読めるファイルにした。
- 橋渡しで呼ぶプログラムは30秒で停止し、出力は1MiBまで。無い名前は404。使っていない `sqlx` は依存に入れず、コメント行にした。
- 確認(WSL): 試験104件成功。C と COBOL × rust-axum・rust-poem・rpoem の6通りで、呼び出し200・無い名前404・100KBの本文413・`nosniff`。時間切れは rust-axum で約32秒を実測(他の2つは時間切れの実測なし)。
- 制限: 時間切れの応答は 200 と `{"output":"error: timed out"}`。DB に接続するコードは生成しない。Windows 上の生成は未確認。

**English**
- The generated axum and Poem servers and the bridge `lib.rs` are now readable files under `src/templates/`.
- Bridged programs are stopped after 30 s and output is capped at 1 MiB; unknown names return 404; the unused `sqlx` dependency is now a commented line.
- Verified on WSL: 104 tests pass. C and COBOL with rust-axum, rust-poem and rpoem: call 200, unknown name 404, 100 KB body 413, `nosniff`. The timeout was measured on rust-axum (about 32 s), not on the other two.
- Limits: a timeout answers 200 with `{"output":"error: timed out"}`; no database code is generated; generation on Windows is unverified.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、変換系(2RPoRea、Reaxt、言語間変換、RMojo/Mojo、Windows 上の生成、時間切れの応答コード)を実行して確かめながら 2026-12-03 21:00 まで確認なしで進めてください。 / Continuing: read the end of `F:\runo\PORTING.md` and keep verifying the converters (2RPoRea, Reaxt, cross-language conversion, RMojo/Mojo, generation on Windows, the timeout status code) until 2026-12-03 21:00 without asking.


## 2026-12-03 生成サーバーの時間切れを 504 に / Generated servers answer 504 on timeout

**日本語**
- axum・Poem・RPoem の生成サーバーは、呼び出しが30秒を超えると 504(`deadline_exceeded`)を返す。直前の記録の「時間切れは200」はこれで古くなりました。
- 確認(WSL): 100秒眠る C を3つのサーバーで呼び、いずれも504(約32秒)。C と COBOL の6通りで200・404・413も再確認。
- 制限: 変換した COBOL はプロセス内で動くため、504 を返した後も処理は止まりません。C などの橋渡しは子プロセスを止めます。

**English**
- Generated axum, Poem and RPoem servers now answer 504 (`deadline_exceeded`) when a call exceeds 30 s. The earlier note about a 200 response is outdated.
- Verified on WSL: a C program sleeping 100 s gave 504 on all three servers (about 32 s). 200, 404 and 413 were rechecked for C and COBOL (six combinations).
- Limit: converted COBOL runs in-process, so it keeps running after the 504. Bridged programs are killed.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、変換系(2RPoRea、Reaxt、言語間変換、RMojo/Mojo、Windows 上の生成、Go と FastAPI の橋渡しの時間制限)を実行して確かめながら 2026-12-03 21:00 まで確認なしで進めてください。 / Continuing: read the end of `F:\runo\PORTING.md` and keep verifying the converters (2RPoRea, Reaxt, cross-language conversion, RMojo/Mojo, generation on Windows, timeouts in the Go and FastAPI bridges) until 2026-12-03 21:00 without asking.


## 2026-12-03 本物の RPoRea 出力と「画面なし」の修正 / A real RPoRea output and a fix for no-frontend builds

**日本語**
- pl2pl の `--backend rporea` が、Reaxt の App(画面は SSR でプログラム一覧、呼び出しは Connect 形式)を RPoRea で起動するコードを出すようになった(以前は RPoem 版と同じだった)。64KiB 上限、30秒で 504、`application/json` 以外は 400、待ち受けは 127.0.0.1。依存の場所は `RPOREA_DIR`(既定 `../RPoRea`、隣に Reaxt と RPoem が必要)。
- `--frontend none` の rpoem/rporea がビルドできない不具合を修正。
- Reaxt は 504 のエラーコードを `deadline_exceeded` にした(試験61件成功)。
- 確認(WSL): C・C++・Fortran・COBOL・混在×rporea(画面あり/なし)と C×rpoem(なし)でビルド・整形・200・404・413、混在で 504。
- 未了: `rust-wasm` の画面は WASM ではなく素の JavaScript。2RPoRea の出力の再試験。

**English**
- pl2pl `--backend rporea` now emits a Reaxt App (SSR page listing programs, Connect-style call) served by RPoRea; before, it was identical to the RPoem output. 64 KiB limit, 504 after 30 s, 400 for non-JSON content types, binds to 127.0.0.1. Dependency location: `RPOREA_DIR` (default `../RPoRea`, with Reaxt and RPoem beside it).
- Fixed rpoem/rporea builds failing with `--frontend none`.
- Reaxt now maps 504 to the `deadline_exceeded` code (61 tests pass).
- Verified on WSL: C, C++, Fortran, COBOL and mixed with rporea (with and without a page) and C with rpoem (no page): build, formatting, 200, 404, 413; 504 on mixed.
- Open: the `rust-wasm` page is plain JavaScript, not WASM; 2RPoRea outputs need retesting.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、2RPoRea の Reaxt 出力の実行確認と rust-wasm 画面の WASM 化を 2026-12-03 21:00 まで確認なしで進めてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then verify 2RPoRea's Reaxt output by running it and work on a real WASM page, until 2026-12-03 21:00.


## 2026-12-03 2RPoRea の Reaxt 出力を実行して修正 / Ran and fixed 2RPoRea's Reaxt output

**日本語**
- 直した点: (1) 生成する `Cargo.toml` の Reaxt の場所が出力フォルダー内を指していた。既定を `../../Reaxt`(`reaxt-server` から見た相対)にし、`--reaxt-path` を追加。(2) 呼び出し名の版 `app.v1.Routes` を `app.Routes` に変更(Versionless)。(3) 画面部品の取り出しでファイル全体を読み、別の部品を表示していた。指定の部品だけを読むようにした。(4) 生成コードの先頭の説明を実態に合わせた。
- 確認(WSL): Express 2経路+React 1画面の小さな例を変換してビルド。画面200、呼び出しは200と201、`x-reaxt` ヘッダーなしは403。試験130件成功。
- 未了: React Router の `<Routes>` は移植しない。画面の `data-todo` に元ファイル名が HTML に出る。波括弧の警告が1件。Nest・Laravel の出力の実行は未確認。

**English**
- Fixed: (1) the generated `Cargo.toml` pointed Reaxt inside the output folder; the default is now `../../Reaxt` (relative to `reaxt-server`) with a new `--reaxt-path`. (2) Versioned call names `app.v1.Routes` are now `app.Routes`. (3) The component lookup read the whole file and rendered another component; it now reads only the named one. (4) The header comment of generated code now matches reality.
- Verified on WSL: a small example (two Express routes, one React page) converts and builds; the page returns 200, calls return 200 and 201, calls without the `x-reaxt` header get 403. 130 tests pass.
- Open: React Router `<Routes>` is not ported; the page's `data-todo` attribute exposes the source file name in HTML; one unused-braces warning; Nest and Laravel outputs not run.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、2RPoRea の Nest・Laravel の出力の実行確認と、画面の `data-todo` に元ファイル名が出る点を直してください。 / Continuing: read the end of `F:\runo\PORTING.md`, then run 2RPoRea's Nest and Laravel outputs and stop the source file name leaking through `data-todo`.


## 2026-12-03 2RPoRea: 元ファイル名の非表示と Nest・Laravel の実行確認 / Source names hidden; Nest and Laravel outputs run

**日本語**
- 画面の HTML に元ファイル名と移植メモが出ていたので、生成する Rust のコメントに移した。HTML には経路名だけを出す。試験131件成功。
- 確認(WSL): Nest の小さな例(GET と POST)は 200・201、壊れた JSON は 400。Laravel の小さな例は訳せた経路が 200、訳せない経路が 501、無い経路が 404。
- 未了: Laravel の出力は使わない補助関数も含み、長くて読みにくい。React Router の `<Routes>` は移植しない。`--rpoem-path` と `--reaxt-path` で基準が違う。

**English**
- The served HTML exposed source file names and porting notes; they now live in Rust comments and the HTML only names the route. 131 tests pass.
- Verified on WSL: a small Nest example (GET and POST) returns 200 and 201, broken JSON 400. A small Laravel example returns 200 for the translated route, 501 for the untranslated one and 404 for unknown paths.
- Open: Laravel output includes unused helpers, so it is long and hard to read; React Router `<Routes>` is not ported; `--rpoem-path` and `--reaxt-path` are resolved from different bases.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、2RPoRea の Laravel 出力から使わない補助関数を省く修正を進めてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then drop unused helpers from 2RPoRea's Laravel output.


## 2026-12-03 2RPoRea: Laravel 出力の未使用ヘルパーを削除 / Unused helpers removed from Laravel output

**日本語**
- 生成する `main.rs` には、使うヘルパーと依存だけを入れる。小さな例で 294 行が 28 行になった。試験132件成功。
- 確認(WSL): 単純な例はビルドでき、200。入力検証のある例もビルドでき、正しい送信は 200、CSRF 不一致は 419、検証失敗は 302 で元の画面へ戻る。
- 未了: 試した例の中で、`@csrf` を含む Blade 画面の経路と、`validate` のあと `redirect()->withInput()` を返す経路は訳せず 501。

**English**
- The generated `main.rs` now includes only the helpers and dependencies it uses; a small example went from 294 to 28 lines. 132 tests pass.
- Verified on WSL: the simple example builds and returns 200. A validating example builds; a valid post returns 200, a CSRF mismatch 419, a failed validation 302 back to the referrer.
- Open: in the samples tried, a Blade view route containing `@csrf` and a route returning `redirect()->withInput()` after `validate` were not translated (501).

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、2RPoRea の Laravel で訳せなかった Blade 画面と redirect の経路を調べてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then investigate the untranslated Blade view and redirect routes in 2RPoRea's Laravel conversion.


## 2026-12-03 2RPoRea: 訳せなかった Laravel の経路に対応 / Previously untranslated Laravel routes

**日本語**
- `return redirect('/path')->withInput();` と、画面を返すだけのクロージャ(`return view('name');`、`fn () => view('name')`)を訳せるようにした。直前の記録の「訳せず501」の2件はこれで解消(試した見本の範囲)。
- `composer.json` に `laravel/framework` があれば Laravel と判定する(`routes/web.php` に `use Illuminate` が無い小さな例は、以前は「認識できない」だった)。
- 確認: 試験134件成功。WSL で画面の経路は200、`withInput` の経路は302・location・入力を保持する Cookie。
- 未確認: データを渡す `view()`、コントローラー内の `view()`。

**English**
- `return redirect('/path')->withInput();` and view-only closures (`return view('name');`, `fn () => view('name')`) are now translated, resolving the two 501 cases in the previous note (for the samples tried).
- A project is detected as Laravel when `composer.json` lists `laravel/framework` (small samples without `use Illuminate` were previously not recognised).
- Verified: 134 tests pass. On WSL the view route returns 200 and the `withInput` route returns 302 with the location and an old-input cookie.
- Unverified: `view()` with data and `view()` inside controllers.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、2RPoRea のデータ付き `view()` とコントローラー経由の画面を確かめてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then check data-passing `view()` and controller views in 2RPoRea.


## 2026-12-03 2RPoRea: データ付き view とコントローラーの view / view() with data and from controllers

**日本語**
- 固定の文字列データを渡す `view('a', ['name' => 'x'])`、`->with('name', 'y')`、`view` を返すだけのコントローラーの GET を訳せるようにした。値は HTML エスケープされる。
- 確認: 試験135件成功。WSL でビルドし、4経路が200(`<b>` はエスケープ)。
- 未対応(501のまま): 経路の引数や変数・関数の結果を `view` に渡すもの。

**English**
- `view('a', ['name' => 'x'])` with literal data, `->with('name', 'y')` and GET controller methods that only return a view are now translated; values are HTML-escaped.
- Verified: 135 tests pass. Built on WSL; the four routes return 200 (`<b>` is escaped).
- Not supported (still 501): passing route parameters, variables or function results into a view.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、2RPoRea の経路引数を渡す `view()` への対応を進めてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then support route parameters passed into `view()` in 2RPoRea.


## 2026-12-03 2RPoRea: 経路引数を渡す view / Route parameters passed into a view

**日本語**
- `Route::get('/p/{n}', function ($n) { return view('a', ['name' => $n]); });` を訳せるようにした。値は URL デコードしてから HTML エスケープする(`+` はそのまま)。
- 条件: テンプレートが変数を `{{ $name }}` としてだけ使い、`@` の命令を含まないこと。それ以外は安全のため 501 のまま。
- 確認: 試験136件成功。WSL で `<script>` がエスケープされて表示され、5経路すべて200。

**English**
- `Route::get('/p/{n}', function ($n) { return view('a', ['name' => $n]); });` is now translated; the value is percent-decoded (`+` kept) and then HTML-escaped.
- Condition: the template uses its variables only as `{{ $name }}` and has no `@` directives; otherwise the route stays 501 for safety.
- Verified: 136 tests pass. On WSL `<script>` is rendered escaped and all five routes return 200.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、変換系の未確認項目(rust-wasm 画面、RMojo、Windows 上の生成)を進めてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then work on the unverified converter items (rust-wasm page, RMojo, generation on Windows).


## 2026-12-03 Windows 上での pl2pl 生成を確認 / pl2pl generation checked on Windows

**日本語**
- Windows で COBOL の小さな見本を `pl2pl web --backend rust-axum` で変換し、ビルド・起動・呼び出し(`{"program":"hello"}` で200)を確認。画面200、無い名前404、約70KBの本文413。
- COBOL_to を修正: 生成する `Cargo.toml` の古い `F:\RPoem` の注記と、変換コードの命名警告をなくした。試験26件成功。
- 条件: `cobol_to` が PATH に必要。呼び出し名はファイル名(小文字の `hello`)。
- 未確認: この PC に C コンパイラが無いため、C・C++・Fortran の Windows 上の生成。ほかの backend の Windows 上のビルド。

**English**
- On Windows, a small COBOL sample converted with `pl2pl web --backend rust-axum` builds, starts and answers (200 for `{"program":"hello"}`); page 200, unknown name 404, ~70 KB body 413.
- Fixed COBOL_to: removed the stale `F:\RPoem` comment in the generated `Cargo.toml` and the naming warning in converted code. 26 tests pass.
- Requirements: `cobol_to` must be on PATH; the call name is the file name (lowercase `hello`).
- Unverified: C, C++ and Fortran generation on Windows (no C compiler on this PC), and other backends on Windows.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、Windows 上の他の backend の生成、rust-wasm 画面、RMojo を進めてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then check other backends on Windows, the rust-wasm page and RMojo.


## 2026-12-03 Windows の backend 確認と非推奨呼び出しの修正 / Windows backends checked, deprecated calls fixed

**日本語**
- Windows で COBOL の小さな見本を rust-poem・rpoem・rporea で生成し、ビルド・起動・呼び出し200を確認。rust-poem と rpoem は画面200・無い名前404・大きい本文413も確認(rporea は呼び出しと画面のみ)。
- open-web-server の `open-web-server-wire` にあった非推奨の `from_slice` を置き換え、警告6件が消えた。同クレートの試験24件成功。本番の入れ替えはしていない。
- 未確認: C・C++・Fortran の Windows 生成(C コンパイラなし)、rust-wasm 画面、RMojo。

**English**
- On Windows, a small COBOL sample generated with rust-poem, rpoem and rporea builds, starts and answers 200. rust-poem and rpoem also gave page 200, unknown name 404 and oversized body 413 (only the call and page were checked for rporea).
- Replaced deprecated `from_slice` calls in open-web-server's `open-web-server-wire`; the six warnings are gone and the crate's 24 tests pass. No production swap.
- Unverified: C, C++ and Fortran generation on Windows (no C compiler), the rust-wasm page, RMojo.

**再開メッセージ / Resume message**: 前の続きです。`F:\runo\PORTING.md` の末尾を読み、rust-wasm 画面の WASM 化、RMojo、Windows の C 系生成を進めてください。 / Continuing: read the end of `F:\runo\PORTING.md`, then work on a real WASM page, RMojo and C-family generation on Windows.


## 2026-12-03 言語 × backend の総当たり試験 / Language x backend matrix test

**日本語**
- pl2pl に `scripts/matrix.sh` を追加。C・C++・Fortran・COBOL の小さな見本を各 backend で生成し、ビルド・起動して、呼び出し200・無い名前404・画面200・100KBの本文413を確認する。使い方はファイル先頭。
- 結果(WSL Ubuntu-24.04): 28通りのうち27通りが成功。rust-axum・rust-poem・rpoem・rporea・fastapi・rfastapi は4言語すべて、go は C・C++・Fortran。
- 未対応: COBOL × go(pl2pl が理由を表示して終了する)。
- 確認していないこと: 引数や入力のあるプログラム、複数言語の混在、DB 付き、RFastAPI の拡張を入れた状態の高速化。

**English**
- Added `scripts/matrix.sh` to pl2pl: it generates small C, C++, Fortran and COBOL samples for each backend, builds and starts them, and checks call 200, unknown name 404, page 200 and a 100 KB body 413. Usage is at the top of the file.
- Result (WSL Ubuntu-24.04): 27 of 28 combinations pass. rust-axum, rust-poem, rpoem, rporea, fastapi and rfastapi pass for all four languages; go passes for C, C++ and Fortran.
- Not supported: COBOL with go (pl2pl exits and says why).
- Not checked: programs with arguments or input, mixed-language projects, database outputs, and the speed-up with the RFastAPI extension installed.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は COBOL × go への対応と、引数・混在プロジェクトの総当たり試験です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-03 24:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: COBOL with go, then matrix tests with arguments and mixed projects. pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-03 24:00.


## 2026-12-03 Go・PHP・Python の単体プログラムを全 backend から呼べるように / Go, PHP and Python programs callable from every backend

**日本語**
- `pl2pl web` の橋渡しに、Go(`main` を持つファイル)と、Web フレームワークを使わない Python・PHP のスクリプトを追加。書き換えずに実行します。Rust への変換ではありません。
- 安全の修正: `build.sh` に埋め込むファイル名を引用し、記号を含むファイル名がシェルに解釈されないようにした。同じ名前(hello.c と hello.py など)は言語名を付けて区別。
- 実測(WSL): C・COBOL・Go・Python × rust-axum・rust-poem・rpoem・rporea の16通り、C++・Fortran・Go・Python × fastapi・rfastapi・go の12通りで、呼び出し200・無い名前404・画面200・大きい本文413。pl2pl の単体試験101件、2RPoRea(Reaxt 出力)の試験136件が成功。
- 未確認・未対応: PHP は手元の試験環境に PHP が無く、実行の確認をしていない。COBOL × go は未対応。橋渡しは引数や入力を渡さない。Go は1ファイルのプログラムだけ。Web サーバー型の Go は対象外。

**English**
- The `pl2pl web` bridge now also takes Go programs (files with `main`) and Python or PHP scripts that use no web framework. They run unchanged; this is not a conversion to Rust.
- Security fix: file names written into `build.sh` are now quoted so the shell cannot interpret them. Duplicate names (hello.c and hello.py) get the language as a suffix.
- Verified on WSL: C, COBOL, Go and Python with rust-axum, rust-poem, rpoem and rporea (16 combinations), and C++, Fortran, Go and Python with fastapi, rfastapi and go (12): call 200, unknown name 404, page 200, large body 413. 101 pl2pl unit tests and 136 2RPoRea (Reaxt output) tests pass.
- Unverified / unsupported: PHP was not run because the test environment has no PHP. COBOL with go is still unsupported. The bridge passes no arguments or input. Go programs must be a single file; Go web servers are excluded.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は COBOL × go、PHP の実行確認(試験環境に php-cli が必要)、引数・入力・混在プロジェクトの試験です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 02:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: COBOL with go, running the PHP bridge (needs php-cli in the test environment), and tests with arguments, input and mixed projects. pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 02:00.


## 2026-12-03 COBOL × go に対応 / COBOL with the go backend

**日本語**
- `pl2pl web <dir> --backend go` が COBOL に対応。COBOL_to で Rust に変換し、小さな実行ファイルにして Go の入口から呼ぶ。`sh build.sh` のあと `go run .`。実行には cargo と go の両方が必要。
- 実測(WSL): COBOL × go と C × go が呼び出し200・無い名前404・画面200・大きい本文413。rust-axum も再確認。pl2pl の単体試験102件成功。直前までの記録の「COBOL × go は未対応」はこれで解消。
- 未対応・未確認: Java と Web フレームワークの変換結果の go 出力は未対応。PHP の実行は未確認(試験環境に PHP なし)。ファイル入出力や SQL を使う COBOL の go 出力は未確認。

**English**
- `pl2pl web <dir> --backend go` now handles COBOL: COBOL_to converts it to Rust, which is built into a small executable and called from the Go entry point. Run `sh build.sh`, then `go run .`. Both cargo and go are required.
- Verified on WSL: COBOL and C with go give call 200, unknown name 404, page 200 and large body 413; rust-axum rechecked. 102 pl2pl unit tests pass. This resolves the earlier "COBOL with go is unsupported".
- Unsupported / unverified: go output for converted Java and web frameworks; running the PHP bridge (no PHP in the test environment); COBOL using file I/O or SQL with go.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は引数・入力を持つプログラム、複数言語の混在、ファイル入出力や SQL を使う COBOL の試験、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 02:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: programs with arguments or input, mixed-language projects, COBOL with file I/O or SQL, and running the PHP bridge (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 02:00.


## 2026-12-03 COBOL の NOT AT END を修正と混在プロジェクト試験 / COBOL NOT AT END fix and mixed-project test

**日本語**
- 不具合を修正(COBOL_to): `AT END MOVE "Y" TO E NOT AT END DISPLAY REC` の `NOT AT END` を直前の `MOVE` が転記先として読み、読み込んだ行が表示されず末尾に余分な表示が出ていた。`NOT` は予約語なので、対象や転記先の区切りにした。試験27件成功。見本20本の rust-poem 向け出力は修正前と同じ。
- 実測(WSL): ファイル出力と読み込みをする COBOL が go・rust-axum・rpoem で `ALPHA`、`BETA` の2行を返す。同じフォルダーの C・Go・Python は legacy アプリとして別に生成され、3 backend とも呼び出し成功。
- 制限と未確認: cobol アプリと legacy アプリは同じ 127.0.0.1:8080 を使うので同時には起動できない。本物の COBOL 処理系(GnuCOBOL)との出力比較、SQL を使う COBOL の go 出力、引数・入力、PHP の実行は未確認。

**English**
- Fixed a bug in COBOL_to: in `AT END MOVE "Y" TO E NOT AT END DISPLAY REC`, the preceding `MOVE` read `NOT AT END` as targets, so records were not displayed and one extra line appeared at the end. `NOT` is reserved, so it now ends operand and target lists. 27 tests pass; rust-poem output for the 20 samples is unchanged.
- Verified on WSL: a COBOL program that writes and reads a file returns `ALPHA` and `BETA` with go, rust-axum and rpoem. C, Go and Python in the same folder are generated as a separate legacy app and answer on all three backends.
- Limits and unverified: the cobol and legacy apps both use 127.0.0.1:8080, so they cannot run at the same time. No comparison with a real COBOL compiler (GnuCOBOL); COBOL using SQL with go, arguments or input, and running PHP are unverified.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl`、`COBOL_to`、`runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は引数・入力を持つプログラム、SQL を使う COBOL の go 出力、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl`, `COBOL_to` and `runo` and read the end of `runo/PORTING.md`. Next: programs with arguments or input, COBOL using SQL with go, and running the PHP bridge (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-03 C・Rust から Go への変換を追加 / Added C and Rust to Go conversion

**日本語**
- 追加: `pl2pl c2go` と `pl2pl rust2go`。単純な C / Rust(変数・for・while・if・関数・出力)を Go にする。`gofmt` があれば整える。
- 実測(WSL): C の見本2本と Rust の見本1本で、元と変換後の標準出力が一致。pl2pl の単体試験104件と言語間変換の通し試験が成功。
- 直した点: Go は定数の計算を高精度で行うため `0.1 + 0.2` の表示が元と違った。小数の定数が複数ある式は `float64` に固定した。
- 制限: 配列・ポインタ・構造体・break などは未対応(TODO とレポート)。int と小数の混在は Go のビルドエラーになる。
- 相互変換の現状(C・COBOL・Go・PHP・Python): ソース同士の変換は、C→Go(今回)、Python→Rust など一部だけ。Go・PHP・Python を元にした C・Go・COBOL への変換はない。組み合わせの全部には対応していない。Web 生成の橋渡し(元のプログラムをそのまま呼ぶ)は5言語とも rust-axum・rust-poem・rpoem などで利用できる(PHP の実行は未確認)。

**English**
- Added `pl2pl c2go` and `pl2pl rust2go` for simple C and Rust (variables, for, while, if, functions, printing). Output is formatted with `gofmt` when available.
- Verified on WSL: for two C samples and one Rust sample the original and converted stdout match. 104 pl2pl unit tests and the cross-language end-to-end test pass.
- Fixed: Go evaluates constant arithmetic at high precision, so `0.1 + 0.2` printed differently; expressions with several float constants are pinned to `float64`.
- Limits: arrays, pointers, structs, break and so on are unsupported (TODO plus report). Mixing int and float fails the Go build.
- Cross-conversion status (C, COBOL, Go, PHP, Python): source-to-source covers only some pairs such as C to Go (new) and Python to Rust. There is no conversion from Go, PHP or Python to C, Go or COBOL, so not every pair is supported. The web bridge, which calls the original program unchanged, works for all five languages (running PHP is unverified).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は c2py(C→Python)などの未対応の組み合わせ、break/continue と配列の対応、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: missing pairs such as c2py (C to Python), break/continue and arrays, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-03 言語間変換に break / continue、OS 向けビルド確認 / break and continue in converters; per-OS build check

**日本語**
- 追加: `c2go`・`rust2go`・`rust2c`・`rust2f`・`c2f` で `break` / `continue` を変換する(Fortran では `exit` / `cycle`)。C の1行形式 `if (c) break;` も読む。ラベル付きは未対応。
- 実測(WSL): ループを抜ける C と Rust の見本で、gcc / rustc と変換後(C・Fortran・Go)の出力が一致。pl2pl の単体試験104件と通し試験が成功。Windows でも `cargo test` が成功。
- OS・CPU 向けの `cargo check`: Windows x86_64(Windows 上)、Linux x86_64 と Linux s390x(ビッグエンディアン、WSL 上)は成功。wasm32 は getrandom の設定がなく失敗。Windows から macOS・Linux・Android 向けは、`ring` の C クロスコンパイラがこの PC に無いため確認できない。確認はビルド検査だけで、s390x などでの実行は未確認。

**English**
- Added `break` / `continue` to `c2go`, `rust2go`, `rust2c`, `rust2f` and `c2f` (`exit` / `cycle` in Fortran), including the C one-line form `if (c) break;`. Labelled jumps are unsupported.
- Verified on WSL: for C and Rust samples with early loop exits, gcc / rustc output matches the converted C, Fortran and Go. 104 pl2pl unit tests and the end-to-end tests pass; `cargo test` also passes on Windows.
- `cargo check` per OS/CPU: Windows x86_64 (on Windows), Linux x86_64 and Linux s390x (big-endian, on WSL) succeed. wasm32 fails (getrandom needs configuration). macOS, Linux and Android targets from Windows could not be checked because no C cross compiler for `ring` is installed. These are build checks only; nothing was run on s390x or other hardware.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は配列の変換対応、c2py(C→Python)などの未対応の組み合わせ、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: array conversion, missing pairs such as c2py (C to Python), and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-03 C・Rust から Python への変換を追加 / Added C and Rust to Python conversion

**日本語**
- 追加: `pl2pl c2py` と `pl2pl rust2py`。単純な C / Rust(変数・for・while・if・関数・出力・break / continue)を Python 3 にする。整数の割り算と余りは C / Rust と同じ0方向の切り捨てになる補助関数を使う。
- 対応外(ライブラリ関数、配列、ポインタ、構造体など)は、実行時に `NotImplementedError` で止まり、レポートにも残る。
- 実測(WSL): C の見本4本と Rust の見本2本で、gcc / rustc と変換後の Python の標準出力が一致。pl2pl の単体試験108件と通し試験が成功。Windows でも `cargo test` が成功。
- 制限: 32/64ビット整数の桁あふれは再現しない。`for` の上限は開始時に1回だけ計算するため、本体で上限の変数を変えるプログラムは結果が変わる。

**English**
- Added `pl2pl c2py` and `pl2pl rust2py` for simple C and Rust (variables, for, while, if, functions, printing, break / continue) to Python 3. Integer division and remainder use helpers that truncate toward zero like C and Rust.
- Unsupported constructs (library calls, arrays, pointers, structs and so on) stop with `NotImplementedError` at run time and are listed in the report.
- Verified on WSL: for four C samples and two Rust samples, gcc / rustc stdout matches the converted Python. 108 pl2pl unit tests and the end-to-end tests pass; `cargo test` also passes on Windows.
- Limits: 32/64-bit integer overflow is not reproduced. A `for` bound is evaluated once at loop start, so programs that change the bound variable inside the loop behave differently.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は配列の変換対応、for の上限を本体で変える場合の検出、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: array conversion, detecting loops that change their own bound, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-03 for の上限を本体で変えるループを検出 / Detect loops that change their own bound

**日本語**
- C の `for` は上限を毎回評価し、Rust の範囲は最初の1回だけ評価する。本体で上限や増分の変数を変えるループを、評価の仕方が違う言語へ変換する場合(`c2py`・`c2f`・`rust2c`・`rust2go`)は、ループの前に TODO を入れてレポートに残す。`c2py` では実行時に `NotImplementedError` で止まる。
- `c2f`・`rust2c`・`rust2go` の TODO はコメントなので、レポートを見て `while` に直す必要がある。
- 検出するのはループ本体の代入だけで、関数やポインタ経由の変更は検出しない。
- 試験: WSL で単体109件と通し試験が成功。Windows でも `cargo test` が成功。

**English**
- C re-evaluates a `for` bound on every iteration; a Rust range evaluates it once. When a loop body changes a bound or step variable and the target evaluates differently (`c2py`, `c2f`, `rust2c`, `rust2go`), a TODO is placed before the loop and reported. In `c2py` it raises `NotImplementedError` at run time.
- In `c2f`, `rust2c` and `rust2go` the TODO is only a comment, so check the report and rewrite as `while`.
- Only assignments in the loop body are detected, not changes made through functions or pointers.
- Tests: 109 unit tests and the end-to-end tests pass on WSL; `cargo test` passes on Windows.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は配列の変換対応と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: array conversion and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の1次元配列を Python・Go へ変換 / C one-dimensional arrays to Python and Go

**日本語**
- `c2py` と `c2go` が、固定長の1次元配列(`int a[6] = {..};`、`double w[] = {..};`、`a[i] = x`、`a[i] += x`)を変換する。足りない初期値は C と同じく0。
- `c2f`・`rust2c`・`rust2f`・`c2cpp` は配列に未対応で、TODO とレポートに残す。
- 実測(WSL): 配列の見本で gcc と、変換後の Python・Go の標準出力が一致。単体110件と通し試験が成功。
- 制限: 多次元・長さが定数でない配列・配列を引数に渡す関数は未対応。範囲外の添字は C と結果が違う(Python の負の添字は末尾を指し、Go は停止する)。`a[i]++` は未対応(TODO)。

**English**
- `c2py` and `c2go` now convert fixed-size one-dimensional arrays (`int a[6] = {..};`, `double w[] = {..};`, `a[i] = x`, `a[i] += x`). Missing initialisers are zero, as in C.
- `c2f`, `rust2c`, `rust2f` and `c2cpp` do not support arrays and report a TODO.
- Verified on WSL: for the array sample, gcc output matches the converted Python and Go. 110 unit tests and the end-to-end tests pass.
- Limits: no multi-dimensional arrays, non-constant lengths or array parameters. Out-of-range indexes behave differently from C (a negative index counts from the end in Python; Go panics). `a[i]++` is unsupported (TODO).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `a[i]++`、配列を引数に渡す関数、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `a[i]++`, array parameters, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 配列要素の ++ / -- / ++ and -- on array elements

**日本語**
- C の `a[i]++`、`--a[i]` のような1文を変換する(直前の記録の「`a[i]++` は未対応」はこれで解消)。
- 添字の中に `++` がある式(`a[i++]`)は変換せず、TODO にする。
- 実測(WSL): 配列の見本で gcc と、Python・Go の出力が一致。単体110件と通し試験が成功。

**English**
- One-statement forms such as `a[i]++` and `--a[i]` are now converted, resolving the earlier "`a[i]++` is unsupported".
- An index containing `++` (`a[i++]`) is not converted and stays a TODO.
- Verified on WSL: gcc output matches Python and Go for the array sample. 110 unit tests and the end-to-end tests pass.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は配列を引数に渡す関数と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: array parameters and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 配列を引数に渡す関数 / Array parameters

**日本語**
- `c2py` と `c2go` が、1次元配列を引数に取る関数(`void fill(int a[], int n)`)を変換する。呼び出し先で書き換えた内容は、C と同じく呼び出し元にも反映される。
- Go では配列をスライスにして渡す。
- 実測(WSL): 見本で gcc と Python・Go の出力が一致。単体110件と通し試験が成功。
- 制限: 多次元の配列、ポインタ(`int *a`)の引数は未対応。`c2f` の配列引数は未対応(レポートに出す)。

**English**
- `c2py` and `c2go` now convert functions taking one-dimensional arrays (`void fill(int a[], int n)`). As in C, writes inside the callee are visible to the caller.
- Go output passes slices.
- Verified on WSL: gcc output matches Python and Go for the sample. 110 unit tests and the end-to-end tests pass.
- Limits: multi-dimensional arrays and pointer parameters (`int *a`) are unsupported. `c2f` does not support array parameters (reported).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は多次元配列と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: multi-dimensional arrays and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の2次元配列を Python・Go へ変換 / C two-dimensional arrays to Python and Go

**日本語**
- `c2py` と `c2go` が、固定長の2次元配列(`int g[3][4] = {{1, 2}, {3}};`、`g[i][j] += x`、`g[i][j]++`)を変換する。足りない初期値は C と同じく0。
- 実測: 見本 c6.c で gcc と、変換後の Python・Go の標準出力が一致(WSL)。単体110件と通し試験が WSL と Windows で成功。
- 制限: 初期値は行ごとに波括弧で書く形だけ。3次元以上、2次元配列の引数は未対応。`c2f`・`rust2c`・`rust2f`・`c2cpp` は TODO とレポート。

**English**
- `c2py` and `c2go` now convert fixed-size two-dimensional arrays (`int g[3][4] = {{1, 2}, {3}};`, `g[i][j] += x`, `g[i][j]++`). Missing initialisers are zero, as in C.
- Verified: for the sample c6.c, gcc output matches the converted Python and Go (WSL). 110 unit tests and the end-to-end tests pass on WSL and Windows.
- Limits: initialisers must be braced per row; three or more dimensions and 2-D array parameters are unsupported. `c2f`, `rust2c`, `rust2f` and `c2cpp` report a TODO.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は引数・標準入力を持つプログラムの試験と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: tests for programs with arguments or stdin, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の標準入力(scanf)を Python・Go へ変換 / C scanf to Python and Go

**日本語**
- `c2py` と `c2go` が、数値を読む `scanf`(`%d` `%ld` `%lld` `%lf`、`&変数` の形)を変換する。
- 実測(WSL): 標準入力を読む見本を、空・途中で切れる入力を含む4通りで実行し、gcc と Python・Go の出力が一致。試験 `tests/stdin_e2e.rs` を追加。単体110件と通し試験が成功。Windows は gcc が無いため標準入力の通し試験は飛ばす(単体と他の試験は成功)。
- 制限: 文字列・文字・配列要素への読み込み、`scanf` の戻り値を使う書き方は未対応。数値でない入力では C と結果が違うことがある(`%d` に `3.5` など)。`c2f`・`rust2c`・`c2cpp` は TODO とレポート。int と double を混ぜた式は Go でビルドエラーになる(`(double)x` が必要)。

**English**
- `c2py` and `c2go` now convert numeric `scanf` calls (`%d`, `%ld`, `%lld`, `%lf`, arguments written as `&name`).
- Verified on WSL: a sample reading stdin was run with four inputs, including empty and truncated ones, and gcc, Python and Go output match. Added `tests/stdin_e2e.rs`. 110 unit tests and the end-to-end tests pass. On Windows the stdin test is skipped because gcc is absent.
- Limits: reading strings, characters or array elements, and using the return value of `scanf`, are unsupported. Non-numeric input (such as `3.5` for `%d`) may behave differently from C. `c2f`, `rust2c` and `c2cpp` report a TODO. Mixed int and double expressions fail to build in Go (write `(double)x`).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は Go で int と double が混ざる式の型変換、`while (scanf(...) == 1)` の対応、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: Go type conversion for mixed int and double expressions, `while (scanf(...) == 1)`, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 Go 出力の int / double 混在の型変換 / Mixed int and double in Go output

**日本語**
- `c2go`(と `rust2go`)が、int・long・double が混ざる式に C と同じ昇格の型変換を入れる(`src/gotype.rs`)。代入・初期値・関数の引数と戻り値・`+=` なども対象。整数に小数を `+=`・`*=` する場合は小数で計算してから切り捨てる。直前の記録の「Go でビルドエラーになる」はこれで解消。
- 実測(WSL): 混在の見本 c7.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が WSL と Windows で成功(Windows は gcc が無いため gcc 比較の試験は飛ばす)。
- 制限: 型が分からない式(ライブラリ関数、同じ名前を違う型で宣言した変数など)はそのまま出すので、Go のビルドエラーになる。比較の結果を整数に代入する書き方は未対応。整数の桁あふれの違いは確認していない。

**English**
- `c2go` (and `rust2go`) now insert C-style numeric promotions for mixed int, long and double expressions (`src/gotype.rs`): assignments, initialisers, function arguments and return values, and compound assignments. `+=` or `*=` of a double onto an integer is computed in floating point and then truncated. This resolves the Go build failure noted above.
- Verified on WSL: for the mixed sample c7.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass on WSL and Windows (gcc comparisons are skipped on Windows, which has no gcc).
- Limits: expressions of unknown type (library calls, a name declared with different types) are left as written and fail to build in Go. Assigning a comparison result to an integer is unsupported. Integer overflow differences were not checked.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `while (scanf(...) == 1)` の対応、比較結果の整数代入、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `while (scanf(...) == 1)`, assigning comparison results to integers, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 while (scanf(...) == N) を Python・Go へ変換 / while (scanf(...) == N) to Python and Go

**日本語**
- `c2py` と `c2go` が、数値を読めている間だけ繰り返す `while (scanf("%d %d", &a, &b) == 2)` を変換する(`N` は読む変数の数と同じ場合だけ)。
- 実測(WSL): 見本 loop.c を入力4通り(空、奇数個、末尾に文字)で実行し、gcc と Python・Go の出力が一致。単体111件と通し試験が WSL で成功。Windows の単体111件も成功(gcc が無いため gcc 比較は飛ばす)。
- 制限: 数値の途中が読めない入力(`%d` に `1.5` など)では C と結果が違う。`!= EOF` の形、他の言語への変換は未対応(実行されないループと TODO、レポートに出す)。

**English**
- `c2py` and `c2go` now convert `while (scanf("%d %d", &a, &b) == 2)` (only when `N` equals the number of variables).
- Verified on WSL: loop.c with four inputs (empty, odd count, trailing text) gives identical output from gcc, Python and Go. 111 unit tests and the end-to-end tests pass on WSL; the 111 unit tests also pass on Windows (gcc comparisons are skipped there).
- Limits: partially numeric input (such as `1.5` for `%d`) behaves differently from C. The `!= EOF` form and other target languages are unsupported (a never-executed loop with a TODO, reported).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は比較結果の整数代入と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: assigning comparison results to integers, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 比較の結果を整数として使う C を Go へ / C comparisons used as integers, to Go

**日本語**
- `c2go`(と `rust2go`)が、比較や `&&` の結果を整数に代入・加算・表示する書き方と、整数をそのまま条件にする書き方(`if (i % 2)`、`while (left)`、`!x`)を変換する。必要な時だけ小さな補助関数 `b2i` を出力する。
- 実測(WSL): 見本 c8.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 制限: 型が分からない式は変換せず、Go のビルドエラーになる。整数の桁あふれの違いは確認していない。

**English**
- `c2go` (and `rust2go`) now convert comparison and `&&` results assigned, added or printed as integers, and integers used directly as conditions (`if (i % 2)`, `while (left)`, `!x`). A small `b2i` helper is emitted only when needed.
- Verified on WSL: for the sample c8.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Limits: expressions of unknown type are left as written and fail to build in Go. Integer overflow differences were not checked.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `switch` / `do while` / 三項演算子の変換と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: converting `switch`, `do while` and the ternary operator, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の do while と三項演算子を変換 / C do-while and the ternary operator

**日本語**
- C の `do { .. } while (c);` と、値全体が三項演算子の代入・初期値・`return`(入れ子も可)を変換する。三項演算子は `if / else` になる。
- 実測(WSL): 見本 c9.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 制限(TODO とレポート): do-while 自身の `continue`、式の一部だけの三項演算子、`printf` の引数の三項演算子。条件式の中の三項演算子はレポートに出すだけで書き換えない。1行にまとめた do-while は未対応。`switch` は未対応。

**English**
- C `do { .. } while (c);` and assignments, initialisers and `return` statements whose whole value is a ternary (nested too) are now converted; ternaries become `if / else`.
- Verified on WSL: for the sample c9.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Limits (TODO and report): `continue` belonging to a do-while, a ternary that is only part of an expression, and ternaries in `printf` arguments. Ternaries inside conditions are reported but not rewritten. One-line do-while is unsupported. `switch` is unsupported.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `switch` の変換と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: converting `switch`, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の switch を変換 / C switch

**日本語**
- C の `switch` を `if / else if` に変換する。対象は、各 `case` が `break` か `return` で終わる形(中身のない `case` の並び、`default`、波括弧つきの `case`、内側の繰り返しの `break` を含む)。
- 変換できない形はブロック全体を1つの TODO にしてレポートに出す。以前は `switch` の閉じ括弧が `main` の終わりと解釈され、後ろのコードが消えることがあった。
- 実測(WSL): 見本 c10.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 制限: 次の `case` へ処理が落ちる形、`case` 内の `if` の中の `break`、整数以外のラベル(文字・定数名)、複雑な `switch` の式、1行にまとめた `switch` は未対応。

**English**
- C `switch` is now converted to `if / else if` when every `case` ends with `break` or `return` (including empty case lists, `default`, braced cases and `break` in inner loops).
- Unsupported forms become one TODO for the whole block and are reported. Previously the closing brace of a `switch` could be read as the end of `main`, dropping the code after it.
- Verified on WSL: for the sample c10.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Limits: fall-through, `break` inside an `if` within a case, non-integer labels (characters, constant names), complex switch expressions and one-line `switch` are unsupported.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `#define` 定数の対応と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `#define` constants, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の #define 定数に対応 / C #define constants

**日本語**
- C の数値の `#define`(整数・小数、負の値、先に定義した定数を使う式)を、使う場所へ書き込んでから変換する。以前は定義を黙って飛ばし、名前だけが残っていた。
- あわせて、負の定数の増分(`i += -2`)を持つ `for` を変換できるようにした。
- 実測(WSL): 見本 c11.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 未対応: 引数つきマクロ、文字列のマクロ、`#undef` や再定義のある名前はレポートに出して置き換えない。`#if` などの条件分岐は解釈しない。

**English**
- Numeric C `#define` constants (integers, decimals, negative values, expressions using earlier constants) are now substituted before conversion. Previously the definitions were silently skipped, leaving bare names.
- `for` loops with a negative constant step (`i += -2`) are now converted.
- Verified on WSL: for the sample c11.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: function-like and string macros, and names that are `#undef`ed or redefined, are reported and not substituted. Conditional directives such as `#if` are not interpreted.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `#if` / `#ifdef` の扱いと PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: handling `#if` / `#ifdef`, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の #ifdef / #if 0 に対応 / C #ifdef and #if 0

**日本語**
- `#ifdef` `#ifndef` `#else` `#endif` `#if 0` `#if 1` `#if defined(X)` `#if !defined(X)` で外れる行を取り除いてから変換する。以前は両方の枝が混ざって出力されていた。
- 実測(WSL): 見本 c12.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 制限: その他の `#if` の式と `#elif` は解釈せず、全部の行を残してレポートに出す。`_` で始まる名前(コンパイラや OS が定義するもの)は未定義とみなしてレポートに出すため、OS ごとの分岐は gcc と結果が違うことがある。`#include` した先の定義と `-D` の指定は見ない。

**English**
- Lines excluded by `#ifdef`, `#ifndef`, `#else`, `#endif`, `#if 0`, `#if 1`, `#if defined(X)` and `#if !defined(X)` are removed before conversion. Previously both branches ended up in the output.
- Verified on WSL: for the sample c12.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Limits: other `#if` expressions and `#elif` are not interpreted; all lines are kept and reported. Names starting with `_` (compiler or OS macros) are treated as undefined and reported, so OS-specific branches may differ from gcc. Definitions from `#include`d files and `-D` options are not considered.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次はポインタ引数と PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: pointer parameters, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C のポインタ引数(配列として使う場合) / C pointer parameters used as arrays

**日本語**
- `c2py` と `c2go` が、`int *a`、`const double *w` のような引数を、添字で使うか別の関数へそのまま渡すだけの場合に配列の引数として変換する。
- 実測(WSL): 見本 c13.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 未対応: `*p = x` のような出力引数、`&x` を渡す呼び出し、ポインタ演算、NULL 判定は TODO にしてレポートに出す。

**English**
- `c2py` and `c2go` now convert parameters such as `int *a` or `const double *w` as array parameters when they are only indexed or passed on unchanged.
- Verified on WSL: for the sample c13.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported (TODO and report): out-parameters such as `*p = x`, calls passing `&x`, pointer arithmetic and NULL checks.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は出力引数(`*p` と `&x`)の対応、pl2pl 本体のコンパイル警告の解消、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: out-parameters (`*p` and `&x`), fixing compiler warnings in pl2pl itself, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の出力引数(*p と &x) / C out-parameters (*p and &x)

**日本語**
- `c2py` と `c2go` が、`*p` で読み書きする出力引数と、`&x` を渡す呼び出しを、長さ1の配列にして変換する。配列の要素を引数にした呼び出し文も変換できるようにした。
- 実測(WSL): 見本 c14.c で gcc と、変換後の Go・Python の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 未対応: ポインタ演算、NULL 判定、`*p++`、`scanf` で読む変数を他の関数へ `&x` で渡す形。

**English**
- `c2py` and `c2go` now convert out-parameters used through `*p`, and calls passing `&x`, by boxing them in one-element arrays. Call statements with array elements as arguments are also converted.
- Verified on WSL: for the sample c14.c, gcc output matches the converted Go and Python. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: pointer arithmetic, NULL checks, `*p++`, and passing `&x` of a variable that is also read by `scanf` to another function.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は pl2pl 本体のコンパイル警告の解消、プログラム引数の試験、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: fixing compiler warnings in pl2pl, testing program arguments, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 pl2pl のコンパイル警告を解消 / Removed compiler warnings in pl2pl

**日本語**
- pl2pl 本体のビルドで出ていた警告7件(未使用の import・変数・関数、不要な代入と mut)を解消した。動作の変更はない。
- 実測: `cargo build --release` で警告なし。単体111件と通し試験が WSL で成功。Windows の単体111件も成功(gcc 比較は飛ばす)。

**English**
- Fixed the seven warnings shown when building pl2pl (unused import, variables and function, a dead assignment and a needless `mut`). No behaviour change.
- Verified: `cargo build --release` is warning-free. 111 unit tests and the end-to-end tests pass on WSL; the unit tests also pass on Windows (gcc comparisons are skipped there).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次はコマンドライン引数を使う C の変換、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: converting C that uses command-line arguments, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C のコマンドライン引数を Python・Go へ / C command-line arguments to Python and Go

**日本語**
- `c2py` と `c2go` が `main(int argc, char *argv[])` の `argc`、`atoi(argv[i])`、`atof(argv[i])` を変換する。
- 実測(WSL): 見本 args.c を4通りの引数で実行し、gcc と、変換後の Python・Go の標準出力が一致(`tests/args_e2e.rs`)。単体111件と通し試験が成功。Windows の単体111件も成功(gcc が無いため引数の比較は飛ばす)。
- 未対応: 文字列としての `argv[i]`(表示や比較)、`strtol` など他の読み方。`c2f`・`c2cpp` などの扱いは変えていない。

**English**
- `c2py` and `c2go` now convert `argc`, `atoi(argv[i])` and `atof(argv[i])` of `main(int argc, char *argv[])`.
- Verified on WSL: args.c run with four argument lists gives identical stdout from gcc, Python and Go (`tests/args_e2e.rs`). 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (the argument comparison is skipped there, no gcc).
- Unsupported: using `argv[i]` as a string (printing, comparing) and other parsers such as `strtol`. `c2f`, `c2cpp` and others are unchanged.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は文字列としての `argv`、COBOL の SQL を使う Go 出力の確認、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `argv` as strings, checking the Go output for COBOL with SQL, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の argv を文字列として表示 / Printing C argv as strings

**日本語**
- `c2py` と `c2go` が `printf("%s", argv[i])` を変換する(直前の記録の「文字列としての `argv[i]` は未対応」のうち、表示は解消)。
- 実測(WSL): 見本 args.c を4通りの引数で実行し、gcc と、変換後の Python・Go の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc が無いため gcc 比較は飛ばす)。
- 未対応・未確認: 文字列の比較(`strcmp`)、`argv[i][j]`、文字列変数への代入。引数の数を超える `argv[i]` は C と結果が違う。

**English**
- `c2py` and `c2go` now convert `printf("%s", argv[i])`, resolving the printing part of the earlier "`argv[i]` as a string is unsupported".
- Verified on WSL: args.c run with four argument lists gives identical stdout from gcc, Python and Go. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported / unverified: string comparison (`strcmp`), `argv[i][j]`, assigning to string variables. An `argv[i]` beyond the argument count behaves differently from C.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `strcmp` による引数の比較、SQL を使う COBOL の Go 出力の確認、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: comparing arguments with `strcmp`, checking the Go output for COBOL with SQL, and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の strcmp による引数の比較 / Comparing C arguments with strcmp

**日本語**
- `c2py` と `c2go` が、引数と文字列定数の `strcmp(..) == 0`、`!= 0`、`!strcmp(..)` を `==` / `!=` に変換する。
- 実測(WSL): 見本 args.c を4通りの引数(`-v` や `x` を含む)で実行し、gcc と、変換後の Python・Go の標準出力が一致。単体111件と通し試験が成功。Windows の単体111件も成功(gcc 比較は飛ばす)。
- 未対応: 大小の比較(`strcmp(..) < 0`)、戻り値を変数に入れる形、文字配列や文字列変数、`strncmp`。

**English**
- `c2py` and `c2go` now convert `strcmp(..) == 0`, `!= 0` and `!strcmp(..)` between arguments and string literals into `==` / `!=`.
- Verified on WSL: args.c run with four argument lists (including `-v` and `x`) gives identical stdout from gcc, Python and Go. 111 unit tests and the end-to-end tests pass; the unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: ordering comparisons (`strcmp(..) < 0`), storing the result in a variable, character arrays or string variables, `strncmp`.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は SQL を使う COBOL の Go 出力の確認、文字列変数(`const char *`)の対応、PHP の実行確認(php-cli が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: checking the Go output for COBOL with SQL, string variables (`const char *`), and running PHP (needs php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 SQL を使う COBOL の変換結果を知らせる / Warn about converted COBOL that uses SQL

**日本語**
- 確認(WSL): SQL を使う COBOL の見本 sql1〜7 は go と rust-axum の両方でビルド・起動・呼び出しができるが、DB の実行先が未登録なので SQL 文は失敗する(例: `SQLCODE=-1`)。応答は 200 のまま。
- 追加: `pl2pl web` が、`EXEC SQL` を使うプログラム名と `set_sql_handler` での登録が必要なことを表示する。
- 試験: 単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。警告の表示は sql1 で確認。
- 未対応: 実 DB への接続コードの生成(`--db` を指定しても COBOL の SQL とはつながらない)。

**English**
- Checked on WSL: the SQL samples sql1 to sql7 build, start and answer with both go and rust-axum, but no database handler is registered, so SQL statements fail (for example `SQLCODE=-1`) while the response is still 200.
- Added: `pl2pl web` now names the programs using `EXEC SQL` and says a handler must be registered with `set_sql_handler`.
- Tests: 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there). The warning was checked with sql1.
- Unsupported: generating real database connection code (`--db` does not connect to COBOL SQL).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は C の文字列変数(`const char *`)の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: C string variables (`const char *`), and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の文字列変数を Python・Go へ変換 / C string variables to Python and Go

**日本語**
- `c2py` と `c2go` が、文字列定数か引数で初期化した `char *` 変数を変換する(代入、`printf` の `%s`、`strcmp` の一致・不一致)。
- 実測(WSL): 見本 strvar.c で gcc と、変換後の Python の標準出力が一致(通し試験。go がある環境では Go も比較)。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 対象外(TODO のまま): 添字、ポインタ演算、変数どうしの比較、文字配列(`char s[]`)、関数の引数や戻り値の文字列、`c2f` などほかの出力先。

**English**
- `c2py` and `c2go` now convert `char *` variables initialised with a string literal or a program argument (assignment, `printf` `%s`, equality tests with `strcmp`).
- Verified on WSL: for the sample strvar.c, gcc output matches the converted Python (end-to-end test; Go is compared too where go is installed). 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Still TODO: indexing, pointer arithmetic, comparing two variables, character arrays (`char s[]`), string parameters and return values, and other targets such as `c2f`.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は文字列を受け取る関数の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: functions taking strings, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の文字列を受け取る関数を Python・Go へ変換 / C functions taking strings to Python and Go

**日本語**
- `c2py` と `c2go` が、`const char *` / `char *` の引数を受け取る関数と、文字列定数を引数にした呼び出し文(`show("taro");`)を変換する。
- 実測(WSL): 見本 strfn.c で gcc と、変換後の Python・Go の標準出力が一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 未対応: 文字列の戻り値、添字、ポインタ演算、文字配列(`char s[]`)。`c2f` の文字列引数は未対応としてレポートに出す。

**English**
- `c2py` and `c2go` now convert functions with `const char *` / `char *` parameters, and call statements with string literal arguments (`show("taro");`).
- Verified on WSL: for the sample strfn.c, gcc output matches the converted Python and Go. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: string return values, indexing, pointer arithmetic, character arrays (`char s[]`). `c2f` reports string parameters as unsupported.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は文字列を返す関数の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: functions returning strings, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の文字列を返す関数を Python・Go へ変換 / C functions returning strings to Python and Go

**日本語**
- `c2py` と `c2go` が、`char *` / `const char *` を返す関数と、その戻り値を変数へ入れる・`printf` の `%s` に直接渡す書き方を変換する。
- 実測: 見本 strret.c で gcc と変換後の出力が WSL の通し試験で一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 未対応: `malloc` や `strdup` で作る文字列、添字、ポインタ演算、文字配列(`char s[]`)。`c2f` は文字列の戻り値を未対応としてレポートに出す。

**English**
- `c2py` and `c2go` now convert functions returning `char *` / `const char *`, including storing the result in a variable and passing it directly to `printf` `%s`.
- Verified: for the sample strret.c, gcc output matches the converted output in the WSL end-to-end test. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: strings built with `malloc` or `strdup`, indexing, pointer arithmetic, character arrays (`char s[]`). `c2f` reports string return values as unsupported.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は文字配列(`char s[]`)の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: character arrays (`char s[]`), and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の文字配列(char s[])を Python・Go へ変換 / C character arrays to Python and Go

**日本語**
- `c2py` と `c2go` が、文字列定数で初期化し、文字列全体としてだけ使う文字配列(`char name[] = "taro";`)を変換する。
- 実測: 見本 chararr.c で gcc と変換後の出力が WSL の通し試験で一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 未対応: 添字、`strcpy`・`sprintf`・`scanf` などで書き換える配列、`strlen`、初期値のない配列。配列を自作の関数の中で書き換える形は確認していない。

**English**
- `c2py` and `c2go` now convert character arrays that are initialised with a string literal and used only as whole strings (`char name[] = "taro";`).
- Verified: for the sample chararr.c, gcc output matches the converted output in the WSL end-to-end test. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: indexing, arrays modified through `strcpy`, `sprintf`, `scanf` and the like, `strlen`, arrays without an initialiser. Modifying an array inside your own function was not checked.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `strlen` の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `strlen`, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の strlen を Python・Go へ変換 / C strlen to Python and Go

**日本語**
- `c2py` と `c2go` が、文字列変数・文字列定数・引数の `strlen` を変換する。C と同じくバイト数を返す(日本語1文字は UTF-8 で3)。
- 実測: 見本 strlen.c で gcc と変換後の出力が WSL の通し試験で一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 未対応: 関数呼び出しの結果を直接 `strlen` に渡す形、`c2f` などほかの出力先。UTF-8 以外の引数の文字コードは確認していない。

**English**
- `c2py` and `c2go` now convert `strlen` of string variables, literals and arguments. It returns the byte length as in C (a Japanese character is 3 in UTF-8).
- Verified: for the sample strlen.c, gcc output matches the converted output in the WSL end-to-end test. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: passing a function call result directly to `strlen`, and other targets such as `c2f`. Non-UTF-8 argument encodings were not checked.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `strcpy`・`sprintf` の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `strcpy` and `sprintf`, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の strcpy を Python・Go へ変換 / C strcpy to Python and Go

**日本語**
- `c2py` と `c2go` が、初期値のない文字配列(`char s[64];`)へ `strcpy(s, x);` で書き込む形を文字列の代入にする(`x` は文字列定数・文字列変数・引数)。
- 実測: 見本 strcpy.c で gcc と変換後の出力が WSL の通し試験で一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 注意: C では配列の大きさを超える `strcpy` は壊れるが、変換後は切り詰めも停止もしない。
- 未対応: `sprintf`・`strcat`・`strncpy`、引数で受け取った配列への `strcpy`、添字を使う配列。

**English**
- `c2py` and `c2go` now turn `strcpy(s, x);` into a string assignment for uninitialised character arrays (`char s[64];`), where `x` is a literal, a string variable or a program argument.
- Verified: for the sample strcpy.c, gcc output matches the converted output in the WSL end-to-end test. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Note: an oversized `strcpy` corrupts memory in C; the converted code neither truncates nor stops.
- Unsupported: `sprintf`, `strcat`, `strncpy`, `strcpy` into array parameters, and indexed arrays.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `sprintf`・`strcat` の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `sprintf` and `strcat`, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の strcat を Python・Go へ変換 / C strcat to Python and Go

**日本語**
- `c2py` と `c2go` が、`strcpy` と同じ条件の文字配列への `strcat(s, x);` を連結に変換する。
- 実測: 見本 strcpy.c(strcat を追加)で gcc と変換後の出力が WSL の通し試験で一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 注意: C では配列の大きさを超えると壊れるが、変換後は切り詰めも停止もしない。
- 未対応: `sprintf`・`snprintf`・`strncpy`・`strncat`、引数で受け取った配列、添字を使う配列。

**English**
- `c2py` and `c2go` now convert `strcat(s, x);` into concatenation, under the same conditions as `strcpy`.
- Verified: for the sample strcpy.c (now using strcat), gcc output matches the converted output in the WSL end-to-end test. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Note: overflowing the array corrupts memory in C; the converted code neither truncates nor stops.
- Unsupported: `sprintf`, `snprintf`, `strncpy`, `strncat`, array parameters and indexed arrays.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `sprintf`・`snprintf` の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `sprintf` and `snprintf`, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の sprintf / snprintf を Python・Go へ変換 / C sprintf and snprintf to Python and Go

**日本語**
- `c2py` と `c2go` が、初期値のないローカルの文字配列への `sprintf`・`snprintf` を変換する。書式は `%s`・`%d`・`%%` だけ。`snprintf` は大きさが正の整数か `sizeof` の場合に、C と同じく大きさ-1 バイトへ切り詰める。
- 実測: 見本 sprintf.c で gcc と、変換後の Python・Go の出力が WSL の通し試験で一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 注意: `sprintf`・`strcpy`・`strcat` は配列の大きさを超えても切り詰めない。文字の途中で切れた日本語の表示が C と一致するかは未確認。
- 未対応: `%f`・`%ld`・幅や桁の指定、1行に収まらない呼び出し、戻り値を使う形、引数で受け取った配列、`strncpy`・`strncat`。

**English**
- `c2py` and `c2go` now convert `sprintf` and `snprintf` into uninitialised local character arrays. Only `%s`, `%d` and `%%` are supported. `snprintf` with a positive integer or `sizeof` size truncates to size-1 bytes as in C.
- Verified: for the sample sprintf.c, gcc output matches the converted Python and Go in the WSL end-to-end test. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Note: `sprintf`, `strcpy` and `strcat` never truncate on overflow. Truncation in the middle of a multi-byte character has not been compared with C.
- Unsupported: `%f`, `%ld`, width or precision, calls spanning several lines, using the return value, array parameters, `strncpy`, `strncat`.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `strncpy`・`strncat` の変換と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `strncpy` and `strncat`, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-04 C の strncpy / strncat を Python・Go へ変換 / C strncpy and strncat to Python and Go

**日本語**
- `c2py` と `c2go` が、初期値のないローカルの文字配列への `strncat` と `strncpy` を変換する。`strncat` の長さは正の整数か `sizeof(d)-strlen(d)-1`。`strncpy` は長さが配列より小さい整数か `sizeof(d)-1` で、次の行が同じ位置の `d[n] = '\0';` の場合だけ。
- 実測: 見本 strncpy.c で gcc と変換後の出力が WSL の通し試験で一致。単体112件と通し試験が WSL で成功。Windows の単体112件も成功(gcc 比較は飛ばす)。
- 未対応: 終端の行がない `strncpy`(TODO のまま)、変数の長さ、引数で受け取った配列、添字を使う配列。文字の途中で切れた日本語の表示は未確認。

**English**
- `c2py` and `c2go` now convert `strncat` and `strncpy` into uninitialised local character arrays. `strncat` takes a positive integer or `sizeof(d)-strlen(d)-1`. `strncpy` is converted only when the length is an integer smaller than the array or `sizeof(d)-1` and the next line is `d[n] = '\0';` at that position.
- Verified: for the sample strncpy.c, gcc output matches the converted output in the WSL end-to-end test. 112 unit tests and the end-to-end tests pass on WSL; the 112 unit tests also pass on Windows (gcc comparisons are skipped there).
- Unsupported: `strncpy` without the terminating line (left as TODO), variable lengths, array parameters and indexed arrays. Truncation in the middle of a multi-byte character is unverified.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`github.com/aon-co-jp/pl2pl` と `runo` を clone し、`runo/PORTING.md` の末尾を読んでください。次は `sprintf` の `%ld`・`%f`・幅指定と、PHP の実行確認(php-cli の導入許可が必要)です。pl2pl 最優先、確認不要、実測してから完了、秘密は書かない、新しい REST は作らない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。期限は 2026-12-04 07:00。
- English: Continuing. Clone `aon-co-jp/pl2pl` and `runo` and read the end of `runo/PORTING.md`. Next: `%ld`, `%f` and widths in `sprintf`, and running PHP (needs permission to install php-cli). pl2pl first, no confirmation needed, verify before claiming done, no secrets, no new REST, update the four docs in Japanese and English, commit, push and update the VPS each time, reply in Japanese. Deadline 2026-12-04 07:00.


## 2026-12-07 方針: REST は開発で使わない・利用者には勧めないが禁止もしない(pl2pl ほか変換系) / REST policy for the converters

**日本語**(ユーザー指示)
- 対象: pl2pl・COBOL_to・RFastAPI・RPoRea・RKintone(RACCESS)などの相互変換系。
- **私たちの開発では REST API を使わない**(原則。新規は Connect / Versionless のみ)。
- **利用者にも REST は勧めない**。ただし **pl2pl の利用者が REST を使うことは禁止ではなく、使えない仕様でもない**。生成物や変換結果で利用者が REST を選べる余地を残し、使う場合は自己責任の注意(本文の上限・待ち受け 127.0.0.1・認証)を添える。
- 未了: 生成物の REST 選択肢の明示、RKintone・RACCESS の変換の拡充。実測してから完了と書く。

**English** (user instruction)
- Scope: the converters (pl2pl, COBOL_to, RFastAPI, RPoRea, RKintone/RACCESS and similar).
- **We do not use REST APIs in our own development** (as a rule; new work is Connect / Versionless only).
- **We do not recommend REST to users either**, but **pl2pl users are not forbidden from using REST, and it is not unsupported**. Keep room in generated output for users to choose REST, with notes (body limits, bind to 127.0.0.1, authentication).
- Open: making the REST option explicit in generated output, and widening RKintone/RACCESS conversion. Verify before saying done.

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`aon-co-jp/pl2pl`・`RKintone`・`RFastAPI`・`RPoRea`・`COBOL_to`・`runo` を clone し、`runo/PORTING.md` の末尾を読んでください。相互変換を進めます。REST は開発で使わず利用者にも勧めませんが、pl2pl 利用者が使うことは禁止しません。確認不要、実測してから完了、秘密は書かない、毎回日英で README・CLAUDE・PORTING・POLICY を更新して commit・push・VPS 反映、返答は日本語のみ。
- English: Continuing. Clone `aon-co-jp/pl2pl`, `RKintone`, `RFastAPI`, `RPoRea`, `COBOL_to` and `runo`; read the end of `runo/PORTING.md`. Continue the cross-conversions. REST is not used in development and not recommended to users, but pl2pl users may use it. No confirmation needed, verify before claiming done, no secrets, update the four docs in Japanese and English each time, commit, push and update the VPS, reply in Japanese.

## 2026-12-07 serde_json の脆弱性通知(31リポジトリ)と JSON 置き換え方針 / serde_json advisories and JSON replacement plan

**日本語**(調査のみ・コード変更なし・停止時点)
- 通知: RUSTSEC-2026-0649(RawValue が検証を飛ばす)・RUSTSEC-2026-0650(信頼できない Value の解析でスタック溢れ)。serde_json 1.0.157 以上で修正。ほかに url 2.5.9・cookie 0.18.3・curve25519-dalek 5.1.0・libsqlite3-sys 0.39、メジャー更新(base64 0.23.1・wgpu 31・russh 0.66.1・wasapi 0.28・eframe/egui 0.38・npm 各種)。
- ユーザー指示: serde_json をやめ、RJSON・Rust・Rust+RPoem など高セキュリティ・高速な方式へ全面的に置き換える。
- 調査結果: 手元の `F:\` の約50クローンの Cargo.lock が 1.0.150/151/154(RJSON 自身も 1.0.150、`full` 機能が serde_json に依存)。未コミット変更のあるクローン(RPoem・RPoRea・Reaxt・open-bar など)は触らない。aruaru-llm・aruaru.tokyo・open-gitea は遅れていて pull しない。
- 段階案: (1) 直ちに `cargo update -p serde_json` 等で 1.0.157 以上へ(各 `cargo test` 後に push)、(2) RJSON の `full` から serde_json 依存を外し sonic-rs(`parse_secure_sonic`)と `light` を主にする、(3) 各リポジトリを順に `parse_secure` / sonic-rs へ移行(信頼できない入力は必ず上限つき)。(4) 上げられないものは version-control の `holds.toml` に理由と期限を記録。
- 未了: 上の (1)〜(4) すべて(着手前に停止)。

**English** (survey only, no code changed, stopped here)
- Notice: RUSTSEC-2026-0649 and -0650 (serde_json; fixed in 1.0.157+), plus url, cookie, curve25519-dalek, libsqlite3-sys and several major bumps.
- User direction: move away from serde_json to RJSON / Rust / Rust+RPoem-style, higher-security and faster handling.
- Findings: about 50 local clones under `F:\` lock serde_json 1.0.150/151/154 (RJSON itself too; its `full` feature depends on serde_json). Clones with uncommitted changes are left alone; lagging clones (aruaru-llm, aruaru.tokyo, open-gitea) are not pulled.
- Plan: (1) bump to 1.0.157+ now, testing each; (2) drop serde_json from RJSON's `full`, favouring sonic-rs and `light`; (3) migrate repositories in stages with size/depth/duplicate-key limits; (4) record unraisable items in `holds.toml`.
- Open: all of the above (stopped before starting).

**引っ越し可能な再開メッセージ / Portable resume message**
- 日本語: 前の続きです。`F:\runo\PORTING.md` 末尾「serde_json の脆弱性通知」を読み、手元クローン(未コミット変更なし)から順に serde_json を 1.0.157 以上へ更新して `cargo test`・push し、その後 RJSON の serde_json 依存除去と各リポジトリの移行を進めてください。未コミット変更・遅れたクローンは触らない。実測してから完了、秘密は書かない、新RESTなし、返答は日本語のみ。
- English: Continuing. Read "serde_json の脆弱性通知" at the end of `F:\runo\PORTING.md`; bump serde_json to 1.0.157+ in clean local clones first (test, push), then remove RJSON's serde_json dependency and migrate repositories. Leave dirty or lagging clones alone. Verify before done, no secrets, no new REST, reply in Japanese.

## RUNO — acceptance criteria / 判定基準

Distinguish network services from local build scripts when reporting the Python migration.

Python の移行状況はネットワークサービスとローカルのビルドスクリプトを分けて報告します。
