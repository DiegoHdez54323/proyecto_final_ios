# Guía de resultados de sensores (qué significa cada valor)

Este documento explica **qué significa** cada resultado mostrado en la app para cada sensor.
La idea es interpretar correctamente las lecturas (no solo ver números).

---

## 1) Acelerómetro

**Qué mide:** aceleración en ejes `X`, `Y`, `Z` y su `Magnitud`.

- **X / Y / Z (g):**
  - Son componentes de aceleración por eje del teléfono.
  - Incluyen gravedad (cuando el dispositivo está quieto igualmente verás valores).
- **Magnitud (g):**
  - Es la intensidad total combinada del vector `(X, Y, Z)`.
  - Si aumenta mucho, hubo movimiento/impacto más fuerte.

### ¿Qué significa `g`?

- `g` es una unidad relativa a la gravedad terrestre.
- `1 g` ≈ aceleración de la gravedad.
- Sirve para entender cambios de inclinación y sacudidas en términos físicos.

---

## 2) Giroscopio

**Qué mide:** velocidad de rotación del teléfono.

- **X / Y / Z (rad/s):**
  - Cuánto gira el dispositivo alrededor de cada eje.
- **Magnitud (rad/s):**
  - Rapidez angular total combinada.

### ¿Qué significa `rad/s`?

- `rad/s` = radianes por segundo.
- Describe qué tan rápido rota algo, no su posición.

---

## 3) Magnetómetro

**Qué mide:** campo magnético local.

- **X / Y / Z (μT):**
  - Componentes del campo magnético por eje.
- **Magnitud (μT):**
  - Intensidad total del campo.

### ¿Qué significa `μT`?

- `μT` = microtesla, unidad de campo magnético.
- Valores cambian por orientación del teléfono y por objetos/imanes cercanos.

---

## 4) Device Motion (fusión de sensores)

Combina acelerómetro + giroscopio (+ magnetómetro según disponibilidad) para producir medidas más estables/contextuales.

### 4.1 Attitude

- **Pitch (rad):** inclinación “arriba/abajo”.
- **Roll (rad):** inclinación lateral.
- **Yaw (rad):** giro sobre el eje vertical.

**Qué significa “Attitude”:**
Es la **orientación angular** del dispositivo respecto a un marco de referencia.

### 4.2 Gravity

- **Gravity X / Y / Z (g):**
  - Dirección de la gravedad proyectada en los ejes del teléfono.

**Qué significa:**
Indica cómo está inclinado el teléfono respecto a la vertical de la Tierra.

### 4.3 User Acceleration

- **User Acc X / Y / Z (g):**
  - Aceleración causada por movimiento del usuario **sin** gravedad.

**Qué significa:**
Es movimiento “real” del teléfono (sacudida, empuje, frenado), filtrando la gravedad.

### 4.4 Rotation Rate

- **Rotation X / Y / Z (rad/s):**
  - Velocidad angular instantánea por eje.

**Qué significa:**
Mide qué tan rápido estás girando el dispositivo en ese instante.

---

## 5) Ubicación (Location)

- **Latitud / Longitud:**
  - Posición geográfica.
- **Altitud (m):**
  - Altura estimada sobre nivel del mar.
- **Precisión H / Precisión V (m):**
  - Margen de error estimado (horizontal/vertical).
  - Más pequeño = mejor calidad.
- **Velocidad (m/s):**
  - Velocidad estimada de desplazamiento.
- **Curso (°):**
  - Dirección de movimiento (rumbo) en grados.
- **N/A en velocidad o curso:**
  - Significa que iOS no tiene datos confiables aún (por ejemplo: estás quieto o señal insuficiente).

---

## 6) Brújula / Heading

- **Heading magnético (°):**
  - Rumbo respecto al norte magnético.
- **Heading verdadero (°):**
  - Rumbo respecto al norte geográfico.
  - Puede aparecer `N/A` si no se puede calcular con confianza.
- **Precisión (°):**
  - Error angular estimado del heading.
  - Menor valor = mejor.
  - `N/A` si no hay precisión válida.
- **X / Y / Z (μT):**
  - Componentes del campo magnético usados para estimar rumbo.

---

## 7) Barómetro / Altitud

- **Presión (kPa):**
  - Presión atmosférica local.
- **Altitud relativa (m):**
  - Cambio de altura respecto al punto en que comenzó la medición.

### ¿Qué significa “relativa”?

No representa necesariamente la altitud absoluta real; expresa diferencia desde el inicio de la sesión.

---

## 8) Proximidad

- **Cercanía (booleano / estado):**
  - `Objeto cercano` o `Sin objeto cercano`.

**Qué significa:**
Indica si algo está muy cerca del sensor frontal (útil para detectar tapado de pantalla en llamadas, etc.).

---

## 9) Micrófono

- **Average (dB):**
  - Nivel promedio reciente de energía de audio.
- **Peak (dB):**
  - Pico máximo reciente de energía de audio.

### ¿Qué significa `dB` aquí?

- Es una escala logarítmica de nivel.
- Valores menos negativos suelen indicar sonido más intenso.
- Sirve para comparar intensidad relativa, no para calibración profesional de presión sonora.

---

## 10) Cámara

La cámara no entrega ejes físicos como XYZ de movimiento.

- **Foto capturada / Video grabado:**
  - Indicadores de evidencia media generada por la prueba.
- **Grabando video:**
  - Estado de sesión de grabación activa.

**Qué significa en la app:**
Se usa como evidencia visual asociada a una corrida de sensor, no como magnitud física.

---

## Notas de interpretación general

- Una lectura aislada no siempre es suficiente; revisa tendencia temporal.
- Magnitudes de vectores (`Magnitud`) resumen intensidad total, pero pierden dirección.
- Calidad de resultados depende de:
  - permisos concedidos
  - señal ambiental (GPS/magnetismo)
  - movimiento real del dispositivo
  - hardware del modelo de iPhone/iPad.
