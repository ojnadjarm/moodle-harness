#!/usr/bin/env bash
# Create a Moodle dev environment for one version (4.1 … 5.3): an app + db compose stack under
# $MOODLE_ENVS/<ver> (default ~/moodle-envs) joined to the shared mailhog + selenium stack.
# Usage: install.sh <version> [pgsql|mysql] [--src <path>] [--php X.Y] [--host <name-or-ip>] [--https] [--phpunit] [--behat]
#        [--new-name <x>]   (env dir and compose project <x>, ports and site as --name; an existing dir or project is refused, exit 3)
#        [--name <x>]       (env dir <x>, compose project moodle<x>, first free ports past every env's, site http://localhost:<port>)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="${MOODLE_ENVS:-$HOME/moodle-envs}"
CONF="${HARNESS_CONFIG:-$HOME/.config/pc-harness/config.env}"
conf() { [ -r "$CONF" ] && (set +u; . "$CONF"; eval "printf '%s' \"\${$1:-}\""); }
DBPASS="${MOODLE_DB_PASSWORD:-$(conf MOODLE_DB_PASSWORD || true)}"
ADMINPASS="${MOODLE_ADMIN_PASSWORD:-$(conf MOODLE_ADMIN_PASSWORD || true)}"

usage() {
    sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 1
}

ver="${1:-}"; [ -n "$ver" ] || usage; shift
dbtype=pgsql; src=""; php=""; host=""; https=0; init_phpunit=0; init_behat=0; newname=""; envname=""
while [ $# -gt 0 ]; do
    case "$1" in
        pgsql|mysql) dbtype="$1" ;;
        --src) [ $# -ge 2 ] || usage; src="$(cd "$2" && pwd)"; shift ;;
        --php) [ $# -ge 2 ] || usage; php="$2"; shift ;;
        --host) [ $# -ge 2 ] || usage; host="$2"; shift ;;
        --https) https=1 ;;
        --phpunit) init_phpunit=1 ;;
        --behat) init_behat=1 ;;
        --new-name) [ $# -ge 2 ] || usage; newname="$2"; shift ;;
        --name) [ $# -ge 2 ] || usage; envname="$2"; shift ;;
        *) usage ;;
    esac
    shift
done

# Moodle version -> branch, highest supported PHP, minimum supported DB majors (release notes).
case "$ver" in
    4.1) branch=MOODLE_401_STABLE; phpdef=8.1; pg=13; my=8.0 ;;
    4.2) branch=MOODLE_402_STABLE; phpdef=8.2; pg=13; my=8.0 ;;
    4.3) branch=MOODLE_403_STABLE; phpdef=8.2; pg=13; my=8.0 ;;
    4.4) branch=MOODLE_404_STABLE; phpdef=8.3; pg=13; my=8.0 ;;
    4.5) branch=MOODLE_405_STABLE; phpdef=8.3; pg=13; my=8.0 ;;
    5.0) branch=MOODLE_500_STABLE; phpdef=8.4; pg=14; my=8.4 ;;
    5.1) branch=MOODLE_501_STABLE; phpdef=8.4; pg=15; my=8.4 ;;
    5.2) branch=MOODLE_502_STABLE; phpdef=8.4; pg=16; my=8.4 ;;
    5.3) branch=MOODLE_503_STABLE; phpdef=8.4; pg=17; my=8.4 ;;
    *) echo "Unsupported Moodle version '$ver' (4.1 … 5.3)" >&2; exit 1 ;;
esac
php="${php:-$phpdef}"
mm="${ver/./}"
name="${newname:-moodle${envname:-$mm}}"
env="$ROOT/${newname:-${envname:-$ver}}"
compose="$env/docker-compose.yml"

refuse() { echo "refused: $1" >&2; exit 3; }
PNAMES="$("$(dirname "$(realpath "$0")")/../moodle-ci/scripts/mprotected" names)" || refuse "mprotected failed"
named() { local n; for n in $PNAMES; do case "${1,,}" in *"$n"*) return 0 ;; esac; done; return 1; }
# Present while an install has not finished: running the same command again resumes it.
pending="$env/.install-incomplete"
# The work project site (moodle-envs/4.5, project moodle45, any path or project holding a protected name from mprotected) is never touched, whatever the flags.
guard() {
    local h p
    [[ "$name" =~ ^[a-z0-9][a-z0-9_-]*$ ]] || refuse "'$name' is not a plain compose project name"
    case "$name" in moodle45) refuse "compose project $name is the work project site" ;; esac
    if named "$name"; then refuse "compose project $name is the work project site"; fi
    for h in "$HOME" "$(getent passwd "$(id -un)" | cut -d: -f6)"; do
        for p in "$(realpath -m "$env")" ${src:+"$(realpath -m "$src")"}; do
            case "$p" in "$h/moodle-envs/4.5"|"$h/moodle-envs/4.5/"*)
                refuse "$p is the work project site" ;; esac
            if named "$p"; then refuse "$p is the work project site"; fi
        done
    done
    if [ -e "$pending" ]; then echo "== resuming the unfinished install at $env"; return; fi
    [ ! -e "$env" ] || refuse "$env already exists; pick a fresh one with --new-name <x>"
    projects="$(docker compose ls -a -q)"
    case $'\n'"$projects"$'\n' in *$'\n'"$name"$'\n'*) refuse "compose project $name already exists; pick a fresh one with --new-name <x>" ;; esac
}
guard
mkdir -p "$env" && touch "$pending"
# Unset dev passwords: reuse the env's existing DB password, else generate one for this env.
[ -z "$DBPASS" ] && [ -f "$compose" ] && DBPASS="$(sed -n '/.*_PASSWORD: "\(.*\)"/{s//\1/p;q}' "$compose")"
[ -z "$DBPASS" ] && DBPASS="$(openssl rand -hex 8)"
[ -z "$ADMINPASS" ] && ADMINPASS="Dev1-$(openssl rand -hex 4)!"
# pick <port> [inner]: with --name or --new-name, the port a resumed env publishes for <inner>, else the next port not listening,
# not in any env's compose file and not the default env's own.
pick() {
    local p="$1" used
    [ -z "$newname$envname" ] && { echo "$p"; return; }
    used="$(grep -oE "127\.0\.0\.1:[0-9]+:${2:-none}\"" "$compose" 2>/dev/null | cut -d: -f2)" || true
    [ -n "$used" ] && { echo "$used"; return; }
    used="$(cat "$ROOT"/*/docker-compose.yml 2>/dev/null | grep -oE '[0-9]+:[0-9]+"?\s*$' | cut -d: -f1
        ss -Hltn | awk '{print $4}' | sed 's/.*://')"
    while { [ "$p" = "$1" ] && [ -e "$ROOT/$ver" ]; } || grep -qx "$p" <<<"$used"; do p=$((p + 1)); done
    echo "$p"
}
webport="$(pick "80$mm" 80)"
# The shared nginx routes only moodle<MM>.localhost, so a named env is served on its own port.
wwwroot="http://$name.localhost"; [ -z "$newname$envname" ] || wwwroot="http://localhost:$webport"
[ -z "$host" ] || wwwroot="http://$host:$webport"
tlsport="$(pick "84$mm")"
if [ "$https" = 1 ]; then
    [ -n "$host" ] || { echo "--https needs --host <tailnet name>" >&2; exit 1; }
    sudo -n -l tailscale serve >/dev/null 2>&1 ||
        { echo "--https needs passwordless sudo for tailscale serve (sudo -n failed); drop --https or run the serve calls by hand" >&2; exit 1; }
    tlsroot="https://$host:$tlsport"
fi
code="${src:-$env/www}"
mount="${src:-./www}"
case "$ver" in 5.1|5.2|5.3) web="public/"; docroot="/var/www/html/public" ;; *) web=""; docroot="/var/www/html" ;; esac
if [ "$dbtype" = pgsql ]; then
    dbimage="postgres:$pg"; dbport="$(pick "54$mm" 5432)"; dbinner=5432; cfgdbtype=pgsql; dbextra=""
else
    dbimage="mysql:$my"; dbport="$(pick "33$mm" 3306)"; dbinner=3306; cfgdbtype=mysqli; dbextra=", 'dbcollation' => 'utf8mb4_bin'"
fi

echo "== shared stack (mailhog + selenium)"
mkdir -p "$ROOT/shared"
[ -f "$ROOT/shared/docker-compose.yml" ] || cp -p "$HERE/docker-compose.shared.yml" "$ROOT/shared/docker-compose.yml"
[ -f "$ROOT/shared/nginx.conf" ] || cp -p "$HERE/nginx.conf" "$ROOT/shared/nginx.conf"
docker compose -f "$ROOT/shared/docker-compose.yml" up -d

echo "== environment $name at $env"
mkdir -p "$env/moodledata" "$env/phpunitdata" "$env/behatdata" "$env/behatfaildumps"
chmod 777 "$env/moodledata" "$env/phpunitdata" "$env/behatdata" "$env/behatfaildumps"
if [ ! -f "$code/version.php" ] && [ ! -f "$code/public/version.php" ]; then
    [ -n "$src" ] && { echo "No Moodle checkout at $src" >&2; exit 1; }
    rm -rf "$code"
    git -c http.version=HTTP/1.1 clone --branch "$branch" --depth 1 https://github.com/moodle/moodle.git "$code"
fi

if [ "$dbtype" = pgsql ]; then
    dbblock="    image: $dbimage
    environment:
      POSTGRES_USER: moodle
      POSTGRES_PASSWORD: \"$DBPASS\"
      POSTGRES_DB: moodle
    volumes:
      - dbdata:/var/lib/postgresql/data"
else
    dbblock="    image: $dbimage
    command: --character-set-server=utf8mb4 --collation-server=utf8mb4_bin --skip-log-bin
    environment:
      MYSQL_ROOT_PASSWORD: \"$DBPASS\"
      MYSQL_USER: moodle
      MYSQL_PASSWORD: \"$DBPASS\"
      MYSQL_DATABASE: moodle
    volumes:
      - dbdata:/var/lib/mysql"
fi
cat > "$compose" <<EOF
# Moodle $ver dev environment, generated by /moodle-install. Mailhog + selenium are shared and
# live in ../shared. Start with: docker compose up -d   (services restart unless-stopped after a reboot)
name: $name
services:
  db:
    restart: unless-stopped
$dbblock
    ports:
      - "127.0.0.1:$dbport:$dbinner"
  app:
    restart: unless-stopped
    image: moodlehq/moodle-php-apache:$php
    depends_on:
      - db
    ports:
      - "127.0.0.1:$webport:80"
    environment:
      APACHE_DOCUMENT_ROOT: $docroot
    volumes:
      - $mount:/var/www/html
      - ./moodledata:/var/www/moodledata
      - ./phpunitdata:/var/www/phpunitdata
      - ./behatdata:/var/www/behatdata
      - ./behatfaildumps:/var/www/behatfaildumps
    networks:
      default:
      moodle-shared:
        aliases:
          - $name
volumes:
  dbdata:
networks:
  moodle-shared:
    external: true
EOF
docker compose -f "$compose" up -d

echo "== waiting for db"
for _ in $(seq 1 60); do
    if [ "$dbtype" = pgsql ]; then
        docker compose -f "$compose" exec -T db pg_isready -h 127.0.0.1 -U moodle -q && break
    else
        docker compose -f "$compose" exec -T db mysqladmin ping -h127.0.0.1 -umoodle -p"$DBPASS" --silent 2>/dev/null && break
    fi
    sleep 2
done

if [ "$https" = 1 ]; then
    tlsnote="// Follow the request host, so LAN IP, localhost and the tailnet name all work; TLS is
// terminated by \`tailscale serve\` on port $tlsport. CLI and cron keep the URL above."
else
    tlsnote="// Follow the request host, so LAN IP, localhost and any other name all work.
// CLI and cron keep the URL above."
fi
wwwrootcfg="\$CFG->wwwroot   = '$wwwroot';
$tlsnote
// Behat's host ($name) keeps it too, so behat_wwwroot differs from wwwroot.
if (!empty(\$_SERVER['HTTP_HOST']) && \$_SERVER['HTTP_HOST'] !== '$name') {
    if (!empty(\$_SERVER['HTTP_X_FORWARDED_PROTO']) && \$_SERVER['HTTP_X_FORWARDED_PROTO'] === 'https') {
        \$CFG->wwwroot = 'https://' . \$_SERVER['HTTP_HOST'];
        \$CFG->sslproxy = true;
    } else {
        \$CFG->wwwroot = 'http://' . \$_SERVER['HTTP_HOST'];
    }
}"

cfg="$code/config.php"
if [ -f "$cfg" ]; then
    echo "config.php exists, kept as is (check dbhost=db and wwwroot=$wwwroot)"
else
    cat > "$cfg" <<EOF
<?php  // Moodle configuration file, generated by /moodle-install.
unset(\$CFG);
global \$CFG;
\$CFG = new stdClass();

\$CFG->dbtype    = '$cfgdbtype';
\$CFG->dblibrary = 'native';
\$CFG->dbhost    = 'db';
\$CFG->dbname    = 'moodle';
\$CFG->dbuser    = 'moodle';
\$CFG->dbpass    = '$DBPASS';
\$CFG->prefix    = 'mdl_';
\$CFG->dboptions = ['dbpersist' => 0, 'dbport' => '', 'dbsocket' => ''$dbextra];

$wwwrootcfg
\$CFG->dataroot  = '/var/www/moodledata';
\$CFG->admin     = 'admin';
\$CFG->directorypermissions = 0777;
\$CFG->pathtophp = '/usr/local/bin/php';

\$CFG->smtphosts = 'mailhog:1025';
\$CFG->noreplyaddress = 'noreply@example.com';

\$CFG->debug = E_ALL;
\$CFG->debugdisplay = 1;

\$CFG->phpunit_prefix = 'phpu_';
\$CFG->phpunit_dataroot = '/var/www/phpunitdata';

\$CFG->behat_prefix = 'bht_';
\$CFG->behat_dataroot = '/var/www/behatdata';
\$CFG->behat_wwwroot = 'http://$name';
\$CFG->behat_faildump_path = '/var/www/behatfaildumps';
\$CFG->behat_profiles = ['default' => ['browser' => 'chrome', 'wd_host' => 'http://selenium:4444/wd/hub']];

require_once(__DIR__ . '/lib/setup.php');
EOF
fi

if [ "$dbtype" = pgsql ]; then
    tables=$(docker compose -f "$compose" exec -T db psql -U moodle -d moodle -tAc "select count(*) from pg_tables where schemaname='public'") || tables=0
else
    tables=$(docker compose -f "$compose" exec -T db mysql -umoodle -p"$DBPASS" -N -e "select count(*) from information_schema.tables where table_schema='moodle'") || tables=0
fi
tables=$(printf '%s' "$tables" | tr -dc '0-9'); tables=${tables:-0}
if [ "$tables" -gt 0 ]; then
    echo "== database already has $tables tables, install skipped"
else
    echo "== installing database"
    docker compose -f "$compose" exec -T app php admin/cli/install_database.php \
        --lang=en --adminuser=admin --adminpass="$ADMINPASS" --adminemail=admin@example.com \
        --fullname="Moodle $ver" --shortname="$name" --agree-license
fi

if [ ! -e "$code/vendor/bin/phpunit" ]; then
    echo "== composer install"
    docker compose -f "$compose" exec -T app sh -c \
        'php composer.phar --version >/dev/null 2>&1 || {
            rm -f composer.phar.tmp
            curl -fsSL -o composer.phar.tmp https://getcomposer.org/composer.phar &&
                php composer.phar.tmp --version >/dev/null 2>&1 && mv composer.phar.tmp composer.phar ||
                { rm -f composer.phar.tmp; echo "composer.phar download failed" >&2; exit 1; }
        }
        for try in 1 2 3; do
            php composer.phar install --no-interaction && exit 0
            [ "$try" = 3 ] || { echo "composer install failed, retry $try/2 in 20 s" >&2; sleep 20; }
        done
        echo "composer install failed 3 times; run the same command again to resume" >&2; exit 1'
fi

if [ "$init_phpunit$init_behat" != 00 ]; then
    docker compose -f "$compose" exec -T app git config --global --add safe.directory /var/www/html
fi
if [ "$init_phpunit" = 1 ]; then
    echo "== phpunit init"
    docker compose -f "$compose" exec -T app php "${web}admin/tool/phpunit/cli/init.php" --no-composer-self-update
fi
if [ "$init_behat" = 1 ]; then
    echo "== behat init"
    docker compose -f "$compose" exec -T app php "${web}admin/tool/behat/cli/init.php"
fi

if [ "$https" = 1 ]; then
    echo "== tailscale serve $tlsport -> 127.0.0.1:$webport, tcp $webport -> 127.0.0.1:$webport"
    sudo -n tailscale serve --bg --https="$tlsport" "http://127.0.0.1:$webport" >/dev/null
    sudo -n tailscale serve --bg --tcp="$webport" "tcp://127.0.0.1:$webport" >/dev/null
fi

hint="            Browsers resolve *.localhost automatically. From curl/CLI (or a browser that does not),
            use  curl -H 'Host: $name.localhost' http://localhost/  or add '127.0.0.1 $name.localhost' to your hosts file.
"
[ -z "$envname" ] || hint=""
rm -f "$pending"
cat <<EOF

== ready: Moodle $ver ($name)
Site:       $wwwroot   admin / $ADMINPASS
${tlsroot:+TLS:        $tlsroot   (tailscale serve, tailnet only)
}${hint}Port:       $webport (direct to this app; redirects to the site URL above)
Code:       $code   ($branch, PHP $php)
DB:         $dbimage on localhost:$dbport   moodle / $DBPASS
Mail:       http://localhost:8025   (smtp mailhog:1025)
Selenium:   http://localhost:4444   (behat wwwroot http://$name)
Containers: $name-app-1, $name-db-1
Manage:     docker compose -f $compose {up -d | down | down -v}
EOF
