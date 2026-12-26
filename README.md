# suki lembra [ * ]

App iOS de reminders do Pan, feito pela Natsuki.

- Preto/branco minimalista estilo FastSign: fonte mono, `[ * ]`, `[add]`, arte ASCII
- Cartões Liquid Glass (material translúcido + borda/brilho na cor do reminder)
- Cor escolhida por reminder (paleta + cor livre)
- Alarme barulhento: som próprio em loop, vibração repetindo, rajada de
  notificações a cada 60s (x10), `[snooze]` e `[feito]`
- Sync com a Natsuki: o app baixa `reminders.json` deste repo
  (`raw.githubusercontent.com/Kyoto-Designs/Suki-lembra/main/reminders.json`)
  e mescla por id/updatedAt. Ela edita o arquivo, o app sincroniza ao abrir
  ou no botão `[sync]`.

## Build

GitHub Actions (`.github/workflows/build.yml`) compila unsigned no Mac,
gera ícone + som de alarme, empacota `SukiLembra-unsigned.ipa` e publica
numa Release. Assinar com KSign/AltStore.

Bundle id: `com.kyoto.sukilembra` · iOS 17+
