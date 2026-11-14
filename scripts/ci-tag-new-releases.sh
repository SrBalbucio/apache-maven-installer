#!/bin/sh
# Cria tags v<versao> para novas versoes estaveis do Apache Maven.
#
# Roda apenas no evento "cron" do Woodpecker. Cada tag criada dispara um
# pipeline de evento "tag", que e o unico capaz de publicar no GitHub
# (o plugin de release recusa qualquer evento que nao seja tag).
#
# Variaveis:
#   MAVEN_LINES  linhas acompanhadas (padrao: "3 4")
#   GITHUB_TOKEN token com permissao de escrita no repositorio
set -eu

META_URL="https://repo1.maven.org/maven2/org/apache/maven/apache-maven/maven-metadata.xml"
LINES="${MAVEN_LINES:-3 4}"

if [ -n "${GITHUB_TOKEN:-}" ] && [ -n "${CI_REPO:-}" ]; then
    git remote set-url origin "https://x-access-token:${GITHUB_TOKEN}@github.com/${CI_REPO}.git"
fi

echo "Baixando $META_URL"
META=$(curl -fsSL --retry 3 --retry-delay 2 "$META_URL")

for line in $LINES; do
    version=$(printf '%s' "$META" \
        | tr '<' '\n' \
        | sed -n 's/^version>//p' \
        | grep -E "^${line}\.[0-9]+\.[0-9]+$" \
        | sort -t. -k2,2n -k3,3n \
        | tail -n1)

    if [ -z "$version" ]; then
        echo "linha ${line}: nenhuma versao estavel publicada ainda, ignorando"
        continue
    fi

    tag="v${version}"

    if git ls-remote --tags --exit-code origin "refs/tags/${tag}" >/dev/null 2>&1; then
        echo "${tag}: tag ja existe, nada a fazer"
        continue
    fi

    echo "${tag}: criando tag"
    git tag "$tag"
    git push origin "$tag"
done

echo "Concluido."
