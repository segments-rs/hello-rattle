#!/bin/sh
# SPDX-FileCopyrightText: 2026 Andrii Co.
# SPDX-License-Identifier: PolyForm-Small-Business-1.0.0
#
# ./test-image.sh [IMAGE]: runs the image and compares what it prints, byte for byte.
set -u
image=${1:-hello-rattle}
out=$(mktemp) want=$(mktemp) failed=0
trap 'rm -f "$out" "$want"' EXIT

# expect STATUS OUTPUT [ARGUMENT..]: the exit status, and standard output as printf takes it.
expect() {
    status=$1 text=$2
    shift 2
    docker run --rm "$image" "$@" > "$out" 2>/dev/null
    got=$?
    printf "$text" > "$want"
    if [ "$got" -eq "$status" ] && cmp -s "$out" "$want"; then
        echo "ok    hello-rattle $*"
    else
        echo "FAIL  hello-rattle $*: status $got, not $status, and it printed: $(cat "$out")"
        failed=1
    fi
}

# Command substitution drops a final newline, so put it back.
note=$(printf 'Earthlings - Unicode Transformation Format \342\200\223 8-bit\n'; printf x); note=${note%x}
json=$(printf 'Synthetics - JavaScript Object Notation\n'; printf x); json=${json%x}
proto=$(printf 'Synthetics - Protobuf Text Format\n'; printf x); proto=${proto%x}
xml=$(printf 'Synthetics - Extensible Markup Language\n'; printf x); xml=${xml%x}
expect 0 "${note}hello world\n${json}"'{"hello":"world"}'"\n${proto}"'action: "hello"\nwho: "world"\n'"${xml}"'<greeting><action>hello</action><who>world</who></greeting>\n'
expect 0 "${note}hello Ada\n${json}"'{"hello":"Ada"}'"\n${proto}"'action: "hello"\nwho: "Ada"\n'"${xml}"'<greeting><action>hello</action><who>Ada</who></greeting>\n' --who Ada
expect 0 "${note}I'm sorry Dave\n${json}"'{"I'\''m sorry":"Dave"}'"\n${proto}"'action: "I'\''m sorry"\nwho: "Dave"\n'"${xml}"'<greeting><action>I'\''m sorry</action><who>Dave</who></greeting>\n' --action "I'm sorry" --who Dave
expect 0 "${note}greet Ada\n${json}"'{"greet":"Ada"}'"\n${proto}"'action: "greet"\nwho: "Ada"\n'"${xml}"'<greeting><action>greet</action><who>Ada</who></greeting>\n' --action greet --who=Ada
expect 0 "${note}hello \"},{\"\n${json}"'{"hello":"\\"},{\\""}'"\n${proto}"'action: "hello"\nwho: "\\"},{\\""\n'"${xml}"'<greeting><action>hello</action><who>"},{"</who></greeting>\n' --who '"},{"'
expect 2 '' --who 'two
lines'
expect 0 '' --help
expect 2 '' --whom Ada

# inside STATUS COMMAND: the same in the image's own shell, with nothing on standard output.
inside() {
    if [ "$(docker run --rm --entrypoint sh "$image" -c "$2 2>/dev/null; echo \$?" 2>/dev/null)" = "$1" ]; then
        echo "ok    $2"
    else
        echo "FAIL  $2 has to print nothing and end with status $1"
        failed=1
    fi
}

# A byte that isn't UTF-8. From out here, Docker would replace it before the program sees it.
inside 2 'hello-rattle --who "$(printf "\\377")"'
# A full disk: the write fails.
inside 1 'hello-rattle > /dev/full'
exit $failed
