#!/usr/bin/env bash
# Uso: ./smart-pip.sh /caminho/raiz [opções do pip...]
# Ex.: ./smart-pip.sh /home/isaachintosh/tis/seguros -q

set -u
ROOT="${1:-}"
shift || true

if [[ -z "$ROOT" || ! -d "$ROOT" ]]; then
  echo "Erro: passe a pasta raiz onde quer procurar requirements.txt"
  echo "Ex.: $0 /proj"
  exit 1
fi

LOG_DIR="$(pwd)"
BROKEN_LOG="$LOG_DIR/broken-dependencies.log"
INSTALLED_LOG="$LOG_DIR/installed.log"
TMP_ERR="$(mktemp)"
: > "$BROKEN_LOG"
: > "$INSTALLED_LOG"

# Dicas rápidas pra libs “chatas” (melhore à vontade)
declare -A HINTS=(
  # build/headers faltando (apt)
  ["\\bpycairo\\b"]="Instale dependências do sistema: apt install -y libcairo2-dev pkg-config"
  ["\\bPyGObject\\b"]="Instale: apt install -y libgirepository1.0-dev libcairo2-dev pkg-config gir1.2-glib-2.0"
  ["\\bpython-ldap\\b"]="Instale: apt install -y libldap2-dev libsasl2-dev"
  ["\\blxml\\b"]="Instale: apt install -y libxml2-dev libxslt1-dev"
  ["\\bpsycopg2\\b"]="Instale: apt install -y libpq-dev"
  ["\\bPillow\\b"]="Instale: apt install -y libjpeg-dev zlib1g-dev libfreetype6-dev"
  ["\\bcryptography\\b"]="Instale: apt install -y build-essential libssl-dev"
)

# Classificador de erro => motivo + dica
classify_error() {
  local req="$1"; local err="$2"
  local pkg="${req%%[ =><;]*}"  # aproximação: pega o nome antes de operadores/marcadores

  if grep -qi "No matching distribution found for" <<<"$err" \
     || grep -qi "Could not find a version that satisfies the requirement" <<<"$err"; then
    echo "Não existe essa versão no PyPI, ou pacote é da distro/APT (ex.: language-selector). Remova/ajuste o pin."
    return
  fi

  if grep -qi "Failed to build wheel" <<<"$err" \
     || grep -qi "error: command '.*' failed with exit code" <<<"$err" \
     || grep -qi "fatal error: .*: No such file or directory" <<<"$err" \
     || grep -qi "Dependency .* not found" <<<"$err" \
     || grep -qi "pkg-config.*not found" <<<"$err" \
     || grep -qi "meson.*Dependency .* not found" <<<"$err"; then
    # heurística: dicas por pacote
    for rx in "${!HINTS[@]}"; do
      if grep -Eiq "$rx" <<<"$req$err"; then
        echo "Faltam headers/libs do SO. ${HINTS[$rx]}"
        return
      fi
    done
    echo "Faltam dependências de build (headers/compilador/pkg-config). Instale ferramentas de build e libs dev."
    return
  fi

  if grep -qi "requires Python" <<<"$err" \
     || grep -qi "python_version" <<<"$err"; then
    echo "Incompatível com sua versão do Python. Ajuste marcador/versão do pacote ou use venv com versão suportada."
    return
  fi

  if grep -qi "ResolutionImpossible" <<<"$err" \
     || grep -qi "depends .* but .* is installed" <<<"$err"; then
    echo "Conflito de versões entre dependências. Relaxe pins ou sincronize versões compatíveis."
    return
  fi

  if grep -qi "Read timed out|Connection aborted|Temporary failure" <<<"$err"; then
    echo "Erro de rede no PyPI. Tente novamente ou configure cache/espelho."
    return
  fi

  # fallback
  echo "Falha genérica do pip. Veja o log de erro para detalhes."
}

install_one() {
  local file="$1"; local line="$2"; shift 2
  local req="$line"

  # pula comentários/linhas vazias
  [[ -z "$req" ]] && return 0
  if [[ "$req" =~ ^[[:space:]]*# ]]; then return 0; fi

  echo ">>> ($file) pip install $req $*" | tee -a "$INSTALLED_LOG"
  if pip install "$req" "$@" 2> "$TMP_ERR"; then
    echo "OK  ($req)" | tee -a "$INSTALLED_LOG"
    return 0
  else
    local err; err="$(cat "$TMP_ERR")"
    local why; why="$(classify_error "$req" "$err")"
    {
      echo "----------------------------------------------------------------"
      echo "FILE: $file"
      echo "REQ : $req"
      echo "MOTIVO: $why"
      echo "------ trecho de erro pip ------"
      echo "$err" | sed -n '1,60p'
      echo
    } | tee -a "$BROKEN_LOG" >&2
    return 1
  fi
}

COUNT_OK=0
COUNT_FAIL=0

# Varre todos os requirements
while IFS= read -r -d '' reqfile; do
  echo "==== Processando: $reqfile ===="
  while IFS= read -r line || [[ -n "$line" ]]; do
    if install_one "$reqfile" "$line" "$@"; then
      ((COUNT_OK++))
    else
      ((COUNT_FAIL++))
    fi
  done < "$reqfile"
done < <(find "$ROOT" -name "requirements.txt" -print0)

echo
echo "================== RESUMO =================="
echo "Instalados com sucesso: $COUNT_OK"
echo "Falhas:               : $COUNT_FAIL"
echo "Log de falhas         : $BROKEN_LOG"
echo "Log de sucesso        : $INSTALLED_LOG"
echo "============================================"
