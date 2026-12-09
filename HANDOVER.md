Updated: 2026-12-09

---

## 1. 完了したこと（Done）

再設計（正本は `docs/MODERNIZATION_PLAN.md`）は、P0〜P4 の切り替えと、P5 の 2 回の測定まで終わりました。

- **P0〜P4（2026-10-15）**: ルール 4 ファイル、エージェント、guard、シェルのスクリプトに作り直し、`~/.mantra/live` からライブ設定に張った。詳細は計画の §11。
- **切り替え後に足したもの**
  - 2026-10-15〜16: guard の誤検知の修正（値なしの `core.hooksPath` の読み取り、サブシェルの閉じ括弧、引用符の中の文字列、`git -C <dir>` の読み取り）。
  - 2026-11-04: pstack を固定の版で取り込み、その上に `nil-mode` スキルを載せた（#71、#72）。
  - 2026-11-10: haiku の `Explore` を追加（#73）。`CLAUDE.md` に verify コマンドを書いた。
  - 2026-11-16: grill-first、`excuse-check` の Stop フック、`grilling` と `grill-me` スキル（#74〜#77）。
- **P5 の測定**: 1 回目は 2026-11-10、2 回目は 2026-12-09（#78）。結果は計画の §11。
- **測定のあとの変更（2026-12-09、#79）**
  - H1: planner をやめた（`agents/planner.md` を削除）。計画はメインセッションが書く。
  - H2: 実装はメインセッションを既定にした。sonnet への委譲は、独立した部分を並列に進められるときに限る。
  - 計画のフェーズ間ゲートを、完成したものへの完了チェックに寄せた。ゲートは、あとから戻せない所にだけ置く。
  - PR を ready にする前の verify は、最終 diff で 1 回通っていれば足りる。
  - きっかけは Anthropic の記事「Unhobbling agent harnesses」（2026-12-08）。H1 と H2 は測定の数字で決めた。

## 2. いまの状態（State）

- main は #79 のマージ（`6d04224`）まで進んでいる。CI（validate）は #79 の head で通った。
- **#79 はライブ設定にまだ反映していない。** 反映するのは `scripts/deploy.sh` を実行したとき。実行すると `~/.claude/agents/planner.md` のリンクが外れる（`install.sh` の退役リンクの処理。実機では未確認）。
- すでに起動しているセッションは、再起動するまで前のルールで動く。
- 常時読み込むルールは 110 行・8,036 バイト。`tests/verify.test.sh` が検査中に約 118 バイトを足すので、実質の上限は 8,074 バイトあたり。次に足すときは、何かを削る。
- エージェントは 4 体: `code-reviewer`、`security-reviewer`、`mob-critic`（sonnet）と `Explore`（haiku）。
- 次の 3 つは 2026-10-15 の引き継ぎに書かれていた項目で、その後どうなったかはこの更新では確かめていない。
  - 開発用 `~/src/mantra` の `core.hooksPath` を `githooks` にしたか。
  - `~/.mantra/generated` を残しているか。
  - 使い終えた worktree とマージ済みブランチを消したか。

## 3. 決定事項（Decisions）

- 案 A′（縮小して作り直す）。ルールは合計 200 行・8KB まで。
- 新しいモデルが出たら、`/doctor prompt-audit` を実行し、「消すとミスが起きるか」で 1 行ずつ見直す。
- 測定のあとにルールを変えたら、変更前の文・根拠・戻し方を `docs/redesign/rules-mapping.md` の「測定後に変えた行」に書く。
- レビュー役 3 体は残す。コードを変更したセッションの 96% で、頼まれずに起動している。
- 戻すときは、`p4/` のバックアップとタグ `pre-redesign` を使う。pre-P0 の settings.json は戻さない（p-judge が復活し、`cleanupPeriodDays` が消えるため）。planner は `git log -- agents/planner.md` の直前の版から戻す。

## 4. 次にやること（Next）

1. `scripts/deploy.sh` を実行して #79 をライブ設定に反映する（ユーザーが実行する）。
2. 次に測るとき:
   - H1・H2・ゲートを同時に変えたので、どれが効いたかは分けられない。記録にそう書く。
   - §8 の 4 つ目の指標（ゲートの記載 100%）は、「完了チェックと、戻せない所のゲート」として読む。
   - H2 の変更が効いたかは、実装の委譲の件数と、手直しの往復で見る（12-09 は新しい順 20 件中 18 件に手直し）。
3. `/insights` を実行する。§8 の 5 つ目の指標（バージョンの取り違え、頼んでいない範囲の変更）は、2 回とも未測定で、比べる値がまだ無い。
4. レビュー役に opus を渡したのが 12-09 の測定で 32 回あった。「取り返しのつかない変更のときだけ」という決まりに合っているかは、まだ見ていない。
5. 「2. いまの状態」の未確認の 3 つを確かめ、済んでいれば消す。

## 5. 罠・注意点（Pitfalls）

- **root で動く環境では `tests/excuse-check.test.sh` が 1 件落ちる**: 「transcript unreadable」のケース。クラウドのコンテナ（root）では main でも落ち、CI では通る。root は権限を外したファイルも読めるため、と見ている（原因は未確認）。
- **ルールの容量**: 上の「いまの状態」のとおり、余裕は 40 バイトほど。足すと `tests/verify.test.sh` の pstack-models のケースが先に落ちる。
- **番兵**: `scripts/verify.sh` の `SENTINELS` にある文言は、ルールから消すと verify が落ちる。文言を変えるときは、`scripts/verify.sh` と `tests/verify.test.sh` を一緒に直す。
- **`core.hooksPath` の変更は guard が拒否する**: 設定するのはユーザー。読み取りは `git config core.hooksPath` と `git config --get core.hooksPath` が通る。
- **`~/.codex` を消さない**: `~/.claude/skills` のうち 6 つは `~/.codex/skills` へのリンクになっている（2026-10-15 時点）。
- **クラウドのセッションからは transcript が読めない**: 測定はユーザーのマシンのローカルセッションで行う。

## 6. 重要リンク・参照（References）

- `docs/MODERNIZATION_PLAN.md`（§7 切り替え、§8 測り方、§11 実施記録と 2 回の測定）
- `docs/redesign/rules-mapping.md`（旧ルールとの対応、「測定後に変えた行」）
- `docs/redesign/pstack-layer.md`（pstack と nil-mode の分担）
- PR #63（計画）、#65〜#67（P1〜P3）、#71〜#77（pstack 層、Explore、grill-first、excuse-check）、#78（8 週後の測定）、#79（測定のあとの変更）
- タグ `pre-redesign`
- Anthropic「Unhobbling agent harnesses」: https://claude.dev/blog/unhobbling-agent-harnesses/
