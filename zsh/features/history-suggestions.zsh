# `zing_prefix_history` strategy for `./autosuggestions.zsh`
# Suggest history, shorter forms of a command first
# With `foo` and `foo --bar`, `fo` suggests `foo`, then `foo --bar`
# Skips history that completes the current word to a path since removed
# Builds on the plugin's own history strategy, an internal of 0.7.1

# Whether $2 completes the word being typed in $1 to a missing path
# Only words with a / whose first part exists count as paths, so URLs,
# flake refs and branches like feat/x are left alone
_zing_history_stale() {
  [[ $1 == *[^[:space:]] || $1 == *\\[[:space:]] ]] || return 1
  local -a typed=(${(z)1}) words=(${(z)2})
  (( $#typed > 1 )) || return 1

  local file=${(Q)words[$#typed]}
  [[ $file == */* ]] || return 1
  [[ $file == '~/'* ]] && file=$HOME/${file#'~/'}
  local first=${file%%/*}
  [[ -z $first || -e $first ]] || return 1
  [[ ! -e $file ]]
}

# Most recent of the history entries after $1 that isn't stale, in $REPLY
_zing_history_fresh() {
  setopt local_options extended_glob
  local buf=$1 entry
  shift
  for entry; do
    [[ -n $ZSH_AUTOSUGGEST_HISTORY_IGNORE &&
      $entry == ${~ZSH_AUTOSUGGEST_HISTORY_IGNORE} ]] && continue
    _zing_history_stale "$buf" "$entry" && continue
    REPLY=$entry
    return
  done
  return 1
}

_zsh_autosuggest_strategy_zing_prefix_history() {
  _zsh_autosuggest_strategy_history "$1"
  local recent=$suggestion
  [[ -n $recent ]] || return

  local -a matches=(${(M)history:#${(b)1}?*})
  if _zing_history_stale "$1" "$recent"; then
    suggestion=
    _zing_history_fresh "$1" "$matches[@]" || return
    recent=$REPLY
    suggestion=$recent
  fi

  local -i i
  for (( i = $#1 + 1; i < $#recent; i++ )); do
    [[ $recent[i+1] == ' ' && $recent[i] != ' ' ]] || continue
    if (( ${matches[(Ie)${recent[1,i]}]} )); then
      suggestion=${recent[1,i]}
      return
    fi
  done
}
