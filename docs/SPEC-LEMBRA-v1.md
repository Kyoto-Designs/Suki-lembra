# LEMBRA — Product Design Specification iOS v1.0 (ChatGPT, via Pan 2026-12-26)
Minimalismo absoluto, precisao tipografica, tecnologia invisivel. Interface silenciosa,
ASCII assinatura apenas nos 3 controles inferiores + fundo procedural.
Cores: bg #050505, surface #111214, glass #85888C 12%, texto #F2F2F2, secundario #858585,
verde assinatura #B4F36A (so acoes importantes). SF Pro/SF Mono (mono so detalhes tecnicos).
Logo tipografica [ Lembra ], simbolo [ L ], sem sino/ilustracao.
4 telas: Home, Novo, Alarme, Config. Barra flutuante vidro 72pt, raio 26, 3 controles
home/+/settings ASCII shape-based tempo real (Alex Harri: mascara vetorial, celulas,
6 regioes de amostragem, vetor de forma por caractere, contraste; nunca GIF/SF Symbol).
Home: [ Lembra ] 25pt + ● ACTIVE mono 9 verde; NEXT REMINDER mono 10 tracking 1.5;
hero 68pt Light tracking -2; nome 18 Medium; sub 12 cinza; anel progresso fino verde;
UPCOMING/03 ITEMS mono 10; linhas 66pt hairline #292929 0.5, indicador cor 3pt,
nome 16, desc 12, hora 17; swipe editar/excluir; vazio "Nothing scheduled."
Criar: [ L ] / New reminder / Save verde se valido; nome 18 placeholder, linha inferior
verde no foco; seletor hora nativo escuro; 8 cores (Lime #B4F36A Blue #8EA9FF Pink #E7A8C9
Amber #E6B77B Violet #9A91E8 Teal #72C9C0 Coral #E47F7F Silver #C2C2C2) anel branco 1.5;
repeat M T W T F S S 36pt selecionado verde; ALERT vidro som/vibracao; [ Save reminder ]
54pt raio 18 verde texto #101010.
Alarme: fullscreen sem barra, [ Lembra ] 17 centro, ponto cor pulsando 1.8s, nome 22,
hora 76 Light, data mono 11; feito verde 62 raio20, snooze vidro 58; [ completed ] / See you in 09:00.
AlarmKit quando disponivel/autorizado; senao notificacoes time-sensitive (honesto, sem prometer infinito).
Config: Settings 27, secoes ALARM/APPEARANCE/GENERAL linhas 52pt, rodape [ L ] LEMBRA VERSION 1.0.
Fundo: Perlin ASCII .·:;+=-*#%@ 8-11pt mono #777 opacidade 2-5%, onda 25-40s, 20-30fps, pausa background.
Liquid Glass: cinza translucido blur 22-30, borda interna branca 8-12%, reflexo superior discreto,
pressao 120ms escala .96-.98. Animacoes 180-450 spring suave; splash 900ms.
Proibido: emoji/SF Symbol nos icones, ASCII em texto/cartao, gradiente colorido, neon, cartao gigante.
