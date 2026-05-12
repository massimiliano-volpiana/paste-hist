# PasteIt — Feature Requirements

## Core behaviour

### 1. Clipboard monitoring
- Monitora `NSPasteboard.general` ogni 0.5 secondi
- Quando l'utente copia testo, l'elemento appare immediatamente nella lista al prossimo polling
- Massimo 50 elementi; i più vecchi vengono eliminati automaticamente
- I duplicati consecutivi vengono ignorati
- Quando PasteIt stesso scrive sul clipboard per incollare, quella scrittura NON deve essere registrata come nuovo elemento

### 2. Apertura popup — `Cmd+Shift+V`
- Hotkey globale registrata via Carbon (funziona da qualsiasi app)
- Il popup appare vicino alla posizione del cursore del mouse (dove si trova l'input dell'utente)
- Se il cursore è troppo vicino al bordo dello schermo, il popup si sposta per restare visibile
- Al secondo `Cmd+Shift+V` il popup si chiude

### 3. Navigazione con frecce
- `↓` seleziona l'elemento successivo
- `↑` seleziona l'elemento precedente
- L'elemento selezionato è evidenziato con il colore accent
- La lista scrolla automaticamente per mantenere l'elemento selezionato visibile

### 4. Incolla — `Invio` o click con il mouse
- Selezionare un elemento e premere `Invio` (o cliccarci sopra) esegue:
  1. Copia il testo dell'elemento nel clipboard di sistema
  2. Chiude il popup
  3. Riporta il focus sull'app che era attiva prima dell'apertura del popup
  4. Simula `Cmd+V` per incollare il testo nel campo di input originale
- L'utente non deve fare nulla di manuale: l'incolla avviene in automatico

### 5. Menu bar
- Icona clipboard nella menu bar; nessuna icona nel Dock
- Menu: "Mostra Storico" | "Cancella tutto" | "Esci"

## UX
- Popup con sfondo `.ultraThinMaterial`, angoli arrotondati, ombra
- Animazione fade in/out fluida
- Ogni riga mostra: icona, anteprima testo (max 2 righe), timestamp relativo ("2 min fa")
- Bottone elimina singolo elemento visibile al hover
- `Esc` chiude il popup senza incollare

## Permessi richiesti
- **Accessibilità**: necessari per simulare `Cmd+V` tramite CGEvent. Richiesti una sola volta al primo avvio.
