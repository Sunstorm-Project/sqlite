PKG_CODE="SSTsqlit"
VERSION="3.53.0"
URL="https://www.sqlite.org/2026/sqlite-autoconf-3530000.tar.gz"
SHA256="851e9b38192fe2ceaa65e0baa665e7fa06230c3d9bd1a6a9662d02380d73365a"

build_sqlite() {
    banner "Building: sqlite ${VERSION}"
    local dest="${STAGING}/sqlite"
    rm -rf "$dest" "${WORK}/sqlite-autoconf-3530000"

    download "${URL}" "${SOURCES}/sqlite-autoconf-3530000.tar.gz"
    verify_sha256 "${SOURCES}/sqlite-autoconf-3530000.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/sqlite-autoconf-3530000.tar.gz"

    # Enable common extensions used by Python and other consumers.
    # posix_fallocate is provided by libsolcompat (src/filesystem.c).
    local sqlite_defines="-DSQLITE_ENABLE_FTS5 -DSQLITE_ENABLE_JSON1 -DSQLITE_ENABLE_COLUMN_METADATA"
    # sqlite-autoconf's configure ignores positional LIBS= — it only
    # honours LIBS from the environment.  Positional passes through to
    # Makefile.in's $(LIBS) for the library link, but the sqlite3 CLI's
    # link command uses LIBS as seen at configure time.  Export before
    # invoking std_cross_build so both the library and CLI get the
    # right -ldl / -lposix4 (nanosleep, dlopen/dlsym/dlclose).
    # sqlite-autoconf's Makefile.in hardcodes `LIBS = -lm` and doesn't
    # substitute from the environment — so exporting LIBS is a no-op for
    # the link step.  Fold -ldl/-lposix4 into LDFLAGS which Makefile.in
    # does honour.
    export LIBS="${COMMON_LIBS} -lposix4 -ldl"
    # Makefile.in hardcodes `LIBS = -lm` so -lsolcompat from COMMON_LIBS
    # never reaches the sqlite3 CLI link. SQLITE_ENABLE_MATH_FUNCTIONS pulls
    # log2(), which Solaris 7 libm lacks — libsolcompat provides it. Fold
    # -lsolcompat into LDFLAGS too so the CLI link finds it.
    std_cross_build sqlite "${WORK}/sqlite-autoconf-3530000" "$dest" \
        --disable-static \
        CPPFLAGS="${COMMON_CPPFLAGS} ${sqlite_defines}" \
        CFLAGS="${COMMON_CFLAGS} ${sqlite_defines}" \
        LDFLAGS="${COMMON_LDFLAGS} -lsolcompat -lposix4 -ldl" \
        LIBS="${COMMON_LIBS} -lposix4 -ldl"
    unset LIBS

    # Stage headers and libs for downstream (Python needs sqlite3)
    cp -rP "${dest}${PREFIX}/lib"/libsqlite3.* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -r  "${dest}${PREFIX}/include"/* "${SYSROOT}${PREFIX}/include/" 2>/dev/null || true
    mkdir -p "${SYSROOT}${PREFIX}/lib/pkgconfig"
    cp "${dest}${PREFIX}/lib/pkgconfig"/sqlite3.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true

    pkg_staging "${PKG_CODE}" "${VERSION}" "${dest}" "${PACKAGES_DIR}/sqlite"
}
