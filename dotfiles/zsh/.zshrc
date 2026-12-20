# Your own commands come before the system ones.
typeset -U path PATH   # no duplicates
path=(~/.local/bin ~/.npm-global/bin $path)

# ============================================================
# .zshrc — Veonar's defaults, no framework
# Your own settings go into ~/.config/veonar/zshrc, loaded at the end.
# ============================================================


# ------------------------------------------------------------
# HISTORY
# ------------------------------------------------------------
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
HISTTIMEFORMAT="%Y-%m-%d %H:%M:%S  "  # timestamp format for history entries

setopt HIST_IGNORE_DUPS       # don't record duplicate of the previous command
setopt HIST_IGNORE_ALL_DUPS   # remove older duplicate entries from history
setopt HIST_FIND_NO_DUPS      # don't show dupes when searching
setopt HIST_IGNORE_SPACE      # don't record commands starting with a space
setopt HIST_REDUCE_BLANKS     # remove superfluous blanks
setopt SHARE_HISTORY          # share history across all sessions immediately
setopt APPEND_HISTORY         # append rather than overwrite history file
setopt INC_APPEND_HISTORY     # write to history file immediately, not on shell exit
setopt INTERACTIVE_COMMENTS   # # character comments fix


# ------------------------------------------------------------
# GENERAL OPTIONS
# ------------------------------------------------------------
setopt AUTO_CD                # type a directory name to cd into it
setopt CORRECT                # suggest corrections for mistyped commands
setopt NO_BEEP                # silence all bells
setopt EXTENDED_GLOB          # extended globbing patterns
setopt NULL_GLOB              # don't error on no glob match, just return nothing


# ------------------------------------------------------------
# COMPLETION
# ------------------------------------------------------------
autoload -Uz compinit
compinit

setopt MENU_COMPLETE          # auto-select first completion on tab
setopt COMPLETE_IN_WORD       # complete from both ends of a word
setopt ALWAYS_TO_END          # move cursor to end after completion

zstyle ':completion:*' menu select                    # arrow-key navigable menu
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'  # case-insensitive matching
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"  # colorize completion list
zstyle ':completion:*' group-name ''                  # group completions by type
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'
zstyle ':completion::complete:*' gain-privileges 1    # complete sudo commands


# ------------------------------------------------------------
# PROMPT — vcs_info for git, green=clean red=dirty
# ------------------------------------------------------------
autoload -Uz vcs_info add-zsh-hook

# only enable git
zstyle ':vcs_info:*' enable git

# check for untracked/uncommitted changes (enables %u and %c)
zstyle ':vcs_info:*' check-for-changes true
zstyle ':vcs_info:git:*' unstagedstr 'dirty'

# format when repo is dirty (red branch)
zstyle ':vcs_info:git:*' formats       ' %F{red}(%b)%f'
# format when repo is clean (green branch)
zstyle ':vcs_info:git:*' actionformats ' %F{green}(%b|%a)%f'

# update vcs_info color before each prompt — green=clean, red=dirty
function _vcs_info_precmd() {
    if [[ -n $(git status --porcelain 2>/dev/null) ]]; then
        zstyle ':vcs_info:git:*' formats ' %F{red}(%b)%f'
    else
        zstyle ':vcs_info:git:*' formats ' %F{green}(%b)%f'
    fi
    vcs_info
}
add-zsh-hook precmd _vcs_info_precmd

# reset broken terminal state after each command (fixes garbled output
# when a program crashes mid-escape-sequence)
function _reset_broken_terminal() {
    printf '%b' '\e[0m\e(B\e)0\017\e[?5l\e7\e[0;0r\e8'
}
add-zsh-hook precmd _reset_broken_terminal

setopt PROMPT_SUBST

# clear RPROMPT — prevent zsh from showing cwd on the right
RPROMPT=''

# vi mode indicator — $ color changes based on current keymap
# insert mode: white, normal mode: red
VI_MODE_INDICATOR='%F{white}$%f'

# cursor shapes (DECSCUSR):
# 0=blinking block  1=blinking block  2=steady block
# 3=blinking under  4=steady under    5=blinking bar  6=steady bar
VI_MODE_CURSOR_INSERT=6   # steady bar   — insert mode
VI_MODE_CURSOR_NORMAL=2   # steady block — normal mode
VI_MODE_CURSOR_VISUAL=2   # steady block — visual mode

function _vi_set_cursor() {
    printf $'\e[%d q' "${1}"
}

# wrap visual-mode so v still works AND vv can coexist cleanly
function _visual-mode() {
    _vi_set_cursor $VI_MODE_CURSOR_VISUAL
    zle .visual-mode
}
zle -N visual-mode _visual-mode

# zle-keymap-select — fires on every mode switch
function zle-keymap-select {
    case $KEYMAP in
        vicmd)      VI_MODE_INDICATOR='%F{red}$%f'
                    _vi_set_cursor $VI_MODE_CURSOR_NORMAL ;;
        viins|main) VI_MODE_INDICATOR='%F{white}$%f'
                    _vi_set_cursor $VI_MODE_CURSOR_INSERT ;;
    esac
    zle reset-prompt
}
zle -N zle-keymap-select

# zle-line-init — fires on new prompt line, always start in insert mode
function zle-line-init {
    VI_MODE_INDICATOR='%F{white}$%f'
    _vi_set_cursor $VI_MODE_CURSOR_INSERT
    zle reset-prompt
}
zle -N zle-line-init

# zle-line-finish — reset cursor when shell loses focus / command runs
function zle-line-finish {
    _vi_set_cursor $VI_MODE_CURSOR_INSERT
}
zle -N zle-line-finish

# prompt: [user@host ~/path] (branch) $
# gruvbox colors:
#   #b8bb26 (bright green)   — username (normal user)
#   #d5c4a1 (fg2, warm gray) — hostname (normal user)
#   #fb4934 (bright red)     — username + hostname (root)
#   #ffffff (white)          — @ symbol and brackets
#   #83a598 (bright blue)    — path
if [[ $EUID -eq 0 ]]; then
    _USER_COLOR='#fb4934'
    _HOST_COLOR='#fb4934'
else
    _USER_COLOR='#b8bb26'
    _HOST_COLOR='#d5c4a1'
fi

PROMPT='%F{white}[%f%F{$_USER_COLOR}%n%f%F{white}@%f%F{$_HOST_COLOR}%m%f %F{#83a598}%~%f%F{white}]%f${vcs_info_msg_0_} ${VI_MODE_INDICATOR} '


# ------------------------------------------------------------
# FZF
# ------------------------------------------------------------
# source fzf keybindings and completion if installed via pacman
[[ -f /usr/share/fzf/key-bindings.zsh ]]  && source /usr/share/fzf/key-bindings.zsh
[[ -f /usr/share/fzf/completion.zsh ]]    && source /usr/share/fzf/completion.zsh

export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'
# use fd if available (respects .gitignore, faster than find)
command -v fd &>/dev/null && export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'


# ------------------------------------------------------------
# PLUGINS — installed via pacman
# source order matters: autosuggestions before syntax-highlighting
# ------------------------------------------------------------
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] \
    && source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] \
    && source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# autosuggestion style — subtle, not distracting
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#7c6f64'   # gruvbox bg4, fits dark theme
ZSH_AUTOSUGGEST_STRATEGY=(history completion)   # history first, then completion fallback


# ------------------------------------------------------------
# KEYBINDINGS — vi mode
# must come AFTER plugins are sourced — zsh-syntax-highlighting
# re-wraps ZLE widgets and will silently clobber bindings set before it
# ------------------------------------------------------------
bindkey -v
bindkey -M viins '^?' backward-delete-char   # backspace deletes freely across lines
bindkey -M viins '^H' backward-delete-char   # ctrl-h / some terminals' backspace
bindkey -M viins '^W' backward-kill-word      # ctrl-w across the whole line
bindkey -M viins '^U' backward-kill-line      # ctrl-u clears whole line

# key sequence timeout — balance between fast ESC and vv double-press
# 1  (10ms)  = ESC instant but vv impossible
# 15 (150ms) = ESC still snappy, vv comfortably pressable
# 40 (400ms) = OMZ default, ESC feels laggy
export KEYTIMEOUT=20

# edit current command line in $EDITOR with vv in normal mode
# v is wrapped as a proper widget above so vv is distinguishable
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M vicmd 'vv' edit-command-line

# disable : (ex mode) in normal mode — useless in terminal context
bindkey -M vicmd ':' undefined-key

# up/down arrow and j/k — history navigation, cursor at end of line
# using up-line-or-history which doesn't suffer from prefix state reset
function _up-line-or-history-end() {
    zle up-line-or-history
    zle end-of-line
}
function _down-line-or-history-end() {
    zle down-line-or-history
    zle end-of-line
}
zle -N _up-line-or-history-end
zle -N _down-line-or-history-end

bindkey '^[[A'          _up-line-or-history-end    # up arrow
bindkey '^[[B'          _down-line-or-history-end  # down arrow
bindkey -M viins '^[[A' _up-line-or-history-end
bindkey -M viins '^[[B' _down-line-or-history-end
bindkey -M vicmd 'k'    _up-line-or-history-end    # k in normal mode
bindkey -M vicmd 'j'    _down-line-or-history-end  # j in normal mode

# ctrl+right/left — jump word (insert mode)
bindkey -M viins '^[[1;5C' forward-word
bindkey -M viins '^[[1;5D' backward-word

# delete key (insert mode)
bindkey -M viins '^[[3~' delete-char

# ctrl+r — fzf history search works in insert mode
bindkey -M viins '^R' fzf-history-widget


# ------------------------------------------------------------
# ENVIRONMENT
# ------------------------------------------------------------
export EDITOR=nvim
export VISUAL=nvim
export PAGER=less               # everything else
export MANPAGER='nvim +Man!'    # man pages: neovim's built-in viewer
export GIT_PAGER=bat            # git: syntax-highlighted
export LESS='-R --quit-if-one-screen'

# colored output
export CLICOLOR=1
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias ip='ip --color=auto'
alias ipa='ip --color=auto -br address'


# ------------------------------------------------------------
# ALIASES
# ------------------------------------------------------------

# navigation
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# listing
alias ll='ls -lah --color=auto'
alias la='ls -A --color=auto'
alias l='ls -CF --color=auto'

# safety nets
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'

# editors
alias v='nvim'
alias vi='nvim'
alias vim='nvim'

# git
alias g='git'
alias gs='git status'
alias ga='git add'
alias gaa='git add -A'
alias gc='git commit'
alias gca='git commit -a'
alias gp='git push'
alias gpl='git pull'
alias gl='git log --oneline --graph --decorate'
alias gd='git diff'

# system
alias pacup='sudo pacman -Syu'
alias pacin='sudo pacman -S'
alias pacse='pacman -Ss'
alias pacrm='sudo pacman -Rns'

# misc
alias reload='source ~/.zshrc'
alias path='echo $PATH | tr ":" "\n"'
alias ports='ss -tulnp'
alias n='nerdctl'

# python venv
alias mkvenv="python -m venv venv && source venv/bin/activate"
alias activate="source venv/bin/activate"

# networking
alias wifi-rescan="sudo nmcli d wifi rescan"

# ranger — cd into last visited directory on exit
alias ranger="ranger_cd"

function ranger_cd() {
    temp_file="$(mktemp -t "ranger_cd.XXXXXXXXXX")"
    command ranger --choosedir="$temp_file" -- "${@:-$PWD}"
    if chosen_dir="$(cat -- "$temp_file")" && [ -n "$chosen_dir" ] && [ "$chosen_dir" != "$PWD" ]; then
        cd -- "$chosen_dir"
    fi
    rm -f -- "$temp_file"
}

# insist-ssh — retry ssh until connection succeeds
function insist-ssh() {
  while true; do
    ssh "$@" && break
    echo "Connection failed. Retrying in 5 seconds..."
    sleep 5
  done
 }
compdef insist-ssh=ssh


# ------------------------------------------------------------
# ZOXIDE — smart cd, replaces cd entirely
# install: pacman -S zoxide
# ------------------------------------------------------------
if command -v zoxide &>/dev/null; then
    # use pwd hook instead of chpwd to avoid double ls
    eval "$(zoxide init zsh --cmd cd --hook pwd)"
fi

# chpwd hooks — registered via add-zsh-hook so they stack cleanly

# ls -a on every directory change
function _chpwd_ls() {
    ls -a --color=auto
}
add-zsh-hook chpwd _chpwd_ls


# ------------------------------------------------------------
# DIRSTACK — persistent recent directories
# list with: d
# jump with: cd -, cd -1, cd -2 ... or aliases -, 1, 2, 3
# ------------------------------------------------------------
DIRSTACKFILE="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/dirs"

# create cache dir if it doesn't exist
[[ -d "${DIRSTACKFILE:h}" ]] || mkdir -p "${DIRSTACKFILE:h}"

# restore dirstack from last session
if [[ -f "$DIRSTACKFILE" ]] && (( ${#dirstack} == 0 )); then
    dirstack=("${(@f)"$(< "$DIRSTACKFILE")"}")
fi

# persist dirstack on every directory change
function _chpwd_dirstack() {
    print -l -- "$PWD" "${(u)dirstack[@]}" > "$DIRSTACKFILE"
}
add-zsh-hook chpwd _chpwd_dirstack

DIRSTACKSIZE=20

setopt AUTO_PUSHD        # make cd push old dir onto dirstack automatically
setopt PUSHD_SILENT      # don't print dirstack after pushd/popd
setopt PUSHD_TO_HOME     # pushd with no args goes home, like cd
setopt PUSHD_IGNORE_DUPS # no duplicate entries in dirstack
setopt PUSHD_MINUS       # invert +/- operators (cd -1 = most recent)

# d — list recent dirs with index numbers
function d() {
    if [[ -n $1 ]]; then
        dirs "$@"
    else
        dirs -v | head -20
    fi
}

# jump to dirstack entries by number — PUSHD_MINUS means -N is most recent
alias -- '-'='cd -'
alias -- '1'='cd -1'
alias -- '2'='cd -2'
alias -- '3'='cd -3'
alias -- '4'='cd -4'
alias -- '5'='cd -5'
alias -- '6'='cd -6'
alias -- '7'='cd -7'
alias -- '8'='cd -8'
alias -- '9'='cd -9'

command -v nerdctl &>/dev/null && source <(nerdctl completion zsh)


# ------------------------------------------------------------
# YOUR OWN SETTINGS — last, so they win over everything above
# ------------------------------------------------------------
if [[ -r ~/.config/veonar/zshrc ]]; then
    source ~/.config/veonar/zshrc
fi
