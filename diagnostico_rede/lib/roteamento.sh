obter_gateway_padrao() {
  local gateway
  gateway="$(ip route show default 2>/dev/null \
    | awk '$1 == "default" && $2 == "via" { print $3; exit }')"
  if [[ -z "${gateway}" ]] || ! validar_ipv4 "${gateway}"; then
    return 1
  fi
  echo "${gateway}"
}

obter_interface_padrao() {
  local iface
  iface="$(ip route show default 2>/dev/null \
    | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit } }')"
  [[ -n "${iface}" ]] || return 1
  echo "${iface}"
}

gerar_diagnostico_rotas() {
  local tabela
  local gateway
  local iface

  imprimir_secao "ROTEAMENTO"
  echo "Tabela de roteamento (ip route show):"
  tabela="$(ip route show 2>/dev/null)"
  if [[ -z "${tabela}" ]]; then
    echo "  (tabela de roteamento vazia)"
  else
    indentar "  " <<<"${tabela}"
  fi
  echo

  if ! gateway="$(obter_gateway_padrao)"; then
    echo "ERRO: não existe rota padrão (default route) configurada."
    echo "      O computador não sabe como alcançar redes externas."
    return 1
  fi
  iface="$(obter_interface_padrao)" || iface="desconhecida"
  echo "Rota padrão encontrada:"
  echo "  Gateway:   ${gateway}"
  echo "  Interface: ${iface}"
  return 0
}
