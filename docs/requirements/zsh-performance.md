# zsh の速度に関する改善前の分析と検証結果

対象は改善前の macOS の ~/.zshrc とその読み込み先。以下の相対パスは zsh/ を基準とする。行番号は変更前のもの。

## 初回表示まで

- ~/.zshrc:30（生成元は private_dotfiles/nix/home-manager/modules/home/common.nix:59）が毎回 git wt --init zsh を実行する。続く common/standard.zsh:123–128 でも初期化コードを読む。キャッシュが新しくても外部コマンドを省けず、再生成時は計2回起動する。entry/studio.zsh:4 にも同様の処理がある。一本化する際は生成失敗で空ファイルが残る場合も検証する。
- env/private.zsh:15–30 は dotenvx と対象ファイルがあれば起動時に同期で環境変数を読み込む。初回コマンドから変数が必要なので、遅延読み込みには注意する。
- common/standard.zsh:25–29,124 の期限判定は拡張グロブに依存する。判定時の EXTENDED_GLOB と実際に通る分岐を確認する。補完ディレクトリの追加（同:101、common/plugins.zsh:28）は compinit より後。順序変更時は補完候補の回帰も確認する。
- common/mise.zsh:7–27 と common/zeno.zsh:6–13 は同期初期化。mise は二重読み込み防止あり。common/plugins.zsh:11–61 では Pure は同期、入力候補、構文強調、fzf は遅延読み込み。
- ログイン時は ~/.zprofile:1,13 の Homebrew と OrbStack も対象に含める。

## 操作ごとの処理

- プロンプト表示前には env/private.zsh:25–30 が更新時刻を確認する。common/pure_pr_badge.zsh:48–69 の PR 取得はキャッシュ付きで非同期。通信時間を同期の待ち時間に加算しない。
- ディレクトリ変更時は common/functions.zsh:48–87 が最大99件の移動履歴を読み直して書き戻す。
- Ctrl+R は common/select-history.zsh:14–19 で履歴を展開して grep を通してから fzf を起動する。Tab は common/zeno.zsh:38–50 で有効時に zeno-completion を呼ぶ。

## 改善後の検証

macOS で `.claude/skills/verify-zsh/verify.sh` を使い、補完キャッシュのある状態で変更前後を交互に各5回測定した。数値はミリ秒の中央値。全試行でコマンド実行、移動先とログの一致、履歴からの再実行を確認した。

| 操作 | 変更前 | 変更後 |
|---|---:|---:|
| 通常起動 | 1398 | 961 |
| ログイン起動 | 1437 | 988 |
| 空 Enter（通常） | 43 | 33 |
| 空 Enter（ログイン） | 43 | 35 |
| cd の初回 Tab | 1605 | 10 |
| cd の2回目の Tab | 106 | 6 |
| cd | 45 | 39 |
| Ctrl+R | 26 | 22 |

キャッシュの期限判定時だけ拡張グロブを有効にした。cd のパスに直接一致するディレクトリがある場合は標準補完を優先する。別途、nihongo から日本語ディレクトリに移動できることも確認した。履歴検索には短い検証用履歴を使った。

起動時の git-wt の直接実行と dotenvx の同期読み込みは維持した。単独での削減効果は未測定。
