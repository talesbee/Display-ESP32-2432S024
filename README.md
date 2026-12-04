# Display Inteligente ESP32 (2432S024) + Home Assistant

Interface gráfica embarcada em **LVGL** para a placa **ESP32-2432S024** (display TFT ST7789V 2.4" 320x240 com touch resistivo XPT2046), integrada ao **Home Assistant** via ESPHome.

O projeto transforma o display em uma central de mesa ou parede com relógio, monitoramento climático local, controle adaptativo de iluminação e acionamento dinâmico de dispositivos e mídia (Spotify).

---

## Funcionalidades Principais

* **Tela de Descanso (Relógio e Clima):** Exibe hora, data sincronizada com o Home Assistant, temperatura e umidade locais lidas via sensor **AHT10** (I2C).
* **Gerenciamento Inteligente de Brilho (3 Modos):**
  * **Automático:** Ajusta o backlight continuamente com base na leitura do sensor LDR frontal, respeitando os limites mínimo e máximo configurados no Home Assistant.
  * **Brilho Configurado:** Mantém o brilho fixo no percentual definido como máximo no Home Assistant.
  * **Desligado:** Apaga completamente o backlight da tela. Tocar na tela apagada apenas a reativa para o modo Automático sem acionar botões acidentalmente.
* **Controle Dinâmico de Dispositivos (1 a 4 Slots):** O layout da tela de controles se reorganiza automaticamente conforme a quantidade de botões selecionada no Home Assistant (`1`, `2`, `3` ou `4`), refletindo nome, ícone e estado (`on`, `off` ou indisponível) em tempo real.
* **Player Spotify Dedicado:** Assume a tela automaticamente quando há música tocando ou pausada, exibindo título com rolagem, artista, barra de progresso interpolada localmente e controles de *Play/Pause* e *Próxima Faixa* com feedback visual de carregamento (*spinner*).

---

## Hardware e Pinagem

| Componente | Interface / Pino | Observações |
| :--- | :--- | :--- |
| **Display TFT (ST7789V)** | SPI (`CLK: 14`, `MOSI: 13`, `MISO: 12`, `CS: 15`, `DC: 2`) | Orientação paisagem (`rotation: 270`, 320x240 px) |
| **Touchscreen (XPT2046)** | SPI compartilhado (`CS: 33`, `IRQ: 36`) | Calibrado para toque resistivo |
| **Backlight LCD** | PWM (`GPIO27`) | Frequência 1000 Hz |
| **LED RGB Frontal** | PWM (`R: 4`, `G: 16`, `B: 17`) | Ânodo comum (`inverted: true`) |
| **Sensor LDR (Luz)** | ADC (`GPIO34`, atenuação `12dB`) | Calibrado com resistor R15 de `100kΩ` (`0.14V` claro a `3.00V` escuro) |
| **Sensor AHT10 (Clima)** | I2C (`SDA: 21`, `SCL: 22`, endereço `0x38`) | Leitura de temperatura e umidade a cada 30s |

---

## Estrutura do Projeto

O código é modularizado utilizando `packages` do ESPHome para facilitar a manutenção:

```text
├── display.yaml                  # Configuração base, hardware, touchscreen e telas iniciais
├── fonts/
│   └── materialdesignicons-webfont.ttf
└── display_esp32/
    ├── brilho.yaml               # Entidade select de modo, leitura LDR e temporizadores
    ├── clima.yaml                # Leitura do sensor AHT10 e formatação do texto climático
    ├── controles.yaml            # Layouts dinâmicos (1 a 4 botões) e retorno ao relógio
    └── spotify.yaml              # Sincronização de mídia, barra de progresso e comandos Spotify
```

---

## Guia de Uso na Tela

### 1. Tela do Relógio (Descanso)
* **1º Toque (no modo Automático):** Ilumina a tela em 100% por 10 segundos para facilitar a leitura no escuro.
* **2º Toque (ou 1º toque no modo Brilho Configurado):** Abre a tela de controles de dispositivos.
* **Ícone Verde (Canto Inferior Esquerdo):** Aparece apenas quando o Spotify está ativo (`playing` ou `paused`) e abre a tela do player.
* **Ícone de Brilho (Canto Inferior Direito):** Alterna ciclicamente entre os modos **Automático**, **Brilho Configurado** e **Desligado**.

### 2. Tela de Controles
* Exibe de **1 a 4 botões** com borda branca (desligado), verde (ligado) ou vermelha (indisponível).
* **Ícone de Relógio (Canto Inferior Esquerdo):** Retorna imediatamente para a tela do relógio.
* **Retorno Automático:** Volta sozinho para o relógio (ou Spotify, se estiver tocando) após **30 segundos** sem interação.

### 3. Tela do Spotify
* **Botões Centrais:** *Play/Pause* e *Próxima faixa*. Exibem um indicador giratório até que o Home Assistant confirme a mudança de estado.
* **Ícone de Relógio (Canto Inferior Esquerdo):** Volta para o relógio e mantém nele mesmo com música tocando.
* **Ícone de Dispositivos (Canto Inferior Direito):** Abre a tela de controles.
* **Timeout de Pausa:** Se a música ficar pausada por **60 segundos**, a tela retorna automaticamente para o relógio.

---

## Configuração Necessária no Home Assistant

Para que o display saia da tela de carregamento inicial, todas as entidades abaixo precisam existir e estar disponíveis no Home Assistant.

### 1. Helpers (`input_number`, `input_select`, `input_text`)

Adicione ao seu `configuration.yaml` (ou crie via interface em **Configurações → Dispositivos e Serviços → Helpers**):

```yaml
input_number:
  display_brilho_minimo:
    name: "Display - Brilho Mínimo"
    min: 1
    max: 100
    step: 1
    unit_of_measurement: "%"
    icon: mdi:brightness-4

  display_brilho_maximo:
    name: "Display - Brilho Máximo"
    min: 5
    max: 100
    step: 1
    unit_of_measurement: "%"
    icon: mdi:brightness-7

input_select:
  display_quantidade_botoes:
    name: "Display - Quantidade de Botões"
    options:
      - "1"
      - "2"
      - "3"
      - "4"
    icon: mdi:view-grid

  display_botao_1_icone:
    name: "Display - Botão 1 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]
  display_botao_2_icone:
    name: "Display - Botão 2 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]
  display_botao_3_icone:
    name: "Display - Botão 3 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]
  display_botao_4_icone:
    name: "Display - Botão 4 Ícone"
    options: ["lightbulb", "lightbulb-outline", "power", "television", "fan"]

input_text:
  display_botao_1_nome:
    name: "Display - Botão 1 Nome"
    max: 24
  display_botao_2_nome:
    name: "Display - Botão 2 Nome"
    max: 24
  display_botao_3_nome:
    name: "Display - Botão 3 Nome"
    max: 24
  display_botao_4_nome:
    name: "Display - Botão 4 Nome"
    max: 24
```

### 2. Sensores Template (Estados dos Botões e Spotify)

Substitua as entidades de exemplo (`light.escritorio`, `switch.ventilador`, etc.) pelas entidades reais da sua casa e ajuste `media_player.escritorio_spotify` caso o ID do seu player seja diferente (lembrando de atualizar também em `display_esp32/spotify.yaml`):

```yaml
template:
  - sensor:
      # Estados dos 4 slots (devem retornar "on", "off" ou outro valor para indisponível)
      - name: "Display Botão 1 Estado"
        unique_id: display_botao_1_estado
        state: "{{ states('light.luz_escritorio') }}"

      - name: "Display Botão 2 Estado"
        unique_id: display_botao_2_estado
        state: "{{ states('switch.ventilador_escritorio') }}"

      - name: "Display Botão 3 Estado"
        unique_id: display_botao_3_estado
        state: "{{ states('media_player.tv_escritorio') }}"

      - name: "Display Botão 4 Estado"
        unique_id: display_botao_4_estado
        state: "{{ states('light.fita_led') }}"

      # Metadados do Spotify
      - name: "Display Spotify Estado"
        unique_id: display_spotify_estado
        state: "{{ states('media_player.escritorio_spotify') }}"

      - name: "Display Spotify Título"
        unique_id: display_spotify_titulo
        state: "{{ state_attr('media_player.escritorio_spotify', 'media_title') or 'Sem mídia' }}"

      - name: "Display Spotify Artista"
        unique_id: display_spotify_artista
        state: "{{ state_attr('media_player.escritorio_spotify', 'media_artist') or 'Spotify' }}"
```

### 3. Scripts de Acionamento (`scripts.yaml`)

Crie os três scripts que o display chama ao pressionar os botões físicos na tela:

```yaml
display_acionar_botao:
  alias: "Display - Acionar Botão"
  mode: parallel
  fields:
    slot:
      description: "Número do slot pressionado (1 a 4)"
  sequence:
    - choose:
        - conditions: "{{ slot == '1' }}"
          sequence:
            - action: homeassistant.toggle
              target:
                entity_id: light.luz_escritorio
        - conditions: "{{ slot == '2' }}"
          sequence:
            - action: homeassistant.toggle
              target:
                entity_id: switch.ventilador_escritorio
        - conditions: "{{ slot == '3' }}"
          sequence:
            - action: homeassistant.toggle
              target:
                entity_id: media_player.tv_escritorio
        - conditions: "{{ slot == '4' }}"
          sequence:
            - action: homeassistant.toggle
              target:
                entity_id: light.fita_led

display_spotify_play_pause:
  alias: "Display - Spotify Play/Pause"
  sequence:
    - action: media_player.media_play_pause
      target:
        entity_id: media_player.escritorio_spotify

display_spotify_proxima:
  alias: "Display - Spotify Próxima Faixa"
  sequence:
    - action: media_player.media_next_track
      target:
        entity_id: media_player.escritorio_spotify
```

---

## Entidades Expostas pelo ESP32 no Home Assistant

Após conectar o dispositivo via integração ESPHome, as seguintes entidades ficarão disponíveis para uso em automações e dashboards:

* `select.display_esp32_modo_display`: Alterna entre `Automatico`, `Brilho Configurado` e `Desligado`.
* `light.display_esp32_brilho_display`: Controle direto do backlight PWM.
* `light.display_esp32_led_rgb_fisico`: Controle do LED RGB integrado à placa.
* `sensor.display_esp32_temperatura_display`: Temperatura ambiente (°C) do sensor AHT10.
* `sensor.display_esp32_umidade_display`: Umidade relativa (%) do sensor AHT10.
* `sensor.display_esp32_luminosidade_display`: Tensão medida no divisor resistivo do LDR (V).

---

## Instalação e Compilação

1. Crie um arquivo `secrets.yaml` na raiz do ESPHome contendo:
   ```yaml
   wifi_ssid: "SEU_WIFI"
   wifi_password: "SUA_SENHA_WIFI"
   key: "SUA_CHAVE_API_ESPHOME_BASE64"
   ```
2. Compile e faça o upload via ESPHome (`esphome run display.yaml`).
3. Na primeira inicialização, a tela permanecerá no spinner *"Carregando configuração..."* até que todos os helpers e sensores template acima tenham um estado válido no Home Assistant.
