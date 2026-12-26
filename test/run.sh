#!/usr/bin/env bash
# What CI runs: the tests at -O0, -O2 and -O3, a program that depends on the package (test/consumer), which is run, and the
# examples, which are only built. The parts are independent and run side by
# side, up to the number of CPUs. Only failures and one summary line per part are printed.
#   test/run.sh                 everything
#   test/run.sh FILE.xl ...     the tests of these source files (and what they import), at -O0 only
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [ "$#" -gt 0 ]; then
  fail=0
  for file in "$@"; do
    if xl test --test "$file" >"$work/log" 2>&1; then
      echo "ok   $file $(grep -E "passed \([0-9]+ tests?\)" "$work/log")"
    else
      grep -m 30 -E "^(error|warning)|-->|<=======|panic|assert| FAIL|✗|x " "$work/log"
      fail=1
    fi
  done
  exit $fail
fi

cpus=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo "${NUMBER_OF_PROCESSORS:-2}")
xl pkg install || exit 1

# part NAME COMMAND...: runs the command with its output kept in $work/NAME
part() {
  local name=$1
  shift
  while [ "$(jobs -rp | wc -l)" -ge "$cpus" ]; do wait -n 2>/dev/null || sleep 1; done
  ( "$@" >"$work/$name.log" 2>&1; echo $? >"$work/$name.status" ) &
}

for opt in O0 O2 O3; do part "test-$opt" timeout 600 xl test "-$opt"; done

# A program that depends on the package, built as xl builds it for a user: the package is a module of its own, without
# the test code.
src=$PWD/src
version=$(sed -n 's/.*xl-compress" = "\([^"]*\)".*/\1/p' xlang.toml)
dependency=$PWD/.xlang/cache/github.com/hasirciogluhq/xl-compress@$version/src
if command -v cygpath >/dev/null; then
  src=$(cygpath -m "$src")
  dependency=$(cygpath -m "$dependency")
fi
consumer() {
  xl build test/consumer/main.xl -M "github.com/hasirciogluhq/xl-http=$src" \
    -M "github.com/hasirciogluhq/xl-compress=$dependency" -o "$work/consumer.exe" && "$work/consumer.exe"
}
part consumer consumer
for src in examples/*.xl; do
  [ -e "$src" ] || continue
  grep -q '^@entry' "$src" || continue          # a module that other examples share
  name=$(basename "$src" .xl)
  part "example-$name" xl build "$src" -o "$work/$name.exe"
done
wait

fail=0
for status in "$work"/*.status; do
  name=$(basename "$status" .status)
  if [ "$(cat "$status")" = 0 ]; then
    echo "ok   $name $(grep -E "passed|^Tests|^consumer" "$work/$name.log" | tr -s ' ' | tr '\n' ' ')"
  else
    echo "FAIL $name"
    grep -m 40 -E "^(error|warning)|-->|<=======|panic|assert| FAIL|✗|x " "$work/$name.log" || tail -n 40 "$work/$name.log"
    fail=1
  fi
done
exit $fail
