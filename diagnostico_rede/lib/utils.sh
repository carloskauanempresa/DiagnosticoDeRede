err() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] ERRO: $*" >&2
}

escapar_markup() {
  local texto="$1"
  texto="${texto//&/&amp;}"
  texto="${texto//</&lt;}"
  texto="${texto//>/&gt;}"
  echo "${texto}"
}

mostrar_erro() {
  local mensagem="$1"
  err "${mensagem}"
  yad --title="${APP_TITULO} - Erro" --image=dialog-error \
    --text="$(escapar_markup "${mensagem}")" --button="OK:0" \
    --center --width=420 >/dev/null 2>&1
}

mostrar_info() {
  local mensagem="$1"
  yad --title="${APP_TITULO}" --image=dialog-information \
    --text="$(escapar_markup "${mensagem}")" --button="OK:0" \
    --center --width=420 >/dev/null 2>&1
}

mostrar_texto() {
  local titulo="$1"
  local mensagem="${2:-}"
  yad --text-info --title="${APP_TITULO} - ${titulo}" \
    --text="$(escapar_markup "${mensagem}")" \
    --fontname="Monospace 10" --width=820 --height=540 --center \
    --button="Voltar:0" >/dev/null 2>&1
}

pedir_texto() {
  local titulo="$1"
  local rotulo="$2"
  local padrao="$3"
  yad --entry --title="${APP_TITULO} - ${titulo}" \
    --entry-label="${rotulo}" --entry-text="${padrao}" \
    --button="Cancelar:1" --button="OK:0" --center --width=420 2>/dev/null
}

executar_com_aguarde() {
  local mensagem="$1"
  shift
  local pid_janela
  local status

  yad --title="${APP_TITULO}" --text="${mensagem}" --no-buttons \
    --center --width=350 >/dev/null 2>&1 &
  pid_janela=$!

  "$@"
  status=$?

  kill "${pid_janela}" 2>/dev/null
  wait "${pid_janela}" 2>/dev/null
  return "${status}"
}

imprimir_secao() {
  echo "=================================================================="
  echo " $1"
  echo "=================================================================="
}

indentar() {
  local recuo="$1"
  local linha
  while IFS= read -r linha; do
    echo "${recuo}${linha}"
  done
}

verificar_ambiente_grafico() {
  if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
    err "Nenhum ambiente gráfico detectado (DISPLAY/WAYLAND_DISPLAY)."
    return 1
  fi
  return 0
}

verificar_dependencias() {
  local cmd
  local -a faltando=()

  for cmd in "${DEPENDENCIAS[@]}"; do
    if ! command -v "${cmd}" >/dev/null 2>&1; then
      faltando+=("${cmd}")
    fi
  done

  if ((${#faltando[@]} > 0)); then
    if command -v yad >/dev/null 2>&1; then
      mostrar_erro "Ferramentas ausentes: ${faltando[*]}. Instale-as e \
execute novamente."
    else
      err "Ferramentas ausentes: ${faltando[*]}."
    fi
    return 1
  fi
  return 0
}
