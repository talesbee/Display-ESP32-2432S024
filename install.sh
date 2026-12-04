#!/usr/bin/env bash
set -e

REPO_RAW="https://raw.githubusercontent.com/talesbee/Display-ESP32-2432S024/main"

# Detecta o diretório de configuração do HA (/config ou /homeassistant)
if [ -d "/config" ]; then
  HA_DIR="/config"
elif [ -d "/homeassistant" ]; then
  HA_DIR="/homeassistant"
else
  echo "Erro: Diretorio do Home Assistant nao encontrado."
  exit 1
fi

# Recebe o nome via argumento ou pergunta interativamente
NOME_AMIGAVEL="$1"
if [ -z "$NOME_AMIGAVEL" ]; then
  read -rp "Digite o nome do display (ex: Display Escritorio): " NOME_AMIGAVEL
fi
[ -z "$NOME_AMIGAVEL" ] && NOME_AMIGAVEL="Display ESP32"

SPOTIFY_ENTITY="$2"
if [ -z "$SPOTIFY_ENTITY" ]; then
  read -rp "Entidade do Spotify [media_player.escritorio_spotify]: " SPOTIFY_ENTITY
fi
[ -z "$SPOTIFY_ENTITY" ] && SPOTIFY_ENTITY="media_player.escritorio_spotify"

# Converte o nome para slug (ex: "Display Escritorio" -> "display_escritorio" e "display-escritorio")
SLUG_UNDER=$(echo "$NOME_AMIGAVEL" | iconv -t ascii//TRANSLIT 2>/dev/null || echo "$NOME_AMIGAVEL" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/_/g; s/^_|_$//g')
SLUG_DASH=$(echo "$SLUG_UNDER" | tr '_' '-')

echo "==> Configurando '${NOME_AMIGAVEL}' (prefixo: ${SLUG_UNDER})..."

# 1. Garante suporte a packages no configuration.yaml
mkdir -p "${HA_DIR}/packages"
CONFIG_FILE="${HA_DIR}/configuration.yaml"
if ! grep -q "include_dir_named packages" "$CONFIG_FILE"; then
  echo "==> Habilitando packages no configuration.yaml..."
  if grep -q "^homeassistant:" "$CONFIG_FILE"; then
    sed -i '/^homeassistant:/a \  packages: !include_dir_named packages' "$CONFIG_FILE"
  else
    printf "\nhomeassistant:\n  packages: !include_dir_named packages\n" >> "$CONFIG_FILE"
  fi
fi

# 2. Gera o pacote completo no Home Assistant
PACKAGE_FILE="${HA_DIR}/packages/${SLUG_UNDER}.yaml"
cat << EOF > "$PACKAGE_FILE"
input_number:
  ${SLUG_UNDER}_brilho_minimo:
    name: "${NOME_AMIGAVEL} - Brilho Mínimo"
    min: 1
    max: 100
    step: 1
    initial: 10
    unit_of_measurement: "%"
    icon: mdi:brightness-4

  ${SLUG_UNDER}_brilho_maximo:
    name: "${NOME_AMIGAVEL} - Brilho Máximo"
    min: 5
    max: 100
    step: 1
    initial: 80
    unit_of_measurement: "%"
    icon: mdi:brightness-7

input_select:
  ${SLUG_UNDER}_quantidade_botoes:
    name: "${NOME_AMIGAVEL} - Quantidade de Botões"
    options: ["1", "2", "3", "4"]
    initial: "2"
    icon: mdi:view-grid

  ${SLUG_UNDER}_botao_1_icone:
    name: "${NOME_AMIGAVEL} - Botão 1 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]
    initial: "lightbulb"
  ${SLUG_UNDER}_botao_2_icone:
    name: "${NOME_AMIGAVEL} - Botão 2 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]
    initial: "fan"
  ${SLUG_UNDER}_botao_3_icone:
    name: "${NOME_AMIGAVEL} - Botão 3 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]
    initial: "television"
  ${SLUG_UNDER}_botao_4_icone:
    name: "${NOME_AMIGAVEL} - Botão 4 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]
    initial: "power"

input_text:
  ${SLUG_UNDER}_botao_1_nome:
    name: "${NOME_AMIGAVEL} - Botão 1 Nome"
    initial: "Luz"
    max: 24
  ${SLUG_UNDER}_botao_2_nome:
    name: "${NOME_AMIGAVEL} - Botão 2 Nome"
    initial: "Ventilador"
    max: 24
  ${SLUG_UNDER}_botao_3_nome:
    name: "${NOME_AMIGAVEL} - Botão 3 Nome"
    initial: "TV"
    max: 24
  ${SLUG_UNDER}_botao_4_nome:
    name: "${NOME_AMIGAVEL} - Botão 4 Nome"
    initial: "Tomada"
    max: 24

template:
  - sensor:
      - name: "${NOME_AMIGAVEL} Botão 1 Estado"
        unique_id: ${SLUG_UNDER}_botao_1_estado
        state: "{{ 'off' }}"
      - name: "${NOME_AMIGAVEL} Botão 2 Estado"
        unique_id: ${SLUG_UNDER}_botao_2_estado
        state: "{{ 'off' }}"
      - name: "${NOME_AMIGAVEL} Botão 3 Estado"
        unique_id: ${SLUG_UNDER}_botao_3_estado
        state: "{{ 'off' }}"
      - name: "${NOME_AMIGAVEL} Botão 4 Estado"
        unique_id: ${SLUG_UNDER}_botao_4_estado
        state: "{{ 'off' }}"
      - name: "${NOME_AMIGAVEL} Spotify Estado"
        unique_id: ${SLUG_UNDER}_spotify_estado
        state: "{{ states('${SPOTIFY_ENTITY}') }}"
      - name: "${NOME_AMIGAVEL} Spotify Título"
        unique_id: ${SLUG_UNDER}_spotify_titulo
        state: "{{ state_attr('${SPOTIFY_ENTITY}', 'media_title') or 'Sem mídia' }}"
      - name: "${NOME_AMIGAVEL} Spotify Artista"
        unique_id: ${SLUG_UNDER}_spotify_artista
        state: "{{ state_attr('${SPOTIFY_ENTITY}', 'media_artist') or 'Spotify' }}"

script:
  ${SLUG_UNDER}_acionar_botao:
    alias: "${NOME_AMIGAVEL} - Acionar Botão"
    mode: parallel
    fields:
      slot:
        description: "Slot pressionado (1 a 4)"
    sequence:
      - choose:
          - conditions: "{{ slot == '1' }}"
            sequence: []
          - conditions: "{{ slot == '2' }}"
            sequence: []
          - conditions: "{{ slot == '3' }}"
            sequence: []
          - conditions: "{{ slot == '4' }}"
            sequence: []

  ${SLUG_UNDER}_spotify_play_pause:
    alias: "${NOME_AMIGAVEL} - Spotify Play/Pause"
    sequence:
      - action: media_player.media_play_pause
        target:
          entity_id: ${SPOTIFY_ENTITY}

  ${SLUG_UNDER}_spotify_proxima:
    alias: "${NOME_AMIGAVEL} - Spotify Próxima Faixa"
    sequence:
      - action: media_player.media_next_track
        target:
          entity_id: ${SPOTIFY_ENTITY}
EOF

# 3. Baixa os módulos do ESPHome e cria o arquivo do dispositivo
ESPHOME_DIR="${HA_DIR}/esphome"
mkdir -p "${ESPHOME_DIR}/display_esp32_base/display_esp32" "${ESPHOME_DIR}/display_esp32_base/fonts"

curl -fsSL "${REPO_RAW}/display.yaml" -o "${ESPHOME_DIR}/display_esp32_base/display.yaml"
for mod in brilho clima controles spotify; do
  curl -fsSL "${REPO_RAW}/display_esp32/${mod}.yaml" -o "${ESPHOME_DIR}/display_esp32_base/display_esp32/${mod}.yaml"
done
curl -fsSL "${REPO_RAW}/fonts/materialdesignicons-webfont.ttf" -o "${ESPHOME_DIR}/display_esp32_base/fonts/materialdesignicons-webfont.ttf"

cat << EOF > "${ESPHOME_DIR}/${SLUG_DASH}.yaml"
substitutions:
  device_name: "${SLUG_DASH}"
  friendly_name: "${NOME_AMIGAVEL}"
  device_prefix: "${SLUG_UNDER}"
  spotify_entity: "${SPOTIFY_ENTITY}"

packages:
  base: !include display_esp32_base/display.yaml
EOF

echo ""
echo "Instalacao concluida!"
echo "1. Pacote criado em: ${PACKAGE_FILE} (configure as entidades reais dos 4 botoes nele)"
echo "2. Dispositivo ESPHome criado em: ${ESPHOME_DIR}/${SLUG_DASH}.yaml"
echo "3. Reinicie o Home Assistant (ou recarregue YAML em Ferramentas de Desenvolvedor) e compile o firmware no ESPHome."