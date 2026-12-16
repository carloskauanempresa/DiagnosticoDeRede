
readonly REGEX_OCTETO='(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])'

readonly REGEX_IPV4="^${REGEX_OCTETO}(\.${REGEX_OCTETO}){3}$"

readonly REGEX_ROTULO='[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?'

readonly REGEX_HOSTNAME="^(${REGEX_ROTULO}\.)*${REGEX_ROTULO}$"

validar_ipv4() {
  local ip="${1:-}"
  [[ "${ip}" =~ ${REGEX_IPV4} ]]
}

validar_hostname() {
  local nome="${1:-}"

  if [[ -z "${nome}" ]] || ((${#nome} > 253)); then
    return 1
  fi
  if [[ "${nome}" =~ ^[0-9.]+$ ]]; then
    return 1
  fi
  [[ "${nome}" =~ ${REGEX_HOSTNAME} ]]
}

validar_destino() {
  validar_ipv4 "${1:-}" || validar_hostname "${1:-}"
}

classificar_ipv4() {
  local ip="$1"
  if [[ "${ip}" =~ ^127\. ]]; then
    echo "loopback"
  elif [[ "${ip}" =~ ^169\.254\. ]]; then
    echo "link-local (APIPA)"
  elif [[ "${ip}" =~ ^10\. ||
    "${ip}" =~ ^172\.(1[6-9]|2[0-9]|3[01])\. ||
    "${ip}" =~ ^192\.168\. ]]; then
    echo "privado"
  else
    echo "público"
  fi
}
