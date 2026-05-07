# Face ID / Touch ID local lock

Cambios incluidos:

- `Models/AppSettings.swift`: configuración local del bloqueo biométrico y metadata de último desbloqueo.
- `Services/BiometricAuthService.swift`: wrapper de `LocalAuthentication` con `LAContext`.
- `Views/LockScreenView.swift`: pantalla de bloqueo local.
- `Views/ContentView.swift`: ahora decide si muestra `LockScreenView` o `HomeView`.
- `proyecto_final_iosApp.swift`: registra `AppSettings` en SwiftData.
- `proyecto-final-ios-Info.plist`: agrega `NSFaceIDUsageDescription`.

Notas:

- Esto NO crea usuarios.
- Esto NO guarda rostro, huella ni plantilla biométrica.
- Face ID/Touch ID solo desbloquea localmente la app.
- Si SwiftData marca error por cambio de esquema durante pruebas, borra la app del simulador/iPhone y vuelve a instalarla.
- En simulador o equipos sin biometría configurada aparece un botón de bypass para poder probar el proyecto. En un iPhone real con Face ID configurado, usa el botón principal.
