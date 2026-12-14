import Foundation

struct AppStrings {
    let language: AppLanguage

    private func t(_ en: String, _ es: String) -> String {
        language == .es ? es : en
    }

    // App identity
    var appName: String { "SpeedPulse" }
    var freeBadge: String { t("100% FREE", "100% GRATIS") }
    var freeFooter: String {
        t("100% Free & Native for macOS • No ads, no tracking", "100% Gratis y Nativa para macOS • Sin anuncios ni rastreo")
    }

    // Navigation Tabs
    var tabSpeedTest: String { t("Speed Test", "Test de Velocidad") }
    var tabHistory: String { t("History", "Historial") }

    // Theme labels
    var themeSystem: String { t("System", "Sistema") }
    var themeLight: String { t("Light", "Claro") }
    var themeDark: String { t("Dark", "Oscuro") }
    var themeTooltip: String { t("Appearance theme", "Tema de apariencia") }
    var languageTooltip: String { t("Switch language (English / Español)", "Cambiar idioma (Español / English)") }

    // Primary Actions
    var startTest: String { t("Start Test", "Iniciar Test") }
    var testAgain: String { t("Test Again", "Probar de Nuevo") }
    var stopTest: String { t("Stop Test", "Detener") }

    // Phases
    var phaseIdle: String { t("Ready to measure your connection", "Listo para medir tu conexión") }
    var phaseConnecting: String { t("Finding nearest server...", "Buscando servidor más cercano...") }
    var phasePing: String { t("Measuring latency & jitter...", "Midiendo latencia y jitter...") }
    var phaseDownload: String { t("Testing download speed...", "Probando velocidad de descarga...") }
    var phaseUpload: String { t("Testing upload speed...", "Probando velocidad de subida...") }
    var phaseCompleted: String { t("Speed test completed", "Prueba de velocidad completada") }
    var phaseCancelled: String { t("Test cancelled", "Prueba cancelada") }
    var phaseFailed: String { t("Connection test failed", "Error en la prueba de conexión") }

    // Metrics
    var download: String { t("Download", "Descarga") }
    var upload: String { t("Upload", "Subida") }
    var ping: String { t("Ping", "Ping") }
    var jitter: String { t("Jitter", "Jitter") }
    var peak: String { t("Peak", "Máx") }
    var minLabel: String { t("Min", "Mín") }
    var avgLabel: String { t("Avg", "Prom") }
    var liveGraphTitle: String { t("Real-Time Throughput", "Rendimiento en Tiempo Real") }

    // Network Details
    var connectionDetails: String { t("Connection Details", "Detalles de Conexión") }
    var ispLabel: String { t("Provider (ISP)", "Proveedor (ISP)") }
    var serverLabel: String { t("Test Server", "Servidor") }
    var ipAddressLabel: String { t("Public IP", "IP Pública") }
    var interfaceLabel: String { t("Interface", "Interfaz") }
    var unknownValue: String { t("Detecting...", "Detectando...") }
    var unavailableValue: String { t("Unavailable", "No disponible") }
    var showIPTooltip: String { t("Show IP address", "Mostrar dirección IP") }
    var hideIPTooltip: String { t("Hide IP address", "Ocultar dirección IP") }

    // Interface Types
    var interfaceWifi: String { t("Wi-Fi", "Wi-Fi") }
    var interfaceEthernet: String { t("Ethernet", "Ethernet") }
    var interfaceCellular: String { t("Cellular", "Datos Móviles") }
    var interfaceOther: String { t("Network", "Red") }
    var interfaceOffline: String { t("Offline", "Sin conexión") }

    // Connection Quality Ratings
    var qualityTitle: String { t("Connection Capabilities", "Capacidad de tu Conexión") }
    var qualityStreaming4K: String { t("4K Streaming", "Streaming 4K") }
    var qualityVideoCalls: String { t("HD Video Calls", "Videollamadas HD") }
    var qualityGaming: String { t("Online Gaming", "Juegos Online") }
    var qualityLargeFiles: String { t("Fast Downloads", "Descargas Rápidas") }

    var ratingExcellent: String { t("Excellent", "Excelente") }
    var ratingGood: String { t("Good", "Buena") }
    var ratingFair: String { t("Fair", "Regular") }
    var ratingPoor: String { t("Limited", "Limitada") }

    // History View
    var historyTitle: String { t("Test History", "Historial de Pruebas") }
    var historyEmptyTitle: String { t("No speed tests recorded yet", "Aún no hay pruebas registradas") }
    var historyEmptySubtitle: String {
        t("Run your first speed test to track your internet performance over time.",
          "Ejecuta tu primera prueba de velocidad para llevar un registro de tu conexión.")
    }
    var exportCSV: String { t("Export CSV", "Exportar CSV") }
    var clearHistory: String { t("Clear All", "Borrar Todo") }
    var clearConfirmTitle: String { t("Clear test history?", "¿Borrar el historial?") }
    var clearConfirmMessage: String {
        t("This will permanently remove all saved speed test records.",
          "Esto eliminará permanentemente todos los registros guardados.")
    }
    var cancel: String { t("Cancel", "Cancelar") }
    var confirmDelete: String { t("Clear History", "Borrar Historial") }
    var totalTests: String { t("Total Tests", "Pruebas Totales") }
    var bestDownload: String { t("Best Download", "Mejor Descarga") }
    var bestUpload: String { t("Best Upload", "Mejor Subida") }
    var averagePing: String { t("Avg Ping", "Ping Promedio") }
    var colDate: String { t("Date", "Fecha") }
    var colNetwork: String { t("Network", "Red") }

    // Donations / PayPal
    var donateButton: String { t("Donate with PayPal", "Donar con PayPal") }
    var donateShort: String { t("Donate", "Donar") }
    var supportTitle: String { t("Support SpeedPulse", "Apoya a SpeedPulse") }
    var supportSubtitle: String {
        t("SpeedPulse is 100% free with no ads, subscriptions, or paywalls. If this app helps you, consider supporting its development with a PayPal donation!",
          "SpeedPulse es 100% gratuita, sin anuncios, suscripciones ni funciones bloqueadas. Si esta aplicación te resulta útil, puedes apoyar su desarrollo con una donación por PayPal.")
    }
    var paypalAccountLabel: String { t("PayPal Account", "Cuenta de PayPal") }
    var openPayPalButton: String { t("Open PayPal Donation Page", "Abrir Página de Donación en PayPal") }
    var copyEmailButton: String { t("Copy Email", "Copiar Correo") }
    var copiedFeedback: String { t("Copied!", "¡Copiado!") }
    var closeButton: String { t("Close", "Cerrar") }
    var donateTooltip: String {
        t("Support via PayPal (ormayjcapote@gmail.com)", "Apoyar vía PayPal (ormayjcapote@gmail.com)")
    }

    // Errors
    var errorOffline: String {
        t("No active internet connection detected. Please check Wi-Fi or Ethernet.",
          "No se detectó conexión a internet. Verifica tu Wi-Fi o Ethernet.")
    }
    var errorNetwork: String {
        t("Could not reach the speed test server. Please try again in a moment.",
          "No se pudo conectar con el servidor de pruebas. Inténtalo de nuevo en unos segundos.")
    }

    // Menu bar commands
    var menuRunTest: String { t("Start Speed Test", "Iniciar Test de Velocidad") }
    var menuStopTest: String { t("Stop Speed Test", "Detener Test") }
    var menuDonate: String { t("Donate via PayPal...", "Donar por PayPal...") }
}
