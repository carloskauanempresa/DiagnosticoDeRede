testar_ping() {
  local destino="$1"
  local saida
  local perda
  local media

  if saida="$(LC_ALL=C ping -c "${PING_QUANTIDADE}" -W "${PING_TIMEOUT}" \
    "${destino}" 2>&1)"; then
    perda="$(grep -oE '[0-9.]+% packet loss' <<<"${saida}" | cut -d'%' -f1)"
    media="$(awk -F'/' '/^(rtt|round-trip)/ { print $5 }' <<<"${saida}")"
    echo "  SUCESSO: ${destino} respondeu (perda: ${perda:-?}%," \
      "latência média: ${media:-?} ms)"
    return 0
  fi
  echo "  FALHA: ${destino} não respondeu a ${PING_QUANTIDADE} pacotes" \
    "ICMP (falha de conectividade)."
  return 1
}

testar_gateway() {
  local gateway
  echo "Teste com o gateway padrão:"
  if ! gateway="$(obter_gateway_padrao)"; then
    echo "  NÃO REALIZADO: não existe rota padrão/gateway configurado."
    return 2
  fi
  testar_ping "${gateway}"
}

testar_destino_externo() {
  local destino="$1"
  echo "Teste com o destino externo (${destino}):"
  if ! validar_destino "${destino}"; then
    echo "  ERRO: '${destino}' não é um IPv4 ou nome de host válido."
    return 3
  fi
  testar_ping "${destino}"
}

gerar_diagnostico_conectividade() {
  local destino="$1"
  local status_gateway
  local status_externo

  imprimir_secao "CONECTIVIDADE"
  testar_gateway
  status_gateway=$?
  echo
  testar_destino_externo "${destino}"
  status_externo=$?

  ((status_gateway == 0 && status_externo == 0))
}
