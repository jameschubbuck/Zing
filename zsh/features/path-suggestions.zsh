# `zing_path` strategy for `./autosuggestions.zsh`
# Suggest paths, stopping where the candidates diverge
# With flake.lock and flake.nix, `cat f` suggests `cat flake.`

# Longest common prefix of the arguments, in $REPLY
_zing_common_prefix() {
  REPLY=$1
  shift
  local candidate
  for candidate; do
    while [[ ${candidate[1,$#REPLY]} != "$REPLY" ]]; do
      REPLY=${REPLY[1,-2]}
    done
  done
}

# Path to glob for the current word, unquoted, in $REPLY
# Skips bare directories, slow to read, /nix/store/ takes ~45ms
_zing_path_stem() {
  local word=$1
  # Backslash escapes are literal, anything else quoted or special is not
  local bare=${word//\\?/}
  [[ $word == -* || $bare == *[\\\'\"*?\[\]\$\`]* ]] && return 1
  [[ $word == */ ]] && return 1

  if [[ $word == '~/'* ]]; then
    REPLY=$HOME/${(Q)word#'~/'}
  else
    REPLY=${(Q)word}
  fi
}

_zsh_autosuggest_strategy_zing_path() {
  typeset -g suggestion=
  local buf=$1
  [[ $buf == *[^[:space:]] || $buf == *\\[[:space:]] ]] || return

  # Leave the command word to history, and comments alone
  local -a words=(${(z)buf})
  (( $#words > 1 )) || return
  [[ $words[1] == \#* ]] && return

  local last=$words[-1] stem
  [[ $buf == *"$last" ]] || return
  _zing_path_stem "$last" || return
  stem=$REPLY

  local -a matches=(${stem}*(N))
  (( $#matches )) || return

  local match
  if (( $#matches == 1 )); then
    match=$matches[1]
    [[ -d $match ]] && match+=/
  else
    _zing_common_prefix "$matches[@]"
    match=$REPLY
  fi

  # Extend the word as typed, escaping the rest to match
  local rest=${match:$#stem}
  [[ -n $rest ]] && suggestion=$buf${(q)rest}
}
