#!/usr/bin/env bash
# HTTPS selftest: fixture HOME, fake docker/git/sudo/tailscale, no network; asserts both serve calls run through sudo -n and a refused sudo stops with a clear error.
set -u
S="$(cd "$(dirname "$0")/.." && pwd)/install.sh"
FX="$(mktemp -d)"; trap 'rm -rf "$FX"' EXIT
printf 'PROTECTED_PROJECTS="acme"\n' > "$FX/config.env"
mkdir -p "$FX/bin" "$FX/moodle-envs" "$FX/app"
cat > "$FX/bin/docker" <<'F'
#!/usr/bin/env bash
case "$*" in *psql*) echo 0 ;; *"exec -T app sh -c"*) cd "$FAKE_OUT/app" && exec sh -c "${@: -1}" ;; esac
F
cat > "$FX/bin/php" <<'F'
#!/usr/bin/env bash
exit 0
F
cat > "$FX/bin/git" <<'F'
#!/usr/bin/env bash
mkdir -p "${@: -1}" && touch "${@: -1}/version.php"
F
cat > "$FX/bin/tailscale" <<'F'
#!/usr/bin/env bash
echo "${SUDO_RUN:-nosudo} $*" >> "$FAKE_OUT/tailscale.log"
F
cat > "$FX/bin/sudo" <<'F'
#!/usr/bin/env bash
echo "$*" >> "$FAKE_OUT/sudo.log"
[ "$1" = -n ] && [ "$(cat "$FAKE_OUT/sudo.mode")" = ok ] || { echo "sudo: a password is required" >&2; exit 1; }
shift; [ "$1" = -l ] && exit 0
SUDO_RUN="sudo-n" exec "$@"
F
printf '#!/bin/sh\n' > "$FX/bin/ss"
echo GOODPHAR > "$FX/app/composer.phar"
chmod +x "$FX/bin/"*
box=(env PATH="$FX/bin:$PATH" FAKE_OUT="$FX" HOME="$FX" MOODLE_ENVS="$FX/moodle-envs" HARNESS_CONFIG="$FX/config.env"
    MOODLE_DB_PASSWORD=fixture MOODLE_ADMIN_PASSWORD=fixture
    bwrap --unshare-net --ro-bind / / --dev /dev --proc /proc --tmpfs /run --bind "$FX" "$FX")
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
run() { echo "$1" > "$FX/sudo.mode"; shift; : > "$FX/tailscale.log"; : > "$FX/sudo.log"
    "${box[@]}" "$S" "$@" > "$FX/out" 2>&1; rc=$?; }

check "selftest: tailscale is the fake" '[ "$("${box[@]}" bash -c "command -v tailscale")" = "$FX/bin/tailscale" ]'
check "selftest: sudo is the fake" '[ "$("${box[@]}" bash -c "command -v sudo")" = "$FX/bin/sudo" ]'
check "selftest: sandbox has no network" '! "${box[@]}" python3 -c "import socket; socket.create_connection((\"1.1.1.1\", 443), 3)" 2>/dev/null'

run ok 5.3 --name ha --host box.example.ts.net --https
check "both serve calls run through sudo -n" '[ "$rc" = 0 ] && grep -q "^== ready" "$FX/out" &&
    [ "$(grep -c "^sudo-n serve --bg" "$FX/tailscale.log")" = 2 ] && ! grep -q "^nosudo" "$FX/tailscale.log"'
run no 5.3 --name hb --host box.example.ts.net --https
check "refused sudo stops with a clear error, no serve call" '[ "$rc" != 0 ] && grep -q "passwordless sudo" "$FX/out" &&
    ! grep -q "^== ready" "$FX/out" && [ ! -s "$FX/tailscale.log" ]'
[ "$fail" = 0 ] && echo "https.test: ok"
exit "$fail"
