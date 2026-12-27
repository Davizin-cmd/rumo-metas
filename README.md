# Rumo Metas

Aplicativo pessoal de metas e acompanhamento diário manual, feito em **Flutter** para Android — 100% offline e privado.

## Download do APK (Android 7.0+)
- **Celulares modernos — recomendado (arm64, 18.5 MB):** [Baixar Rumo-Metas-v1.0.0-arm64.apk](https://github.com/Davizin-cmd/rumo-metas/raw/downloads/Rumo-Metas-v1.0.0-arm64.apk)
- **Celulares mais antigos (32-bit, 16.2 MB):** [Baixar Rumo-Metas-v1.0.0-armeabi-v7a.apk](https://github.com/Davizin-cmd/rumo-metas/raw/downloads/Rumo-Metas-v1.0.0-armeabi-v7a.apk)
- **Emuladores / x86_64 (19.8 MB):** [Baixar Rumo-Metas-v1.0.0-x86_64.apk](https://github.com/Davizin-cmd/rumo-metas/raw/downloads/Rumo-Metas-v1.0.0-x86_64.apk)

> Ao abrir o arquivo `.apk` no Android, permita **“Instalar apps desconhecidos”** quando solicitado.

## Funcionalidades
- Metas totalmente personalizadas (título, descrição, categoria livre, ícone, cor, prioridade e horário planejado)
- 3 modos de acompanhamento: **Check diário**, **Quantidade diária** (com unidade/prefixo personalizados) e **Meta total acumulativa**
- Duração em dias personalizável (atalhos rápidos, valor livre de 1 a 3650 dias ou escolha por datas)
- Dias ativos por semana configuráveis (Seg–Dom) e checklist de sub-passos diários
- **Calendário mensal** com mapa visual de progresso e edição manual por dia
- Tela **Progresso** com métricas dos últimos 7/30 dias, gráfico semanal e mapa de consistência de 90 dias
- Tema **Auto / Claro / Escuro**, 5 cores de destaque e **backup/restauração em JSON**

## Como compilar localmente
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```
