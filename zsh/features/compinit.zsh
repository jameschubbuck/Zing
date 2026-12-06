# Load completions from a dump, rebuilt only when $fpath changes
# A full compinit takes ~1.5s on NixOS, so a changed $fpath loads the old dump
# once while a forked job writes the new one

zmodload -F zsh/stat b:zstat
autoload -Uz compinit

() {
  _zing_completion_cache
  local cache=$REPLY
  [[ -d $cache ]] || zf_mkdir -p $cache
  local dump=$cache/zcompdump

  # Where each entry resolves and when it last changed
  # Store paths never change, but the profile links into them do
  local -a dirs=(${^fpath}(N-/:A)) mtimes
  (( $#dirs )) && zstat -A mtimes +mtime -- $dirs
  # Bump the leading number to rebuild every dump, e.g. after a bad one
  local sig="2 $ZSH_VERSION ${dirs:^mtimes}"

  if [[ -s $dump && -r $dump.sig && "$(<$dump.sig)" == "$sig" ]]; then
    compinit -C -d $dump
    return
  fi

  # Newest first, without the compiled copies and signatures
  local -a old=($cache/zcompdump(|-*)(N.om))
  old=(${old:#*.(zwc|sig)})
  if (( ! $#old )); then
    compinit -d $dump
    zcompile -R -- $dump
    print -r -- $sig >| $dump.sig
    return
  fi

  compinit -C -d $old[1]
  # Build beside the cache, so the dump, its .zwc and signature land together
  (
    # compinit adds to these rather than resetting them, so the old dump's
    # entries for since removed commands would carry over
    unset _comps _services _patcomps _postpatcomps _compautos
    local build=$cache/build.$$ stale
    # Builds whose shell has gone were interrupted, and are never finished
    for stale in $cache/build.<->(N/); do
      kill -0 ${stale##*.} 2>/dev/null || zf_rm -rf -- $stale
    done
    zf_mkdir -p $build
    compinit -d $build/zcompdump
    zcompile -R -- $build/zcompdump
    print -r -- $sig > $build/zcompdump.sig
    zf_rm -f -- $old ${^old}.zwc ${^old}.sig
    zf_mv -f -- $build/zcompdump.zwc $build/zcompdump $build/zcompdump.sig $cache/
    zf_rm -rf -- $build
  ) &>/dev/null &!
}

zmodload zsh/complist
