#!/bin/sh
# sqlite/test.sh — runs on the Solaris 7 VM after pkgadd of SSTsqlit.
# Exit 0 = pass; non-zero = fail.

set -e
SST_PREFIX="${SST_PREFIX:-/opt/sst}"
SQLITE=${SST_PREFIX}/bin/sqlite3
LIB=${SST_PREFIX}/lib/libsqlite3.so

[ -x "$SQLITE" ] || { echo "FAIL: $SQLITE not executable"; exit 1; }
[ -f "$LIB"    ] || { echo "FAIL: $LIB not found"; exit 1; }
file "$SQLITE" | grep -qi sparc \
    || { echo "FAIL: $SQLITE is not SPARC ELF"; exit 1; }

$SQLITE --version | head -1

tmp=/tmp/sst-sqlite-test.$$
trap 'rm -f "$tmp.db"' EXIT

# Create a table, insert rows, query — exercises parser, storage
# engine, and VDBE execution path.
$SQLITE "$tmp.db" <<'SQL'
CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT NOT NULL, qty INTEGER);
INSERT INTO items (name, qty) VALUES ('alpha', 10);
INSERT INTO items (name, qty) VALUES ('beta',  20);
INSERT INTO items (name, qty) VALUES ('gamma', 30);
SQL

# Row count
count=$($SQLITE "$tmp.db" 'SELECT COUNT(*) FROM items;')
[ "$count" = "3" ] \
    || { echo "FAIL: COUNT returned '$count' (expected 3)"; exit 1; }

# Aggregate
total=$($SQLITE "$tmp.db" 'SELECT SUM(qty) FROM items;')
[ "$total" = "60" ] \
    || { echo "FAIL: SUM returned '$total' (expected 60)"; exit 1; }

# Filter + order
first=$($SQLITE "$tmp.db" 'SELECT name FROM items WHERE qty > 15 ORDER BY qty LIMIT 1;')
[ "$first" = "beta" ] \
    || { echo "FAIL: filter+order returned '$first' (expected beta)"; exit 1; }

echo "PASS: sqlite3 create/insert/query smoke test"
