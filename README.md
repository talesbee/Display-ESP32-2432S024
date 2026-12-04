# Display Inteligente ESP32 (2432S024) + Home Assistant

Interface gráfica embarcada em **LVGL** para a placa **ESP32-2432S024** (display TFT ST7789V 2.4" 320x240 com touch resistivo XPT2046), integrada ao **Home Assistant** via ESPHome.

O projeto transforma o display em uma central de mesa ou parede com relógio, monitoramento climático local, controle adaptativo de iluminação e acionamento dinâmico de dispositivos e mídia (Spotify) — com suporte a **múltiplos displays** na mesma casa através de prefixos isolados.

## Funcionalidades Principais

* **Tela de Descanso (Relógio e Clima):** Exibe hora, data sincronizada com o Home Assistant, temperatura e umidade locais lidas via sensor **AHT10** (I2C).

* **Gerenciamento Inteligente de Brilho (3 Modos):**

  * **Automático:** Ajusta o backlight continuamente com base na leitura do sensor LDR frontal, respeitando os limites mínimo e máximo configurados no Home Assistant.

  * **Brilho Configurado:** Mantém o brilho fixo no percentual definido como máximo no Home Assistant.

  * **Desligado:** Apaga completamente o backlight da tela. Tocar na tela apagada apenas a reativa para o modo Automático sem acionar botões acidentalmente.

* **Controle Dinâmico de Dispositivos (1 a 4 Slots):** O layout da tela de controles se reorganiza automaticamente conforme a quantidade de botões selecionada no Home Assistant (`1`, `2`, `3` ou `4`), refletindo nome, ícone e estado (`on`, `off` ou indisponível) em tempo real.

* **Player Spotify Dedicado:** Assume a tela automaticamente quando há música tocando ou pausada, exibindo título com rolagem, artista, barra de progresso interpolada localmente e controles de *Play/Pause* e *Próxima Faixa* com feedback visual de carregamento (*spinner*).

## Pré-requisitos (Integração Spotify)

Para que a tela dedicada de mídia e o monitoramento de reprodução funcionem, o **Spotify** precisa estar previamente integrado e autenticado no seu Home Assistant:

1. No Home Assistant, acesse **Configurações → Dispositivos e Serviços → Adicionar Integração** e procure por **Spotify** (ou utilize o add-on *Spotify Connect* / *Music Assistant*, caso prefira controlar um player local).
2. Conclua a autenticação com a sua conta Spotify (exige conta *Spotify Premium* para controle de reprodução via API).
3. Após concluir, acesse **Configurações → Dispositivos e Serviços → Entidades**, filtre por `media_player` e anote o **ID da entidade** criada (por exemplo: `media_player.spotify_seu_nome` ou `media_player.escritorio_spotify`). Você precisará informar esse ID no comando de instalação abaixo.

## Instalação Rápida (Comando Único)

O repositório inclui um script automatizado (`install.sh`) que configura tanto o **Home Assistant** (criando um *Package* isolado com todos os helpers, sensores template e scripts) quanto o **ESPHome** (baixando os módulos e gerando o arquivo YAML com o nome escolhido).

### 1. Execute o instalador no terminal do Home Assistant

Abra o terminal do Home Assistant (via add-on *Terminal & SSH* ou *Studio Code Server*) e rode o comando passando o **nome do display** e o **ID da entidade do Spotify** obtido no passo anterior:

```bash
curl -fsSL https://raw.githubusercontent.com/talesbee/Display-ESP32-2432S024/main/install.sh | bash -s -- "Display Escritorio" "media_player.escritorio_spotify"
```

*(Caso execute sem argumentos, o script solicitará o nome e a entidade interativamente).*

**O que o script faz automaticamente:**

1. Habilita `packages: !include_dir_named packages` no `configuration.yaml` (caso ainda não esteja ativo).

2. Gera o pacote `/config/packages/display_escritorio.yaml` contendo todos os `input_number`, `input_select`, `input_text`, `template sensors` e `scripts` já prefixados e apontando para a sua entidade do Spotify.

3. Baixa a base modular do firmware para `/config/esphome/display_esp32_base/` e cria o dispositivo `/config/esphome/display-escritorio.yaml` pronto para compilar.

> **Múltiplos Displays:** Para adicionar um segundo display em outro cômodo, basta rodar o mesmo comando alterando o nome (ex: `"Display Quarto"`). Cada unidade terá suas próprias entidades isoladas sem conflito.

### 2. Vincule seus dispositivos reais no pacote gerado

Abra o arquivo gerado em `/config/packages/<nome_do_display>.yaml` e substitua os estados e ações de exemplo pelas entidades reais da sua casa (lâmpadas, tomadas, TV, ventilador, etc.):

```yaml
template:
  - sensor:
      - name: "Display Escritorio Botão 1 Estado"
        unique_id: display_escritorio_botao_1_estado
        state: "{{ states('light.luz_escritorio') }}" # <-- Sua entidade aqui
```

E na seção `script:` do mesmo arquivo, adicione a ação correspondente a cada slot:

```yaml
script:
  display_escritorio_acionar_botao:
    sequence:
      - choose:
          - conditions: "{{ slot == '1' }}"
            sequence:
              - action: homeassistant.toggle
                target:
                  entity_id: light.luz_escritorio # <-- Sua entidade aqui
```

### 3. Recarregue o Home Assistant e grave o firmware

1. No Home Assistant, acesse **Ferramentas de Desenvolvedor → YAML** e clique em **Reiniciar** (necessário na primeira vez se `packages` foi habilitado agora) ou recarregue **Templates**, **Scripts** e **Helpers**.

2. Verifique se o seu `/config/esphome/secrets.yaml` possui as chaves `wifi_ssid`, `wifi_password` e `key`.

3. Abra o painel do **ESPHome**, localize o card **Display Escritorio** e clique em **Install** para gravar na placa.

## Hardware e Pinagem

| Componente | Interface / Pino | Observações | 
| ----- | ----- | ----- | 
| **Display TFT (ST7789V)** | SPI (`CLK: 14`, `MOSI: 13`, `MISO: 12`, `CS: 15`, `DC: 2`) | Orientação paisagem (`rotation: 270`, 320x240 px) | 
| **Touchscreen (XPT2046)** | SPI compartilhado (`CS: 33`, `IRQ: 36`) | Calibrado para toque resistivo | 
| **Backlight LCD** | PWM (`GPIO27`) | Frequência 1000 Hz | 
| **LED RGB Frontal** | PWM (`R: 4`, `G: 16`, `B: 17`) | Ânodo comum (`inverted: true`) | 
| **Sensor LDR (Luz)** | ADC (`GPIO34`, atenuação `12dB`) | Calibrado com resistor R15 de `100kΩ` (`0.14V` claro a `3.00V` escuro) | 
| **Sensor AHT10 (Clima)** | I2C (`SDA: 21`, `SCL: 22`, endereço `0x38`) | Leitura de temperatura e umidade a cada 30s | 

## Estrutura do Repositório

```text
├── install.sh                    # Instalador automatizado (Home Assistant + ESPHome)
├── display.yaml                  # Configuração base, hardware, touchscreen e telas iniciais
├── fonts/
│   └── materialdesignicons-webfont.ttf
└── display_esp32/
    ├── brilho.yaml               # Entidade select de modo, leitura LDR e temporizadores
    ├── clima.yaml                # Leitura do sensor AHT10 e formatação do texto climático
    ├── controles.yaml            # Layouts dinâmicos (1 a 4 botões) e retorno ao relógio
    └── spotify.yaml              # Sincronização de mídia, barra de progresso e comandos Spotify
```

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

## Entidades Expostas pelo ESP32

Os IDs das entidades no Home Assistant são gerados automaticamente a partir do **nome escolhido na instalação**, convertido para letras minúsculas, sem acentos e com espaços substituídos por sublinhados (`_`):

| Nome informado no `install.sh` | Prefixo gerado (`<prefixo>`) |
| :--- | :--- |
| `"Display Escritório"` | `display_escritorio` |
| `"Display Quarto"` | `display_quarto` |
| `"Painel Sala"` | `painel_sala` |

Após adicionar o dispositivo na integração **ESPHome** do Home Assistant, as seguintes entidades ficarão disponíveis:

* `select.<prefixo>_modo_display`: Alterna entre `Automatico`, `Brilho Configurado` e `Desligado`.
* `light.<prefixo>_brilho_display`: Controle direto do backlight PWM.
* `light.<prefixo>_led_rgb_fisico`: Controle do LED RGB integrado à placa.
* `sensor.<prefixo>_temperatura_display`: Temperatura ambiente (°C) do sensor AHT10.
* `sensor.<prefixo>_umidade_display`: Umidade relativa (%) do sensor AHT10.
* `sensor.<prefixo>_luminosidade_display`: Tensão medida no divisor resistivo do LDR (V).
