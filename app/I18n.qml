pragma Singleton
import QtQuick
QtObject {
    readonly property var languages: ["en", "es", "tr", "de"]
    readonly property string language: {
        const code = App.language || Qt.locale().name.split("_")[0];
        return languages.includes(code) ? code : "en";
    }
    function t(message: string): string {
        return translations[message]?.[languages.indexOf(language) - 1] ?? message;
    }
    function format(key: string, value: string): string {
        if (!key) return value;
        const template = t(key);
        return template.includes("%1") ? template.arg(value) : template;
    }
    function ago(minutes: int): string {
        if (minutes < 1) return t("Just now");
        if (minutes < 60) return t("%1 min ago").arg(minutes);
        if (minutes < 1440) return t("%1 h ago").arg(Math.floor(minutes / 60));
        if (minutes < 2880) return t("Yesterday");
        return t("%1 days ago").arg(Math.floor(minutes / 1440));
    }
    // English keys map to Spanish, Turkish and German in language-selector order.
    readonly property var translations: ({
        "dddd, MMMM d": ["dddd, d 'de' MMMM", "d MMMM dddd", "dddd, d. MMMM"],
        "Could not start Claude Code: %1": ["No se pudo iniciar Claude Code: %1", "Claude Code başlatılamadı: %1", "Claude Code konnte nicht gestartet werden: %1"],
        "Code": ["Código", "Kod", "Code"],
        "New chat": ["Nuevo chat", "Yeni sohbet", "Neuer Chat"],
        "Search chats": ["Buscar chats", "Sohbetlerde ara", "Chats durchsuchen"],
        "Today": ["Hoy", "Bugün", "Heute"],
        "Yesterday": ["Ayer", "Dün", "Gestern"],
        "This week": ["Esta semana", "Bu hafta", "Diese Woche"],
        "Older": ["Anteriores", "Daha eski", "Älter"],
        "Good night": ["Buenas noches", "İyi geceler", "Gute Nacht"],
        "Good morning": ["Buenos días", "Günaydın", "Guten Morgen"],
        "Good afternoon": ["Buenas tardes", "İyi günler", "Guten Tag"],
        "Good evening": ["Buenas tardes", "İyi akşamlar", "Guten Abend"],
        "Explain this folder": ["Explícame esta carpeta", "Bu klasörü bana anlat", "Erkläre mir diesen Ordner"],
        "Summarize recent changes": ["Resume los últimos cambios", "Son değişiklikleri özetle", "Fasse die Änderungen zusammen"],
        "Help me find a bug": ["Ayúdame a encontrar un fallo", "Bir hata var, birlikte bulalım", "Hilf mir bei der Fehlersuche"],
        "Build a small game": ["Hagamos un juego", "Küçük bir oyun yapalım", "Entwickle ein kleines Spiel"],
        "Teach me something": ["Enséñame algo", "Bir konuyu bana öğret", "Bring mir etwas bei"],
        "Customize my desktop": ["Personaliza mi escritorio", "Masaüstümü güzelleştirelim", "Gestalte meinen Desktop"],
        "Research a topic": ["Investiga un tema", "Bir şey araştır", "Recherchiere ein Thema"],
        "Organize my downloads": ["Organiza mis descargas", "İndirilenleri düzenleyelim", "Ordne meine Downloads"],
        "Build a website": ["Crea un sitio web", "Bana bir site yap", "Erstelle eine Website"],
        "Edit a text": ["Revisa un texto", "Bir yazıyı düzeltelim", "Überarbeite einen Text"],
        "Resume": ["Continuar", "Devam et", "Fortsetzen"],
        "No chats yet": ["Aún no hay chats", "Henüz sohbet yok", "Noch keine Chats"],
        "Home": ["Inicio", "Ev", "Persönlicher Ordner"],
        "Home folder": ["Carpeta personal", "Ev klasörü", "Persönlicher Ordner"],
        "Claude works here": ["Claude trabaja aquí", "Claude burada çalışır", "Hier arbeitet Claude"],
        "Change": ["Cambiar", "Değiştir", "Ändern"],
        "Weekly": ["Semanal", "Haftalık", "Wöchentlich"],
        "5 hours": ["5 horas", "5 saat", "5 Stunden"],
        "Default": ["Predeterminado", "Varsayılan", "Standard"],
        "Recommended model": ["Modelo recomendado", "Önerilen model", "Empfohlenes Modell"],
        "For complex tasks": ["Para tareas complejas", "Zor işler için", "Für komplexe Aufgaben"],
        "For everyday tasks": ["Para tareas cotidianas", "Günlük işler için", "Für alltägliche Aufgaben"],
        "Fastest": ["El más rápido", "En hızlısı", "Am schnellsten"],
        "Ask": ["Preguntar", "Sor", "Nachfragen"],
        "Ask before writing files or running commands": ["Pregunta antes de escribir archivos o ejecutar comandos", "Dosya yazmadan ve komut çalıştırmadan önce sorar", "Vor Dateiänderungen und Befehlen nachfragen"],
        "Read and plan only": ["Solo lectura y planificación", "Sadece okur ve plan çıkarır", "Nur lesen und planen"],
        "Plan": ["Plan", "Plan", "Plan"],
        "Accept edits": ["Aceptar ediciones", "Düzenlemeleri kabul et", "Änderungen annehmen"],
        "Edit files without asking, ask before commands": ["Edita archivos sin preguntar, pregunta antes de comandos", "Dosyaları sormadan düzenler, komutları sorar", "Bearbeitet Dateien ohne Rückfrage, fragt vor Befehlen"],
        "Auto": ["Automático", "Otomatik", "Automatisch"],
        "Do what looks safe without asking": ["Hace lo que parece seguro sin preguntar", "Güvenli gördüğünü sormadan yapar", "Tut ohne Rückfrage, was sicher wirkt"],
        "Shell running": ["Shell abierto", "Shell açık", "Shell läuft"],
        "Running in background": ["En segundo plano", "Arkada çalışıyor", "Läuft im Hintergrund"],
        "Allow always": ["Permitir siempre", "Hep izin ver", "Immer erlauben"],
        "The School of Athens": ["La escuela de Atenas", "Atina Okulu", "Die Schule von Athen"],
        "The Wedding at Cana": ["Las bodas de Caná", "Kana'da Düğün", "Die Hochzeit zu Kana"],
        "The Tower of Babel": ["La torre de Babel", "Babil Kulesi", "Der Turmbau zu Babel"],
        "Hunters in the Snow": ["Los cazadores en la nieve", "Karda Avcılar", "Jäger im Schnee"],
        "Deny": ["Denegar", "Reddet", "Ablehnen"],
        "Cancel": ["Cancelar", "Vazgeç", "Abbrechen"],
        "Approve plan": ["Aprobar plan", "Planı onayla", "Plan bestätigen"],
        "Allow": ["Permitir", "İzin ver", "Erlauben"],
        "Continue": ["Continuar", "Devam", "Weiter"],
        "This may be irreversible": ["Esta acción puede ser irreversible", "Dikkat: geri alınamayabilir", "Eventuell nicht rückgängig zu machen"],
        "Select one or more": ["Puedes seleccionar varias opciones", "Birden fazla seçebilirsin", "Mehrfachauswahl möglich"],
        "Scroll for more ↓": ["Desplázate para ver más ↓", "Devamı var, kaydır ↓", "Für mehr nach unten scrollen ↓"],
        "Write another answer…": ["Escribe otra respuesta…", "Başka bir şey yaz…", "Andere Antwort eingeben…"],
        "Claude wants to run a command": ["Claude quiere ejecutar un comando", "Claude bir komut çalıştırmak istiyor", "Claude möchte einen Befehl ausführen"],
        "Claude wants to write a file": ["Claude quiere escribir un archivo", "Claude bir dosya yazmak istiyor", "Claude möchte eine Datei schreiben"],
        "Claude wants to edit a file": ["Claude quiere editar un archivo", "Claude bir dosyayı düzenlemek istiyor", "Claude möchte eine Datei bearbeiten"],
        "Claude has prepared a plan": ["Claude ha preparado un plan", "Claude planını hazırladı", "Claude hat einen Plan erstellt"],
        "Claude wants to open a page": ["Claude quiere abrir una página", "Claude bir sayfa açmak istiyor", "Claude möchte eine Seite öffnen"],
        "Claude wants to search the web": ["Claude quiere buscar en la web", "Claude webde arama yapmak istiyor", "Claude möchte im Web suchen"],
        "Claude wants to use: ": ["Claude quiere usar: ", "Claude şunu kullanmak istiyor: ", "Claude möchte Folgendes verwenden: "],
        "Waiting for you": ["Esperando tu respuesta", "Seni bekliyor", "Wartet auf dich"],
        "Thinking": ["Pensando", "Düşünüyor", "Denkt nach"],
        "Drop to attach": ["Suelta para adjuntar", "Bırak, ekleyeyim", "Zum Anhängen ablegen"],
        "Queue a message": ["Deja un mensaje en cola", "Sıraya bir mesaj ekle", "Nachricht einreihen"],
        "Ask something else": ["Pregunta algo más", "Başka bir şey iste", "Stelle eine weitere Frage"],
        "Message Claude": ["Escribe a Claude", "Claude'a yaz", "Nachricht an Claude"],
        "Sidebar": ["Barra lateral", "Kenar çubuğu", "Seitenleiste"],
        "Search  Ctrl+K": ["Buscar  Ctrl+K", "Ara  Ctrl+K", "Suchen  Ctrl+K"],
        "Paintings  Ctrl+G": ["Cuadros  Ctrl+G", "Tablolar  Ctrl+G", "Gemälde  Ctrl+G"],
        "Changes  Ctrl+I": ["Cambios  Ctrl+I", "Değişiklikler  Ctrl+I", "Änderungen  Ctrl+I"],
        "New chat  Ctrl+N": ["Nuevo chat  Ctrl+N", "Yeni sohbet  Ctrl+N", "Neuer Chat  Ctrl+N"],
        "Writing: %1": ["Escribiendo: %1", "Yazıyor: %1", "Schreibt: %1"],
        "Editing: %1": ["Editando: %1", "Düzenliyor: %1", "Bearbeitet: %1"],
        "Reading: %1": ["Leyendo: %1", "Okuyor: %1", "Liest: %1"],
        "Searching: %1": ["Buscando: %1", "Arıyor: %1", "Sucht: %1"],
        "Command": ["Comando", "Komut", "Befehl"],
        "Question": ["Pregunta", "Soru", "Frage"],
        "File": ["Archivo", "Dosya", "Datei"],
        "Plan ready": ["Plan listo", "Plan hazır", "Plan fertig"],
        "Agent: %1": ["Agente: %1", "Yardımcı: %1", "Agent: %1"],
        "Searching the web: %1": ["Buscando en la web: %1", "Webde arıyor: %1", "Websuche: %1"],
        "Reading page: %1": ["Leyendo página: %1", "Sayfa okuyor: %1", "Liest Seite: %1"],
        "Skill: %1": ["Habilidad: %1", "Beceri: %1", "Fähigkeit: %1"],
        "Tasks: %1": ["Tareas: %1", "Yapılacaklar: %1", "Aufgaben: %1"],
        "Claude finished": ["Claude ha terminado", "Claude bitirdi", "Claude ist fertig"],
        "Claude has a question": ["Claude tiene una pregunta", "Claude bir şey soruyor", "Claude hat eine Frage"],
        "Claude needs permission": ["Claude necesita permiso", "Claude izin istiyor", "Claude benötigt eine Erlaubnis"],
        "Stopping": ["Deteniendo", "Durduruluyor", "Wird angehalten"],
        "Stopped.": ["Se ha detenido.", "Durduruldu.", "Angehalten."],
        "Writing": ["Escribiendo", "Yazıyor", "Schreibt"],
        "Error: %1": ["Error: %1", "Bir hata oldu: %1", "Fehler: %1"],
        "Request declined": ["Solicitud rechazada", "İstek kabul edilmedi", "Anfrage abgelehnt"],
        "Summarizing chat": ["Resumiendo el chat", "Sohbeti özetliyor", "Fasst den Chat zusammen"],
        "Earlier messages were summarized.": ["Se han resumido los mensajes anteriores.", "Sohbet uzadığı için eski kısmı özetlendi.", "Frühere Nachrichten wurden zusammengefasst."],
        "Just now": ["Ahora mismo", "az önce", "Gerade eben"],
        "%1 min ago": ["Hace %1 min", "%1 dk önce", "Vor %1 Min."],
        "%1 h ago": ["Hace %1 h", "%1 sa önce", "Vor %1 Std."],
        "%1 days ago": ["Hace %1 días", "%1 gün önce", "Vor %1 Tagen"],
        "After first message": ["Tras el primer mensaje", "İlk mesajdan sonra", "Nach der ersten Nachricht"],
        "Reset": ["Restablecido", "Sıfırlandı", "Zurückgesetzt"],
        "Resets at %1": ["Se restablece a las %1", "%1 itibarıyla yenilenir", "Ab %1 Uhr"],
        "Resets on %1": ["Se restablece el %1", "%1 günü yenilenir", "Ab %1"],
        "%1%": ["%1 %", "%%1", "%1 %"],
        "%1% used": ["%1 % utilizado", "%%1 dolu", "%1 % verbraucht"],
        "%1 s": ["%1 s", "%1 sn", "%1 s"],
        "%1 min %2 s": ["%1 min %2 s", "%1 dk %2 sn", "%1 Min. %2 s"],
        "Attach files": ["Adjuntar archivos", "Dosya ekle", "Dateien anhängen"],
        "Choose a working folder": ["Selecciona una carpeta de trabajo", "Çalışma klasörü seç", "Arbeitsordner wählen"],
        "Claude exited unexpectedly (code %1). Send another message to resume.": ["Claude se cerró inesperadamente (código %1). Envía otro mensaje para continuar.", "Claude beklenmedik şekilde kapandı (kod %1). Devam etmek için tekrar yaz.", "Claude wurde unerwartet beendet (Code %1). Sende eine weitere Nachricht, um fortzufahren."],
        "This chat is open in another window. Sending here will continue in a copy.": ["Este chat está abierto en otra ventana. Si escribes aquí, continuarás en una copia.", "Bu sohbet başka bir pencerede açık. Buradan yazarsan bir kopyasından devam eder.", "Dieser Chat ist in einem anderen Fenster geöffnet. Wenn du hier schreibst, wird eine Kopie fortgesetzt."]
    })
}
