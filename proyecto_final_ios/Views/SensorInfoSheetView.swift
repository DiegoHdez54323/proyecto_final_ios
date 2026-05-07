import SwiftUI

struct SensorInfoContent {
    let title: String
    let whatItDoes: String
    let whatItMeasures: [String]
    let fields: [(name: String, meaning: String)]
    let howToTest: [String]
}

enum SensorInfoProvider {
    static func content(for sensor: SensorType) -> SensorInfoContent {
        switch sensor {
        case .accelerometer:
            return .init(
                title: "Acelerómetro",
                whatItDoes: "Detecta aceleración lineal del dispositivo en tres ejes.",
                whatItMeasures: ["Aceleración en X, Y, Z (en g)", "Magnitud total del vector de aceleración"],
                fields: [("X / Y / Z", "Componente de aceleración por eje."), ("Magnitud", "Intensidad total del movimiento combinando los 3 ejes.")],
                howToTest: ["Deja el teléfono quieto para ver valores estables.", "Inclina el teléfono para cambiar gravedad proyectada.", "Sacude el teléfono para subir la magnitud."]
            )
        case .gyroscope:
            return .init(
                title: "Giroscopio",
                whatItDoes: "Detecta velocidad angular del dispositivo.",
                whatItMeasures: ["Velocidad angular en X, Y, Z (rad/s)", "Magnitud total de rotación"],
                fields: [("X / Y / Z", "Velocidad de giro alrededor de cada eje."), ("Magnitud", "Velocidad angular resultante total.")],
                howToTest: ["Rota el teléfono sobre su eje vertical para cambiar un eje dominante.", "Haz giros rápidos para aumentar magnitud.", "Detén la rotación para volver cerca de cero."]
            )
        case .magnetometer:
            return .init(
                title: "Magnetómetro",
                whatItDoes: "Mide el campo magnético alrededor del dispositivo.",
                whatItMeasures: ["Campo magnético en X, Y, Z (μT)", "Magnitud total del campo"],
                fields: [("X / Y / Z", "Componente del campo magnético por eje."), ("Magnitud", "Intensidad total del campo medido.")],
                howToTest: ["Acerca el teléfono a un imán para cambios notorios.", "Gira el teléfono para variar componentes X/Y/Z.", "Aléjalo de fuentes magnéticas para estabilizar."]
            )
        case .deviceMotion:
            return .init(
                title: "Device Motion",
                whatItDoes: "Fusiona sensores para estimar orientación y movimiento.",
                whatItMeasures: ["Attitude: pitch/roll/yaw (rad)", "Gravedad (g)", "Aceleración de usuario (g)", "Velocidad angular (rad/s)"],
                fields: [("Pitch / Roll / Yaw", "Orientación angular del dispositivo."), ("Gravity X/Y/Z", "Dirección de la gravedad en el marco del teléfono."), ("User Acc X/Y/Z", "Aceleración sin componente de gravedad."), ("Rotation X/Y/Z", "Velocidad angular de rotación.")],
                howToTest: ["Inclina el teléfono para mover pitch/roll.", "Gíralo sobre sí mismo para cambiar yaw y rotation.", "Sacúdelo para ver picos en user acceleration."]
            )
        case .location:
            return .init(
                title: "Ubicación",
                whatItDoes: "Obtiene posición geográfica y métricas de movimiento por GPS/CoreLocation.",
                whatItMeasures: ["Latitud/Longitud", "Altitud", "Precisión horizontal/vertical", "Velocidad (m/s)", "Curso (°)"],
                fields: [("Latitud / Longitud", "Coordenadas geográficas actuales."), ("Altitud", "Altura sobre el nivel del mar."), ("Precisión H/V", "Error estimado de la medición."), ("Velocidad", "Velocidad estimada; puede ser N/A si no aplica."), ("Curso", "Dirección de movimiento; puede ser N/A si no aplica.")],
                howToTest: ["Camina o conduce unos metros para actualizar coordenadas.", "Prueba en exterior para mejor señal GPS.", "Mantén la app abierta unos segundos para mejorar precisión."]
            )
        case .heading:
            return .init(
                title: "Brújula / Heading",
                whatItDoes: "Entrega rumbo magnético/verdadero del dispositivo.",
                whatItMeasures: ["Heading magnético (°)", "Heading verdadero (°)", "Precisión (°)", "Campo magnético X/Y/Z (μT)"],
                fields: [("Heading magnético", "Rumbo respecto al norte magnético."), ("Heading verdadero", "Rumbo respecto al norte geográfico; puede ser N/A."), ("Precisión", "Calidad estimada del heading; puede ser N/A."), ("X / Y / Z", "Componentes de campo magnético usadas para cálculo.")],
                howToTest: ["Gira lentamente el teléfono para ver cambiar el heading.", "Haz movimiento en forma de 8 si el sistema requiere calibración.", "Evita objetos metálicos cercanos para lecturas más limpias."]
            )
        case .barometer:
            return .init(
                title: "Barómetro / Altitud",
                whatItDoes: "Mide presión atmosférica y altitud relativa.",
                whatItMeasures: ["Presión (kPa)", "Altitud relativa (m)"],
                fields: [("Presión", "Presión atmosférica local estimada."), ("Altitud relativa", "Cambio de altura relativo desde que inició la medición.")],
                howToTest: ["Sube/baja escaleras para ver cambios de altitud.", "Cubre/descubre parcialmente el equipo para variaciones leves de presión.", "Espera algunos segundos para observar tendencia."]
            )
        case .proximity:
            return .init(
                title: "Proximidad",
                whatItDoes: "Detecta si hay un objeto cerca del sensor frontal.",
                whatItMeasures: ["Estado cerca/lejos (booleano)"],
                fields: [("Cercanía", "Indica si el sensor detecta un objeto próximo al dispositivo.")],
                howToTest: ["Acerca tu mano a la parte superior frontal del teléfono.", "Retírala para volver a estado lejano.", "Repite para registrar eventos de cambio."]
            )
        case .microphone:
            return .init(
                title: "Micrófono",
                whatItDoes: "Captura nivel de audio y opcionalmente guarda archivo.",
                whatItMeasures: ["Average Power (dB)", "Peak Power (dB)"],
                fields: [("Average", "Nivel promedio reciente de señal de audio."), ("Peak", "Pico máximo reciente de señal.")],
                howToTest: ["Habla cerca del micrófono y observa subir average/peak.", "Da una palmada para ver picos fuertes.", "Haz silencio para ver valores bajos."]
            )
        case .camera:
            return .init(
                title: "Cámara",
                whatItDoes: "Permite capturar una imagen y guardarla asociada a la corrida.",
                whatItMeasures: ["No entrega ejes XYZ; genera evidencia visual (foto)."],
                fields: [("Sesión", "Indica si la cámara está activa."), ("Foto capturada", "Indica si ya existe una imagen lista para guardar.")],
                howToTest: ["Concede permiso de cámara.", "Toca 'Tomar foto' y verifica la previsualización.", "Guarda la corrida para persistir la imagen."]
            )
        }
    }
}

struct SensorInfoSheetView: View {
    let sensorType: SensorType

    var body: some View {
        let content = SensorInfoProvider.content(for: sensorType)

        NavigationStack {
            List {
                Section("Qué hace") {
                    Text(content.whatItDoes)
                }
                Section("Qué mide") {
                    ForEach(content.whatItMeasures, id: \.self) { item in
                        Text("• \(item)")
                    }
                }
                Section("Campos y significado") {
                    ForEach(content.fields, id: \.name) { field in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(field.name).font(.headline)
                            Text(field.meaning).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
                Section("Cómo probarlo") {
                    ForEach(content.howToTest, id: \.self) { step in
                        Text("• \(step)")
                    }
                }
            }
            .navigationTitle(content.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
