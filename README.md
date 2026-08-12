# MetaTracer Governor

Expert Advisor de gestión de riesgo, control de PnL y protección de capital para **MetaTrader 5**, escrito en MQL5.

No es un sistema de entrada/señales: es un **gobernador de cuenta**. Vigila y protege las operaciones que tú (o cualquier otro bot) abran en la cuenta, aplicando límites de riesgo diario, breakeven, trailing stop y control de exposición combinada, con un panel visual en el propio gráfico.

## Contenido

- [Qué hace](#qué-hace)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Requisitos](#requisitos)
- [Instalación](#instalación)
- [Cómo usarlo](#cómo-usarlo)
- [Parámetros](#parámetros)
- [Cómo funciona por dentro](#cómo-funciona-por-dentro)
- [Panel visual y guía integrada](#panel-visual-y-guía-integrada)
- [Web Terminal](#web-terminal)
- [Aviso de riesgo](#aviso-de-riesgo)

## Qué hace

- **Control estricto de PnL diario**: si el PnL del día llega a la meta de ganancia o cae hasta la pérdida máxima configurada (ambas en %), cierra automáticamente todas las posiciones gestionadas y bloquea nuevas operaciones hasta el siguiente día de trading (hora de servidor).
- **Breakeven automático**: mueve el Stop Loss al precio de entrada + pips de resguardo cuando la posición avanza lo suficiente a favor.
- **Trailing Stop dinámico**: arrastra el Stop Loss a una distancia fija del precio una vez superado un umbral de avance, protegiendo ganancias sin retroceder nunca.
- **Control de exposición correlacionada**: agrupa las posiciones abiertas por qué tan correlacionados están sus símbolos (usando historial de precios propio del bróker) y reduce automáticamente el riesgo combinado cuando supera el límite configurado.
- **Filtros informativos de horario y spread**: calculan y muestran si conviene operar ahora mismo según la ventana horaria y el spread actual.
- **Cálculo de lotaje por riesgo**: `CalculateLotSize()` deriva el lotaje exacto a partir del % de riesgo, el balance y la distancia del Stop Loss, ajustado al paso de volumen del bróker.
- **Panel visual en el gráfico** (objetos de chart, no `Comment()`), estilo dashboard oscuro con "chips" de estado y banner de cuenta: equity, PnL diario, filtros, exposición y estado de la cuenta — arrastrable con el mouse y con posición persistente entre sesiones, más un botón `[?]` con guía rápida de uso para usuarios nuevos.

## Estructura del proyecto

```
MetaTracer/
├── MetaTracerGovernor.mq5      # Expert Advisor principal (OnInit/OnTick/OnChartEvent)
└── Include/
    ├── RiskManager.mqh         # Lotaje por riesgo, filtro de horario, filtro de spread
    ├── TradeProtector.mqh      # Breakeven y Trailing Stop dinámico
    ├── ExposureManager.mqh     # Control de exposición correlacionada
    └── DashboardPanel.mqh      # Panel visual (objetos de chart) + guía de uso integrada
```

Cada módulo es una clase independiente (`CRiskManager`, `CTradeProtector`, `CExposureManager`, `CDashboardPanel`) sin dependencias cruzadas entre sí; el EA principal las orquesta.

## Requisitos

- MetaTrader 5 (terminal de escritorio, incluye MetaEditor para compilar).
- Una cuenta de trading (demo o real) en cualquier bróker compatible con MT5.

## Instalación

### Opción A — Copiar el compilado ya generado
1. Copia toda la carpeta `MetaTracer/` (incluyendo `Include/` y el `.ex5` ya compilado) dentro de la carpeta de datos del terminal, en `MQL5/Experts/`.
   - Para encontrar esa carpeta: en MT5, **Archivo → Abrir carpeta de datos** → `MQL5/Experts/`.
2. En MT5, abre el panel **Navegador** (`Ctrl+N`) → clic derecho en **Asesores Expertos** → **Actualizar**.
3. Debería aparecer `MetaTracerGovernor` dentro de la carpeta `MetaTracer`.

### Opción B — Compilar desde el código fuente
Con `metaeditor64.exe` (instalado junto con MT5, normalmente en `C:\Program Files\MetaTrader 5\`):

```bash
"C:\Program Files\MetaTrader 5\metaeditor64.exe" /compile:"ruta\a\MetaTracer\MetaTracerGovernor.mq5" /log:"ruta\a\MetaTracer\compile.log"
```

Revisa `compile.log` — debe terminar con `Result: 0 errors, 0 warnings`. El código de salida del proceso puede ser `1` incluso en compilaciones exitosas (particularidad conocida del CLI de MetaEditor); el log es la fuente de verdad, no el exit code.

## Cómo usarlo

1. **Activa el Trading Algorítmico**: botón "Trading algorítmico" en la barra de herramientas de MT5 (debe quedar resaltado/activo).
2. **Adjunta el EA a un gráfico**: en el Navegador, clic derecho sobre `MetaTracerGovernor` → **Adjuntar a un gráfico** (más confiable que arrastrar).
3. En la ventana de propiedades:
   - Pestaña **Común**: marca **"Permitir Algo Trading"**.
   - Pestaña **Entradas**: ajusta los parámetros (ver tabla abajo) o deja los valores por defecto.
   - Clic en **Aceptar**.
4. Confirma que el nombre `MetaTracerGovernor` aparece en la esquina superior derecha del gráfico, y que el panel con el dashboard aparece en la esquina superior izquierda.
5. El EA **no abre operaciones por sí solo**: gestiona automáticamente cualquier posición que abras tú (manual) o que abra otro EA en la misma cuenta, según el filtro de Magic Number configurado.
6. Haz clic en el botón **`[?]`** dentro del panel para abrir/cerrar una guía rápida de uso sin salir de MT5.

## Parámetros

| Grupo | Parámetro | Descripción |
|---|---|---|
| Control de PnL Diario | `InpMaxDailyLossPercent` | Pérdida diaria máxima (%) antes de cierre masivo y bloqueo |
| | `InpTargetProfitPercent` | Meta de ganancia diaria (%) antes de cierre masivo y bloqueo |
| Riesgo por Operación | `InpRiskPercent` | % de riesgo usado por `CalculateLotSize()` |
| Filtro de Spread | `InpMaxSpreadPips` | Spread máximo aceptable (pips), solo informativo en el panel |
| Horario de Operación | `InpStartTime` / `InpEndTime` | Ventana operativa en hora de servidor (`HH:MM`), soporta cruce de medianoche |
| Breakeven | `InpUseBreakeven` | Activar/desactivar |
| | `InpBETriggerPips` | Distancia de avance para activar breakeven |
| | `InpBEOffsetPips` | Pips de resguardo sobre el precio de entrada |
| Trailing Stop | `InpUseTrailing` | Activar/desactivar |
| | `InpTrailStartPips` | Distancia de arranque del trailing |
| | `InpTrailStepPips` | Distancia fija del SL al precio mientras arrastra |
| Exposición Correlacionada | `InpUseExposureControl` | Activar/desactivar |
| | `InpMaxCorrelatedExposurePercent` | Riesgo combinado máximo por grupo correlacionado (%) |
| | `InpCorrelationThreshold` | \|correlación\| mínima para agrupar dos símbolos |
| | `InpCorrelationBars` | Barras H1 usadas para calcular la correlación |
| | `InpNoSLAssumedRiskPips` | Riesgo asumido (pips) si una posición no tiene SL definido |
| General | `InpMagicFilter` | Magic Number a gestionar (`0` = todas las posiciones de la cuenta) |

## Cómo funciona por dentro

- **`RiskManager.mqh`**: `CalculateLotSize()` calcula el valor monetario de un pip por lote (`tickValue`/`tickSize`), divide el riesgo en dinero entre `slPips × valorPip`, y redondea hacia abajo al `SYMBOL_VOLUME_STEP` del bróker (nunca sobre-arriesga). `IsWithinTradingHours()` e `IsSpreadAcceptable()` son filtros de consulta, no bloquean nada por sí solos.
- **`TradeProtector.mqh`**: opera por ticket de posición vía `CTrade::PositionModify`. El breakeven solo se aplica una vez (no retrocede); el trailing solo avanza el SL, nunca lo afloja.
- **`ExposureManager.mqh`**: calcula correlación de Pearson entre cierres H1 de pares de símbolos con posiciones abiertas. Agrupa símbolos con \|correlación\| ≥ umbral, calcula el riesgo neto direccional del grupo (compensando cuando una posición está en el lado "contrario" de un símbolo negativamente correlacionado) y cierra las posiciones más pequeñas del grupo hasta volver al límite.
- **`MetaTracerGovernor.mq5`**: en cada `OnTick()` recolecta los tickets gestionados una sola vez, evalúa el PnL diario, gestiona breakeven/trailing, aplica el control de exposición, y redibuja el panel. Detecta cambio de día de servidor para reiniciar el balance base y el bloqueo diario.

## Panel visual y guía integrada

El dashboard se dibuja con objetos de chart (`OBJ_RECTANGLE_LABEL` / `OBJ_LABEL` / `OBJ_BUTTON`) en vez de `Comment()`, con un estilo de dashboard oscuro (tipografía Segoe UI, columnas alineadas, "chips" de color para cada estado y un banner de cuenta a todo el ancho) en vez de texto plano. Incluye:

- Equity, balance base del día y PnL diario ($ y %).
- Estado de los filtros de horario y spread, y de la exposición correlacionada, como chips de color (verde/ámbar/rojo).
- Banner de estado general de la cuenta (`OPERATIVA` / `BLOQUEADA` + motivo).
- Botón `[?]` que despliega/oculta una guía rápida de uso, pensada para quien nunca usó el EA.
- **Arrastrable**: clic sostenido sobre el panel y se mueve a cualquier parte del gráfico; recuerda la última posición (vía variables globales del terminal) aunque quites y vuelvas a adjuntar el EA o reinicies MT5.

## Web Terminal

El **Web Terminal oficial de MetaTrader 5** no permite subir archivos `.mq5`/`.ex5` propios directamente desde el navegador (no hay acceso a archivos locales del sistema en ese entorno). El único canal soportado por MetaQuotes para que un EA propio corra ahí es publicarlo (gratis o pago) en el **Mercado de MQL5**, desde una cuenta de comunidad MQL5.com con estatus de vendedor, y pasar la revisión de MetaQuotes. Mientras no se publique, el EA funciona con normalidad en el terminal de escritorio.

## Aviso de riesgo

Este EA gestiona riesgo pero no elimina el riesgo de trading. Pruébalo primero en una cuenta demo o en el Probador de Estrategias antes de usarlo en una cuenta real, y ajusta los parámetros a tu propia tolerancia al riesgo.
