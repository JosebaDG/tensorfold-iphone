# Mac de compilación

Solo hace falta al compilar, firmar o instalar. El worker privado es «M!0», en `/Users/TheEdge`.

- Clon de la app: `/Users/TheEdge/tensorfold-iphone`. Xcode 27.2 y `xcodegen` 2.49.1 en `/opt/homebrew/bin`.
- Zig 0.17.0: `/Users/TheEdge/tools/zig-0.17.0/zig`. **Motor**: `/Users/TheEdge/TensorFold`, en el **pin** `dfc9e456c` (`ENGINE_PINS.json`).
- `vendor/ios/libtfqwen4.a` y `vendor/ios/tfqwen4.h` ya están copiados. Están en gitignore, igual que `TensorFold.xcodeproj/` y `build/`.
- Firma: equipo personal gratuito `LJ9ADV8MC7`. No puede registrar `org.example.tensorfold`, así que se firma como `com.josebadg.tensorfold` pasando `PRODUCT_BUNDLE_IDENTIFIER` y `DEVELOPMENT_TEAM` a `xcodebuild` (`-allowProvisioningUpdates`), sin cambiar el repo. Falta confirmar si la cuenta gratuita admite `com.apple.developer.kernel.increased-memory-limit`. Si no, se quita solo en la copia local. Es la issue `tf-ez4.2`.
- iPhone: UDID `00008150-001C11893C39401C`. Se instala con `xcrun devicectl` por cable. El modelo ya está en el iPhone, dentro de la app TestFlight del autor («LocalFrontier»). Joseba lo copiará con la app Archivos a la carpeta de nuestra app.
- Beads, una vez: `brew install beads` (1.4.0). En un clon nuevo: `bd bootstrap`.
