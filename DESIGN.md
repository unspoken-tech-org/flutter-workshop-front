---
name: "Bancada — Precisão Técnica"
description: "Sistema de design limpo e técnico para gestão de ordens de serviço em desktop, com neutros quentes, azul cobalto e tipografia tabular."
---

## Overview

O sistema **Bancada** foi desenhado para aplicações desktop de gestão de oficinas e ordens de serviço. Ele prioriza clareza operacional, leitura rápida em tabelas e baixo ruído visual, substituindo o excesso de caixas aninhadas por superfícies planas, bordas sutis e hierarquia tipográfica nítida.

- **Personalidade:** Preciso, confiável, direto e silencioso.
- **Público:** Técnicos, atendentes e gestores de assistência técnica que operam o sistema por horas seguidas no desktop.
- **Estilo:** Minimalismo técnico em modo claro, com fundo alabastro quente (`#F6F6F3`), cartões brancos elevados apenas por borda fina (`#E3E3DD`) e azul cobalto reservado para ações primárias e foco.

## Colors

A paleta combina neutros quentes para reduzir o cansaço visual com um azul cobalto de alto contraste para ações principais. Cores semânticas (`success`, `warning`, `error`, `info`) são usadas exclusivamente para indicar estado de ordens de serviço e alertas operacionais — nunca de forma decorativa.

- **Primary (`#1D4ED8`):** Botões principais (`+ Nova OS`), links de ação e estado ativo de navegação.
- **Surfaces:** Alternância sutil entre o fundo da área de trabalho (`surface: #F6F6F3`), cartões (`surface-container-lowest: #FFFFFF`) e áreas de apoio (`surface-container-low: #F1F1ED`).
- **Status:** Verde para concluído/em dia, âmbar para aguardando aprovação, vermelho para urgente/erro e azul claro para em andamento.

```yaml
colors:
  primary: "#1D4ED8"
  on-primary: "#FFFFFF"
  primary-hover: "#1E40AF"
  primary-container: "#EFF6FF"
  on-primary-container: "#1E3A8A"
  secondary: "#4D5B94"
  on-secondary: "#FFFFFF"
  secondary-container: "#E0E7FF"
  on-secondary-container: "#1E293B"
  success: "#15803D"
  on-success: "#FFFFFF"
  success-container: "#ECFDF5"
  on-success-container: "#14532D"
  warning: "#B45309"
  on-warning: "#FFFFFF"
  warning-container: "#FFFBEB"
  on-warning-container: "#78350F"
  error: "#B91C1C"
  on-error: "#FFFFFF"
  error-container: "#FEF2F2"
  on-error-container: "#7F1D1D"
  info: "#0369A1"
  on-info: "#FFFFFF"
  info-container: "#F0F9FF"
  on-info-container: "#0C4A6E"
  violet: "#6D28D9"
  on-violet: "#FFFFFF"
  violet-container: "#F5F3FF"
  on-violet-container: "#4C1D95"
  light:
    background: "#F6F6F3"
    on-background: "#161614"
    surface: "#F6F6F3"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F1F1ED"
    surface-container: "#EAEAE4"
    surface-container-high: "#E3E3DD"
    on-surface: "#161614"
    on-surface-variant: "#52524C"
    outline: "#6B6B63"
    outline-variant: "#E3E3DD"
  dark:
    background: "#11131B"
    on-background: "#E2E1ED"
    surface: "#11131B"
    surface-container-lowest: "#0C0E16"
    surface-container-low: "#1A1B23"
    surface-container: "#1E1F27"
    surface-container-high: "#282932"
    on-surface: "#E2E1ED"
    on-surface-variant: "#C4C5D7"
    outline: "#8E90A0"
    outline-variant: "#2E3039"
```

## Typography

A tipografia une **Plus Jakarta Sans** para títulos e métricas, **Inter** para textos de interface e tabelas, e **JetBrains Mono** para códigos de ordem de serviço (`OS-0001`), etiquetas de equipamento (`AP-1`) e carimbos de data/hora. Todos os números em métricas, tabelas e datas devem usar `tabular-nums`.

```yaml
typography:
  display-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 32px
    letterSpacing: -0.4px
  metric-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 32px
    letterSpacing: -0.6px
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: -0.2px
  title-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Inter"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
  label-md:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  mono-md:
    fontFamily: "JetBrains Mono"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

O layout desktop utiliza uma barra lateral fixa de `240px` combinada com uma área principal fluida limitada a `1280px` de largura máxima. A grade segue uma escala estrita de `4px` / `8px` (`gutter-xs` a `gutter-xl`), priorizando espaçamento negativo e divisores sutis em vez de múltiplos containers aninhados.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 48px
  page-margin: 32px
```

## Elevation & Depth

A hierarquia é construída por **bordas sutis (`1px solid outline-variant`)** e contraste tonal entre `surface` (`#F6F6F3`) e `surface-container-lowest` (`#FFFFFF`), evitando sombras pesadas. Apenas menus suspensos e estados ativos de abas utilizam sombra mínima.

## Shapes

Cantos arredondados moderados comunicam precisão técnica sem frieza excessiva: `8px` (`DEFAULT`) para botões, inputs e itens de navegação; `12px` (`md`) para cartões e tabelas; `9999px` (`full`) para badges de status e avatares.

```yaml
rounded:
  sm: 4px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  full: 9999px
```

## Motion & Micro-interaction

Transições são rápidas e funcionais, respondendo ao clique e ao foco em menos de `150ms` para que o app desktop pareça instantâneo. Nenhuma animação deve alterar geometria de layout; anime apenas cor, opacidade e `transform`.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

- **Tom:** Direto, claro e operacional, em português do Brasil.
- **Capitalização:** Sentence case em títulos, botões e rótulos de tabela (ex.: `Nova OS`, `Ordens de serviço`, `Precisam de atenção`).
- **Ações:** Sempre com verbos ou substantivos objetivos (`Nova OS`, `Ver todas`, `Iniciar atendimento`).
- **Números e datas:** Sempre em formato tabular (`OS-0001`, `06/12 15:36`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Table** → `@components/table.html` — `table-standard`, `table-interactive`, `table-selectable`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
