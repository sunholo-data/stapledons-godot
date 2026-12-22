#!/bin/zsh
# Tern input framer (spike, tools/play/stapledon-tern.example): reads the terminal raw and writes one
# line per input to stdout, for `make play MODE=tern`, which reads its input a line at a time.
#
# Why: Tern (the terminal) answers the game's Tern Surface Protocol (TSP) on the pty's input as APC
# strings, ESC _ tsp;<verb>;<json> ESC \, with no newline after them. std/terminal's readEvent
# (AILANG v1.0.0) rejects ESC _ ("unsupported escape sequence"), and readLineOpt waits for a newline
# a click never sends, so a click would sit unread until the next Enter. Reported upstream
# (ailang messages, 2026-12-20); this framer goes when readEvent hands APC strings to the program.
#
# Lines (bytes as decimal numbers, so no byte of a key can break the line):
#   k 49 50     key bytes, as read: one key or several (a fast double tap, a paste); CSI sequences whole
#   e {json}    a TSP event (a click, an ack, a resize)
#   r {json}    a TSP reply (the hello reply)
#   t           a tick: TERN_TICK_MS (default 200) ms with no input; the game's digit window and polls
# It reads /dev/tty itself (the launcher sets the tty to -icanon -echo -isig), and stops when the
# game closes the pipe or the tty goes away.
emulate -L zsh
unsetopt multibyte
zmodload zsh/system || exit 1
tick=$(( ${TERN_TICK_MS:-200} / 1000.0 ))
exec {tty}</dev/tty || exit 1
buf=
emit() { print -r -- "$1" || exit 0 }
bytes() {
  local s=$1 out=k i c
  for (( i = 1; i <= ${#s}; i++ )); do c=${s[i]}; out+=" $(( #c ))"; done
  emit "$out"
}
while true; do
  chunk=
  sysread -t $tick -s 4096 -i $tty chunk
  case $? in
    0) ;;
    4) [[ -z $buf ]] && { emit t; continue } ;;
    *) exit 0 ;;
  esac
  buf+=$chunk
  while [[ -n $buf ]]; do
    if [[ $buf == $'\e_'* ]]; then
      # A TSP string: wait for its ST (ESC \); anything else after ESC _ is not ours and is dropped.
      [[ $buf == *$'\e\\'* ]] || { (( ${#buf} > 1048576 )) && buf=; break }
      msg=${buf%%$'\e\\'*}
      buf=${buf#*$'\e\\'}
      msg=${msg#$'\e_'}
      case $msg in
        tsp\;e\;*) emit "e ${msg#tsp;e;}" ;;
        tsp\;r\;*) emit "r ${msg#tsp;r;}" ;;
      esac
    else
      # Keys up to the next TSP string (or all of them).
      pre=${buf%%$'\e_'*}
      buf=${buf#$pre}
      bytes "$pre"
    fi
  done
done
