*[English](README.md) | Portugues*

# LineageOS 18.1 (GSI) no Realme C21: notas e correções

Notas de quem instalou uma GSI do LineageOS 18.1 (Android 11) no **Realme C21 (RMX3201,
MediaTek MT6765 / Helio G35)** e precisou corrigir alguns recursos que não funcionavam de
imediato: boot que voltava ao recovery depois de formatar, NFC, fone de ouvido com fio e a
autenticação do adb.

O valor principal deste repositório está nas **correções** (os módulos do Magisk e os scripts
em `modulos/` e `scripts/`) e no diagnóstico de cada problema. A parte de instalação da ROM
está resumida e aponta para as ferramentas oficiais.

*English: notes (in Portuguese) and Magisk modules to fix NFC, wired-headset detection,
post-wipe boot loops and unauthenticated adb on a Realme C21 running AndyYan's LineageOS 18.1
GSI.*

Tudo foi feito em um único aparelho, em novembro de 2026, num PC com Windows. Onde algo não
foi testado ou não pôde ser confirmado, o texto diz.

## Avisos

- Trocar o sistema de um aparelho exige desbloquear o bootloader, o que **apaga todos os
  dados** e anula a garantia. Faça backup antes e por sua conta e risco.
- Este guia parte de um aparelho cujo bootloader o dono já desbloqueou. A mecânica do
  desbloqueio em si não é o tema aqui; use a documentação do mtkclient para isso.
- Com bootloader desbloqueado e root, apps de banco e carteiras podem se recusar a funcionar,
  e a Carteira do Google não deve funcionar.
- Faça os backups de partições **antes** de alterar qualquer coisa. São o caminho de volta.

## O que funciona no final

| Item | Situação |
|---|---|
| Boot, assistente de configuração, bloqueio com PIN e digital | Funciona |
| Wi-Fi, Bluetooth, rede móvel (LTE), chamadas (áudio, microfone, viva-voz) | Funciona |
| Câmera (foto e vídeo), GPS, sensores | Funciona |
| NFC | Funciona com o módulo `oplus_nfc_config` |
| Fone de ouvido com fio | Funciona com a detecção alternativa ligada |
| Brilho da tela (legível sob o sol, extra escuro à noite) | Funciona com a opção de escala da luz de fundo e o módulo `brilho_minimo_extra` |
| Criptografia dos dados (FBE) | Ativa |
| WhatsApp sem serviços do Google, com restauração do backup local | Funciona |
| Carteira (Mercado Pago) como pagamento padrão por NFC | Login e configuração funcionam; transação real numa maquininha não foi testada |
| Verificação facial em apps que usam FaceTec (Mercado Pago) | **Não funciona**: "não foi possível ver seu rosto", embora a câmera frontal funcione em outros apps. Funcionava no sistema original. Sem correção encontrada |

Não testado: SMS, rádio FM, hotspot, espelhamento de tela.

## Ferramentas e arquivos

| Item | Onde |
|---|---|
| Python 3 (usamos 3.12) | python.org ou Microsoft Store |
| mtkclient | <https://github.com/bkerler/mtkclient> (baixe o repositório; **não existe** `pip install mtkclient`) |
| Android platform-tools (`adb`, `fastboot`) | <https://developer.android.com/tools/releases/platform-tools> |
| 7-Zip | <https://www.7-zip.org> |
| GSI do LineageOS 18.1 | <https://sourceforge.net/projects/andyyan-gsi/files/lineage-18.x/> |
| Magisk (APK) | <https://github.com/topjohnwu/Magisk/releases> |

Sobre a GSI: usamos `lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img.xz`, a última build da
série 18.1 do AndyYan (janeiro de 2024). A variante é `arm64` (64 bits), `b` (system-as-root,
o que este aparelho usa), `v` (sem apps do Google), `S` (com o superusuário do phh); para a
série 18.1 só existe a variante "S". O projeto não publica checksums; o SHA-256 do `.xz` que
baixamos foi `EE126763EE3A03518D829C9AE08204A535342C062936B3124BD0E93E623FF941`. Usamos o
Magisk 31.1.

## Visão geral da instalação

O caminho que funcionou, em ordem:

1. Preparar o mtkclient e o acesso USB ao modo BROM do chip (abaixo).
2. Fazer os backups das partições pelo mtkclient em BROM.
3. Desbloquear o bootloader pelo mtkclient (consulte a documentação do projeto).
4. Gravar a GSI na partição `system` pelo fastbootd.
5. Apagar os dados pelo BROM (não pelo recovery — veja o Problema 1).
6. Instalar o Magisk e aplicar as correções deste repositório.

### Acesso USB em BROM (Windows)

Foi a parte que mais deu trabalho. A combinação que funcionou:

1. Deixe o aparelho com o driver serial original da MediaTek (aparece em "Portas (COM e LPT)").
2. Instale o **UsbDk** (<https://github.com/daynix/UsbDk/releases>) e reinicie o PC.
3. Use o mtkclient sem alterar o código.

O que **não** funciona e custa horas: trocar o driver pelo Zadig (WinUSB ou libusbK) no
dispositivo BROM. Com WinUSB o mtkclient repete `USB enumeration error: Operation not
supported`. Se você já trocou, remova o driver do Zadig (`pnputil /enum-devices /connected`
para achar e `pnputil /remove-device "<ID>"` num terminal de administrador) antes de instalar
o UsbDk.

Não confirmamos de onde veio o driver serial da MediaTek neste PC, nem se o Winfsp citado na
documentação do mtkclient é necessário (não o instalamos).

### Entrar em BROM

Não há comando de `adb` para o BROM; é pelos botões.

1. **Rode o comando do mtkclient primeiro.** Ele fica esperando o aparelho.
2. Com o aparelho **desligado**, segure **Volume Up + Volume Down juntos** e conecte o cabo
   **quase no mesmo instante**. Quanto menor o intervalo entre apertar e conectar, melhor.
   (Essa dica do intervalo mínimo foi o que tornou a conexão confiável para nós.)
3. A tela fica preta; isso é o BROM, não é falha.
4. Quando o terminal detectar o aparelho, pode soltar os botões.

Se o PC não pegar o aparelho em poucos segundos, ele segue para o boot normal; desligue e
tente de novo. `Status error: Wrong magic` com erros em cascata é falha de sincronismo, não
erro de comando: desligue, desconecte e repita (duas a quatro tentativas é normal).

### Backups (faça antes de qualquer alteração)

Pelo mtkclient em BROM, leia e guarde `boot`, `vbmeta`, `recovery` e `super`. O `super` contém
o sistema inteiro (7.918.845.952 bytes neste aparelho) e leva vários minutos; confira o tamanho
exato, porque uma leitura interrompida gera um arquivo menor e inútil. Este aparelho usa
partições dinâmicas: `system`, `vendor`, `product` e `odm` ficam dentro do `super`, então não
há partição `system` avulsa.

### Gravar a GSI e apagar os dados

O `system` é gravado pelo fastbootd (o fastboot que roda dentro do recovery):

```
adb reboot fastboot
fastboot getvar is-userspace      # deve responder: yes
fastboot flash system lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img
```

A partição se redimensiona sozinha; a gravação levou cerca de dois minutos. Depois, apague os
dados pelo BROM (veja o Problema 1 para o porquê) e ligue o aparelho; o primeiro boot demora
mais, porque o Android recria o sistema de arquivos.

Observações: a tela pode mostrar `fastboot_unlock_verify fail`; para nós foi só um aviso e o
fastboot funcionou (às vezes só numa segunda tentativa). Depois de um reboot, o PC costuma só
voltar a enxergar o aparelho ao desconectar e reconectar o cabo.

## Magisk (root)

1. Instale o APK do Magisk e copie o `boot.img` do backup para o aparelho.
2. No app: Instalar > Selecionar e corrigir um arquivo > escolha o `boot.img`. O resultado sai
   na pasta Download como `magisk_patched-*.img`.
3. Copie esse arquivo para o PC e grave-o na partição `boot` pelo BROM.
4. Para o root aparecer ao `adb shell`, o app do Magisk pede confirmação com a credencial da
   tela de bloqueio; sem PIN configurado, o pedido falha em silêncio.

**Depois de apagar os dados**, o Magisk continua no `boot`, mas não carrega módulos até você
reinstalar o APK, abrir o app e aceitar "Requer configuração adicional". Ele reinicia sozinho.

**Deixe o Zygisk desligado.** Nenhuma correção daqui precisa dele. Com o Zygisk ligado, alguns
apps com proteção antiadulteração embutida se fecham sozinhos logo ao abrir: o iFood fez isso,
com um `TerminateException$...` de nome embaralhado no log, e voltou a abrir assim que o Zygisk
foi desligado. Os mesmos apps funcionavam normalmente com o root comum do Magisk.

## Correções

Os módulos estão em `modulos/` (zip pronto e fonte). Instale pelo app do Magisk: Módulos >
Instalar do armazenamento, e reinicie. Os scripts estão em `scripts/` e rodam como root no
aparelho, por exemplo:

```
adb push scripts/fone_deteccao_alternativa.sh /data/local/tmp/
adb shell su -c "sh /data/local/tmp/fone_deteccao_alternativa.sh"
adb reboot
```

### Problema 1: depois de formatar, só o logo aparece e volta ao recovery

**Sintoma:** com a GSI gravada, depois de "Format data" no recovery da Realme, o aparelho
mostra o logo por alguns segundos, sem animação de boot, e volta ao recovery. Acontece com
qualquer GSI e parece incompatibilidade da ROM, mas não é.

**Causa:** o "Format data" do recovery da Realme é um "Format data with backup". Ele guarda
`/data/app` (com um `packages.xml`) e outras pastas, formata, e **restaura** tudo na partição
nova. O sistema da Realme espera isso; o Android puro precisa aplicar a criptografia de
arquivos numa `/data/app` vazia, encontra a pasta ocupada, falha e pede o recovery com
`--reason=set_policy_failed:/data/app`.

**Correção:** não use "Wipe data" nem "Format data" do recovery. Apague a partição de dados
pelo BROM, com o aparelho desligado e em BROM, usando o comando de apagar `userdata` do
mtkclient. O Android recria o sistema de arquivos no primeiro boot.

**Evidência:** `evidencias/recovery_motivo_trecho.txt` e `evidencias/recovery_format_data_trecho.txt`.
Para descobrir o motivo de um boot que cai no recovery, leia a partição `cache` pelo mtkclient,
abra a imagem com o 7-Zip e procure `reason` em `recovery/last_log`.

### Problema 2: NFC esmaecido, não liga

**Sintoma:** o NFC aparece nas configurações, mas esmaecido. O app `com.android.nfc` fecha em
loop com `Check failed: config_path != ""`.

**Causa:** o driver de NFC da Realme funciona; falta o arquivo de configuração onde o Android
puro procura. A Realme guarda as configurações por modelo em `/odm/etc/nfc/` e o serviço dela
copia a certa para `/data/vendor/nfc/libnfc-nci.conf`. O AOSP só procura em `/odm/etc`,
`/vendor/etc`, `/product/etc` e `/system/etc`.

**Correção:** o módulo `oplus_nfc_config`. Na instalação ele copia a configuração do próprio
aparelho para `/system/etc/libnfc-nci.conf`. Nenhum arquivo do fabricante vem no módulo.

- O app de NFC só inicia depois do primeiro desbloqueio da tela após o boot.
- Conferir: `adb shell dumpsys nfc` deve mostrar `mState=on`.
- Deve servir para outros OPPO/Realme com a mesma estrutura; só foi testado no C21
  (projeto `20701`, conforme `getprop ro.boot.prjname`).

**Evidência:** `evidencias/nfc_crash_trecho.txt`.

### Problema 3: fone de ouvido com fio não é reconhecido

**Sintoma:** com o fone conectado, o som continua no alto-falante.

**Causa:** o kernel avisa a conexão por um dispositivo de entrada (`mt63xx-accdet Headset`),
mas a ROM vem configurada para esperar o aviso pelo método antigo, que não existe neste kernel
(`config_useDevInputEventForAudioJack` em `false`).

**Correção:** ligar a detecção alternativa de fone do phh, que ativa um overlay já incluído na
ROM. O script `scripts/fone_deteccao_alternativa.sh` grava a opção nas preferências do app Phh
Treble Settings e define `persist.sys.overlay.devinputjack=true`. Reinicie depois. A mesma
opção existe na tela do Phh Treble Settings.

Conferir: `adb shell cmd overlay lookup android android:bool/config_useDevInputEventForAudioJack`
deve responder `true`.

### Problema 4: o adb não pede autorização

**Sintoma:** a build vem com `ro.adb.secure=0`. Qualquer PC conectado por cabo usa o `adb` sem
o aparelho perguntar nada. Com root liberado para o "Shell" no Magisk, ou com a "Depuração com
root" ligada, isso significa root para qualquer PC.

**Correção:** o módulo `adb_secure`, que define `ro.adb.secure=1` no boot. Na conexão seguinte
o aparelho mostra "Permitir depuração USB?".

Outros cuidados de segurança:

- **Não ligue o "Remote debugging" do Phh Treble Settings.** Ele põe o `adb` na porta 5555 da
  rede e abre um túnel SSH reverso para um servidor externo. Se ligou sem querer,
  `scripts/desligar_acesso_remoto_phh.sh` desfaz.
- Com `adb root` ativo, o `adbd` escuta na porta TCP 5037 em todas as interfaces; some com
  `adb unroot`.
- Desligue a depuração USB quando não estiver usando.

### Problema 5: tela escura demais, ilegível sob o sol

**Sintoma:** no brilho máximo, a tela fica bem mais escura do que no sistema original e
ilegível ao ar livre.

**Causa:** a luz de fundo deste painel aceita valores de 0 a 4095
(`/sys/class/leds/lcd-backlight/max_brightness`), mas a GSI grava nela o brilho do Android
(0 a 255) sem converter. Com a barra no máximo, a luz de fundo recebia 255, cerca de 6% da faixa.

**Correção:** ligar a opção de escala da luz de fundo do phh, que converte o valor do Android
para a faixa inteira do painel. O script `scripts/brilho_escala_cheia.sh` grava a opção nas
preferências do app Phh Treble Settings e define `persist.sys.phh.backlight.scale=1`. Aqui o
efeito foi imediato; reinicie mesmo assim para fixar.

Conferir (como root): com a barra no máximo,
`cat /sys/class/leds/lcd-backlight/brightness` deve mostrar `4095`.

#### Brilho extra escuro (abaixo do mínimo da barra)

Com a escala cheia, o mínimo da barra vira 16 de 4095, que ainda pode ser claro demais no
escuro. O Android 11 não tem o "brilho extra escuro" nativo (ele veio no Android 12), então o
módulo `brilho_minimo_extra` acrescenta: quando o sistema grava na luz de fundo o menor valor
da barra, o módulo troca por 4. Subiu a barra, os valores do próprio sistema voltam a valer.
Nada é desenhado por cima da tela, então apps que bloqueiam sobreposição não são afetados.

- Exige a opção de escala da luz de fundo acima.
- Reage às gravações do sistema (`inotifyd` do busybox), sem laço de consulta. No `ps` aparece
  como `busybox`.
- Para mudar o nível, edite `EXTRA=4` no `service.sh` e reinstale. Testamos 8 e 4; o 4 ficou
  legível no escuro e sem cintilação neste painel. Valores muito baixos podem cintilar em
  alguns LCDs.
- Conferir (como root): barra no meio dá um valor intermediário (1927 aqui); barra no mínimo
  dá `4`.

### Regra geral: opções do Phh Treble Settings

O app Phh Treble Settings reaplica as próprias preferências a cada boot. Definir só a
propriedade do sistema (`setprop persist.sys.phh...`) funciona na hora e se perde no reboot.
Mude pela tela do app ou pelas preferências dele, como os scripts daqui fazem.

## Uso sem serviços do Google

A variante `v` não traz apps do Google. O que funcionou para nós:

- **Apps da Play Store:** Aurora Store (do F-Droid) em sessão anônima, sem conta Google. O
  Mercado Pago e o iFood foram instalados assim.
- **WhatsApp com as conversas antigas:** instale o APK de whatsapp.com **sem abrir**, copie as
  pastas do seu backup local (`Databases`, `Backups`, `Media`) para
  `/sdcard/Android/media/com.whatsapp/WhatsApp/`, depois abra, verifique o **mesmo número** e
  permita o acesso a arquivos. Ele só oferece "Restaurar" nessa primeira configuração; se você
  tinha senha no backup criptografado, vai precisar dela. Para notificações com a tela apagada,
  tire-o da otimização de bateria (`adb shell dumpsys deviceidle whitelist +com.whatsapp`, ou
  nas configurações de bateria do app); assim as mensagens chegaram normalmente com o aparelho
  parado e fora do cabo.
- **GPS:** funciona por satélite (primeiro fix em 11 s e cerca de 2 m de precisão ao ar livre).
  Sem Google não há localização pela rede, então em ambiente fechado e em apps que só querem a
  posição aproximada pode demorar mais.
- **Chaves de acesso (passkeys):** no Android 11 dependem do Google Play Services, então não
  estão disponíveis sem GApps. Não testado com GApps.

## Desempenho

O que medimos, em pé, com roteiros repetíveis (`medicao/`):

- **Apps leves** (Configurações): 99,6% a 99,8% dos quadros dentro do prazo de 60 fps, com CPU
  e GPU sobrando.
- **Apps pesados** (um app de entregas com feed cheio de imagens): cerca de 40 quadros por
  segundo, com os núcleos rápidos cravados em 2,3 GHz. O gargalo é o processamento do próprio
  app; não é disco, GPU nem governor.
- **Toque:** o painel reporta a 120 Hz mas perde amostras no meio do arrasto. Com o modo jogo
  do painel ligado, caíram de 67 para 13 em 16 segundos de rolagem (uma captura de cada).

O que deu resultado e vale aplicar:

| Ajuste | Como | Resultado medido |
|---|---|---|
| Modo jogo do toque | `scripts/toque_modo_jogo.sh` | menos amostras de toque perdidas |
| Compilar os apps instalados | `scripts/compilar_apps.sh` | app pesado abre em 4,5 s em vez de 6,0 s; picos de travada de 85 a 93 ms em vez de 121 a 150 ms |
| Novas instalações já compiladas | módulo `perf_ajustes_v1.0.zip` | mantém o item acima |
| Animações em 0,5× | Opções do desenvolvedor | só sensação |

O que **não** deu ganho mensurável: governor `performance`, piso de carga para o app em
primeiro plano, piso de frequência da GPU e leitura antecipada do disco maior. A camada de
energia da MediaTek já leva a CPU ao máximo na abertura de apps.

**Vulkan na interface não serve neste aparelho.** Com `debug.hwui.renderer=skiavk` os apps
fecham segundos depois de abrir, com falha em `SkiaVulkanPipeline::draw`. (Isso vale para o
motor de interface do Android; jogos escolhem OpenGL ou Vulkan por conta própria.)

Notas para quem for medir: a tela inicial fica sempre em pé, mas os apps giram — confira a
orientação dentro do app; não use `monkey` para abrir apps em roteiros, pois ele altera a
rotação; o piso da GPU em `/sys/kernel/ged/hal/custom_boost_gpu_freq` é um índice (0 = 680 MHz,
1 = 500, 2 = 400).

## Voltar atrás

- **Para o sistema original:** em BROM, grave de volta o `super.img` do backup, e o `boot.img`
  original para tirar o Magisk. Não testamos a restauração completa.
- **Desfazer um módulo:** desligue no app do Magisk e reinicie. Segurar Volume Down durante o
  boot inicia o Magisk em modo seguro, com os módulos desligados.
- **Preso na tela de bloqueio:** `adb shell locksettings clear --old <PIN>` remove a senha.

## Apêndice: build antiga com a tela de bloqueio quebrada

Antes desta build usamos uma imagem `LineageOS-18.1-arm64-ab-Vanilla` de dezembro de 2020
(`18.1-20201213-UNOFFICIAL-Version-Igor~s@4PDA`). **Não recomendamos.** Ela declara os recursos
do Lineage mas foi compilada sem as políticas SELinux dele, e os serviços de sistema do Lineage
não sobem.

O efeito mais visível: com PIN, padrão ou senha, a tela de bloqueio funciona só na primeira vez
após o boot; depois, tela preta sem resposta, relógio "fantasma" sobre os apps, ou o aparelho
não bloqueia. Toda vez que a tela apaga, o SystemUI consulta o serviço `profile`, que não
existe, e aborta o bloqueio pela metade (`evidencias/bloqueio_tela_trecho.txt`). O assistente
de configuração também fecha na tela "Update recovery".

Se estiver preso nessa imagem, o módulo `lineage_services_sepolicy_v1.0.zip` libera o registro
dos serviços no boot e resolve o bloqueio; a regra é mais larga que a política oficial do
Lineage. O caminho certo é trocar de build. Como desconfiar de uma build:
`adb shell service list | findstr profile` — numa build sã o serviço `profile` aparece.

## Créditos

- mtkclient, de bkerler: <https://github.com/bkerler/mtkclient>
- GSIs do LineageOS, de AndyYan: <https://sourceforge.net/projects/andyyan-gsi/>
- Magisk, de topjohnwu: <https://github.com/topjohnwu/Magisk>
- Projeto Treble / Phh: <https://github.com/phhusson/treble_experimentations>

Este repositório não é afiliado à Realme, ao LineageOS nem aos projetos acima.

## Licença

MIT (veja o arquivo `LICENSE`). Os scripts e módulos deste repositório podem ser usados e
adaptados livremente. As ferramentas de terceiros citadas têm cada uma a sua própria licença.
