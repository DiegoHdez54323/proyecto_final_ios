# Cambios de cámara y micrófono

Se agregaron archivos reales para los ejercicios de cámara y micrófono.

## Qué cambió

### Modelo `SensorRun`
Se agregaron dos propiedades:

```swift
var mediaType: String
var mediaFileName: String
```

Valores esperados:

- `mediaType = "image"` para fotos.
- `mediaType = "audio"` para grabaciones.

### Nuevo helper

```text
Utils/MediaFileManager.swift
```

Guarda archivos en:

```text
Application Support/SensorLabMedia/
```

### Cámara

`CameraExerciseView` ahora:

- captura la foto,
- guarda el archivo `.jpg` en el sandbox de la app,
- guarda el nombre del archivo en `SensorRun.mediaFileName`,
- muestra la imagen en `RunDetailView`.

### Micrófono

`MicrophoneExerciseView` ahora:

- graba audio temporalmente con `AVAudioRecorder`,
- al finalizar copia el `.m4a` a `Application Support/SensorLabMedia/`,
- guarda el nombre del archivo en `SensorRun.mediaFileName`,
- permite reproducirlo desde `RunDetailView`.

### Historial

`HistoryView` ahora intenta borrar también el archivo asociado cuando eliminas una corrida.

## Permisos agregados al Info.plist

- `NSCameraUsageDescription`
- `NSMicrophoneUsageDescription`
- `NSFaceIDUsageDescription`

## Nota de SwiftData

Como se agregaron propiedades nuevas a `SensorRun`, si el proyecto falla al iniciar por migración de esquema, borra la app del simulador/iPhone y vuelve a instalarla.
