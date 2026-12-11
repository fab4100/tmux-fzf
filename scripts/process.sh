#!/usr/bin/env bash

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/.envs"

if [[ -z "$1" ]]; then
    if [ -x "$(command -v pstree)" ]; then
        action=$(printf "display\ntree\nterminate\nkill\ninterrupt\ncontinue\nstop\nquit\nhangup" | eval "$TMUX_FZF_BIN $TMUX_FZF_OPTIONS")
    else
        action=$(printf "display\nterminate\nkill\ninterrupt\ncontinue\nstop\nquit\nhangup" | eval "$TMUX_FZF_BIN $TMUX_FZF_OPTIONS")
    fi
else
    action="$1"
fi

[[ -z "$action" ]] && exit

content_raw="$(ps aux)"
header=$(echo "$content_raw" | head -n 1)
content=$(echo "$content_raw" | sed 1d)
FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --multi --header='$header'"
printf "$content" | eval "$TMUX_FZF_BIN $TMUX_FZF_OPTIONS" | while IFS= read -r ps_selected; do
    [[ -z "$ps_selected" ]] && continue
    pid=$(echo "$ps_selected" | awk -F ' ' '{print $2}')
    uid=$(ps --no-headers -l -p ${pid} | awk -F ' ' '{print $3}')
    _kill() { #{{{ _kill SIG PID UID
        if [ $3 = $(id -u) ]; then
            kill -s $1 $2
        else
            if [ -x "$(command -v sudo)" ]; then
                tmux split-window -v -l 30% -b -c '#{pane_current_path}' "bash -c 'sudo kill -s $1 $2'"
            elif [ -x "$(command -v doas)" ]; then
                tmux split-window -v -l 30% -b -c '#{pane_current_path}' "bash -c 'doas kill -s $1 $2'"
            fi
        fi
    } #}}}
    if [[ "$action" == "display" ]]; then
        if [[ "$(uname)" == "Linux" ]]; then
            cmd="htop"
            if [ ! -x "$(command -v htop)" ]; then
                cmd="top"
            fi
            tmux split-window -v -l 50% -b -c '#{pane_current_path}' "${cmd} -p $pid"
        else
            tmux split-window -v -l 50% -b -c '#{pane_current_path}' "top -pid $pid"
        fi
    elif [[ "$action" == "tree" ]]; then
        pstree -p "$pid"
    elif [[ "$action" == "terminate" ]]; then
        _kill TERM $pid $uid
    elif [[ "$action" == "kill" ]]; then
        _kill KILL $pid $uid
    elif [[ "$action" == "interrupt" ]]; then
        _kill INT $pid $uid
    elif [[ "$action" == "continue" ]]; then
        _kill CONT $pid $uid
    elif [[ "$action" == "stop" ]]; then
        _kill STOP $pid $uid
    elif [[ "$action" == "quit" ]]; then
        _kill QUIT $pid $uid
    elif [[ "$action" == "hangup" ]]; then
        _kill HUP $pid $uid
    fi
done
