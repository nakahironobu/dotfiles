# ---- p10k instant prompt (fast startup) ----
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export PATH="$HOME/.local/bin:$PATH"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

# ---- 既定エディタ ----
# 未設定だと「外部エディタで開く」系（Claude Code の ctrl+x ctrl+e、git commit 等）が
# macOS の open にフォールバックし、public.html の既定ハンドラである Chrome が
# 起動してしまう。端末内で完結させるため明示する。
export EDITOR="nvim"
export VISUAL="nvim"

# ---- Antidote ----
source "$XDG_DATA_HOME/antidote/antidote.zsh"

ZSH_PLUGINS_TXT="$HOME/.zsh_plugins.txt"
ZSH_BUNDLE_ZSH="$XDG_CACHE_HOME/zsh/antidote_bundle.zsh"
mkdir -p "${ZSH_BUNDLE_ZSH:h}"

if [[ ! -f "$ZSH_BUNDLE_ZSH" || "$ZSH_PLUGINS_TXT" -nt "$ZSH_BUNDLE_ZSH" ]]; then
  antidote bundle < "$ZSH_PLUGINS_TXT" >| "$ZSH_BUNDLE_ZSH"
fi
source "$ZSH_BUNDLE_ZSH"

# ---- Powerlevel10k config ----
[[ -f "$HOME/.p10k.zsh" ]] && source "$HOME/.p10k.zsh"

# ---- Completion ----
autoload -Uz compinit
compinit -C

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

# ---- ペインのリサイズ直後に残るプロンプトのゴミを掃除する ----
# herdr はワークスペースのペインを暫定サイズで起動してから本来の幅にリサイズする
# （実測: cols=122 で spawn → 直後に 243 へ。~/.config/herdr/herdr-server.log の
# "pane.spawn.start" と "client resize" を突き合わせると追える）。
# この間に描かれたプロンプトは古い幅で折り返されたまま端末のグリッドに残り、
# 幅が広がった瞬間に折り返しが解けて「同じプロンプトが階段状に何個も並ぶ」表示になる。
# p10k のように右プロンプトと点線フィラーで行幅いっぱいを使う設定だと必ず踏む。
#
# zsh の既定は「プロンプトを描き直す」だけで、古い行が複数行に散っていると消せない。
# そこで、まだ1つもコマンドを実行していない間＝スクロールバックに失って困るものが
# 無い間だけ、幅が変わったら画面ごと消して描き直す。コマンドを1つでも実行したら
# 黙る（リサイズのたびに出力を消してしまわないように）。
if [[ -o interactive ]]; then
  autoload -Uz add-zsh-hook
  typeset -gi _resize_pristine=1 _resize_last_cols=$COLUMNS
  _resize_mark_used() { _resize_pristine=0 }
  add-zsh-hook preexec _resize_mark_used

  TRAPWINCH() {
    if (( _resize_pristine && _resize_last_cols != COLUMNS )) && zle; then
      zle .clear-screen
    fi
    _resize_last_cols=$COLUMNS
  }
fi

# ---- autosuggestions: 候補を部分的に受け入れる（→単語単位など） ----
bindkey '^f' autosuggest-accept   # Ctrl+Fで提案を丸ごと採用（好みで変更可）

# ---- コマンドラインを vim 操作にする（vi モード） ----
# Esc でノーマルモード → h j k l・w b・0 ^ $・dd cw x 等が使える。i / a で挿入に戻る。
# tmux の prefix が C-a のため行頭移動の C-a は tmux に取られるが、vi モードなら
# 「Esc → 0（行頭）/ $（行末）」で代用できるので C-a 不要。p10k がモード表示を出す。
bindkey -v
export KEYTIMEOUT=1                          # Esc の反応を速く（10ms）
# 挿入モードでも最低限の便利キーは残す（tmux 外での行頭/行末・履歴・補完受け入れ）
bindkey -M viins '^a' beginning-of-line
bindkey -M viins '^e' end-of-line
bindkey -M viins '^f' autosuggest-accept     # ↑の既存設定を vi モードでも維持
bindkey -M viins '^r' history-incremental-search-backward
bindkey -M viins '^p' up-line-or-history
bindkey -M viins '^n' down-line-or-history
bindkey -M vicmd '^f' autosuggest-accept

# ---- fzf-tab: プレビュー無し（高速のまま） ----
zstyle ':fzf-tab:*' fzf-preview ''

# ---- 補完のキャッシュ（体感を少し良くすることがある） ----
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "$XDG_CACHE_HOME/zsh/zcompcache"

# ---- eza のエイリアス設定 (managed block でカバーされるため最小限に) ----
alias projects='cd "/Users/hironobu/Library/CloudStorage/GoogleDrive-hironobu@nakafamily.com/その他のパソコン/マイ iMac/Desktop/Projects/"'
alias ayumi='cd "/Users/hironobu/Library/CloudStorage/GoogleDrive-hironobu@nakafamily.com/その他のパソコン/マイ iMac/Desktop/Ayumi/"'
alias manami='cd "/Users/hironobu/Library/CloudStorage/GoogleDrive-hironobu@nakafamily.com/その他のパソコン/マイ iMac/Desktop/Manami/"'

# --- eza aliases (managed) ---
alias ls='eza --classify'
alias ll='eza -lh --classify'
alias la='eza -lah --classify'
alias zl='eza -lh --classify'
alias za='eza -lah --classify'
alias zz='eza --tree --level=2 --classify'
alias zzz='eza --tree --level=3 --classify'
alias zzzz='eza --tree --level=4 --classify'

# --- direnv hook (managed) ---
if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook zsh)"
fi
export PATH=~/.npm-global/bin:$PATH

# --- SAPIX-sync aliases ---
# Mac → Ubuntu (192.168.10.134) 教材アップデート反映 & 運用
alias sapix-sync='~/Desktop/Projects/Infrastructure/SAPIX-sync/sync.sh'
alias sapix-status='~/Desktop/Projects/Infrastructure/SAPIX-sync/status.sh'
alias sapix-logs='~/Desktop/Projects/Infrastructure/SAPIX-sync/logs.sh'
alias sapix-restart='~/Desktop/Projects/Infrastructure/SAPIX-sync/restart.sh'
alias sapix-pull-records='~/Desktop/Projects/Infrastructure/SAPIX-sync/pull-records.sh'

# Google Drive マイドライブへの移動
alias google-my='cd "/Users/hironobu/Library/CloudStorage/GoogleDrive-hironobu@nakafamily.com/マイドライブ"'

# uv スタンドアロンインストーラの env（Homebrew 版 uv では存在しないので存在時のみ読み込む）
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# tmux Claude ワークスペース用スクリプト (cc-workspace.sh 等)
export PATH="$HOME/.config/tmux/scripts:$PATH"

# ---- projcmd: ~/Projects 横断コマンドランチャ（Ctrl-G）----
# 各プロジェクトの README/DEPLOY/CLAUDE.md・*.sh・pyproject・memory から
# 「演習アプリ起動／Ubuntuデプロイ／クロップ画面／PDF-OCR／M4へrsync」等を集めて
# fzf で絞り込み、選んだものを *実行せず* コマンドラインに書き出す（確認・編集してから Enter）。
#   Tab で複数選択 → && で連結 / Ctrl-R で再スキャン / 一覧は `projcmd list`
projcmd-widget() {
  local out
  out="$(projcmd pick --pwd "$PWD" < /dev/tty)" || { zle reset-prompt; return 0 }
  [[ -z "$out" ]] && { zle reset-prompt; return 0 }
  BUFFER="$out"
  CURSOR=${#BUFFER}
  zle reset-prompt
}
zle -N projcmd-widget
bindkey '^g' projcmd-widget
bindkey -M viins '^g' projcmd-widget
bindkey -M vicmd '^g' projcmd-widget

