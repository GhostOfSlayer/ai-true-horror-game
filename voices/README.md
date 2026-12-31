# Φωνές / Voices

`lines.csv`: κάθε ατάκα του παιχνιδιού, μία γραμμή η καθεμία, ανά χαρακτήρα, με συναίσθημα και απόσταση, σε ελληνικά και αγγλικά. Ανοίγει με Excel ή Google Sheets.
Every line in the game, one row each, by character, with emotion and distance, in Greek and English.

## Για την ηχογράφηση / Recording
1. Ένα αρχείο ανά ατάκα, με το όνομα της στήλης «Αρχείο»: `r0.wav`. Κάνουν και flac, mp3, m4a, ogg. / One file per line, named after the File column.
2. Καθαρή φωνή, χωρίς εφέ, 20 εκατοστά από το μικρόφωνο, σε ήσυχο δωμάτιο. Τον ήχο του τηλεφώνου τον βάζει το παιχνίδι. / Clean voice, no effects. The game adds the phone sound.
3. Μισό δευτερόλεπτο ησυχία πριν και μετά. / Half a second of silence before and after.
4. Όπου γράφει «χωρίς να ακουστεί ανάσα», μιλάει το αντίγραφο. Τα υπόλοιπα λάθη του τα βάζει το παιχνίδι. / Where it says “no audible breath”, the copy is speaking. The game adds its other mistakes.

## Για να μπουν στο παιχνίδι
Βάλε τα αρχεία στο `voices/rec/el/` ή στο `voices/rec/en/` και από τον φάκελο `game/`:
```
godot --headless --path . -s tools/lines.gd -- /tmp/lines.json
python3 tools/make_voices.py /tmp/lines.json -
```
Αλλάζουν μόνο όσες έχουν ηχογράφηση. Οι υπόλοιπες μένουν συνθετικές.
