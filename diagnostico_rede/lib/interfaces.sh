listar_interfaces() {
  ip -o link show 2>/dev/null \
    | awk -F': ' '{ sub(/@.*/, "", $2); print $2 }'
}

ler_atributo_interface() {
  local arquivo="/sys/class/net/$1/$2"
  if [[ -r "${arquivo}" ]]; then
    cat "${arquivo}"
  else
    echo "?"
  fi
}

obter_info_interfaces() {
  local -a interfaces
  local iface
  local estado
  local quantidade_validas=0
  local quantidade_ativas=0

  mapfile -t interfaces < <(listar_interfaces)

  imprimir_secao "INTERFACES DE REDE"
  if ((${#interfaces[@]} == 0)); then
    echo "ERRO: nenhuma interface de rede foi encontrada."
    return 1
  fi

  printf '%-16s %-10s %-19s %s\n' "INTERFACE" "ESTADO" "MAC" "MTU"
  for iface in "${interfaces[@]}"; do
    estado="$(ler_atributo_interface "${iface}" operstate)"
    printf '%-16s %-10s %-19s %s\n' "${iface}" "${estado}" \
      "$(ler_atributo_interface "${iface}" address)" \
      "$(ler_atributo_interface "${iface}" mtu)"
    if [[ "${iface}" != "lo" ]]; then
      ((quantidade_validas++))
      [[ "${estado}" == "up" ]] && ((quantidade_ativas++))
    fi
  done

  echo
  echo "Total de interfaces (sem loopback): ${quantidade_validas}"
  echo "Interfaces ativas (estado up): ${quantidade_ativas}"

  if ((quantidade_validas == 0)); then
    echo "ERRO: apenas a interface loopback existe; não há interfaces" \
      "de rede disponíveis."
    return 1
  fi
  if ((quantidade_ativas == 0)); then
    echo "AVISO: nenhuma interface de rede está ativa (up)."
  fi
  return 0
}
