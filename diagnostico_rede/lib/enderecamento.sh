obter_enderecos_ip() {
  local linhas
  local iface
  local familia
  local endereco
  local ip
  local detalhe
  local ipv4_validos=0

  imprimir_secao "ENDEREÇAMENTO IP"

  if ! linhas="$(ip -o addr show 2>/dev/null)" || [[ -z "${linhas}" ]]; then
    echo "ERRO: não foi possível obter os endereços IP."
    return 1
  fi

  printf '%-14s %-6s %-31s %s\n' "INTERFACE" "TIPO" "ENDEREÇO/PREFIXO" \
    "VALIDAÇÃO / FAIXA"
  while read -r _ iface familia endereco _; do
    if [[ "${familia}" == "inet" ]]; then
      ip="${endereco%/*}"
      if validar_ipv4 "${ip}"; then
        detalhe="IPv4 válido ($(classificar_ipv4 "${ip}"))"
        [[ "${iface}" != "lo" ]] && ((ipv4_validos++))
      else
        detalhe="IPv4 INVÁLIDO"
      fi
      familia="IPv4"
    else
      detalhe="-"
      familia="IPv6"
    fi
    printf '%-14s %-6s %-30s %s\n' "${iface}" "${familia}" "${endereco}" \
      "${detalhe}"
  done <<<"${linhas}"

  echo
  if ((ipv4_validos == 0)); then
    echo "AVISO: nenhuma interface (além da loopback) possui IPv4."
    return 1
  fi
  echo "Endereços IPv4 válidos (sem loopback): ${ipv4_validos}"
  return 0
}
