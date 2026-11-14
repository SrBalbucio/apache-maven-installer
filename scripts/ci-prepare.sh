#!/bin/sh
# Prepara o payload do instalador dentro do pipeline do Woodpecker.
#
# - Em evento "tag": empacota exatamente a versao da tag (v3.9.16 -> 3.9.16),
#   o que permite republicar versoes antigas manualmente.
# - Em qualquer outro caso: empacota a maior versao estavel do momento, o que
#   serve como smoke test em pushes para a main.
#
# Saidas (consumidas pelo passo de build):
#   build/version.txt   versao empacotada
#   build/minjava.txt   JDK minimo exigido por essa linha do Maven
#   build/payload/      conteudo do zip oficial, sem a pasta apache-maven-<v>
set -eu

META_URL="https://repo1.maven.org/maven2/org/apache/maven/apache-maven/maven-metadata.xml"
BUILD_DIR="build"
CACHE_DIR="${BUILD_DIR}/cache"
PAYLOAD_DIR="${BUILD_DIR}/payload"

latest_stable() {
    line="${1:-0}"
    if [ "$line" -gt 0 ]; then
        pattern="^${line}\.[0-9]+\.[0-9]+$"
    else
        pattern='^[0-9]+\.[0-9]+\.[0-9]+$'
    fi

    curl -fsSL --retry 3 --retry-delay 2 "$META_URL" \
        | tr '<' '\n' \
        | sed -n 's/^version>//p' \
        | grep -E "$pattern" \
        | sort -t. -k1,1n -k2,2n -k3,3n \
        | tail -n1
}

if [ -n "${CI_COMMIT_TAG:-}" ]; then
    VERSION="${CI_COMMIT_TAG#v}"
    echo "Evento tag: empacotando versao ${VERSION} exigida pela tag"
else
    VERSION=$(latest_stable "${MAVEN_LINE:-0}")
    echo "Ultima versao estavel: ${VERSION}"
fi

if ! printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "ERRO: '${VERSION}' nao parece uma versao estavel do Maven (X.Y.Z)." >&2
    exit 1
fi

MAJOR=$(printf '%s' "$VERSION" | cut -d. -f1)
if [ "$MAJOR" -ge 4 ]; then
    MIN_JAVA=17
else
    MIN_JAVA=8
fi

ZIP_NAME="apache-maven-${VERSION}-bin.zip"
ZIP_PATH="${CACHE_DIR}/${ZIP_NAME}"

mkdir -p "$CACHE_DIR" "$BUILD_DIR"
printf '%s' "$VERSION" > "${BUILD_DIR}/version.txt"
printf '%s' "$MIN_JAVA" > "${BUILD_DIR}/minjava.txt"

if [ ! -f "$ZIP_PATH" ]; then
    for url in \
        "https://repo1.maven.org/maven2/org/apache/maven/apache-maven/${VERSION}/${ZIP_NAME}" \
        "https://dlcdn.apache.org/maven/maven-3/${VERSION}/binaries/${ZIP_NAME}" \
        "https://archive.apache.org/dist/maven/maven-3/${VERSION}/binaries/${ZIP_NAME}"
    do
        echo "Baixando ${url}"
        if curl -fsSL --retry 3 --retry-delay 2 -o "$ZIP_PATH" "$url"; then
            echo "OK"
            break
        fi
        rm -f "$ZIP_PATH"
    done
fi

if [ ! -f "$ZIP_PATH" ]; then
    echo "ERRO: nao foi possivel baixar ${ZIP_NAME} de nenhum mirror." >&2
    exit 1
fi

SHA_URL="https://repo1.maven.org/maven2/org/apache/maven/apache-maven/${VERSION}/${ZIP_NAME}.sha512"
echo "Conferindo SHA-512"
EXPECTED=$(curl -fsSL --retry 3 --retry-delay 2 "$SHA_URL" | awk '{print $1}' | head -n1)
if [ -z "$EXPECTED" ]; then
    echo "ERRO: checksum oficial indisponivel para ${ZIP_NAME}." >&2
    exit 1
fi

ACTUAL=$(sha512sum "$ZIP_PATH" | awk '{print $1}')
if [ "$EXPECTED" != "$ACTUAL" ]; then
    echo "ERRO: SHA-512 nao confere." >&2
    echo "  esperado: $EXPECTED" >&2
    echo "  obtido:   $ACTUAL" >&2
    exit 1
fi

TMP_DIR="${BUILD_DIR}/tmp-extract"
rm -rf "$TMP_DIR" "$PAYLOAD_DIR"
mkdir -p "$TMP_DIR" "$PAYLOAD_DIR"

unzip -q "$ZIP_PATH" -d "$TMP_DIR"
if [ ! -d "${TMP_DIR}/apache-maven-${VERSION}" ]; then
    echo "ERRO: estrutura inesperada no zip (faltou apache-maven-${VERSION})." >&2
    exit 1
fi

cp -a "${TMP_DIR}/apache-maven-${VERSION}/." "$PAYLOAD_DIR/"
rm -rf "$TMP_DIR"

echo "Payload pronto: version=${VERSION} minjava=${MIN_JAVA}"
